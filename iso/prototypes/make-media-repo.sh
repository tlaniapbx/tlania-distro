#!/bin/bash
# PROTOTYPE (T9.1/T9.3): builds an offline media repository for the installer ISO.
# Runs as root in an almalinux:10 container with EPEL and CRB enabled, e.g.
#   docker run --rm --privileged -v LAB:/work -v DISTRO:/distro:ro almalinux:10 \
#       bash /distro/iso/prototypes/make-media-repo.sh /work/rpms/all /work/media/tlania
#
#   $1  directory with the Tlania-built RPMs (components, tlania-release, tlania-asterisk)
#   $2  output repository directory (created; becomes <ISO root>/tlania)
#   PKGSETS  space separated package sets whose dependency closures are merged into the repo
#            (default "php84 meta"): php84 = @minimal-environment + tlania + php8.4-* by name,
#            meta = @minimal-environment + tlania only (lets the solver pick the PHP provider)
#
# Each closure is resolved by a downloadonly install into a fresh, empty --installroot, so the
# (dnf 4 resolves the environment as "@minimal-environment"; "@^..." is kickstart-only syntax.)
# result is the full closure needed on an empty disk, not the delta to this container.
# Signatures of the downloaded vendor RPMs are checked against the AlmaLinux and EPEL keys
# afterwards; the Tlania RPMs are unsigned in this prototype (no signing key used).
set -euo pipefail
src=$(readlink -f "$1"); out=$2
distro=$(dirname "$(dirname "$(dirname "$(readlink -f "$0")")")")
mkdir -p "$out/Packages"

# Packages Anaconda adds to every install on its own (bootloader, kernel, storage tools for the
# default LVM/XFS layout, firewall/chrony from the kickstart, language packs).
# Lists read from the 10.3 install.img: pyanaconda/modules/storage/bootloader/efi.py (_packages*) and
# blivet formats/devices (_packages). The first offline install stopped on a missing
# grub2-tools-extra, which is not in @core.
anaconda_extra="kernel grub2-efi-x64 grub2-efi-x64-cdboot grub2-pc grub2-pc-modules grub2-tools grub2-tools-extra
 grubby shim-x64 efibootmgr xfsprogs lvm2 e2fsprogs dosfstools cryptsetup integritysetup mdadm nvme-cli
 device-mapper-multipath iscsi-initiator-utils dracut-network btrfs-progs chrony firewalld realmd
 glibc-langpack-en glibc-langpack-es langpacks-core-en langpacks-core-es langpacks-en langpacks-es
 dracut-config-generic dracut-config-rescue kexec-tools"
php84="php8.4 php8.4-cli php8.4-common php8.4-fpm php8.4-gd php8.4-mbstring php8.4-mysqlnd php8.4-pdo
 php8.4-process php8.4-soap php8.4-xml php8.4-opcache php-pear"

createrepo_c -q "$src"
for set in ${PKGSETS:-php84 meta}; do
    root=$(mktemp -d)
    pkgs="@minimal-environment tlania $anaconda_extra"
    [ "$set" = php84 ] && pkgs="$pkgs $php84"
    echo "== closure '$set' (installroot $root)"
    # shellcheck disable=SC2086
    dnf -y -q --installroot="$root" --releasever=10 --setopt=reposdir=/etc/yum.repos.d \
        --repofrompath=tlania-local,"file://$src" \
        --setopt=tlania-local.gpgcheck=0 --nogpgcheck --setopt=install_weak_deps=True \
        install --downloadonly --destdir="$out/Packages" $pkgs
    rm -rf "$root"
done

echo "== signatures"
rpmkeys --import /etc/pki/rpm-gpg/RPM-GPG-KEY-AlmaLinux-10 /etc/pki/rpm-gpg/RPM-GPG-KEY-EPEL-10
bad=0
for f in "$out"/Packages/*.rpm; do
    case $(basename "$f") in issabel*|tlania*) continue;; esac
    rpmkeys --checksig "$f" >/dev/null || { echo "BAD SIGNATURE $f"; bad=1; }
done
[ $bad = 0 ] && echo "all vendor signatures OK ($(ls "$out"/Packages | grep -vcE '^(issabel|tlania)') RPMs)"

echo "== comps (AlmaLinux BaseOS comps + tlania group)"
base=$(ls /var/cache/dnf/baseos-*/repodata/*-comps.xml | head -1)
python3 - "$base" "$distro/comps/comps-tlania.xml" "$out/comps.xml" <<'PY'
import sys, xml.etree.ElementTree as ET
base, extra, dest = sys.argv[1:]
tree = ET.parse(base); root = tree.getroot()
for g in ET.parse(extra).getroot().findall("group"):
    root.append(g)
tree.write(dest, encoding="UTF-8", xml_declaration=True)
PY
createrepo_c -q -g "$out/comps.xml" "$out"
echo "repo: $(ls "$out/Packages" | wc -l) RPMs, $(du -sh "$out" | cut -f1)"
