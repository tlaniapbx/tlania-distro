#!/usr/bin/env bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# S-ISO spike (T13.3): remaster the official Debian 13 netinst into
# tlania-0.1.0-alpha.1-amd64.iso with a signed on-disc package pool (D34,
# D43). Prototype for Phase 17; the production builder lives there.
#
#   iso/deb13/build-remaster-iso.sh
#
# Steps (each logged to $LOGS/build.log):
#   1. verify the netinst checksum and its SHA512SUMS signature (Debian CD
#      key pinned from lab/build-preseed-iso.sh, taken from debian-keyring
#      inside the tools container);
#   2. build the frozen Debian closure from a PRISTINE debian:13 container
#      (apt-get --download-only of the packages the offline install needs);
#   3. build the two on-disc repositories (D43 Origins: Tlania and
#      Tlania-ISO-Debian) with dpkg-scanpackages + apt-ftparchive;
#   4. sign Release files on the HOST with the existing RSA-4096 key
#      (S-KEY: SHA-512, clearsign InRelease + detached Release.gpg; the
#      scratch GNUPGHOME with the imported signing subkey is deleted when
#      the script exits; no key material ever enters a container or argv);
#   5. embed preseed.cfg + iso-late.sh + lab-late.sh + the public keyring
#      into the installer initrd, replace grub.cfg (UEFI) and
#      isolinux.cfg (BIOS), regenerate md5sum.txt. The two signed pool
#      repositories ride as OPAQUE TAR FILES (/pool/*-pool.tar): d-i's
#      apt-cdrom (apt-setup postinst) walks the whole media, and signed
#      dists/ trees on it make `apt-cdrom add` exit 100 ("Signature
#      verification failed", observed 2026-11-21, logs/bios-install.attempt2);
#      late_command extracts the tars to /opt/tlania-iso/ instead;
#   6. assemble the ISO with xorriso -boot_image any replay (shim, GRUB
#      and kernel bytes untouched) with the D34 volume id;
#   7. extract Debian's OVMF firmware (incl. the MS-key varstore) for the
#      QEMU tests; write packages.tsv (closure note).
#
# Environment (defaults match the spike scratch):
#   SPIKE=$TLANIA_LAB/d13/iso-spike   scratch {dl,work,out,logs,vm}
#   KEYS=$TLANIA_LAB/keys/signing     passphrase.txt, subkey secret, pub
#   DOCKER="sudo -n docker"
set -euo pipefail

DISTRO=$(cd "$(dirname "$0")/../.." && pwd)
SPIKE=${SPIKE:-${TLANIA_LAB:?set TLANIA_LAB to the private lab directory}/d13/iso-spike}
KEYS=${KEYS:-${TLANIA_LAB:?set TLANIA_LAB to the private lab directory}/keys/signing}
DOCKER=${DOCKER:-sudo -n docker}
TOOLS_IMAGE=${TOOLS_IMAGE:-tlania/deb-build:13}
NETINST=${NETINST:-$SPIKE/dl/debian-13.8.0-amd64-netinst.iso}
HELLO_DEB=${HELLO_DEB:-${TLANIA_LAB:?set TLANIA_LAB to the private lab directory}/d13/key-spike/repo3/pool/main/t/tlania-hello/tlania-hello_5.0.0.1_all.deb}
ISO_OUT=${ISO_OUT:-$SPIKE/out/tlania-0.1.0-alpha.1-amd64.iso}
VOLID=TLANIA-0-1-ALPHA-AMD64
CD_KEY_FPR=DF9B9C49EAA9298432589D76DA87E80D6294BE9B
FINGERPRINT=A6D248297AB2E6CEE70A5C5E755FC7779BC99E1A

DL=$SPIKE/dl WORK=$SPIKE/work OUT=$SPIKE/out LOGS=$SPIKE/logs
mkdir -p "$OUT" "$LOGS" "$WORK"
exec > >(tee -a "$LOGS/build.log") 2>&1
log() { printf '\n[%s] %s\n' "$(date -u +%H:%M:%S)" "$*"; }
die() { printf 'ERROR: %s\n' "$*" >&2; exit 1; }

[ -r "$NETINST" ] || die "netinst not found: $NETINST"
[ -r "$KEYS/passphrase.txt" ] || die "missing $KEYS/passphrase.txt"
[ -r "$KEYS/tlania-signing-subkey-secret.asc" ] || die "missing signing subkey"
[ -r "$KEYS/RPM-GPG-KEY-Tlania.pub.asc" ] || die "missing public key"
[ -r "$HELLO_DEB" ] || die "missing tlania-hello deb: $HELLO_DEB"
for tool in gpg gpgv cpio gzip sha512sum md5sum isoinfo openssl; do
    command -v "$tool" >/dev/null || die "missing host tool: $tool"
done

POOLS=$WORK/pools          # closure download area (container A output)
REPO_T=$WORK/repo-tlania   # on-disc repo: Origin Tlania
REPO_D=$WORK/repo-debian   # on-disc repo: Origin Tlania-ISO-Debian
STAGE=$WORK/stage          # initrd staging
mkdir -p "$POOLS/debs"

##############################################################################
log "step 1: verify the netinst source image"
cd "$DL"
grep ' debian-13.8.0-amd64-netinst.iso$' SHA512SUMS | sha512sum -c -
# shellcheck disable=SC2016  # the script is expanded by the container's bash
$DOCKER run --rm -u 0:0 -e CD_KEY_FPR="$CD_KEY_FPR" -v "$DL":/dl:ro -v "$WORK":/w:rw "$TOOLS_IMAGE" bash -exc '
    apt-get update -qq && DEBIAN_FRONTEND=noninteractive apt-get install -y -qq --no-install-recommends debian-keyring gpgv >/dev/null
    gpg --batch --no-default-keyring --keyring /usr/share/keyrings/debian-role-keys.gpg --export "$CD_KEY_FPR" > /w/cd-key.gpg
    [ -s /w/cd-key.gpg ] || { echo "CD key not found"; exit 1; }
    cd /dl && gpgv --keyring /w/cd-key.gpg SHA512SUMS.sign SHA512SUMS
'

##############################################################################
log "step 2: frozen Debian closure from a pristine debian:13 container"
# --download-only downloads exactly what a minimal trixie needs for these
# packages; the drift against the netinst pool is reported in step 7.
# shellcheck disable=SC2016  # the script is expanded by the container's bash
$DOCKER run --rm -v "$POOLS":/p:rw debian:13 bash -exc '
    apt-get update -qq
    mkdir -p /p/debs/partial
    apt-get install --print-uris -y --no-install-recommends \
        openssh-server qemu-guest-agent gpgv > /p/resolved.uris || true
    apt-get install -y --no-install-recommends -o Dir::Cache::archives=/p/debs \
        openssh-server qemu-guest-agent gpgv
    dpkg-query -W -f="\${binary:Package}\t\${Version}\n" > /p/container-installed.tsv
'
grep -c \.deb "$POOLS/resolved.uris" | xargs -I{} echo "closure debs downloaded: {}"

##############################################################################
log "step 3: build the two on-disc repositories (indices)"
# The repo trees are (re)built inside the tools container: previous runs may
# have left root-owned files there, so the cleanup also runs as root; host
# ownership is restored at the end.
# shellcheck disable=SC2016  # the script is expanded by the container's bash
$DOCKER run --rm -u 0:0 -e HUID="$(id -u)" -e HGID="$(id -g)" \
    -v "$POOLS":/p:ro -v "$REPO_T":/t:rw -v "$REPO_D":/d:rw \
    -v "$HELLO_DEB":/hello.deb:ro \
    -v "$WORK":/w:rw "$TOOLS_IMAGE" bash -exc '
    apt-get update -qq && DEBIAN_FRONTEND=noninteractive apt-get install -y -qq --no-install-recommends apt-utils mtools >/dev/null

    rm -rf /t/pool /t/dists /d/pool /d/dists
    mkdir -p /t/pool/main/t/tlania-hello /t/dists/tlania-13/main/binary-amd64
    mkdir -p /d/pool/main /d/dists/trixie-13.8.0/main/binary-amd64
    cp /hello.deb /t/pool/main/t/tlania-hello/tlania-hello_5.0.0.1_all.deb

    # lettered pool/ layout for the closure (Debian mirror convention)
    cd /p/debs
    for f in *.deb; do
        [ -e "$f" ] || continue
        n=$(dpkg-deb -f "$f" Package)
        mkdir -p "/d/pool/main/${n:0:1}/$n"
        cp "$f" "/d/pool/main/${n:0:1}/$n/"
    done

    make_repo() { # $1=base $2=origin $3=suite $4=description
        cd "$1"
        dpkg-scanpackages --arch amd64 -m pool/ > "dists/$3/main/binary-amd64/Packages"
        gzip -9n -c "dists/$3/main/binary-amd64/Packages" > "dists/$3/main/binary-amd64/Packages.gz"
        apt-ftparchive \
            -o APT::FTPArchive::Release::Origin="$2" \
            -o APT::FTPArchive::Release::Label="$2" \
            -o APT::FTPArchive::Release::Suite="$3" \
            -o APT::FTPArchive::Release::Codename="$3" \
            -o APT::FTPArchive::Release::Architectures=amd64 \
            -o APT::FTPArchive::Release::Components=main \
            -o APT::FTPArchive::Release::Description="$4" \
            release "dists/$3" > "dists/$3/Release.new"
        mv "dists/$3/Release.new" "dists/$3/Release"
    }
    make_repo /t Tlania tlania-13 "Tlania packages on the offline install ISO (S-ISO spike)"
    make_repo /d Tlania-ISO-Debian trixie-13.8.0 "Frozen Debian 13.8.0 closure for the Tlania offline install ISO (S-ISO spike)"
    chown -R "$HUID:$HGID" /t /d

    # (the efi.img inspection moved to step 6: /w/tree did not exist yet)
'

##############################################################################
log "step 4: sign both Release files on the host (S-KEY method)"
GNUPGHOME=$WORK/gnupg
[ ! -e "$GNUPGHOME" ] || die "$GNUPGHOME already exists (refusing to reuse a keybox)"
cleanup_gnupg() {
    gpgconf --homedir "$GNUPGHOME" --kill gpg-agent 2>/dev/null || true
    rm -rf -- "$GNUPGHOME"
}
trap cleanup_gnupg EXIT
install -d -m 700 "$GNUPGHOME"
gpg --homedir "$GNUPGHOME" --batch --import "$KEYS/tlania-signing-subkey-secret.asc" 2>&1 | tail -2
sign_repo() { # $1 = repo base, $2 = suite
    local d="$1/dists/$2"
    gpg --homedir "$GNUPGHOME" --batch --pinentry-mode loopback \
        --passphrase-file "$KEYS/passphrase.txt" --digest-algo SHA512 \
        --clearsign -o "$d/InRelease" "$d/Release"
    gpg --homedir "$GNUPGHOME" --batch --pinentry-mode loopback \
        --passphrase-file "$KEYS/passphrase.txt" --digest-algo SHA512 \
        --armor --detach-sign -o "$d/Release.gpg" "$d/Release"
    # self-check before anything is shipped
    gpg --homedir "$GNUPGHOME" --verify "$d/InRelease" >/dev/null 2>&1
    gpg --homedir "$GNUPGHOME" --verify "$d/Release.gpg" "$d/Release" >/dev/null 2>&1
}
sign_repo "$REPO_T" tlania-13
sign_repo "$REPO_D" trixie-13.8.0
gpg --homedir "$GNUPGHOME" --export "$FINGERPRINT" > "$WORK/tlania-archive-keyring.gpg"
[ -s "$WORK/tlania-archive-keyring.gpg" ] || die "public keyring export failed"
gpg --homedir "$GNUPGHOME" --armor --export "$FINGERPRINT" > "$OUT/tlania-archive-keyring.asc"

##############################################################################
log "step 5: initrd staging + tree modifications"
# random one-shot root password: hash only, value never stored anywhere
# (head first so no writer gets SIGPIPE under pipefail)
ROOTPW_HASH=$(openssl passwd -6 "$(head -c 24 /dev/urandom | base64 | tr -d '=+/')")

rm -rf "$STAGE"; mkdir -p "$STAGE"
sed "s|@ROOT_PASSWORD_HASH@|$ROOTPW_HASH|" "$DISTRO/iso/deb13/preseed.cfg" > "$STAGE/preseed.cfg"
grep -q '@ROOT_PASSWORD_HASH@' "$STAGE/preseed.cfg" && die "placeholder left in preseed.cfg"
cp "$DISTRO/iso/deb13/iso-late.sh" "$STAGE/iso-late.sh"
cp "$DISTRO/lab/preseed/lab-late.sh" "$STAGE/lab-late.sh"
cp "$WORK/tlania-archive-keyring.gpg" "$STAGE/tlania-archive-keyring.gpg"

cp "$WORK/initrd.gz" "$WORK/initrd-tlania.gz" 2>/dev/null || \
    isoinfo -R -x /install.amd/initrd.gz -i "$NETINST" > "$WORK/initrd-tlania.gz"
chmod u+w "$WORK/initrd-tlania.gz"
(cd "$STAGE" && find . -type f | cpio --quiet -o -H newc -R 0:0 | gzip -9) >> "$WORK/initrd-tlania.gz"

if [ ! -f "$WORK/tree/.disk/info" ]; then
    log "step 5b: extract the netinst tree (first run only)"
    mkdir -p "$WORK/tree"
    $DOCKER run --rm -u "$(id -u):$(id -g)" -v "$NETINST":/src.iso:ro -v "$WORK/tree":/tree:rw \
        "$TOOLS_IMAGE" xorriso -osirrox on -indev /src.iso -extract / /tree
fi
chmod -R u+w "$WORK/tree"
cp "$WORK/initrd-tlania.gz" "$WORK/tree/install.amd/initrd.gz"
cp "$DISTRO/iso/deb13/grub.cfg" "$WORK/tree/boot/grub/grub.cfg"
cp "$DISTRO/iso/deb13/isolinux.cfg" "$WORK/tree/isolinux/isolinux.cfg"
rm -rf "$WORK/tree/pool/tlania" "$WORK/tree/pool/debian" \
    "$WORK/tree/pool/tlania-pool.tar" "$WORK/tree/pool/debian-pool.tar"
tar -C "$REPO_T" -cf "$WORK/tree/pool/tlania-pool.tar" .
tar -C "$REPO_D" -cf "$WORK/tree/pool/debian-pool.tar" .
cp "$WORK/tlania-archive-keyring.gpg" "$WORK/tree/pool/tlania-archive-keyring.gpg"
# md5sum.txt regeneration (cdrom integrity check stays usable); keep the
# original "hash  ./path" format
head -1 "$WORK/tree/md5sum.txt" | grep -q '  \./' && FMT=./ || FMT=
(cd "$WORK/tree" && find . -type f ! -name md5sum.txt -printf '%P\0' | sort -z |
    xargs -0 md5sum | sed "s|^\\([0-9a-f]*\\)  |\\1  $FMT|" > md5sum.txt.new &&
    mv md5sum.txt.new md5sum.txt)

##############################################################################
log "step 6: assemble $ISO_OUT (xorriso replay, volid $VOLID)"
rm -f "$ISO_OUT"
$DOCKER run --rm -u 0:0 \
    -v "$NETINST":/src.iso:ro -v "$WORK":/w:rw -v "$OUT":/out:rw \
    -v "$DISTRO/iso/deb13":/cfg:ro "$TOOLS_IMAGE" bash -exc '
    apt-get update -qq && DEBIAN_FRONTEND=noninteractive apt-get install -y -qq --no-install-recommends mtools >/dev/null
    xorriso -indev /src.iso -outdev /out/tlania-0.1.0-alpha.1-amd64.iso \
        -volid TLANIA-0-1-ALPHA-AMD64 \
        -boot_image any replay \
        -map /w/tree/install.amd/initrd.gz /install.amd/initrd.gz \
        -map /cfg/grub.cfg /boot/grub/grub.cfg \
        -map /cfg/isolinux.cfg /isolinux/isolinux.cfg \
        -map /w/tree/md5sum.txt /md5sum.txt \
        -map /w/tree/pool/tlania-pool.tar /pool/tlania-pool.tar \
        -map /w/tree/pool/debian-pool.tar /pool/debian-pool.tar \
        -map /w/tlania-archive-keyring.gpg /pool/tlania-archive-keyring.gpg
    echo "--- efi.img contents (confirm media found by /.disk/id, not volid) ---"
    mdir -i /w/tree/boot/grub/efi.img ::/
    mtype -i /w/tree/boot/grub/efi.img ::/efi/boot/grub.cfg 2>/dev/null || echo "(no grub.cfg inside efi.img)"

    echo "--- output media check ---"
    xorriso -indev /out/tlania-0.1.0-alpha.1-amd64.iso -report_el_torito as_text | sed -n "1,40p"
'
# boot-chain byte comparison runs on the host (isoinfo lives there)
echo "--- boot chain bytes identical to the source ISO ---"
for f in /install.amd/vmlinuz /boot/grub/efi.img /EFI/boot/bootx64.efi /EFI/boot/grubx64.efi; do
    a=$(isoinfo -R -x "$f" -i "$NETINST" | md5sum | cut -d' ' -f1)
    b=$(isoinfo -R -x "$f" -i "$ISO_OUT" | md5sum | cut -d' ' -f1)
    if [ "$a" = "$b" ]; then s=IDENTICAL; else s=CHANGED; fi
    echo "$f $s"
done
sha512sum "$ISO_OUT" > "$ISO_OUT.sha512"
isoinfo -d -i "$ISO_OUT" | grep -i 'volume id'

##############################################################################
log "step 7: OVMF firmware for the QEMU tests + packages.tsv closure note"
mkdir -p "$WORK/ovmf"
$DOCKER run --rm -u 0:0 -v "$WORK":/w:rw "$TOOLS_IMAGE" bash -exc '
    rm -rf /tmp/ov && mkdir /tmp/ov && cd /tmp/ov
    if ! cp /w/ovmf-check/ovmf_*.deb . 2>/dev/null; then
        apt-get update -qq && apt-get download -qq ovmf
    fi
    dpkg-deb -x ovmf_*.deb ex
    cp ex/usr/share/OVMF/OVMF_CODE_4M.fd ex/usr/share/OVMF/OVMF_CODE_4M.secboot.fd \
       ex/usr/share/OVMF/OVMF_VARS_4M.fd ex/usr/share/OVMF/OVMF_VARS_4M.ms.fd /w/ovmf/
    ls -la /w/ovmf/
'
# packages.tsv: every pool package+version, marked whether the netinst
# already ships it (overlap is harmless duplication for safety)
isoinfo -R -x /dists/trixie/main/binary-amd64/Packages.gz -i "$NETINST" | gzip -dc |
    awk '/^Package:/{print $2}' | sort -u > "$WORK/netinst-names.txt"
{
    echo "# S-ISO closure note: packages on tlania-0.1.0-alpha.1-amd64.iso"
    echo "# source netinst: $NETINST"
    echo "# columns: package<TAB>version<TAB>repo<TAB>on-netinst"
    awk -v repo=tlania '/^Package:/{p=$2} /^Version:/{print p"\t"$2"\t"repo}' \
        "$REPO_T/dists/tlania-13/main/binary-amd64/Packages"
    awk -v repo=iso-debian '/^Package:/{p=$2} /^Version:/{print p"\t"$2"\t"repo}' \
        "$REPO_D/dists/trixie-13.8.0/main/binary-amd64/Packages"
} | while IFS=$'\t' read -r pkg ver repo _; do
      case $pkg in ''|'#'*) continue ;; esac
      if grep -qx "$pkg" "$WORK/netinst-names.txt"; then on=yes; else on=no; fi
      printf '%s\t%s\t%s\t%s\n' "$pkg" "$ver" "$repo" "$on"
    done > "$OUT/packages.tsv"
echo "packages.tsv: $(grep -vc '^#' "$OUT/packages.tsv") entries"
log "DONE: $ISO_OUT"
