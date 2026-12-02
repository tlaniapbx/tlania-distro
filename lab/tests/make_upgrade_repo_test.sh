#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# shellcheck disable=SC2015  # ok/bad always return 0
# lab/make-upgrade-repo.sh (entrada de la actualización apt), sin conexión: un paquete de fixture arch-all se
# reconstruye con una versión mayor (estilo dch -l) en un repositorio local firmado con una llave
# desechable, produciendo exactamente los argumentos --local-repo/--keyring/--package/--version de
# lab/pve-apt-upgrade.sh. Verifica la versión, los archivos sin cambios, el changelog y los md5sums,
# los hashes de Packages y Release, ambas firmas (gpgv), que no quede ninguna llave privada, la selección
# de --pool y los rechazos; cuando apt-get está presente, el propio apt lee el repositorio (URI file:,
# directorios de estado en sandbox) y ve la nueva versión como candidata. Necesita dpkg-deb, dpkg y
# gpg (la imagen de CI los tiene; en otro lugar la prueba se omite, bajo GitHub Actions falla).
set -u
# shellcheck source=lab/tests/lib.sh
. "$(dirname "$0")/lib.sh"
T=$LAB_TOP/lab/make-upgrade-repo.sh
for t in dpkg-deb dpkg gpg gpgv; do
    if ! command -v "$t" >/dev/null; then
        if [ -n "${GITHUB_ACTIONS:-}" ]; then bad "$t available"; summary; exit 1; fi
        echo "skip - $t not installed here; the CI image runs this test"
        exit 0
    fi
done

W=$(mktemp -d)
trap 'rm -rf "$W"' EXIT
export TZ=UTC

# mkdeb DIR PKG VERSION ARCH: un paquete pequeño con un archivo de módulo, un changelog y md5sums
mkdeb() {
    local d=$W/src-$2-$3-$4 f
    rm -rf "$d"; mkdir -p "$d/DEBIAN" "$d/var/www/html/modules/agenda" "$d/usr/share/doc/$2"
    printf 'Package: %s\nVersion: %s\nArchitecture: %s\nMaintainer: Lab <lab@example.invalid>\nDescription: fixture\n multi-line description\n' \
        "$2" "$3" "$4" > "$d/DEBIAN/control"
    printf '#!/bin/sh\nexit 0\n' > "$d/DEBIAN/postinst"; chmod 755 "$d/DEBIAN/postinst"
    echo '<?php echo "agenda";' > "$d/var/www/html/modules/agenda/index.php"
    chmod 640 "$d/var/www/html/modules/agenda/index.php"
    printf '%s (%s) trixie; urgency=medium\n\n  * Fixture.\n\n -- Lab <lab@example.invalid>  Mon, 23 Nov 2026 10:00:00 +0000\n' \
        "$2" "$3" | gzip -9n > "$d/usr/share/doc/$2/changelog.Debian.gz"
    ( cd "$d" && find . -path ./DEBIAN -prune -o -type f -printf '%P\n' | sort | xargs md5sum > DEBIAN/md5sums )
    mkdir -p "$1"
    f=$1/${2}_${3}_$4.deb
    dpkg-deb --root-owner-group -b "$d" "$f" >/dev/null
    printf '%s\n' "$f"
}
DEB=$(mkdeb "$W/in" tlania-agenda 1.0.0-1 all)
NEW=1.0.0-1+rc1.upg1
O=$W/o
mur() { "$T" "$@" > "$W/out" 2> "$W/err"; }

[ -x "$T" ] && ok "lab/make-upgrade-repo.sh exists and is executable" || bad "lab/make-upgrade-repo.sh exists and is executable"
mur --out "$O" --deb "$DEB"; rc=$?
[ "$rc" = 0 ] && ok "green: exit 0" || bad "green: exit 0 (rc $rc: $(cat "$W/err"))"
want="--local-repo $O/repo --keyring $O/keyring.pgp --package tlania-agenda --version $NEW"
[ "$(tail -n1 "$W/out" 2>/dev/null)" = "$want" ] && [ "$(cat "$O/upgrade-args.txt" 2>/dev/null)" = "$want" ] &&
    ok "prints and writes exactly the pve-apt-upgrade.sh arguments" || bad "arguments ($(cat "$W/out"))"
N=$O/repo/pool/main/tlania-agenda_${NEW}_all.deb
[ "$(dpkg-deb -f "$N" Version 2>/dev/null)" = "$NEW" ] && dpkg --compare-versions "$NEW" gt 1.0.0-1 &&
    ok "rebuilt package carries $NEW, higher than 1.0.0-1" || bad "rebuilt version ($(dpkg-deb -f "$N" Version 2>&1))"
diff <(dpkg-deb -c "$DEB" | awk '{print $1, $2, $6}') <(dpkg-deb -c "$N" | awk '{print $1, $2, $6}') >/dev/null &&
    ok "same files, owners and modes" || bad "same files, owners and modes"
mkdir -p "$W/x"; dpkg-deb -R "$N" "$W/x"
[ "$(cat "$W/x/var/www/html/modules/agenda/index.php")" = '<?php echo "agenda";' ] && cmp -s "$W/x/DEBIAN/postinst" "$W/src-tlania-agenda-1.0.0-1-all/DEBIAN/postinst" &&
    ok "file contents and maintainer scripts unchanged" || bad "file contents and maintainer scripts unchanged"
[ "$(gzip -dc "$W/x/usr/share/doc/tlania-agenda/changelog.Debian.gz" | head -n1)" = "tlania-agenda ($NEW) tlania-13-testing; urgency=medium" ] &&
    gzip -dc "$W/x/usr/share/doc/tlania-agenda/changelog.Debian.gz" | grep -q '^tlania-agenda (1.0.0-1) trixie' &&
    ok "changelog: one new entry on top of the old one" || bad "changelog ($(gzip -dc "$W/x/usr/share/doc/tlania-agenda/changelog.Debian.gz" 2>&1 | head -3))"
( cd "$W/x" && md5sum --quiet -c DEBIAN/md5sums >/dev/null 2>&1 ) && ok "DEBIAN/md5sums matches the files" || bad "DEBIAN/md5sums matches the files"
D=$O/repo/dists/tlania-13-testing
P=$D/main/binary-amd64/Packages
grep -qx 'Package: tlania-agenda' "$P" && grep -qx "Version: $NEW" "$P" && grep -qx "Filename: pool/main/tlania-agenda_${NEW}_all.deb" "$P" &&
    grep -qx "SHA256: $(sha256sum < "$N" | cut -d' ' -f1)" "$P" && grep -qx "Size: $(stat -c %s "$N")" "$P" &&
    ok "Packages: name, version, file name, size and sha256 of the rebuilt package" || bad "Packages ($(cat "$P" 2>/dev/null))"
cmp -s "$P" <(gzip -dc "$P.gz" 2>/dev/null) && ok "Packages.gz is Packages" || bad "Packages.gz is Packages"
for f in main/binary-amd64/Packages main/binary-amd64/Packages.gz; do
    grep -qx " $(sha256sum < "$D/$f" | cut -d' ' -f1) $(stat -c %s "$D/$f") $f" "$D/Release" &&
        ok "Release lists the sha256 of $f" || bad "Release lists the sha256 of $f"
done
grep -qx 'Suite: tlania-13-testing' "$D/Release" && grep -qx 'Codename: tlania-13-testing' "$D/Release" &&
    ok "Release names the suite" || bad "Release names the suite"
gpgv --keyring "$O/keyring.pgp" "$D/InRelease" >/dev/null 2>&1 && ok "InRelease verifies with keyring.pgp" || bad "InRelease verifies with keyring.pgp"
gpgv --keyring "$O/keyring.pgp" "$D/Release.gpg" "$D/Release" >/dev/null 2>&1 && ok "Release.gpg verifies with keyring.pgp" || bad "Release.gpg verifies"
gpgv --keyring "$O/keyring.pgp" "$D/InRelease" 2>&1 | grep -q 'throwaway' && ok "the key says it is a throwaway lab key" || bad "the key says it is a throwaway lab key"
GNUPGHOME=$W/gh gpg --batch --list-packets "$O/keyring.pgp" 2>/dev/null | grep -q 'secret key packet' &&
    bad "keyring.pgp holds no private key" || ok "keyring.pgp holds no private key"
[ -z "$(find "$O" -name 'private-keys-v1.d' -o -name '*.key' -o -name 'secring*' -o -name 'pubring*')" ] &&
    ok "no gpg home left in DIR" || bad "no gpg home left in DIR ($(find "$O"))"
[ "$(stat -c %a "$O")" = 700 ] && ok "DIR is 0700" || bad "DIR is 0700 ($(stat -c %a "$O"))"
grep -qx "package tlania-agenda 1.0.0-1 -> $NEW" "$O/source.txt" && grep -qx "input-sha256 $(sha256sum < "$DEB" | cut -d' ' -f1)" "$O/source.txt" &&
    ok "source.txt names the input and both versions" || bad "source.txt ($(cat "$O/source.txt"))"
# lo que lab/pve-apt-upgrade.sh verifica antes de iniciar
[ -r "$O/repo/dists/tlania-13-testing/InRelease" ] && ok "the repository has the dists/SUITE/InRelease pve-apt-upgrade.sh needs" || bad "dists/SUITE/InRelease"

# --- dch -l: una segunda reconstrucción del paquete reconstruido incrementa el número del sufijo ----------
mur --out "$W/o2" --deb "$N"; rc=$?
[ "$rc" = 0 ] && [ "$(tail -n1 "$W/out")" = "--local-repo $W/o2/repo --keyring $W/o2/keyring.pgp --package tlania-agenda --version 1.0.0-1+rc1.upg2" ] &&
    ok "a rebuilt package rebuilt again: +rc1.upg2" || bad "+rc1.upg2 (rc $rc: $(cat "$W/out" "$W/err"))"
mur --out "$W/o3" --deb "$DEB" --suffix +lab --suite lab-upgrade; rc=$?
[ "$rc" = 0 ] && [ "$(tail -n1 "$W/out")" = "--local-repo $W/o3/repo --keyring $W/o3/keyring.pgp --package tlania-agenda --version 1.0.0-1+lab1 --suite lab-upgrade" ] &&
    [ -r "$W/o3/repo/dists/lab-upgrade/InRelease" ] && ok "--suffix and --suite: in the version, the layout and the arguments" || bad "--suffix/--suite (rc $rc: $(cat "$W/out" "$W/err"))"

# --- --pool: la versión más alta del paquete ---------------------------------------------
mkdeb "$W/pool/main/t/tlania-agenda" tlania-agenda 1.0.0-2 all >/dev/null
mkdeb "$W/pool/main/t/tlania-agenda" tlania-agenda 1.0.0-10 all >/dev/null
mkdeb "$W/pool/main/t/tlania-other" tlania-other 9.0.0-1 all >/dev/null
mur --out "$W/o4" --pool "$W/pool"; rc=$?
[ "$rc" = 0 ] && grep -qx 'package tlania-agenda 1.0.0-10 -> 1.0.0-10+rc1.upg1' "$W/o4/source.txt" 2>/dev/null &&
    ok "--pool: tlania-agenda by default, its highest version (1.0.0-10 over 1.0.0-2)" || bad "--pool (rc $rc: $(cat "$W/err"))"
mur --out "$W/o5" --pool "$W/pool" --package tlania-other; rc=$?
[ "$rc" = 0 ] && grep -qx 'package tlania-other 9.0.0-1 -> 9.0.0-1+rc1.upg1' "$W/o5/source.txt" 2>/dev/null &&
    ok "--pool --package PKG" || bad "--pool --package (rc $rc: $(cat "$W/err"))"

grep -qx 'Origin: Tlania' "$O/repo/dists/tlania-13-testing/Release" && grep -qx 'Origin: Tlania' "$O/repo/dists/tlania-13-testing/InRelease" &&
    ok "Release and InRelease say Origin: Tlania (the origin the product pin raises)" || bad "Release origin ($(grep -a '^Origin' "$O/repo/dists/tlania-13-testing/Release"))"

# --- rechazos: errores de uso, no se escribe nada -------------------------------------------------
AMD=$(mkdeb "$W/in" tlania-geoip 1.0.0-1 amd64)
refuse() { # NAME WANT-IN-ERR ARGS...
    local n=$1 w=$2; shift 2
    mur "$@"; local rc=$?
    [ "$rc" = 2 ] && grep -q -- "$w" "$W/err" && ok "$n: refused" || bad "$n: refused (rc $rc: $(cat "$W/err"))"
}
refuse "existing --out" exists --out "$O" --deb "$DEB"
refuse "an amd64 package" "not all" --out "$W/r1" --deb "$AMD"
[ ! -e "$W/r1" ] && ok "an amd64 package: no DIR made" || bad "an amd64 package: no DIR made"
refuse "a missing .deb" "readable" --out "$W/r2" --deb "$W/none.deb"
refuse "--deb and --pool" "not both" --out "$W/r3" --deb "$DEB" --pool "$W/pool"
refuse "no input" "--deb FILE or --pool" --out "$W/r4"
refuse "no --out" "--out" --deb "$DEB"
refuse "a package absent from the pool" "no tlania-nope" --out "$W/r5" --pool "$W/pool" --package tlania-nope
refuse "a bad suffix" "--suffix" --out "$W/r6" --deb "$DEB" --suffix 'x;y'
refuse "a bad suite" "--suite" --out "$W/r7" --deb "$DEB" --suite '../x'

# --- el propio apt lee el repositorio (sandbox; URI file:; sin red) -----------------------
if command -v apt-get >/dev/null && command -v apt-cache >/dev/null; then
    A=$W/apt; mkdir -p "$A/sources.d" "$A/state/lists/partial" "$A/cache/archives/partial" "$A/etc/preferences.d" "$A/etc/apt.conf.d"
    printf 'Types: deb\nURIs: file:%s\nSuites: tlania-13-testing\nComponents: main\nSigned-By: %s\n' "$O/repo" "$O/keyring.pgp" > "$A/sources.d/t.sources"
    : > "$A/status"
    aopt=(-o Dir::Etc::SourceList=/dev/null -o Dir::Etc::SourceParts="$A/sources.d" -o Dir::Etc::Parts="$A/etc/apt.conf.d"
          -o Dir::Etc::PreferencesParts="$A/etc/preferences.d" -o Dir::State="$A/state" -o Dir::State::status="$A/status"
          -o Dir::Cache="$A/cache" -o Debug::NoLocking=1 -o APT::Architecture=amd64)
    # como root apt leería el repositorio 0700 como _apt: se conserva root (la fuente file: es local)
    [ "$(id -u)" != 0 ] || aopt+=(-o APT::Sandbox::User=root)
    if apt-get "${aopt[@]}" update > "$A/update.log" 2>&1 && ! grep -qiE '^(W|E):' "$A/update.log"; then
        ok "apt-get update accepts the signed repository (no warning)"
    else
        bad "apt-get update accepts the signed repository ($(tail -5 "$A/update.log"))"
    fi
    apt-cache "${aopt[@]}" policy tlania-agenda 2>/dev/null | grep -q "Candidate: $NEW" &&
        ok "apt sees $NEW as the candidate" || bad "apt candidate ($(apt-cache "${aopt[@]}" policy tlania-agenda 2>&1 | head -4))"
    # el servidor instalado: la versión antigua del pool de la ISO (Origin Tlania) y el pin
    # del producto (src/tlania.pref de tlania-release, iso/deb13/iso-late.sh): o=Tlania en 600, sobre el
    # 500 por omisión. La reconstrucción debe ganar también ahí, por eso su Release dice Origin: Tlania.
    I=$A/iso; mkdir -p "$I/dists/iso/main/binary-amd64"
    cp "$DEB" "$I/old.deb"
    { dpkg-deb -f "$I/old.deb"; printf 'Filename: old.deb\nSize: %s\nSHA256: %s\n\n' "$(stat -c %s "$I/old.deb")" "$(sha256sum < "$I/old.deb" | cut -d' ' -f1)"; } \
        > "$I/dists/iso/main/binary-amd64/Packages"
    printf 'Origin: Tlania\nLabel: Tlania\nSuite: iso\nCodename: iso\nArchitectures: amd64\nComponents: main\n' > "$I/dists/iso/Release"
    printf 'Types: deb\nURIs: file:%s\nSuites: iso\nComponents: main\nTrusted: yes\n' "$I" > "$A/sources.d/iso.sources"
    printf 'Package: *\nPin: release o=Tlania\nPin-Priority: 600\n' > "$A/etc/preferences.d/tlania"
    apt-get "${aopt[@]}" update > "$A/update2.log" 2>&1
    apt-cache "${aopt[@]}" policy tlania-agenda 2>/dev/null | grep -q "Candidate: $NEW" &&
        ok "with the product pin (o=Tlania 600) and the old version from an Origin Tlania source, apt still takes $NEW" ||
        bad "candidate under the product pin ($(apt-cache "${aopt[@]}" policy tlania-agenda 2>&1 | head -8 | paste -sd' '))"
else
    echo "note - apt-get not installed here; the CI image checks the repository with apt"
fi

summary
