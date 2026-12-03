#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# shellcheck disable=SC2015  # ok/bad always return 0; literal patterns and counts in the checks
# manual_pdf_test.sh: tools/manual-pdf/build.sh builds a themed PDF from a manual (T2 of
# odd/tasks/tlania-manual-ui.md).
#   bash tests/manual-pdf/manual_pdf_test.sh
# Builds tests/manual-pdf/fixture (copied to a scratch directory, with a generated PNG) and
# asserts on the PDF: page count, title, outline, embedded fonts, an image, the figure caption,
# the table of contents with page numbers, link rewriting, and that --check fails on a private
# IPv4 address or on a missing image. Needs python3 with venv and pip (the pinned requirements
# are installed into a cache venv the first time, which needs network) and poppler-utils;
# prints SKIP and exits 0 when they are not available.
d=$(cd "$(dirname "$0")/../.." && pwd)
pass=0; failed=0
ok() { pass=$((pass + 1)); echo "ok   - $1"; }
bad() { failed=$((failed + 1)); echo "FAIL - $1"; }

for c in python3 pdfinfo pdffonts pdftotext pdfimages; do
    command -v "$c" > /dev/null || { echo "SKIP: $c not available"; exit 0; }
done
build=$d/tools/manual-pdf/build.sh
[ -x "$build" ] || { bad "tools/manual-pdf/build.sh is missing or not executable"; echo "manual_pdf_test: $pass passed, $failed failed"; exit 1; }
py=$("$build" --print-python 2> /dev/null) || { echo "SKIP: cannot prepare the Python environment (no network?)"; exit 0; }

W=$(mktemp -d "${TMPDIR:-/tmp}/manual-pdf-test.XXXXXX")
trap 'rm -rf "$W"' EXIT
mkdir -p "$W/m/img/ui"
cp -r "$d/tests/manual-pdf/fixture/." "$W/m/"
"$py" -I - "$W/m/img/ui/pantalla.png" << 'PY'
import sys
from PIL import Image, ImageDraw
im = Image.new("RGB", (800, 450), (240, 244, 246))
dr = ImageDraw.Draw(im)
for i, x in enumerate((60, 300, 540), 1):
    dr.rectangle((x, 80, x + 200, 200), outline=(200, 30, 30), width=4)
im.save(sys.argv[1])
PY

out=$W/test.pdf
log=$W/build.log
"$build" --manual-dir "$W/m" --out "$out" --version 0.0.1-test --date 2026-01-02 --check > "$log" 2>&1
rc=$?
[ "$rc" = 0 ] && [ -s "$out" ] && ok "build and --check succeed on the fixture" || { bad "build rc=$rc: $(tail -5 "$log" | tr '\n' ' ')"; echo "manual_pdf_test: $pass passed, $failed failed"; exit 1; }

pages=$(pdfinfo "$out" | awk '/^Pages:/ {print $2}')
[ "${pages:-0}" -ge 5 ] && ok "the PDF has a cover, a table of contents and the chapters ($pages pages)" || bad "pages=$pages"
pdfinfo "$out" | grep -q '^Title:.*Manual' && ok "the PDF title is set" || bad "no PDF title"
pdfinfo "$out" | grep -qi '^Producer:' && ok "producer present" || bad "no producer"

# --title, --kicker, --subtitle and --footer change the cover, the PDF title and the footer
out2=$W/cover.pdf
"$build" --manual-dir "$W/m" --out "$out2" --version 0.0.1-test --date 2026-01-02 --title "Guía de prueba" \
    --kicker "Capacitación" --subtitle "Subtítulo de prueba" --footer "Guía" > "$W/build2.log" 2>&1
pdfinfo "$out2" | grep -q '^Title:.*Guía de prueba' && ok "--title sets the PDF title" || bad "--title: $(pdfinfo "$out2" 2>&1 | grep Title)"
t1=$(pdftotext -f 1 -l 1 "$out2" - 2> /dev/null | tr '\n' ' ')
case $t1 in *"Guía de prueba"*"Subtítulo de prueba"*) ok "the cover shows the title and the subtitle" ;; *) bad "cover text: $t1" ;; esac
# the kicker is letter-spaced on the cover: compare without spaces
case $(printf '%s' "$t1" | tr -d ' ' | tr '[:lower:]' '[:upper:]') in *"CAPACITACIÓN"*|*"CAPACITACION"*) ok "the cover shows the kicker" ;; *) bad "no kicker on the cover" ;; esac
pdftotext -f 3 -l 3 "$out2" - 2> /dev/null | grep -q "Guía" && ok "--footer changes the running footer" || bad "footer word missing"
pdftotext -f 1 -l 1 "$out" - 2> /dev/null | grep -q "Manual de Tlania" && ok "without the options the cover is unchanged" || bad "default cover changed"

n=$("$py" -I - "$out" << 'PY'
import sys
from pypdf import PdfReader
r = PdfReader(sys.argv[1])
def count(o):
    return sum(count(x) if isinstance(x, list) else 1 for x in o)
print(count(r.outline))
PY
)
[ "${n:-0}" -ge 6 ] && ok "the outline (bookmarks) has $n entries" || bad "outline entries: $n"

notemb=$(pdffonts "$out" | awk 'NR > 2 && $(NF-4) != "yes" {c++} END {print c + 0}')
[ "$notemb" = 0 ] && [ "$(pdffonts "$out" | wc -l)" -gt 2 ] && ok "every font is embedded" || bad "fonts not embedded: $notemb"
pdffonts "$out" | grep -qiE 'Inter|SpaceGrotesk|Space.Grotesk|IBMPlexMono|IBM.Plex' && ok "the Tlania fonts are the ones used" || bad "Tlania fonts not found in the PDF"

[ "$(pdfimages -list "$out" | awk 'NR > 2' | wc -l)" -ge 1 ] && ok "the PDF carries the figure and the cover logo as images" || bad "no image in the PDF"

txt=$W/out.txt
pdftotext -layout "$out" "$txt"
grep -q 'Figura 1' "$txt" && grep -q 'Pantalla de inicio con tres elementos marcados' "$txt" && ok "the figure has its numbered caption" || bad "no figure caption"
grep -qE 'Contenido|Índice' "$txt" && grep -E 'Introducción.*[0-9]+$' "$txt" | grep -q '[.…]' && ok "the table of contents lists the chapters with page numbers" || bad "no table of contents with page numbers"
grep -q 'configuración, teléfono, año' "$txt" && ok "accents and eñes survive" || bad "accents lost"
! grep -q '\.md' "$txt" && ok "no *.md link text or target is left in the text" || bad "a .md name leaked into the PDF text"
grep -q '0.0.1-test' "$txt" && grep -q '2026' "$txt" && ok "the cover shows the version and the date" || bad "cover lacks version or date"

# determinism: the same input gives the same bytes
out2=$W/test2.pdf
"$build" --manual-dir "$W/m" --out "$out2" --version 0.0.1-test --date 2026-01-02 > /dev/null 2>&1
[ "$(sha256sum < "$out" | cut -c1-64)" = "$(sha256sum < "$out2" | cut -c1-64)" ] && ok "the build is reproducible (same sha256)" || bad "two builds differ"

# --check refuses a private IPv4 address in the text
cp -r "$W/m" "$W/m2"
# a private-range address, built here so that no such literal lives in the repository
private_ip="192.168.$((70 + 7)).5"
printf '\nLa central responde en %s en la red de prueba.\n' "$private_ip" >> "$W/m2/02-uso.md"
"$build" --manual-dir "$W/m2" --out "$W/bad.pdf" --version 0.0.1-test --date 2026-01-02 --check > "$W/bad.log" 2>&1
rc=$?
[ "$rc" != 0 ] && grep -qi 'ipv4' "$W/bad.log" && ok "--check fails on a private IPv4 address" || bad "private IPv4 accepted rc=$rc"
grep -qF "$private_ip" "$W/bad.log" && bad "the address value was printed" || ok "--check does not print the value it found"

# a missing image stops the build
cp -r "$W/m" "$W/m3"; rm "$W/m3/img/ui/pantalla.png"
"$build" --manual-dir "$W/m3" --out "$W/bad3.pdf" --version 0.0.1-test --date 2026-01-02 > "$W/bad3.log" 2>&1
rc=$?
[ "$rc" != 0 ] && grep -q 'pantalla.png' "$W/bad3.log" && ok "a missing image stops the build and names the file" || bad "missing image accepted rc=$rc"

echo "manual_pdf_test: $pass passed, $failed failed"
[ "$failed" = 0 ]
