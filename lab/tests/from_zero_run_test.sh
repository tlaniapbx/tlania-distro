#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# shellcheck disable=SC2015,SC2016  # ok/bad always return 0; literal $ and backticks in fixtures
# ejecutor de etapas de lab/from-zero.sh con etapas falsas (TLANIA_FZ_STAGES): las etapas se ejecutan en
# orden 1-9; timings.tsv es "stage<TAB>seconds" bajo un encabezado; una etapa fallida detiene la ejecución
# con exit 1, un mensaje que nombra la etapa, run.status "failed N name" y el registro conservado; una
# ejecución con --from-stage es "partial". No ejecuta ninguna etapa real y no contacta a ningún host.
set -u
# shellcheck source=lab/tests/lib.sh
. "$(dirname "$0")/lib.sh"

W=$(mktemp -d)
trap 'rm -rf "$W"' EXIT
stages=(preflight bootstrap clone fetch build repo seam iso report)

# etapas falsas: cada una agrega su nombre a $FZ_RUN/order; $FAIL_AT falla con rc 7
{
    for s in "${stages[@]}"; do
        printf 'fz_stage_%s() { echo "stage body %s"; echo %s >> "$FZ_RUN/order"; [ "${FAIL_AT:-}" != %s ] || { echo "boom in %s" >&2; return 7; }; if [ "${FALSE_AT:-}" = %s ]; then false; fi; echo "after %s" >> "$FZ_RUN/after"; }\n' \
            "$s" "$s" "$s" "$s" "$s" "$s" "$s"
    done
} > "$W/stages.sh"
export TLANIA_FZ_STAGES=$W/stages.sh

run() { # run WORKDIR ARGS...
    local w=$1; shift
    mkdir -p "$w/src"
    bash "$LAB_TOP/lab/from-zero.sh" --work "$w" --tag tlania-0.1.0-alpha.3-rc1 "$@" > "$w.out" 2>&1
}

# ejecución completa
run "$W/a"
rc=$?
[ "$rc" -eq 0 ] && ok "full run exits 0" || bad "full run exits 0 (rc=$rc: $(tail -3 "$W/a.out"))"
[ "$(tr '\n' ' ' < "$W/a/run/order")" = "${stages[*]} " ] && ok "stages ran in order 1-9" ||
    bad "stage order: $(tr '\n' ' ' < "$W/a/run/order")"
t=$W/a/run/timings.tsv
[ "$(head -1 "$t")" = $'stage\tseconds' ] && ok "timings.tsv header" || bad "timings.tsv header: $(head -1 "$t")"
[ "$(tail -n +2 "$t" | cut -f1 | tr '\n' ' ')" = "${stages[*]} " ] && ok "timings.tsv: one row per stage, in order" ||
    bad "timings.tsv rows: $(tail -n +2 "$t" | cut -f1 | tr '\n' ' ')"
awk -F '\t' 'NR > 1 && (NF != 2 || $2 !~ /^[0-9]+$/) {e = 1} END {exit e}' "$t" &&
    ok "timings.tsv: two tab-separated columns, whole seconds" || bad "timings.tsv format: $(cat -A "$t" | head -3)"
[ "$(cat "$W/a/run/run.status")" = complete ] && ok "run.status complete" || bad "run.status: $(cat "$W/a/run/run.status")"
grep -q 'stage body report' "$W/a/run/from-zero.log" && ok "from-zero.log holds the stage output" || bad "from-zero.log content"

# ruta de fallo
FAIL_AT=build run "$W/b"
rc=$?
[ "$rc" -eq 1 ] && ok "failing stage: exit 1" || bad "failing stage: exit 1 (rc=$rc)"
grep -q 'FAILED at stage 5 build' "$W/b.out" && ok "failure message names stage 5 build" || bad "failure message: $(tail -2 "$W/b.out")"
[ "$(tr '\n' ' ' < "$W/b/run/order")" = "preflight bootstrap clone fetch build " ] && ok "no stage after the failed one runs" ||
    bad "stages run: $(tr '\n' ' ' < "$W/b/run/order")"
[ "$(cat "$W/b/run/run.status")" = "failed 5 build" ] && ok "run.status 'failed 5 build'" || bad "run.status: $(cat "$W/b/run/run.status")"
grep -q 'boom in build' "$W/b/run/from-zero.log" && grep -q 'FAILED at stage 5 build' "$W/b/run/from-zero.log" &&
    ok "log kept with the stage error and the failure line" || bad "log after failure"
[ "$(tail -1 "$W/b/run/timings.tsv" | cut -f1)" = build ] && ok "timings.tsv records the failed stage" || bad "timings after failure"

# un comando simple que falla dentro de una etapa la detiene (la etapa se ejecuta bajo set -e)
FALSE_AT=fetch run "$W/e"
rc=$?
[ "$rc" -eq 1 ] && ! grep -q 'after fetch' "$W/e/run/after" && grep -q 'FAILED at stage 4 fetch' "$W/e.out" &&
    ok "a failing command inside a stage fails that stage (set -e)" || bad "set -e inside a stage (rc=$rc)"

# ejecución parcial
run "$W/c" --from-stage iso
rc=$?
[ "$rc" -eq 0 ] && [ "$(tr '\n' ' ' < "$W/c/run/order")" = "iso report " ] && ok "--from-stage iso runs stages 8-9" ||
    bad "--from-stage iso: rc=$rc order=$(tr '\n' ' ' < "$W/c/run/order" 2>/dev/null)"
[ "$(cat "$W/c/run/run.status")" = partial ] && ok "run.status partial" || bad "run.status: $(cat "$W/c/run/run.status")"
grep -q 'partial' "$W/c.out" && ok "partial run announced" || bad "partial run announced"

# una etiqueta ausente en un checkout sin etiqueta es un error de uso, no una ejecución
mkdir -p "$W/d/src"
bash "$LAB_TOP/lab/from-zero.sh" --work "$W/d" --tag 'bad tag' > /dev/null 2>&1
[ $? -eq 2 ] && ok "malformed --tag exits 2" || bad "malformed --tag exits 2"

summary
