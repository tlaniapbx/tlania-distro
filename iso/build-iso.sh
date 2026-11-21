#!/bin/bash
# build-iso.sh: builds the offline installer ISO of Tlania 0.1.0 alpha (T9.4).
#
#   iso/build-iso.sh --rpms DIR --out DIR --keys DIR [options]
#
#   --rpms DIR           Tlania-built binary RPMs (iso/fetch-rpms.sh OUTDIR/rpms)
#   --inputs FILE        inputs.tsv of fetch-rpms.sh (CI run/commit per RPM; copied to the output)
#   --out DIR            output directory (ISO, SHA256SUMS, SHA256SUMS.asc, packages.tsv, logs)
#   --keys DIR           Tlania signing subkey: tlania-signing-subkey-secret.asc + passphrase.txt
#   --boot-iso FILE      AlmaLinux 10.3 x86_64 boot ISO   (default $LAB/iso-proto/src/...)
#   --checksum FILE      AlmaLinux CHECKSUM (clearsigned) (default next to the boot ISO)
#   --almalinux-key FILE RPM-GPG-KEY-AlmaLinux-10         (default next to the boot ISO)
#   --tlania-key FILE    public release key (default ../tlania-release/src/RPM-GPG-KEY-Tlania)
#   --cache DIR          persistent dnf metadata cache (the packages are downloaded every time)
#   --brand-artwork DIR  also replace the installer artwork with DIR (off by default, D2/U2)
#
# On the host it re-runs itself as root in a privileged tlania/isobuild:alma10 container
# (iso/Containerfile, built when missing; DOCKER="sudo docker" if docker needs sudo), with every
# path mounted at the same place. In the container:
#  1. boot ISO: CHECKSUM signature by the pinned AlmaLinux key, then its SHA-256;
#  2. Tlania RPMs: copied and signed with the Tlania subkey (throwaway GNUPGHOME, shredded);
#  3. closure: dnf --downloadonly into an empty --installroot of @minimal-environment, tlania,
#     the installer's own packages (lists/installer-packages.list) and lists/pinned-packages.list;
#  4. every RPM's signature checked against its vendor key (AlmaLinux, EPEL, Tlania; nothing
#     else is accepted: no Remi, no unsigned RPM), PHP 8.3 builds excluded;
#  5. createrepo_c with the AlmaLinux BaseOS comps + comps/comps-tlania.xml;
#  6. mkksiso: kickstart iso/tlania.ks, media repo at <ISO>/tlania, updates image (.buildstamp
#     Product=Tlania, profile tlania), volume TLANIA-0-1-ALPHA-X86_64, boot menu titles, implantisomd5;
#  7. SHA256SUMS + detached SHA256SUMS.asc, packages.tsv (name, origin), boot menus extracted.
# Secret material never leaves the throwaway GNUPGHOME; nothing is written into the repository.
set -euo pipefail
self=$(readlink -f "$0")
here=$(dirname "$self")
distro=$(dirname "$here")
lab=${TLANIA_LAB:-/home/desarrollo/tlania-lab}

# pinned keys: AlmaLinux OS 10 (CHECKSUM and RPMs), EPEL 10, Tlania primary
ALMA_FPR=EE6DB7B98F5BF5EDD9DA0DE5DEE5C11CC2A1E572
TLANIA_FPR=A6D248297AB2E6CEE70A5C5E755FC7779BC99E1A
TLANIA_SUBKEY=F612214267D887A14FCB03FA8FB57350DD0CF4F7
VOLID=TLANIA-0-1-ALPHA-X86_64
ISO_NAME=tlania-0.1.0-alpha.1-x86_64.iso
IMAGE=${ISOBUILD_IMAGE:-tlania/isobuild:alma10}

rpms='' inputs='' out='' keys='' artwork='' cache=''
boot_iso=$lab/iso-proto/src/AlmaLinux-10.3-x86_64-boot.iso
checksum='' alma_key='' tlania_key=$(dirname "$distro")/tlania-release/src/RPM-GPG-KEY-Tlania
while [ $# -gt 0 ]; do
    case $1 in
        --rpms) rpms=$2 ;; --inputs) inputs=$2 ;; --out) out=$2 ;; --keys) keys=$2 ;;
        --boot-iso) boot_iso=$2 ;; --checksum) checksum=$2 ;; --almalinux-key) alma_key=$2 ;;
        --tlania-key) tlania_key=$2 ;; --brand-artwork) artwork=$2 ;; --cache) cache=$2 ;;
        -h|--help) sed -n '2,/^set -euo/p' "$self" | sed '$d; s/^# \{0,1\}//'; exit 0 ;;
        *) echo "build-iso: unknown option $1" >&2; exit 2 ;;
    esac
    shift 2
done
if [ -z "$rpms" ] || [ -z "$out" ] || [ -z "$keys" ]; then
    echo "build-iso: --rpms, --out and --keys are required" >&2; exit 2
fi
checksum=${checksum:-$(dirname "$boot_iso")/CHECKSUM}
alma_key=${alma_key:-$(dirname "$boot_iso")/RPM-GPG-KEY-AlmaLinux-10}

if [ "${TLANIA_IN_CONTAINER:-0}" != 1 ]; then
    D=${DOCKER:-docker}
    $D image inspect "$IMAGE" >/dev/null 2>&1 || $D build -t "$IMAGE" -f "$here/Containerfile" "$here"
    mkdir -p "$out"
    abs() { readlink -f "$1"; }
    vols=(-v "$distro:$distro:ro" -v "$(abs "$out"):$(abs "$out")")
    for p in "$rpms" "$keys" "$(dirname "$boot_iso")" "$(dirname "$checksum")" "$(dirname "$alma_key")" \
             "$(dirname "$tlania_key")" ${inputs:+"$(dirname "$inputs")"} ${artwork:+"$artwork"}; do
        vols+=(-v "$(abs "$p"):$(abs "$p"):ro")
    done
    args=(--rpms "$(abs "$rpms")" --out "$(abs "$out")" --keys "$(abs "$keys")" --boot-iso "$(abs "$boot_iso")"
          --checksum "$(abs "$checksum")" --almalinux-key "$(abs "$alma_key")" --tlania-key "$(abs "$tlania_key")")
    [ -n "$inputs" ] && args+=(--inputs "$(abs "$inputs")")
    [ -n "$artwork" ] && args+=(--brand-artwork "$(abs "$artwork")")
    if [ -n "$cache" ]; then mkdir -p "$cache"; vols+=(-v "$(abs "$cache"):/var/cache/dnf"); fi
    exec $D run --rm --privileged -e TLANIA_IN_CONTAINER=1 -e HOST_UID="$(id -u)" -e HOST_GID="$(id -g)" "${vols[@]}" "$IMAGE" "$self" "${args[@]}"
fi

# ---------------------------------------------------------------- in the container, as root
start=$(date +%s)
step() { echo "== [$(( $(date +%s) - start ))s] $*"; }
die() { echo "build-iso: $*" >&2; exit 1; }
work=$(mktemp -d /var/tmp/tlania-iso.XXXXXX)
gnupg=$(mktemp -d /tmp/tlania-gnupg.XXXXXX)
cleanup() {
    find "$gnupg" -type f -exec shred -u {} + 2>/dev/null; rm -rf "$gnupg"
    rm -rf "$work"
    [ -n "${HOST_UID:-}" ] && chown -R "$HOST_UID:${HOST_GID:-$HOST_UID}" "$out" 2>/dev/null
    return 0
}
trap cleanup EXIT
mkdir -p "$out"
rm -f "$out/$ISO_NAME" "$out"/SHA256SUMS*

# key_fpr FILE: fingerprints of the primary keys in an armored key file
key_fpr() { gpg --homedir "$work/fpr" --batch --with-colons --import-options show-only --import "$1" 2>/dev/null | awk -F: '$1=="fpr"{print $10; exit}'; }
mkdir -m 700 "$work/fpr"

step "1. boot ISO $(basename "$boot_iso")"
[ "$(key_fpr "$alma_key")" = "$ALMA_FPR" ] || die "$alma_key is not the pinned AlmaLinux key $ALMA_FPR"
mkdir -m 700 "$work/alma-gpg"
gpg --homedir "$work/alma-gpg" --batch -q --import "$alma_key"
# --decrypt prints only the signed text, so a line appended outside the signature is ignored
gpg --homedir "$work/alma-gpg" --batch --status-fd 3 --decrypt "$checksum" 3> "$work/checksum.status" > "$work/CHECKSUM.signed" 2>/dev/null \
    || die "bad signature on $checksum"
grep -q "^\[GNUPG:\] VALIDSIG .* $ALMA_FPR\$" "$work/checksum.status" || die "$checksum is not signed by $ALMA_FPR"
want=$(sed -n "s/^SHA256 (\(.*\)) = \([0-9a-f]\{64\}\)\$/\1 \2/p" "$work/CHECKSUM.signed" | awk -v n="$(basename "$boot_iso")" '$1==n{print $2}')
[ -n "$want" ] || die "$(basename "$boot_iso") not listed in $checksum"
have=$(sha256sum "$boot_iso" | cut -d' ' -f1)
[ "$have" = "$want" ] || die "sha256 of $boot_iso is $have, CHECKSUM says $want"
echo "boot ISO sha256 $have = signed CHECKSUM (key $ALMA_FPR)"

step "2. sign the Tlania RPMs with subkey $TLANIA_SUBKEY"
[ "$(key_fpr "$tlania_key")" = "$TLANIA_FPR" ] || die "$tlania_key is not the pinned Tlania key $TLANIA_FPR"
ls "$rpms"/*.rpm >/dev/null 2>&1 || die "no RPMs in $rpms"
mkdir -p "$work/tlania"
cp -p "$rpms"/*.rpm "$work/tlania/"
chmod 700 "$gnupg"
printf 'digest-algo SHA512\npersonal-digest-preferences SHA512\ncert-digest-algo SHA512\n' > "$gnupg/gpg.conf"
GNUPGHOME=$gnupg gpg --batch -q --import "$keys/tlania-signing-subkey-secret.asc"
rpmsign --define "_gpg_name $TLANIA_SUBKEY!" --define "_gpg_path $gnupg" \
    --define "_gpg_sign_cmd_extra_args --batch --pinentry-mode loopback --passphrase-file $keys/passphrase.txt" \
    --addsign "$work/tlania"/*.rpm > "$work/rpmsign.log" 2>&1 \
    || { tail -5 "$work/rpmsign.log"; die "rpmsign failed"; }
echo "signed $(find "$work/tlania" -name '*.rpm' | wc -l) RPMs"

# rpm databases with exactly one vendor key each, for the signature checks
for v in almalinux epel tlania; do mkdir -p "$work/db-$v"; done
rpmkeys --dbpath "$work/db-almalinux" --import "$alma_key"
rpmkeys --dbpath "$work/db-epel" --import /etc/pki/rpm-gpg/RPM-GPG-KEY-EPEL-10
rpmkeys --dbpath "$work/db-tlania" --import "$tlania_key"
sig_ok() { rpmkeys --dbpath "$work/db-$1" --checksig "$2" 2>&1 | grep -q ': digests signatures OK$'; }
for f in "$work/tlania"/*.rpm; do sig_ok tlania "$f" || die "Tlania signature not valid: $(basename "$f")"; done
createrepo_c -q "$work/tlania"

step "3. dependency closure (empty installroot, AlmaLinux 10 + EPEL 10 + Tlania)"
media=$work/media/tlania
mkdir -p "$media/Packages"
dnf -q -y --repo=baseos makecache >/dev/null
lst() { grep -vE '^\s*(#|$)' "$1"; }
mapfile -t pkgs < <(echo @minimal-environment; echo tlania; lst "$here/lists/installer-packages.list"; lst "$here/lists/pinned-packages.list")
root=$(mktemp -d "$work/root.XXXXXX")
dnf -y -q --installroot="$root" --releasever=10 --setopt=reposdir=/etc/yum.repos.d \
    --setopt=cachedir=/var/cache/dnf --repofrompath="tlania-media,file://$work/tlania" \
    --setopt=tlania-media.gpgcheck=0 --nogpgcheck --setopt=install_weak_deps=True \
    --setopt='excludepkgs=php*-8.3.*' --disablerepo='*-source' --disablerepo='*-debuginfo' \
    install --downloadonly --destdir="$media/Packages" "${pkgs[@]}" > "$work/closure.log" 2>&1 \
    || { tail -20 "$work/closure.log"; die "closure failed"; }
rm -rf "$root"
n=$(find "$media/Packages" -name '*.rpm' | wc -l)
compgen -G "$media/Packages/almalinux-release-10.3-*" >/dev/null || die "closure is not AlmaLinux 10.3: $(cd "$media/Packages" && echo almalinux-release-*)"
echo "closure: $n RPMs, $(du -sh "$media/Packages" | cut -f1)"

step "4. signature of every RPM against its vendor key"
printf 'package\torigin\n' > "$out/packages.tsv"
bad=0
declare -A count=()
for f in "$media/Packages"/*.rpm; do
    b=$(basename "$f")
    if [ -f "$work/tlania/$b" ]; then
        o=tlania; [ "$(sha256sum < "$f")" = "$(sha256sum < "$work/tlania/$b")" ] || o=
        [ -n "$o" ] && sig_ok tlania "$f" || o=
    elif sig_ok almalinux "$f"; then o=almalinux
    elif sig_ok epel "$f"; then o=epel
    else o=; fi
    if [ -z "$o" ]; then echo "REJECTED (no valid vendor signature): $b"; bad=1; continue; fi
    count[$o]=$(( ${count[$o]:-0} + 1 ))
    printf '%s\t%s\n' "${b%.rpm}" "$o" >> "$out/packages.tsv"
done
[ $bad = 0 ] || die "RPMs without a valid vendor signature in the closure"
# every Tlania RPM must be on the media, even if nothing pulls it in
for f in "$work/tlania"/*.rpm; do
    b=$(basename "$f")
    [ -f "$media/Packages/$b" ] && continue
    cp -p "$f" "$media/Packages/"
    count[tlania]=$(( ${count[tlania]:-0} + 1 ))
    printf '%s\t%s\n' "${b%.rpm}" tlania >> "$out/packages.tsv"
done
if find "$media/Packages" -name 'php*-8.3.*' | grep .; then die "PHP 8.3 builds in the closure"; fi
if find "$media/Packages" \( -name 'remi-*' -o -name '*.remi.*' \) | grep .; then die "Remi RPMs in the closure"; fi
echo "signatures OK: almalinux=${count[almalinux]:-0} epel=${count[epel]:-0} tlania=${count[tlania]:-0}"

step "5. repository metadata with comps"
base_comps=$(find /var/cache/dnf -path '*/baseos-*/repodata/*comps*.xml*' | sort | head -1)
[ -n "$base_comps" ] || die "BaseOS comps not found in the dnf cache"
case $base_comps in *.gz) zcat "$base_comps" > "$work/base-comps.xml" ;; *.xz) xzcat "$base_comps" > "$work/base-comps.xml" ;; *) cp "$base_comps" "$work/base-comps.xml" ;; esac
python3 - "$work/base-comps.xml" "$distro/comps/comps-tlania.xml" "$media/comps.xml" <<'PY'
import sys, xml.etree.ElementTree as ET
base, extra, dest = sys.argv[1:]
tree = ET.parse(base); root = tree.getroot()
ids = {g.findtext("id") for g in root.findall("group")}
for g in ET.parse(extra).getroot().findall("group"):
    if g.findtext("id") in ids:
        sys.exit("group %s already in the base comps" % g.findtext("id"))
    root.append(g)
tree.write(dest, encoding="UTF-8", xml_declaration=True)
PY
createrepo_c -q -g "$media/comps.xml" "$media"
rm -f "$media/comps.xml"

step "6. ISO root files, updates image, kickstart, mkksiso"
extras=$work/extras; mkdir -p "$extras"
cp "$distro/LICENSE" "$distro/NOTICE" "$extras/"
cp "$out/packages.tsv" "$extras/packages.tsv"
{
    echo "# Sources of the software on this ISO"
    echo
    echo "Tlania 0.1.0 alpha (x86_64): prueba de concepto, no apta para producción. Volume $VOLID, built $(date -u +%Y-%m-%d)."
    echo "Package list with origins: packages.tsv on this ISO."
    echo
    echo "| Origin | Packages | Source code |"
    echo "|---|---|---|"
    echo "| AlmaLinux OS 10.3 | ${count[almalinux]:-0} | https://vault.almalinux.org/10.3/BaseOS/Source/ , https://vault.almalinux.org/10.3/AppStream/Source/ , https://vault.almalinux.org/10.3/CRB/Source/ , https://git.almalinux.org/rpms/ |"
    echo "| EPEL 10 | ${count[epel]:-0} | https://dl.fedoraproject.org/pub/epel/10/Everything/source/tree/ (older builds: https://archives.fedoraproject.org/pub/archive/epel/ ), https://src.fedoraproject.org/rpms/ (branch epel10) |"
    echo "| Tlania | ${count[tlania]:-0} | https://tlaniapbx.github.io/tlania-repo/el10/SRPMS/ , https://github.com/tlaniapbx/ (repositories tlania-*) |"
    echo
    echo "Tlania se distribuye con paquetes de AlmaLinux OS 10; Tlania no es AlmaLinux OS ni está"
    echo "respaldada por la AlmaLinux OS Foundation. The written offer for the source code of the"
    echo "GPL-licensed binaries on this ISO is in the release notes (T8.6)."
} > "$extras/SOURCES.md"
upd=$work/updates; mkdir -p "$upd"
cp -a "$here/installer/updates/." "$upd/"
[ -n "$artwork" ] && cp -a "$artwork/." "$upd/"
lorax_v=$(rpm -q --qf '%{VERSION}-%{RELEASE}' lorax)
sed -i "s/@UUID@/$(date -u +%Y%m%d%H%M).x86_64/; s/@LORAX@/$lorax_v/" "$upd/.buildstamp"
(cd "$upd" && find . | LC_ALL=C sort | cpio --quiet -o -H newc | gzip -9) > "$work/updates.img"
ksvalidator -v RHEL10 "$here/tlania.ks"
cp "$here/tlania.ks" "$work/tlania.ks"
# mkefiboot (inside mkksiso) needs loop device nodes; a privileged container only sees those
# present when it started.
for i in 0 1 2 3 4 5 6 7; do [ -e /dev/loop$i ] || mknod /dev/loop$i b 7 $i; done
# Boot menu (both grub.cfg, BIOS and UEFI; mkksiso replaces per line, in this order):
#   1 Install Tlania 0.1.0 alpha               (text, default)
#   2 Install Tlania 0.1.0 alpha (graphical)   (was "Test this media", rd.live.check -> inst.graphical)
#   3 Test this media & install Tlania 0.1.0 alpha (was the FIPS entry: FIPS is of no use for a PBX
#     whose SIP digest authentication is MD5)
#   Troubleshooting: basic graphics mode, Rescue a Tlania system
mkksiso --ks "$work/tlania.ks" -a "$media" -a "$extras/LICENSE" -a "$extras/NOTICE" \
    -a "$extras/SOURCES.md" -a "$extras/packages.tsv" -u "$work/updates.img" -V "$VOLID" \
    -c "inst.profile=tlania" \
    -R "Test this media & install AlmaLinux 10.3" "Install Tlania 0.1.0 alpha (graphical)" \
    -R "Install AlmaLinux 10.3 in FIPS mode" "Test this media & install Tlania 0.1.0 alpha" \
    -R "Rescue an AlmaLinux system" "Rescue a Tlania system" \
    -R "AlmaLinux 10.3" "Tlania 0.1.0 alpha" \
    -R "rd.live.check quiet" "inst.graphical quiet" \
    -R "quiet fips=1" "rd.live.check inst.text quiet" \
    -R "-dvd quiet" "-dvd inst.text quiet" \
    -R "inst.rescue quiet" "inst.rescue inst.text quiet" \
    -R 'set default="1"' 'set default="0"' \
    "$boot_iso" "$work/$ISO_NAME"

step "7. checks and checksums"
for f in /EFI/BOOT/grub.cfg /boot/grub2/grub.cfg; do
    n=$(echo "$f" | tr / _ | sed 's/^_//')
    xorriso -osirrox on -indev "$work/$ISO_NAME" -extract "$f" "$out/menu-$n" 2>/dev/null
    grep -E "menuentry|linux" "$out/menu-$n" | grep -q AlmaLinux && die "AlmaLinux title left in $f"
    [ "$(grep -c "inst.ks=hd:LABEL=$VOLID:/tlania.ks" "$out/menu-$n")" -ge 5 ] || die "inst.ks missing in $f"
    grep -q "menuentry 'Install Tlania 0.1.0 alpha (graphical)'" "$out/menu-$n" || die "graphical entry missing in $f"
    awk "/^menuentry 'Install Tlania 0.1.0 alpha' /{getline; print}" "$out/menu-$n" | grep -q 'inst.text' || die "default entry is not text mode in $f"
done
checkisomd5 --verbose "$work/$ISO_NAME" > "$work/checkisomd5.log" 2>&1 || die "checkisomd5 failed"
tr '\r' '\n' < "$work/checkisomd5.log" | grep -E 'result is'

mv "$work/$ISO_NAME" "$out/$ISO_NAME"
[ -n "$inputs" ] && cp "$inputs" "$out/inputs.tsv"
(cd "$out" && sha256sum "$ISO_NAME" > SHA256SUMS)
GNUPGHOME=$gnupg gpg --batch -q --pinentry-mode loopback --passphrase-file "$keys/passphrase.txt" \
    -u "$TLANIA_SUBKEY!" --armor --detach-sign -o "$out/SHA256SUMS.asc" "$out/SHA256SUMS"
mkdir -m 700 "$work/verify-gpg"
gpg --homedir "$work/verify-gpg" --batch -q --import "$tlania_key"
gpg --homedir "$work/verify-gpg" --batch --status-fd 1 --verify "$out/SHA256SUMS.asc" "$out/SHA256SUMS" 2>/dev/null \
    | grep -q "VALIDSIG $TLANIA_SUBKEY .* $TLANIA_FPR\$" || die "SHA256SUMS.asc does not verify with $tlania_key"
size=$(stat -c %s "$out/$ISO_NAME")
echo "ISO $out/$ISO_NAME: $size bytes ($(awk -v s="$size" 'BEGIN{printf "%.2f", s/1073741824}') GiB)$([ "$size" -gt 2147483648 ] && echo ' > 2 GiB: needs the U6 host')"
cat "$out/SHA256SUMS"
step "done"
