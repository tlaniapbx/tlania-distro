#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# shellcheck disable=SC2015,SC2016,SC2029,SC2317  # ok/bad always return 0; guest-side $ on purpose; remote commands built here; cleanup runs from the trap
# test-netinstall.sh: runs netinstall/tlania-netinstall.sh on a clean Debian 13 and checks the
# result (T17.4), on one of four targets:
#
#   netinstall/tests/test-netinstall.sh --debs DIR [--target docker|qemu|ssh|lxc] [options]
#
#   --debs DIR       a flat directory with the Tlania .deb files of one build (the T15.5 seam set)
#   --dir WORK       work directory (default ~/.cache/tlania-netinstall-test), outside the worktree
#   --prefix NAME    prefix of every container, network, image tag and guest name (default tlania-netinst)
#   --keep           leave the installed target running at the end
#   --target T       docker (default): a throwaway systemd container from debian:13, plus the
#                      three failure cases;
#                    qemu: a local KVM guest, overlay of a Debian 13 base installed by the
#                      official netinst's own kernel and initrd with a test-only preseed served
#                      by this machine (url=), see --netinst;
#                    ssh: an existing clean Debian 13 reachable as root@--host (a lab VM made by
#                      lab/pve-create-vm.sh, reverted to its snapshot "clean");
#                    lxc: a privileged Debian 13 CT created in the Proxmox lab with
#                      tests/deb/lxc-seam.sh create --vmid (destroyed at the end unless --keep)
#   --netinst ISO    qemu: the unmodified official Debian 13 netinst, next to its SHA512SUMS and
#                    SHA512SUMS.sign; without it they are downloaded into WORK/qemu/dl from
#                    NETINST_URL (default https://cdimage.debian.org/debian-cd/13.8.0/amd64/iso-cd;
#                    an ISO already in WORK/qemu/dl is reused). The signature must verify with the
#                    pinned Debian CD key and the ISO with the signed sha512 (iso/lib/iso-build.sh
#                    verify_netinst). The base WORK/qemu/base.qcow2 is installed once: QEMU boots
#                    install.amd/vmlinuz + initrd.gz of the ISO with -kernel/-initrd and
#                    "auto=true priority=critical url=http://10.0.2.2:PORT/preseed.cfg" (its md5
#                    pinned by preseed/url/checksum), the ISO attached as the installer's CD and
#                    -no-reboot (QEMU exits at the installer's reboot); WORK/qemu/base.method
#                    records how a base was made, and only a base made this way is reused
#   --snapshot S     qemu: the snapshot.debian.org timestamp every Debian package of the base
#                    install comes from (mirror and security archive, netinstall/tests/lib/
#                    qemu-preseed.sh); default the rc pin TLANIA_DEBIAN_SNAPSHOT of
#                    iso/lib/iso-build.sh; "live" uses deb.debian.org. The stamp is part of
#                    base.method: a base made from another stamp is rebuilt
#   --cd-keyring F   qemu: keyring with the Debian CD signing key (default WORK/qemu/debian-cd-key.gpg,
#                    exported once from the debian-keyring package, which apt verifies)
#   --host ADDR      ssh: the guest address
#   --vmid N         lxc: the CT id (200-249, the lab rule)
#   --serve-ip IP    ssh/lxc: the address of this machine on the lab network; the test tree is
#                    served at http://IP:PORT (qemu: 127.0.0.1, seen by the guest as 10.0.2.2)
#   --port PORT      HTTP port of the test tree (default 18174)
#
# Environment: DOCKER (default "docker"; e.g. "sudo -n docker"), TOOLS_IMAGE (an image with gpg,
# apt-ftparchive, dpkg-deb, python3; default tlania/ci-deb13:local), DPKG_UNSAFE_IO (a dpkg.cfg
# file mounted into the docker target, only to speed dpkg on slow disks), TLANIA_COMPONENT_NAMES
# (the first boot names, default iso/lists/component-names.conf), GUEST_CHECKS (default
# iso/lib/guest-checks.sh; qemu/ssh/lxc run it after the first boot), SSH_KEY (qemu/ssh: the
# private key whose public half is root's authorized key in the guest; default LAB_SSH_KEY of
# $TLANIA_LAB/d13/lab-guests.env), PVE_ENV (lxc: the lab pve.env with pve_ssh),
# QEMU_SMP/QEMU_MEM (default 4 / 6144).
#
# 1. Test repository: the .deb set in an APT tree like the published one (dists/tlania-13-testing,
#    pool/main), signed with a throwaway key generated here (InRelease + Release.gpg, SHA-512).
#    tlania-archive-keyring is rebuilt with that key in place of the release key, so the script's
#    real trust path (keyring .deb + sha256 + Signed-By) is exercised; nothing is trusted blindly.
#    docker: served by python3 -m http.server in a container on a private docker network;
#    qemu/ssh/lxc: by python3 -m http.server on this machine.
# 2. docker only: failure cases on a clean container: repository unreachable, wrong keyring
#    sha256, a keyring whose key did not sign the repository (the production keyring against the
#    test tree); each must exit 1 with a message naming the cause and install no Tlania package.
# 3. Run 1 on the clean target (timed, package count), run 2 must exit 0 and leave
#    `dpkg-query -W` and the /etc/apt tree identical; first boot answers file, restart (= reboot),
#    the first boot must finish with nothing pending, then tests/deb/seam.sh gui (admin login,
#    every menu page 200, /admin/config.php without a second login); qemu/ssh/lxc also run
#    GUEST_CHECKS (must end FAIL=0). Timings go to WORK/out/timings.txt.
set -uo pipefail
here=$(dirname "$(readlink -f "$0")")
distro=$(dirname "$(dirname "$here")")
debs='' work=$HOME/.cache/tlania-netinstall-test prefix=tlania-netinst keep=0
target=docker netinst='' snapshot='' cdkeys='' host='' vmid='' serve_ip='' port=18174
while [ $# -gt 0 ]; do
    case $1 in
        --debs) debs=$(readlink -f "$2"); shift ;;
        --dir) work=$2; shift ;;
        --prefix) prefix=$2; shift ;;
        --keep) keep=1 ;;
        --target) target=$2; shift ;;
        --netinst) netinst=$(readlink -f "$2"); shift ;;
        --snapshot) snapshot=$2; shift ;;
        --cd-keyring) cdkeys=$(readlink -f "$2"); shift ;;
        --host) host=$2; shift ;;
        --vmid) vmid=$2; shift ;;
        --serve-ip) serve_ip=$2; shift ;;
        --port) port=$2; shift ;;
        *) echo "test-netinstall: unknown option $1" >&2; exit 2 ;;
    esac
    shift
done
[ -d "$debs" ] && ls "$debs"/tlania_*.deb > /dev/null 2>&1 || { echo "test-netinstall: --debs DIR with tlania_*.deb required" >&2; exit 2; }
case $target in
    docker) ;;
    qemu) [ -z "$netinst" ] || [ -f "$netinst" ] || { echo "test-netinstall: --netinst $netinst not found" >&2; exit 2; } ;;
    ssh) [ -n "$host" ] && [ -n "$serve_ip" ] || { echo "test-netinstall: ssh needs --host and --serve-ip" >&2; exit 2; } ;;
    lxc) case $vmid in 2[0-4][0-9]) ;; *) echo "test-netinstall: lxc needs --vmid inside 200-249" >&2; exit 2 ;; esac
         [ -n "$serve_ip" ] || { echo "test-netinstall: lxc needs --serve-ip" >&2; exit 2; } ;;
    *) echo "test-netinstall: --target docker|qemu|ssh|lxc" >&2; exit 2 ;;
esac
names=${TLANIA_COMPONENT_NAMES:-$distro/iso/lists/component-names.conf}
# shellcheck source=/dev/null
. "$names"
D=${DOCKER:-docker}
TOOLS=${TOOLS_IMAGE:-tlania/ci-deb13:local}
IMG=$prefix/deb13-systemd:local
NET=$prefix-net HTTP=$prefix-http SUITE=tlania-13-testing
mkdir -p "$work"; work=$(readlink -f "$work"); out=$work/out
rm -rf "$out" "$work/www"; mkdir -p "$out" "$work/www"
# guest checks: a snapshot taken now (the file may be edited while a long run goes on)
gchecks=${GUEST_CHECKS:-$distro/iso/lib/guest-checks.sh}
[ "$target" = docker ] || cp "$gchecks" "$out/guest-checks.sh" || { echo "test-netinstall: GUEST_CHECKS $gchecks missing" >&2; exit 2; }
pass=0 fail=0
ok() { pass=$((pass + 1)); echo "PASS: $*" | tee -a "$out/summary.txt"; }
bad() { fail=$((fail + 1)); echo "FAIL: $*" | tee -a "$out/summary.txt"; }
t0=$(date +%s)
log() { echo "== [$(( $(date +%s) - t0 ))s] $*" | tee -a "$out/summary.txt"; }
timing() { echo "$target $*" >> "$out/timings.txt"; }
httpd_pid=''
cleanup() {
    [ -n "$httpd_pid" ] && kill "$httpd_pid" 2> /dev/null
    case $target in
        docker)
            $D rm -f "$HTTP" "$prefix-fail" > /dev/null 2>&1
            [ "$keep" = 1 ] || $D rm -f "$prefix-sys" > /dev/null 2>&1
            [ "$keep" = 1 ] || $D network rm "$NET" > /dev/null 2>&1 ;;
        qemu) [ "$keep" = 1 ] || qemu_stop ;;
        lxc) [ "$keep" = 1 ] || bash "$distro/tests/deb/lxc-seam.sh" destroy "$vmid" > /dev/null 2>&1 ;;
    esac
    return 0
}
trap cleanup EXIT
finish() { log "tests: pass=$pass fail=$fail"; [ "$fail" = 0 ]; exit $?; }

# ------------------------------------------------------------------ guest access (qemu/ssh/lxc)
QDIR=$work/qemu SSHP=22
[ "$target" = qemu ] && host=127.0.0.1 SSHP=$((port + 1))
if [ "$target" = qemu ] || [ "$target" = ssh ]; then
    if [ -z "${SSH_KEY:-}" ]; then
        # shellcheck source=/dev/null
        . "${TLANIA_LAB_GUESTS_ENV:-${TLANIA_LAB:?set TLANIA_LAB to the private lab directory}/d13/lab-guests.env}" 2> /dev/null; SSH_KEY=${LAB_SSH_KEY:-}
    fi
    [ -r "$SSH_KEY" ] || { echo "test-netinstall: SSH_KEY not readable" >&2; exit 2; }
fi
if [ "$target" = lxc ]; then
    # shellcheck source=/dev/null
    type pve_ssh > /dev/null 2>&1 || . "${PVE_ENV:-${TLANIA_LAB:?set TLANIA_LAB to the private lab directory}/pve.env}" > /dev/null 2>&1
    type pve_ssh > /dev/null 2>&1 || { echo "test-netinstall: pve_ssh missing (PVE_ENV)" >&2; exit 2; }
fi
rssh() {
    ssh -i "$SSH_KEY" -F none -p "$SSHP" -o UserKnownHostsFile="$work/known_hosts" -o StrictHostKeyChecking=no \
        -o BatchMode=yes -o ConnectTimeout=8 -o ServerAliveInterval=30 -o ServerAliveCountMax=20 -o LogLevel=ERROR "root@$host" "$@"
}
gx() { # NAME CMD...: run CMD (argv) on the target as root
    local n=$1 q; shift
    case $target in
        docker) $D exec -e TMPDIR=/var/tmp/vt "$n" "$@" ;;
        qemu|ssh) q=$(printf '%q ' "$@"); rssh "$q" ;;
        lxc) q=$(printf '%q ' "$@"); pve_ssh "pct exec $vmid -- $q" ;;
    esac
}
gput() { # NAME SRC DEST [MODE]
    case $target in
        docker) $D cp "$2" "$1:$3" ;;
        qemu|ssh) rssh "cat > $3" < "$2" ;;
        lxc) pve_ssh "cat > /tmp/$prefix-put && pct push $vmid /tmp/$prefix-put $3; rc=\$?; rm -f /tmp/$prefix-put; exit \$rc" < "$2" ;;
    esac && gx "$1" chmod "${4:-644}" "$3"
}
wait_ssh() { # SECONDS
    local w=0
    until rssh true 2> /dev/null; do [ $w -lt "$1" ] || return 1; sleep 5; w=$((w + 5)); done
}
qemu_run() { # DISK [extra args]: KVM guest, UEFI, virtio-scsi disk = /dev/sda, user network
    local d=$1; shift
    qemu-system-x86_64 -name "$prefix" -machine q35,accel=kvm -cpu host -smp "${QEMU_SMP:-4}" -m "${QEMU_MEM:-6144}" \
        -display none -drive if=pflash,format=raw,readonly=on,file=/usr/share/edk2/x64/OVMF_CODE.4m.fd \
        -drive "if=pflash,format=raw,file=$QDIR/vars.fd" -device virtio-scsi-pci,id=scsi \
        -drive "file=$d,if=none,id=hd,format=qcow2,cache=unsafe,discard=unmap" -device scsi-hd,drive=hd,bootindex=1 \
        -device virtio-net-pci,netdev=n0 "$@"
}
qemu_stop() { # QEMU deletes its pidfile when it exits: read the pid once
    local pid
    pid=$(cat "$QDIR/run.pid" 2> /dev/null) && kill -0 "$pid" 2> /dev/null || { rm -f "$QDIR/run.qcow2"; return 0; }
    rssh 'systemctl poweroff' > /dev/null 2>&1
    for _ in $(seq 1 30); do kill -0 "$pid" 2> /dev/null || break; sleep 3; done
    kill "$pid" 2> /dev/null; rm -f "$QDIR/run.pid" "$QDIR/run.qcow2"
}
boot_id() { gx "$S" cat /proc/sys/kernel/random/boot_id 2> /dev/null; }
reboot_target() { # waits for a new boot id; NAME
    local b w=0 n
    b=$(boot_id)
    case $target in
        docker) $D restart "$1" > /dev/null || return 1; return 0 ;;
        *) gx "$1" systemctl reboot > /dev/null 2>&1 ;;
    esac
    while :; do
        sleep 5; w=$((w + 5)); n=$(boot_id)
        [ -n "$n" ] && [ "$n" != "$b" ] && return 0
        [ $w -lt 600 ] || return 1
    done
}

isolib=$distro/iso/lib/iso-build.sh
# shellcheck source=netinstall/tests/lib/qemu-preseed.sh
. "$here/lib/qemu-preseed.sh"
[ -n "$snapshot" ] || snapshot=$(sed -n 's/^TLANIA_DEBIAN_SNAPSHOT=//p' "$isolib")
BASE_METHOD="netinst-kernel-initrd-url-preseed;snapshot=$snapshot"
qemu_base() { # the unmodified netinst booted by its own kernel and initrd, preseed over HTTP (url=)
    local dl iso sums keys www pk md5 hpid tb rc
    tb=$(date +%s)
    if [ -n "$netinst" ]; then
        iso=$netinst dl=$(dirname "$netinst")
    else
        dl=$QDIR/dl; mkdir -p "$dl"
        local u=${NETINST_URL:-https://cdimage.debian.org/debian-cd/13.8.0/amd64/iso-cd}
        for f in SHA512SUMS SHA512SUMS.sign; do
            curl -fsSL -o "$dl/$f" "$u/$f" || { bad "download $u/$f"; return 1; }
        done
        iso=$dl/$(awk '$2 ~ /^debian-[0-9.]+-amd64-netinst\.iso$/ {print $2}' "$dl/SHA512SUMS")
        [ "$iso" != "$dl/" ] || { bad "no netinst entry in $u/SHA512SUMS"; return 1; }
        [ -f "$iso" ] || { log "download ${iso##*/}"; curl -fsSL -o "$iso.part" "$u/${iso##*/}" && mv "$iso.part" "$iso"; } \
            || { bad "download $u/${iso##*/}"; return 1; }
    fi
    sums=$dl/SHA512SUMS
    keys=${cdkeys:-$QDIR/debian-cd-key.gpg}
    if [ ! -s "$keys" ]; then
        log "Debian CD key from the debian-keyring package (apt-verified) into $keys"
        $D run --rm -u 0 -e FPR="$(bash -c '. "$1"; echo "$DEBIAN_CD_FPR"' _ "$isolib")" -v "$(dirname "$keys"):/k" "$TOOLS" bash -euc '
            cd /tmp && apt-get -qq update && apt-get -qq download debian-keyring
            dpkg-deb -x debian-keyring_*.deb /tmp/x
            gpg -q --batch --no-default-keyring --keyring /tmp/x/usr/share/keyrings/debian-role-keys.gpg --export "$FPR" > /k/'"${keys##*/}"'
            chown '"$(id -u):$(id -g)"' /k/'"${keys##*/}" > "$QDIR/cd-key.log" 2>&1 && [ -s "$keys" ] \
            || { bad "Debian CD key (see cd-key.log)"; return 1; }
    fi
    # verify_netinst: VALIDSIG by the pinned Debian CD key first, then the ISO's signed sha512
    bash -c '. "$1"; verify_netinst "$2" "$DEBIAN_CD_FPR" "$3" "$3.sign" "$4"' _ "$isolib" "$keys" "$sums" "$iso" > "$QDIR/verify.log" 2>&1 \
        && ok "$(tail -n 1 "$QDIR/verify.log" | sed 's/^build-iso: //')" || { bad "netinst verification: $(tail -n 1 "$QDIR/verify.log")"; return 1; }
    rm -rf "${QDIR:?}/boot"; mkdir -p "$QDIR/boot"
    if command -v bsdtar > /dev/null; then bsdtar -xf "$iso" -C "$QDIR/boot" install.amd/vmlinuz install.amd/initrd.gz
    else xorriso -osirrox on -indev "$iso" -extract /install.amd "$QDIR/boot/install.amd" 2> /dev/null; fi
    [ -s "$QDIR/boot/install.amd/vmlinuz" ] && [ -s "$QDIR/boot/install.amd/initrd.gz" ] \
        || { bad "extract install.amd/vmlinuz, initrd.gz from ${iso##*/} (bsdtar or xorriso)"; return 1; }
    # test-only preseed: the lab one (lab/preseed) with a throwaway root password, the late
    # command fetching root's SSH key and lab-late.sh from this server instead of the initrd
    www=$QDIR/preseed-www; rm -rf "$www"; mkdir -p "$www"
    pk=$(ssh-keygen -y -f "$SSH_KEY") || { bad "public half of SSH_KEY"; return 1; }
    printf '%s\n' "$pk" > "$www/authorized_keys"
    cp "$distro/lab/preseed/lab-late.sh" "$www/lab-late.sh"
    local hash
    hash=$(openssl passwd -6 "$(head -c 24 /dev/urandom | base64)") || { bad "openssl passwd -6"; return 1; }
    local src=http://10.0.2.2:$port
    netinst_preseed "$hash" "$src" "$snapshot" < "$distro/lab/preseed/trixie-minimal.cfg" > "$www/preseed.cfg" \
        || { bad "preseed for snapshot '$snapshot'"; return 1; }
    grep -q '@ROOT_PASSWORD_HASH@' "$www/preseed.cfg" && { bad "placeholder left in preseed.cfg"; return 1; }
    md5=$(md5sum < "$www/preseed.cfg" | cut -d' ' -f1)
    setsid python3 -m http.server --bind 127.0.0.1 "$port" -d "$www" > "$QDIR/preseed-httpd.log" 2>&1 < /dev/null &
    hpid=$!; httpd_pid=$hpid
    sleep 1; curl -fsS -o /dev/null "http://127.0.0.1:$port/preseed.cfg" || { bad "preseed HTTP server on 127.0.0.1:$port"; return 1; }
    log "QEMU base: unattended Debian 13 install, ${iso##*/} kernel+initrd, url=$src/preseed.cfg, Debian archive snapshot=$snapshot (once; QEMU exits at the installer's reboot)"
    cp /usr/share/edk2/x64/OVMF_VARS.4m.fd "$QDIR/vars.fd"
    rm -f "$QDIR/base.part.qcow2"; qemu-img create -q -f qcow2 "$QDIR/base.part.qcow2" 24G
    # hostname/domain on the command line: with url= netcfg asks them before the preseed is read
    qemu_run "$QDIR/base.part.qcow2" -no-reboot -serial "file:$QDIR/base-console.log" \
        -kernel "$QDIR/boot/install.amd/vmlinuz" -initrd "$QDIR/boot/install.amd/initrd.gz" \
        -append "auto=true priority=critical url=$src/preseed.cfg preseed/url/checksum=$md5 hostname=tlania-lab domain= console=ttyS0,115200n8 --- quiet" \
        -drive "file=$iso,if=none,id=cd,media=cdrom,readonly=on" -device scsi-cd,drive=cd,bootindex=2 \
        -netdev user,id=n0 > "$QDIR/base-qemu.log" 2>&1; rc=$?
    kill "$hpid" 2> /dev/null; httpd_pid=''
    [ $rc = 0 ] || { bad "QEMU base install exit $rc (see base-qemu.log)"; return 1; }
    grep -q 'GET /lab-late.sh' "$QDIR/preseed-httpd.log" || { bad "the installer never ran the late command (see base-console.log)"; return 1; }
    mv "$QDIR/base.part.qcow2" "$QDIR/base.qcow2"; cp "$QDIR/vars.fd" "$QDIR/base-vars.fd"
    rm -f "$work/known_hosts" # a new base has new host keys
    printf '%s %s %s\n' "$BASE_METHOD" "${iso##*/}" "$(sha512sum < "$iso" | cut -d' ' -f1)" > "$QDIR/base.method"
    ok "QEMU base installed in $(( $(date +%s) - tb ))s ($(grep -c 'GET /' "$QDIR/preseed-httpd.log") files served: $(grep -o 'GET /[^ ]*' "$QDIR/preseed-httpd.log" | cut -c5- | sort -u | xargs))"
    timing "base-install $(( $(date +%s) - tb ))s"
}
if [ "$target" = qemu ]; then
    mkdir -p "$QDIR"
    # a base made another way (the former lab preseed ISO) is not reused
    read -r m _ 2> /dev/null < "$QDIR/base.method" || m=''
    [ -f "$QDIR/base.qcow2" ] && [ "$m" != "$BASE_METHOD" ] && { log "QEMU base without base.method $BASE_METHOD: rebuilt"; rm -f "$QDIR/base.qcow2"; }
    if [ -f "$QDIR/base.qcow2" ]; then log "QEMU base reused: $(cat "$QDIR/base.method")"
    else qemu_base || finish; fi
fi

# ------------------------------------------------------------------ images
[ "$target" = docker ] && {
log "image $IMG: debian:13 + systemd as PID 1, nothing else (no policy-rc.d, as on a real system)"
mkdir -p "$work/img"
cat > "$work/img/Dockerfile" <<'EOF'
FROM docker.io/library/debian:13
ENV container=docker
RUN apt-get update && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends systemd systemd-sysv dbus \
 && rm -f /usr/sbin/policy-rc.d && rm -rf /var/lib/apt/lists/*
STOPSIGNAL SIGRTMIN+3
CMD ["/sbin/init"]
EOF
$D build -q -t "$IMG" "$work/img" > "$out/image.log" 2>&1 || { bad "image build (see image.log)"; finish; }
}

# ------------------------------------------------------------------ 1. signed test repository
log "test repository from $debs"
$D run --rm -u "$(id -u):$(id -g)" -e HOME=/tmp -v "$debs:/debs:ro" -v "$work/www:/w" "$TOOLS" bash -euc '
    export GNUPGHOME=$(mktemp -d)
    printf "digest-algo SHA512\npersonal-digest-preferences SHA512\ncert-digest-algo SHA512\n" > "$GNUPGHOME/gpg.conf"
    gpg -q --batch --passphrase "" --quick-gen-key "Tlania netinstall test (throwaway)" ed25519 sign 1d
    mkdir -p /w/debian/pool/main /w/debian/dists/'"$SUITE"'/main/binary-amd64 /w/prod
    for f in /debs/*.deb; do
        case ${f##*/} in tlania-archive-keyring_*) ;; *-dbgsym_*) ;; *) cp "$f" /w/debian/pool/main/ ;; esac
    done
    k=$(ls /debs/tlania-archive-keyring_*_all.deb); cp "$k" /w/prod/
    x=$(mktemp -d); dpkg-deb -R "$k" "$x"
    gpg --export > "$x/usr/share/keyrings/tlania-archive-keyring.pgp"
    (cd "$x" && find usr -type f -exec md5sum {} + > DEBIAN/md5sums)
    dpkg-deb --root-owner-group -b "$x" "/w/debian/pool/main/${k##*/}" > /dev/null
    cd /w/debian
    apt-ftparchive packages pool/main > dists/'"$SUITE"'/main/binary-amd64/Packages
    gzip -9kn dists/'"$SUITE"'/main/binary-amd64/Packages
    apt-ftparchive -o APT::FTPArchive::Release::Origin=Tlania -o APT::FTPArchive::Release::Label=Tlania \
        -o APT::FTPArchive::Release::Suite='"$SUITE"' -o APT::FTPArchive::Release::Codename='"$SUITE"' \
        -o APT::FTPArchive::Release::Architectures=amd64 -o APT::FTPArchive::Release::Components=main \
        release dists/'"$SUITE"' > /tmp/Release
    mv /tmp/Release dists/'"$SUITE"'/Release
    gpg -q --batch --clearsign -o dists/'"$SUITE"'/InRelease dists/'"$SUITE"'/Release
    gpg -q --batch --armor --detach-sign -o dists/'"$SUITE"'/Release.gpg dists/'"$SUITE"'/Release
    sha256sum "pool/main/${k##*/}" | cut -d" " -f1 > /w/keyring.sha256
    sha256sum "/w/prod/${k##*/}" | cut -d" " -f1 > /w/prod.sha256
    echo "${k##*/}" > /w/keyring.name
    chmod -R a+rX /w' > "$out/repo.log" 2>&1 || { bad "test repository (see repo.log)"; finish; }
kname=$(cat "$work/www/keyring.name"); ksum=$(cat "$work/www/keyring.sha256"); psum=$(cat "$work/www/prod.sha256")
ok "signed test tree: $(grep -c '^Package:' "$work/www/debian/dists/$SUITE/main/binary-amd64/Packages") packages, keyring $kname sha256 $ksum"
if [ "$target" = docker ]; then
    $D network create "$NET" > /dev/null 2>&1 || true
    $D rm -f "$HTTP" > /dev/null 2>&1
    $D run -d --name "$HTTP" --network "$NET" -u "$(id -u):$(id -g)" -v "$work/www:/www:ro" "$TOOLS" \
        python3 -m http.server 8080 -d /www > /dev/null || { bad "HTTP server container"; finish; }
    REPO=http://$HTTP:8080/debian
else
    bind=${serve_ip:-127.0.0.1}
    setsid python3 -m http.server --bind "$bind" "$port" -d "$work/www" > "$out/httpd.log" 2>&1 < /dev/null &
    httpd_pid=$!
    sleep 1; curl -fsS -o /dev/null "http://$bind:$port/debian/dists/$SUITE/InRelease" || { bad "HTTP server on $bind:$port"; finish; }
    if [ "$target" = qemu ]; then REPO=http://10.0.2.2:$port/debian; else REPO=http://$serve_ip:$port/debian; fi
fi
KURL=$REPO/pool/main/$kname

start() { # NAME: a clean systemd container on the test network, systemd up
    local n=$1 s=''
    $D rm -f "$n" > /dev/null 2>&1
    local extra=()
    [ -n "${DPKG_UNSAFE_IO:-}" ] && extra+=(-v "$DPKG_UNSAFE_IO:/etc/dpkg/dpkg.cfg.d/02-unsafe-io:ro")
    $D run -d --name "$n" --network "$NET" --cgroupns=host -v /sys/fs/cgroup:/sys/fs/cgroup:rw \
        --cap-add NET_ADMIN --tmpfs /run --tmpfs /run/lock --tmpfs /tmp --tmpfs /var/tmp/vt \
        -v "$distro/tests/deb:/t:ro" "${extra[@]}" "$IMG" > /dev/null || return 1
    for _ in $(seq 1 60); do
        s=$($D exec "$n" systemctl is-system-running 2> /dev/null); case $s in running|degraded) break ;; esac; sleep 2
    done
    $D cp "$distro/netinstall/tlania-netinstall.sh" "$n:/root/tlania-netinstall.sh" && $D exec "$n" chmod 700 /root/tlania-netinstall.sh
}
nothing_installed() { # NAME CASE
    local p
    p=$(gx "$1" dpkg-query -W -f='${db:Status-Abbrev} ${Package}\n' 'tlania*' 2> /dev/null | awk '$1 == "ii" {print $2}' | xargs)
    [ -z "$p" ] && ok "$2: no Tlania package installed" || bad "$2: installed: $p"
}
fail_case() { # NAME EXPECTED-REGEX -- options
    local name=$1 re=$2 o rc; shift 2
    o=$(gx "$prefix-fail" /root/tlania-netinstall.sh --yes "$@" 2>&1); rc=$?
    echo "$o" > "$out/fail-${name// /_}.txt"
    if [ $rc = 1 ] && grep -qE "$re" <<< "$o"; then ok "$name: exit 1: $(grep -E "$re" <<< "$o" | head -n 1 | cut -c1-220)"
    else bad "$name: exit $rc, output: $(tail -n 3 <<< "$o")"; fi
}

# ------------------------------------------------------------------ 2. failure cases
if [ "$target" = docker ]; then
log "failure cases on a clean container"
start "$prefix-fail" || { bad "failure container"; finish; }
fail_case "repository unreachable" 'cannot download .*nothing installed' \
    --repo "http://$HTTP:9/debian" --keyring-url "http://$HTTP:9/debian/pool/main/$kname" --keyring-sha256 "$ksum"
nothing_installed "$prefix-fail" "repository unreachable"
fail_case "wrong keyring sha256" "sha256 is $ksum, expected 0{64}: not installed" \
    --repo "$REPO" --keyring-url "$KURL" --keyring-sha256 "$(printf '0%.0s' $(seq 1 64))"
nothing_installed "$prefix-fail" "wrong keyring sha256"
gx "$prefix-fail" test -e /etc/apt/sources.list.d/tlania-netinstall.sources && bad "wrong sha256: a source was written" || ok "wrong keyring sha256: no source written"
fail_case "keyring of another key" 'apt-get update failed .*(NO_PUBKEY|signature|not signed|Signed-By|OpenPGP)' \
    --repo "$REPO" --keyring-url "http://$HTTP:8080/prod/$kname" --keyring-sha256 "$psum"
o=$(gx "$prefix-fail" dpkg-query -W -f='${db:Status-Abbrev} ${Package}\n' 'tlania*' 2> /dev/null | awk '$1 == "ii" {print $2}' | xargs)
[ "$o" = tlania-archive-keyring ] && ok "keyring of another key: only the (verified) keyring package installed, no tlania-release/tlania" \
    || bad "keyring of another key: installed: '$o'"
# Debian's own debian-archive-*.asc live in trusted.gpg.d; nothing of Tlania may
gx "$prefix-fail" sh -c 'ls /etc/apt/trusted.gpg.d/ 2>/dev/null | grep -i tlania; grep -rl "trusted=yes" /etc/apt 2>/dev/null' > "$out/fail-trust.txt"
[ -s "$out/fail-trust.txt" ] && bad "Tlania key in trusted.gpg.d / trusted=yes: $(xargs < "$out/fail-trust.txt")" || ok "no Tlania key in trusted.gpg.d, no trusted=yes"
$D rm -f "$prefix-fail" > /dev/null 2>&1
fi

# ------------------------------------------------------------------ 3. run 1, run 2
S=$prefix-sys
case $target in
    docker) start "$S" || { bad "target container"; finish; } ;;
    qemu)
        cp "$QDIR/base-vars.fd" "$QDIR/vars.fd"
        rm -f "$QDIR/run.qcow2"; qemu-img create -q -f qcow2 -F qcow2 -b "$QDIR/base.qcow2" "$QDIR/run.qcow2"
        qemu_run "$QDIR/run.qcow2" -daemonize -pidfile "$QDIR/run.pid" -serial "file:$out/console.log" \
            -netdev "user,id=n0,hostfwd=tcp:127.0.0.1:$SSHP-:22" > "$out/qemu.log" 2>&1 || { bad "QEMU guest start"; finish; }
        wait_ssh 300 || { bad "QEMU guest: no ssh"; finish; }
        # every enabled Debian source of the base is at the snapshot (d-i's apt-setup wrote them)
        gx "$S" sh -c 'grep -hE "^deb(-src)? " /etc/apt/sources.list /etc/apt/sources.list.d/*.list 2>/dev/null; grep -hE "^URIs:" /etc/apt/sources.list.d/*.sources 2>/dev/null' > "$out/base-sources.txt"
        if [ "$snapshot" = live ]; then ok "Debian sources of the base at snapshot: none (live): $(grep -oE 'https?://[^ ]+' "$out/base-sources.txt" | sort -u | xargs)"
        elif [ -s "$out/base-sources.txt" ] && ! grep -vqE "https?://snapshot\.debian\.org/archive/debian(-security)?/$snapshot/?( |$)" "$out/base-sources.txt"; then
            ok "Debian sources of the base at snapshot $snapshot ($(wc -l < "$out/base-sources.txt") lines)"
        else bad "Debian sources of the base at snapshot $snapshot: $(xargs < "$out/base-sources.txt")"; fi ;;
    ssh) wait_ssh 60 || { bad "no ssh to root@$host"; finish; } ;;
    lxc)
        bash "$distro/tests/deb/lxc-seam.sh" create "$vmid" > "$out/lxc-create.txt" 2>&1 || { bad "CT $vmid create: $(tail -n 2 "$out/lxc-create.txt" | xargs)"; finish; } ;;
esac
if [ "$target" != docker ]; then
    gx "$S" mkdir -p /t /var/tmp/vt
    gput "$S" "$distro/netinstall/tlania-netinstall.sh" /root/tlania-netinstall.sh 700 && gput "$S" "$distro/tests/deb/seam.sh" /t/seam.sh \
        && gput "$S" "$out/guest-checks.sh" /t/guest-checks.sh || { bad "copy the scripts into the target"; finish; }
    gx "$S" sh -c 'command -v wget || command -v curl' > /dev/null || gx "$S" sh -c 'apt-get update -qq && apt-get install -y -qq wget' > "$out/wget.log" 2>&1
fi
gx "$S" sh -c '. /etc/os-release; echo "$PRETTY_NAME"; dpkg-query -W | wc -l' | tee "$out/base.txt"
opts=(--yes --repo "$REPO" --keyring-url "$KURL" --keyring-sha256 "$ksum")
log "netinstall run 1"
tn=$(date +%s)
if gx "$S" /root/tlania-netinstall.sh "${opts[@]}" > "$out/run-1.txt" 2>&1; then
    ok "run 1 exits 0 in $(( $(date +%s) - tn ))s: $(grep 'done:' "$out/run-1.txt")"; timing "run-1 $(( $(date +%s) - tn ))s $(gx "$S" sh -c 'dpkg-query -W | wc -l') packages"
else
    bad "run 1 exits non-zero after $(( $(date +%s) - tn ))s"; tail -n 20 "$out/run-1.txt"
    gx "$S" tail -n 60 /var/log/tlania-netinstall.log; finish
fi
gx "$S" cat /var/log/tlania-netinstall.log > "$out/netinstall-1.log"
st=$(gx "$S" stat -c '%a %U' /var/log/tlania-netinstall.log)
[ "$st" = "600 root" ] && ok "log /var/log/tlania-netinstall.log 0600 root" || bad "log mode/owner: $st"
snap() { # NAME
    gx "$S" dpkg-query -W > "$out/dpkg-$1.txt"
    gx "$S" sh -c 'cd /etc/apt && find . -printf "%M %u %g %p\n" | sort; find . -type f -exec sha256sum {} + | sort -k2' > "$out/etcapt-$1.txt"
}
snap 1
log "netinstall run 2"
tn=$(date +%s)
gx "$S" /root/tlania-netinstall.sh "${opts[@]}" > "$out/run-2.txt" 2>&1; rc=$?
snap 2
[ $rc = 0 ] && ok "run 2 exits 0 in $(( $(date +%s) - tn ))s" || bad "run 2 exits $rc"; timing "run-2 $(( $(date +%s) - tn ))s"
grep -q 'already installed: checking every step again' "$out/run-2.txt" && ok "run 2 detects the installed system" || bad "run 2 did not say 'already installed'"
cmp -s "$out/dpkg-1.txt" "$out/dpkg-2.txt" && ok "dpkg-query -W identical after run 2 ($(wc -l < "$out/dpkg-1.txt") packages)" \
    || { bad "dpkg-query -W changed by run 2"; diff "$out/dpkg-1.txt" "$out/dpkg-2.txt" | head; }
cmp -s "$out/etcapt-1.txt" "$out/etcapt-2.txt" && ok "/etc/apt tree identical after run 2" \
    || { bad "/etc/apt changed by run 2"; diff "$out/etcapt-1.txt" "$out/etcapt-2.txt" | head; }
gx "$S" sh -c 'cat /etc/apt/sources.list.d/tlania-netinstall.sources; grep -E "^(Suites|Enabled):" /etc/apt/sources.list.d/tlania.sources' > "$out/sources.txt"
grep -q '^Signed-By: /usr/share/keyrings/tlania-archive-keyring.pgp$' "$out/sources.txt" && ! grep -q '^Enabled: yes' "$out/sources.txt" \
    && ok "tlania-netinstall.sources with Signed-By kept, official entries disabled" || bad "sources: $(xargs < "$out/sources.txt")"

# ------------------------------------------------------------------ 4. first boot, GUI
# tools of the GUI check (tests/deb/seam.sh gui), installed after the idempotency snapshots
gx "$S" sh -c 'DEBIAN_FRONTEND=noninteractive apt-get install -y curl sqlite3' > "$out/test-tools.log" 2>&1 || bad "curl/sqlite3 for the GUI check"
gx "$S" sh -c "umask 077; printf '%s=%s\n%s=%s\n' $FIRSTBOOT_KEY_DB NetinstRoot.2026 $FIRSTBOOT_KEY_ADMIN NetinstAdmin.2026 > $FIRSTBOOT_ANSWERS"
# a container has no tty1: the first boot console goes to the journal (test-only drop-in)
[ "$target" = docker ] || [ "$target" = lxc ] && gx "$S" sh -c "mkdir -p /etc/systemd/system/$FIRSTBOOT_UNIT.d && printf '[Service]\nStandardInput=null\nStandardOutput=journal\nStandardError=journal\nTTYReset=no\nTTYVHangup=no\n' > /etc/systemd/system/$FIRSTBOOT_UNIT.d/test-no-tty.conf"
log "restart (reboot) with the answers file"
reboot_target "$S" || { bad "restart"; finish; }
tf=$(date +%s); s=''
for _ in $(seq 1 360); do
    s=$(gx "$S" systemctl show -p ActiveState --value "$FIRSTBOOT_UNIT" 2> /dev/null)
    sys=$(gx "$S" systemctl is-system-running 2> /dev/null)
    case $s/$sys in active/running|active/degraded|inactive/running|inactive/degraded|failed/*) break ;; esac
    sleep 5
done
gx "$S" journalctl -b -u "$FIRSTBOOT_UNIT" --no-pager > "$out/firstboot.journal" 2>&1
r=$(gx "$S" systemctl show -p Result --value "$FIRSTBOOT_UNIT")
[ "$r" = success ] && [ "$s" != failed ] && { ok "first boot finished ($s, result $r) in $(( $(date +%s) - tf ))s"; timing "reboot+firstboot $(( $(date +%s) - tf ))s"; } || { bad "first boot: state $s result $r"; tail -n 30 "$out/firstboot.journal"; }
gx "$S" test -e "$FIRSTBOOT_ANSWERS" && bad "answers file still present" || ok "answers file consumed"
for m in $FIRSTBOOT_MARKERS; do gx "$S" test -e "$m" && bad "$m still present"; done
ok "first boot markers checked ($FIRSTBOOT_MARKERS)"
# shellcheck disable=SC2086  # "inet tlania" is two words
gx "$S" nft list table $FIREWALL_TABLE > /dev/null 2>&1 && ok "nft table $FIREWALL_TABLE loaded" || bad "no nft table $FIREWALL_TABLE"
gx "$S" env SEAM_OUT=/var/tmp/vt/out SEAM_ADMIN_PW=NetinstAdmin.2026 bash /t/seam.sh gui > "$out/gui.txt" 2>&1
grep -E '^(PASS|FAIL):' "$out/gui.txt" | while read -r l; do echo "  gui $l"; done | tee -a "$out/summary.txt"
grep -q 'tests: pass=[1-9][0-9]* fail=0' "$out/gui.txt" && ok "GUI: $(grep -c '^PASS' "$out/gui.txt") checks pass" || bad "GUI (see gui.txt)"
if [ "$target" != docker ]; then
    gx "$S" sh -c 'umask 077; printf %s NetinstAdmin.2026 > /root/.gc-pw'
    case $target in qemu|ssh) fw=uefi ;; *) fw='' ;; esac
    gx "$S" bash /t/guest-checks.sh /root/.gc-pw host $fw > "$out/guest-checks.txt" 2>&1
    gx "$S" rm -f /root/.gc-pw
    grep -E '^(FAIL|RESUMEN)' "$out/guest-checks.txt" | sed 's/^/  guest-checks /' | tee -a "$out/summary.txt"
    grep -q '^RESUMEN: PASS=[1-9][0-9]* FAIL=0$' "$out/guest-checks.txt" && ok "guest checks: $(grep '^RESUMEN' "$out/guest-checks.txt")" \
        || bad "guest checks: $(grep '^RESUMEN' "$out/guest-checks.txt" || echo 'no RESUMEN line')"
fi
finish
