#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# upgrade_test.sh: la lista de paquetes de la netinst y la verificación de actualización del sistema base de
# iso/build-iso.sh, sobre fixtures. Sin red, sin root: archivos .deb diminutos creados con
# dpkg-deb, repositorios planos, apt en un árbol de estado sin privilegios (apt_root_init).
# Necesita bash, apt, dpkg, dpkg-deb, dpkg-scanpackages, gzip.
#   bash iso/tests/upgrade_test.sh
# 1. packages_rows lee índices Packages simples y comprimidos con gzip (nombre, versión, arquitectura);
#    netinst_indexes encuentra los índices binarios de un árbol netinst extraído, nunca los udebs de
#    debian-installer/;
# 2. upgrades_due lista cada paquete de la netinst que packages.tsv lleva en una versión más nueva
#    (el caso krb5 +deb13u1 -> +deb13u2, linux-image-amd64 6.12.117 -> 6.12.118),
#    nunca uno igual o más antiguo, ni un paquete de la netinst que el pool no lleve; un paquete
#    de la netinst que el pool lleva solo en versiones más antiguas hace fallar la compilación nombrándolo;
# 3. upgrade_check simula el safe-upgrade de la instalación (apt-get upgrade --with-new-pkgs
#    --no-install-recommends, pkgsel) de los paquetes de la netinst contra los pools: pasa
#    cuando cada paquete pendiente se actualiza a la versión del pool (se
#    arrastra un nuevo paquete de ABI del kernel; dos paquetes de la netinst en conflicto se simulan de uno en uno), y hace fallar la
#    compilación nombrando el paquete cuando la actualización no puede instalar la versión del pool (una
#    dependencia faltante, un Breaks sobre un paquete de la netinst, una versión ausente del índice del pool).
set -u
d=$(cd "$(dirname "$0")/../.." && pwd)
# shellcheck source=iso/lib/iso-build.sh
. "$d/iso/lib/iso-build.sh"
pass=0 failed=0
ok()  { pass=$((pass + 1)); echo "ok   - $*"; }
bad() { failed=$((failed + 1)); echo "FAIL - $*"; }
W=$(mktemp -d)
trap 'rm -rf "$W"' EXIT

mkdeb() { # mkdeb DIR NAME VERSION [FIELD: VALUE]...
    local dir=$1 n=$2 v=$3 t
    shift 3
    t=$W/build/$n-$v
    mkdir -p "$t/DEBIAN" "$dir"
    {
        echo "Package: $n"; echo "Version: $v"; echo "Architecture: all"
        echo "Maintainer: Test <test@example.invalid>"
        [ $# = 0 ] || printf '%s\n' "$@"
        echo "Description: upgrade_test fixture"
    } > "$t/DEBIAN/control"
    dpkg-deb --root-owner-group -b "$t" "$dir/${n}_${v}_all.deb" >/dev/null
}
index() { (cd "$1" && dpkg-scanpackages -m . > Packages 2>/dev/null); }

# la netinst: sistema base como lo dejan debootstrap y base-installer
net=$W/net
mkdeb "$net" base-files 13.8
mkdeb "$net" libk5crypto3 1.21.3-5+deb13u1
mkdeb "$net" libkrb5-3 1.21.3-5+deb13u1 'Depends: libk5crypto3 (= 1.21.3-5+deb13u1)'
mkdeb "$net" linux-image-6.12.117+deb13-amd64 6.12.117-1
mkdeb "$net" linux-image-amd64 6.12.117-1 'Depends: linux-image-6.12.117+deb13-amd64 (= 6.12.117-1)'
mkdeb "$net" installation-report 2.97
mkdeb "$net" grub-pc 2.12-9 'Conflicts: grub-efi-amd64'
mkdeb "$net" grub-efi-amd64 2.12-9 'Conflicts: grub-pc'
index "$net"
mkdir -p "$W/tree/dists/trixie/main/binary-amd64" "$W/tree/dists/trixie/main/debian-installer/binary-amd64"
gzip -9c "$net/Packages" > "$W/tree/dists/trixie/main/binary-amd64/Packages.gz"
printf 'Package: di-utils\nVersion: 1.0\nArchitecture: amd64\n' | gzip -9c > "$W/tree/dists/trixie/main/debian-installer/binary-amd64/Packages.gz"

# el pool: actualizaciones de seguridad de la base, un kernel nuevo, un paquete sin cambios
pool=$W/pool
mkdeb "$pool" base-files 13.8
mkdeb "$pool" libk5crypto3 1.21.3-5+deb13u2
mkdeb "$pool" libkrb5-3 1.21.3-5+deb13u2 'Depends: libk5crypto3 (= 1.21.3-5+deb13u2)'
mkdeb "$pool" linux-image-6.12.118+deb13-amd64 6.12.118-1
mkdeb "$pool" linux-image-amd64 6.12.118-1 'Depends: linux-image-6.12.118+deb13-amd64 (= 6.12.118-1)'
mkdeb "$pool" grub-efi-amd64 2.12-9+deb13u1 'Conflicts: grub-pc'
index "$pool"
tsv() { # tsv DIR: filas de packages.tsv (nombre, versión, origen, sha256, fuente, versión de la fuente)
    local f
    echo '# packages.tsv fixture (upgrade_test.sh)'
    for f in "$1"/*.deb; do deb_row debian "$f"; done | LC_ALL=C sort
}
tsv "$pool" > "$W/packages.tsv"

# --- 1. lista de la netinst
mapfile -t idx < <(netinst_indexes "$W/tree")
if [ "${#idx[@]}" = 1 ] && [ "${idx[0]}" = "$W/tree/dists/trixie/main/binary-amd64/Packages.gz" ]; then
    ok "netinst_indexes: the binary index only, not debian-installer/"
else bad "netinst_indexes: got ${idx[*]}"; fi
packages_rows "${idx[@]}" > "$W/netinst.tsv"
if [ "$(wc -l < "$W/netinst.tsv")" = 8 ] && grep -qxF "$(printf 'libkrb5-3\t1.21.3-5+deb13u1\tall')" "$W/netinst.tsv" &&
   ! grep -q di-utils "$W/netinst.tsv"; then ok "packages_rows: 8 rows from Packages.gz (name, version, architecture)"
else bad "packages_rows: got"; cat "$W/netinst.tsv"; fi
if [ "$(packages_rows "$net/Packages")" = "$(cat "$W/netinst.tsv")" ]; then ok "packages_rows: plain and gzip'ed index read the same"
else bad "packages_rows: plain index differs"; fi

# --- 2. upgrades_due
upgrades_due "$W/netinst.tsv" "$W/packages.tsv" > "$W/due" 2> "$W/due.err"
want=$(printf '%s\t%s\t%s\n' grub-efi-amd64 2.12-9 2.12-9+deb13u1 libk5crypto3 1.21.3-5+deb13u1 1.21.3-5+deb13u2 \
    libkrb5-3 1.21.3-5+deb13u1 1.21.3-5+deb13u2 linux-image-amd64 6.12.117-1 6.12.118-1)
if [ "$(cat "$W/due")" = "$want" ]; then
    ok "upgrades_due: krb5, linux-image-amd64, grub-efi-amd64 (not base-files, the old kernel ABI package, installation-report)"
else bad "upgrades_due: got"; cat "$W/due" "$W/due.err"; fi
# un pool que lleva un paquete de la netinst solo en una versión más antigua: la instalación conserva la
# versión de la netinst, que la regla 2 del inventario rechaza; la compilación se detiene nombrándolo
printf 'base-files\t13.7\tdebian\t%064d\tbase-files\t13.7\n' 0 > "$W/older.tsv"
if (upgrades_due "$W/netinst.tsv" "$W/older.tsv") > "$W/older.out" 2>&1; then
    bad "upgrades_due: a pool older than the netinst kills the build"; cat "$W/older.out"
elif grep -q 'ERROR: .*base-files 13.8 (pool 13.7)' "$W/older.out"; then
    ok "upgrades_due: a pool older than the netinst kills the build naming base-files ($(grep ERROR "$W/older.out"))"
else bad "upgrades_due: older pool message"; cat "$W/older.out"; fi
# una versión más antigua del pool junto a una más nueva está bien: la más nueva es la pendiente
printf 'base-files\t13.9\tdebian\t%064d\tbase-files\t13.9\n' 0 >> "$W/older.tsv"
if [ "$(upgrades_due "$W/netinst.tsv" "$W/older.tsv" 2>&1)" = "$(printf 'base-files\t13.8\t13.9')" ]; then
    ok "upgrades_due: an older pool version next to a newer one is not an error, the newer one is due"
else bad "upgrades_due: older and newer pool versions"; upgrades_due "$W/netinst.tsv" "$W/older.tsv"; fi

# --- 3. upgrade_check
printf 'deb [trusted=yes] file:%s ./\n' "$pool" > "$W/sources.list"
if (upgrade_check "$W/apt" "$W/due" "$W/sources.list" "$net/Packages") > "$W/u1.log" 2>&1; then
    ok "upgrade_check: every due package upgraded to the pool version ($(grep -c . "$W/due") packages)"
else bad "upgrade_check: good pool"; cat "$W/u1.log"; fi
if grep -q 'grub' "$W/u1.log"; then ok "upgrade_check: the conflicting grub packages are simulated one at a time"
else bad "upgrade_check: conflict handling not reported"; cat "$W/u1.log"; fi

# un pool cuyo nuevo krb5 necesita un paquete que nadie lleva: la actualización lo retiene
bad_pool=$W/badpool
cp -r "$pool" "$bad_pool"
rm -f "$bad_pool"/libkrb5-3_*
mkdeb "$bad_pool" libkrb5-3 1.21.3-5+deb13u2 'Depends: libk5crypto3 (= 1.21.3-5+deb13u2), libmissing1'
index "$bad_pool"
printf 'deb [trusted=yes] file:%s ./\n' "$bad_pool" > "$W/bad.list"
if (upgrade_check "$W/apt2" "$W/due" "$W/bad.list" "$net/Packages") > "$W/u2.log" 2>&1; then
    bad "upgrade_check: a pool version the upgrade cannot install kills the build"
elif grep -q 'libkrb5-3 1.21.3-5+deb13u1 -> 1.21.3-5+deb13u2' "$W/u2.log"; then
    ok "upgrade_check: kills the build naming libkrb5-3 ($(grep ERROR "$W/u2.log" | head -1))"
else bad "upgrade_check: message"; cat "$W/u2.log"; fi
# un pool cuyo nuevo krb5 Breaks un paquete de la netinst del que el pool no tiene versión más nueva: la
# actualización retiene krb5 (nunca elimina un paquete)
br_pool=$W/brpool
cp -r "$pool" "$br_pool"
rm -f "$br_pool"/libkrb5-3_*
mkdeb "$br_pool" libkrb5-3 1.21.3-5+deb13u2 'Depends: libk5crypto3 (= 1.21.3-5+deb13u2)' 'Breaks: installation-report (<< 3)'
index "$br_pool"
printf 'deb [trusted=yes] file:%s ./\n' "$br_pool" > "$W/br.list"
if (upgrade_check "$W/apt4" "$W/due" "$W/br.list" "$net/Packages") > "$W/u4.log" 2>&1; then
    bad "upgrade_check: a pool version kept back by Breaks kills the build"; cat "$W/u4.log"
elif grep -q 'ERROR: .*libkrb5-3 1.21.3-5+deb13u1 -> 1.21.3-5+deb13u2' "$W/u4.log"; then
    ok "upgrade_check: Breaks keep-back kills the build naming libkrb5-3"
else bad "upgrade_check: Breaks message"; cat "$W/u4.log"; fi
# una versión que packages.tsv lista pero el índice del pool no lleva (la lista pendiente dice
# linux-image-amd64 6.12.118-1, el pool no tiene tal estrofa): la actualización nunca la alcanza
nk_pool=$W/nkpool
cp -r "$pool" "$nk_pool"
rm -f "$nk_pool"/linux-image-amd64_*
index "$nk_pool"
printf 'deb [trusted=yes] file:%s ./\n' "$nk_pool" > "$W/nk.list"
if (upgrade_check "$W/apt5" "$W/due" "$W/nk.list" "$net/Packages") > "$W/u5.log" 2>&1; then
    bad "upgrade_check: a due version missing from the pool index kills the build"; cat "$W/u5.log"
elif grep -q 'ERROR: .*linux-image-amd64 6.12.117-1 -> 6.12.118-1' "$W/u5.log"; then
    ok "upgrade_check: a due version missing from the pool index kills the build naming linux-image-amd64"
else bad "upgrade_check: missing index message"; cat "$W/u5.log"; fi
# nada pendiente: pasa sin simular
: > "$W/none"
if (upgrade_check "$W/apt3" "$W/none" "$W/sources.list" "$net/Packages") > /dev/null 2>&1; then ok "upgrade_check: nothing due passes"
else bad "upgrade_check: nothing due"; fi

echo "$pass passed, $failed failed"
[ "$failed" -eq 0 ]
