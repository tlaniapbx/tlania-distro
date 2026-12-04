# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
"""Form tour of the PBX modules for the training manual: every field of a form, numbered.

For each module page (TlaniaPBX `config.php?display=...`) the whole page is captured, split into
strips no taller than STRIP_MAX pixels between two rows, and every form row (label + control) gets a
numbered red box. Next to the pictures, <slug>.json lists per strip the number, the section, the label
and the help text that TlaniaPBX itself shows in the "?" tooltip of that field, so the manual explains
each number from the product's own help.

    form_tour.py --out DIR [--pages FILE] [display ...]

MANUAL_SHOTS_URL, MANUAL_SHOTS_PW_FILE and MANUAL_SHOTS_CHROMIUM as for shots.py. A page is "display" or "display&extra=1"
(an extra query, e.g. a form that only shows after choosing a device type). --pages reads one per line
("slug<TAB>query<TAB>title<TAB>chapter"). Only GET navigation: nothing is submitted, nothing changes on the system.
"""
import argparse
import io
import json
import os
import sys
from pathlib import Path

from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parent))
import annotate  # noqa: E402
from capture import REDACT_JS, Session  # noqa: E402

STRIP_MAX = 860      # tallest strip, so a picture fits a PDF page with its caption
MARGIN = 14

ROWS_JS = r"""() => {
  const out = [];
  const sx = window.scrollX, sy = window.scrollY;
  const visible = (el) => { const r = el.getBoundingClientRect(); return r.width > 4 && r.height > 4 &&
      getComputedStyle(el).visibility !== 'hidden'; };
  const headers = [...document.querySelectorAll('h5, h4, .section-title, td.section h5')].filter(visible)
      .map(h => ({y: h.getBoundingClientRect().top + sy, text: h.textContent.replace(/\s+/g, ' ').trim()}));
  for (const tr of document.querySelectorAll('tr')) {
    if (!visible(tr)) continue;
    if (!tr.querySelector('input:not([type=hidden]), select, textarea, .chosen-container')) continue;
    if (tr.querySelector('tr')) continue;               // an outer layout row: its inner rows count
    const cells = tr.querySelectorAll(':scope > td, :scope > th');
    if (!cells.length) continue;
    const first = cells[0];
    let label = '', help = '';
    const clone = first.cloneNode(true);
    const ih = clone.querySelector('.infohelp, a.info');
    if (ih) { const sp = ih.querySelector('span'); help = sp ? sp.innerText.replace(/\s+/g, ' ').trim() : '';
              ih.remove(); }
    label = clone.innerText.replace(/\s+/g, ' ').replace(/[:?]\s*$/, '').trim();
    if (!label && cells.length === 1) continue;
    const r = tr.getBoundingClientRect();
    const y = r.top + sy;
    let section = '';
    for (const h of headers) if (h.y <= y) section = h.text;
    out.push({label, help, section, box: [r.left + sx, y, r.width, r.height]});
  }
  const h2 = document.querySelector('h2');
  return {title: h2 ? h2.innerText.replace(/\s+/g, ' ').trim() : document.title, rows: out,
          width: document.documentElement.scrollWidth, height: document.documentElement.scrollHeight};
}"""


def strips(rows, max_h=STRIP_MAX):
    """Group rows (sorted by y) into strips: each strip's span stays within max_h when it can."""
    groups, cur = [], []
    for r in rows:
        top = cur[0]["box"][1] if cur else r["box"][1]
        bottom = r["box"][1] + r["box"][3]
        if cur and bottom - top > max_h:
            groups.append(cur)
            cur = []
        cur.append(r)
    if cur:
        groups.append(cur)
    return groups


GUTTER = 44          # left margin that holds the numbers, so no badge covers a label


def draw_tour(img, boxes):
    """Red frame per box; its number in a red badge in a left gutter, centered on the box."""
    from PIL import ImageDraw
    out = Image.new("RGB", (img.width + GUTTER, img.height), (255, 255, 255))
    out.paste(img, (GUTTER, 0))
    draw = ImageDraw.Draw(out)
    font = annotate._font(16)
    for n, (x, y, w, h) in enumerate(boxes, start=1):
        x, y, w, h = int(x) + GUTTER, int(y), int(w), int(h)
        for i in range(annotate.FRAME_WIDTH):
            if w - 1 - 2 * i <= 0 or h - 1 - 2 * i <= 0:
                break
            draw.rectangle([x + i, y + i, x + w - 1 - i, y + h - 1 - i], outline=annotate.RED)
        t = str(n)
        l, tp, r, b = draw.textbbox((0, 0), t, font=font)
        bw, bh = max(annotate.BADGE_MIN, r - l + 12), annotate.BADGE_MIN
        bx, by = 6, max(0, min(img.height - bh, y + h // 2 - bh // 2))
        draw.rounded_rectangle([bx, by, bx + bw - 1, by + bh - 1], radius=5, fill=annotate.RED)
        draw.text((bx + (bw - (r - l)) / 2 - l, by + (bh - (b - tp)) / 2 - tp), t, font=font, fill=annotate.WHITE)
    return out


THEME_JS = r"""(base) => new Promise((done) => {
  // the same theme the Tlania shell puts on the PBX iframe (tlania-shell.js): attribute + three sheets
  document.documentElement.setAttribute('data-tlania-theme', 'dark');
  const sheets = ['tania-fonts.css', 'tania-tokens.css', 'tania-pbx.css'];
  let left = sheets.length;
  for (const f of sheets) {
    const l = document.createElement('link');
    l.rel = 'stylesheet'; l.href = base + '/themes/tania3/css/' + f;
    l.onload = l.onerror = () => { if (--left === 0) done(true); };
    document.head.appendChild(l);
  }
})"""


def tour(sess, slug, query, title, out, chapter=""):
    """Open the module page alone (the whole form in one page), give it the Tlania theme the shell gives
    the PBX iframe, and capture it full height."""
    base = sess.base
    page = sess.page
    page.goto(base + "/admin/config.php?display=" + query, wait_until="load")
    try:
        page.wait_for_load_state("networkidle", timeout=8000)
    except Exception:  # noqa: BLE001  a long poll is fine
        pass
    page.evaluate(THEME_JS, base)
    page.wait_for_timeout(600)
    page.evaluate(REDACT_JS)
    frame = page
    info = frame.evaluate(ROWS_JS)
    rows = sorted(info["rows"], key=lambda r: (r["box"][1], r["box"][0]))
    shot = Image.open(io.BytesIO(page.screenshot(full_page=True, type="png"))).convert("RGB")
    record = {"slug": slug, "chapter": chapter, "query": query, "title": title or info["title"], "page_title": info["title"],
              "strips": []}
    if not rows:  # a page without a form (a report, a status page): one picture of the top
        img = shot.crop((0, 0, shot.width, min(shot.height, STRIP_MAX + 40)))
        name = f"{slug}-01.png"
        annotate.save_clean(img, out / name)
        record["strips"].append({"image": name, "items": []})
    for i, grp in enumerate(strips(rows), start=1):
        top = max(0, int(min(r["box"][1] for r in grp)) - MARGIN)
        bottom = min(shot.height, int(max(r["box"][1] + r["box"][3] for r in grp)) + MARGIN)
        crop = shot.crop((0, top, shot.width, bottom))
        boxes = [(r["box"][0], r["box"][1] - top, r["box"][2], r["box"][3]) for r in grp]
        img = draw_tour(crop, boxes)
        name = f"{slug}-{i:02d}.png"
        annotate.save_clean(img, out / name)
        record["strips"].append({"image": name, "items": [
            {"number": n, "section": r["section"], "label": r["label"], "help": r["help"]}
            for n, r in enumerate(grp, start=1)]})
    (out / f"{slug}.json").write_text(json.dumps(record, indent=1, ensure_ascii=False) + "\n", encoding="utf-8")
    return record


def main(argv=None):
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("--out", required=True)
    p.add_argument("--pages")
    p.add_argument("display", nargs="*")
    a = p.parse_args(argv)
    pages = []
    if a.pages:
        for ln in Path(a.pages).read_text(encoding="utf-8").splitlines():
            if ln.strip() and not ln.startswith("#"):
                parts = ln.split("\t")
                pages.append((parts[0], parts[1], parts[2] if len(parts) > 2 else "", parts[3] if len(parts) > 3 else ""))
    pages += [(d.split("&")[0], d, "", "") for d in a.display]
    base, pw = os.environ.get("MANUAL_SHOTS_URL"), os.environ.get("MANUAL_SHOTS_PW_FILE")
    if not base or not pw:
        p.error("MANUAL_SHOTS_URL and MANUAL_SHOTS_PW_FILE are required")
    out = Path(a.out)
    out.mkdir(parents=True, exist_ok=True)
    failed = 0
    chromium = os.environ.get("MANUAL_SHOTS_CHROMIUM", "/usr/bin/chromium")
    with Session(base, os.environ.get("MANUAL_SHOTS_USER", "admin"), pw, chromium) as sess:
        for slug, query, title, chapter in pages:
            try:
                rec = tour(sess, slug, query, title, out, chapter)
                n = sum(len(s["items"]) for s in rec["strips"])
                print(f"ok {slug}: {len(rec['strips'])} strip(s), {n} field(s) — {rec['page_title']}")
            except Exception as exc:  # noqa: BLE001  report and go on with the other pages
                failed += 1
                print(f"FAIL {slug}: {exc}")
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
