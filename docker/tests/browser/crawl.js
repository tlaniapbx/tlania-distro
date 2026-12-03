#!/usr/bin/env node
/*
 * Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
 *
 * SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */
// Recorrido de Chromium sin interfaz de la GUI de Tlania: inicia sesión, visita cada id de menú
// y registra por página los errores/advertencias de consola, errores de página no capturados, solicitudes
// fallidas del mismo origen, advertencias JQMIGRATE (con el archivo:línea que llama) y
// las versiones cargadas de jQuery / jQuery UI /
// Bootstrap (página principal y cada frame). Ejercita algunas
// interacciones genéricas: contraer/expandir la barra lateral, abrir un submenú de la barra, un
// menú desplegable de Bootstrap, un datepicker de jQuery UI y el enlace de edición de la primera fila de la cuadrícula.
//
// Uso: node crawl.js --base https://127.0.0.1:18443 --menus menus.tsv \
//          --out DIR [--label NAME] [--strict] [--only id1,id2]
// menus.tsv: id<TAB>IdParent<TAB>Link<TAB>Type (de /var/www/db/menu.db)
// Contraseña: variable TLANIA_ADMIN_PW (por omisión: la contraseña de desarrollo documentada).
'use strict';
const fs = require('fs');
const path = require('path');
const { chromium } = require('playwright-core');

const args = process.argv.slice(2);
const opt = (name, def) => { const i = args.indexOf('--' + name); return i >= 0 ? args[i + 1] : def; };
const flag = (name) => args.includes('--' + name);
const BASE = (opt('base', 'https://127.0.0.1:18443')).replace(/\/$/, '');
const OUT = opt('out', 'out');
const LABEL = opt('label', 'run');
const STRICT = flag('strict');
const ONLY = opt('only', '') ? opt('only').split(',') : null;
const USER = process.env.TLANIA_ADMIN_USER || 'admin';
const PASS = process.env.TLANIA_ADMIN_PW || 'TlaniaDev.2026';
const CHROME = process.env.CHROMIUM || '/usr/bin/chromium';
const NAV_TIMEOUT = 30000, IDLE_TIMEOUT = 8000;
const origin = new URL(BASE).origin;

let menus = fs.readFileSync(opt('menus'), 'utf8').split('\n').filter(Boolean).map((l) => {
  const [id, parent, link, type] = l.split('\t');
  return { id, parent, link, type };
});
if (ONLY) menus = menus.filter((m) => ONLY.includes(m.id));

async function settle(page) {
  try { await page.waitForLoadState('load', { timeout: NAV_TIMEOUT }); } catch (_) {}
  // las páginas con SSE/long polling (control_panel) nunca llegan a red inactiva
  try { await page.waitForLoadState('networkidle', { timeout: IDLE_TIMEOUT }); } catch (_) {}
}

async function versions(frame) {
  try {
    return await frame.evaluate(() => {
      const $ = window.jQuery;
      return {
        url: location.pathname + location.search,
        jquery: $ && $.fn ? $.fn.jquery : null,
        jqueryUI: $ && $.ui ? ($.ui.version || 'present') : null,
        bootstrap: $ && $.fn && $.fn.tooltip && $.fn.tooltip.Constructor ? ($.fn.tooltip.Constructor.VERSION || 'pre-3.1 (no VERSION)') : null,
        validate: $ && $.validator ? 'present' : null,
        migrate: $ && $.migrateVersion ? $.migrateVersion : ($ && $.migrateWarnings ? 'present' : null),
      };
    });
  } catch (e) { return { url: frame.url(), error: String(e.message).slice(0, 200) }; }
}

function attach(page, rec) {
  const stage = () => rec._stage;
  page.on('console', (m) => {
    const t = m.type();
    if (t !== 'error' && t !== 'warning') return;
    const text = m.text().slice(0, 500);
    const loc = m.location() || {};
    const e = { stage: stage(), text, src: loc.url ? `${loc.url.replace(origin, '')}:${loc.lineNumber}` : '' };
    if (/JQMIGRATE/.test(text)) {
      // el script de inicio agrega " @@ <primer frame llamador fuera de jQuery/Migrate/UI>"
      const at = text.indexOf(' @@ ');
      if (at >= 0) {
        e.text = text.slice(0, at);
        const m = text.slice(at + 4).match(/(https?:\/\/[^\s)]+?):(\d+):\d+/);
        e.src = m ? `${m[1].replace(origin, '')}:${m[2]}` : text.slice(at + 4).slice(0, 160);
      }
      rec.jqmigrate.push(e);
    }
    else if (t === 'error') rec.consoleErrors.push(e);
    else rec.consoleWarnings.push(e);
  });
  page.on('pageerror', (err) => rec.pageErrors.push({ stage: stage(), text: String(err.message || err).slice(0, 500),
    top: (err.stack || '').split('\n').slice(1, 3).map((s) => s.trim().replace(origin, '')).join(' | ') }));
  page.on('response', (r) => {
    const u = r.url();
    if (!u.startsWith(origin) || r.status() < 400) return;
    const rt = r.request().resourceType();
    rec.failedRequests.push({ stage: stage(), status: r.status(), type: rt, url: u.replace(origin, ''), jscss: rt === 'script' || rt === 'stylesheet' });
  });
  page.on('requestfailed', (r) => {
    const u = r.url();
    if (!u.startsWith(origin)) return;
    const f = r.failure() ? r.failure().errorText : '';
    if (/ERR_ABORTED/.test(f)) return; // navegación a otra página / SSE cancelado
    const rt = r.resourceType();
    rec.failedRequests.push({ stage: stage(), status: f, type: rt, url: u.replace(origin, ''), jscss: rt === 'script' || rt === 'stylesheet' });
  });
}

async function tryStage(page, rec, name, fn) {
  rec._stage = name;
  try { const r = await fn(); if (r) rec.interactions.push(`${name}: ${r}`); }
  catch (e) { rec.interactions.push(`${name}: skipped (${String(e.message).split('\n')[0].slice(0, 120)})`); }
}

async function visit(ctx, m) {
  const rec = { id: m.id, parent: m.parent, type: m.type, link: m.link, _stage: 'load', httpStatus: null,
    loginShown: false, versions: [], consoleErrors: [], consoleWarnings: [], pageErrors: [], failedRequests: [],
    jqmigrate: [], interactions: [] };
  const page = await ctx.newPage();
  attach(page, rec);
  try {
    const resp = await page.goto(`${BASE}/index.php?menu=${encodeURIComponent(m.id)}`, { waitUntil: 'domcontentloaded', timeout: NAV_TIMEOUT });
    rec.httpStatus = resp ? resp.status() : null;
    await settle(page);
    rec.loginShown = (await page.locator('[name="submit_login"]').count()) > 0;
    for (const f of page.frames()) {
      if (f.url().startsWith(origin)) rec.versions.push(await versions(f));
    }
    rec.frames = page.frames().length - 1;

    await tryStage(page, rec, 'sidebar-collapse', async () => {
      const t = page.locator('.sidebar-collapse-icon').first();
      if (!(await t.count()) || !(await t.isVisible())) return 'no toggle';
      await t.click(); await page.waitForTimeout(300); await t.click(); await page.waitForTimeout(300);
      return 'toggled twice';
    });
    await tryStage(page, rec, 'sidebar-submenu', async () => {
      const a = page.locator('#main-menu > li.has-sub:not(.opened) > a').first();
      if (!(await a.count())) return 'no closed submenu';
      const before = page.url();
      await a.click({ timeout: 3000 }); await page.waitForTimeout(500);
      if (page.url() !== before) { await settle(page); return `navigated to ${page.url().replace(origin, '')}`; }
      return 'opened';
    });
    await tryStage(page, rec, 'dropdown', async () => {
      const d = page.locator('[data-toggle="dropdown"]:visible').first();
      if (!(await d.count())) return 'none';
      await d.click({ timeout: 3000 }); await page.waitForTimeout(300);
      await page.keyboard.press('Escape');
      return 'clicked';
    });
    await tryStage(page, rec, 'datepicker', async () => {
      for (const f of page.frames()) {
        const i = f.locator('input.hasDatepicker:visible').first();
        if (await i.count()) {
          await i.click({ timeout: 3000 }); await page.waitForTimeout(400);
          const shown = await f.locator('#ui-datepicker-div:visible').count();
          await page.keyboard.press('Escape');
          return shown ? 'opened' : 'input found, popup not visible';
        }
      }
      return 'none';
    });
    await tryStage(page, rec, 'dialog', async () => {
      for (const f of page.frames()) {
        const n = await f.evaluate(() => (window.jQuery && window.jQuery.ui && window.jQuery.ui.dialog) ? document.querySelectorAll('.ui-dialog').length : -1).catch(() => -1);
        if (n > 0) return `${n} jQuery UI dialog(s) initialised`;
      }
      return 'none';
    });
    await tryStage(page, rec, 'edit-link', async () => {
      for (const f of page.frames()) {
        if (!f.url().startsWith(origin)) continue;
        const a = f.locator('table tbody tr td a[href*="edit" i]:not([href*="delete" i]):not([href*="remove" i]):not([href^="javascript" i])').first();
        if (await a.count()) {
          const href = await a.getAttribute('href');
          await a.click({ timeout: 5000 });
          await settle(page);
          for (const g of page.frames()) if (g.url().startsWith(origin)) rec.versions.push(Object.assign(await versions(g), { stage: 'edit-link' }));
          return `followed ${href.slice(0, 120)}`;
        }
      }
      return 'none';
    });
  } catch (e) {
    rec.pageErrors.push({ stage: rec._stage, text: `CRAWLER: ${String(e.message).split('\n')[0]}` });
  }
  await page.close();
  delete rec._stage;
  rec.pass = rec.consoleErrors.length === 0 && rec.pageErrors.length === 0 && !rec.failedRequests.some((r) => r.jscss)
    && !rec.loginShown && rec.httpStatus === 200;
  return rec;
}

(async () => {
  const started = new Date().toISOString();
  const browser = await chromium.launch({ executablePath: CHROME, headless: true, args: ['--no-sandbox'] });
  const ctx = await browser.newContext({ ignoreHTTPSErrors: true, viewport: { width: 1366, height: 900 } });
  // El framework ya no incluye jQuery Migrate (tlania-framework 5.0.0-13):
  // se antepone la copia vendorizada a jQuery UI, que toda página de la GUI carga justo
  // después del núcleo de jQuery, de modo que las llamadas obsoletas de jQuery sigan apareciendo como JQMIGRATE.
  const migrateSrc = fs.readFileSync(path.join(__dirname, 'vendor', 'jquery-migrate-3.6.0.js'), 'utf8');
  await ctx.route(/\/libs\/js\/jquery\/jquery-ui-[\d.]+(\.min)?\.js(\?.*)?$/, async (route) => {
    const resp = await route.fetch();
    route.fulfill({ response: resp, body: migrateSrc + '\n;\n' + (await resp.text()) });
  });
  // Atribuye cada advertencia JQMIGRATE al código que llamó a la API obsoleta:
  // agrega el primer frame de la pila fuera de jQuery, Migrate y jQuery UI.
  await ctx.addInitScript(() => {
    // Registra cada sitio de llamada, no solo el primero por mensaje: Migrate
    // establece jQuery.migrateDeduplicateWarnings = true al cargarse, así que se fija
    // en false en el objeto jQuery que instale la página.
    let jq;
    Object.defineProperty(window, 'jQuery', {
      configurable: true,
      get() { return jq; },
      set(v) {
        jq = v;
        try {
          if (v && !Object.getOwnPropertyDescriptor(v, 'migrateDeduplicateWarnings')) {
            Object.defineProperty(v, 'migrateDeduplicateWarnings', { configurable: true, get() { return false; }, set() {} });
          }
        } catch (e) { /* frozen object: keep Migrate's default */ }
      },
    });
    const warn = console.warn.bind(console);
    console.warn = function (...a) {
      if (typeof a[0] === 'string' && a[0].indexOf('JQMIGRATE') === 0) {
        const frames = (new Error().stack || '').split('\n').slice(2).map((l) => l.trim())
          .filter((l) => !/jquery-migrate|\/jquery-\d[\d.]*(\.min)?\.js|jquery-ui-\d[\d.]*(\.min)?\.js/.test(l));
        a[0] += ' @@ ' + (frames[0] || 'unknown caller');
      }
      return warn(...a);
    };
  });
  const login = await ctx.newPage();
  await login.goto(`${BASE}/index.php`, { waitUntil: 'domcontentloaded', timeout: NAV_TIMEOUT });
  await login.fill('input[name="input_user"]', USER);
  await login.fill('input[name="input_pass"]', PASS);
  await Promise.all([login.waitForNavigation({ timeout: NAV_TIMEOUT }).catch(() => {}), login.click('[name="submit_login"]')]);
  await settle(login);
  if (await login.locator('[name="submit_login"]').count()) {
    console.error('FATAL: login failed'); await browser.close(); process.exit(2);
  }
  await login.close();

  const results = [];
  for (const m of menus) {
    const r = await visit(ctx, m);
    results.push(r);
    const v = r.versions[0] || {};
    console.log(`${r.pass ? 'PASS' : 'FAIL'} ${r.id} [jq ${v.jquery} ui ${v.jqueryUI} bs ${v.bootstrap}] err=${r.consoleErrors.length} pageerr=${r.pageErrors.length} req=${r.failedRequests.length} migrate=${r.jqmigrate.length}`);
  }
  await browser.close();

  // agrupa los errores distintos entre páginas
  const groups = {};
  const norm = (s) => s.replace(/menu=[\w-]+/g, 'menu=*').replace(/\d{4,}/g, 'N').slice(0, 220);
  for (const r of results) {
    for (const [kind, list] of [['pageerror', r.pageErrors], ['console', r.consoleErrors], ['jqmigrate', r.jqmigrate]]) {
      for (const e of list) {
        const k = `${kind}: ${norm(e.text)}${e.src ? ' @ ' + norm(e.src) : ''}`;
        (groups[k] = groups[k] || new Set()).add(r.id);
      }
    }
    for (const f of r.failedRequests) {
      const k = `request: ${f.status} ${f.type} ${norm(f.url.split('?')[0])}`;
      (groups[k] = groups[k] || new Set()).add(r.id);
    }
  }
  const grouped = Object.entries(groups).map(([k, s]) => ({ error: k, pages: [...s].sort() })).sort((a, b) => b.pages.length - a.pages.length);
  const libVersions = {};
  for (const r of results) for (const v of r.versions) {
    const k = `jquery=${v.jquery} ui=${v.jqueryUI} bootstrap=${v.bootstrap} validate=${v.validate} migrate=${v.migrate}`;
    (libVersions[k] = libVersions[k] || new Set()).add(r.id);
  }
  const summary = { label: LABEL, base: BASE, started, finished: new Date().toISOString(), pages: results.length,
    pass: results.filter((r) => r.pass).length, fail: results.filter((r) => !r.pass).length,
    libVersions: Object.fromEntries(Object.entries(libVersions).map(([k, s]) => [k, [...s].length])), grouped };
  // sin Migrate el recorrido no puede ver llamadas obsoletas: se avisa y falla --strict
  summary.migrateInjected = results.some((r) => r.versions.some((v) => v.migrate && v.migrate !== 'undefined' && v.migrate !== 'null'));
  if (!summary.migrateInjected) { console.log('WARN: jQuery Migrate was not active on any page (JQMIGRATE check skipped)'); if (STRICT) summary.fail++; }
  fs.mkdirSync(OUT, { recursive: true });
  fs.writeFileSync(path.join(OUT, `${LABEL}.json`), JSON.stringify({ summary, results }, null, 2));

  const L = [];
  L.push(`# GUI browser crawl: ${LABEL}`, '', `base: ${BASE}`, `started: ${started}`, `finished: ${summary.finished}`,
    `pages: ${summary.pages}  PASS: ${summary.pass}  FAIL: ${summary.fail}  migrate injected: ${summary.migrateInjected}`, '', '## Library versions seen (frames included)');
  for (const [k, n] of Object.entries(summary.libVersions)) L.push(`- ${k}: ${n} page(s)`);
  L.push('', '## Distinct errors (grouped)');
  for (const g of grouped) L.push(`- [${g.pages.length}] ${g.error}`, `    pages: ${g.pages.join(', ')}`);
  L.push('', '## Per page');
  for (const r of results) {
    L.push(`### ${r.pass ? 'PASS' : 'FAIL'} ${r.id} (${r.type || 'module'}, HTTP ${r.httpStatus}${r.loginShown ? ', LOGIN FORM' : ''})`);
    for (const e of r.pageErrors) L.push(`- pageerror [${e.stage}] ${e.text}${e.top ? ' — ' + e.top : ''}`);
    for (const e of r.consoleErrors) L.push(`- console.error [${e.stage}] ${e.text} ${e.src}`);
    for (const e of r.failedRequests) L.push(`- request [${e.stage}] ${e.status} ${e.type} ${e.url}`);
    for (const e of r.jqmigrate) L.push(`- JQMIGRATE [${e.stage}] ${e.text} @ ${e.src}`);
    if (r.consoleWarnings.length) L.push(`- ${r.consoleWarnings.length} console warning(s): ${[...new Set(r.consoleWarnings.map((w) => w.text.slice(0, 120)))].slice(0, 3).join(' | ')}`);
    L.push(`- interactions: ${r.interactions.join('; ')}`);
  }
  fs.writeFileSync(path.join(OUT, `${LABEL}.md`), L.join('\n') + '\n');
  console.log(`RESUMEN: pages=${summary.pages} PASS=${summary.pass} FAIL=${summary.fail}`);
  console.log(`report: ${path.join(OUT, LABEL + '.md')}`);
  process.exit(STRICT && summary.fail > 0 ? 1 : 0);
})().catch((e) => { console.error('FATAL:', e); process.exit(2); });
