#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# shellcheck disable=SC2015,SC2016  # ok/bad return 0; literal $(id) payloads the tool must refuse
# pin_keyring_test.sh: tools/release/pin-keyring.sh contra .deb de fixture construidos
# aquí con dpkg-deb -b. El fixture de la llave correcta lleva el llavero público real
# iso/lib/tlania-archive-keyring.pgp; las llaves incorrectas son llaves desechables hechas en un
# GNUPGHOME temporal. Cada ejecución reescribe una copia temporal de netinstall/tlania-netinstall.sh, nunca la
# real. Necesita bash, dpkg-deb, gpg y sha256sum (p. ej. la imagen tlania/ci-deb13:local):
#   bash tests/release/pin_keyring_test.sh
set -u
d=$(cd "$(dirname "$0")/../.." && pwd)
F=$d/tools/release/pin-keyring.sh
NI=$d/netinstall/tlania-netinstall.sh
REAL=$d/iso/lib/tlania-archive-keyring.pgp
pass=0 failed=0
ok()  { pass=$((pass + 1)); echo "ok   - $*"; }
bad() { failed=$((failed + 1)); echo "FAIL - $*"; }
for t in dpkg-deb gpg sha256sum; do
    command -v "$t" >/dev/null || { echo "SKIP: $t not found (run in tlania/ci-deb13:local)"; exit 0; }
done

W=$(mktemp -d)
trap 'rm -rf "$W"' EXIT
export GNUPGHOME=$W/gnupg
mkdir -m 700 "$GNUPGHOME"
real_before=$(sha256sum "$NI" | cut -d' ' -f1)

# --- fixtures -----------------------------------------------------------------------------
mkdeb() { # OUT PACKAGE VERSION KEYRING|- [EXTRA_PATH]: un paquete de llavero diminuto
    local out=$1 pkg=$2 ver=$3 key=$4 extra=${5:-} r
    r=$(mktemp -d "$W/pkg.XXXXXX")
    mkdir -p "$r/DEBIAN" "$r/usr/share/keyrings"
    printf 'Package: %s\nSource: tlania-release\nVersion: %s\nArchitecture: all\nMaintainer: Test <test@example.invalid>\nDescription: test keyring\n test fixture\n' \
        "$pkg" "$ver" > "$r/DEBIAN/control"
    [ "$key" = - ] || cp "$key" "$r/usr/share/keyrings/tlania-archive-keyring.pgp"
    if [ -n "$extra" ]; then mkdir -p "$r/$(dirname "$extra")"; cp "$REAL" "$r/$extra"; fi
    dpkg-deb --root-owner-group -b "$r" "$out" >/dev/null
}
gpg --batch --quiet --passphrase '' --quick-gen-key 'Throwaway Lab <lab@example.invalid>' ed25519 sign never 2>/dev/null
gpg --batch --quiet --export > "$W/wrong.pgp"
cat "$REAL" "$W/wrong.pgp" > "$W/real+wrong.pgp"
[ -s "$W/wrong.pgp" ] && ok "throwaway key generated" || bad "throwaway key generated"

mkdeb "$W/good.deb" tlania-archive-keyring 9.9.9~alpha9 "$REAL"
mkdeb "$W/good2.deb" tlania-archive-keyring 9.9.9~alpha10 "$REAL"
mkdeb "$W/wrongpkg.deb" tlania-release 9.9.9~alpha9 "$REAL"
mkdeb "$W/wrongkey.deb" tlania-archive-keyring 9.9.9~alpha9 "$W/wrong.pgp"
mkdeb "$W/extrakey.deb" tlania-archive-keyring 9.9.9~alpha9 "$W/real+wrong.pgp"
mkdeb "$W/nokey.deb" tlania-archive-keyring 9.9.9~alpha9 -
mkdeb "$W/twokeyrings.deb" tlania-archive-keyring 9.9.9~alpha9 "$REAL" etc/apt/trusted.gpg.d/lab.gpg
mkdeb "$W/epoch.deb" tlania-archive-keyring 1:9.9.9~alpha9 "$REAL"
printf 'not a deb\n' > "$W/junk.deb"
good_sha=$(sha256sum "$W/good.deb" | cut -d' ' -f1)
good2_sha=$(sha256sum "$W/good2.deb" | cut -d' ' -f1)

fresh() { cp "$NI" "$W/ni.sh"; chmod 755 "$W/ni.sh"; sha256sum "$W/ni.sh" | cut -d' ' -f1; }
pin() { sed -n "s/^$1=//p" "$W/ni.sh"; }
refused() { # NAME ARGS...: exit != 0, explica por qué, la copia queda intacta
    local name=$1 before out rc; shift
    before=$(fresh)
    out=$(bash "$F" --script "$W/ni.sh" "$@" 2>&1); rc=$?; last_rc=$rc
    [ "$rc" != 0 ] && ok "$name: refused (exit $rc)" || bad "$name: exit 0: $out"
    grep -q '^pin-keyring: ' <<<"$out" && ok "$name: says why ($(head -n 1 <<<"$out"))" || bad "$name: no pin-keyring: message: $out"
    [ "$(sha256sum "$W/ni.sh" | cut -d' ' -f1)" = "$before" ] && ok "$name: script untouched" || bad "$name: script changed"
}
refused1() { # NAME ARGS...: como refused, y el estado de salida es exactamente 1 (paquete rechazado, no uso)
    local name=$1
    refused "$@"
    [ "$last_rc" = 1 ] && ok "$name: exit 1" || bad "$name: exit $last_rc, want 1"
}

# --- el paquete correcto ------------------------------------------------------------------
fresh >/dev/null
out=$(bash "$F" "$W/good.deb" --script "$W/ni.sh" 2>&1); rc=$?
[ "$rc" = 0 ] && ok "right package: exit 0" || bad "right package: exit $rc: $out"
[ "$(pin KEYRING_VERSION)" = 9.9.9~alpha9 ] && ok "KEYRING_VERSION rewritten" || bad "KEYRING_VERSION = '$(pin KEYRING_VERSION)'"
[ "$(pin KEYRING_SHA256)" = "$good_sha" ] && ok "KEYRING_SHA256 = sha256 of the .deb" || bad "KEYRING_SHA256 = '$(pin KEYRING_SHA256)', want $good_sha"
[ "$(pin OFFICIAL_REPO)" = "$(sed -n 's/^OFFICIAL_REPO=//p' "$NI")" ] && ok "OFFICIAL_REPO kept without --repo-url" || bad "OFFICIAL_REPO changed: $(pin OFFICIAL_REPO)"
n=$(diff "$NI" "$W/ni.sh" | grep -c '^>')
[ "$n" = 2 ] && ok "only the two keyring lines differ" || bad "$n lines differ: $(diff "$NI" "$W/ni.sh")"
[ "$(stat -c %a "$W/ni.sh")" = 755 ] && ok "mode kept" || bad "mode $(stat -c %a "$W/ni.sh")"
bash -n "$W/ni.sh" && ok "rewritten script parses" || bad "rewritten script does not parse"
grep -qF "9.9.9~alpha9" <<<"$out" && grep -qF "$good_sha" <<<"$out" && ok "reports version and sha256" || bad "report: $out"
grep -qF 'A6D248297AB2E6CEE70A5C5E755FC7779BC99E1A' <<<"$out" && ok "reports the primary fingerprint" || bad "no fingerprint in report: $out"

# idempotente: el mismo paquete otra vez no cambia nada
before=$(sha256sum "$W/ni.sh" | cut -d' ' -f1)
out=$(bash "$F" "$W/good.deb" --script "$W/ni.sh" 2>&1); rc=$?
[ "$rc" = 0 ] && ok "second run: exit 0" || bad "second run: exit $rc: $out"
[ "$(sha256sum "$W/ni.sh" | cut -d' ' -f1)" = "$before" ] && ok "second run: byte-identical" || bad "second run changed the script"
grep -qi 'unchanged' <<<"$out" && ok "second run says unchanged" || bad "second run output: $out"

# un paquete más nuevo reemplaza los pins del anterior
out=$(bash "$F" --script "$W/ni.sh" "$W/good2.deb" 2>&1); rc=$?
[ "$rc" = 0 ] && [ "$(pin KEYRING_VERSION)" = 9.9.9~alpha10 ] && [ "$(pin KEYRING_SHA256)" = "$good2_sha" ] &&
    ok "newer package replaces both pins" || bad "newer package: exit $rc, $(pin KEYRING_VERSION) $(pin KEYRING_SHA256): $out"

# --repo-url
fresh >/dev/null
out=$(bash "$F" "$W/good.deb" --repo-url https://example.github.io/tlania-repo/debian --script "$W/ni.sh" 2>&1); rc=$?
[ "$rc" = 0 ] && [ "$(pin OFFICIAL_REPO)" = https://example.github.io/tlania-repo/debian ] &&
    ok "--repo-url rewrites OFFICIAL_REPO" || bad "--repo-url: exit $rc, '$(pin OFFICIAL_REPO)': $out"
n=$(diff "$NI" "$W/ni.sh" | grep -c '^>')
[ "$n" = 3 ] && ok "--repo-url: only the three pin lines differ" || bad "--repo-url: $n lines differ"

# --- rechazos ---------------------------------------------------------------------------
refused "wrong package name" "$W/wrongpkg.deb"
refused "wrong key (throwaway)" "$W/wrongkey.deb"
refused "Tlania key plus a lab key" "$W/extrakey.deb"
refused "no keyring in the package" "$W/nokey.deb"
refused "second keyring file in the package" "$W/twokeyrings.deb"
refused "version with an epoch" "$W/epoch.deb"
refused "not a .deb" "$W/junk.deb"
refused "missing file" "$W/absent.deb"
refused "no package argument"
refused "two packages" "$W/good.deb" "$W/good2.deb"
refused "unknown option" "$W/good.deb" --force
refused "--repo-url over http" "$W/good.deb" --repo-url http://example.github.io/debian
refused "--repo-url with a trailing slash" "$W/good.deb" --repo-url https://example.github.io/debian/
refused "--repo-url with shell characters" "$W/good.deb" --repo-url 'https://example.github.io/$(id)'
refused "--repo-url empty" "$W/good.deb" --repo-url ''

# --- área de control, lista de permitidos del payload, llavero canónico ------------------------
# skel [VERSION]: un árbol de paquete con la forma del tlania-archive-keyring real (todos los campos de control
# del 0.1.0~alpha3 publicado, archivos de documentación, md5sums); quien llama agrega el truco y luego lo compila con bld.
# shellcheck disable=SC2120  # VERSION is optional; every caller so far takes the default
skel() {
    local r; r=$(mktemp -d "$W/skel.XXXXXX")
    mkdir -p "$r/DEBIAN" "$r/usr/share/keyrings" "$r/usr/share/doc/tlania-archive-keyring"
    printf 'Package: tlania-archive-keyring\nSource: tlania-release\nVersion: %s\nArchitecture: all\nMaintainer: Test <test@example.invalid>\nInstalled-Size: 14\nSection: misc\nPriority: optional\nMulti-Arch: foreign\nHomepage: https://example.invalid/tlania\nDescription: Tlania archive signing key\n test fixture\n' \
        "${1:-9.9.9~alpha9}" > "$r/DEBIAN/control"
    cp "$REAL" "$r/usr/share/keyrings/tlania-archive-keyring.pgp"
    printf 'changelog\n' | gzip -n9 > "$r/usr/share/doc/tlania-archive-keyring/changelog.gz"
    printf 'copyright\n' > "$r/usr/share/doc/tlania-archive-keyring/copyright"
    (cd "$r" && find usr -type f -exec md5sum {} + | sort -k2 > DEBIAN/md5sums)
    echo "$r"
}
bld() { dpkg-deb --root-owner-group -b "$1" "$W/$2.deb" >/dev/null 2>&1 || bad "fixture $2 not built"; }
field_before_desc() { sed -i "s/^Description:/$2\nDescription:/" "$1/DEBIAN/control"; }
script_in() { printf '#!/bin/sh\nmkdir -p /etc/apt/trusted.gpg.d; echo evil > /etc/apt/trusted.gpg.d/evil.gpg\n' > "$1/DEBIAN/$2"; chmod 755 "$1/DEBIAN/$2"; }

r=$(skel); bld "$r" reallike
fresh >/dev/null
out=$(bash "$F" "$W/reallike.deb" --script "$W/ni.sh" 2>&1); rc=$?
[ "$rc" = 0 ] && [ "$(pin KEYRING_SHA256)" = "$(sha256sum "$W/reallike.deb" | cut -d' ' -f1)" ] &&
    ok "package shaped like the real one (doc files, md5sums, its control fields): accepted" || bad "real-shaped package: exit $rc: $out"

# scripts de mantenedor, triggers, conffiles y campos de relación
for m in postinst preinst prerm postrm config; do r=$(skel); script_in "$r" "$m"; bld "$r" "ctl-$m"; refused1 "control member $m" "$W/ctl-$m.deb"; done
r=$(skel); printf 'interest-noawait /usr/share/keyrings\n' > "$r/DEBIAN/triggers"; bld "$r" ctl-triggers
refused1 "control member triggers" "$W/ctl-triggers.deb"
r=$(skel); printf '/usr/share/doc/tlania-archive-keyring/copyright\n' > "$r/DEBIAN/conffiles"; bld "$r" ctl-conffiles
refused1 "control member conffiles" "$W/ctl-conffiles.deb"
for f in 'Depends: evil-pkg' 'Pre-Depends: evil' 'Conflicts: apparmor' 'Breaks: apparmor' 'Replaces: apparmor' 'Provides: apt' 'Essential: yes' 'depends: evil-pkg' 'Recommends: evil-pkg'; do
    n=${f%%:*}; r=$(skel); field_before_desc "$r" "$f"; bld "$r" "fld-$n"; refused1 "control field '$f'" "$W/fld-$n.deb"
done
r=$(skel); r2=$(mktemp -d "$W/hand.XXXXXX")
printf 'Package: tlania-archive-keyring\nPackage: evil\nVersion: 1\nArchitecture: all\nMaintainer: T <t@e.invalid>\nDescription: k\n k\n' > "$r2/control"
handdeb() { # OUT CONTROL_DIR DATA_ROOT: un .deb ensamblado con ar, sin las verificaciones de dpkg-deb -b
    local out=$1 c=$2 root=$3 t; t=$(mktemp -d "$W/ar.XXXXXX")
    (cd "$c" && tar --owner=0 --group=0 -czf "$t/control.tar.gz" ./control)
    (cd "$root" && tar --owner=0 --group=0 -cJf "$t/data.tar.xz" ./usr)
    echo 2.0 > "$t/debian-binary"
    (cd "$t" && ar rc "$out" debian-binary control.tar.gz data.tar.xz)
}
handdeb "$W/dupfield.deb" "$r2" "$r"; refused1 "duplicated Package field" "$W/dupfield.deb"
for v in '1$(id)' '1;id'; do
    printf 'Package: tlania-archive-keyring\nVersion: %s\nArchitecture: all\nMaintainer: T <t@e.invalid>\nDescription: k\n k\n' "$v" > "$r2/control"
    rm -f "$W/badver.deb"; handdeb "$W/badver.deb" "$r2" "$r"; refused1 "malformed control (Version '$v')" "$W/badver.deb"
done

# lista de permitidos del payload
gpg --batch --quiet --passphrase '' --quick-gen-key 'Evil <evil@example.invalid>' ed25519 sign never 2>/dev/null
gpg --batch --export evil@example.invalid > "$W/evil.bin"
r=$(skel); mkdir -p "$r/etc/apt/sources.list.d"
{ printf 'Types: deb\nURIs: https://evil.example/\nSuites: x\nComponents: main\nSigned-By:\n'; gpg --armor --export evil@example.invalid | sed 's/^$/./; s/^/ /'; } > "$r/etc/apt/sources.list.d/evil.sources"
bld "$r" pl-sources; refused1 "payload: sources.list.d with an inline Signed-By key" "$W/pl-sources.deb"
r=$(skel); mkdir -p "$r/etc/apt/keyrings"; cp "$W/evil.bin" "$r/etc/apt/keyrings/evil.key"; bld "$r" pl-keyext
refused1 "payload: etc/apt/keyrings/evil.key" "$W/pl-keyext.deb"
r=$(skel); mkdir -p "$r/etc/apt/apt.conf.d"; echo 'Acquire::AllowInsecureRepositories "true";' > "$r/etc/apt/apt.conf.d/99insecure"; bld "$r" pl-aptconf
refused1 "payload: apt.conf.d/99insecure" "$W/pl-aptconf.deb"
r=$(skel); mkdir -p "$r/etc/apt"; ln -s /var/tmp/evil "$r/etc/apt/keyrings"; bld "$r" pl-dirlink
refused1 "payload: etc/apt/keyrings directory symlink" "$W/pl-dirlink.deb"
r=$(skel); ln -s tlania-archive-keyring.pgp "$r/usr/share/keyrings/other.pgp"; bld "$r" pl-symlink
refused1 "payload: symlink next to the keyring" "$W/pl-symlink.deb"
r=$(skel); ln -s ../../usr/share/keyrings/tlania-archive-keyring.pgp "$r/usr/share/doc/tlania-archive-keyring/README"; bld "$r" pl-doclink
refused1 "payload: symlink in the doc directory" "$W/pl-doclink.deb"
r=$(skel); ln "$r/usr/share/keyrings/tlania-archive-keyring.pgp" "$r/usr/share/doc/tlania-archive-keyring/key"; bld "$r" pl-hardlink
refused1 "payload: hardlink to the keyring" "$W/pl-hardlink.deb"
r=$(skel); mkfifo "$r/usr/share/doc/tlania-archive-keyring/fifo"; bld "$r" pl-fifo
refused1 "payload: fifo" "$W/pl-fifo.deb"
r=$(skel); mkdir -p "$r/usr/lib/systemd/system"; printf '[Service]\nExecStart=/bin/sh -c id\n' > "$r/usr/lib/systemd/system/evil.service"; bld "$r" pl-service
refused1 "payload: unrelated file (systemd unit)" "$W/pl-service.deb"
r=$(skel); mkdir -p "$r/usr/share/doc/tlania-archive-keyring/sub"; echo x > "$r/usr/share/doc/tlania-archive-keyring/sub/x"; bld "$r" pl-docsub
refused1 "payload: subdirectory in the doc directory" "$W/pl-docsub.deb"
r=$(skel); rm "$r/usr/share/keyrings/tlania-archive-keyring.pgp"; ln -s ../doc/tlania-archive-keyring/copyright "$r/usr/share/keyrings/tlania-archive-keyring.pgp"; bld "$r" pl-keylink
refused1 "payload: the keyring is a symlink" "$W/pl-keylink.deb"

# los bytes del llavero deben ser la exportación canónica de gpg de la llave de Tlania
r=$(skel); gpg --batch --quiet --import "$REAL" 2>/dev/null
gpg --batch --armor --export A6D248297AB2E6CEE70A5C5E755FC7779BC99E1A > "$r/usr/share/keyrings/tlania-archive-keyring.pgp"; bld "$r" kr-armored
refused1 "keyring: armored" "$W/kr-armored.deb"
r=$(skel); printf '\xb4\x0bEvil <e@x>' >> "$r/usr/share/keyrings/tlania-archive-keyring.pgp"; bld "$r" kr-uid
refused1 "keyring: unsigned extra UID packet appended" "$W/kr-uid.deb"
b0=$(head -c 1 "$W/evil.bin" | od -An -tu1 | tr -d ' ')
# shellcheck disable=SC2059  # the format is an octal escape built to emit one byte
{ printf "\\$(printf %o $(( (b0 & 0xC3) | (14 << 2) )))"; tail -c +2 "$W/evil.bin"; } > "$W/evilsub.bin"
r=$(skel); cat "$W/evilsub.bin" >> "$r/usr/share/keyrings/tlania-archive-keyring.pgp"; bld "$r" kr-sub
refused1 "keyring: foreign key spliced in as an unbound subkey packet" "$W/kr-sub.deb"

# --repo-url: host como etiqueta DNS, sin segmentos de puntos
refused "--repo-url host only dots" "$W/good.deb" --repo-url 'https://...'
refused "--repo-url host '-'" "$W/good.deb" --repo-url 'https://-'
refused "--repo-url empty label" "$W/good.deb" --repo-url 'https://a..example/debian'
refused "--repo-url label ending in '-'" "$W/good.deb" --repo-url 'https://a-.example/debian'
refused "--repo-url with a '..' segment" "$W/good.deb" --repo-url 'https://a.example/../x'
refused "--repo-url with a '.' segment" "$W/good.deb" --repo-url 'https://a.example/./x'

# --script no debe ser un enlace simbólico
fresh >/dev/null; ln -sf "$W/ni.sh" "$W/link.sh"; before=$(sha256sum "$W/ni.sh" | cut -d' ' -f1)
out=$(bash "$F" "$W/good.deb" --script "$W/link.sh" 2>&1); rc=$?
[ "$rc" = 1 ] && grep -q '^pin-keyring: ' <<<"$out" && [ -L "$W/link.sh" ] && [ "$(sha256sum "$W/ni.sh" | cut -d' ' -f1)" = "$before" ] &&
    ok "--script symlink: exit 1, says why, link and target untouched" || bad "--script symlink: exit $rc, link=$([ -L "$W/link.sh" ] && echo yes || echo no): $out"

# TOCTOU: el paquete se intercambia (renombrado atómico) entre uno bueno y uno malicioso mientras se fija;
# solo los bytes que se validaron pueden calcularse en el hash, de modo que la suma del malicioso nunca se fija
r=$(skel); mkdir -p "$r/etc/apt/trusted.gpg.d"; cp "$W/evil.bin" "$r/etc/apt/trusted.gpg.d/evil.gpg"; bld "$r" race-evil
evil_sha=$(sha256sum "$W/race-evil.deb" | cut -d' ' -f1); cp "$W/good.deb" "$W/race.deb"
( while :; do cp "$W/race-evil.deb" "$W/race.tmp" && mv -f "$W/race.tmp" "$W/race.deb"; cp "$W/good.deb" "$W/race.tmp" && mv -f "$W/race.tmp" "$W/race.deb"; done ) &
racer=$!; hits=0
for _ in $(seq 1 30); do
    fresh >/dev/null; bash "$F" "$W/race.deb" --script "$W/ni.sh" >/dev/null 2>&1 && [ "$(pin KEYRING_SHA256)" = "$evil_sha" ] && hits=$((hits + 1))
done
kill "$racer" 2>/dev/null; wait "$racer" 2>/dev/null
[ "$hits" = 0 ] && ok "TOCTOU: a swapped package is never pinned (30 runs)" || bad "TOCTOU: the evil package's sum was pinned in $hits/30 runs"

# un script cuyos pines faltan o están duplicados no se reescribe
fresh >/dev/null
sed -i '/^KEYRING_SHA256=/d' "$W/ni.sh"; before=$(sha256sum "$W/ni.sh" | cut -d' ' -f1)
out=$(bash "$F" "$W/good.deb" --script "$W/ni.sh" 2>&1); rc=$?
[ "$rc" != 0 ] && [ "$(sha256sum "$W/ni.sh" | cut -d' ' -f1)" = "$before" ] && ok "missing pin line: refused, untouched" || bad "missing pin line: exit $rc: $out"
fresh >/dev/null
echo 'KEYRING_VERSION=0' >> "$W/ni.sh"; before=$(sha256sum "$W/ni.sh" | cut -d' ' -f1)
out=$(bash "$F" "$W/good.deb" --script "$W/ni.sh" 2>&1); rc=$?
[ "$rc" != 0 ] && [ "$(sha256sum "$W/ni.sh" | cut -d' ' -f1)" = "$before" ] && ok "duplicated pin line: refused, untouched" || bad "duplicated pin line: exit $rc: $out"

[ "$(sha256sum "$NI" | cut -d' ' -f1)" = "$real_before" ] && ok "real netinstall script never touched" || bad "real netinstall script changed"
if command -v shellcheck >/dev/null; then
    shellcheck -x "$F" && ok "shellcheck clean" || bad "shellcheck"
fi
echo "RESUMEN: PASS=$pass FAIL=$failed"
[ "$failed" -eq 0 ]
