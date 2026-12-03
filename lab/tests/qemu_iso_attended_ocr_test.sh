#!/usr/bin/env bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# shellcheck disable=SC2015,SC2016  # check() runs its condition with eval: literal patterns on purpose
# lab/qemu-iso-attended.py must stop before any install when tesseract has no Spanish or English
# data: without them every screen reads as empty text and the install stalls with no message.
set -u
here=$(cd "$(dirname "$0")/../.." && pwd)
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
fail=0
check() { if eval "$2"; then echo "ok: $1"; else echo "FAIL: $1"; fail=1; fi; }
mkdir -p "$tmp/bin"
# Fake tesseract: --list-langs prints the languages of the TESSDATA_PREFIX directory given in $LANGS.
cat > "$tmp/bin/tesseract" <<'T'
#!/bin/sh
[ "$1" = "--list-langs" ] || exit 9
echo 'List of available languages in "/fake/" (2):'
for l in $LANGS; do echo "$l"; done
T
chmod +x "$tmp/bin/tesseract"
run() { LANGS=$1 PATH="$tmp/bin:$PATH" python3 -I "$here/lab/qemu-iso-attended.py" --run-dir "$tmp/run-$2" --pve 299 > "$tmp/out-$2" 2>&1; echo $? > "$tmp/rc-$2"; }
run "afr osd" nospa
check "exits 2 without spa data" '[ "$(cat "$tmp/rc-nospa")" = 2 ]'
check "names the missing language and the option" 'grep -q "spa" "$tmp/out-nospa" && grep -q -- "--tessdata" "$tmp/out-nospa"'
check "creates no run directory" '[ ! -e "$tmp/run-nospa" ]'
run "spa osd" noeng
check "exits 2 without eng data" '[ "$(cat "$tmp/rc-noeng")" = 2 ]'
# --classify reads a text file and needs no OCR data
echo "Seleccione un idioma" > "$tmp/screen.txt"
LANGS="" PATH="$tmp/bin:$PATH" python3 -I "$here/lab/qemu-iso-attended.py" --classify "$tmp/screen.txt" > "$tmp/out-cls" 2>&1
check "--classify works without OCR data" '[ $? -eq 0 ] || ! grep -q "tessdata" "$tmp/out-cls"'
[ $fail -eq 0 ] && echo PASS || { echo FAILED; exit 1; }
