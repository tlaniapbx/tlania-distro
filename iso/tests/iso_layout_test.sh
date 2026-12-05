#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# iso_layout_test.sh ISO NETINST [--lab-key KEYRING]: estructura de la ISO de instalación de Tlania frente a
# la netinst de la que se remasterizó. Sin root: todo se lee con xorriso. Necesita xorriso, gpg,
# gpgv, md5sum, sha256sum, tar, gzip y aproximadamente el doble del tamaño de la ISO libre en $TMPDIR.
# También es la compuerta al final de iso/build-iso.sh. La netinst simple debe FALLARLA.
#
# La versión del producto sale del único tlania-release_*_all.deb del pool de Tlania del disco
# (product_names): la etiqueta de volumen de versión (TLANIA-0-1-0-BETA-1-AMD64) y los títulos de los menús
# ("Install Tlania PBX 0.1.0 beta.1") se derivan de ella.
# Sin --lab-key: una ISO de versión (volumen product_volid, el llavero fijado de Tlania, sin
# /LAB-ONLY.txt). Con --lab-key KEYRING (build-iso.sh --lab-key): una ISO de laboratorio (volumen
# TLANIA-LAB-ONLY-AMD64, /LAB-ONLY.txt que nombra la llave, KEYRING en el disco); un llavero que
# no es una llave de laboratorio (lab_key_load) se rechaza antes de leer la ISO.
#
#   bash iso/tests/iso_layout_test.sh tlania-0.1.0-alpha.3-amd64.iso debian-13.8.0-amd64-netinst.iso
set -u
here=$(cd "$(dirname "$0")/.." && pwd)
# shellcheck source=iso/lib/iso-build.sh
. "$here/lib/iso-build.sh"
usage() { echo "usage: iso_layout_test.sh ISO NETINST [--lab-key KEYRING]" >&2; exit 2; }
[ $# -eq 2 ] || { [ $# -eq 4 ] && [ "$3" = --lab-key ]; } || usage
iso=$1 net=$2 lab_key=${4:-}
want_fpr=$TLANIA_KEY_FPR want_label=''
if [ -n "$lab_key" ]; then
    lab_key_load "$lab_key"   # termina con exit 1 con un llavero que no es de laboratorio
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

# --- versión del producto: el tlania-release del pool de Tlania del disco
mkdir -p "$T/rel"
tar -tf "$T/iso/tlania/tlania-pool.tar" 2>/dev/null | sed -n 's|^.*/\(tlania-release_[^/]*_all\.deb\)$|\1|p' |
    while IFS= read -r f; do : > "$T/rel/$f"; done
if rel=$( (product_names "$T/rel" && echo "$PRODUCT_VERSION|$PRODUCT_VOLID|$PRODUCT_TITLE") 2>&1); then
    IFS='|' read -r pver pvolid ptitle <<<"$rel"
    ok "product version $pver from the tlania-release in the pool"
else
    bad "product version from the pool: $rel"
    pvolid='(unknown)' ptitle='(unknown)'
fi
[ -n "$lab_key" ] || want_label=$pvolid

# --- cadena de arranque idéntica byte a byte (Secure Boot se conserva solo si shim/GRUB/kernel no se tocan)
same() { [ -f "$T/iso/$1" ] && [ "$(sha256sum < "$T/iso/$1")" = "$(sha256sum < "$T/net/$1")" ]; }
n=0
while IFS= read -r f; do
    n=$((n + 1))
    check "boot chain identical: $f" same "$f"
done < <(cd "$T/net" && { find EFI -type f; echo boot/grub/efi.img; find . -name 'vmlinuz*' -printf '%P\n'; } | sort)
[ "$n" -ge 4 ] || bad "boot chain files found in the netinst ($n)"

# --- solo los menús y md5sum.txt de los archivos de la netinst difieren (isolinux.bin y boot.cat
#     los reescribe la reproducción de imagen de arranque de xorriso: boot info table, catálogo)
changed=$(cd "$T/net" && find . -type f ! -path ./isolinux/isolinux.bin ! -path ./isolinux/boot.cat -printf '%P\n' |
    while IFS= read -r f; do cmp -s "$f" "$T/iso/$f" || echo "$f"; done | sort | tr '\n' ' ')
check "netinst files changed = menus + md5sum.txt only (got: $changed)" \
    test "$changed" = "boot/grub/grub.cfg isolinux/isolinux.cfg md5sum.txt "
check "/.disk/info untouched" same .disk/info

# --- archivos agregados
for f in tlania/tlania-pool.tar tlania/debian-pool.tar tlania/tlania-archive-keyring.pgp \
         tlania/preseed.gz tlania/stage2.cfg LICENSE NOTICE SOURCES.md packages.tsv netinst-packages.tsv; do
    check "added: /$f" test -s "$T/iso/$f"
done
# /netinst-packages.tsv = los paquetes binarios de los índices propios de esta netinst
mapfile -t nidx < <(netinst_indexes "$T/net")
# shellcheck disable=SC2016 # el cuerpo de sh -c expande sus propios parámetros posicionales
check "netinst-packages.tsv = the netinst's binary Packages indexes (${#nidx[@]} indexes)" \
    sh -c '[ "$1" -gt 0 ] && [ "$(grep -v "^#" "$2")" = "$3" ]' _ "${#nidx[@]}" "$T/iso/netinst-packages.tsv" \
    "$(packages_rows "${nidx[@]}" 2>/dev/null)"
check "netinst-packages.tsv names the netinst $(basename "$net")" \
    grep -q "^# netinst: $(basename "$net") sha512 " "$T/iso/netinst-packages.tsv"

# --- etiqueta de volumen
label=$(xorriso -indev "$iso" -pvd_info 2>/dev/null | sed -n "s/^Volume Id *: *//p")
check "volume label $want_label (got '$label')" test "$label" = "$want_label"

# --- marca de laboratorio: solo en una ISO de laboratorio, nombrando la llave de laboratorio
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

# --- menús: tres títulos, la instalación en texto primero y por omisión, preseed en cada entrada de instalación
g=$T/iso/boot/grub/grub.cfg i=$T/iso/isolinux/isolinux.cfg
titles=$(sed -n "s/^menuentry [^']*'\([^']*\)'.*/\1/p" "$g" 2>/dev/null | tr '\n' '|')
check "GRUB titles = Install $ptitle / graphical / Rescue (got '$titles')" test "$titles" = \
    "Install $ptitle|Install $ptitle (graphical)|Rescue|"
check "GRUB default = 0 (the text install)" grep -qx 'set default=0' "$g"
check "GRUB text entry uses the text initrd" grep -q 'initrd   /install.amd/initrd.gz /tlania/preseed.gz' "$g"
check "GRUB graphical entry uses the gtk initrd" grep -q 'initrd   /install.amd/gtk/initrd.gz /tlania/preseed.gz' "$g"
check "GRUB install entries carry preseed/file (2 of 2)" test "$(grep -c 'preseed/file=/cdrom/tlania/stage2.cfg' "$g" 2>/dev/null)" = 2
ilabels=$(sed -n 's/^[[:space:]]*menu label //p' "$i" 2>/dev/null | tr -d '^' | tr '\n' '|')
check "isolinux titles = Install $ptitle / graphical / Rescue (got '$ilabels')" test "$ilabels" = \
    "Install $ptitle|Install $ptitle (graphical)|Rescue|"
check "isolinux menu title $ptitle" grep -qx "menu title $ptitle" "$i"
check "isolinux default = the text install" \
    test "$(awk '/^label /{l=$2} /menu default/{print l}' "$i" 2>/dev/null)" = install
check "isolinux install entries carry the preseed initrd and preseed/file (2 of 2)" \
    test "$(grep -c 'initrd=/install.amd/\(gtk/\)\{0,1\}initrd.gz,/tlania/preseed.gz preseed/file=/cdrom/tlania/stage2.cfg' "$i" 2>/dev/null)" = 2

# --- md5sum.txt limpio sobre el árbol final
check "md5sum -c md5sum.txt clean" sh -c "cd '$T/iso' && md5sum --quiet -c md5sum.txt >/dev/null 2>&1"
check "md5sum.txt covers the added files" grep -q '  ./tlania/tlania-pool.tar$' "$T/iso/md5sum.txt"

# --- el initrd del preseed contiene el preseed y los hooks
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
         tlania-di/94tlania-quiesce tlania-di/late-di.sh tlania-di/in-target.sh; do
    check "preseed initrd: /$f" test -s "$T/initrd/$f"
done

# --- pools: ambas distribuciones firmadas con la llave fijada de Tlania, nada secreto en el disco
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
