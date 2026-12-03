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

echo "product_version_test: PASS=$pass FAIL=$failed"
[ "$failed" -eq 0 ]
