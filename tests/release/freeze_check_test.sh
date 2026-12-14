#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# shellcheck disable=SC2015,SC2016  # ok/bad return 0; Markdown backticks in fixtures, not command substitution
# freeze_check_test.sh: tools/freeze-check.sh (verificación de congelamiento) contra
# repositorios bare locales desechables usados como remotos; sin red. También analiza una tabla de digests
# con --list (sin ls-remote).
#   bash tests/release/freeze_check_test.sh
set -u
d=$(cd "$(dirname "$0")/../.." && pwd)
F=$d/tools/freeze-check.sh
pass=0 failed=0
ok()  { pass=$((pass + 1)); echo "ok   - $*"; }
bad() { failed=$((failed + 1)); echo "FAIL - $*"; }

W=$(mktemp -d)
trap 'rm -rf "$W"' EXIT
export GIT_CONFIG_GLOBAL=$W/gitconfig GIT_CONFIG_NOSYSTEM=1
git config --global user.name 'Freeze Test'
git config --global user.email freeze@example.invalid
git config --global init.defaultBranch main

mkdir -p "$W/remotes"
for r in tlania-aa tlania-bb; do
    git init -q "$W/src-$r"; printf '%s\n' "$r" > "$W/src-$r/README"
    git -C "$W/src-$r" add -A; git -C "$W/src-$r" commit -qm init
    git -C "$W/src-$r" tag -a v1 -m v1; git -C "$W/src-$r" branch -q debian13
    git init -q --bare "$W/remotes/$r.git"
    git -C "$W/src-$r" push -q "$W/remotes/$r.git" main debian13 v1
done
dig() { git ls-remote "file://$W/remotes/$1.git" | sort | sha256sum | cut -c1-12; }
table() { # table FILE DIGEST-AA DIGEST-BB: el formato de la tabla de digests
    { echo '| # | Repository | Ref set | Refs | `main` | Digest | Audit findings in its refs |'
      echo '|---|---|---|---|---|---|---|'
      echo "| 1 | tlania-aa | C | 3 | 0123456789 | $2 | D1 |"
      echo "| 2 | tlania-bb | C | 3 | 0123456789 | $3 | D1, F classes |"
      echo '| | **Total** | | **6** | | | |'; } > "$1"
}
bb0=$(dig tlania-bb)
table "$W/t.md" "$(dig tlania-aa)" "$bb0"

out=$(bash "$F" --base "file://$W/remotes" "$W/t.md" 2>&1); rc=$?
[ $rc -eq 0 ] && grep -q '^SAME tlania-aa ' <<<"$out" && grep -q '^SAME tlania-bb ' <<<"$out" \
    && grep -q '^FREEZE OK repos=2 changed=0' <<<"$out" && ok "unchanged remotes: FREEZE OK, exit 0" || bad "same: rc=$rc $out"

git -C "$W/src-tlania-bb" commit -q --allow-empty -m moved
git -C "$W/src-tlania-bb" push -q "$W/remotes/tlania-bb.git" main
out=$(bash "$F" --base "file://$W/remotes" "$W/t.md" 2>&1); rc=$?
[ $rc -eq 1 ] && grep -q '^SAME tlania-aa ' <<<"$out" && grep -q "^CHANGED tlania-bb want=$bb0 got=$(dig tlania-bb)$" <<<"$out" \
    && grep -q '^FREEZE FAIL repos=2 changed=1' <<<"$out" && ok "a pushed branch: CHANGED, exit 1" || bad "moved: rc=$rc $out"

out=$(bash "$F" --base "file://$W/remotes" "$W/t.md" tlania-aa 2>&1); rc=$?
[ $rc -eq 0 ] && ! grep -q tlania-bb <<<"$out" && ok "named repositories only" || bad "filter: rc=$rc $out"
out=$(bash "$F" --base "file://$W/remotes" "$W/t.md" tlania-zz 2>&1); rc=$?
[ $rc -eq 2 ] && ok "a named repository not in the table: exit 2" || bad "unknown name: rc=$rc $out"

git -C "$W/src-tlania-aa" push -q "$W/remotes/tlania-aa.git" :refs/tags/v1
out=$(bash "$F" --base "file://$W/remotes" "$W/t.md" tlania-aa 2>&1); rc=$?
[ $rc -eq 1 ] && grep -q '^CHANGED tlania-aa ' <<<"$out" && ok "a deleted tag: CHANGED" || bad "deleted tag: rc=$rc $out"

rm -rf "$W/remotes/tlania-aa.git"
out=$(bash "$F" --base "file://$W/remotes" "$W/t.md" tlania-aa 2>&1); rc=$?
[ $rc -eq 1 ] && grep -q '^UNREACHABLE tlania-aa' <<<"$out" && ok "unreachable remote: exit 1" || bad "unreachable: rc=$rc $out"

printf '# no table here\n' > "$W/empty.md"
bash "$F" --base "file://$W/remotes" "$W/empty.md" >/dev/null 2>&1; rc=$?
[ $rc -eq 2 ] && ok "no digest rows: exit 2" || bad "empty: rc=$rc"
bash "$F" >/dev/null 2>&1; rc=$?
[ $rc -eq 2 ] && ok "no table: exit 2" || bad "usage: rc=$rc"

{ echo '| # | Repository | Ref set | Refs | `main` | Digest | Audit findings in its refs |'
  echo '|---|---|---|---|---|---|---|'
  for i in $(seq 1 22); do echo "| $i | tlania-r$i | C | 3 | 0123456789 | $(printf '%012x' "$i") | D1 |"; done
  echo "| 23 | tlania-distro | C | 3 | 0123456789 | 0123456789ab | D1 |"
  echo '| | **Total** | | **69** | | | |'; } > "$W/full.md"
out=$(bash "$F" --list "$W/full.md" 2>&1); rc=$?
n=$(grep -c '^tlania[A-Za-z0-9_-]* [0-9a-f]\{12\}$' <<<"$out")
[ $rc -eq 0 ] && [ "$n" = 23 ] && grep -qx 'tlania-distro [0-9a-f]\{12\}' <<<"$out" \
    && ok "--list parses the 23 rows of a digest table" || bad "list: rc=$rc n=$n $out"

echo "freeze_check: pass=$pass fail=$failed"
[ $failed -eq 0 ]
