#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# shellcheck disable=SC2015  # ok/bad return 0
# active_tip_gate_test.sh: tools/active-tip-gate.sh contra repositorios locales desechables con
# solo términos de fixture (dirección de laboratorio y nombre de host falsos); sin red, sin
# archivo de términos real, no se lee ningún repositorio real.
#   bash tests/release/active_tip_gate_test.sh
set -u
d=$(cd "$(dirname "$0")/../.." && pwd)
G=$d/tools/active-tip-gate.sh
pass=0 failed=0
ok()  { pass=$((pass + 1)); echo "ok   - $*"; }
bad() { failed=$((failed + 1)); echo "FAIL - $*"; }

W=$(mktemp -d)
trap 'rm -rf "$W"' EXIT
export GIT_CONFIG_GLOBAL=$W/gitconfig GIT_CONFIG_NOSYSTEM=1 AUDIT_TERMS_FILE=
git config --global user.name 'Gate Test'
git config --global user.email gate@example.invalid
git config --global init.defaultBranch main

# términos de fixture (valores falsos que no existen en ningún otro lugar)
printf 'LAB-IP\t\\b10\\.250\\.77\\.\\d{1,3}\\b\t<lab-ip>\nLAB-HOST\t\\bzzfakehost\\d\\b\t<lab-host>\n' > "$W/terms"

# mkrepo NAME FILE CONTENT...: repositorio con un commit por cada par FILE/CONTENT en main
mkrepo() {
    local r=$W/$1; shift
    git init -q "$r"
    while [ $# -gt 1 ]; do
        printf '%s\n' "$2" > "$r/$1"; git -C "$r" add -A; git -C "$r" commit -qm "add $1"; shift 2
    done
}
mkrepo clean README 'hello world' notes.md 'see docs/'
mkrepo labip README 'hello' net.conf 'server = 10.250.77.12'
mkrepo labhost README 'node zzfakehost3 is the lab'
mkrepo home README 'path /home/alice/project'
mkrepo pve README 'run qm start 4321 first'
mkrepo private README 'gateway 192.168.1.1'
mkrepo history README 'server 10.250.77.12'
printf 'server <lab-ip>\n' > "$W/history/README"; git -C "$W/history" commit -qam placeholder

run() { out=$(bash "$G" "$@" 2>&1); rc=$?; }

run --terms "$W/terms" "$W/clean/.git"
[ $rc -eq 0 ] && grep -q '^PASS clean ' <<<"$out" && ok "clean tip: PASS, exit 0" || bad "clean: rc=$rc $out"

run --terms "$W/terms" "$W/labip/.git"
[ $rc -eq 1 ] && grep -q '^FAIL labip .*LAB-IP=1' <<<"$out" && ok "planted lab address: FAIL LAB-IP=1, exit 1" || bad "labip: rc=$rc $out"
grep -q '10\.250\.77\.12' <<<"$out" && bad "lab address printed in clear" || ok "lab address not printed in clear"
grep -q 'net.conf:1' <<<"$out" && ok "finding names path:line" || bad "no location: $out"

run --terms "$W/terms" "$W/labhost/.git"
[ $rc -eq 1 ] && grep -q '^FAIL labhost .*LAB-HOST=1' <<<"$out" && ok "lab host name: FAIL" || bad "labhost: rc=$rc $out"
run --terms "$W/terms" "$W/home/.git"
[ $rc -eq 1 ] && grep -q '^FAIL home .*HOME=1' <<<"$out" && ok "home path: FAIL" || bad "home: rc=$rc $out"
run --terms "$W/terms" "$W/pve/.git"
[ $rc -eq 1 ] && grep -q '^FAIL pve .*PVE=1' <<<"$out" && ok "Proxmox VMID: FAIL" || bad "pve: rc=$rc $out"

printf 'HOME\t^/home/alice$\n' > "$W/allow"
run --terms "$W/terms" --allow "$W/allow" "$W/home/.git"
[ $rc -eq 0 ] && grep -q '^PASS home ' <<<"$out" && ok "reviewed allow file: PASS" || bad "allow: rc=$rc $out"

run --terms "$W/terms" "$W/private/.git"
[ $rc -eq 0 ] && ok "IP-PRIVATE is not a gate class by default" || bad "private: rc=$rc $out"
run --terms "$W/terms" --classes IP-PRIVATE "$W/private/.git"
[ $rc -eq 1 ] && grep -q 'IP-PRIVATE=1' <<<"$out" && ok "--classes overrides the gate classes" || bad "classes: rc=$rc $out"

run --terms "$W/terms" "$W/history/.git"
[ $rc -eq 0 ] && ok "value only in history: the tip gate passes" || bad "history: rc=$rc $out"

run --terms "$W/terms" "$W/clean/.git" "$W/labip/.git"
[ $rc -eq 1 ] && grep -q '^PASS clean ' <<<"$out" && grep -q '^FAIL labip ' <<<"$out" \
    && grep -q '^GATE FAIL repos=2 failed=1' <<<"$out" && ok "several repositories: one summary line" || bad "multi: rc=$rc $out"

git -C "$W/labip" branch -q other HEAD~1
run --terms "$W/terms" --ref other "$W/labip/.git"
[ $rc -eq 0 ] && ok "--ref scans the named tip" || bad "ref: rc=$rc $out"

run "$W/clean/.git"
[ $rc -eq 2 ] && ok "no terms file: exit 2" || bad "no terms: rc=$rc $out"
run --terms "$W/missing" "$W/clean/.git"
[ $rc -eq 2 ] && ok "unreadable terms file: exit 2" || bad "missing terms: rc=$rc $out"
run --terms "$W/terms" --ref nosuch "$W/clean/.git"
[ $rc -eq 2 ] && ok "unknown ref: exit 2" || bad "unknown ref: rc=$rc $out"
run --terms "$W/terms" "$W/nonexistent"
[ $rc -eq 2 ] && ok "not a git dir: exit 2" || bad "no gitdir: rc=$rc $out"
run --terms "$W/terms"
[ $rc -eq 2 ] && ok "no repository: exit 2" || bad "no repo: rc=$rc $out"

echo "active_tip_gate: pass=$pass fail=$failed"
[ $failed -eq 0 ]
