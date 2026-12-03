#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# qemu-builder.sh: el constructor desechable from-zero como invitado QEMU local (QEMU
# sustituye al laboratorio Proxmox). Mismo contrato que el VMID 220: un Debian 13 limpio conservado como
# el snapshot "clean", revertido antes de cada ejecución, alcanzado por SSH como root.
#
#   lab/qemu-builder.sh create --netinst ISO --cd-keyring FILE [--force]
#   lab/qemu-builder.sh revert | start | stop | status
#   lab/qemu-builder.sh ssh COMMAND...
#
#   create   verify_netinst de iso/lib/iso-build.sh (SHA512SUMS + SHA512SUMS.sign junto a la ISO,
#            firmado por la llave fijada de Debian CD en FILE), luego la netinst sin modificar instala
#            DIR/builder.qcow2 arrancada con su propio install.amd/vmlinuz + initrd.gz con
#            "auto=true priority=critical url=http://10.0.2.2:PORT/preseed.cfg" (md5 fijado por
#            preseed/url/checksum; el método base QEMU del netinstall). El preseed es
#            lab/preseed/trixie-minimal.cfg con una contraseña de root desechable y un late command
#            que descarga lab/preseed/lab-late.sh desde esta máquina; root NO recibe llave SSH. QEMU
#            termina en el reinicio del instalador; el disco nunca arrancado se guarda como snapshot "clean"
#            (qemu-img snapshot -c clean) y sus variables UEFI se conservan como clean-vars.fd.
#   revert   qemu-img snapshot -a clean + clean-vars.fd (se rechaza mientras el constructor está en ejecución)
#   start    arranca el constructor con una llave ed25519 nueva por ejecución (DIR/run/key) entregada a systemd como
#            la credencial ssh.authorized_keys.root (SMBIOS tipo 11; tmpfiles provision.conf
#            escribe /root/.ssh/authorized_keys solo en ese arranque); espera SSH
#   ssh      ejecuta COMMAND como root en el constructor (stdin/stdout se transmiten)
#   stop     apagado por SSH, luego el pid del pidfile propio de este script; la llave de la ejecución se elimina
#   status   running | stopped, y si existe el snapshot "clean"
#
# Entorno: TLANIA_FZ_QEMU_DIR (por omisión $TLANIA_LAB/fz-qemu, nunca dentro de un
# repositorio), TLANIA_FZ_QEMU_PORT (ssh en 127.0.0.1, por omisión 22480; el HTTP del preseed es PORT+1),
# TLANIA_FZ_QEMU_SMP (8), TLANIA_FZ_QEMU_MEM (MiB, 16384), TLANIA_FZ_QEMU_DISK (200G, disperso),
# TLANIA_FZ_QEMU_MAX_GUESTS (2: invitados QEMU tlania-* permitidos en este host, este incluido),
# TLANIA_FZ_INSTALL_TIMEOUT (s, 3600), TLANIA_FZ_BOOT_WAIT (s, 300), TLANIA_FZ_OVMF_CODE/_VARS.
# El invitado es KVM, -cpu host, red en modo usuario con SSH redirigido solo en 127.0.0.1; su nombre
# de QEMU es tlania-fz-builder. Sale con 0 correcto, 1 fallo, 2 uso incorrecto.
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

# guest_slot: como máximo TLANIA_FZ_QEMU_MAX_GUESTS invitados QEMU tlania-* en este host, el nuestro incluido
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

qemu_cmd() { # VARS [extra args]: la línea de comandos de QEMU en el arreglo Q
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
    # primero la firma (llave fijada de Debian CD), luego el sha512 firmado de la ISO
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
    # el preseed del laboratorio; late command: lab-late.sh por HTTP, sin llave SSH (la llave de la ejecución llega en cada
    # arranque como credencial de systemd); systemd-timesyncd explícito (el preflight de from-zero necesita NTP)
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
    # nombre de host/dominio en la línea de comandos: con url= netcfg los pregunta antes de leer el preseed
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
    # el preflight de from-zero necesita un reloj sincronizado por NTP; timesyncd tarda ~25 s tras SSH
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
