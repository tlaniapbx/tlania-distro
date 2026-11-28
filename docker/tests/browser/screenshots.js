#!/usr/bin/env node
/*
 * Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
 *
 * SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */
// Full-page Chromium screenshots of a few representative Tlania GUI views,
// to compare the layout before/after a library upgrade:
//   login, dashboard, a grid list, a form with a jQuery UI datepicker open,
//   and a jQuery UI dialog open.
// Usage: node screenshots.js --base https://127.0.0.1:18443 --out DIR [--label NAME]
// Password: env TLANIA_ADMIN_PW (default: the documented dev password).
// Compare two runs, e.g.: compare -metric AE a/login.png b/login.png diff.png
'use strict';
const fs = require('fs');
const path = require('path');
const { chromium } = require('playwright-core');

const args = process.argv.slice(2);
const opt = (name, def) => { const i = args.indexOf('--' + name); return i >= 0 ? args[i + 1] : def; };
const BASE = opt('base', 'https://127.0.0.1:18443').replace(/\/$/, '');
const OUT = path.join(opt('out', 'out'), opt('label', 'shots'));
const USER = process.env.TLANIA_ADMIN_USER || 'admin';
const PASS = process.env.TLANIA_ADMIN_PW || 'TlaniaDev.2026';
const CHROME = process.env.CHROMIUM || '/usr/bin/chromium';

const VIEWS = [
  { name: 'dashboard', menu: 'dashboard' },
  { name: 'grid-userlist', menu: 'userlist' },
  { name: 'form-datepicker', menu: 'time_config', action: 'datepicker' },
  { name: 'dialog-calendar', menu: 'calendar', action: 'dialog' },
  { name: 'grid-cdrreport', menu: 'cdrreport' },
];

async function settle(page) {
  try { await page.waitForLoadState('load', { timeout: 30000 }); } catch (_) {}
  try { await page.waitForLoadState('networkidle', { timeout: 8000 }); } catch (_) {}
  await page.waitForTimeout(800);
}

(async () => {
  fs.mkdirSync(OUT, { recursive: true });
  const browser = await chromium.launch({ executablePath: CHROME, headless: true, args: ['--no-sandbox'] });
  const ctx = await browser.newContext({ ignoreHTTPSErrors: true, viewport: { width: 1366, height: 900 } });
  const page = await ctx.newPage();
  await page.goto(`${BASE}/index.php`, { waitUntil: 'domcontentloaded' });
  await settle(page);
  await page.screenshot({ path: path.join(OUT, 'login.png'), fullPage: true });
  await page.fill('input[name="input_user"]', USER);
  await page.fill('input[name="input_pass"]', PASS);
  await Promise.all([page.waitForNavigation({ timeout: 30000 }).catch(() => {}), page.click('[name="submit_login"]')]);
  await settle(page);
  for (const v of VIEWS) {
    await page.goto(`${BASE}/index.php?menu=${v.menu}`, { waitUntil: 'domcontentloaded' });
    await settle(page);
    let note = '';
    if (v.action === 'datepicker') {
      const i = page.locator('input.hasDatepicker:visible').first();
      if (await i.count()) { await i.click(); await page.waitForTimeout(500); note = 'datepicker opened'; } else note = 'no datepicker';
    } else if (v.action === 'dialog') {
      note = await page.evaluate(() => {
        const $ = window.jQuery;
        const d = $ && $('.ui-dialog-content').first();
        if (!d || !d.length) return 'no dialog';
        d.dialog('open');
        return 'dialog opened';
      }).catch((e) => `dialog error: ${e.message}`);
      await page.waitForTimeout(600);
    }
    // the clock in the header changes every second; hide it for stable diffs
    await page.addStyleTag({ content: '#tlania-clock, .tlania-clock { visibility: hidden !important; }' }).catch(() => {});
    await page.screenshot({ path: path.join(OUT, `${v.name}.png`), fullPage: true });
    console.log(`${v.name}: ${note || 'ok'}`);
  }
  await browser.close();
  console.log(`screenshots: ${OUT}`);
})().catch((e) => { console.error('FATAL:', e); process.exit(2); });
