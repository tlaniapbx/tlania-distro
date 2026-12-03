#!/usr/bin/env python3
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
"""Build the Tlania manual as a themed PDF (T2 of odd/tasks/tlania-manual-ui.md).

Run it through tools/manual-pdf/build.sh, which prepares the pinned venv. Pages: the pages linked
from README.md of the manual directory, in that order, then the numbered pages of ui/ not listed
there, then ui/FALLAS.md when it exists. README.md itself is the first chapter ("Presentacion").
"""
import argparse
import datetime
import hashlib
import html
import ipaddress
import os
import random
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

import markdown
from markdown.extensions.toc import slugify as md_slugify
from pygments.style import Style
from pygments.token import (Comment, Error, Generic, Keyword, Name, Number, Operator, String, Token)
from pygments.formatters import HtmlFormatter
from weasyprint import CSS, HTML
from weasyprint.text.fonts import FontConfiguration

HERE = Path(__file__).resolve().parent
LINK_RE = re.compile(r"\]\(([^)\s#]+\.md)(?:#[^)]*)?\)")


class TlaniaLight(Style):
    """Pygments style in the light palette of the Tlania theme."""
    background_color = "#eef3ef"
    styles = {
        Token: "#13262a",
        Comment: "italic #536763",
        Keyword: "bold #086f6b",
        Keyword.Type: "#12505a",
        Operator: "#3f5450",
        String: "#8a4f12",
        Number: "#963fca",
        Name.Builtin: "#14613a",
        Name.Function: "#12505a",
        Name.Class: "bold #12505a",
        Name.Variable: "#9f2c27",
        Name.Tag: "bold #086f6b",
        Name.Attribute: "#14613a",
        Generic.Prompt: "bold #536763",
        Generic.Output: "#3f5450",
        Generic.Heading: "bold #086f6b",
        Generic.Deleted: "#9f2c27",
        Generic.Inserted: "#14613a",
        Error: "#9f2c27",
    }


def die(msg: str, code: int = 1) -> "None":
    print(f"build.py: {msg}", file=sys.stderr)
    raise SystemExit(code)


def slug(text: str) -> str:
    return md_slugify(text, "-")


# ----------------------------------------------------------------------------- page discovery
def discover(manual: Path) -> list[Path]:
    readme = manual / "README.md"
    if not readme.is_file():
        die(f"{readme} not found")
    pages = [readme]
    seen = {readme.resolve()}

    def add(p: Path) -> None:
        r = p.resolve()
        if r not in seen and p.is_file():
            seen.add(r)
            pages.append(p)

    for m in LINK_RE.finditer(readme.read_text(encoding="utf-8")):
        target = (manual / m.group(1)).resolve()
        if target.name in ("TRACE.md", "README.md"):
            continue
        if manual.resolve() in target.parents:
            add(target)
    ui = manual / "ui"
    if ui.is_dir():
        for p in sorted(ui.glob("[0-9][0-9]-*.md")):
            add(p)
        add(ui / "FALLAS.md")
    return pages


# ----------------------------------------------------------------------------- markdown to html
def render_page(path: Path, prefix: str, md_ids: dict, is_readme: bool):
    text = path.read_text(encoding="utf-8")
    if is_readme:
        text = re.sub(r"^# .*$", "# Presentación", text, count=1, flags=re.M)

    def sl(value, sep, *_):
        return f"{prefix}-{md_slugify(value, sep)}"

    md = markdown.Markdown(
        extensions=["tables", "fenced_code", "attr_list", "sane_lists", "codehilite", "toc"],
        extension_configs={
            "codehilite": {"css_class": "codehilite", "guess_lang": False, "noclasses": False},
            "toc": {"slugify": sl},
        },
    )
    body = md.convert(text)
    heads = []

    def walk(tokens):
        for t in tokens:
            heads.append((t["level"], t["id"], html.unescape(re.sub(r"<[^>]+>", "", t["name"]))))
            walk(t.get("children", []))

    walk(md.toc_tokens)
    md_ids[path.resolve()] = {h[1] for h in heads}
    return body, heads


def callout_class(strong: str) -> str:
    s = strong.lower()
    if re.search(r"peligro|riesgo|cuidado|no use|error", s):
        return "danger"
    if re.search(r"advertencia|importante|atenci|versión alfa|alfa|precauci|aviso", s):
        return "warn"
    if re.search(r"listo|resultado|correcto", s):
        return "ok"
    return ""


def transform(body: str, path: Path, ctx: dict) -> str:
    """Rewrite links, images, callouts and number figures of one rendered page."""
    page_dir = path.resolve().parent
    pages = ctx["pages"]
    chap_id = ctx["chap_id"]
    ids = ctx["ids"]
    stats = ctx["stats"]

    def link(m):
        attrs, inner = m.group(1), m.group(2)
        hm = re.search(r'href="([^"]*)"', attrs)
        if not hm:
            return m.group(0)
        href = html.unescape(hm.group(1))
        if re.match(r"(https?:|mailto:)", href):
            return f'<a class="ext" href="{html.escape(href)}">{inner}</a>'
        if href.startswith("#"):
            frag = href[1:]
            tid = f"{chap_id[path.resolve()]}-{md_slugify(frag, '-')}"
            if tid in ids.get(path.resolve(), set()):
                return f'<a href="#{tid}">{inner}</a>'
            stats["unresolved"] += 1
            return f'<a href="#{chap_id[path.resolve()]}">{inner}</a>'
        base, _, frag = href.partition("#")
        target = (page_dir / base).resolve()
        if target in chap_id:
            tid = chap_id[target]
            if frag:
                cand = f"{tid}-{md_slugify(frag, '-')}"
                if cand in ids.get(target, set()):
                    tid = cand
                else:
                    stats["unresolved"] += 1
            title = ctx["titles"][target]
            plain = re.sub(r"<[^>]+>", "", inner).strip()
            if plain.endswith(".md") or plain.endswith(".md`"):
                inner = html.escape(title)
            return f'<a href="#{tid}">{inner}</a>'
        stats["unlinked"] += 1
        plain = re.sub(r"<[^>]+>", "", inner)
        return plain if not plain.endswith(".md") else html.escape(Path(base).stem)

    body = re.sub(r"<a ([^>]*)>(.*?)</a>", link, body, flags=re.S)

    def resolve_img(src: str) -> str:
        src = html.unescape(src)
        if re.match(r"(https?:|data:)", src):
            die(f"{path}: remote image {src} is not allowed")
        f = (page_dir / src).resolve()
        if not f.is_file():
            die(f"{path}: image not found: {src} (looked for {f})")
        stats["images"].add(f)
        return f.as_uri()

    def img_parts(tag: str):
        am = re.search(r'alt="([^"]*)"', tag)
        sm = re.search(r'src="([^"]*)"', tag)
        if not sm:
            die(f"{path}: image tag without src")
        return (am.group(1) if am else ""), resolve_img(sm.group(1))

    def fig(m):
        alt, uri = img_parts(m.group(1))
        ctx["fig"] += 1
        n = ctx["fig"]
        return (f'<figure id="fig-{n}"><img alt="{alt}" src="{uri}"/>'
                f'<figcaption><span class="fig">Figura {n}.</span>{alt}</figcaption></figure>')

    body = re.sub(r"<p>\s*(<img [^>]*/?>)\s*</p>", fig, body)

    def inline_img(m):
        if 'src="file:' in m.group(0):
            return m.group(0)
        alt, uri = img_parts(m.group(0))
        return f'<img alt="{alt}" src="{uri}"/>'

    body = re.sub(r"<img [^>]*/?>", inline_img, body)

    def quote(m):
        cls = callout_class(m.group(1))
        return f'<blockquote class="{cls}"><p><strong>{m.group(1)}</strong>' if cls else m.group(0)

    body = re.sub(r"<blockquote>\s*<p><strong>([^<]+)</strong>", quote, body)
    return body


# ----------------------------------------------------------------------------- document assembly
def number_headings(body: str, chap_no: int, nums: dict) -> str:
    sec = {"n": 0}

    def h2(m):
        sec["n"] += 1
        label = f"{chap_no}.{sec['n']}"
        nums[m.group(1)] = label
        return f'<h2 id="{m.group(1)}"><span class="num">{label}</span>{m.group(2)}</h2>'

    return re.sub(r'<h2 id="([^"]+)">(.*?)</h2>', h2, body, flags=re.S)


COVER_DEFAULT = {"kicker": "Manual de usuario", "title": "Manual de Tlania", "footer": "Manual",
                 "subtitle": "Central telefónica IP de software libre, en español, con Asterisk 24 LTS sobre Debian 13."}


def build_html(manual: Path, pages: list[Path], version: str, date: str, repo: Path,
               cover_text: dict | None = None):
    cover_text = {**COVER_DEFAULT, **(cover_text or {})}
    ctx = {"pages": pages, "chap_id": {}, "ids": {}, "titles": {}, "fig": 0,
           "stats": {"unresolved": 0, "unlinked": 0, "images": set()}}
    for i, p in enumerate(pages):
        ctx["chap_id"][p.resolve()] = f"ch{i:02d}"
    rendered = []
    for i, p in enumerate(pages):
        body, heads = render_page(p, ctx["chap_id"][p.resolve()], ctx["ids"], i == 0)
        title = heads[0][2] if heads else p.stem
        ctx["titles"][p.resolve()] = title
        rendered.append((p, body, heads))

    chapters, toc = [], []
    for i, (p, body, heads) in enumerate(rendered):
        cid = ctx["chap_id"][p.resolve()]
        body = transform(body, p, ctx)
        title = ctx["titles"][p.resolve()]
        # the page H1 becomes the chapter title inside the opener
        n = i  # chapter 0 is the presentation
        label = "Presentación" if i == 0 else f"Capítulo {n}"
        nums: dict = {}
        body = number_headings(body, n, nums) if i else body
        m = re.search(r'<h1 id="([^"]+)">(.*?)</h1>', body, flags=re.S)
        if not m:
            die(f"{p}: the page has no level 1 heading")
        h1_id, h1_html = m.group(1), m.group(2)
        body = body.replace(m.group(0), "", 1)
        opener = (f'<div class="opener"><span class="label">{html.escape(label)}</span>'
                  f'<h1 id="{h1_id}">{h1_html}</h1></div>')
        chapters.append(f'<section class="chapter" id="{cid}">{opener}{body}</section>')
        # table of contents: chapter and level 2 headings
        toc.append(f'<li class="ch"><a href="#{h1_id}">'
                   + (f'<span class="num">{n}</span>' if i else "")
                   + f'{h1_html}</a></li>')
        for level, hid, name in heads[1:]:
            if level == 2:
                num = nums.get(hid, "")
                toc.append(f'<li class="sec"><a href="#{hid}"><span class="num">{html.escape(num)}</span>{html.escape(name)}</a></li>')

    alfa = "alpha" in version.lower() or "alfa" in version.lower()
    cover = f"""
<section class="cover">
  <div class="ribbon top"><span></span><span></span><span></span><span></span><span></span><span></span></div>
  <img class="wordmark" alt="Tlania" src="{(HERE / 'assets/brand/tlania-wordmark-light.svg').as_uri()}"/>
  <div class="kicker">{html.escape(cover_text["kicker"])}</div>
  <h1>{html.escape(cover_text["title"])}</h1>
  <div class="subtitle">{html.escape(cover_text["subtitle"])}</div>
  <div class="meta">Versión {html.escape(version)} &middot; {html.escape(date)}
    {'<span class="note">Versión alfa: prueba de concepto, no apta para producción.</span>' if alfa else ''}
  </div>
  <div class="ribbon bottom"><span></span><span></span><span></span><span></span><span></span><span></span></div>
</section>"""
    toc_html = f'<section class="toc"><h1 class="toc-title">Contenido</h1><ol>{"".join(toc)}</ol></section>'
    style = f'body {{ string-set: footer "Tlania {version} \\00B7  {cover_text["footer"]}"; }}'
    fmt = HtmlFormatter(style=TlaniaLight, cssclass="codehilite")
    doc = (f'<!DOCTYPE html><html lang="es"><head><meta charset="utf-8"/>'
           f'<title>{html.escape(cover_text["title"])} {html.escape(version)}</title>'
           f'<meta name="author" content="Tlania"/>'
           f'<meta name="description" content="{html.escape(cover_text["kicker"])} de Tlania {html.escape(version)}"/>'
           f'<meta name="generator" content="tools/manual-pdf"/>'
           f'<meta name="dcterms.created" content="{date}T00:00:00+00:00"/>'
           f'<meta name="dcterms.modified" content="{date}T00:00:00+00:00"/>'
           f'<style>{style}</style><style>{fmt.get_style_defs(".codehilite")}</style></head>'
           f'<body>{cover}{toc_html}{"".join(chapters)}</body></html>')
    return doc, ctx


def default_version(manual: Path) -> str:
    m = re.search(r"^# .*?(\d+\.\d+\.\d+[-\w.]*)", (manual / "README.md").read_text(encoding="utf-8"), flags=re.M)
    return m.group(1) if m else "0.0.0"


def default_date(repo: Path) -> str:
    try:
        out = subprocess.run(["git", "-C", str(repo), "log", "-1", "--format=%cs"], capture_output=True, text=True, timeout=20)
        if out.returncode == 0 and re.match(r"\d{4}-\d{2}-\d{2}$", out.stdout.strip()):
            return out.stdout.strip()
    except Exception:
        pass
    return datetime.date.today().isoformat()


def build(args) -> Path:
    manual = Path(args.manual_dir).resolve()
    pages = discover(manual)
    version = args.version or default_version(manual)
    date = args.date or default_date(Path(args.repo))
    cover_text = {k: getattr(args, k) for k in ("title", "kicker", "subtitle", "footer")
                  if getattr(args, k, None)}
    doc, ctx = build_html(manual, pages, version, date, Path(args.repo), cover_text)
    out = Path(args.out) if args.out else manual / "Tlania-manual.pdf"
    out.parent.mkdir(parents=True, exist_ok=True)
    ident = hashlib.sha256(doc.encode("utf-8")).digest()[:16]
    # fontTools stamps head.modified with the current time unless SOURCE_DATE_EPOCH is set
    os.environ["SOURCE_DATE_EPOCH"] = str(int(datetime.datetime.fromisoformat(date + "T00:00:00+00:00").timestamp()))
    random.seed(ident)  # WeasyPrint draws the random prefix of each font subset: same input, same bytes
    fonts = FontConfiguration()  # needed for the @font-face rules of manual.css to take effect
    HTML(string=doc, base_url=str(manual) + "/").write_pdf(
        str(out), stylesheets=[CSS(filename=str(HERE / "manual.css"), font_config=fonts)],
        font_config=fonts, pdf_identifier=ident, pdf_tags=True)
    st = ctx["stats"]
    print(f"built {out} ({out.stat().st_size} bytes): {len(pages)} chapters, {ctx['fig']} figures, "
          f"{len(st['images'])} image files, {st['unlinked']} repository links turned into text, "
          f"{st['unresolved']} unresolved fragments")
    return out


# ----------------------------------------------------------------------------- checks
def run(cmd):
    return subprocess.run(cmd, capture_output=True, text=True)


def check(pdf: Path, args) -> int:
    from pypdf import PdfReader
    errors = []
    info = run(["pdfinfo", str(pdf)])
    if info.returncode != 0:
        die(f"pdfinfo failed on {pdf}")
    pages = int(re.search(r"^Pages:\s+(\d+)", info.stdout, flags=re.M).group(1))
    title = re.search(r"^Title:\s+(.+)$", info.stdout, flags=re.M)
    print(f"check: {pages} pages, title {'set' if title else 'MISSING'}")
    if pages < 3:
        errors.append("fewer than 3 pages")
    if not title:
        errors.append("no PDF title")

    def count(o):
        return sum(count(x) if isinstance(x, list) else 1 for x in o)

    reader = PdfReader(str(pdf))
    marks = count(reader.outline)
    print(f"check: {marks} bookmarks")
    if marks < 3:
        errors.append("outline (bookmarks) missing or too small")

    fonts = run(["pdffonts", str(pdf)]).stdout.splitlines()[2:]
    notemb = [f for f in fonts if f.split()[-5] != "yes"]
    print(f"check: {len(fonts)} fonts, {len(notemb)} not embedded")
    if not fonts or notemb:
        errors.append("a font is not embedded")

    text = run(["pdftotext", "-layout", str(pdf), "-"]).stdout
    manual = Path(args.manual_dir).resolve()
    audit_dir = args.audit_dir
    if not audit_dir:
        audit_dir = os.environ.get("TLANIA_AUDIT_DIR") or str(Path.home() / "tlania-lab" / "audit")
    terms, allow = Path(audit_dir) / "audit-terms.txt", Path(audit_dir) / "audit-allow.txt"

    # IPv4 in the text: host networks (RFC 1918, shared 100.64/10, link-local) never, unless they are in a
    # documentation range or in the reviewed allow list; and nothing that the Markdown does not contain.
    reviewed = []
    if allow.is_file():
        for line in allow.read_text(encoding="utf-8").splitlines():
            parts = line.split("\t")
            if len(parts) >= 2 and parts[0] == "IP_PRIVATE":
                reviewed.append(re.compile(parts[1]))
    docs_nets = [ipaddress.ip_network(n) for n in ("192.0.2.0/24", "198.51.100.0/24", "203.0.113.0/24")]
    host_nets = [ipaddress.ip_network(n) for n in ("10.0.0.0/8", "172.16.0.0/12", "192.168.0.0/16", "100.64.0.0/10", "169.254.0.0/16")]
    src_ips = set()
    for pg in manual.rglob("*.md"):
        src_ips |= set(re.findall(r"\b\d{1,3}(?:\.\d{1,3}){3}\b", pg.read_text(encoding="utf-8")))
    bad_priv = new_ip = 0
    for ip in set(re.findall(r"\b\d{1,3}(?:\.\d{1,3}){3}\b", text)):
        try:
            a = ipaddress.IPv4Address(ip)
        except ValueError:
            continue
        if any(a in n for n in host_nets) and not any(a in n for n in docs_nets) and not any(r.search(ip) for r in reviewed):
            bad_priv += 1
        elif ip not in src_ips:
            new_ip += 1
    print(f"check: IPv4 addresses in the text: {bad_priv} private and not reviewed, {new_ip} not in the sources")
    if bad_priv:
        errors.append("a private IPv4 address is in the PDF text (ipv4)")
    if new_ip:
        errors.append("an IPv4 address in the PDF text is not in the Markdown sources (ipv4)")

    # personal-data audit (tools/audit-personal-data.sh): the text may not have more findings per class than the
    # Markdown it comes from, and the lab classes must be zero
    script = Path(args.repo) / "tools" / "audit-personal-data.sh"
    if terms.is_file() and script.is_file():
        def counts(tree: Path, label: str) -> dict:
            cmd = ["bash", str(script), "--tree", str(tree), "--terms", str(terms), "--label", label]
            if allow.is_file():
                cmd += ["--allow", str(allow)]
            res = run(cmd)
            return {m.group(1): int(m.group(2)) for m in re.finditer(r"SUMMARY %s (\S+) findings=(\d+)" % re.escape(label), res.stdout + res.stderr)}

        tmp = Path(tempfile.mkdtemp(prefix="manual-pdf-audit."))
        try:
            (tmp / "pdf").mkdir()
            (tmp / "md").mkdir()
            (tmp / "pdf" / "manual.txt").write_text(text, encoding="utf-8")
            for pg in manual.rglob("*.md"):
                dst = tmp / "md" / pg.relative_to(manual)
                dst.parent.mkdir(parents=True, exist_ok=True)
                shutil.copyfile(pg, dst)
            got, base = counts(tmp / "pdf", "pdf"), counts(tmp / "md", "md")
            worse = sorted(c for c, n in got.items() if c != "TOTAL" and n > base.get(c, 0))
            lab = sorted(c for c, n in got.items() if c in ("LAB-IP", "LAB-HOST", "PVE", "HOME") and n > 0)
            print(f"check: personal-data audit: text {got.get('TOTAL', 0)} findings, Markdown {base.get('TOTAL', 0)} (values are never printed)")
            if worse or lab:
                errors.append("the personal-data audit of the PDF text has findings beyond the Markdown: " + ", ".join(worse + lab))
        finally:
            shutil.rmtree(tmp, ignore_errors=True)
    else:
        print("check: personal-data audit skipped (term list not available)")

    for e in errors:
        print(f"check FAILED: {e}", file=sys.stderr)
    print("check: OK" if not errors else f"check: {len(errors)} problem(s)")
    return 1 if errors else 0


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--repo", required=True, help="repository root (set by build.sh)")
    ap.add_argument("--manual-dir", default=None, help="directory with README.md and the pages (default docs/manual)")
    ap.add_argument("--out", default=None, help="PDF to write (default MANUAL_DIR/Tlania-manual.pdf)")
    ap.add_argument("--version", default=None, help="version on the cover (default from README.md)")
    ap.add_argument("--date", default=None, help="date on the cover, YYYY-MM-DD (default: date of HEAD)")
    ap.add_argument("--title", default=None, help="cover title (default: Manual de Tlania)")
    ap.add_argument("--kicker", default=None, help="line above the cover title (default: Manual de usuario)")
    ap.add_argument("--subtitle", default=None, help="line under the cover title")
    ap.add_argument("--footer", default=None, help="word in the running footer (default: Manual)")
    ap.add_argument("--check", action="store_true", help="verify the PDF after the build")
    ap.add_argument("--check-only", metavar="FILE", help="verify an existing PDF and exit")
    ap.add_argument("--audit-dir", default=None, help="directory with audit-terms.txt and audit-allow.txt")
    args = ap.parse_args()
    if args.manual_dir is None:
        args.manual_dir = str(Path(args.repo) / "docs" / "manual")
    if args.check_only:
        return check(Path(args.check_only), args)
    pdf = build(args)
    return check(pdf, args) if args.check else 0


if __name__ == "__main__":
    sys.exit(main())
