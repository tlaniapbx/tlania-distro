#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# shellcheck disable=SC2015,SC2016,SC2317,SC2329  # ok/bad always return 0; literal patterns; stubs called by the cut block (SC2317 on shellcheck 0.10, SC2329 on 0.11+)
# lab/pve-iso-install.sh --stages LIST / --snapshot NAME (T19.6 rows as one command each):
# after the guest checks, the suites of lab/qemu-iso-stages.sh run through an SSH tunnel on
# the loopback (that script only connects there), then the guest is shut down and the
# snapshot is taken powered off. A red check or a red suite skips the snapshot and leaves the
# guest running for inspection. The block between the "post-checks" markers is cut out of
# the script and run with stubbed lab calls; the option checks run the script itself before
# it reads any lab environment. Runs no network tool.
set -u
# shellcheck source=lab/tests/lib.sh
. "$(dirname "$0")/lib.sh"

script=$LAB_TOP/lab/pve-iso-install.sh
W=$(mktemp -d)
trap 'rm -rf "$W"' EXIT

# --- option checks (fail before lab_init: TLANIA_LAB unset, no network) -----------------------
mkdir -p "$W/rd"; : > "$W/rd/admin.pw"; : > "$W/rd/id_ed25519"
opt() { env -u TLANIA_LAB -u TLANIA_PVE_ENV bash "$script" 206 --run-dir "$W/rd" --iso i:iso/a.iso --answers i:iso/b.iso "$@" 2>&1; }
out=$(opt --stages "pages bogus"); rc=$?
[ "$rc" != 0 ] && grep -q 'unknown stage: bogus' <<<"$out" && ok "--stages rejects an unknown suite" || bad "--stages rejects an unknown suite (rc $rc: $out)"
out=$(opt --snapshot 'bad name'); rc=$?
[ "$rc" != 0 ] && grep -q 'snapshot name' <<<"$out" && ok "--snapshot rejects a bad name" || bad "--snapshot rejects a bad name (rc $rc: $out)"
out=$(opt --stages pages --tests-ref 'a..b'); rc=$?
[ "$rc" != 0 ] && grep -q 'tests-ref: bad revision' <<<"$out" && ok "--tests-ref rejects a malformed revision" || bad "--tests-ref rejects a malformed revision (rc $rc: $out)"
out=$(opt --stages "pages funca" --snapshot installed); rc=$?
grep -q 'unknown\|snapshot name' <<<"$out" && bad "valid --stages/--snapshot accepted ($out)" || ok "valid --stages/--snapshot accepted (then stops at the lab environment)"

# --- the post-checks block ---------------------------------------------------------------------
sed -n '/^# post-checks begin/,/^# post-checks end/p' "$script" > "$W/block.sh"
if [ -s "$W/block.sh" ]; then ok "post-checks block found in pve-iso-install.sh"; else bad "post-checks block found in pve-iso-install.sh"; fi

# run_block NAME CRC STAGES_RC STAGES SNAPNAME [SEED]: runs (TESTS_REF in the environment: --tests-ref) the block in a strict shell with stubs;
# the calls land in $W/NAME/calls, the summary in $W/NAME/run/summary.txt; prints the exit code.
# SEED (optional) is appended to summary.txt first: the lines an earlier attempt left there.
run_block() {
    local d=$W/$1
    mkdir -p "$d/run" "$d/here" "$d/bin"
    : > "$d/calls"; echo "vmid 206" > "$d/run/summary.txt"
    [ -z "${6:-}" ] || printf '%s\n' "$6" >> "$d/run/summary.txt"
    # the stub records its arguments and writes the tests-ref line the real script writes
    printf '#!/bin/sh\necho "stages $*" >> %q\nr=gui=HEAD,battery=debian13; [ "$7" = --tests-ref ] && r=$8\necho "tests-ref $r tlania-distro 1 tlaniaPBX 2 tlania-security none" >> %q\nexit %s\n' \
        "$d/calls" "$d/run/stages.txt" "$3" > "$d/here/qemu-iso-stages.sh"
    # the tunnel: a fake ssh that records its arguments and stays alive like ssh -N
    printf '#!/bin/sh\necho "ssh $*" >> %q\necho $$ > %q\nexec sleep 30\n' "$d/calls" "$d/tunnel.pid" > "$d/bin/ssh"
    chmod +x "$d/here/qemu-iso-stages.sh" "$d/bin/ssh"
    (
        set -euo pipefail
        PATH=$d/bin:$PATH
        # shellcheck disable=SC2034  # used by the block
        vmid=206 ip=guest-addr fw=uefi cpu=Nehalem iso=i:iso/x.iso run=$d/run here=$d/here base=/nodes/n/qemu/206 crc=$2 stages=$4 snapname=$5
        # shellcheck disable=SC2034  # used by the block
        [ -z "${TESTS_REF:-}" ] || { tests_ref=$TESTS_REF tests_ref_set=1; }
        stamp() { echo "stamp $*" >> "$d/calls"; }
        lab_log() { :; }
        lab_task() { echo "task $*" >> "$d/calls"; }
        lab_wait_status() { echo "wait $*" >> "$d/calls"; }
        # shellcheck source=/dev/null
        . "$W/block.sh"
    ) >/dev/null 2>&1
    echo $?
}

# green run, pages + snapshot
rc=$(run_block g 0 0 "pages" installed); c=$W/g/calls; s=$W/g/run/summary.txt
[ "$rc" = 0 ] && ok "green: block exits 0" || bad "green: block exits 0 (rc $rc)"
grep -Eq '^ssh .*-N .*-L 127\.0\.0\.1:[0-9]+:127\.0\.0\.1:22 .*root@guest-addr' "$c" && ok "green: tunnel to the guest's port 22 on the loopback" || bad "green: tunnel to the guest's port 22 on the loopback ($(cat "$c"))"
grep -Eq '^ssh .*-i [^ ]*/run/id_ed25519 ' "$c" && ok "green: tunnel uses the run key" || bad "green: tunnel uses the run key"
port=$(sed -En 's/^ssh .*-L 127\.0\.0\.1:([0-9]+):.*/\1/p' "$c" | head -1)
grep -Eq "^stages --run-dir [^ ]*/run --ssh-port ${port:-X} --stages pages$" "$c" && ok "green: stages run on the tunnel port" || bad "green: stages run on the tunnel port ($(cat "$c"))"
tp=$(cat "$W/g/tunnel.pid" 2>/dev/null)
[ -n "$tp" ] && ! kill -0 "$tp" 2>/dev/null && ok "green: tunnel closed after the stages" || bad "green: tunnel closed after the stages (pid '$tp')"
grep -Eq '^task POST /nodes/n/qemu/206/status/shutdown' "$c" && ok "green: guest shut down" || bad "green: guest shut down"
grep -Eq '^wait 206 qemu stopped' "$c" && ok "green: waits for stopped" || bad "green: waits for stopped"
grep -Eq '^task POST /nodes/n/qemu/206/snapshot .*snapname=installed' "$c" && ok "green: snapshot installed taken" || bad "green: snapshot installed taken"
[ "$(grep -n shutdown "$c" | cut -d: -f1)" -lt "$(grep -n 'snapname=' "$c" | cut -d: -f1 || echo 0)" ] 2>/dev/null && ok "green: snapshot after the shutdown" || bad "green: snapshot after the shutdown"
grep -qx 'stages pages rc=0' "$s" && ok "green: summary has the stages result" || bad "green: summary has the stages result ($(cat "$s"))"
grep -qx 'snapshot installed (powered off)' "$s" && ok "green: summary names the snapshot" || bad "green: summary names the snapshot"
grep -qx 'tests-ref gui=HEAD,battery=debian13 tlania-distro 1 tlaniaPBX 2 tlania-security none' "$s" &&
    ok "green: summary records the default sources" || bad "green: summary records the default sources ($(cat "$s"))"

# --tests-ref: passed to the stages, recorded in the summary
rc=$(TESTS_REF=tlania-0.1.0-alpha.3-rc1 run_block t 0 0 "pages" installed); c=$W/t/calls; s=$W/t/run/summary.txt
grep -Eq '^stages --run-dir [^ ]*/run --ssh-port [0-9]+ --stages pages --tests-ref tlania-0.1.0-alpha.3-rc1$' "$c" &&
    ok "--tests-ref: passed to qemu-iso-stages.sh" || bad "--tests-ref passed ($(cat "$c"))"
[ "$(grep -c '^tests-ref ' "$s")" = 1 ] && grep -qx 'tests-ref tlania-0.1.0-alpha.3-rc1 tlania-distro 1 tlaniaPBX 2 tlania-security none' "$s" &&
    ok "--tests-ref: summary records the revision once" || bad "--tests-ref recorded ($(cat "$s"))"

# red suite: no snapshot, guest left running
rc=$(run_block r 0 1 "pages" installed); c=$W/r/calls; s=$W/r/run/summary.txt
[ "$rc" = 0 ] && ok "red suite: block completes" || bad "red suite: block completes (rc $rc)"
grep -q 'snapshot\|shutdown' "$c" && bad "red suite: no shutdown, no snapshot" || ok "red suite: no shutdown, no snapshot"
grep -qx 'stages pages rc=1' "$s" && ok "red suite: summary has rc=1" || bad "red suite: summary has rc=1"
grep -q '^snapshot skipped' "$s" && ok "red suite: summary says snapshot skipped" || bad "red suite: summary says snapshot skipped"

# red checks: stages not run, no snapshot
rc=$(run_block k 1 0 "pages" installed); c=$W/k/calls; s=$W/k/run/summary.txt
grep -q '^stages\|^ssh\|snapshot' "$c" && bad "red checks: no stages, no snapshot" || ok "red checks: no stages, no snapshot"
grep -q '^snapshot skipped' "$s" && ok "red checks: summary says snapshot skipped" || bad "red checks: summary says snapshot skipped"

# neither option: the block does nothing (previous behaviour: guest left running)
rc=$(run_block n 0 0 "" ""); c=$W/n/calls; s=$W/n/run/summary.txt
[ "$rc" = 0 ] && [ ! -s "$c" ] && [ "$(cat "$s")" = "vmid 206" ] && ok "no options: block is a no-op" || bad "no options: block is a no-op (rc $rc: $(cat "$c"))"

# resumed run: a retried stage and its snapshot replace the earlier attempt's lines
rc=$(run_block e 0 0 "pages" installed "$(printf 'result GREEN\nstages pages rc=2\nsnapshot skipped (stages red; guest left running)')"); s=$W/e/run/summary.txt
[ "$rc" = 0 ] && ok "resumed: block exits 0" || bad "resumed: block exits 0 (rc $rc)"
[ "$(grep -c '^stages ' "$s")" = 1 ] && grep -qx 'stages pages rc=0' "$s" && ok "resumed: one stages line, the retry's rc=0" || bad "resumed: one stages line, the retry's rc=0 ($(cat "$s"))"
[ "$(grep -c '^snapshot ' "$s")" = 1 ] && grep -qx 'snapshot installed (powered off)' "$s" && ok "resumed: one snapshot line, the retry's" || bad "resumed: one snapshot line, the retry's ($(cat "$s"))"
[ "$(head -2 "$s" | paste -sd'|')" = "vmid 206|result GREEN" ] && ok "resumed: earlier non-stage lines kept in order" || bad "resumed: earlier non-stage lines kept in order ($(cat "$s"))"
left=$(cd "$W/e/run" && for f in * .[!.]*; do [ -e "$f" ] && [ "$f" != stages.txt ] && echo "$f"; done)
[ "$left" = summary.txt ] && ok "resumed: no temporary file left in the run directory" || bad "resumed: no temporary file left ($(ls -A "$W/e/run"))"

# snapshot only (no stages)
rc=$(run_block o 0 0 "" installed); c=$W/o/calls
grep -q '^ssh\|^stages' "$c" && bad "snapshot only: no tunnel, no stages" || ok "snapshot only: no tunnel, no stages"
grep -Eq 'snapname=installed' "$c" && ok "snapshot only: snapshot taken" || bad "snapshot only: snapshot taken"

summary
