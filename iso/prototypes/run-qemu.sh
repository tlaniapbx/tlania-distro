#!/bin/bash
# PROTOTYPE: QEMU/KVM UEFI VM for the installer prototypes (runs as the normal user).
#   run-qemu.sh install VMDIR ISO     fresh 20 GB disk, boot the ISO, no network (-nic none)
#   run-qemu.sh boot    VMDIR [net]   boot the installed disk; "net" adds a user-mode NIC
#                                     with SSH forwarded to 127.0.0.1:$SSH_PORT (default 2229)
# 2 vCPU, 4 GB RAM. Serial console -> VMDIR/serial-install.log (install) or VMDIR/serial.sock +
# serial-boot.log (boot); QEMU monitor on
# VMDIR/monitor.sock (screendump); VNC on 127.0.0.1:$VNC_DISPLAY (default :59) when GUI=1.
set -euo pipefail
mode=$1 dir=$2
ovmf=/usr/share/edk2-ovmf/x64
mkdir -p "$dir"
[ -f "$dir/OVMF_VARS.fd" ] || cp "$ovmf/OVMF_VARS.4m.fd" "$dir/OVMF_VARS.fd"
args=(-machine q35,accel=kvm -cpu host -smp 2 -m 4096
      -drive if=pflash,format=raw,readonly=on,file="$ovmf/OVMF_CODE.4m.fd"
      -drive if=pflash,format=raw,file="$dir/OVMF_VARS.fd"
      -drive file="$dir/disk.qcow2",if=virtio,format=qcow2
      -monitor unix:"$dir/monitor.sock",server,nowait
      -no-reboot)
# Serial: a log file for "install"; for "boot" a unix socket (driven by guest-cmd.py) with a log.
if [ "$mode" = boot ]; then
    args+=(-chardev "socket,id=s0,path=$dir/serial.sock,server=on,wait=off,logfile=$dir/serial-boot.log,logappend=on"
           -serial chardev:s0)
else args+=(-serial file:"$dir/serial-$mode.log"); fi
if [ "${GUI:-0}" = 1 ]; then args+=(-display none -vnc "127.0.0.1:${VNC_DISPLAY:-59}" -vga std)
else args+=(-display none); fi
case $mode in
    install)
        rm -f "$dir/disk.qcow2"; qemu-img create -q -f qcow2 "$dir/disk.qcow2" 20G
        args+=(-cdrom "$3" -boot order=d -nic none) ;;
    boot)
        if [ "${3:-}" = net ]; then
            args+=(-nic "user,model=virtio-net-pci,hostfwd=tcp:127.0.0.1:${SSH_PORT:-2229}-:22")
        else args+=(-nic none); fi ;;
    *) echo "usage: $0 install VMDIR ISO | boot VMDIR [net]" >&2; exit 2 ;;
esac
start=$(date +%s)
qemu-system-x86_64 "${args[@]}"
echo "qemu exit=$? after $(( $(date +%s) - start ))s"
