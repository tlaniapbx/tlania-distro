#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# shellcheck disable=SC2015,SC2016  # ok/bad always return 0; literal $ and backticks in fixtures
# lab/compare-rc.sh: nombres y versiones iguales con bytes iguales -> exit 0; una diferencia de bytes
# falla salvo que docs/release/from-zero-<rc>.md explique ese paquete; una diferencia de versión
# o un paquete en un solo lado falla sea cual sea la explicación. Necesita dpkg-deb
# (Debian o la imagen tlania/ci-deb13); construye archivos .deb diminutos y desechables.
set -u
# shellcheck source=lab/tests/lib.sh
. "$(dirname "$0")/lib.sh"
cmp=$LAB_TOP/lab/compare-rc.sh

if ! command -v dpkg-deb >/dev/null; then
    bad "dpkg-deb available (run this test in Debian or tlania/ci-deb13)"
    summary
    exit 1
fi
W=$(mktemp -d)
trap 'rm -rf "$W"' EXIT

# mkdeb DIR PACKAGE VERSION CONTENT
mkdeb() {
    local d=$W/build/$2-$3-$RANDOM
    mkdir -p "$d/DEBIAN" "$d/usr/share/$2" "$1"
    printf 'Package: %s\nVersion: %s\nArchitecture: all\nMaintainer: t <t@invalid>\nDescription: t\n' "$2" "$3" > "$d/DEBIAN/control"
    printf '%s\n' "$4" > "$d/usr/share/$2/f"
    SOURCE_DATE_EPOCH=1700000000 dpkg-deb --root-owner-group -Zgzip --build "$d" "$1/${2}_${3}_all.deb" >/dev/null
    rm -rf "$d"
}
# bytes idénticos en ambos lados: se construye una vez, se copia
mkdeb "$W/fz" tlania-framework 5.0.0-1 same
mkdeb "$W/fz/sub" tlania-pbx 5.0.0-2 same
mkdir -p "$W/rc"
cp "$W/fz/tlania-framework_5.0.0-1_all.deb" "$W/rc/"
cp "$W/fz/sub/tlania-pbx_5.0.0-2_all.deb" "$W/rc/"

out=$("$cmp" "$W/fz" "$W/rc")
rc=$?
[ "$rc" -eq 0 ] && ok "same packages, same bytes: exit 0" || bad "same packages: rc=$rc"
[ "$(printf '%s\n' "$out" | head -1)" = $'package\tarch\tversion_from_zero\tversion_rc\tresult' ] &&
    ok "TSV header" || bad "header: $(printf '%s\n' "$out" | head -1)"
[ "$(printf '%s\n' "$out" | awk -F '\t' 'NR > 1 {print $1 ":" $5}' | tr '\n' ' ')" = "tlania-framework:same tlania-pbx:same " ] &&
    ok "rows: one per package, result same" || bad "rows: $out"

# diferencia de bytes: el paquete del llavero (esperado: compilado con otra llave)
mkdeb "$W/fz" tlania-archive-keyring 0.1.0-1 lab-key
mkdeb "$W/rc" tlania-archive-keyring 0.1.0-1 release-key
"$cmp" "$W/fz" "$W/rc" > "$W/o" 2>&1
rc=$?
[ "$rc" -eq 1 ] && grep -q $'tlania-archive-keyring\tall\t0.1.0-1\t0.1.0-1\tdiffers' "$W/o" &&
    ok "unexplained byte difference: exit 1, row 'differs'" || bad "unexplained difference (rc=$rc): $(cat "$W/o")"
printf '# from zero vs rc1\n\n- `tlania-archive-keyring`: built with the lab-only key (expected)\n' > "$W/explained.md"
"$cmp" "$W/fz" "$W/rc" "$W/explained.md" > "$W/o" 2>&1
rc=$?
[ "$rc" -eq 0 ] && grep -q $'tlania-archive-keyring\tall\t0.1.0-1\t0.1.0-1\texplained' "$W/o" &&
    ok "explained byte difference: exit 0, row 'explained'" || bad "explained difference (rc=$rc): $(cat "$W/o")"
printf '| `tlania-archive` | prefix only |\n' > "$W/prefix.md"
"$cmp" "$W/fz" "$W/rc" "$W/prefix.md" >/dev/null 2>&1 && bad "a package-name prefix explains nothing" || ok "a package-name prefix explains nothing"

# una diferencia de versión falla aun cuando esté explicada
mkdeb "$W/fz" tlania-system 5.0.0-3 v
mkdeb "$W/rc" tlania-system 5.0.0-4 v
printf -- '- `tlania-archive-keyring`: lab key\n- `tlania-system`: x\n' > "$W/explained2.md"
"$cmp" "$W/fz" "$W/rc" "$W/explained2.md" > "$W/o" 2>&1
rc=$?
[ "$rc" -eq 1 ] && grep -q $'tlania-system\tall\t5.0.0-3\t5.0.0-4\tversion' "$W/o" &&
    ok "version difference: exit 1 even when listed" || bad "version difference (rc=$rc)"
rm "$W/fz/tlania-system_5.0.0-3_all.deb" "$W/rc/tlania-system_5.0.0-4_all.deb"

# solo un lado
mkdeb "$W/rc" tlania-agenda 5.0.0-1 a
"$cmp" "$W/fz" "$W/rc" "$W/explained.md" > "$W/o" 2>&1
rc=$?
[ "$rc" -eq 1 ] && grep -q $'tlania-agenda\tall\t-\t5.0.0-1\tonly-rc' "$W/o" && ok "package only in the rc: exit 1" || bad "only-rc (rc=$rc)"
rm "$W/rc/tlania-agenda_5.0.0-1_all.deb"
mkdeb "$W/fz" tlania-agenda 5.0.0-1 a
"$cmp" "$W/fz" "$W/rc" "$W/explained.md" > "$W/o" 2>&1
rc=$?
[ "$rc" -eq 1 ] && grep -q 'only-from-zero' "$W/o" && ok "package only in the from-zero build: exit 1" || bad "only-from-zero (rc=$rc)"

# uso
"$cmp" "$W/fz" >/dev/null 2>&1; [ $? -eq 2 ] && ok "one argument: exit 2" || bad "usage exit 2"
mkdir -p "$W/empty"
"$cmp" "$W/fz" "$W/empty" >/dev/null 2>&1; [ $? -eq 2 ] && ok "side without .deb: exit 2" || bad "empty side exit 2"

summary
