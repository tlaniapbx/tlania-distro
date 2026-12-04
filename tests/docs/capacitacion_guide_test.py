#!/usr/bin/env python3
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
"""Structure checks of the training guide (docs/capacitacion), as its ESTILO.md describes it.

    python3 -I tests/docs/capacitacion_guide_test.py [GUIDE_DIR]

- every page lives in a NN-part/ folder, has the SPDX header, exactly one "# " title, at most 300
  lines and the navigation footer; the README links every page, in folder order, exactly once;
- each part has its 00-*.md index, whose "## En esta parte" lists the other pages of the part in order;
- every relative link and image exists;
- every module page (not 00-*.md and not 00-antes-de-empezar/) has at least one image;
- the numbered list right below an image has as many items as the image's sidecar has boxes
  (img/<area>/<slug>.json "strips", or <image>.json "boxes"); images without a sidecar, or whose
  sidecar records no items, are skipped.
Prints one line per failure and exits 1 when any check fails.
"""
import json
import re
import sys
from pathlib import Path

GUIDE = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).resolve().parents[2] / "docs/capacitacion"
MAX_LINES = 300
NO_IMAGES_NEEDED = {"00-antes-de-empezar"}
LINK_RE = re.compile(r"\]\(([^)#\s]+)(?:#[^)]*)?\)")
IMG_RE = re.compile(r"^!\[[^\]]*\]\(([^)]+)\)")
fails = []


def fail(msg):
    fails.append(msg)
    print("FAIL", msg)


def sidecar_count(img: Path):
    own = img.with_suffix(".json")
    if own.is_file():
        try:
            data = json.loads(own.read_text(encoding="utf-8"))
        except ValueError:
            fail(f"{own}: sidecar is not valid JSON")
            return None
        if isinstance(data, dict) and isinstance(data.get("boxes"), list):
            return len(data["boxes"])
    for js in sorted(img.parent.glob("*.json")):
        try:
            data = json.loads(js.read_text(encoding="utf-8"))
        except ValueError:
            continue
        for strip in data.get("strips", []) if isinstance(data, dict) else []:
            if strip.get("image") == img.name:
                return len(strip.get("items", [])) or None  # a page without form fields records no items
    return None


def list_after(lines, i):
    """Number of items of the ordered list that starts right after line i (blank lines allowed)."""
    j = i + 1
    while j < len(lines) and not lines[j].strip():
        j += 1
    n = 0
    while j < len(lines):
        ln = lines[j]
        if re.match(r"\d+\. ", ln):
            n += 1
        elif ln.strip() and not ln.startswith((" ", "\t")):
            break
        elif not ln.strip():
            k = j + 1
            while k < len(lines) and not lines[k].strip():
                k += 1
            if k >= len(lines) or not re.match(r"\d+\. |\s", lines[k]):
                break
        j += 1
    return n


parts = sorted(d for d in GUIDE.iterdir() if d.is_dir() and re.match(r"\d\d-", d.name))
if not parts or not (GUIDE / "README.md").is_file():
    fail(f"{GUIDE}: no NN-part/ folders or no README.md; is this the guide directory?")
all_pages = []
for part in parts:
    pages = sorted(part.glob("*.md"))
    idx = [p for p in pages if p.name.startswith("00-")]
    if len(idx) != 1:
        fail(f"{part.name}: needs exactly one 00-*.md index, found {len(idx)}")
        continue
    index_text = idx[0].read_text(encoding="utf-8")
    if "## En esta parte" not in index_text:
        fail(f"{idx[0].relative_to(GUIDE)}: missing '## En esta parte'")
        index_text = "## En esta parte"
    listed = re.findall(r"\]\(([^)]+\.md)\)", index_text.split("## En esta parte", 1)[1].split("\n---", 1)[0])
    expected = [p.name for p in pages if p != idx[0]]
    if listed != expected:
        fail(f"{idx[0].relative_to(GUIDE)}: 'En esta parte' lists {listed}, folder has {expected}")
    if (part / "README.md").exists():
        fail(f"{part.name}/README.md: parts use 00-*.md, the PDF skips README.md")
    all_pages += [idx[0]] + [p for p in pages if p != idx[0]]

readme = (GUIDE / "README.md").read_text(encoding="utf-8") if (GUIDE / "README.md").is_file() else ""
if "## Contenido" not in readme:
    fail("README.md: missing '## Contenido'")
readme_links = [(GUIDE / m).resolve() for m in LINK_RE.findall(readme.split("## Contenido", 1)[-1])]
want = [p.resolve() for p in all_pages]
if readme_links != want:
    missing = sorted(str(p.relative_to(GUIDE.resolve())) for p in set(want) - set(readme_links))
    extra = sorted(str(p) for p in set(readme_links) - set(want))
    fail(f"README.md 'Contenido' must link every page once, in folder order "
         f"(missing: {missing[:5]}, not a page: {extra[:5]}, same set but other order: {not missing and not extra})")

for page in all_pages:
    rel = page.relative_to(GUIDE)
    text = page.read_text(encoding="utf-8")
    lines = text.split("\n")
    if not text.startswith("<!--\nSPDX-FileCopyrightText:"):
        fail(f"{rel}: missing SPDX header")
    if sum(1 for ln in lines if ln.startswith("# ")) != 1:
        fail(f"{rel}: needs exactly one '# ' title")
    if len(lines) > MAX_LINES:
        fail(f"{rel}: {len(lines)} lines (max {MAX_LINES})")
    footer = [ln for ln in lines if ln.strip()][-1:]
    if not footer or "[Inicio](../README.md)" not in footer[0]:
        fail(f"{rel}: missing navigation footer")
    body = [ln.strip() for ln in lines if ln.strip()]
    if len(body) < 2 or body[-2] != "---":
        fail(f"{rel}: the '---' line must come right before the navigation footer")
    for target in LINK_RE.findall(text):
        if re.match(r"[a-z]+:", target):
            continue
        if not (page.parent / target).exists():
            fail(f"{rel}: broken link {target}")
    images = [(i, IMG_RE.match(ln).group(1)) for i, ln in enumerate(lines) if IMG_RE.match(ln)]
    if not images and not page.name.startswith("00-") and page.parent.name not in NO_IMAGES_NEEDED:
        fail(f"{rel}: module page without images")
    for i, target in images:
        img = page.parent / target
        if not img.is_file():
            continue
        want = sidecar_count(img)
        if want is None:
            continue
        got = list_after(lines, i)
        if got != want:
            fail(f"{rel}:{i + 1}: {img.name} has {want} boxes, the list below it has {got} items")

print(f"capacitacion_guide_test: {len(all_pages)} pages, {len(fails)} failures")
sys.exit(1 if fails else 0)
