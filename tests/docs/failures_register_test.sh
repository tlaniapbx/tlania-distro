#!/usr/bin/env bash
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# shellcheck disable=SC2015,SC2016  # ok/bad always return 0; literal patterns and counts in the checks
# failures_register_test.sh: tools/manual-shots/failures_register.py builds docs/manual/ui/FALLAS.md from
# docs/manual/ui/fallas/*.md and refuses a register with a repeated id, a missing severity or owner, or an
# evidence image that does not exist. Runs on a small fixture tree and on the real files.
#   bash tests/docs/failures_register_test.sh
set -u
here=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
pass=0; failed=0
ok()  { echo "ok   - $1"; pass=$((pass + 1)); }
bad() { echo "FAIL - $1"; failed=$((failed + 1)); }
W=$(mktemp -d "${TMPDIR:-/tmp}/failreg.XXXXXX"); trap 'rm -rf "$W"' EXIT

mk() {  # mk <dir>: a fixture tree with the script copied in
    local d=$1
    mkdir -p "$d/tools/manual-shots" "$d/docs/manual/ui/fallas" "$d/docs/manual/img/ui/sistema"
    cp "$here/tools/manual-shots/failures_register.py" "$d/tools/manual-shots/"
    : > "$d/docs/manual/img/ui/sistema/01-a.png"
    cat > "$d/docs/manual/ui/fallas/sistema.md" <<'MD'
# Fallas
| id | área | página | pasos | observado | esperado | evidencia | causa sospechosa | reparación propuesta | estado |
|---|---|---|---|---|---|---|---|---|---|
| SIS-001 | Sistema | `a` | p | o | e | `img/ui/sistema/01-a.png` | c | Se cambia el CSS. Segunda frase. | corregida en rama `fix/x` de tlania-system (abc1234) |
| SIS-002 | Sistema | `b` | p | o | e | sin imagen | c | Se traduce el texto. | abierta |
| SIS-003 | Sistema | `c` | p | o | e | sin imagen | c | pp | no reproducible |
MD
    cat > "$d/docs/manual/ui/fallas/seguridad.md" <<'MD'
# Fallas
| id | área | página | pasos | observado | esperado | evidencia | causa sospechosa | reparación propuesta | estado |
|---|---|---|---|---|---|---|---|---|---|
| SEG-000 | Seguridad | `f` | p | o | e | sin imagen | c | pp | véase F-001 (reparada) |
MD
    cat > "$d/docs/manual/ui/fallas/transversales.md" <<'MD'
# Fallas
| id | área | página | pasos | observado | esperado | evidencia | causa sospechosa | reparación propuesta | estado |
|---|---|---|---|---|---|---|---|---|---|
| F-001 | Transversal | `t` | p | o | e | `../../img/ui/sistema/01-a.png` | c | regex `a\|b` | Reparada en la rama `fix/y` |
MD
    cat > "$d/docs/manual/ui/fallas/gestion.json" <<'JS'
{"criterios":{"alta":"A","media":"M","baja":"B"},"estado_parcial":[],
 "ids":{"SIS-001":["media","tlania-system"],"SIS-002":["baja","tlania-system"],"SIS-003":["baja","tlania-system"],
        "SEG-000":["alta","tlania-framework"],"F-001":["alta","tlania-framework"]}}
JS
}
run() { (cd "$1" && python3 -I tools/manual-shots/failures_register.py "${@:2}" 2>&1); }

mk "$W/a"
out=$(run "$W/a" --check); rc=$?
[ "$rc" = 0 ] && grep -q 'ok: 5 rows, 2 evidence images resolve' <<< "$out" && ok "a good fixture passes --check and counts its evidence images (also with ../../ prefixes)" || bad "fixture check rc=$rc: $out"
run "$W/a" --write >/dev/null; f="$W/a/docs/manual/ui/FALLAS.md"
grep -q 'Total: \*\*4\*\* fallas' "$f" && ok "SEG-000 is a pointer: it is not counted twice (4 of 5 rows)" || bad "total line: $(grep -m1 Total "$f")"
grep -q '| \*\*Total\*\* | \*\*4\*\* | \*\*2\*\* | \*\*0\*\* | \*\*1\*\* | \*\*1\*\* |' "$f" && ok "states are classified: 2 repaired, 1 open, 1 not reproducible" || bad "total row: $(grep -m1 'Total\*\* |' "$f")"
grep -q '^#### SIS-001 · media · Reparada en rama' "$f" && grep -q '^### tlania-system' "$f" && ok "each failure has its block, and open ones are grouped by repository" || bad "blocks/groups missing"
grep -q 'regex `a|b`' "$f" && ok "an escaped pipe inside a cell is kept inside the cell" || bad "escaped pipe lost"
grep -q '\[01-a.png\](../img/ui/sistema/01-a.png)' "$f" && ok "evidence images become links that resolve from docs/manual/ui" || bad "evidence link"
grep -q '\*\*Evidencia:\*\* \[01-a.png\]' "$f" && ! grep -q '`\[01-a.png\]' "$f" && ok "a path written in backticks becomes a plain link, not a link inside a code span" || bad "evidence link inside code: $(grep -m1 Evidencia "$f")"
run "$W/a" --verify >/dev/null && ok "--verify passes right after --write" || bad "--verify after write"
echo "edited" >> "$f"; run "$W/a" --verify >/dev/null; [ $? = 1 ] && ok "--verify fails when FALLAS.md was edited by hand" || bad "--verify did not fail"

mk "$W/b"; rm "$W/b/docs/manual/img/ui/sistema/01-a.png"
out=$(run "$W/b" --check); [ $? = 1 ] && grep -q 'SIS-001: evidence image missing' <<< "$out" && ok "a missing evidence image fails --check and names the failure" || bad "missing image: $out"

mk "$W/c"; sed -i 's/"SIS-002":\["baja","tlania-system"\],//' "$W/c/docs/manual/ui/fallas/gestion.json"
out=$(run "$W/c" --check); [ $? = 1 ] && grep -q 'SIS-002: no severity/repository' <<< "$out" && ok "a failure without severity and repository fails --check" || bad "no severity: $out"

mk "$W/d"; echo '| SIS-001 | Sistema | `z` | p | o | e | sin | c | pp | abierta |' >> "$W/d/docs/manual/ui/fallas/sistema.md"
out=$(run "$W/d" --check); [ $? = 1 ] && grep -q 'duplicated id SIS-001' <<< "$out" && ok "a repeated id fails --check" || bad "duplicate: $out"

mk "$W/e"; sed -i 's/"baja","tlania-system"\]/"critica","tlania-system"]/' "$W/e/docs/manual/ui/fallas/gestion.json"
out=$(run "$W/e" --check); [ $? = 1 ] && grep -q 'unknown severity' <<< "$out" && ok "an unknown severity fails --check" || bad "unknown severity: $out"

out=$(cd "$here" && python3 -I tools/manual-shots/failures_register.py --verify 2>&1); rc=$?
[ "$rc" = 0 ] && ok "the real FALLAS.md is up to date with docs/manual/ui/fallas" || bad "real register rc=$rc: $out"

echo "failures_register_test: $pass passed, $failed failed"
[ "$failed" = 0 ]
