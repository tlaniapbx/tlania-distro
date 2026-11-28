#!/usr/bin/env bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# Reboots and power cuts at idle on a Tlania guest installed by lab/qemu-iso-install.sh (T19.7;
# local QEMU replaces the Proxmox lab, L163).
#
#   lab/resilience.sh --run-dir DIR --ssh-port N [--reboots N] [--resets N]
#                     [--battery "11"] [--no-battery] [--boot-timeout S]
#
# DIR is the run directory of lab/iso-answers.sh + lab/qemu-iso-install.sh: id_ed25519,
# admin.pw, root.pw, media/firstboot.answers and qmp.sock (the QMP monitor of the running guest).
# Events, in order: --reboots (default 3) "systemctl reboot" from the guest, then --resets
# (default 1) QMP "system_reset" on DIR/qmp.sock: the virtual power button is not pressed, the
# machine restarts at once and loses every write the guest had not yet handed to its disk (the
# QEMU process lives on, so what reached the virtual disk stays: a power cut of the guest, not
# of the host). Before each event the guest must be idle (0 active calls); after it:
#   1 boot     the boot id changes and SSH is back within --boot-timeout s (default 900)
#   2 checks   lab/lib/resilience-checks.sh: system running, the PBX services active, 0 failed
#              units, mariadb-check --all-databases OK, PRAGMA integrity_check ok on every
#              /var/www/db/*.db
#   3 guest    iso/lib/guest-checks.sh (the install's checks): RESUMEN FAIL=0
#   4 battery  lab/qemu-iso-stages.sh --stages battery --battery "11" (the real-server battery's
#              stage 11, services; --battery changes the stage list, --no-battery skips it).
#              The battery's setup stage must have run before (lab/soak.sh or the install's
#              --stages "checks battery" --battery "setup 00 01")
# Results: DIR/resilience-<UTC time>/ with one directory per event (checks.txt, guest-checks.txt,
# stages-run.log, battery.log: that event's copy, with its first "FAIL:" lines in the summary
# when the battery fails) and summary.txt, one line per event and step, then "RESILIENCE: PASS" or
# "RESILIENCE: FAIL (...)". Exit 0 only on PASS, 1 on a failure, 2 on bad options.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
# shellcheck source=lab/lib/soak.sh
. "$here/lib/soak.sh"
usage() { sed -n '2,/^set -euo/p' "$0" | sed '$d; s/^# \{0,1\}//'; }
[ $# -ge 1 ] || { usage >&2; exit 2; }
run="" port="" reboots=3 resets=1 battery=11 btimeout=900
while [ $# -gt 0 ]; do
    case $1 in
        -h|--help) usage; exit 0 ;;
        --run-dir) run=$2; shift 2 ;;
        --ssh-port) port=$2; shift 2 ;;
        --reboots) reboots=$2; shift 2 ;;
        --resets) resets=$2; shift 2 ;;
        --battery) battery=$2; shift 2 ;;
        --no-battery) battery=""; shift ;;
        --boot-timeout) btimeout=$2; shift 2 ;;
        *) echo "unknown option: $1" >&2; exit 2 ;;
    esac
done
bad() { echo "resilience: $*" >&2; exit 2; }
for n in "$port" "$reboots" "$resets" "$btimeout"; do
    case $n in ''|*[!0-9]*) bad "--ssh-port, --reboots, --resets and --boot-timeout take whole numbers" ;; esac
done
[ $((reboots + resets)) -gt 0 ] || bad "nothing to do: --reboots 0 and --resets 0"
{ [ -d "$run" ] && [ -r "$run/id_ed25519" ] && [ -r "$run/admin.pw" ] && [ -r "$run/root.pw" ]; } ||
    bad "--run-dir DIR from lab/iso-answers.sh is required"
run=$(cd "$run" && pwd)
[ "$resets" = 0 ] || [ -S "$run/qmp.sock" ] || bad "--resets needs the guest's QMP socket $run/qmp.sock (lab/qemu-iso-install.sh)"
sshopts=(-F none -i "$run/id_ed25519" -p "$port" -o UserKnownHostsFile="$run/known_hosts"
      -o StrictHostKeyChecking=accept-new -o ConnectTimeout=10 -o BatchMode=yes -o LogLevel=ERROR)
sshc=(ssh "${sshopts[@]}" root@127.0.0.1)   # stdin to the guest
sshn=(ssh -n "${sshopts[@]}" root@127.0.0.1) # no stdin
"${sshn[@]}" true || { echo "resilience: no SSH as root on 127.0.0.1:$port" >&2; exit 1; }
out=$run/resilience-$(date -u +%Y%m%dT%H%M%SZ)-$$
mkdir -m 700 "$out"
S=$out/summary.txt
failed=""
log() { printf '[%s] %s\n' "$(date +%T)" "$*"; }
# install_provenance SUMMARY: the "iso sha256" and "tlania packages:" lines that
# lab/qemu-iso-install.sh wrote in the install's summary.txt (the ISO and the Tlania package
# versions this guest runs), or one line saying they are unknown (T19.8)
install_provenance() {
    grep -aE '^(iso sha256|tlania packages:) ' "$1" 2>/dev/null ||
        echo "iso sha256 unknown (no 'iso sha256' line in $1)"
}
note() { echo "$*" | tee -a "$S"; }
step() { # EVENT STEP RC DETAIL
    if [ "$3" = 0 ]; then note "$1 $2: PASS $4"; else note "$1 $2: FAIL $4"; failed="$failed $1/$2"; fi
}
install_provenance "$run/summary.txt" | tee -a "$S"
boot_id() { "${sshn[@]}" 'cat /proc/sys/kernel/random/boot_id' 2>/dev/null; }
wait_boot() { # OLD_BOOT_ID: SSH back with another boot id
    local waited=0 id
    while [ "$waited" -lt "$btimeout" ]; do
        id=$(boot_id || true)
        [ -n "$id" ] && [ "$id" != "$1" ] && return 0
        sleep 10; waited=$((waited + 10))
    done
    return 1
}
# the CPU and firmware rows of the install (its summary.txt first line) for guest-checks.sh
first=$(head -n1 "$run/summary.txt" 2>/dev/null || true)
case $(sed -n 's/.*cpu \([^ ]*\).*/\1/p' <<< "$first") in
    qemu64|kvm64) row=v1 ;; Nehalem*) row=v2 ;; *) row=host ;;
esac
fwrow=$(sed -n 's/^local qemu firmware \([^ ]*\).*/\1/p' <<< "$first")

events=()
for i in $(seq 1 "$reboots"); do events+=("reboot-$i"); done
for i in $(seq 1 "$resets"); do events+=("reset-$i"); done
for ev in "${events[@]}"; do
    d=$out/$ev; mkdir -m 700 "$d"
    # idle: no call in progress (the soak generator stopped)
    calls=$("${sshn[@]}" "asterisk -rx 'core show channels count'" 2>/dev/null | awk '/active call/ {print $1}')
    if [ "${calls:-x}" != 0 ]; then step "$ev" idle 1 "(active calls: ${calls:-unknown})"; continue; fi
    old=$(boot_id) t0=$(date +%s)
    log "$ev"
    case $ev in
        reboot-*) "${sshn[@]}" 'systemctl reboot' 2>/dev/null || true ;;
        reset-*) rc=0; qmp_exec "$run/qmp.sock" system_reset 2> "$d/qmp.txt" || rc=$?
                 [ "$rc" = 0 ] || { step "$ev" reset 1 "($(cat "$d/qmp.txt"))"; continue; } ;;
    esac
    if ! wait_boot "$old"; then step "$ev" boot 1 "(no SSH with a new boot id after ${btimeout}s)"; break; fi
    step "$ev" boot 0 "($(( $(date +%s) - t0 )) s to SSH)"
    rc=0; timeout 900 "${sshc[@]}" bash -s < "$here/lib/resilience-checks.sh" > "$d/checks.txt" 2>&1 || rc=$?
    step "$ev" checks "$rc" "($(grep -E '^RESUMEN' "$d/checks.txt" || echo "rc $rc"); $(grep -E '^FAIL' "$d/checks.txt" | head -3 | tr '\n' ' '))"
    rc=0
    "${sshc[@]}" 'umask 077; cat > /root/t197-admin.pw' < "$run/admin.pw"
    timeout 1200 "${sshc[@]}" bash -s /root/t197-admin.pw "$row" ${fwrow:+"$fwrow"} < "$here/../iso/lib/guest-checks.sh" > "$d/guest-checks.txt" 2>&1 || rc=$?
    "${sshn[@]}" 'rm -f /root/t197-admin.pw' || true
    step "$ev" guest-checks "$rc" "($(grep -E '^RESUMEN' "$d/guest-checks.txt" || echo "rc $rc"); $(grep -E '^FAIL' "$d/guest-checks.txt" | head -3 | tr '\n' ' '))"
    if [ -n "$battery" ]; then
        rc=0
        "$here/qemu-iso-stages.sh" --run-dir "$run" --ssh-port "$port" --stages battery --battery "$battery" \
            > "$d/stages-run.log" 2>&1 || rc=$?
        # the runner rewrites DIR/battery.log on every call: keep this event's copy
        cp "$run/battery.log" "$d/battery.log" 2>/dev/null || true
        step "$ev" "battery-${battery// /+}" "$rc" "($(grep -E '^battery' "$d/stages-run.log" | tail -1)$(
            [ "$rc" = 0 ] || grep -E '^FAIL: ' "$d/battery.log" 2>/dev/null | head -3 | sed 's/^/; /' | tr -d '\n'))"
    fi
done
if [ -n "$failed" ]; then note "RESILIENCE: FAIL (${failed# })"; exit 1; fi
note "RESILIENCE: PASS (${#events[@]} events: ${events[*]})"
