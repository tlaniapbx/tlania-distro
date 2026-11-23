#!/usr/bin/env bash
# Install the Tlania ISO unattended in a local QEMU/KVM guest and check the result (T17.5,
# local equivalent of lab/pve-iso-install.sh for when the Proxmox lab is not available).
#
#   lab/qemu-iso-install.sh --run-dir DIR --iso FILE [--firmware bios|uefi] [--cpu TYPE]
#                           [--memory MB] [--ssh-port N] [--https-port N]
#                           [--install-timeout S] [--firstboot-timeout S]
#
# DIR is a run directory made by lab/iso-answers.sh (0700: admin.pw, id_ed25519,
# answers.iso, ...). Everything the guest needs lives in DIR: disk.qcow2 (20 GB, virtio =
# /dev/vda), OVMF variables (uefi), serial.log, qmp.sock (screendump: see below), pid file.
# Steps, each timed into DIR/timings.txt:
#   1 install   ISO + answers disc on the AHCI bus, no NIC at all (-nic none); QEMU ends when
#               d-i powers the guest off; serial.log must hold the TLANIA-LATE-DONE marker
#   2 firstboot from the disk, CDs gone, user-mode NIC restricted to the host (restrict=on:
#               the guest has no route out) with SSH and HTTPS forwarded to 127.0.0.1;
#               waits until every first-boot marker is gone
#   3 checks    iso/lib/guest-checks.sh over SSH (root key of the run), inventory
#               (dpkg-query -W, enabled units) saved in DIR; summary.txt
# The guest is left running (pid in DIR/qemu.pid) for more checks; stop it with
#   ssh -F none -i DIR/id_ed25519 -p PORT root@127.0.0.1 poweroff
# Never stop it while steps 1-2 run. A stalled install (a question on screen) is seen with
#   echo '{"execute":"qmp_capabilities"}{"execute":"screendump","arguments":{"filename":"F.ppm"}}' \
#       | socat - UNIX-CONNECT:DIR/qmp.sock
# Secure Boot (uefi-sb) is not offered: it needs OVMF variables with the Microsoft keys,
# which iso/fetch-ovmf.sh provides for iso/test-install.sh.
# Needs qemu-system-x86_64, qemu-img, /dev/kvm, OVMF (OVMF_DIR, default /usr/share/edk2/x64),
# ssh. Exit 0 only when the install, the first boot and every guest check passed.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
usage() { sed -n '2,29p' "$0" | sed 's/^# \{0,1\}//'; }
[ $# -ge 1 ] || { usage >&2; exit 2; }
run="" iso="" fw=uefi cpu=host memory=4096 sport=22401 hport=22443 itimeout=3600 ftimeout=2400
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
        *) echo "unknown option: $1" >&2; exit 2 ;;
    esac
done
die() { echo "qemu-iso-install: $*" >&2; exit 1; }
{ [ -d "$run" ] && [ -r "$run/admin.pw" ] && [ -r "$run/id_ed25519" ] && [ -r "$run/answers.iso" ]; } ||
    die "--run-dir DIR from lab/iso-answers.sh is required"
[ -r "$iso" ] || die "--iso FILE is required"
[ ! -e "$run/disk.qcow2" ] || die "$run/disk.qcow2 exists: one install per run directory"
ovmf=${OVMF_DIR:-/usr/share/edk2/x64}
fwargs=()
case $fw in
    bios) ;;
    uefi)
        fwargs=(-drive "if=pflash,format=raw,unit=0,readonly=on,file=$ovmf/OVMF_CODE.4m.fd"
                -drive "if=pflash,format=raw,unit=1,file=$run/ovmf-vars.fd") ;;
    *) die "--firmware bios|uefi" ;;
esac
T=$run/timings.txt
stamp() { printf '%s %s %s\n' "$(date -u +%FT%TZ)" "$(date +%s)" "$1" >> "$T"; }
log() { printf '[%s] %s\n' "$(date +%T)" "$*"; }
qemu_common=(qemu-system-x86_64 -name "tlania-$fw-$cpu" -machine "q35,accel=kvm" -cpu "$cpu"
             -smp 2 -m "$memory" "${fwargs[@]}" -display none -vga std
             -qmp "unix:$run/qmp.sock,server=on,wait=off"
             -drive "file=$run/disk.qcow2,if=virtio,format=qcow2,cache=unsafe,discard=unmap")

log "install: firmware $fw, cpu $cpu, ISO $iso"
stamp install-start
# QEMU ends on d-i's power-off; the timeout is the guard for a stalled install. The firmware
# sometimes never starts the installer (F8 of iso/test-install.sh; seen here as OVMF "Failed
# to load image \EFI\BOOT\grubx64.efi: Device Error" with the host loaded): when the disk is
# still untouched after 300 s, that QEMU (its own pid only) is stopped and the install is
# retried once, reported in timings.txt.
for attempt in 1 2; do
    rm -f "$run/disk.qcow2"
    qemu-img create -q -f qcow2 "$run/disk.qcow2" 20G
    [ "$fw" = bios ] || cp "$ovmf/OVMF_VARS.4m.fd" "$run/ovmf-vars.fd"
    timeout "$itimeout" "${qemu_common[@]}" -nic none -boot order=dc \
        -drive "if=none,id=cd0,media=cdrom,readonly=on,file=$iso" -device ide-cd,drive=cd0,bus=ide.0 \
        -drive "if=none,id=cd1,media=cdrom,readonly=on,file=$run/answers.iso" -device ide-cd,drive=cd1,bus=ide.1 \
        -serial "file:$run/serial-install.log" &
    qpid=$!
    retry=0 waited=0
    while kill -0 "$qpid" 2>/dev/null; do
        sleep 10; waited=$((waited + 10))
        if [ "$attempt" = 1 ] && [ "$waited" = 300 ] && [ "$(stat -c %s "$run/disk.qcow2")" -lt 10485760 ]; then
            stamp "install-retry firmware never started the installer"
            log "install: disk untouched after 300 s (firmware did not start the installer), retrying once"
            kill "$qpid"; retry=1
        fi
    done
    rc=0; wait "$qpid" || rc=$?
    [ "$retry" = 1 ] || break
done
[ "$rc" = 0 ] || { stamp "install-failed rc=$rc"; die "install did not power off cleanly (rc $rc; 124 = timeout ${itimeout}s)"; }
stamp install-end
grep -a 'TLANIA-LATE-DONE' "$run/serial-install.log" | tr -d '\r' > "$run/late-marker.txt" ||
    die "no TLANIA-LATE-DONE marker on the serial port: late.sh did not run"
log "install powered off: $(cat "$run/late-marker.txt")"

stamp firstboot-start
"${qemu_common[@]}" -boot order=c -daemonize -pidfile "$run/qemu.pid" \
    -nic "user,model=virtio-net-pci,restrict=on,hostfwd=tcp:127.0.0.1:$sport-:22,hostfwd=tcp:127.0.0.1:$hport-:443" \
    -serial "file:$run/serial-firstboot.log"
sshc=(ssh -F none -i "$run/id_ed25519" -p "$sport" -o UserKnownHostsFile="$run/known_hosts"
      -o StrictHostKeyChecking=accept-new -o ConnectTimeout=10 -o BatchMode=yes root@127.0.0.1)
waited=0
until "${sshc[@]}" true 2>/dev/null; do
    [ "$waited" -lt "$ftimeout" ] || { stamp ssh-timeout; die "no SSH after ${ftimeout}s"; }
    sleep 10; waited=$((waited + 10))
done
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
stamp "checks-end rc=$crc"
{
    echo "local qemu firmware $fw cpu $cpu"
    awk 'NR>1{print $3, $2-p} {p=$2}' "$T" | sed 's/^/seconds since previous step: /'
    grep -E '^RESUMEN' "$run/checks.txt"
    grep -E '^FAIL' "$run/checks.txt" || true
    echo "packages $(wc -l < "$run/dpkg-query.txt")"
    if [ "$crc" = 0 ]; then echo "result GREEN"; else echo "result RED"; fi
} > "$run/summary.txt"
cat "$run/summary.txt"
[ "$crc" = 0 ]
