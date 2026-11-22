#!/usr/bin/env bash
# S-ISO spike (T13.3): install/boot test of the remastered ISO in LOCAL
# QEMU (throwaway guests under $SPIKE/vm, max 1.5G RAM, no network at all,
# nothing touches the Proxmox lab).
#
#   iso/deb13/qemu-install-test.sh VARIANT MODE [ISO]
#
#   VARIANT: bios | uefi | sb        MODE: install | boot
#
# install: fresh qcow2, boots the ISO once (cdrom bootindex wins), d-i runs
#          unattended offline; -no-reboot makes QEMU exit at the installer's
#          final reboot. Serial console captured to logs/<v>-install.log.
# boot:    boots the installed disk with the ISO still attached (needed by
#          the verification unit: gpgv on the on-disc Release signatures);
#          exits when the serial log shows the end marker.
# Success markers are grepped from the serial log; exit 0 = pass.
set -uo pipefail

DISTRO=$(cd "$(dirname "$0")/../.." && pwd)
SPIKE=${SPIKE:-$HOME/tlania-lab/d13/iso-spike}
ISO=${3:-$SPIKE/out/tlania-0.1.0-alpha.1-amd64.iso}
VM=$SPIKE/vm LOGS=$SPIKE/logs OVMF=$SPIKE/work/ovmf
V=$1 MODE=$2
mkdir -p "$VM" "$LOGS"
[ -r "$ISO" ] || { echo "ISO not found: $ISO"; exit 2; }

ACCEL=kvm; [ -w /dev/kvm ] || ACCEL=tcg
M=1536
case $V in
bios)   MACHINE=pc;                       PFLASH=() ;;
uefi)   MACHINE=q35; CODE=$OVMF/OVMF_CODE_4M.fd;          TEMPLATE=$OVMF/OVMF_VARS_4M.fd ;;
sb)     MACHINE=q35; CODE=$OVMF/OVMF_CODE_4M.secboot.fd;  TEMPLATE=$OVMF/OVMF_VARS_4M.ms.fd ;;
*) echo "bad variant"; exit 2 ;;
esac
if [ "$V" != bios ]; then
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
: > "$LOG"

qemu-system-x86_64 \
    -machine $MACHINE -accel $ACCEL -cpu max -m $M -smp 2 \
    "${PFLASH[@]}" \
    -drive "file=$VM/$V.qcow2,format=qcow2,if=none,id=hd" \
    -device virtio-blk-pci,drive=hd,$DISK_BOOT \
    -drive "file=$ISO,format=raw,media=cdrom,if=none,id=cd" \
    -device ide-cd,drive=cd,$CD_BOOT \
    -nic none -display none -monitor none -no-reboot \
    -serial "file:$LOG" &
QPID=$!
START=$(date +%s)

if [ "$MODE" = install ]; then
    T=${T:-2400}; DEADLINE=$(( START + T ))
    while kill -0 "$QPID" 2>/dev/null && [ "$(date +%s)" -lt "$DEADLINE" ]; do
        sleep 10
    done
    if kill -0 "$QPID" 2>/dev/null; then
        echo "TIMEOUT after ${T}s"; tail -30 "$LOG"; kill "$QPID" 2>/dev/null; wait "$QPID" 2>/dev/null; exit 1
    fi
    wait "$QPID"; RC=$?
    echo "qemu(install) exit=$RC after $(($(date +%s) - START))s"
    ok1=0; grep -q "Setting up tlania-hello" "$LOG" && ok1=1
    ok2=0; grep -q "S-ISO-LATE-DONE" "$LOG" && ok2=1
    echo "pool-install markers: tlania-hello=$ok1 late-done=$ok2"
    [ "$RC" = 0 ] && [ "$ok1" = 1 ] && exit 0 || exit 1
else
    T=${T:-900}; DEADLINE=$(( $(date +%s) + T ))
    while [ "$(date +%s)" -lt "$DEADLINE" ]; do
        if grep -q "S-ISO VERIFY END" "$LOG"; then
            sleep 3; kill "$QPID" 2>/dev/null; wait "$QPID" 2>/dev/null
            grep -E "===== S-ISO|boot mode|SecureBoot variable|gpgv:|Good signature|BAD|tlania-hello|origin" "$LOG" | head -40
            grep -q "S-ISO VERIFY END rc=0" "$LOG" && exit 0 || exit 1
        fi
        kill -0 "$QPID" 2>/dev/null || { echo "qemu died"; tail -5 "$LOG"; exit 1; }
        sleep 10
    done
    echo "TIMEOUT after ${T}s"; tail -20 "$LOG"; kill "$QPID" 2>/dev/null; exit 1
fi
