#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# shellcheck disable=SC2015  # ok/bad siempre devuelven 0
# closure_test.sh: las verificaciones de la cerradura de dependencias de iso/build-iso.sh, sobre fixtures.
# Sin red, sin root: archivos .deb diminutos creados con dpkg-deb, un repositorio local, apt en un
# árbol de estado sin privilegios (apt_root_init). Necesita bash, apt, dpkg-deb, dpkg-scanpackages.
#   bash iso/tests/closure_test.sh
# 1. resolve_set: la cerradura de un paquete incluye su dependencia; un paquete de Tlania ausente
#    del repositorio hace que la compilación termine con error nombrándolo.
# 2. check_closure: la lista correcta pasa y recibe sus orígenes; un paquete de un tercer origen,
#    un .deb cuyo sha256 difiere del índice firmado y un archivo sin entrada de índice hacen
#    cada uno que la compilación termine con error nombrando el paquete.
# 3. deb_row escribe las 6 columnas que lee iso/sbom.sh (Source con una versión entre paréntesis).
set -u
d=$(cd "$(dirname "$0")/../.." && pwd)
# shellcheck source=iso/lib/iso-build.sh
. "$d/iso/lib/iso-build.sh"
pass=0 failed=0
ok()  { pass=$((pass + 1)); echo "ok   - $*"; }
bad() { failed=$((failed + 1)); echo "FAIL - $*"; }
W=$(mktemp -d)
trap 'rm -rf "$W"' EXIT

mkdeb() { # mkdeb DIR NAME VERSION [DEPENDS] [SOURCE]
    local t=$W/build/$2
    mkdir -p "$t/DEBIAN"
    {
        echo "Package: $2"; echo "Version: $3"; echo "Architecture: all"
        echo "Maintainer: Test <test@example.invalid>"
        [ -z "${4:-}" ] || echo "Depends: $4"
        [ -z "${5:-}" ] || echo "Source: $5"
        echo "Description: closure_test fixture"
    } > "$t/DEBIAN/control"
    dpkg-deb --root-owner-group -b "$t" "$1/${2}_${3}_all.deb" >/dev/null
}
repo=$W/repo
mkdir -p "$repo"
mkdeb "$repo" tlania-fixa 1.0 tlania-fixb
mkdeb "$repo" tlania-fixb 1:2.0-1 '' 'tlania-fixsrc (2.0-1)'
(cd "$repo" && dpkg-scanpackages -m . > Packages 2>/dev/null)

# --- 1. resolve_set contra el repositorio local (sin conexión)
r=$W/apt
apt_root_init "$r"
printf 'Types: deb\nURIs: file:%s\nSuites: ./\nTrusted: yes\n' "$repo" > "$r/etc/apt/sources.list.d/fix.sources"
if APT_CONFIG=$r/apt.conf apt-get -qq update >/dev/null 2>&1; then ok "apt update on the fixture repository"; else bad "apt update on the fixture repository"; fi
: > "$W/uris"
if (resolve_set "$r" "$W/uris" tlania-fixa) > "$W/r1.log" 2>&1 &&
   grep -q "tlania-fixa_1.0_all.deb" "$W/uris" && grep -q "tlania-fixb_1%3a2.0-1_all.deb" "$W/uris"; then
    ok "resolve_set: tlania-fixa pulls tlania-fixb"
else bad "resolve_set: tlania-fixa pulls tlania-fixb"; cat "$W/r1.log"; fi
if (resolve_set "$r" "$W/uris2" tlania-fixa tlania-missing) > "$W/r2.log" 2>&1; then
    bad "resolve_set: a missing Tlania package kills the build"
elif grep -q 'not available to the closure: tlania-missing' "$W/r2.log"; then
    ok "resolve_set: a missing Tlania package kills the build naming it"
else bad "resolve_set: missing package named"; cat "$W/r2.log"; fi

# --- 2. check_closure
deb=http://deb.example.invalid/debian sec=http://deb.example.invalid/debian-security tl=file:$repo
dl=$W/dl
mkdir -p "$dl"
printf 'one' > "$dl/a_1_amd64.deb"
printf 'two' > "$dl/b_1_all.deb"
printf 'three' > "$dl/c_1_all.deb"
cp "$repo/tlania-fixa_1.0_all.deb" "$dl/"
h() { sha256sum < "$1" | cut -d' ' -f1; }
{
    printf 'a_1_amd64.deb\t%s\n' "$(h "$dl/a_1_amd64.deb")"
    printf 'b_1_all.deb\t%s\n' "$(h "$dl/b_1_all.deb")"
    printf 'c_1_all.deb\t%s\n' "$(h "$dl/c_1_all.deb")"
    sha256_index "$repo/Packages"
} > "$W/index"
grep -q "^tlania-fixb_1%3a2.0-1_all.deb	" "$W/index" && ok "sha256_index writes apt's file name (epoch as %3a)" || bad "sha256_index file name"
good() {
    echo "'$deb/pool/main/a/a/a_1_amd64.deb' a_1_amd64.deb 3 MD5Sum:x"
    echo "'$sec/pool/updates/main/b/b/b_1_all.deb' b_1_all.deb 3 SHA256:x"
    echo "'$tl/./tlania-fixa_1.0_all.deb' tlania-fixa_1.0_all.deb 9 MD5Sum:x"
}
good > "$W/good.uris"
if (check_closure "$W/good.uris" "$W/index" "$deb" "$sec" "$tl" "$dl") > "$W/origins" 2> "$W/c0.log"; then
    if [ "$(cut -f1 "$W/origins" | tr '\n' ' ')" = "debian debian-security tlania " ]; then ok "check_closure: good list passes with origins debian, debian-security, tlania"
    else bad "check_closure: origins"; cat "$W/origins"; fi
else bad "check_closure: good list passes"; cat "$W/c0.log"; fi
case_fail() { # case_fail NAME EXPECTED-TEXT: las uris de $W/$NAME.uris deben fallar con el texto
    if (check_closure "$W/$1.uris" "$W/index" "$deb" "$sec" "$tl" "$dl") > /dev/null 2> "$W/$1.log"; then
        bad "check_closure: $1 kills the build"
    elif grep -q "$2" "$W/$1.log"; then ok "check_closure: $1 kills the build ($(sed 's/^build-iso: ERROR: //' "$W/$1.log"))"
    else bad "check_closure: $1 message"; cat "$W/$1.log"; fi
}
{ good; echo "'http://ppa.example.invalid/ubuntu/pool/c_1_all.deb' c_1_all.deb 5 SHA256:x"; } > "$W/third.uris"
case_fail third 'package c_1_all.deb comes from a third origin'
printf 'tampered' > "$dl/b_1_all.deb"
good > "$W/sha.uris"
case_fail sha 'package b_1_all.deb: sha256 .* differs from the signed index'
printf 'two' > "$dl/b_1_all.deb"
printf 'four' > "$dl/d_1_all.deb"
{ good; echo "'$deb/pool/main/d/d/d_1_all.deb' d_1_all.deb 4 SHA256:x"; } > "$W/noindex.uris"
case_fail noindex 'no SHA256 in the signed index for d_1_all.deb'

# --- 3. fila de packages.tsv
row=$(deb_row tlania "$repo/tlania-fixb_1:2.0-1_all.deb" 2>/dev/null || deb_row tlania "$repo"/tlania-fixb_*_all.deb)
IFS=$'\t' read -r -a col <<< "$row"
if [ "${#col[@]}" = 6 ] && [ "${col[0]}" = tlania-fixb ] && [ "${col[1]}" = 1:2.0-1 ] && [ "${col[2]}" = tlania ] &&
   [[ ${col[3]} =~ ^[0-9a-f]{64}$ ]] && [ "${col[4]}" = tlania-fixsrc ] && [ "${col[5]}" = 2.0-1 ]; then
    ok "deb_row: 6 columns, source and source version from 'Source: name (version)'"
else bad "deb_row: got '$row'"; fi
printf '%s\n' "$row" > "$W/p.tsv"
if TLANIA_ISO_NAME=t bash "$d/iso/sbom.sh" "$W/p.tsv" "$W/t.spdx.json" >/dev/null 2>&1; then ok "iso/sbom.sh accepts the row"; else bad "iso/sbom.sh accepts the row"; fi

# --- 4. cerradura DKMS: los headers de cada kernel del medio y las herramientas de compilación
tsv() { # tsv FILE ROW... (name version): el origen y los hashes son relleno
    local f=$1 r; shift; : > "$f"
    for r in "$@"; do printf '%s\t%s\tdebian\t%064d\tsrc\t%s\n' "${r% *}" "${r#* }" 0 "${r#* }" >> "$f"; done
}
base_rows=("linux-image-6.12.9-amd64 6.12.9-1" "linux-headers-6.12.9-amd64 6.12.9-1" "dkms 3.1.8-1" "dahdi-dkms 3.1.0-1" "gcc 4:14.2" "make 4.4.1-2")
tsv "$W/dk-good.tsv" "${base_rows[@]}"
if (check_dkms_closure "$W/dk-good.tsv") > /dev/null 2> "$W/dk0.log"; then ok "check_dkms_closure: image, same-version headers, dkms and a compiler pass"
else bad "check_dkms_closure: good table"; cat "$W/dk0.log"; fi
dk_fail() { # dk_fail NAME EXPECTED-TEXT ROW...
    local n=$1 t=$2; shift 2
    tsv "$W/dk-$n.tsv" "$@"
    if (check_dkms_closure "$W/dk-$n.tsv") > /dev/null 2> "$W/dk-$n.log"; then bad "check_dkms_closure: $n kills the build"
    elif grep -q "$t" "$W/dk-$n.log"; then ok "check_dkms_closure: $n kills the build ($(sed 's/^build-iso: ERROR: //' "$W/dk-$n.log"))"
    else bad "check_dkms_closure: $n message"; cat "$W/dk-$n.log"; fi
}
dk_fail noheaders 'linux-headers-6.12.9-amd64 is missing' "linux-image-6.12.9-amd64 6.12.9-1" "dkms 3.1.8-1" "dahdi-dkms 3.1.0-1" "gcc 4:14.2" "make 4.4.1-2"
dk_fail oldheaders 'headers 6.12.8-1 differ from the kernel 6.12.9-1' "linux-image-6.12.9-amd64 6.12.9-1" "linux-headers-6.12.9-amd64 6.12.8-1" "dkms 3.1.8-1" "dahdi-dkms 3.1.0-1" "gcc 4:14.2" "make 4.4.1-2"
dk_fail nodkms 'dkms is missing' "linux-image-6.12.9-amd64 6.12.9-1" "linux-headers-6.12.9-amd64 6.12.9-1" "dahdi-dkms 3.1.0-1" "gcc 4:14.2" "make 4.4.1-2"
dk_fail nocc 'gcc is missing' "linux-image-6.12.9-amd64 6.12.9-1" "linux-headers-6.12.9-amd64 6.12.9-1" "dkms 3.1.8-1" "dahdi-dkms 3.1.0-1" "make 4.4.1-2"
tsv "$W/dk-nodahdi.tsv" "linux-image-6.12.9-amd64 6.12.9-1"
if (check_dkms_closure "$W/dk-nodahdi.tsv") > /dev/null 2>&1; then ok "check_dkms_closure: nothing to check when the table has no dkms package"
else bad "check_dkms_closure: a table without dahdi-dkms must pass"; fi

echo "$pass passed, $failed failed"
[ "$failed" -eq 0 ]
