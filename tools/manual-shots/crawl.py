# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
"""Menu crawl of tools/manual-shots: reads the navigation of the web interface and opens every page once.

Only links of the menu are followed (GET navigation); nothing is clicked, filled or submitted. For every
page it records the status, title, heading, PHP and JavaScript errors and the time to load. The output
holds paths only, never the address of the site.
"""
import json
import re
import time
from datetime import date
from urllib.parse import urlparse

TREE_JS = r"""() => [...document.querySelectorAll('nav.tl-nav__nav > ul > li.tl-nav__item')].map(li => ({
  name: (li.querySelector('button.tl-nav__link span') || {}).textContent?.trim() || null,
  head: (li.querySelector('a.tl-dd__head') || {getAttribute: () => null}).getAttribute('href'),
  groups: [...li.querySelectorAll('.tl-dd__group')].map(g => ({
    eyebrow: (g.querySelector('.tl-dd__eyebrow') || {}).textContent?.trim() || null,
    links: [...g.querySelectorAll('a.tl-dd__link')].map(a => ({name: a.textContent.trim(), href: a.getAttribute('href')}))
  }))
}))"""

PAGE_JS = r"""() => {
  const t = (document.body && document.body.innerText) || '';
  const h = document.querySelector('h1, h2, .tl-page-title, .tl-title');
  return {text: t.slice(0, 20000), heading: h ? h.textContent.trim().slice(0, 120) : '',
          iframes: document.querySelectorAll('iframe').length, forms: document.querySelectorAll('form').length,
          tables: document.querySelectorAll('table').length, inputs: document.querySelectorAll('input, select, textarea').length,
          loginForm: !!document.querySelector('#input_user')};
}"""

PHP_ERR = re.compile(r"(Fatal error|Parse error|Warning:|Notice:|Deprecated:|Uncaught |Stack trace|Traceback \(most recent|"
                     r"Internal Server Error|Service Unavailable|Call to undefined|Undefined (variable|index|array key))")


def norm(href):
    """Path and query only: an absolute link is cut to its path so no host is ever recorded."""
    p = urlparse(href)
    out = p.path.lstrip("/") or "index.php"
    return out + (("?" + p.query) if p.query else "")


def menu_id(path):
    m = re.search(r"[?&]menu=([A-Za-z0-9_\-]+)", path)
    return m.group(1) if m else None


MODULE_LINKS_JS = r"""() => [...document.querySelectorAll('a[href*="display="]')].map(a => [a.getAttribute('href'), a.textContent.trim().slice(0, 60)])"""


def crawl_pbx(session, messages):
    """The PBX pages are an iframe of index.php?menu=pbxadmin: open every config.php?display=... in it."""
    page = session.page
    page.goto(session.base + "/index.php?menu=pbxadmin", wait_until="load")
    page.wait_for_timeout(2500)
    frame = next((f for f in page.frames if f != page.main_frame and "config.php" in f.url), None)
    if frame is None:
        return []
    seen, order = {}, []
    for href, text in frame.evaluate(MODULE_LINKS_JS):
        key = norm(href)
        if key not in seen:
            seen[key] = text
            order.append(key)
    out = []
    for key in order:
        messages.clear()
        t0 = time.time()
        try:
            path = "/admin/" + key.split("/")[-1]
            frame.goto(session.base + path, wait_until="domcontentloaded", timeout=20000)
            try:
                frame.wait_for_load_state("load", timeout=6000)
            except Exception:  # noqa: BLE001  a page that never reports load is still read
                pass
            info = frame.evaluate(PAGE_JS)
            note = "navigation ok"
        except Exception as exc:  # noqa: BLE001
            info = {"text": "", "heading": "", "iframes": 0, "forms": 0, "tables": 0, "inputs": 0, "loginForm": False}
            note = f"navigation failed: {str(exc)[:120]}"
        m = re.search(r"display=([A-Za-z0-9_\-]+)", key)
        print(f"  pbx {m.group(1) if m else key}: {note} {int((time.time() - t0) * 1000)} ms", flush=True)
        out.append({"display": m.group(1) if m else key, "href": "admin/" + key.split("/")[-1], "link_text": seen[key],
                    "heading": info["heading"], "forms": info["forms"], "tables": info["tables"], "inputs": info["inputs"],
                    "php_errors": sorted({x.group(0) for x in PHP_ERR.finditer(info["text"])}),
                    "js_errors": [f"{k}: {v}" for k, v in messages][:5], "note": note, "ms": int((time.time() - t0) * 1000)})
    return out


def run(session, json_path):
    page = session.page
    page.goto(session.base + "/index.php", wait_until="load")
    tree = page.evaluate(TREE_JS)
    for cat in tree:
        cat["head"] = norm(cat["head"]) if cat["head"] else None
        for g in cat["groups"]:
            g["links"] = [{"name": l["name"], "href": norm(l["href"])} for l in g["links"] if menu_id(l["href"] or "")]
    hrefs = []
    for cat in tree:
        for h in [cat["head"]] + [l["href"] for g in cat["groups"] for l in g["links"]]:
            if h and menu_id(h) and h not in hrefs:
                hrefs.append(h)
    messages = []
    page.on("console", lambda m: messages.append(("console", m.text[:200])) if m.type == "error" else None)
    page.on("pageerror", lambda e: messages.append(("pageerror", str(e)[:200])))
    pages = []
    for href in hrefs:
        messages.clear()
        t0 = time.time()
        status = None
        try:
            resp = page.goto(session.base + "/" + href, wait_until="load", timeout=45000)
            status = resp.status if resp else None
            try:
                page.wait_for_load_state("networkidle", timeout=6000)
            except Exception:  # noqa: BLE001
                pass
            info = page.evaluate(PAGE_JS)
            err = "navigation ok"
        except Exception as exc:  # noqa: BLE001
            info = {"text": "", "heading": "", "iframes": 0, "forms": 0, "tables": 0, "inputs": 0, "loginForm": False}
            err = f"navigation failed: {str(exc)[:120]}"
        php = sorted({m.group(0) for m in PHP_ERR.finditer(info["text"])})
        pages.append({
            "href": href, "menu": menu_id(href), "status": status, "title": page.title(), "heading": info["heading"],
            "iframes": info["iframes"], "forms": info["forms"], "tables": info["tables"], "inputs": info["inputs"],
            "php_errors": php, "js_errors": [f"{k}: {v}" for k, v in messages][:5],
            "session_lost": info["loginForm"], "note": err, "ms": int((time.time() - t0) * 1000),
        })
        if info["loginForm"]:
            session.login()
    pbx = crawl_pbx(session, messages)
    out = {"generated": date.today().isoformat(), "tree": tree, "pages": pages, "pbx_modules": pbx}
    from pathlib import Path
    Path(json_path).parent.mkdir(parents=True, exist_ok=True)
    Path(json_path).write_text(json.dumps(out, indent=1, ensure_ascii=False) + "\n", encoding="utf-8")
    bad = [p for p in pages if p["php_errors"] or (p["status"] or 0) >= 400 or p["session_lost"] or p["note"] != "navigation ok"]
    bad += [p for p in pbx if p["php_errors"] or p["note"] != "navigation ok"]
    print(f"crawl: {len(tree)} menus, {len(pages)} pages, {len(pbx)} PBX module pages, {len(bad)} with a problem -> {json_path}")
    return 0
