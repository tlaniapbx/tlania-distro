#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# shellcheck disable=SC2015  # ok/bad return 0
# audit_objects_test.sh: tools/audit-personal-data.sh --objects (T20.5 verifier probe 2), the
# every-object scan that also reads commit and tag messages, which --history skips. Fixture terms
# and a throwaway repository only.
#   bash tests/release/audit_objects_test.sh
set -u
d=$(cd "$(dirname "$0")/../.." && pwd)
A=$d/tools/audit-personal-data.sh
pass=0 failed=0
ok()  { pass=$((pass + 1)); echo "ok   - $*"; }
bad() { failed=$((failed + 1)); echo "FAIL - $*"; }

W=$(mktemp -d)
trap 'rm -rf "$W"' EXIT
export GIT_CONFIG_GLOBAL=$W/gitconfig GIT_CONFIG_NOSYSTEM=1 AUDIT_TERMS_FILE=
git config --global user.name 'Objects Test'
git config --global user.email objects@example.invalid
git config --global init.defaultBranch main
printf 'LAB-HOST\t\\bzzfakehost\\d\\b\t<lab-host>\n' > "$W/terms"

r=$W/repo; git init -q "$r"
printf 'clean\n' > "$r/README"; git -C "$r" add -A
git -C "$r" commit -qm 'first' -m 'deployed on zzfakehost7 during the lab test'
total() { sed -n 's/^SUMMARY [^ ]* TOTAL findings=\([0-9]*\)$/\1/p' <<<"$1"; }

out=$(bash "$A" --history "$r/.git" --terms "$W/terms"); rc=$?
[ $rc -eq 0 ] && [ "$(total "$out")" = 0 ] && ok "--history misses a term that is only in a commit message" \
    || bad "history: rc=$rc $out"
out=$(bash "$A" --objects "$r/.git" --terms "$W/terms" --label t); rc=$?
[ $rc -eq 0 ] && grep -q '^t LAB-HOST commit:[0-9a-f]\{10\}:[0-9]* v=' <<<"$out" \
    && ok "--objects finds the term in the commit message" || bad "objects commit: rc=$rc $out"
grep -q '^SUMMARY t LAB-HOST findings=1 distinct=1 allowed=0$' <<<"$out" && ok "one finding counted" || bad "count: $out"
grep -q 'zzfakehost7' <<<"$out" && bad "value printed in clear" || ok "value replaced by its placeholder"
grep -q '<lab-host>' <<<"$out" && ok "placeholder in the excerpt" || bad "no placeholder: $out"

git -C "$r" tag -a v1 -m 'release built on zzfakehost8'
out=$(bash "$A" --objects "$r/.git" --terms "$W/terms" --label t)
grep -q '^t LAB-HOST tag:[0-9a-f]\{10\}:' <<<"$out" && ok "annotated tag message scanned" || bad "tag: $out"

sha=$(printf 'dangling zzfakehost9\n' | git -C "$r" hash-object -w --stdin)
out=$(bash "$A" --objects "$r/.git" --terms "$W/terms" --label t)
grep -q "^t LAB-HOST blob:${sha:0:10}:1 " <<<"$out" && ok "unreachable blob scanned (every object)" || bad "blob: $out"
grep -q '^SUMMARY t LAB-HOST findings=3 distinct=3 allowed=0$' <<<"$out" && ok "commit + tag + blob" || bad "count3: $out"
out=$(bash "$A" --rev "$r/.git" main --terms "$W/terms" --label t)
[ "$(total "$out")" = 0 ] && ok "--rev unchanged: clean tip" || bad "rev: $out"

printf 'x\0y zzfakehost1\n' | git -C "$r" hash-object -w --stdin >/dev/null
out=$(bash "$A" --objects "$r/.git" --terms "$W/terms" --label t)
grep -q '^SUMMARY t LAB-HOST findings=3 ' <<<"$out" && ok "binary blob skipped" || bad "binary: $out"

bash "$A" --objects "$W/nonexistent" --terms "$W/terms" >/dev/null 2>&1; rc=$?
[ $rc -eq 2 ] && ok "not a git dir: exit 2" || bad "bad gitdir: rc=$rc"
bash "$A" --history "$W/nonexistent" --terms "$W/terms" >/dev/null 2>&1; rc=$?
[ $rc -eq 2 ] && ok "--history on a mistyped GITDIR: exit 2, not a clean report" || bad "history bad gitdir: rc=$rc"
bash "$A" --objects >/dev/null 2>&1; rc=$?
[ $rc -eq 2 ] && ok "--objects without GITDIR: exit 2" || bad "usage: rc=$rc"

echo "audit_objects: pass=$pass fail=$failed"
[ $failed -eq 0 ]
