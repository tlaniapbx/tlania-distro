#!/bin/bash
# shellcheck disable=SC2015,SC2016  # ok/bad always return 0; literal $ in fixtures and greps
# lab_key_guard_test.sh: the lab mode of iso/build-iso.sh (--lab-key, T19.1b) can never be
# reached from a GitHub workflow. Static checks only, no network:
# 1. no file under .github/workflows/ names the lab mode (--lab-key, lab_key, LAB_KEY, lab key);
# 2. build-iso.sh switches the lab mode on only from its own --lab-key argument (no environment
#    variable is read for it) and refuses it under GitHub Actions (GITHUB_ACTIONS=true).
# The functional side (the refusal itself, the pins without the flag) is iso/tests/lab_key_test.sh.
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
# every assignment of lab_key: the empty default, the --lab-key arm, the canonical path
assigns=$(grep -nE '(^|[[:space:];])lab_key=' "$b" | grep -vE "lab_key=''|--lab-key\) lab_key=\\\$2|lab_key=\\\$\(readlink -f \"\\\$lab_key\"\)")
[ -z "$assigns" ] && ok "lab_key is set only from the --lab-key argument" || bad "other assignments of lab_key: $assigns"
grep -qE "^[[:space:]]*--lab-key\) lab_key=\\\$2 ;;" "$b" && ok "--lab-key is an option of build-iso.sh" ||
    bad "--lab-key option arm in build-iso.sh"
grep -qE "lab_key=''" "$b" && ok "lab_key starts empty (an exported lab_key is ignored)" || bad "lab_key default"
grep -qE 'GITHUB_ACTIONS:-\}" != true \] \|\| die "--lab-key' "$b" &&
    ok "build-iso.sh refuses --lab-key under GitHub Actions" || bad "GitHub Actions refusal of --lab-key"

echo "$pass passed, $failed failed"
[ "$failed" -eq 0 ]
