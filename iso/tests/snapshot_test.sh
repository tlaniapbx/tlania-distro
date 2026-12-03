#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# shellcheck disable=SC2015,SC2016  # ok/bad siempre devuelven 0; $ literal en los greps
# snapshot_test.sh: la regla del snapshot de Debian de iso/build-iso.sh. Sin red, sin root, sin
# docker, sin llave OpenPGP. Necesita bash, coreutils (GNU date), awk, python3 (solo verificación de JSON).
#   bash iso/tests/snapshot_test.sh
# 1. Auxiliares de iso/lib/iso-build.sh: snapshot_check (formato, una hora UTC real, no
#    futura), debian_archive, debian_uri/debian_sources (forma de URL de snapshot.debian.org,
#    Check-Valid-Until: no solo con snapshot, el llavero del archivo de Debian como única confianza),
#    sources_archive_note (SOURCES.md) y sbom_archive_note (SPDX creationInfo.comment); el
#    TLANIA_DEBIAN_SNAPSHOT fijado pasa snapshot_check.
# 2. build-iso.sh: una compilación de versión (sin --lab-key) sin --snapshot se rechaza para todo
#    --stage antes de escribir nada, nombrando --snapshot y el pin; --no-snapshot-dev la
#    deja pasar y build.log dice que la compilación no es reproducible; --snapshot se registra en
#    build.log; --snapshot con --no-snapshot-dev, una marca futura y una fecha imposible se
#    rechazan. El modo laboratorio sin --snapshot lo cubre iso/tests/lab_key_test.sh.
set -u
d=$(cd "$(dirname "$0")/../.." && pwd)
pass=0 failed=0
ok()  { pass=$((pass + 1)); echo "ok   - $*"; }
bad() { failed=$((failed + 1)); echo "FAIL - $*"; }
W=$(mktemp -d)
trap 'rm -rf "$W"' EXIT
unset GITHUB_ACTIONS CI
# shellcheck source=iso/lib/iso-build.sh
. "$d/iso/lib/iso-build.sh"
STAMP=20261122T000000Z
EPOCH=$(date -u -d '2026-11-22 00:00:00' +%s)

# --- 1. auxiliares ----------------------------------------------------------------------------
(snapshot_check "$STAMP" "$EPOCH") 2>/dev/null && ok "snapshot_check: $STAMP accepted at that very time" ||
    bad "snapshot_check: $STAMP accepted at that very time"
o=$( (snapshot_check "$STAMP" "$((EPOCH - 1))") 2>&1) && bad "snapshot_check: a stamp one second in the future is refused" ||
    { printf '%s' "$o" | grep -q 'in the future' && ok "snapshot_check: a stamp one second in the future is refused" ||
        bad "snapshot_check: future stamp message ($o)"; }
for s in 20261131T000000Z 20261122T240000Z 20261122T006000Z 20260229T000000Z 20261122T235960Z; do
    o=$( (snapshot_check "$s" "$((EPOCH * 2))") 2>&1) && bad "snapshot_check: $s (no such UTC time) refused" ||
        { printf '%s' "$o" | grep -q 'not a valid UTC time' && ok "snapshot_check: $s (no such UTC time) refused" ||
            bad "snapshot_check: $s message ($o)"; }
done
for s in 2026-11-22 20261122T000000 20261122t000000z '' '20261122T000000Z;x'; do
    o=$( (snapshot_check "$s" "$EPOCH") 2>&1) && bad "snapshot_check: '$s' refused" ||
        { printf '%s' "$o" | grep -q 'must look like 20261121T000000Z' && ok "snapshot_check: malformed '$s' refused" ||
            bad "snapshot_check: '$s' message ($o)"; }
done
PIN=$TLANIA_DEBIAN_SNAPSHOT
[ "$(TLANIA_DEBIAN_SNAPSHOT=20260101T000000Z bash -c '. "$1"; echo "$TLANIA_DEBIAN_SNAPSHOT"' _ "$d/iso/lib/iso-build.sh")" = "$PIN" ] &&
    ok "TLANIA_DEBIAN_SNAPSHOT in the environment does not change the pin" || bad "the environment changes the pin"
(snapshot_check "$TLANIA_DEBIAN_SNAPSHOT") 2>/dev/null &&
    ok "the pinned TLANIA_DEBIAN_SNAPSHOT=$TLANIA_DEBIAN_SNAPSHOT is a valid past stamp" ||
    bad "the pinned TLANIA_DEBIAN_SNAPSHOT=$TLANIA_DEBIAN_SNAPSHOT is a valid past stamp"

[ "$(debian_archive "$STAMP" 20261123T160000Z)" = "snapshot.debian.org $STAMP, differs from the rc pin 20261123T160000Z: development build, not a release build" ] &&
    ok "debian_archive STAMP PIN: flags a stamp other than the rc pin" || bad "debian_archive override ($(debian_archive "$STAMP" 20261123T160000Z))"
[ "$(debian_archive "$STAMP")" = "snapshot.debian.org $STAMP" ] && ok "debian_archive names the snapshot" ||
    bad "debian_archive names the snapshot ($(debian_archive "$STAMP"))"
debian_archive '' | grep -q 'deb.debian.org live mirror, no snapshot (development build, not reproducible)' &&
    ok "debian_archive without a stamp says live mirror, not reproducible" || bad "debian_archive without a stamp"

debian_sources "$STAMP" > "$W/snap.sources"
want=$(printf '%s\n' "https://snapshot.debian.org/archive/debian/$STAMP" "https://snapshot.debian.org/archive/debian-security/$STAMP")
[ "$(sed -n 's/^URIs: //p' "$W/snap.sources")" = "$want" ] &&
    ok "debian_sources STAMP: URIs are snapshot.debian.org/archive/{debian,debian-security}/STAMP" ||
    { bad "debian_sources STAMP: snapshot URI form"; cat "$W/snap.sources"; }
[ "$(sed -n 's/^Suites: //p' "$W/snap.sources" | tr '\n' ' ')" = "trixie trixie-security " ] &&
    ok "debian_sources STAMP: suites trixie and trixie-security" || bad "debian_sources STAMP: suites"
# el Release de trixie no tiene Valid-Until (listas de las rondas 4 y 5: solo Date); el de trixie-security caduca en 7 días
[ "$(grep -c '^Check-Valid-Until: no$' "$W/snap.sources")" -eq 1 ] &&
    awk '/^Suites: trixie-security$/ {s = 1} /^$/ {s = 0} /^Check-Valid-Until: no$/ && s {f = 1} END {exit !f}' "$W/snap.sources" &&
    ok "debian_sources STAMP: Check-Valid-Until: no on the trixie-security stanza only (its Valid-Until passes after a week)" ||
    { bad "debian_sources STAMP: Check-Valid-Until: no on trixie-security only"; cat "$W/snap.sources"; }
[ "$(grep -c '^Signed-By: /usr/share/keyrings/debian-archive-keyring.pgp$' "$W/snap.sources")" -eq 2 ] &&
    ! grep -qiE 'trusted|allow-insecure|allow-weak' "$W/snap.sources" &&
    ok "debian_sources STAMP: signatures still checked against the Debian archive keyring only" ||
    bad "debian_sources STAMP: Signed-By the Debian archive keyring, nothing trusted"
debian_sources '' > "$W/live.sources"
[ "$(sed -n 's/^URIs: //p' "$W/live.sources" | tr '\n' ' ')" = "http://deb.debian.org/debian http://deb.debian.org/debian-security " ] &&
    ! grep -q 'Check-Valid-Until' "$W/live.sources" &&
    ok "debian_sources without a stamp: deb.debian.org, Valid-Until enforced" || bad "debian_sources without a stamp"
[ "$(debian_uri debian-security "$STAMP")" = "https://snapshot.debian.org/archive/debian-security/$STAMP" ] &&
    ok "debian_uri: the prefix check_closure compares every downloaded URI with" || bad "debian_uri with a stamp"

printf '# Código fuente\n\nTexto.\n\n## Paquetes\n\n| a |\n' > "$W/SOURCES.md"
cp "$W/SOURCES.md" "$W/SOURCES-live.md"
sources_archive_note "$W/SOURCES.md" "$STAMP"
awk '/^## Archivo de Debian$/ {a = NR} /^## Paquetes$/ {p = NR} END {exit !(a && p && a < p)}' "$W/SOURCES.md" &&
    grep -qF "snapshot.debian.org en la marca de tiempo \`$STAMP\`" "$W/SOURCES.md" &&
    grep -qF "https://snapshot.debian.org/archive/debian/$STAMP/" "$W/SOURCES.md" &&
    grep -qF "https://snapshot.debian.org/archive/debian-security/$STAMP/" "$W/SOURCES.md" &&
    ok "SOURCES.md: 'Archivo de Debian' before the package table names the snapshot and both archive URLs" ||
    { bad "SOURCES.md snapshot section"; cat "$W/SOURCES.md"; }
cp "$W/SOURCES-live.md" "$W/SOURCES-ov.md"
sources_archive_note "$W/SOURCES-ov.md" "$STAMP" 20261123T160000Z
grep -qF "difiere de la marca fijada de la rc \`20261123T160000Z\`: construcción de desarrollo, no es una versión" "$W/SOURCES-ov.md" &&
    ok "SOURCES.md with a stamp other than the rc pin says it is not a release" || { bad "SOURCES.md override note"; cat "$W/SOURCES-ov.md"; }
sources_archive_note "$W/SOURCES-live.md" ''
grep -q 'deb.debian.org en vivo, sin snapshot: construcción de desarrollo, no reproducible' "$W/SOURCES-live.md" &&
    ok "SOURCES.md without a snapshot says live mirror, not reproducible" || bad "SOURCES.md live section"
printf '# no table\n' > "$W/SOURCES-bad.md"
(sources_archive_note "$W/SOURCES-bad.md" "$STAMP") 2>/dev/null && bad "SOURCES.md without '## Paquetes' is an error" ||
    ok "SOURCES.md without '## Paquetes' is an error, never a silent skip"

h() { printf '%s' "$1" | sha256sum | cut -d' ' -f1; }
{
    printf '# fixture\n'
    printf 'adduser\t3.152\tdebian\t%s\tadduser\t3.152\n' "$(h a)"
} > "$W/packages.tsv"
for m in snap live ov; do
    (cd "$W" && SOURCE_DATE_EPOCH=1795300000 TLANIA_ISO_NAME=t-$m bash "$d/iso/sbom.sh" packages.tsv) >/dev/null 2>&1
    s=''; [ "$m" = live ] || s=$STAMP
    p=''; [ "$m" = ov ] && p=20261123T160000Z
    sbom_archive_note "$W/t-$m.spdx.json" "$s" "$p"
done
if python3 -I - "$W/t-snap.spdx.json" "$STAMP" <<'EOF'
import json, sys
d = json.load(open(sys.argv[1]))
c = d["creationInfo"]["comment"]
s = sys.argv[2]
assert c.startswith("Debian packages: snapshot.debian.org " + s), c
assert "https://snapshot.debian.org/archive/debian/" + s + "/" in c, c
assert "https://snapshot.debian.org/archive/debian-security/" + s + "/" in c, c
assert d["creationInfo"]["created"] == "2026-11-21T22:26:40Z"
EOF
then ok "SBOM: valid JSON, creationInfo.comment names the snapshot and both archive URLs"
else bad "SBOM creationInfo.comment with the snapshot"; fi
python3 -I -c 'import json,sys; c = json.load(open(sys.argv[1]))["creationInfo"]["comment"]; assert "no snapshot (development build, not reproducible)" in c, c' \
    "$W/t-live.spdx.json" 2>/dev/null && ok "SBOM without a snapshot says not reproducible" || bad "SBOM live comment"
python3 -I -c 'import json,sys; c = json.load(open(sys.argv[1]))["creationInfo"]["comment"]; assert "differs from the rc pin 20261123T160000Z: development build, not a release build" in c, c' \
    "$W/t-ov.spdx.json" 2>/dev/null && ok "SBOM with a stamp other than the rc pin says not a release build" || bad "SBOM override comment"

# --- 2. build-iso.sh ---------------------------------------------------------------------------
mkdir -p "$W/repo" "$W/net"
: > "$W/net/debian-13.8.0-amd64-netinst.iso"
bi() { # bi NAME [args...]: build-iso.sh sobre los fixtures vacíos (termina con error a más tardar en la netinst)
    local n=$1; shift
    bash "$d/iso/build-iso.sh" --no-container --repo "$W/repo" --out "$W/out-$n" \
        --netinst "$W/net/debian-13.8.0-amd64-netinst.iso" --cd-keyring "$W/none.gpg" "$@" > "$W/$n.log" 2>&1
}
for st in input closure pool iso; do
    keys=(); [ "$st" = input ] || [ "$st" = closure ] || keys=(--keys "$W/keys")
    bi "nosnap-$st" --stage "$st" "${keys[@]}" && bad "release build without --snapshot (--stage $st) refused" ||
        { grep -q 'a release build needs --snapshot STAMP' "$W/nosnap-$st.log" &&
            grep -qF "TLANIA_DEBIAN_SNAPSHOT=$TLANIA_DEBIAN_SNAPSHOT" "$W/nosnap-$st.log" && [ ! -e "$W/out-nosnap-$st" ] &&
            ok "release build without --snapshot (--stage $st) refused before --out is written, naming the pin" ||
            { bad "release build without --snapshot (--stage $st) refused"; tail -2 "$W/nosnap-$st.log"; }; }
done
bi both --stage input --snapshot "$PIN" --no-snapshot-dev && bad "--snapshot with --no-snapshot-dev refused" ||
    { grep -q 'contradict' "$W/both.log" && [ ! -e "$W/out-both" ] && ok "--snapshot with --no-snapshot-dev refused" ||
        { bad "--snapshot with --no-snapshot-dev refused"; tail -2 "$W/both.log"; }; }
bi both2 --stage input --no-snapshot-dev --snapshot "$PIN" && bad "--no-snapshot-dev with --snapshot (other order) refused" ||
    { grep -q 'contradict' "$W/both2.log" && [ ! -e "$W/out-both2" ] && ok "--no-snapshot-dev before --snapshot refused too" ||
        { bad "--no-snapshot-dev with --snapshot (other order) refused"; tail -2 "$W/both2.log"; }; }
# una compilación de versión toma solo el pin de la rc; otra marca necesita el override explícito de desarrollo
OTHER=20261001T000000Z
bi other --stage input --snapshot "$OTHER" && bad "release --snapshot other than the pin refused" ||
    { grep -q "differs from the rc pin TLANIA_DEBIAN_SNAPSHOT=$PIN" "$W/other.log" && [ ! -e "$W/out-other" ] &&
        ok "release --snapshot $OTHER (not the pin $PIN) refused before --out is written" ||
        { bad "release --snapshot other than the pin refused"; tail -2 "$W/other.log"; }; }
env TLANIA_DEBIAN_SNAPSHOT=$OTHER bash "$d/iso/build-iso.sh" --no-container --repo "$W/repo" --out "$W/out-envpin" \
    --netinst "$W/net/debian-13.8.0-amd64-netinst.iso" --cd-keyring "$W/none.gpg" --stage input --snapshot "$OTHER" > "$W/envpin.log" 2>&1 &&
    bad "TLANIA_DEBIAN_SNAPSHOT in the environment cannot move the pin of build-iso.sh" ||
    { grep -q "differs from the rc pin TLANIA_DEBIAN_SNAPSHOT=$PIN" "$W/envpin.log" &&
        ok "TLANIA_DEBIAN_SNAPSHOT in the environment cannot move the pin of build-iso.sh" ||
        { bad "environment pin"; tail -2 "$W/envpin.log"; }; }
bi override --stage input --snapshot "$OTHER" --snapshot-dev-override
grep -q 'differs from the rc pin' "$W/override.log" && grep -q 'ERROR' "$W/override.log" && ! grep -q 'input not readable' "$W/override.log" &&
    bad "--snapshot-dev-override lets another stamp through" ||
    { grep -qx "build-iso: Debian archive: snapshot.debian.org $OTHER, differs from the rc pin $PIN: development build, not a release build" "$W/out-override/build.log" &&
        ok "--snapshot-dev-override: build proceeds, build.log says it differs from the rc pin, not a release build" ||
        { bad "--snapshot-dev-override recorded in build.log"; tail -3 "$W/override.log"; }; }
bi ovpin --stage input --snapshot "$PIN" --snapshot-dev-override && bad "--snapshot-dev-override with the pin itself refused" ||
    { grep -q 'snapshot-dev-override needs a --snapshot other than' "$W/ovpin.log" && ok "--snapshot-dev-override with the pin itself refused" ||
        { bad "--snapshot-dev-override with the pin refused"; tail -2 "$W/ovpin.log"; }; }
bi ovnone --stage input --snapshot-dev-override && bad "--snapshot-dev-override without --snapshot refused" ||
    { grep -q 'snapshot-dev-override needs a --snapshot other than' "$W/ovnone.log" && ok "--snapshot-dev-override without --snapshot refused" ||
        { bad "--snapshot-dev-override without --snapshot refused"; tail -2 "$W/ovnone.log"; }; }
bi future --stage input --snapshot "$(date -u -d '+2 days' +%Y%m%dT%H%M%SZ)" && bad "a future --snapshot refused" ||
    { grep -q 'in the future' "$W/future.log" && [ ! -e "$W/out-future" ] && ok "a future --snapshot refused" ||
        { bad "a future --snapshot refused"; tail -2 "$W/future.log"; }; }
bi baddate --stage input --snapshot 20261131T000000Z && bad "an impossible --snapshot date refused" ||
    { grep -q 'not a valid UTC time' "$W/baddate.log" && ok "an impossible --snapshot date refused" ||
        { bad "an impossible --snapshot date refused"; tail -2 "$W/baddate.log"; }; }
bi dev --stage input --no-snapshot-dev
grep -q 'a release build needs --snapshot' "$W/dev.log" && bad "--no-snapshot-dev lets a release build through" ||
    { grep -qx 'build-iso: Debian archive: deb.debian.org live mirror, no snapshot (development build, not reproducible)' "$W/out-dev/build.log" &&
        ok "--no-snapshot-dev: build proceeds, build.log records the live mirror as not reproducible" ||
        { bad "--no-snapshot-dev recorded in build.log"; tail -3 "$W/dev.log"; }; }
bi snap --stage input --snapshot "$PIN"
grep -qx "build-iso: Debian archive: snapshot.debian.org $PIN" "$W/out-snap/build.log" &&
    ok "--snapshot PIN: build.log records snapshot.debian.org $PIN" || { bad "--snapshot recorded in build.log"; tail -3 "$W/snap.log"; }
grep -q 'input not readable' "$W/snap.log" && ok "--snapshot: the build goes on to the netinst check" ||
    { bad "--snapshot: the build goes on"; tail -2 "$W/snap.log"; }
# el encabezado de la cerradura, SOURCES.md y el SBOM usan los mismos auxiliares (estático, los pasos necesitan apt)
grep -qF 'echo "# debian: $(debian_archive "$snapshot" "$pin_flag"),' "$d/iso/build-iso.sh" &&
    grep -qF 'sources_archive_note "$st/SOURCES.md" "$snapshot" "$pin_flag"' "$d/iso/build-iso.sh" &&
    grep -qF 'sbom_archive_note "$W/${ISO_NAME%.iso}.spdx.json" "$snapshot" "$pin_flag"' "$d/iso/build-iso.sh" &&
    ok "packages.tsv header, SOURCES.md and the SBOM record the archive through these helpers" ||
    bad "packages.tsv header, SOURCES.md and the SBOM record the archive"
grep -q '^\(debian_uri\|debian_sources\)()' "$d/iso/build-iso.sh" && bad "one debian_sources (iso/lib/iso-build.sh), no copy in build-iso.sh" ||
    ok "one debian_sources (iso/lib/iso-build.sh), no copy in build-iso.sh"

echo "$pass passed, $failed failed"
[ "$failed" -eq 0 ]
