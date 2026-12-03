#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# act_release_test.sh: verificaciones estáticas de repo/act-release.py, el sustituto local de una ejecución de prueba de
# .github/workflows/release.yml. Sin docker, sin red: python3 con PyYAML.
#   bash repo/tests/act_release_test.sh
set -u
here=$(cd "$(dirname "$0")" && pwd)
top=$(cd "$here/../.." && pwd)
# shellcheck source=repo/tests/lib.sh
. "$here/lib.sh"
act=$top/repo/act-release.py
wf=$top/.github/workflows/release.yml
if [ ! -f "$act" ]; then
    bad "repo/act-release.py exists"
    summary; exit 1
fi
W=$(mktemp -d)
trap 'rm -rf "$W"' EXIT
# shellcheck disable=SC2120  # extra flags are optional; most calls pass none
plan() { python3 "$act" --plan --tag v0 --artifacts "$W/none" --work "$W/work" --log "$W/log" "$@"; }

# el workflow real: toda construcción conocida, exactamente el único paso de red sustituido
# shellcheck disable=SC2119  # plan takes no script arguments
if plan > "$W/plan" 2> "$W/plan.err"; then ok "--plan of release.yml exits 0"
else bad "--plan of release.yml exits 0"; cat "$W/plan.err"; fi
n=$(grep -c $'\tSUBSTITUTED\t' "$W/plan")
if [ "$n" = 1 ]; then ok "exactly one step is substituted"; else bad "exactly one step is substituted (got $n)"; fi
check "the substituted step is the artifact download of job collect" \
    grep -qP '^collect\t\d+\tSUBSTITUTED\tDownload the deb13 artifacts of the tagged commits$' "$W/plan"
check "deploy is skipped in a dry run" grep -qP '^deploy\t-\tSKIPPED' "$W/plan"
check "the key-handling steps run as written in the job container" \
    grep -qP '^publish\t\d+\tRUN in debian:13@sha256:[0-9a-f]{64}\tImport the signing subkey' "$W/plan"
check "the clean-container check runs on the host (docker shim)" grep -qP '^verify\t\d+\tRUN on host\t' "$W/plan"
nrun=$(grep -c $'\tRUN ' "$W/plan")
nwf=$(grep -cE '^\s+run: ' "$wf")
# pasos run: del job de despliegue (se omiten en una ejecución de prueba)
ndep=$(awk '/^  [A-Za-z0-9_-]+:[ ]*$/ {job = $1} job == "deploy:" && /^\s+run: / {n++} END {print n + 0}' "$wf")
if [ "$nrun" = $((nwf - 1 - ndep)) ]; then ok "every other run: step of the jobs that run is run ($nrun of $nwf, $ndep in deploy)"
else bad "every other run: step of the jobs that run is run ($nrun, workflow has $nwf, $ndep in deploy)"; fi

check "--plan with --first-release true and a tag ref exits 0 (inputs.first_release, github.ref)" \
    plan --first-release true --ref refs/tags/v0.1.0-alpha.1

# rechazos
refuse "--dry-run false is refused (the deploy job never runs here)" plan --dry-run false
refuse "--first-release takes only true or false" plan --first-release yes
refuse "a work directory inside the worktree is refused" \
    python3 "$act" --plan --tag v0 --artifacts "$W/none" --work "$top/repo/act-work" --log "$W/log"
sed 's|uses: actions/checkout@[0-9a-f]*|uses: someone/action@0123456789abcdef0123456789abcdef01234567|' "$wf" > "$W/unknown.yml"
python3 "$act" --plan --workflow "$W/unknown.yml" --tag v0 --artifacts "$W/none" --work "$W/work" --log "$W/log" > /dev/null 2>&1
rc=$?
if [ "$rc" = 2 ]; then ok "an unknown action stops the driver (exit 2)"; else bad "an unknown action stops the driver (exit $rc)"; fi
sed 's|Download the deb13 artifacts of the tagged commits|Download artifacts|' "$wf" > "$W/renamed.yml"
python3 "$act" --plan --workflow "$W/renamed.yml" --tag v0 --artifacts "$W/none" --work "$W/work" --log "$W/log" > /dev/null 2>&1
rc=$?
if [ "$rc" = 2 ]; then ok "a renamed network step stops the driver instead of running gh (exit 2)"
else bad "a renamed network step stops the driver (exit $rc)"; fi
sed 's|\${{ runner.temp }}|${{ runner.arch }}|' "$wf" > "$W/expr.yml"
python3 "$act" --plan --workflow "$W/expr.yml" --tag v0 --artifacts "$W/none" --work "$W/work" --log "$W/log" > /dev/null 2>&1
rc=$?
if [ "$rc" = 2 ]; then ok "an unknown expression stops the driver (exit 2)"; else bad "an unknown expression stops the driver (exit $rc)"; fi
summary
