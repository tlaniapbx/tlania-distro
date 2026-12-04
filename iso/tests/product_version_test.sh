#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# product_version_test.sh: el nombre de archivo de la ISO y la etiqueta de versión por omisión de iso/build-iso.sh
# provienen de la versión del producto, es decir, la versión del paquete tlania-release en --repo,
# nunca de una constante. Sin red, sin root, sin docker, sin dpkg-deb.
#   bash iso/tests/product_version_test.sh
# 1. product_version (iso/lib/iso-build.sh) convierte la versión Debian en versión del producto:
#    0.1.0~alpha2 -> 0.1.0-alpha.2, ~betaN -> -beta.N, ~rcN -> -rcN, se descarta una época; una
#    versión que no es x.y.z[~alphaN|~betaN][~rcN] se rechaza.
# 2. Toda etiqueta derivada v<versión del producto> coincide con TAG_RE de .github/workflows/release.yml.
# 3. product_names DIR lee el único tlania-release_*.deb de DIR (incluida la época %3a de apt)
#    y define PRODUCT_VERSION, ISO_NAME (tlania-<version>-amd64.iso) y DEFAULT_TAG; que no haya
#    tlania-release, o que haya dos versiones, es un error.
# 4. build-iso.sh no contiene una versión fija del producto y deriva los nombres con product_names.
# 5. product_volid: la etiqueta de volumen de la ISO de versión sale de la versión del producto
#    (0.1.0-beta.1 -> TLANIA-0-1-0-BETA-1-AMD64): a lo más 32 caracteres de [A-Z0-9_-]; una más larga se rechaza.
# 6. product_title: el título de los menús de arranque (0.1.0-beta.1 -> "Tlania PBX 0.1.0 beta.1").
# 7. product_names define también PRODUCT_VOLID y PRODUCT_TITLE (tlania-release 0.1.0~alpha4+1 -> alpha.4).
# 8. render_boot_menu genera grub.cfg e isolinux.cfg desde las plantillas de iso/preseed/boot/: solo
#    cambian los títulos; las plantillas, build-iso.sh e iso_layout_test.sh no fijan etiqueta, título ni versión.
set -u
d=$(cd "$(dirname "$0")/../.." && pwd)
pass=0 failed=0
ok()  { pass=$((pass + 1)); echo "ok   - $*"; }
bad() { failed=$((failed + 1)); echo "FAIL - $*"; }

W=$(mktemp -d)
trap 'rm -rf "$W"' EXIT
# shellcheck source=iso/lib/iso-build.sh
. "$d/iso/lib/iso-build.sh"

tag_re=$(sed -n "s/^ *TAG_RE: '\(.*\)'$/\1/p" "$d/.github/workflows/release.yml")
[ -n "$tag_re" ] || bad "TAG_RE not found in .github/workflows/release.yml"

# 1 + 2
while read -r deb want; do
    got=$( (product_version "$deb") 2>/dev/null)
    if [ "$got" = "$want" ]; then ok "product_version $deb -> $want"
    else bad "product_version $deb -> '$got', want $want"; fi
    if [[ v$got =~ $tag_re ]]; then ok "tag v$got matches TAG_RE"
    else bad "tag v$got does not match TAG_RE"; fi
done <<'EOF'
0.1.0~alpha2 0.1.0-alpha.2
0.1.0~alpha1 0.1.0-alpha.1
0.2.0~beta3 0.2.0-beta.3
0.1.0~rc1 0.1.0-rc1
0.1.0~alpha2~rc1 0.1.0-alpha.2-rc1
1:0.3.0~alpha10 0.3.0-alpha.10
0.1.0 0.1.0
1.2.3 1.2.3
0.1.0~alpha3+1 0.1.0-alpha.3
1:0.1.0~alpha3+12 0.1.0-alpha.3
0.1.0+2 0.1.0
0.2.0~beta1~rc2+1 0.2.0-beta.1-rc2
EOF
# "+N" es una revisión de empaquetado de la misma versión del producto; necesita dígitos y va al final
for deb in 0.1.0~gamma1 0.1 0.1.0-1 '0.1.0~alpha' '0.1.0 x' '' '0.1.0~alpha3+' '0.1.0~alpha3+x' '0.1.0+1~alpha3' '0.1.0~alpha3+1+2'; do
    if (product_version "$deb") >/dev/null 2>&1; then bad "product_version '$deb' accepted"
    else ok "product_version '$deb' refused"; fi
done

# 3
mkdir -p "$W/one" "$W/epoch" "$W/none" "$W/two"
: > "$W/one/tlania-release_0.1.0~alpha2_all.deb"
: > "$W/one/tlania-release-extra_9.9.9_all.deb"
: > "$W/one/tlania_0.1.0~alpha2_all.deb"
: > "$W/epoch/tlania-release_1%3a0.2.0~beta1_all.deb"
: > "$W/none/tlania_0.1.0~alpha2_all.deb"
: > "$W/two/tlania-release_0.1.0~alpha2_all.deb"
: > "$W/two/tlania-release_0.1.0~alpha3_all.deb"
if out=$( (product_names "$W/one" && echo "$PRODUCT_VERSION $ISO_NAME $DEFAULT_TAG") 2>&1) &&
   [ "$out" = "0.1.0-alpha.2 tlania-0.1.0-alpha.2-amd64.iso v0.1.0-alpha.2" ]; then
    ok "product_names: tlania-release 0.1.0~alpha2 -> tlania-0.1.0-alpha.2-amd64.iso, v0.1.0-alpha.2"
else bad "product_names one: '$out'"; fi
if out=$( (product_names "$W/epoch" && echo "$ISO_NAME $DEFAULT_TAG") 2>&1) &&
   [ "$out" = "tlania-0.2.0-beta.1-amd64.iso v0.2.0-beta.1" ]; then
    ok "product_names: apt file name with %3a epoch"
else bad "product_names epoch: '$out'"; fi
mkdir -p "$W/rev"
: > "$W/rev/tlania-release_0.1.0~alpha3+1_all.deb"
if out=$( (product_names "$W/rev" && echo "$PRODUCT_VERSION $ISO_NAME $DEFAULT_TAG") 2>&1) &&
   [ "$out" = "0.1.0-alpha.3 tlania-0.1.0-alpha.3-amd64.iso v0.1.0-alpha.3" ]; then
    ok "product_names: packaging revision 0.1.0~alpha3+1 keeps the alpha.3 names"
else bad "product_names rev: '$out'"; fi
for c in none two; do
    if out=$( (product_names "$W/$c") 2>&1); then bad "product_names $c accepted: $out"
    elif [[ $out == *tlania-release* ]]; then ok "product_names $c refused, names tlania-release"
    else bad "product_names $c refused without naming tlania-release: $out"; fi
done

# 4
b=$d/iso/build-iso.sh
if grep -nE '[0-9]+\.[0-9]+\.[0-9]+-(alpha|beta)\.[0-9]+' "$b" | grep -v '^[0-9]*:#' | grep -q .; then
    bad "build-iso.sh still fixes a product version: $(grep -nE '[0-9]\.[0-9]+\.[0-9]+-(alpha|beta)\.[0-9]' "$b" | grep -v '^[0-9]*:#' | head -3)"
else ok "build-iso.sh code holds no fixed product version"; fi
# shellcheck disable=SC2016 # se busca el texto literal de la llamada
if grep -q 'product_names "\$W/tlania-in"' "$b"; then ok "build-iso.sh derives the names from \$W/tlania-in"
else bad "build-iso.sh does not call product_names \"\$W/tlania-in\""; fi
if bash "$b" --help | grep -q 'alpha\.1'; then bad "build-iso.sh --help still names alpha.1"
else ok "build-iso.sh --help names no fixed alpha.1"; fi

# 5
while read -r pv want; do
    got=$( (product_volid "$pv") 2>/dev/null)
    if [ "$got" = "$want" ]; then ok "product_volid $pv -> $want"
    else bad "product_volid $pv -> '$got', want $want"; fi
    if [ "${#got}" -le 32 ] && [[ $got =~ ^[A-Z0-9_-]+$ ]]; then ok "volume id $got: <= 32 chars of [A-Z0-9_-]"
    else bad "volume id '$got' is not <= 32 chars of [A-Z0-9_-]"; fi
done <<'EOF'
0.1.0-alpha.4 TLANIA-0-1-0-ALPHA-4-AMD64
0.1.0-beta.1 TLANIA-0-1-0-BETA-1-AMD64
0.1.0-beta.1-rc2 TLANIA-0-1-0-BETA-1-RC2-AMD64
0.1.0-rc1 TLANIA-0-1-0-RC1-AMD64
0.1.0 TLANIA-0-1-0-AMD64
EOF
if (product_volid 10.20.30-alpha.100-rc100) >/dev/null 2>&1; then bad "product_volid accepted a 37-char volume id"
else ok "product_volid refuses a volume id over 32 chars"; fi
if [ "$LAB_VOLID" != "$( (product_volid 0.1.0-beta.1) 2>/dev/null)" ]; then ok "release volume id differs from the lab one ($LAB_VOLID)"
else bad "release volume id equals LAB_VOLID"; fi

# 6
while IFS='|' read -r pv want; do
    got=$( (product_title "$pv") 2>/dev/null)
    if [ "$got" = "$want" ]; then ok "product_title $pv -> '$want'"
    else bad "product_title $pv -> '$got', want '$want'"; fi
done <<'EOF'
0.1.0-alpha.4|Tlania PBX 0.1.0 alpha.4
0.1.0-beta.1|Tlania PBX 0.1.0 beta.1
0.1.0-beta.1-rc2|Tlania PBX 0.1.0 beta.1 rc2
0.1.0|Tlania PBX 0.1.0
EOF

# 7: la versión actual de tlania-release y la beta
mkdir -p "$W/cur" "$W/beta"
: > "$W/cur/tlania-release_0.1.0~alpha4+1_all.deb"
: > "$W/beta/tlania-release_0.1.0~beta1_all.deb"
while IFS='|' read -r c want; do
    if out=$( (product_names "$W/$c" && echo "$ISO_NAME|$DEFAULT_TAG|$PRODUCT_VOLID|$PRODUCT_TITLE") 2>&1) &&
       [ "$out" = "$want" ]; then ok "product_names $c: $want"
    else bad "product_names $c: '$out', want '$want'"; fi
done <<'EOF'
cur|tlania-0.1.0-alpha.4-amd64.iso|v0.1.0-alpha.4|TLANIA-0-1-0-ALPHA-4-AMD64|Tlania PBX 0.1.0 alpha.4
beta|tlania-0.1.0-beta.1-amd64.iso|v0.1.0-beta.1|TLANIA-0-1-0-BETA-1-AMD64|Tlania PBX 0.1.0 beta.1
EOF

# 8
pb=$d/iso/preseed/boot
for f in grub.cfg isolinux.cfg; do
    if grep -vE '^[[:space:]]*#' "$pb/$f" | grep -qE '[0-9]+\.[0-9]+\.[0-9]+|alpha|beta'; then
        bad "iso/preseed/boot/$f holds a fixed version: $(grep -vE '^[[:space:]]*#' "$pb/$f" | grep -E '[0-9]+\.[0-9]+\.[0-9]+|alpha|beta' | head -2)"
    else ok "iso/preseed/boot/$f holds no fixed version"; fi
    if (render_boot_menu "$pb/$f" "$W/$f" 'Tlania PBX 0.1.0 alpha.4') 2>/dev/null; then ok "render_boot_menu $f"
    else bad "render_boot_menu $f failed"; fi
    if grep -q '@[A-Z_]*@' "$W/$f" 2>/dev/null; then bad "rendered $f keeps a placeholder"
    else ok "rendered $f keeps no placeholder"; fi
    # fuera de los títulos, el archivo generado es la plantilla byte a byte
    if [ -s "$W/$f" ] && cmp -s <(sed 's/Tlania PBX 0\.1\.0 alpha\.4/@PRODUCT_TITLE@/g' "$W/$f") "$pb/$f"; then
        ok "rendered $f differs from its template only in the title"
    else bad "rendered $f differs from its template outside the title"; fi
done
titles=$(sed -n "s/^menuentry [^']*'\([^']*\)'.*/\1/p" "$W/grub.cfg" 2>/dev/null | tr '\n' '|')
if [ "$titles" = "Install Tlania PBX 0.1.0 alpha.4|Install Tlania PBX 0.1.0 alpha.4 (graphical)|Rescue|" ]; then
    ok "GRUB titles: Install Tlania PBX 0.1.0 alpha.4 / graphical / Rescue"
else bad "GRUB titles: '$titles'"; fi
ilabels=$(sed -n 's/^[[:space:]]*menu label //p' "$W/isolinux.cfg" 2>/dev/null | tr -d '^' | tr '\n' '|')
if [ "$ilabels" = "Install Tlania PBX 0.1.0 alpha.4|Install Tlania PBX 0.1.0 alpha.4 (graphical)|Rescue|" ]; then
    ok "isolinux labels: Install Tlania PBX 0.1.0 alpha.4 / graphical / Rescue"
else bad "isolinux labels: '$ilabels'"; fi
if grep -qx 'menu title Tlania PBX 0.1.0 alpha.4' "$W/isolinux.cfg" 2>/dev/null; then ok "isolinux menu title: Tlania PBX 0.1.0 alpha.4"
else bad "isolinux menu title: '$(grep 'menu title' "$W/isolinux.cfg" 2>/dev/null)'"; fi
if (render_boot_menu "$pb/grub.cfg" "$W/bad.cfg" 'Tlania/PBX') >/dev/null 2>&1; then bad "render_boot_menu accepted a title with '/'"
else ok "render_boot_menu refuses a title outside [A-Za-z0-9. ]"; fi
for t in "$b" "$d/iso/tests/iso_layout_test.sh"; do
    if grep -nE 'TLANIA-[0-9]|Tlania [0-9]' "$t" | grep -v '^[0-9]*:#' | grep -q .; then
        bad "$(basename "$t") fixes a volume id or menu title: $(grep -nE 'TLANIA-[0-9]|Tlania [0-9]' "$t" | grep -v '^[0-9]*:#' | head -2)"
    else ok "$(basename "$t") fixes no volume id or menu title"; fi
done
# shellcheck disable=SC2016 # se busca el texto literal de las llamadas
for want in 'VOLID=$PRODUCT_VOLID' 'render_boot_menu "$here/preseed/boot/grub.cfg"' 'render_boot_menu "$here/preseed/boot/isolinux.cfg"'; do
    if grep -qF "$want" "$b"; then ok "build-iso.sh: $want"
    else bad "build-iso.sh does not contain: $want"; fi
done

echo "product_version_test: PASS=$pass FAIL=$failed"
[ "$failed" -eq 0 ]
