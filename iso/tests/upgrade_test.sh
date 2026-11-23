#!/bin/bash
# upgrade_test.sh: the netinst package list and the base-system upgrade check of
# iso/build-iso.sh (FX-90, FX-91), on fixtures. No network, no root: tiny .deb files built with
# dpkg-deb, flat repositories, apt in an unprivileged state tree (apt_root_init).
# Needs bash, apt, dpkg, dpkg-deb, dpkg-scanpackages, gzip.
#   bash iso/tests/upgrade_test.sh
# 1. packages_rows reads plain and gzip'ed Packages indexes (name, version, architecture);
#    netinst_indexes finds the binary indexes of an extracted netinst tree, never the udebs of
#    debian-installer/;
# 2. upgrades_due lists every netinst package that packages.tsv carries in a newer version
#    (the round 5 case: krb5 +deb13u1 -> +deb13u2, linux-image-amd64 6.12.117 -> 6.12.118),
#    never an equal or older one, nor a netinst package the pool does not carry;
# 3. upgrade_check simulates the install's safe-upgrade (apt-get upgrade --with-new-pkgs
#    --no-install-recommends, pkgsel) of the netinst's packages against the pools: it passes
#    when every due package is upgraded to the pool version (a new kernel ABI package is
#    pulled in; two netinst packages that conflict are simulated one at a time), and kills the
#    build naming the package when the pool's version cannot be installed by the upgrade.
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

# the netinst: base system as debootstrap and base-installer leave it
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

# the pool: security updates of the base, a new kernel, an unchanged package
pool=$W/pool
mkdeb "$pool" base-files 13.8
mkdeb "$pool" libk5crypto3 1.21.3-5+deb13u2
mkdeb "$pool" libkrb5-3 1.21.3-5+deb13u2 'Depends: libk5crypto3 (= 1.21.3-5+deb13u2)'
mkdeb "$pool" linux-image-6.12.118+deb13-amd64 6.12.118-1
mkdeb "$pool" linux-image-amd64 6.12.118-1 'Depends: linux-image-6.12.118+deb13-amd64 (= 6.12.118-1)'
mkdeb "$pool" grub-efi-amd64 2.12-9+deb13u1 'Conflicts: grub-pc'
index "$pool"
tsv() { # tsv DIR: packages.tsv rows (name, version, origin, sha256, source, source version)
    local f
    echo '# packages.tsv fixture (upgrade_test.sh)'
    for f in "$1"/*.deb; do deb_row debian "$f"; done | LC_ALL=C sort
}
tsv "$pool" > "$W/packages.tsv"

# --- 1. netinst list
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
# an older pool version is not an upgrade
printf 'base-files\t13.7\tdebian\t%064d\tbase-files\t13.7\n' 0 > "$W/older.tsv"
if [ -z "$(upgrades_due "$W/netinst.tsv" "$W/older.tsv")" ]; then ok "upgrades_due: an older pool version is not due"
else bad "upgrades_due: older pool version listed"; fi

# --- 3. upgrade_check
printf 'deb [trusted=yes] file:%s ./\n' "$pool" > "$W/sources.list"
if (upgrade_check "$W/apt" "$W/due" "$W/sources.list" "$net/Packages") > "$W/u1.log" 2>&1; then
    ok "upgrade_check: every due package upgraded to the pool version ($(grep -c . "$W/due") packages)"
else bad "upgrade_check: good pool"; cat "$W/u1.log"; fi
if grep -q 'grub' "$W/u1.log"; then ok "upgrade_check: the conflicting grub packages are simulated one at a time"
else bad "upgrade_check: conflict handling not reported"; cat "$W/u1.log"; fi

# a pool whose new krb5 needs a package nobody carries: the upgrade keeps it back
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
# nothing due: passes without simulating
: > "$W/none"
if (upgrade_check "$W/apt3" "$W/none" "$W/sources.list" "$net/Packages") > /dev/null 2>&1; then ok "upgrade_check: nothing due passes"
else bad "upgrade_check: nothing due"; fi

echo "$pass passed, $failed failed"
[ "$failed" -eq 0 ]
