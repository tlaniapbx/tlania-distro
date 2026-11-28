#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# iso_layout_test.sh ISO NETINST [--lab-key KEYRING]: layout of the Tlania install ISO against
# the netinst it was remastered from (T17.1c). No root: everything is read with xorriso. Needs xorriso, gpg,
# gpgv, md5sum, sha256sum, tar, gzip and about twice the ISO size free under $TMPDIR.
# Also the gate at the end of iso/build-iso.sh. The plain netinst must FAIL it.
#
# Without --lab-key: a release ISO (volume TLANIA-0-1-ALPHA-AMD64, the pinned Tlania keyring, no
# /LAB-ONLY.txt). With --lab-key KEYRING (build-iso.sh --lab-key, T19.1b): a lab ISO (volume
# TLANIA-LAB-ONLY-AMD64, /LAB-ONLY.txt naming the key, KEYRING on the disc); a keyring that is
# not a lab key (lab_key_load) is refused before the ISO is read.
#
#   bash iso/tests/iso_layout_test.sh tlania-0.1.0-alpha.3-amd64.iso debian-13.8.0-amd64-netinst.iso
set -u
here=$(cd "$(dirname "$0")/.." && pwd)
# shellcheck source=iso/lib/iso-build.sh
. "$here/lib/iso-build.sh"
usage() { echo "usage: iso_layout_test.sh ISO NETINST [--lab-key KEYRING]" >&2; exit 2; }
[ $# -eq 2 ] || { [ $# -eq 4 ] && [ "$3" = --lab-key ]; } || usage
iso=$1 net=$2 lab_key=${4:-}
want_fpr=$TLANIA_KEY_FPR want_label=TLANIA-0-1-ALPHA-AMD64
if [ -n "$lab_key" ]; then
    lab_key_load "$lab_key"   # dies (exit 1) on a keyring that is not a lab key
    want_fpr=$LAB_KEY_FPR want_label=$LAB_VOLID
fi
pass=0 failed=0
ok()  { pass=$((pass + 1)); echo "ok   - $*"; }
bad() { failed=$((failed + 1)); echo "FAIL - $*"; }
check() { local m=$1; shift; if "$@"; then ok "$m"; else bad "$m"; fi; }

T=$(mktemp -d)
trap 'chmod -R u+w "$T" 2>/dev/null; rm -rf "$T"' EXIT
xorriso -osirrox on -indev "$iso" -extract / "$T/iso" >/dev/null 2>&1 || { echo "cannot read $iso"; exit 1; }
xorriso -osirrox on -indev "$net" -extract / "$T/net" >/dev/null 2>&1 || { echo "cannot read $net"; exit 1; }
chmod -R u+w "$T"

# --- boot chain byte-identical (Secure Boot is kept only if shim/GRUB/kernel are untouched)
same() { [ -f "$T/iso/$1" ] && [ "$(sha256sum < "$T/iso/$1")" = "$(sha256sum < "$T/net/$1")" ]; }
n=0
while IFS= read -r f; do
    n=$((n + 1))
    check "boot chain identical: $f" same "$f"
done < <(cd "$T/net" && { find EFI -type f; echo boot/grub/efi.img; find . -name 'vmlinuz*' -printf '%P\n'; } | sort)
[ "$n" -ge 4 ] || bad "boot chain files found in the netinst ($n)"

# --- only the menus and md5sum.txt of the netinst's files differ (isolinux.bin and boot.cat
#     are rewritten by xorriso's boot-image replay: boot info table, catalog)
changed=$(cd "$T/net" && find . -type f ! -path ./isolinux/isolinux.bin ! -path ./isolinux/boot.cat -printf '%P\n' |
    while IFS= read -r f; do cmp -s "$f" "$T/iso/$f" || echo "$f"; done | sort | tr '\n' ' ')
check "netinst files changed = menus + md5sum.txt only (got: $changed)" \
    test "$changed" = "boot/grub/grub.cfg isolinux/isolinux.cfg md5sum.txt "
check "/.disk/info untouched" same .disk/info

# --- added files
for f in tlania/tlania-pool.tar tlania/debian-pool.tar tlania/tlania-archive-keyring.pgp \
         tlania/preseed.gz tlania/stage2.cfg LICENSE NOTICE SOURCES.md packages.tsv netinst-packages.tsv; do
    check "added: /$f" test -s "$T/iso/$f"
done
# /netinst-packages.tsv (FX-91) = the binary packages of this netinst's own indexes
mapfile -t nidx < <(netinst_indexes "$T/net")
# shellcheck disable=SC2016 # the sh -c body expands its own positional parameters
check "netinst-packages.tsv = the netinst's binary Packages indexes (${#nidx[@]} indexes)" \
    sh -c '[ "$1" -gt 0 ] && [ "$(grep -v "^#" "$2")" = "$3" ]' _ "${#nidx[@]}" "$T/iso/netinst-packages.tsv" \
    "$(packages_rows "${nidx[@]}" 2>/dev/null)"
check "netinst-packages.tsv names the netinst $(basename "$net")" \
    grep -q "^# netinst: $(basename "$net") sha512 " "$T/iso/netinst-packages.tsv"

# --- volume label
label=$(xorriso -indev "$iso" -pvd_info 2>/dev/null | sed -n "s/^Volume Id *: *//p")
check "volume label $want_label (got '$label')" test "$label" = "$want_label"

# --- lab marker: only on a lab ISO, naming the lab key
if [ -n "$lab_key" ]; then
    check "lab ISO: /LAB-ONLY.txt says LAB ONLY, not for distribution" \
        grep -q 'LAB ONLY - NOT FOR DISTRIBUTION' "$T/iso/LAB-ONLY.txt"
    check "lab ISO: /LAB-ONLY.txt names the lab key $LAB_KEY_FPR" grep -q "$LAB_KEY_FPR" "$T/iso/LAB-ONLY.txt"
    case $(basename "$iso") in
        *-lab-only-amd64.iso) ok "lab ISO: file name says lab-only" ;;
        *) bad "lab ISO: file name says lab-only (got $(basename "$iso"))" ;;
    esac
else
    check "release ISO: no /LAB-ONLY.txt" test ! -e "$T/iso/LAB-ONLY.txt"
fi

# --- menus: three titles, text install first and default, preseed on every install entry
g=$T/iso/boot/grub/grub.cfg i=$T/iso/isolinux/isolinux.cfg
titles=$(sed -n "s/^menuentry [^']*'\([^']*\)'.*/\1/p" "$g" 2>/dev/null | tr '\n' '|')
check "GRUB titles = Install / graphical / Rescue (got '$titles')" test "$titles" = \
    "Install Tlania 0.1.0 alpha|Install Tlania 0.1.0 alpha (graphical)|Rescue|"
check "GRUB default = 0 (the text install)" grep -qx 'set default=0' "$g"
check "GRUB text entry uses the text initrd" grep -q 'initrd   /install.amd/initrd.gz /tlania/preseed.gz' "$g"
check "GRUB graphical entry uses the gtk initrd" grep -q 'initrd   /install.amd/gtk/initrd.gz /tlania/preseed.gz' "$g"
check "GRUB install entries carry preseed/file (2 of 2)" test "$(grep -c 'preseed/file=/cdrom/tlania/stage2.cfg' "$g" 2>/dev/null)" = 2
ilabels=$(sed -n 's/^[[:space:]]*menu label //p' "$i" 2>/dev/null | tr -d '^' | tr '\n' '|')
check "isolinux titles = Install / graphical / Rescue (got '$ilabels')" test "$ilabels" = \
    "Install Tlania 0.1.0 alpha|Install Tlania 0.1.0 alpha (graphical)|Rescue|"
check "isolinux default = the text install" \
    test "$(awk '/^label /{l=$2} /menu default/{print l}' "$i" 2>/dev/null)" = install
check "isolinux install entries carry the preseed initrd and preseed/file (2 of 2)" \
    test "$(grep -c 'initrd=/install.amd/\(gtk/\)\{0,1\}initrd.gz,/tlania/preseed.gz preseed/file=/cdrom/tlania/stage2.cfg' "$i" 2>/dev/null)" = 2

# --- md5sum.txt clean over the final tree
check "md5sum -c md5sum.txt clean" sh -c "cd '$T/iso' && md5sum --quiet -c md5sum.txt >/dev/null 2>&1"
check "md5sum.txt covers the added files" grep -q '  ./tlania/tlania-pool.tar$' "$T/iso/md5sum.txt"

# --- the preseed initrd holds the preseed and the hooks
mkdir -p "$T/initrd"
(cd "$T/initrd" && gzip -dc "$T/iso/tlania/preseed.gz" 2>/dev/null | python3 -I -c '
import sys
d = sys.stdin.buffer.read(); o = 0
while True:
    h = d[o:o + 110]; nl = int(h[94:102], 16); sz = int(h[54:62], 16); mode = int(h[14:22], 16)
    name = d[o + 110:o + 110 + nl - 1].decode(); o += 110 + nl; o += (4 - o % 4) % 4
    data = d[o:o + sz]; o += sz; o += (4 - o % 4) % 4
    if name == "TRAILER!!!": break
    if mode & 0o170000 == 0o040000:
        import os; os.makedirs(name, exist_ok=True)
    else:
        open(name, "wb").write(data)
' 2>/dev/null)
for f in preseed.cfg debconf-product.cfg tlania-di/early.sh tlania-di/55tlania-pool \
         tlania-di/late-di.sh tlania-di/in-target.sh; do
    check "preseed initrd: /$f" test -s "$T/initrd/$f"
done

# --- pools: both distributions signed by the pinned Tlania key, nothing secret on the disc
kr=$T/iso/tlania/tlania-archive-keyring.pgp
check "keyring on the disc is $([ -n "$lab_key" ] && echo "the lab key" || echo "the pinned Tlania key") $want_fpr" \
    test "$(primary_fpr "$kr" 2>/dev/null)" = "$want_fpr"
mkdir -p "$T/pool/tlania" "$T/pool/debian"
tar -xf "$T/iso/tlania/tlania-pool.tar" -C "$T/pool/tlania" 2>/dev/null
tar -xf "$T/iso/tlania/debian-pool.tar" -C "$T/pool/debian" 2>/dev/null
for d in "tlania/dists/$POOL_TLANIA_SUITE" "debian/dists/$POOL_DEBIAN_SUITE"; do
    check "$d/InRelease verifies with the public key" gpgv --keyring "$kr" "$T/pool/$d/InRelease"
    check "$d/Release.gpg verifies with the public key" gpgv --keyring "$kr" "$T/pool/$d/Release.gpg" "$T/pool/$d/Release"
done 2>/dev/null
check "Origin Tlania on the Tlania pool" grep -qx "Origin: $POOL_TLANIA_ORIGIN" "$T/pool/tlania/dists/$POOL_TLANIA_SUITE/Release"
check "Origin $POOL_DEBIAN_ORIGIN on the Debian pool" grep -qx "Origin: $POOL_DEBIAN_ORIGIN" "$T/pool/debian/dists/$POOL_DEBIAN_SUITE/Release"
debs=$(find "$T/pool" -name '*.deb' | wc -l)
rows=$(grep -vc '^#' "$T/iso/packages.tsv" 2>/dev/null)
check "packages.tsv rows ($rows) = .deb files in the pools ($debs)" test "$debs" = "$rows" -a "$debs" -gt 0
secret=$( { find "$T/iso" "$T/pool" "$T/initrd" \( -iname '*secret*' -o -iname 'passphrase*' \) -print
            grep -rlE 'BEGIN PGP (PRIVATE|SECRET) KEY|BEGIN [A-Z ]*PRIVATE KEY' "$T/iso" "$T/initrd" 2>/dev/null; } | head -5)
check "no secret file name or private key block (got: $secret)" test -z "$secret"

echo "$pass passed, $failed failed"
[ "$failed" -eq 0 ]
