#!/usr/bin/env bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# Local headless QEMU recipe for Debian 13 guests, proving the D22 hardware
# claim on this machine: the official Debian 13 genericcloud image boots and
# runs with -cpu Nehalem (x86-64-v2) and with -cpu qemu64 (x86-64-v1, the
# Debian amd64 baseline the ISO must install on).
#
#   lab/qemu-deb13.sh download            fetch + verify the image, build the
#                                         cloud-init seed ISOs
#   lab/qemu-deb13.sh run v1|v2           boot a fresh throwaway guest
#   lab/qemu-deb13.sh status              running guests of this script
#   lab/qemu-deb13.sh cpu v1|v2           guest CPU model + v1/v2 flag proof
#   lab/qemu-deb13.sh hello v1|v2 FILE    install a .deb in the guest, run it
#   lab/qemu-deb13.sh stop v1|v2          clean shutdown, overlay removed
#
# v1 = -cpu qemu64, v2 = -cpu Nehalem. Guests run under TCG by default:
# with KVM the masked CPUID only hides flags, the host CPU still executes
# newer instructions (a static popcnt/crc32 probe exits 0 under
# -accel kvm -cpu qemu64 and dies with SIGILL under -accel tcg), so only TCG
# proves that a binary runs on that level. TLANIA_QEMU_ACCEL=kvm boots faster
# for work that needs no CPU-level proof. Everything lives under TLANIA_QEMU_DIR
# (default $TLANIA_LAB/d13/qemu-spike), never inside a
# repository: the pristine image, the seed ISOs and one throwaway overlay
# per guest. The seed creates one throwaway user ("spike") with the lab SSH
# key and passwordless sudo; root stays locked and no password exists.
# Guests run modest (1 vCPU, 768 MB RAM; other workers share this host) with
# user-mode networking bound to 127.0.0.1 only (ssh 127.0.0.1:22022 v1,
# 22023 v2) - never bridged to the lab network. "stop" powers the guest off
# through ssh and, as a last resort, signals only the qemu pid recorded in
# this script's own pidfile; it never touches any other process.
set -euo pipefail
# shellcheck source-path=SCRIPTDIR source=lib.sh
. "$(dirname "$0")/lib.sh"

usage() { sed -n '2,/^[^#]/p' "$0" | sed '$d; s/^# \{0,1\}//'; }

QEMU_DIR=${TLANIA_QEMU_DIR:-${TLANIA_LAB:?set TLANIA_LAB to the private lab directory}/d13/qemu-spike}
CLOUD_URL=${TLANIA_DEB_CLOUD_URL:-https://cloud.debian.org/images/cloud/trixie/latest}
IMAGE=debian-13-genericcloud-amd64.qcow2
SPIKE_USER=spike

[ $# -ge 1 ] || { usage >&2; exit 2; }
case $1 in -h|--help) usage; exit 0 ;; esac
action=$1
shift

guests_env="${TLANIA_LAB_GUESTS_ENV:-${TLANIA_LAB:?set TLANIA_LAB to the private lab directory}/d13/lab-guests.env}"
[ -r "$guests_env" ] || lab_die "guest environment file not readable: $guests_env (lab-guests.env)"
# shellcheck disable=SC1090 source=/dev/null
. "$guests_env"
[ -r "${LAB_SSH_KEY:-}" ] || lab_die "LAB_SSH_KEY is not set or not readable (lab-guests.env)"
pubkey_file=${LAB_SSH_KEY}.pub
[ -r "$pubkey_file" ] || lab_die "public key not readable: $pubkey_file"

cpu_of() { case $1 in v1) printf 'qemu64' ;; v2) printf 'Nehalem' ;; *) lab_die "guest must be v1 or v2" ;; esac; }
port_of() { case $1 in v1) printf '22022' ;; v2) printf '22023' ;; *) lab_die "guest must be v1 or v2" ;; esac; }
guest_ssh() {
    local g=$1
    shift
    ssh -i "$LAB_SSH_KEY" -F none -o UserKnownHostsFile="$QEMU_DIR/known_hosts" \
        -o StrictHostKeyChecking=accept-new -o BatchMode=yes -o ConnectTimeout=8 \
        -p "$(port_of "$g")" "$SPIKE_USER@127.0.0.1" "$@"
}
pid_alive() { [ -r "$1" ] && kill -0 "$(cat "$1")" 2>/dev/null; }

make_seed() {  # make_seed GUEST: writes $QEMU_DIR/seed-$1.iso from user-data + meta-data
    local g=$1 pubkey
    pubkey=$(cat "$pubkey_file")
    mkdir -p "$QEMU_DIR"
    cat >"$QEMU_DIR/user-data" <<EOF
#cloud-config
users:
  - name: $SPIKE_USER
    gecos: Tlania QEMU spike (throwaway)
    shell: /bin/bash
    sudo: ALL=(ALL) NOPASSWD:ALL
    lock_passwd: true
    ssh_authorized_keys:
      - $pubkey
ssh_pwauth: false
EOF
    printf 'instance-id: tlania-spike-%s\nlocal-hostname: tlania-spike\n' "$g" >"$QEMU_DIR/meta-data"
    genisoimage -quiet -output "$QEMU_DIR/seed-$g.iso" -volid cidata -joliet -rock \
        "$QEMU_DIR/user-data" "$QEMU_DIR/meta-data"
}

case $action in
    download)
        command -v qemu-img >/dev/null || lab_die 'missing tool: qemu-img'
        command -v genisoimage >/dev/null || lab_die 'missing tool: genisoimage'
        mkdir -p "$QEMU_DIR/run"
        cd "$QEMU_DIR"
        for f in "$IMAGE" SHA512SUMS; do
            [ -f "$f" ] || wget -q "$CLOUD_URL/$f" -O "$f"
        done
        # cloud.debian.org publishes no detached signature for the genericcloud
        # images (unlike the cdimage netinst ISOs), so the chain is: HTTPS from
        # cloud.debian.org + the SHA512SUMS checksum of the image.
        grep " $IMAGE\$" SHA512SUMS | sha512sum -c -
        qemu-img info "$IMAGE" | sed -n '1,4p'
        make_seed v1
        make_seed v2
        echo "seed ISOs ready under $QEMU_DIR"
        ;;
    run)
        g=${1:?guest required: v1|v2}; cpu_of "$g" >/dev/null
        [ -f "$QEMU_DIR/$IMAGE" ] || lab_die "image missing; run: $0 download"
        pidfile=$QEMU_DIR/run/pid-$g
        pid_alive "$pidfile" && lab_die "guest $g is already running (pid $(cat "$pidfile"))"
        port=$(port_of "$g")
        if ss -ltn "sport = :$port" 2>/dev/null | grep -q LISTEN; then
            lab_die "port 127.0.0.1:$port is already in use"
        fi
        [ -f "$QEMU_DIR/seed-$g.iso" ] || make_seed "$g"
        rm -f "$QEMU_DIR/run/disk-$g.qcow2" "$QEMU_DIR/run/console-$g.log"
        qemu-img create -q -f qcow2 -F qcow2 -b "$QEMU_DIR/$IMAGE" "$QEMU_DIR/run/disk-$g.qcow2"
        # TCG by default: only TCG enforces the CPU model (see header).
        accel=${TLANIA_QEMU_ACCEL:-tcg}
        case $accel in tcg|kvm) ;; *) lab_die "TLANIA_QEMU_ACCEL must be tcg or kvm (got $accel)" ;; esac
        [ "$accel" = tcg ] || [ -w /dev/kvm ] || lab_die "TLANIA_QEMU_ACCEL=kvm but /dev/kvm is not writable"
        printf '%s\n' "$accel" > "$QEMU_DIR/run/accel-$g"
        # Each guest is throwaway with fresh host keys: forget the previous
        # guest's key on this port, or ssh refuses every boot after the first.
        if [ -f "$QEMU_DIR/known_hosts" ]; then
            ssh-keygen -q -R "[127.0.0.1]:$port" -f "$QEMU_DIR/known_hosts" >/dev/null 2>&1 || true
            rm -f "$QEMU_DIR/known_hosts.old"
        fi
        # TCG emulates every instruction: allow a slower first boot.
        boot_limit=300
        [ "$accel" = tcg ] && boot_limit=900
        lab_log "booting guest $g: -cpu $(cpu_of "$g") ($accel), 1 vCPU, 768 MB, ssh 127.0.0.1:$port"
        qemu-system-x86_64 -daemonize -pidfile "$pidfile" \
            -display none -serial "file:$QEMU_DIR/run/console-$g.log" \
            -machine q35 -accel "$accel" -cpu "$(cpu_of "$g")" -smp 1 -m 768 \
            -drive "file=$QEMU_DIR/run/disk-$g.qcow2,if=virtio,format=qcow2" \
            -drive "file=$QEMU_DIR/seed-$g.iso,if=virtio,format=raw,readonly=on" \
            -netdev "user,id=net0,hostfwd=tcp:127.0.0.1:$port-:22" \
            -device virtio-net-pci,netdev=net0
        waited=0
        until guest_ssh "$g" true 2>/dev/null; do
            [ "$waited" -lt "$boot_limit" ] || lab_die "guest $g did not answer on ssh within ${waited}s (console: $QEMU_DIR/run/console-$g.log)"
            sleep 5
            waited=$((waited + 5))
        done
        lab_log "guest $g is up after ~${waited}s"
        ;;
    status)
        for g in v1 v2; do
            pidfile=$QEMU_DIR/run/pid-$g
            if pid_alive "$pidfile"; then
                printf '%s: running (pid %s, ssh 127.0.0.1:%s)\n' "$g" "$(cat "$pidfile")" "$(port_of "$g")"
            else
                printf '%s: not running\n' "$g"
            fi
        done
        ;;
    cpu)
        g=${1:?guest required: v1|v2}
        accel=$(cat "$QEMU_DIR/run/accel-$g" 2>/dev/null || echo unknown)
        echo "accel: $accel"
        [ "$accel" = tcg ] || echo "WARNING: not TCG; flags below are only masked, newer instructions still execute (no CPU-level proof)"
        # shellcheck disable=SC2016  # expanded by the guest shell
        guest_ssh "$g" 'grep -m1 "model name" /proc/cpuinfo;
                       flags=$(grep -m1 ^flags /proc/cpuinfo);
                       for f in sse4_2 popcnt ssse3; do
                           case " $flags " in *" $f "*) echo "flag $f: present" ;; *) echo "flag $f: absent" ;; esac
                       done;
                       echo "arch: $(dpkg --print-architecture), debian: $(cat /etc/debian_version), kernel: $(uname -m)"'
        ;;
    hello)
        g=${1:?guest required: v1|v2}; deb=${2:?path to the built .deb required}
        [ -r "$deb" ] || lab_die "not readable: $deb"
        pid_alive "$QEMU_DIR/run/pid-$g" || lab_die "guest $g is not running"
        scp -q -i "$LAB_SSH_KEY" -F none -P "$(port_of "$g")" \
            -o UserKnownHostsFile="$QEMU_DIR/known_hosts" -o StrictHostKeyChecking=accept-new \
            "$deb" "$SPIKE_USER@127.0.0.1:/home/$SPIKE_USER/$(basename "$deb")"
        guest_ssh "$g" "sudo dpkg -i /home/$SPIKE_USER/$(basename "$deb") && /usr/bin/tlania-hello"
        ;;
    stop)
        g=${1:?guest required: v1|v2}
        pidfile=$QEMU_DIR/run/pid-$g
        pid_alive "$pidfile" || { echo "$g: not running"; rm -f "$pidfile"; exit 0; }
        pid=$(cat "$pidfile")
        guest_ssh "$g" 'sudo systemctl poweroff' 2>/dev/null || true
        waited=0
        while kill -0 "$pid" 2>/dev/null; do
            [ $waited -lt 90 ] || { lab_log "guest $g still alive; sending TERM to $pid"; kill -TERM "$pid"; sleep 5; break; }
            sleep 3
            waited=$((waited + 3))
        done
        rm -f "$pidfile" "$QEMU_DIR/run/disk-$g.qcow2"
        lab_log "guest $g stopped, overlay removed (console kept: run/console-$g.log)"
        ;;
    *)
        lab_die "unknown action: $action"
        ;;
esac
