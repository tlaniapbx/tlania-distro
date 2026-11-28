#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# qemu-builder.sh: the disposable from-zero builder (T19.1b) as a local QEMU guest (L163: QEMU
# substitutes the Proxmox lab in phase 19). Same contract as VMID 220: a clean Debian 13 kept as
# the snapshot "clean", reverted before every run, reached over SSH as root.
#
#   lab/qemu-builder.sh create --netinst ISO --cd-keyring FILE [--force]
#   lab/qemu-builder.sh revert | start | stop | status
#   lab/qemu-builder.sh ssh COMMAND...
#
#   create   verify_netinst of iso/lib/iso-build.sh (SHA512SUMS + SHA512SUMS.sign next to ISO,
#            signed by the pinned Debian CD key in FILE), then the unmodified netinst installs
#            DIR/builder.qcow2 booted by its own install.amd/vmlinuz + initrd.gz with
#            "auto=true priority=critical url=http://10.0.2.2:PORT/preseed.cfg" (md5 pinned by
#            preseed/url/checksum; the netinstall QEMU base method of L108/FX-10). The preseed is
#            lab/preseed/trixie-minimal.cfg with a throwaway root password and a late command
#            that fetches lab/preseed/lab-late.sh from this machine; root gets NO SSH key. QEMU
#            exits at the installer's reboot; the never-booted disk is snapshotted as "clean"
#            (qemu-img snapshot -c clean) and its UEFI variables kept as clean-vars.fd.
#   revert   qemu-img snapshot -a clean + clean-vars.fd (refused while the builder runs)
#   start    boot the builder with a fresh per-run ed25519 key (DIR/run/key) handed to systemd as
#            the credential ssh.authorized_keys.root (SMBIOS type 11; tmpfiles provision.conf
#            writes /root/.ssh/authorized_keys on that boot only); waits for SSH
#   ssh      run COMMAND as root on the builder (stdin/stdout passed through)
#   stop     poweroff over SSH, then the pid of this script's own pidfile; the run key is deleted
#   status   running | stopped, and whether the "clean" snapshot exists
#
# Environment: TLANIA_FZ_QEMU_DIR (default $TLANIA_LAB/fz-qemu, never inside a
# repository), TLANIA_FZ_QEMU_PORT (ssh on 127.0.0.1, default 22480; preseed HTTP is PORT+1),
# TLANIA_FZ_QEMU_SMP (8), TLANIA_FZ_QEMU_MEM (MiB, 16384), TLANIA_FZ_QEMU_DISK (200G, sparse),
# TLANIA_FZ_QEMU_MAX_GUESTS (2: tlania-* QEMU guests allowed on this host, this one included),
# TLANIA_FZ_INSTALL_TIMEOUT (s, 3600), TLANIA_FZ_BOOT_WAIT (s, 300), TLANIA_FZ_OVMF_CODE/_VARS.
# The guest is KVM, -cpu host, user-mode network with SSH forwarded on 127.0.0.1 only; its QEMU
# name is tlania-fz-builder. Exit 0 ok, 1 failure, 2 usage.
set -uo pipefail
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
distro=$(cd "$here/.." && pwd)

usage() { sed -n '2,/^set -uo/p' "$0" | sed '$d; s/^# \{0,1\}//'; }
die() { printf 'qemu-builder: %s\n' "$*" >&2; exit 1; }
uerr() { printf 'qemu-builder: %s\n' "$*" >&2; usage >&2; exit 2; }
log() { printf 'qemu-builder: %s\n' "$*"; }

QDIR=${TLANIA_FZ_QEMU_DIR:-${TLANIA_LAB:?set TLANIA_LAB to the private lab directory}/fz-qemu}
PORT=${TLANIA_FZ_QEMU_PORT:-22480}
NAME=tlania-fz-builder
DISK=$QDIR/builder.qcow2
PIDF=$QDIR/run/qemu.pid
RUNKEY=$QDIR/run/key
KH=$QDIR/run/known_hosts
OVMF_CODE=${TLANIA_FZ_OVMF_CODE:-/usr/share/edk2/x64/OVMF_CODE.4m.fd}
OVMF_VARS=${TLANIA_FZ_OVMF_VARS:-/usr/share/edk2/x64/OVMF_VARS.4m.fd}
METHOD='netinst-kernel-initrd-url-preseed'
# shellcheck disable=SC2015  # C must run when either test fails
[[ $PORT =~ ^[0-9]+$ ]] && [ "$PORT" -ge 1024 ] && [ "$PORT" -le 65000 ] || uerr "TLANIA_FZ_QEMU_PORT must be 1024-65000"

running() { local p; p=$(cat "$PIDF" 2>/dev/null) && [ -n "$p" ] && kill -0 "$p" 2>/dev/null; }
has_clean() { [ -f "$DISK" ] && qemu-img snapshot -l "$DISK" 2>/dev/null | awk '{print $2}' | grep -qx clean; }

# guest_slot: at most TLANIA_FZ_QEMU_MAX_GUESTS tlania-* QEMU guests on this host, ours included
guest_slot() {
    local n max=${TLANIA_FZ_QEMU_MAX_GUESTS:-2}
    # shellcheck disable=SC2009  # anchored regex on the full argument list, timeout prefix included
    n=$(ps -eo args= | grep -cE '^(timeout [0-9]+ )?qemu-system[^ ]* .*-name tlania-')
    # shellcheck disable=SC2009  # same match as above
    if ps -eo args= | grep -qE "^(timeout [0-9]+ )?qemu-system[^ ]* .*-name $NAME( |$)"; then
        die "a QEMU guest named $NAME is already running (not started by this pidfile?)"
    fi
    [ "$n" -lt "$max" ] || die "$n tlania-* QEMU guests already run on this host (limit $max); not starting another"
}

qemu_cmd() { # VARS [extra args]: the QEMU command line in the array Q
    local vars=$1
    shift
    # shellcheck disable=SC2054  # commas belong to QEMU option values
    Q=(qemu-system-x86_64 -name "$NAME" -machine q35,accel=kvm -cpu host \
        -smp "${TLANIA_FZ_QEMU_SMP:-8}" -m "${TLANIA_FZ_QEMU_MEM:-16384}" -display none \
        -drive "if=pflash,format=raw,readonly=on,file=$OVMF_CODE" -drive "if=pflash,format=raw,file=$vars" \
        -device virtio-scsi-pci,id=scsi \
        -drive "file=$DISK,if=none,id=hd,format=qcow2,cache=unsafe,discard=unmap" -device scsi-hd,drive=hd,bootindex=1 \
        -device virtio-net-pci,netdev=n0 "$@")
}

bssh() {
    [ -r "$RUNKEY" ] || die "no run key: the builder was not started by '$0 start'"
    ssh -i "$RUNKEY" -F none -p "$PORT" -o UserKnownHostsFile="$KH" -o StrictHostKeyChecking=accept-new \
        -o BatchMode=yes -o ConnectTimeout=10 -o ServerAliveInterval=60 -o LogLevel=ERROR root@127.0.0.1 "$@"
}

cmd_create() {
    local netinst='' keys='' force=0 www md5 hash rc hpid t0 hport=$((PORT + 1)) src
    while [ $# -gt 0 ]; do
        case $1 in
            --netinst) [ $# -ge 2 ] || uerr "--netinst needs a value"; netinst=$(readlink -f "$2"); shift ;;
            --cd-keyring) [ $# -ge 2 ] || uerr "--cd-keyring needs a value"; keys=$(readlink -f "$2"); shift ;;
            --force) force=1 ;;
            *) uerr "create: unknown argument '$1'" ;;
        esac
        shift
    done
    [ -f "$netinst" ] || uerr "create needs --netinst ISO (the official Debian 13 amd64 netinst)"
    [ -s "$keys" ] || uerr "create needs --cd-keyring FILE (the Debian CD signing key)"
    case $QDIR/ in "$distro"/*) die "TLANIA_FZ_QEMU_DIR $QDIR is inside the repository" ;; esac
    running && die "the builder is running; '$0 stop' first"
    if [ -e "$DISK" ]; then
        [ "$force" = 1 ] || die "$DISK exists (--force replaces it)"
        rm -f "$DISK" "$QDIR/clean-vars.fd" "$QDIR/builder.method"
    fi
    guest_slot
    mkdir -p "$QDIR/run" "$QDIR/boot"
    t0=$(date +%s)
    local dl=${netinst%/*}
    # signature first (pinned Debian CD key), then the ISO's signed sha512
    bash -c '. "$1"; verify_netinst "$2" "$DEBIAN_CD_FPR" "$3" "$3.sign" "$4"' _ \
        "$distro/iso/lib/iso-build.sh" "$keys" "$dl/SHA512SUMS" "$netinst" > "$QDIR/verify.log" 2>&1 ||
        die "netinst verification failed: $(tail -n 1 "$QDIR/verify.log")"
    log "$(tail -n 1 "$QDIR/verify.log" | sed 's/^build-iso: //')"
    rm -rf "${QDIR:?}/boot/install.amd"
    if command -v bsdtar > /dev/null; then
        bsdtar -xf "$netinst" -C "$QDIR/boot" install.amd/vmlinuz install.amd/initrd.gz
    else
        xorriso -osirrox on -indev "$netinst" -extract /install.amd "$QDIR/boot/install.amd" 2> /dev/null
    fi
    # shellcheck disable=SC2015  # C must run when either test fails
    [ -s "$QDIR/boot/install.amd/vmlinuz" ] && [ -s "$QDIR/boot/install.amd/initrd.gz" ] ||
        die "cannot extract install.amd/vmlinuz and initrd.gz from ${netinst##*/} (bsdtar or xorriso)"

    www=$QDIR/preseed-www
    rm -rf "$www"
    mkdir -p "$www"
    cp "$distro/lab/preseed/lab-late.sh" "$www/lab-late.sh"
    hash=$(openssl passwd -6 "$(head -c 24 /dev/urandom | base64)") || die "openssl passwd -6"
    src=http://10.0.2.2:$hport
    # the lab preseed; late command: lab-late.sh over HTTP, no SSH key (the run key comes per
    # boot as a systemd credential); systemd-timesyncd explicit (from-zero preflight needs NTP)
    awk -v h="$hash" -v src="$src" '
        /^d-i preseed\/late_command/ {skip = 1}
        skip { if ($0 !~ /\\$/) skip = 0; next }
        /^d-i pkgsel\/include string/ { print $0 " systemd-timesyncd"; next }
        { gsub(/@ROOT_PASSWORD_HASH@/, h); print }
        END {
            print "d-i preseed/late_command string \\"
            print "    wget -q -O /target/root/lab-late.sh " src "/lab-late.sh; \\"
            print "    in-target sh /root/lab-late.sh; \\"
            print "    rm -f /target/root/lab-late.sh"
        }' "$distro/lab/preseed/trixie-minimal.cfg" > "$www/preseed.cfg"
    ! grep -q '@ROOT_PASSWORD_HASH@' "$www/preseed.cfg" || die "placeholder left in preseed.cfg"
    ! grep -q 'authorized_keys' "$www/preseed.cfg" || die "the builder preseed must not install an SSH key"
    md5=$(md5sum < "$www/preseed.cfg" | cut -d' ' -f1)
    : > "$QDIR/preseed-httpd.log"
    setsid python3 -m http.server --bind 127.0.0.1 "$hport" -d "$www" > "$QDIR/preseed-httpd.log" 2>&1 < /dev/null &
    hpid=$!
    sleep 1
    curl -fsS -o /dev/null "http://127.0.0.1:$hport/preseed.cfg" || { kill "$hpid" 2>/dev/null; die "preseed HTTP server on 127.0.0.1:$hport"; }
    cp "$OVMF_VARS" "$QDIR/run/vars.fd"
    qemu-img create -q -f qcow2 "$DISK" "${TLANIA_FZ_QEMU_DISK:-200G}" || { kill "$hpid" 2>/dev/null; die "qemu-img create"; }
    log "installing Debian 13 from ${netinst##*/} (kernel+initrd, url=$src/preseed.cfg); QEMU exits at the installer's reboot"
    # hostname/domain on the command line: with url= netcfg asks them before the preseed is read
    qemu_cmd "$QDIR/run/vars.fd" -no-reboot \
        -serial "file:$QDIR/install-console.log" -smbios "type=1,serial=$NAME" \
        -kernel "$QDIR/boot/install.amd/vmlinuz" -initrd "$QDIR/boot/install.amd/initrd.gz" \
        -append "auto=true priority=critical url=$src/preseed.cfg preseed/url/checksum=$md5 hostname=$NAME domain= console=ttyS0,115200n8 --- quiet" \
        -drive "file=$netinst,if=none,id=cd,media=cdrom,readonly=on" -device scsi-cd,drive=cd,bootindex=2 \
        -netdev user,id=n0
    timeout "${TLANIA_FZ_INSTALL_TIMEOUT:-3600}" "${Q[@]}" > "$QDIR/install-qemu.log" 2>&1
    rc=$?
    kill "$hpid" 2>/dev/null
    if [ "$rc" -ne 0 ] || ! grep -q 'GET /lab-late.sh' "$QDIR/preseed-httpd.log"; then
        rm -f "$DISK"
        die "install failed (qemu rc=$rc; late command fetched: $(grep -c 'GET /lab-late.sh' "$QDIR/preseed-httpd.log")); see $QDIR/install-console.log"
    fi
    qemu-img snapshot -c clean "$DISK" || die "qemu-img snapshot -c clean"
    cp "$QDIR/run/vars.fd" "$QDIR/clean-vars.fd"
    printf '%s %s %s\n' "$METHOD" "${netinst##*/}" "$(sha512sum < "$netinst" | cut -d' ' -f1)" > "$QDIR/builder.method"
    log "builder installed and snapshotted as clean in $(($(date +%s) - t0))s ($DISK)"
}

cmd_revert() {
    running && die "the builder is running; '$0 stop' first"
    has_clean || die "no snapshot 'clean' in $DISK ('$0 create' first)"
    [ -s "$QDIR/clean-vars.fd" ] || die "missing $QDIR/clean-vars.fd"
    qemu-img snapshot -a clean "$DISK" || die "qemu-img snapshot -a clean"
    mkdir -p "$QDIR/run"
    cp "$QDIR/clean-vars.fd" "$QDIR/run/vars.fd"
    log "reverted to snapshot clean"
}

cmd_start() {
    local pub w=0 lim=${TLANIA_FZ_BOOT_WAIT:-300}
    running && die "the builder is already running (pid $(cat "$PIDF"))"
    has_clean || die "no snapshot 'clean' in $DISK ('$0 create' first)"
    [ -s "$QDIR/run/vars.fd" ] || die "no UEFI variables: '$0 revert' first"
    ! ss -ltn "sport = :$PORT" 2>/dev/null | grep -q LISTEN || die "port 127.0.0.1:$PORT is in use"
    guest_slot
    mkdir -p "$QDIR/run"
    rm -f "$RUNKEY" "$RUNKEY.pub" "$KH"
    ssh-keygen -q -t ed25519 -N '' -C "tlania-fz-run-$(date -u +%Y%m%dT%H%M%SZ)" -f "$RUNKEY" || die "ssh-keygen"
    pub=$(cat "$RUNKEY.pub")
    qemu_cmd "$QDIR/run/vars.fd" -daemonize -pidfile "$PIDF" -serial "file:$QDIR/run/console.log" \
        -smbios "type=1,serial=$NAME" \
        -smbios "type=11,value=io.systemd.credential:ssh.authorized_keys.root=$pub" \
        -netdev "user,id=n0,hostfwd=tcp:127.0.0.1:$PORT-:22"
    "${Q[@]}" || die "qemu did not start"
    until bssh true 2>/dev/null; do
        [ "$w" -lt "$lim" ] || die "no SSH within ${lim}s (console: $QDIR/run/console.log)"
        sleep 5
        w=$((w + 5))
    done
    log "builder up after ~${w}s (ssh 127.0.0.1:$PORT, per-run key)"
    # from-zero's preflight needs an NTP-synchronized clock; timesyncd takes ~25 s after SSH
    local n=0 nlim=${TLANIA_FZ_NTP_WAIT:-180}
    until [ "$(bssh 'timedatectl show -p NTPSynchronized --value' 2>/dev/null)" = yes ]; do
        if [ "$n" -ge "$nlim" ]; then
            log "WARNING: clock not NTP-synchronized after ${nlim}s (from-zero preflight will refuse)"
            return 0
        fi
        sleep 5
        n=$((n + 5))
    done
    log "clock NTP-synchronized after ~${n}s more"
}

cmd_stop() {
    local p
    if running; then
        p=$(cat "$PIDF")
        bssh 'systemctl poweroff' > /dev/null 2>&1 || true
        for _ in $(seq 1 30); do kill -0 "$p" 2>/dev/null || break; sleep 3; done
        if kill -0 "$p" 2>/dev/null; then kill "$p" 2>/dev/null; sleep 2; fi
        log "builder stopped"
    else
        log "builder not running"
    fi
    rm -f "$PIDF" "$RUNKEY" "$RUNKEY.pub"
}

cmd_status() {
    if running; then echo "running (pid $(cat "$PIDF"), ssh 127.0.0.1:$PORT)"; else echo stopped; fi
    if has_clean; then echo "snapshot clean: yes ($(cut -d' ' -f1-2 "$QDIR/builder.method" 2>/dev/null))"; else echo "snapshot clean: no"; fi
}

[ $# -ge 1 ] || uerr "a command is required"
c=$1
shift
case $c in
    create) cmd_create "$@" ;;
    revert) [ $# -eq 0 ] || uerr "revert takes no argument"; cmd_revert ;;
    start) [ $# -eq 0 ] || uerr "start takes no argument"; cmd_start ;;
    stop) [ $# -eq 0 ] || uerr "stop takes no argument"; cmd_stop ;;
    status) cmd_status ;;
    ssh) [ $# -ge 1 ] || uerr "ssh needs a command"; bssh "$@" ;;
    -h | --help) usage ;;
    *) uerr "unknown command '$c'" ;;
esac
