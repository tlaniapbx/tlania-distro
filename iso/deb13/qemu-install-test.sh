#!/usr/bin/env bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# S-ISO spike (T13.3), extended for the production ISO of T17.1/T17.2: install/boot test of a
# remastered ISO in LOCAL QEMU (throwaway guests under $SPIKE/vm, max 1.5G RAM, no network at
# all, nothing touches the Proxmox lab). The automated install matrix of Phase 17 is
# lab/qemu-iso-install.sh (T17.5); this driver stays the quick local check.
#
#   iso/deb13/qemu-install-test.sh VARIANT MODE [ISO]
#
#   VARIANT: bios | uefi | sb        MODE: install | boot
#
# install: fresh qcow2, boots the ISO once (cdrom bootindex wins), d-i runs unattended
#          offline; -no-reboot makes QEMU exit at the installer's final reboot/poweroff.
#          Serial console captured to logs/<v>-install.log.
# boot:    boots the installed disk with the ISO still attached; exits when the serial log
#          shows the end marker.
# Success markers are grepped from the serial log; exit 0 = pass.
#
# Environment:
#   SPIKE    scratch root {vm,logs,work/ovmf} (default $TLANIA_LAB/d13/iso-spike)
#   ANSWERS  answers medium (ISO 9660 labelled TLANIAANS) attached as a second CD-ROM; the
#            production ISO installs unattended only with it (T17.2)
#   INSTALL_MARKER  text the install must print on ttyS0 (the production ISO has no serial
#            console in d-i: the answers medium's late.sh prints it); default: none, and the
#            spike's "Failed to run preseeded command" check is used
#   END_MARKER / OK_MARKER  boot mode: end line and success line
#            (defaults "S-ISO VERIFY END" / "S-ISO VERIFY END rc=0")
#   T        timeout in seconds (install 2400, boot 900)
# A stalled guest leaves a screenshot logs/<v>-<mode>-stall.ppm (QEMU monitor screendump).
set -uo pipefail

SPIKE=${SPIKE:-${TLANIA_LAB:?set TLANIA_LAB to the private lab directory}/d13/iso-spike}
ISO=${3:-$SPIKE/out/tlania-0.1.0-alpha.1-amd64.iso}
VM=$SPIKE/vm LOGS=$SPIKE/logs OVMF=${OVMF:-$SPIKE/work/ovmf}
V=$1 MODE=$2
ANSWERS=${ANSWERS:-}
INSTALL_MARKER=${INSTALL_MARKER:-}
END_MARKER=${END_MARKER:-S-ISO VERIFY END}
OK_MARKER=${OK_MARKER:-S-ISO VERIFY END rc=0}
mkdir -p "$VM" "$LOGS"
[ -r "$ISO" ] || { echo "ISO not found: $ISO"; exit 2; }
[ -z "$ANSWERS" ] || [ -r "$ANSWERS" ] || { echo "answers medium not found: $ANSWERS"; exit 2; }

ACCEL=kvm; [ -w /dev/kvm ] || ACCEL=tcg
M=1536
case $V in
bios)   MACHINE=pc;                       PFLASH=() ;;
uefi)   MACHINE=q35; CODE=$OVMF/OVMF_CODE_4M.fd;          TEMPLATE=$OVMF/OVMF_VARS_4M.fd ;;
sb)     MACHINE=q35; CODE=$OVMF/OVMF_CODE_4M.secboot.fd;  TEMPLATE=$OVMF/OVMF_VARS_4M.ms.fd ;;
*) echo "bad variant"; exit 2 ;;
esac
if [ "$V" != bios ]; then
    # shellcheck disable=SC2015  # C must run when either test fails
    [ -r "$CODE" ] && [ -r "$TEMPLATE" ] || { echo "missing OVMF files under $OVMF"; exit 2; }
    PFLASH=(-drive "if=pflash,format=raw,readonly=on,file=$CODE"
           -drive "if=pflash,format=raw,file=$VM/$V-vars.fd")
fi

if [ "$MODE" = install ]; then
    qemu-img create -f qcow2 "$VM/$V.qcow2" 12G >/dev/null
    [ "$V" != bios ] && cp "$TEMPLATE" "$VM/$V-vars.fd"
    LOG=$LOGS/$V-install.log
    CD_BOOT="bootindex=0"; DISK_BOOT="bootindex=1"
else
    LOG=$LOGS/$V-boot.log
    CD_BOOT=""; DISK_BOOT="bootindex=0"
fi
EXTRA=()
if [ -n "$ANSWERS" ]; then
    EXTRA=(-drive "file=$ANSWERS,format=raw,media=cdrom,if=none,id=ans,readonly=on"
           -device "ide-cd,drive=ans,bus=ide.1")
fi
MON=$VM/$V.mon
start_qemu() {
    : > "$LOG"
    rm -f "$MON"
    qemu-system-x86_64 \
        -machine $MACHINE -accel $ACCEL -cpu max -m $M -smp 2 \
        "${PFLASH[@]}" \
        -drive "file=$VM/$V.qcow2,format=qcow2,if=none,id=hd" \
        -device virtio-blk-pci,drive=hd,$DISK_BOOT \
        -drive "file=$ISO,format=raw,media=cdrom,if=none,id=cd" \
        -device ide-cd,drive=cd,$CD_BOOT \
        "${EXTRA[@]}" \
        -nic none -display none -vga std -no-reboot \
        -monitor "unix:$MON,server,nowait" \
        -serial "file:$LOG" &
    QPID=$!
    echo "$QPID" > "$VM/$V.pid"
}
screendump() { # screendump FILE: QEMU monitor screendump (PPM)
    python3 -I - "$MON" "$1" <<'PY' 2>/dev/null
import socket, sys, time
s = socket.socket(socket.AF_UNIX); s.connect(sys.argv[1]); time.sleep(0.3); s.recv(4096)
s.sendall(("screendump %s\n" % sys.argv[2]).encode()); time.sleep(1.5); s.close()
PY
}

# Firmware-stage watchdog (UEFI variants). On this host OVMF intermittently spins at 100% CPU
# before printing any BdsDxe line, or shim fails to read grubx64.efi from the CD ("Unexpected
# return from initial read: Device Error") and OVMF falls through to the EFI shell. Both happen
# before any byte of the installer runs, so they are retried (up to 10x, fresh varstore on
# install). The production ISO and installed system print nothing on ttyS0 after GRUB, so the
# good signal is OVMF's "BdsDxe: starting" followed by 30 s without a shell or device error.
start_checked() {
    local try t
    for try in $(seq 1 10); do
        start_qemu
        [ "$V" = bios ] && return 0
        for t in $(seq 1 45); do
            sleep 2
            grep -aqE 'Shell>|Device Error' "$LOG" && break
            if grep -aq 'BdsDxe: starting' "$LOG" && [ "$t" -ge 15 ]; then return 0; fi
            grep -aqE 'Linux version|Loading Linux|Loading initial ramdisk' "$LOG" && return 0
            kill -0 "$QPID" 2>/dev/null || return 0
        done
        echo "firmware-stage retry $try: no kernel after ${t}x2s ($(grep -aoE 'Shell>|Device Error' "$LOG" | sort -u | tr '\n' ' ')size=$(stat -c %s "$LOG"))"
        cp "$LOG" "$LOG.fw-retry$try"
        kill "$QPID" 2>/dev/null; wait "$QPID" 2>/dev/null
        [ "$MODE" = install ] && cp "$TEMPLATE" "$VM/$V-vars.fd"
    done
    echo "firmware stage failed 10 times"; exit 1
}
start_checked
START=$(date +%s)

if [ "$MODE" = install ]; then
    T=${T:-2400}; DEADLINE=$(( START + T ))
    while kill -0 "$QPID" 2>/dev/null && [ "$(date +%s)" -lt "$DEADLINE" ]; do
        sleep 10
    done
    if kill -0 "$QPID" 2>/dev/null; then
        echo "TIMEOUT after ${T}s"; tail -30 "$LOG"
        screendump "$LOGS/$V-install-stall.ppm"
        kill "$QPID" 2>/dev/null; wait "$QPID" 2>/dev/null; exit 1
    fi
    wait "$QPID"; RC=$?
    echo "qemu(install) exit=$RC after $(($(date +%s) - START))s"
    bad=0; grep -aq "Failed to run preseeded command" "$LOG" && bad=1
    echo "late_command error dialog on console: $bad"
    if [ -n "$INSTALL_MARKER" ]; then
        if grep -aq "$INSTALL_MARKER" "$LOG"; then grep -a "$INSTALL_MARKER" "$LOG"; else echo "no '$INSTALL_MARKER' on ttyS0"; bad=1; fi
    fi
    [ "$RC" = 0 ] && [ "$bad" = 0 ] && exit 0 || exit 1
else
    T=${T:-900}; DEADLINE=$(( $(date +%s) + T ))
    while [ "$(date +%s)" -lt "$DEADLINE" ]; do
        if grep -aq "$END_MARKER" "$LOG"; then
            sleep 3; kill "$QPID" 2>/dev/null; wait "$QPID" 2>/dev/null
            grep -aq "$OK_MARKER" "$LOG" && exit 0 || exit 1
        fi
        kill -0 "$QPID" 2>/dev/null || { echo "qemu died"; tail -5 "$LOG"; exit 1; }
        sleep 10
    done
    echo "TIMEOUT after ${T}s"; tail -20 "$LOG"
    screendump "$LOGS/$V-boot-stall.ppm"
    kill "$QPID" 2>/dev/null; exit 1
fi
