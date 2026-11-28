#!/usr/bin/env bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# One battery pass on a lab VM from its `installed` snapshot (T19.2, "two passes in a row").
#
#   lab/pve-battery.sh VMID --run-dir DIR [--stages "setup 00 01 02 03 04 05 06 11 10 09"]
#                      [--suites "battery"] [--pass N] [--tests-ref REF]
#
# DIR is the run directory of the install (lab/iso-answers.sh, then lab/pve-iso-install.sh
# --snapshot installed). Steps:
#   1 guard     VMID 200-249 (lab_vmid_ok), before anything is read or called
#   2 pass dir  DIR/pass-N/ (0700, must not exist; default N: the first free one) gets a copy
#               of the run directory (keys, passwords, known_hosts, media/ or, when media/ was
#               removed, media/firstboot.answers rebuilt from the password files), never its logs:
#               qemu-iso-stages.sh appends to stages.txt, so each pass has its own
#   3 rollback  owner tag checked, rollback to `installed`, start, guest agent, guest IPv4
#               (lab/lib/pve.sh; the address is kept in a variable, never printed), SSH, then
#               Asterisk: `asterisk -rx 'core show version'` must answer (LAB_ASTERISK_TIMEOUT, 300 s)
#   4 stages    SSH tunnel 127.0.0.1:(28000+VMID) -> guest port 22, then lab/qemu-iso-stages.sh
#               --run-dir DIR/pass-N --stages SUITES --battery STAGES with PSTN=0; --tests-ref REF
#               (default TLANIA_TESTS_REF; unset: the GUI suites at HEAD, the battery at debian13)
#               takes every suite from that revision (the rc tag)
#   5 stop      tunnel closed (also by the exit trap), VM stopped (pve_ssh "qm stop VMID")
# DIR/pass-N/summary: the "tests-ref REF tlania-distro SHA tlaniaPBX SHA ..." line and the stage
# lines of DIR/pass-N/stages.txt, and `result GREEN|RED`.
# Exit 0 on GREEN, 1 on RED (a red suite or a failed lab step), 2 on a usage error.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
# shellcheck source=lab/lib/pve.sh
. "$here/lib/pve.sh"

usage() { sed -n '2,24p' "$0" | sed 's/^# \{0,1\}//'; }
die() { printf 'pve-battery: %s\n' "$*" >&2; exit 2; }
log() { printf '[%s] %s\n' "$(date +%T)" "$*" >&2; }

[ $# -ge 1 ] || { usage >&2; exit 2; }
case $1 in -h|--help) usage; exit 0 ;; esac
vmid=$1; shift
lab_vmid_ok "$vmid" || exit 2
run="" pass="" stages="setup 00 01 02 03 04 05 06 11 10 09" suites=battery tests_ref=${TLANIA_TESTS_REF:-} tests_ref_set=${TLANIA_TESTS_REF:+1}
while [ $# -gt 0 ]; do
    [ $# -ge 2 ] || die "$1 needs a value"
    case $1 in
        --run-dir) run=$2 ;;
        --stages) stages=$2 ;;
        --suites) suites=$2 ;;
        --pass) pass=$2 ;;
        --tests-ref) tests_ref=$2; tests_ref_set=1 ;;
        *) die "unknown option: $1" ;;
    esac
    shift 2
done
for w in $stages; do [[ $w =~ ^[a-z0-9]+$ ]] || die "--stages: bad stage '$w'"; done
[ -n "${stages// /}" ] || die "--stages: give at least one stage"
for w in $suites; do case $w in pages|funca|funcb|battery) ;; *) die "--suites: unknown suite '$w'" ;; esac; done
[ -n "${suites// /}" ] || die "--suites: give at least one suite"
[ -z "$tests_ref_set" ] || lab_ref_ok "$tests_ref" || die "--tests-ref: bad revision"
# media/ may have been removed after the install (it duplicates the passwords): the pass then
# rebuilds media/firstboot.answers from admin.pw and mariadb.pw, as lab/iso-answers.sh writes it
{ [ -n "$run" ] && [ -d "$run" ] && [ -r "$run/id_ed25519" ] && [ -r "$run/root.pw" ] &&
    { [ -r "$run/media/firstboot.answers" ] || { [ -r "$run/admin.pw" ] && [ -r "$run/mariadb.pw" ]; }; }; } ||
    die "--run-dir DIR from lab/iso-answers.sh is required"
run=$(cd "$run" && pwd)
if [ -z "$pass" ]; then
    pass=1
    while [ -e "$run/pass-$pass" ]; do pass=$((pass + 1)); done
fi
[[ $pass =~ ^[1-9][0-9]{0,2}$ ]] || die "--pass: a number from 1"
P=$run/pass-$pass
[ ! -e "$P" ] || die "pass directory exists: pass-$pass (each pass needs its own)"
command -v jq >/dev/null || die "missing tool: jq"

# the pass directory: a copy of the run directory's inputs, never its results
(umask 077 && mkdir "$P")
for f in id_ed25519 id_ed25519.pub root.pw admin.pw mariadb.pw known_hosts; do
    [ ! -e "$run/$f" ] || cp -p "$run/$f" "$P/$f"
done
if [ -d "$run/media" ]; then
    cp -pR "$run/media" "$P/media"
else
    (umask 077 && mkdir "$P/media" &&
        { printf 'TLANIA_MARIADB_PASSWORD=%s\n' "$(cat "$run/mariadb.pw")"
          printf 'TLANIA_ADMIN_PASSWORD=%s\n' "$(cat "$run/admin.pw")"; } > "$P/media/firstboot.answers")
fi

port=$((28000 + vmid)) tunnel="" started=0 stopped=0
close_tunnel() {
    [ -n "$tunnel" ] || return 0
    kill "$tunnel" 2>/dev/null || true
    wait "$tunnel" 2>/dev/null || true
    tunnel=""
}
stop_vm() {
    [ "$started" = 1 ] && [ "$stopped" = 0 ] || return 0
    stopped=1
    lab_vm_stop "$vmid"
}
cleanup() {
    close_tunnel
    stop_vm || true
}
trap cleanup EXIT
trap 'exit 143' TERM
trap 'exit 130' INT
trap 'exit 129' HUP

# write_summary RESULT [NOTE]: the stage lines, an optional note, the result line
write_summary() {
    {
        echo "vmid $vmid pass $pass snapshot installed suites $suites"
        grep -a '^tests-ref ' "$P/stages.txt" 2>/dev/null | tail -n1 || true
        grep -aE '^[^:]+: (PASS|FAIL)' "$P/stages.txt" 2>/dev/null || true
        [ -z "${2:-}" ] || echo "$2"
        echo "result $1"
    } > "$P/summary"
    cat "$P/summary"
}
red() { log "$1"; close_tunnel; stop_vm || true; write_summary RED "$1"; exit 1; }

log "VM $vmid pass $pass: rollback to installed"
lab_require_tag "$vmid" || red "owner tag check failed"
lab_vm_rollback "$vmid" installed || red "rollback to installed failed"
started=1
lab_vm_start "$vmid" || red "start failed"
lab_guest_agent_wait "$vmid" "${LAB_AGENT_TIMEOUT:-300}" || red "no guest agent"
# the agent answers before the guest's network is configured: poll for the address
waited=0
until lab_guest_addr "$vmid" 2>/dev/null; do
    [ "$waited" -lt "${LAB_ADDR_TIMEOUT:-180}" ] || red "no guest address"
    sleep "${LAB_POLL_INTERVAL:-3}"; waited=$((waited + ${LAB_POLL_INTERVAL:-3} + 1))
done
addr=$LAB_GUEST_ADDR
sshkey=(-i "$P/id_ed25519" -o UserKnownHostsFile="$P/known_hosts" -o StrictHostKeyChecking=accept-new
        -o BatchMode=yes -o LogLevel=ERROR)
waited=0
until ssh "${sshkey[@]}" -o ConnectTimeout=10 "root@$addr" true </dev/null >/dev/null 2>&1; do
    [ "$waited" -lt "${LAB_SSH_TIMEOUT:-300}" ] || red "no SSH on the guest"
    sleep 10; waited=$((waited + 10))
done
# SSH answers before asterisk.service has its control socket: a suite started then fails with
# "Unable to connect to remote asterisk" (rc1 VM 209 pass 2, rc2 VM 202 pass 1); wait until
# `asterisk -rx 'core show version'` answers, each probe bounded, LAB_ASTERISK_TIMEOUT overall
waited=0
until ssh "${sshkey[@]}" -o ConnectTimeout=10 "root@$addr" \
    "timeout 15 asterisk -rx 'core show version' 2>/dev/null | grep -q '^Asterisk '" </dev/null >/dev/null 2>&1; do
    [ "$waited" -lt "${LAB_ASTERISK_TIMEOUT:-300}" ] || red "Asterisk not answering on the guest"
    sleep "${LAB_POLL_INTERVAL:-3}"; waited=$((waited + ${LAB_POLL_INTERVAL:-3} + 1))
done

# the tunnel: the same forward as lab/pve-iso-install.sh --stages (qemu-iso-stages.sh only
# connects to the loopback); its errors would name the guest address, so they are discarded
ssh "${sshkey[@]}" -o ExitOnForwardFailure=yes -o ServerAliveInterval=30 \
    -N -L "127.0.0.1:$port:127.0.0.1:22" "root@$addr" </dev/null >/dev/null 2>&1 &
tunnel=$!
sleep "${LAB_TUNNEL_SETTLE:-3}"
kill -0 "$tunnel" 2>/dev/null || { tunnel=""; red "tunnel on 127.0.0.1:$port failed"; }
log "suites '$suites' (battery: $stages) through 127.0.0.1:$port into pass-$pass"
set +e
PSTN=0 "$here/qemu-iso-stages.sh" --run-dir "$P" --ssh-port "$port" --stages "$suites" --battery "$stages" \
    ${tests_ref_set:+--tests-ref "$tests_ref"}
src=$?
set -e
close_tunnel
stop_vm || log "stop failed"
if [ "$src" = 0 ] && grep -aqE '^[^:]+: PASS' "$P/stages.txt" 2>/dev/null &&
    ! grep -aqE '^[^:]+: FAIL' "$P/stages.txt"; then
    write_summary GREEN "stages rc=$src"
else
    write_summary RED "stages rc=$src"
    exit 1
fi
