#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# shellcheck disable=SC2015,SC2016  # ok/bad always return 0; literal $ and backticks in fixtures
# lab/from-zero.sh: --dry-run imprime las nueve etapas en orden y sale con 0; una etapa desconocida
# sale con 2; ShellCheck no reporta nada sobre los scripts del constructor (cuando shellcheck está instalado).
set -u
# shellcheck source=lab/tests/lib.sh
. "$(dirname "$0")/lib.sh"

fz=$LAB_TOP/lab/from-zero.sh
if [ ! -r "$fz" ]; then
    bad "lab/from-zero.sh exists"
    summary
    exit 1
fi

want=$'1 preflight\n2 bootstrap\n3 clone\n4 fetch\n5 build\n6 repo\n7 seam\n8 iso\n9 report'
out=$(bash "$fz" --dry-run 2>/dev/null)
rc=$?
[ "$rc" -eq 0 ] && ok "--dry-run exits 0" || bad "--dry-run exits 0 (got $rc)"
got=$(printf '%s\n' "$out" | grep -E '^[1-9] [a-z]+$')
[ "$got" = "$want" ] && ok "--dry-run prints the nine stages in order" ||
    bad "--dry-run stage list: $(printf '%s' "$got" | tr '\n' ',')"

for arg in "--from-stage nope" "--from-stage 0" "--from-stage 10" "--stage nope" "--bogus"; do
    # shellcheck disable=SC2086  # the option and its value on purpose
    bash "$fz" --dry-run $arg >/dev/null 2>&1
    rc=$?
    [ "$rc" -eq 2 ] && ok "'$arg' exits 2" || bad "'$arg' exits 2 (got $rc)"
done

out=$(bash "$fz" --dry-run --from-stage build 2>/dev/null)
rc=$?
got=$(printf '%s\n' "$out" | grep -E '^[1-9] [a-z]+$' | tr '\n' ' ')
[ "$rc" -eq 0 ] && [ "$got" = "5 build 6 repo 7 seam 8 iso 9 report " ] &&
    ok "--from-stage build lists stages 5-9" || bad "--from-stage build: rc=$rc '$got'"
printf '%s\n' "$out" | grep -q 'partial' && ok "--from-stage marks the run partial" ||
    bad "--from-stage marks the run partial"

if command -v shellcheck >/dev/null; then
    if shellcheck -x -P "$LAB_TOP" "$LAB_TOP"/lab/from-zero.sh "$LAB_TOP"/lab/run-from-zero.sh \
        "$LAB_TOP"/lab/compare-rc.sh "$LAB_TOP"/lab/lib/*.sh "$LAB_TOP"/lab/tests/*.sh; then
        ok "shellcheck clean"
    else
        bad "shellcheck clean"
    fi
else
    echo "note - shellcheck not installed here; the CI image (tlania/ci-deb13) runs it"
fi

summary
