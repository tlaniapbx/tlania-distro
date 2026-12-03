#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# shellcheck disable=SC2015,SC2016  # ok/bad always return 0; literal $ in fixtures and greps
# lab_key_guard_test.sh: el modo de laboratorio de iso/build-iso.sh (--lab-key) nunca puede
# alcanzarse desde un workflow de GitHub. Solo verificaciones estáticas, sin red:
# 1. ningún archivo bajo .github/workflows/ nombra el modo de laboratorio (--lab-key, lab_key, LAB_KEY, lab key);
# 2. build-iso.sh activa el modo de laboratorio solo desde su propio argumento --lab-key (no se lee
#    ninguna variable de entorno para ello, un valor vacío se rechaza) y lo rechaza cuando GITHUB_ACTIONS está
#    definido o CI=true; los pins de release viven en iso/lib/iso-build.sh y nunca se reasignan.
# El lado funcional (el rechazo mismo, los pins sin la opción) está en iso/tests/lab_key_test.sh.
#   bash tests/release/lab_key_guard_test.sh
set -u
d=$(cd "$(dirname "$0")/../.." && pwd)
pass=0 failed=0
ok()  { pass=$((pass + 1)); echo "ok   - $*"; }
bad() { failed=$((failed + 1)); echo "FAIL - $*"; }

wf=$d/.github/workflows
n=$(find "$wf" -name '*.yml' -o -name '*.yaml' | wc -l)
[ "$n" -gt 0 ] && ok "workflows found ($n)" || bad "workflows found in $wf"
hits=$(grep -rniE 'lab[-_ ]?key|lab-only' "$wf" 2>/dev/null)
[ -z "$hits" ] && ok "no workflow names the lab mode of build-iso.sh" || bad "a workflow names the lab mode: $hits"
grep -q 'release.yml' <(ls "$wf") && ! grep -qiE 'lab[-_ ]?key' "$wf/release.yml" &&
    ok "release.yml never passes --lab-key" || bad "release.yml never passes --lab-key"

b=$d/iso/build-iso.sh
# toda asignación de lab_key: el valor vacío por omisión, el brazo --lab-key, la ruta canónica
assigns=$(grep -nE '(^|[[:space:];])lab_key=' "$b" | grep -vE "lab_key=''|--lab-key\) lab_key=\\\$2;|lab_key=\\\$\(readlink -f \"\\\$lab_key\"\)")
[ -z "$assigns" ] && ok "lab_key is set only from the --lab-key argument" || bad "other assignments of lab_key: $assigns"
grep -qE '^[[:space:]]*--lab-key\) lab_key=\$2; \[ -n "\$lab_key" \] \|\| die ' "$b" &&
    ok "--lab-key is an option of build-iso.sh and refuses an empty value" || bad "--lab-key option arm in build-iso.sh"
grep -qE "lab_key=''" "$b" && ok "lab_key starts empty (an exported lab_key is ignored)" || bad "lab_key default"
grep -qF 'if [ -n "${GITHUB_ACTIONS:-}" ] || [ "${ci,,}" = true ]; then' "$b" &&
    ok "build-iso.sh refuses --lab-key when GITHUB_ACTIONS is set or CI=true" || bad "GitHub Actions / CI refusal of --lab-key"
# los pins viven en iso/lib/iso-build.sh y build-iso.sh nunca los reasigna
l=$d/iso/lib/iso-build.sh
grep -qx 'TLANIA_KEY_FPR=A6D248297AB2E6CEE70A5C5E755FC7779BC99E1A' "$l" &&
    grep -qx 'TLANIA_SUBKEY=F612214267D887A14FCB03FA8FB57350DD0CF4F7' "$l" &&
    grep -qxF 'TLANIA_RELEASE_KEYRING=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/tlania-archive-keyring.pgp' "$l" &&
    ok "release pins and the release keyring path in iso-build.sh" || bad "release pins in iso-build.sh"
! grep -nE '(^|[[:space:];])(TLANIA_SUBKEY|TLANIA_KEY_FPR|TLANIA_RELEASE_KEYRING)=' "$b" && ok "build-iso.sh never reassigns a pin or the release keyring" ||
    bad "build-iso.sh reassigns a pin"

echo "$pass passed, $failed failed"
[ "$failed" -eq 0 ]
