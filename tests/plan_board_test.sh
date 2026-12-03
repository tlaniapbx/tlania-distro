#!/bin/sh
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# Prueba de tools/plan-board.py: los conteos del tablero deben ser iguales a la verificación de cierre por grep.
set -eu
here=$(cd "$(dirname "$0")" && pwd)
root=$(dirname "$here")
fix="$here/fixtures/plan-board"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
fail=0
check() { if [ "$2" = "$3" ]; then echo "ok - $1"; else echo "not ok - $1: expected [$3] got [$2]"; fail=1; fi; }

python3 "$root/tools/plan-board.py" --plan-dir "$fix" --out "$tmp/board.md" > "$tmp/stdout"
check "stdout equals board file" "$(cmp -s "$tmp/stdout" "$tmp/board.md" && echo same)" same
check "fixture index untouched" "$(cat "$fix/tlania-debian13.md")" "# fixture index"

for f in "$fix"/tlania-debian13/phase-*.md; do
  n=$(basename "$f" | sed 's/^phase-\([0-9]*\)-.*/\1/')
  x=$(grep -cE '^\s*- \[x\]' "$f" || true)
  t=$(grep -cE '^\s*- \[( |x)\]' "$f" || true)
  row=$(grep -E "^\| $n \|" "$tmp/board.md" | awk -F'|' '{gsub(/ /,"",$5); gsub(/ /,"",$6); print $5"/"$6}')
  check "phase $n done/total equals grep" "$row" "$x/$t"
done

# Valores esperados escritos explícitamente, de modo que un error de grep y de la herramienta en la misma dirección aún falle.
check "phase 13 row" "$(grep -E '^\| 13 \|' "$tmp/board.md")" "| 13 | [phase-13-debian-foundation.md](phase-13-debian-foundation.md) | 2 | 3 | 5 | 60.0 | 2 |"
check "phase 20 row" "$(grep -E '^\| 20 \|' "$tmp/board.md")" "| 20 | [phase-20-publication.md](phase-20-publication.md) | 1 | 0 | 2 | 0.0 | 2 |"
check "totals line" "$(grep '^Totals:' "$tmp/board.md")" "Totals: 3 tasks, 7 checkboxes, 3 done."
check "open text cut at 80 chars" "$(grep -c '^- open box whose text is deliberately longer than eighty characters so the board m$' "$tmp/board.md")" 1
check "tab-indented open box listed" "$(grep -c '^- open with tab indent$' "$tmp/board.md")" 1

python3 "$root/tools/plan-board.py" --plan-dir "$fix" --out "$tmp/board2.md" > /dev/null
check "deterministic output" "$(cmp -s "$tmp/board.md" "$tmp/board2.md" && echo same)" same

exit $fail
