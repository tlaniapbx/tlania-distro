#!/usr/bin/env bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# Install the Tlania ISO unattended in a local QEMU/KVM guest and check the result (T17.5,
# local equivalent of lab/pve-iso-install.sh for when the Proxmox lab is not available).
#
#   lab/qemu-iso-install.sh --run-dir DIR --iso FILE [--firmware bios|uefi|uefi-sb] [--cpu TYPE]
#                           [--memory MB] [--ssh-port N] [--https-port N]
#                           [--install-timeout S] [--firstboot-timeout S]
#                           [--stages "checks pages funca funcb battery"] [--battery "setup 00 ..."]
#                           [--inventory DIR] [--f8-retries N] [--f8-window S]
#                           [--cdrom-bus ahci|scsi]
#
# DIR is a run directory made by lab/iso-answers.sh (0700: admin.pw, id_ed25519,
# answers.iso, ...). Everything the guest needs lives in DIR: disk.qcow2 (20 GB, virtio =
# /dev/vda), OVMF variables (uefi), serial.log, qmp.sock (screendump: see below), pid file.
# Steps, each timed into DIR/timings.txt:
#   1 install   ISO + answers disc on one virtio-scsi controller (default), no NIC at all (-nic none); QEMU ends when
#               d-i powers the guest off; serial.log must hold the TLANIA-LATE-DONE marker.
#               --cdrom-bus scsi (default since the F8 study: AHCI 19/100 firmware failures, scsi 0/118)
#               puts both discs on one virtio-scsi controller; --cdrom-bus ahci uses the q35 SATA ports
#               (scsi-cd, the ISO first: scsi-id 0 with bootindex 0, the answers disc scsi-id 1);
#               (FX-97 experiment, see F8 below)
#   2 firstboot from the disk, CDs gone, user-mode NIC restricted to the host (restrict=on:
#               the guest has no route out) with SSH and HTTPS forwarded to 127.0.0.1;
#               waits until every first-boot marker is gone
#   3 checks    iso/lib/guest-checks.sh over SSH (root key of the run), inventory
#               (dpkg-query -W, enabled units) saved in DIR; iso/lib/inventory-check.sh on
#               dpkg-query.txt against the ISO's packages.tsv and netinst-packages.tsv
#               (inventory.txt: every installed name=version is in one of them, FX-91, and at a
#               pool version when the pools carry the package, FX-90). The two lists are read
#               from --inventory DIR, by default the ISO's directory (build-iso.sh --out; a
#               *-lab-only-amd64.iso reads lab-only-packages.tsv and
#               lab-only-netinst-packages.tsv); without them nothing is started
#   4 reboot    only when --stages names pages, funca, funcb or battery: the guest is powered
#               off and booted again with an unrestricted user-mode NIC (the battery installs
#               build tools with apt-get); lab/guest-online-sources.sh first disables the
#               online Tlania source, unpublished until T20, and adds a Debian mirror only
#               when the guest has none enabled (test-only changes, listed in summary.txt)
#   5 stages    lab/qemu-iso-stages.sh (GUI batteries and the real-server battery)
# F8 (FX-97): an install attempt whose firmware never starts the installer (OVMF/shim serial
# text "Unexpected return from initial read: Device Error", "Failed to load image
# \EFI\BOOT\grubx64.efi: Device Error" or "BdsDxe: No bootable option", or disk.qcow2 not
# written within --f8-window S, default 300, at least 60: d-i writes the disk well before) is
# stopped at once and retried up to --f8-retries N times (default 2); after the last one
# summary.txt says "F8: firmware could not read the installer from the DVD", class
# harness/firmware, "result RED", and the exit is 3. SIGINT, SIGTERM or SIGHUP during the install
# stops that attempt's QEMU (its timeout process group), keeps disk.qcow2 and the serial log,
# stamps "install-interrupted" in timings.txt and exits 128+signal.
# summary.txt: timings, one line per suite, "result GREEN" or "result RED". --stages defaults
# to "checks" (always run).
# The guest is left running (pid in DIR/qemu.pid) for more checks; stop it with
#   ssh -F none -i DIR/id_ed25519 -p PORT root@127.0.0.1 poweroff
# Never stop it while steps 1-2 run. A stalled install (a question on screen) is seen with
#   echo '{"execute":"qmp_capabilities"}{"execute":"screendump","arguments":{"filename":"F.ppm"}}' \
#       | socat - UNIX-CONNECT:DIR/qmp.sock
# uefi-sb: Secure Boot with Debian's OVMF and the Microsoft keys enrolled, from the directory
# OVMF_SB_DIR that iso/fetch-ovmf.sh fills; the guest checks then demand SecureBoot enabled and
# summary.txt carries the guest's "mokutil --sb-state".
# uefi: Debian's OVMF without Secure Boot (OVMF_CODE_4M.fd, OVMF_VARS_4M.fd) from the directory
# OVMF_DIR, by default OVMF_SB_DIR: iso/fetch-ovmf.sh fills one directory for both. Another
# firmware is chosen file by file with OVMF_CODE and OVMF_VARS (Arch's edk2-ovmf, for example:
# /usr/share/edk2/x64/OVMF_CODE.4m.fd and OVMF_VARS.4m.fd; its 202608 build hangs at the
# TianoCore logo with --cpu qemu64, FX-28).
# Needs qemu-system-x86_64, qemu-img, /dev/kvm, OVMF (above), ssh, socat. Exit 0 only when
# the install, the first boot, the checks, the inventory and every stage passed; 3 on F8 (a
# harness/firmware failure, not the product's); 1 on any other failure.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
usage() { sed -n '2,/^set -euo/p' "$0" | sed '$d; s/^# \{0,1\}//'; }
[ $# -ge 1 ] || { usage >&2; exit 2; }
run="" iso="" fw=uefi cpu=host memory=4096 sport=22401 hport=22443 itimeout=3600 ftimeout=2400
stages=checks battery_stages="" inventory="" f8retries=2 f8window=300 poll=${QEMU_ISO_POLL:-10}
cdbus=scsi
while [ $# -gt 0 ]; do
    case $1 in
        -h|--help) usage; exit 0 ;;
        --run-dir) run=$2; shift 2 ;;
        --iso) iso=$2; shift 2 ;;
        --firmware) fw=$2; shift 2 ;;
        --cpu) cpu=$2; shift 2 ;;
        --memory) memory=$2; shift 2 ;;
        --ssh-port) sport=$2; shift 2 ;;
        --https-port) hport=$2; shift 2 ;;
        --install-timeout) itimeout=$2; shift 2 ;;
        --firstboot-timeout) ftimeout=$2; shift 2 ;;
        --stages) stages=$2; shift 2 ;;
        --battery) battery_stages=$2; shift 2 ;;
        --inventory) inventory=$2; shift 2 ;;
        --f8-retries) f8retries=$2; shift 2 ;;
        --f8-window) f8window=$2; shift 2 ;;
        --cdrom-bus) cdbus=$2; shift 2 ;;
        *) echo "unknown option: $1" >&2; exit 2 ;;
    esac
done
die() { echo "qemu-iso-install: $*" >&2; exit 1; }
{ [ -d "$run" ] && [ -r "$run/admin.pw" ] && [ -r "$run/id_ed25519" ] && [ -r "$run/answers.iso" ]; } ||
    die "--run-dir DIR from lab/iso-answers.sh is required"
[ -r "$iso" ] || die "--iso FILE is required"
# QEMU_ISO_F8_MIN lowers the --f8-window floor for the harness's own tests (stand-in QEMU)
f8min=${QEMU_ISO_F8_MIN:-60}
for n in "$f8retries" "$f8window" "$poll" "$f8min"; do
    case $n in ''|*[!0-9]*) die "--f8-retries N, --f8-window S, QEMU_ISO_POLL and QEMU_ISO_F8_MIN must be whole numbers" ;; esac
done
[ "$poll" -gt 0 ] || die "QEMU_ISO_POLL must be at least 1"
[ "$f8window" -ge "$f8min" ] || die "--f8-window S must be at least $f8min seconds (a smaller window stops installs that are still loading)"
case $cdbus in ahci|scsi) ;; *) die "--cdrom-bus ahci|scsi" ;; esac
[ ! -e "$run/disk.qcow2" ] || die "$run/disk.qcow2 exists: one install per run directory"
for st in $stages; do case $st in checks|pages|funca|funcb|battery) ;; *) die "unknown stage $st" ;; esac; done
# the ISO's package lists for the inventory check (FX-91): build-iso.sh writes them next to it
[ -n "$inventory" ] || inventory=$(dirname "$iso")
pfx=''
case $iso in *-lab-only-amd64.iso) pfx=lab-only- ;; esac
inv_pkgs=$inventory/${pfx}packages.tsv inv_net=$inventory/${pfx}netinst-packages.tsv
# provenance [DPKG_QUERY_TXT]: the summary lines that tie the run to its ISO (sha256 of the file
# installed) and to the Tlania package versions installed from it (T19.8)
iso_sha=$(sha256sum < "$iso" | cut -c1-64)
provenance() {
    echo "iso sha256 $iso_sha $(basename "$iso")"
    [ -z "${1:-}" ] || echo "tlania packages: $(awk -F'\t' '$1 ~ /^tlania/ && $2 != "" { printf "%s%s=%s", s, $1, $2; s = " " } END { if (s == "") printf "none" }' "$1")"
}
{ [ -s "$inv_pkgs" ] && [ -s "$inv_net" ]; } ||
    die "the inventory check needs ${pfx}packages.tsv and ${pfx}netinst-packages.tsv of the ISO in $inventory (build-iso.sh --out; --inventory DIR)"
ovmf=${OVMF_DIR:-${OVMF_SB_DIR:-}}
fwargs=() machine=q35,accel=kvm
case $fw in
    bios) ;;
    uefi)
        code=${OVMF_CODE:-$ovmf/OVMF_CODE_4M.fd} vars=${OVMF_VARS:-$ovmf/OVMF_VARS_4M.fd}
        if [ ! -r "$code" ] || [ ! -r "$vars" ]; then
            die "uefi needs Debian's OVMF (OVMF_CODE_4M.fd, OVMF_VARS_4M.fd) in OVMF_DIR or OVMF_SB_DIR filled by iso/fetch-ovmf.sh, or OVMF_CODE and OVMF_VARS"
        fi
        fwargs=(-drive "if=pflash,format=raw,unit=0,readonly=on,file=$code"
                -drive "if=pflash,format=raw,unit=1,file=$run/ovmf-vars.fd") ;;
    uefi-sb)
        sb=${OVMF_SB_DIR:-}
        if [ ! -r "$sb/OVMF_CODE_4M.secboot.fd" ] || [ ! -r "$sb/OVMF_VARS_4M.ms.fd" ]; then
            die "uefi-sb needs OVMF_SB_DIR filled by iso/fetch-ovmf.sh"
        fi
        vars=$sb/OVMF_VARS_4M.ms.fd machine=q35,accel=kvm,smm=on
        # shellcheck disable=SC2054  # commas belong to the QEMU option value
        fwargs=(-global driver=cfi.pflash01,property=secure,value=on
                -drive "if=pflash,format=raw,unit=0,readonly=on,file=$sb/OVMF_CODE_4M.secboot.fd"
                -drive "if=pflash,format=raw,unit=1,file=$run/ovmf-vars.fd") ;;
    *) die "--firmware bios|uefi|uefi-sb" ;;
esac
T=$run/timings.txt
oneline() { tr -s '\n' ' ' | sed 's/ $//'; } # guest text on one line, quotes kept (not xargs)
stamp() { printf '%s %s %s\n' "$(date -u +%FT%TZ)" "$(date +%s)" "$1" >> "$T"; }
log() { printf '[%s] %s\n' "$(date +%T)" "$*"; }
qemu_common=(qemu-system-x86_64 -name "tlania-$fw-$cpu" -machine "$machine" -cpu "$cpu"
             -smp 2 -m "$memory" "${fwargs[@]}" -display none -vga std
             -qmp "unix:$run/qmp.sock,server=on,wait=off"
             -drive "file=$run/disk.qcow2,if=virtio,format=qcow2,cache=unsafe,discard=unmap")

# the two discs of the install: AHCI (ide-cd on the q35 SATA ports) or one virtio-scsi
# controller (OVMF's VirtioScsiDxe, SeaBIOS's virtio-scsi boot); the drives are the same.
# The boot order: -boot order=dc on AHCI; bootindex alone on scsi (QEMU: do not combine them)
cdargs=(-drive "if=none,id=cd0,media=cdrom,readonly=on,file=$iso"
        -drive "if=none,id=cd1,media=cdrom,readonly=on,file=$run/answers.iso")
bootargs=()
# shellcheck disable=SC2054  # commas belong to the QEMU option value
if [ "$cdbus" = scsi ]; then
    cdargs+=(-device virtio-scsi-pci,id=scsi0
             -device scsi-cd,bus=scsi0.0,scsi-id=0,lun=0,drive=cd0,bootindex=0
             -device scsi-cd,bus=scsi0.0,scsi-id=1,lun=0,drive=cd1)
else
    bootargs=(-boot order=dc)
    cdargs+=(-device ide-cd,drive=cd0,bus=ide.0 -device ide-cd,drive=cd1,bus=ide.1)
fi
log "install: firmware $fw, cpu $cpu, cdrom bus $cdbus, ISO $iso"
stamp install-start
# QEMU ends on d-i's power-off; the timeout is the guard for a stalled install. F8 (FX-97): the
# firmware sometimes never starts the installer (shim on the AHCI DVD: "Unexpected return from
# initial read: Device Error, buffersize 0", "Failed to load image \EFI\BOOT\grubx64.efi:
# Device Error", then the boot-manager fallback "BdsDxe: No bootable option"; seen with the
# host loaded). Every attempt is watched every QEMU_ISO_POLL s (default 10): that serial text,
# or a disk.qcow2 still at its created size after --f8-window s, ends that QEMU (its own pid
# only) at once; its serial log is kept as serial-install-f8-N.log and the install is retried
# up to --f8-retries times. A written disk is never F8: a stall then is the install timeout.
f8_serial() { # SERIALLOG: the firmware's F8 text
    grep -aqF -e 'Unexpected return from initial read: Device Error' \
        -e 'Failed to load image \EFI\BOOT\grubx64.efi: Device Error' \
        -e 'BdsDxe: No bootable option or device was found' "$1" 2>/dev/null
}
attempt=0 f8="" qpid=""
interrupted() { # SIGNAL CODE: stop the running attempt (timeout's own process group), keep evidence
    trap - INT TERM HUP
    if [ -n "$qpid" ]; then
        kill -TERM -- "-$qpid" 2>/dev/null || kill -TERM "$qpid" 2>/dev/null || true
        wait "$qpid" 2>/dev/null || true
    fi
    stamp "install-interrupted $1 attempt $attempt"
    echo "qemu-iso-install: interrupted by $1 during install attempt $attempt; QEMU stopped, $run/disk.qcow2 and serial-install.log kept" >&2
    exit "$2"
}
trap 'interrupted SIGINT 130' INT
trap 'interrupted SIGTERM 143' TERM
trap 'interrupted SIGHUP 129' HUP
while :; do
    attempt=$((attempt + 1))
    rm -f "$run/disk.qcow2"
    qemu-img create -q -f qcow2 "$run/disk.qcow2" 20G
    size0=$(stat -c %s "$run/disk.qcow2")
    [ "$fw" = bios ] || cp "$vars" "$run/ovmf-vars.fd"
    timeout -k 30 "$itimeout" "${qemu_common[@]}" -nic none "${bootargs[@]}" "${cdargs[@]}" \
        -serial "file:$run/serial-install.log" &
    qpid=$!
    f8="" waited=0
    while kill -0 "$qpid" 2>/dev/null; do
        sleep "$poll"; waited=$((waited + poll))
        if f8_serial "$run/serial-install.log" && [ "$(stat -c %s "$run/disk.qcow2")" = "$size0" ]; then
            f8="firmware could not load grubx64.efi from the DVD (serial)"
        elif [ "$waited" -ge "$f8window" ] && [ "$(stat -c %s "$run/disk.qcow2")" = "$size0" ]; then
            f8="disk not written after ${waited}s"
        fi
        if [ -n "$f8" ]; then
            # best effort: the screen of the failed attempt
            printf '%s' '{"execute":"qmp_capabilities"}{"execute":"screendump","arguments":{"filename":"'"$run/f8-screen-$attempt.ppm"'"}}' |
                timeout 5 socat - "UNIX-CONNECT:$run/qmp.sock" > /dev/null 2>&1 || true
            kill "$qpid" 2>/dev/null || true
            break
        fi
    done
    rc=0; wait "$qpid" || rc=$?; qpid=""
    [ -n "$f8" ] || break
    mv "$run/serial-install.log" "$run/serial-install-f8-$attempt.log" 2>/dev/null || true
    stamp "install-f8 attempt $attempt: $f8"
    [ "$attempt" -le "$f8retries" ] || break
    log "install: F8 on attempt $attempt ($f8), retrying ($attempt of $f8retries retries)"
done
qpid=""
trap - INT TERM HUP
if [ -n "$f8" ]; then
    msg="F8: firmware could not read the installer from the DVD ($attempt attempt$([ "$attempt" = 1 ] || echo s); serial-install-f8-*.log)"
    {
        echo "local qemu firmware $fw cpu $cpu$([ "$cdbus" = scsi ] || echo " cdrom-bus $cdbus")"
        provenance
        awk 'NR>1{print $3, $2-p} {p=$2}' "$T" | sed 's/^/seconds since previous step: /'
        echo "$msg"
        echo "failure class: harness/firmware (F8), not a product failure"
        echo "result RED"
    } > "$run/summary.txt"
    cat "$run/summary.txt"
    echo "qemu-iso-install: $msg" >&2
    exit 3
fi
[ "$rc" = 0 ] || { stamp "install-failed rc=$rc"; die "install did not power off cleanly (rc $rc; 124 = timeout ${itimeout}s)"; }
stamp install-end
grep -a 'TLANIA-LATE-DONE' "$run/serial-install.log" | tr -d '\r' > "$run/late-marker.txt" ||
    die "no TLANIA-LATE-DONE marker on the serial port: late.sh did not run"
log "install powered off: $(cat "$run/late-marker.txt")"

sshc=(ssh -F none -i "$run/id_ed25519" -p "$sport" -o UserKnownHostsFile="$run/known_hosts"
      -o StrictHostKeyChecking=accept-new -o ConnectTimeout=10 -o BatchMode=yes root@127.0.0.1)
boot() { # RESTRICT(on|off) SERIALLOG: boot the installed disk in the background, wait for SSH
    "${qemu_common[@]}" -boot order=c -daemonize -pidfile "$run/qemu.pid" \
        -nic "user,model=virtio-net-pci,restrict=$1,hostfwd=tcp:127.0.0.1:$sport-:22,hostfwd=tcp:127.0.0.1:$hport-:443" \
        -serial "file:$2"
    waited=0
    until "${sshc[@]}" true 2>/dev/null; do
        [ "$waited" -lt "$ftimeout" ] || { stamp ssh-timeout; die "no SSH after ${ftimeout}s"; }
        sleep 10; waited=$((waited + 10))
    done
}
stamp firstboot-start
boot on "$run/serial-firstboot.log"
stamp ssh-up
markers='test -e /var/lib/tlania-firstboot/pending || test -e /var/lib/tlania-firstboot/firewall-pending || test -e /installamp'
while "${sshc[@]}" "$markers" 2>/dev/null; do
    [ "$waited" -lt "$ftimeout" ] || { stamp firstboot-timeout; die "first-boot markers still present after ${ftimeout}s"; }
    sleep 15; waited=$((waited + 15))
done
stamp firstboot-end
"${sshc[@]}" 'systemctl show -p ActiveState,Result,ExecMainStatus tlania-firstboot.service; journalctl -b -u tlania-firstboot --no-pager | tail -40' \
    > "$run/firstboot-journal.txt" 2>&1 || true
log "first boot complete (offline)"

"${sshc[@]}" 'umask 077; cat > /root/t175-admin.pw' < "$run/admin.pw"
case $cpu in qemu64|kvm64) row=v1 ;; Nehalem*) row=v2 ;; *) row=host ;; esac
set +e
"${sshc[@]}" bash -s /root/t175-admin.pw "$row" "$fw" < "$here/../iso/lib/guest-checks.sh" > "$run/checks.txt" 2>&1
crc=$?
set -e
"${sshc[@]}" 'rm -f /root/t175-admin.pw; dpkg-query -W' > "$run/dpkg-query.txt"
"${sshc[@]}" 'systemctl list-unit-files --state=enabled --no-legend --plain' > "$run/units-enabled.txt"
set +e
bash "$here/../iso/lib/inventory-check.sh" "$run/dpkg-query.txt" "$inv_pkgs" "$inv_net" > "$run/inventory.txt" 2>&1
irc=$?
set -e
"${sshc[@]}" 'mokutil --sb-state 2>&1 | head -1; cat /sys/firmware/efi/fw_platform_size 2>/dev/null || echo bios-boot' \
    > "$run/firmware.txt" 2>&1 || true
stamp "checks-end rc=$crc inventory rc=$irc"

src=0 rest=""
for st in $stages; do [ "$st" = checks ] || rest="$rest $st"; done
: > "$run/stages.txt"
if [ -n "$rest" ]; then
    # 4 reboot with a route out; 5 stages
    pid=$(cat "$run/qemu.pid")
    # online Tlania source off (unpublished until T20); a Debian mirror only when the guest has
    # no enabled one (the ISO install writes Debian's sources, FX-25; the battery's setup stage
    # installs its build tools from them): lab/guest-online-sources.sh
    "${sshc[@]}" bash -s < "$here/guest-online-sources.sh" > "$run/apt-online.txt"
    sed -n 's/^disabled //p' "$run/apt-online.txt" > "$run/apt-disabled.txt"
    [ ! -s "$run/apt-disabled.txt" ] ||
        echo "test-only guest change: online Tlania apt source disabled (unpublished): $(oneline < "$run/apt-disabled.txt")" >> "$run/stages.txt"
    ! grep -q '^added ' "$run/apt-online.txt" ||
        echo "test-only guest change: Debian mirror source $(sed -n 's/^added //p' "$run/apt-online.txt") (battery build tools)" >> "$run/stages.txt"
    "${sshc[@]}" 'systemctl poweroff' 2>/dev/null || true
    for _ in $(seq 1 60); do kill -0 "$pid" 2>/dev/null || break; sleep 2; done
    ! kill -0 "$pid" 2>/dev/null || die "the guest did not power off for the reboot"
    stamp reboot-start
    boot off "$run/serial-stages.log"
    stamp reboot-ssh-up
    set +e
    "$here/qemu-iso-stages.sh" --run-dir "$run" --ssh-port "$sport" --stages "${rest# }" \
        ${battery_stages:+--battery "$battery_stages"} > "$run/stages-run.log" 2>&1
    src=$?
    set -e
    stamp "stages-end rc=$src"
fi
{
    echo "local qemu firmware $fw cpu $cpu$([ "$cdbus" = scsi ] || echo " cdrom-bus $cdbus")"
    provenance "$run/dpkg-query.txt"
    awk 'NR>1{print $3, $2-p} {p=$2}' "$T" | sed 's/^/seconds since previous step: /'
    echo "late marker: $(cat "$run/late-marker.txt")"
    echo "firmware (guest): $(oneline < "$run/firmware.txt")"
    echo "checks: $(grep -E '^RESUMEN' "$run/checks.txt")"
    grep -E '^FAIL' "$run/checks.txt" || true
    echo "inventory ($(basename "$inv_pkgs") + $(basename "$inv_net")): $(grep -E '^RESUMEN' "$run/inventory.txt" || echo "error rc=$irc")"
    grep -E '^FAIL|^inventory-check' "$run/inventory.txt" || true
    cat "$run/stages.txt"
    echo "packages $(wc -l < "$run/dpkg-query.txt")"
    if [ "$crc" = 0 ] && [ "$irc" = 0 ] && [ "$src" = 0 ]; then echo "result GREEN"; else echo "result RED"; fi
} > "$run/summary.txt"
cat "$run/summary.txt"
[ "$crc" = 0 ] && [ "$irc" = 0 ] && [ "$src" = 0 ]
