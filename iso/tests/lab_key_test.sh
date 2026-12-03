#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# shellcheck disable=SC2015,SC2016  # ok/bad siempre devuelven 0; $ literal en fixtures y greps
# lab_key_test.sh: el modo laboratorio de iso/build-iso.sh (--lab-key KEYRING, etapa 8) y los
# pines de versión que debe dejar intactos. Sin red, sin root, sin docker: llaves OpenPGP desechables creadas
# en un GNUPGHOME temporal. Necesita bash, gpg, gpgv, sha512sum.
#   bash iso/tests/lab_key_test.sh
# 1. lab_key_load (iso/lib/iso-build.sh): una llave con la forma de la que crea la etapa 6 (uid con
#    "LAB ONLY" y una dirección en .invalid, caducidad dentro de 31 días, una subllave de firma) se
#    acepta y se devuelven sus huellas; un uid con aspecto de versión, una dirección sin .invalid, un
#    segundo uid sin la marca, sin caducidad, una caducidad larga, sin subllave de firma y dos llaves en
#    un mismo llavero se rechazan cada uno.
# 2. lab_iso_name / lab_marker_text: el nombre de archivo de la ISO y la marca /LAB-ONLY.txt.
# 3. build-iso.sh sin --lab-key: la subllave fijada y la huella del archivo se exigen
#    exactamente como antes (una llave desechable no puede firmar; una variable de entorno no activa el
#    modo laboratorio). Con --lab-key: firma la subllave de laboratorio, la llave fijada de Debian CD sigue
#    exigiéndose, y un llavero que no es de laboratorio y GITHUB_ACTIONS=true se rechazan antes de firmar nada.
set -u
d=$(cd "$(dirname "$0")/../.." && pwd)
pass=0 failed=0
ok()  { pass=$((pass + 1)); echo "ok   - $*"; }
bad() { failed=$((failed + 1)); echo "FAIL - $*"; }
check() { local m=$1; shift; if "$@"; then ok "$m"; else bad "$m"; fi; }

W=$(mktemp -d)
trap 'gpgconf --homedir "$W/gnupg" --kill all 2>/dev/null; rm -rf "$W"' EXIT
export GNUPGHOME=$W/gnupg
mkdir -m 700 "$GNUPGHOME"
unset GITHUB_ACTIONS CI
PW=lab-test-passphrase
g=(gpg --batch --quiet --pinentry-mode loopback --passphrase "$PW")
fpr_of() { gpg --batch --with-colons --list-keys "$1" 2>/dev/null | awk -F: '$1 == "fpr" {print $10; exit}'; }
sub_of() { gpg --batch --with-colons --list-keys "$1" 2>/dev/null | awk -F: '$1 == "sub" && $12 ~ /s/ {s = 1; next} s && $1 == "fpr" {print $10; exit}'; }
# mkkey NAME UID EXPIRY [nosub]: una primaria solo de certificación (+ una subllave de firma) exportada a $W/NAME.pgp
mkkey() {
    "${g[@]}" --quick-gen-key "$2" ed25519 cert "$3" 2>/dev/null
    local f
    f=$(fpr_of "=$2")
    [ "${4:-}" = nosub ] || "${g[@]}" --quick-add-key "$f" ed25519 sign "$3" 2>/dev/null
    gpg --batch --export "$f" > "$W/$1.pgp"
}
LABUID='Tlania LAB ONLY from-zero key, never for release <lab-only@tlania.invalid>'
mkkey lab "$LABUID" 14d
LAB=$(fpr_of "=$LABUID") LABSUB=$(sub_of "=$LABUID")
mkkey release 'Tlania archive key <archive@tlania.example>' 14d
mkkey realmail 'Tlania LAB ONLY key <lab-only@tlania.example>' 14d
mkkey never 'Tlania LAB ONLY never expires <never@tlania.invalid>' never
mkkey long 'Tlania LAB ONLY long key <long@tlania.invalid>' 400d
mkkey nosub 'Tlania LAB ONLY no subkey <nosub@tlania.invalid>' 14d nosub
mkkey twouid 'Tlania LAB ONLY two uids <two@tlania.invalid>' 14d
"${g[@]}" --quick-add-uid "$(fpr_of '=Tlania LAB ONLY two uids <two@tlania.invalid>')" \
    'Tlania archive key <archive2@tlania.example>' 2>/dev/null
gpg --batch --export "$(fpr_of '=Tlania LAB ONLY two uids <two@tlania.invalid>')" > "$W/twouid.pgp"
cat "$W/lab.pgp" "$W/long.pgp" > "$W/twokeys.pgp"
mkkey mixed 'LAB ONLY <archive@tlania.example> <x@y.invalid>' 14d
# Llave de versión de sustitución (sus huellas hacen de pines abajo): una llave LAB ONLY que enlaza el
# material de la llave de versión como subllave, a la hora de creación de la llave de versión, lleva la misma
# huella de subllave (gpg --expert --edit-key addkey 13 KEYGRIP + --faked-system-time).
mkkey standin 'Stand-in release <archive@tlania.example>' 14d
SI=$(fpr_of '=Stand-in release <archive@tlania.example>') SISUB=$(sub_of '=Stand-in release <archive@tlania.example>')
cols=$(gpg --batch --with-colons --with-keygrip --list-keys "$SI")
si_grip=$(printf '%s\n' "$cols" | awk -F: '$1 == "pub" {p = 1; next} p && $1 == "grp" {print $10; exit}')
si_ts=$(printf '%s\n' "$cols" | awk -F: '$1 == "pub" {print $6; exit}')
sub_grip=$(printf '%s\n' "$cols" | awk -F: '$1 == "sub" {p = 1; next} p && $1 == "grp" {print $10; exit}')
sub_ts=$(printf '%s\n' "$cols" | awk -F: '$1 == "sub" {print $6; exit}')
bind() { # bind NAME UID GRIP [TS]: primaria LAB ONLY, GRIP enlazado como subllave de firma en TS (sin TS: ahora)
    local f ft=()
    [ -z "${4:-}" ] || ft=(--faked-system-time "$4!")
    "${g[@]}" --faked-system-time "$((${4:-$(date +%s)} - 60))!" --quick-gen-key "$2" ed25519 cert 14d 2>/dev/null
    f=$(fpr_of "=$2")
    # --quick-add-key no acepta un keygrip para ed25519: el menú addkey de --expert sí
    # (13 = llave existente; locale C para que "Q" termine el menú de capacidades)
    printf 'addkey\n13\n%s\nQ\n14d\nsave\n' "$3" | LC_ALL=C LANGUAGE=C "${g[@]}" --expert \
        "${ft[@]}" --command-fd 0 --edit-key "$f" >/dev/null 2>&1
    gpg --batch --export "$f" > "$W/$1.pgp"
}
bind sharesub 'Evil LAB ONLY shared subkey <evil@x.invalid>' "$sub_grip" "$sub_ts"
# el mismo material de subllave de versión enlazado ahora (sin hora simulada): huella nueva, mismo keygrip
bind newts 'Evil LAB ONLY new timestamp <evil3@x.invalid>' "$sub_grip"
bind pinprim 'Evil LAB ONLY pinned primary <evil2@x.invalid>' "$si_grip" "$si_ts"
gpg --batch --armor --export "$LAB" > "$W/lab.asc"

# --- 1. lab_key_load
# shellcheck source=iso/lib/iso-build.sh
. "$d/iso/lib/iso-build.sh"
load() { (lab_key_load "$1" && echo "$LAB_KEY_FPR $LAB_SUBKEY_FPR") 2>&1; }
# con las huellas de sustitución como pines (las reales no se pueden reproducir en una prueba)
# y el llavero público de sustitución como el llavero de versión del que provienen los keygrips
load_si() {
    (TLANIA_KEY_FPR=$SI TLANIA_SUBKEY=$SISUB TLANIA_RELEASE_KEYRING=$W/standin.pgp
     lab_key_load "$1" && echo "$LAB_KEY_FPR $LAB_SUBKEY_FPR") 2>&1
}
gpg --batch --with-colons --show-keys "$W/sharesub.pgp" 2>/dev/null | grep -q "^fpr:*:$SISUB:" &&
    ok "fixture: the shared-subkey key carries the stand-in release subkey $SISUB" ||
    bad "fixture: the shared-subkey key carries the stand-in release subkey"
gpg --batch --with-colons --show-keys "$W/pinprim.pgp" 2>/dev/null | grep -q "^fpr:*:$SI:" &&
    ok "fixture: the pinned-primary key carries the stand-in release primary $SI as a subkey" ||
    bad "fixture: the pinned-primary key carries the stand-in release primary as a subkey"
for k in sharesub pinprim; do
    o=$(load_si "$W/$k.pgp")
    if printf '%s\n' "$o" | grep -q 'holds the pinned release key'; then ok "$k: refused ($(printf '%s' "$o" | sed 's/^build-iso: ERROR: //' | head -1))"
    else bad "$k: refused as holding a pinned release key (got: $o)"; fi
done
o=$(load_si "$W/lab.pgp")
check "with the stand-in pins the plain lab key is still accepted" test "$o" = "$LAB $LABSUB"
nt=$(gpg --batch --with-colons --with-keygrip --show-keys "$W/newts.pgp" 2>/dev/null)
printf '%s\n' "$nt" | grep -q "^grp:*:$sub_grip:" && ! printf '%s\n' "$nt" | grep -q "^fpr:*:$SISUB:" &&
    ok "fixture: newts carries the stand-in subkey material under a new fingerprint" ||
    bad "fixture: newts carries the stand-in subkey material under a new fingerprint"
o=$(load_si "$W/newts.pgp")
printf '%s\n' "$o" | grep -q "holds release key material (keygrip $sub_grip)" &&
    ok "newts: release key material under a new fingerprint refused by keygrip" ||
    bad "newts: refused by keygrip (got: $o)"
# falla cerrado: un llavero de versión que no es la llave fijada rechaza toda llave de laboratorio
o=$( (TLANIA_KEY_FPR=$SI TLANIA_SUBKEY=$SISUB TLANIA_RELEASE_KEYRING=$W/release.pgp; lab_key_load "$W/lab.pgp") 2>&1)
printf '%s\n' "$o" | grep -q 'does not hold the pinned' && ok "a release keyring that is not the pinned key: every lab key refused" ||
    bad "release keyring mismatch fails closed (got: $o)"
o=$( (TLANIA_RELEASE_KEYRING=$W/nonexistent.pgp; lab_key_load "$W/lab.pgp") 2>&1)
printf '%s\n' "$o" | grep -q 'release keyring missing' && ok "a missing release keyring: every lab key refused" ||
    bad "missing release keyring fails closed (got: $o)"
# el llavero de versión incluido es la llave pública fijada (primaria + subllave)
rk=$(gpg --batch --with-colons --show-keys "$d/iso/lib/tlania-archive-keyring.pgp" 2>/dev/null)
printf '%s\n' "$rk" | grep -q '^fpr:*:A6D248297AB2E6CEE70A5C5E755FC7779BC99E1A:' &&
    printf '%s\n' "$rk" | grep -q '^fpr:*:F612214267D887A14FCB03FA8FB57350DD0CF4F7:' &&
    ! grep -q 'PRIVATE\|SECRET' "$d/iso/lib/tlania-archive-keyring.pgp" &&
    [ "$(gpg --batch --with-colons --show-keys "$d/iso/lib/tlania-archive-keyring.pgp" 2>/dev/null | grep -c '^sec')" = 0 ] &&
    ok "iso/lib/tlania-archive-keyring.pgp is the pinned public key, no secret part" ||
    bad "iso/lib/tlania-archive-keyring.pgp is the pinned public key"
out=$(load "$W/lab.pgp")
check "lab key (stage 6 uid, 14 days, signing subkey) accepted, fingerprints returned (got: $out)" \
    test "$out" = "$LAB $LABSUB"
out=$(load "$W/lab.asc")
check "the same key, armored, accepted" test "$out" = "$LAB $LABSUB"
refused() { # refused NAME REASON-REGEX
    local o
    if o=$(load "$W/$1.pgp"); then bad "$1: refused (accepted: $o)"
    elif printf '%s\n' "$o" | grep -qE "$2"; then ok "$1: refused ($(printf '%s' "$o" | head -1 | sed 's/^build-iso: ERROR: //'))"
    else bad "$1: refused for the right reason (got: $o)"; fi
}
refused release 'LAB ONLY'
refused realmail '\.invalid'
refused twouid 'LAB ONLY'
refused never 'expir'
refused long 'expir'
refused nosub 'signing subkey'
refused twokeys 'exactly one'
refused mixed 'exactly one address'
o=$(load "$W/missing.pgp") && bad "missing keyring refused" || ok "missing keyring refused"

# --- 2. nombres y marca
check "lab ISO name" test "$(lab_iso_name tlania-0.1.0-alpha.3-amd64.iso)" = tlania-0.1.0-alpha.3-lab-only-amd64.iso
check "lab volume id differs from the release one and fits 32 chars" \
    test "$LAB_VOLID" != TLANIA-0-1-ALPHA-AMD64 -a "${#LAB_VOLID}" -le 32
case $LAB_VOLID in *LAB*) ok "lab volume id says LAB ($LAB_VOLID)" ;; *) bad "lab volume id says LAB ($LAB_VOLID)" ;; esac
m=$(lab_marker_text "$LAB" "$LABSUB")
check "marker: LAB ONLY, not for distribution, both fingerprints" sh -c '
    printf "%s\n" "$1" | grep -q "LAB ONLY" && printf "%s\n" "$1" | grep -qi "not for distribution" &&
    printf "%s\n" "$1" | grep -q "$2" && printf "%s\n" "$1" | grep -q "$3"' _ "$m" "$LAB" "$LABSUB"

# --- 3. build-iso.sh: pines sin --lab-key, subllave de laboratorio con ella
check "the release subkey pin is unchanged (iso-build.sh, shared with the layout gate)" \
    grep -qx 'TLANIA_SUBKEY=F612214267D887A14FCB03FA8FB57350DD0CF4F7' "$d/iso/lib/iso-build.sh"
check "build-iso.sh never reassigns a pin" \
    sh -c '! grep -nE "(^|[[:space:];])(TLANIA_SUBKEY|TLANIA_KEY_FPR)=" "$1"' _ "$d/iso/build-iso.sh"
check "the archive key pin is unchanged in iso-build.sh" \
    grep -qx 'TLANIA_KEY_FPR=A6D248297AB2E6CEE70A5C5E755FC7779BC99E1A' "$d/iso/lib/iso-build.sh"
mkdir -m 700 "$W/keys"
"${g[@]}" --armor --export-secret-subkeys "$LABSUB!" > "$W/keys/tlania-signing-subkey-secret.asc" 2>/dev/null
printf '%s\n' "$PW" > "$W/keys/passphrase.txt"
# fixture de netinst firmada con una llave "CD" desechable: el pin real de Debian CD debe seguir rechazándola
"${g[@]}" --quick-gen-key 'Test CD key <cd@example.invalid>' ed25519 sign never 2>/dev/null
gpg --batch --export "$(fpr_of '=Test CD key <cd@example.invalid>')" > "$W/cd.gpg"
mkdir -p "$W/net" "$W/repo"
iso=debian-13.9.0-amd64-netinst.iso
head -c 4096 /dev/urandom > "$W/net/$iso"
echo "$(sha512sum < "$W/net/$iso" | cut -d' ' -f1)  $iso" > "$W/net/SHA512SUMS"
"${g[@]}" --yes --local-user "$(fpr_of '=Test CD key <cd@example.invalid>')" --detach-sign \
    -o "$W/net/SHA512SUMS.sign" "$W/net/SHA512SUMS" 2>/dev/null
b() { # b NAME [args...]: build-iso.sh --stage iso sobre los fixtures, registro en $W/NAME.log
    local n=$1; shift
    bash "$d/iso/build-iso.sh" --no-container --stage iso --repo "$W/repo" --out "$W/out-$n" \
        --keys "$W/keys" --netinst "$W/net/$iso" --cd-keyring "$W/cd.gpg" "$@" > "$W/$n.log" 2>&1
}
# una compilación de versión necesita --snapshot (iso/tests/snapshot_test.sh); las de laboratorio corren sin él
SNAP=(--snapshot "$(sed -n 's/^TLANIA_DEBIAN_SNAPSHOT=//p' "$d/iso/lib/iso-build.sh")")  # el pin de la rc
b pinned "${SNAP[@]}" && bad "without --lab-key: a throwaway key cannot sign" ||
    { grep -q 'signing with subkey F612214267D887A14FCB03FA8FB57350DD0CF4F7 failed' "$W/pinned.log" &&
        ok "without --lab-key: the pinned release subkey is required (a throwaway key cannot sign)" ||
        { bad "without --lab-key: pinned subkey message"; tail -3 "$W/pinned.log"; }; }
grep -qE 'LAB ONLY|lab mode' "$W/pinned.log" && bad "without --lab-key: no lab mode in the log" || ok "without --lab-key: no lab mode in the log"
for v in lab_key LAB_KEY TLANIA_LAB_KEY; do
    env "$v=$W/lab.pgp" bash "$d/iso/build-iso.sh" --no-container --stage iso --repo "$W/repo" \
        --out "$W/out-env" --keys "$W/keys" --netinst "$W/net/$iso" --cd-keyring "$W/cd.gpg" "${SNAP[@]}" \
        > "$W/env.log" 2>&1 && bad "environment $v does not enable the lab mode" ||
        { grep -q 'signing with subkey F612214267D887A14FCB03FA8FB57350DD0CF4F7 failed' "$W/env.log" &&
            ok "environment $v does not enable the lab mode (pin still enforced)" ||
            bad "environment $v does not enable the lab mode"; }
done
b lab --lab-key "$W/lab.pgp" && bad "lab mode: the throwaway Debian CD key is still refused" ||
    { if grep -q 'signing with subkey' "$W/lab.log"; then bad "lab mode: the lab subkey signs"; tail -3 "$W/lab.log"
      else ok "lab mode: the lab subkey $LABSUB passes the signing probe"; fi
      grep -q 'not signed by the pinned Debian CD key DF9B9C49EAA9298432589D76DA87E80D6294BE9B' "$W/lab.log" &&
          ok "lab mode: the Debian CD key pin is still enforced" ||
          { bad "lab mode: the Debian CD key pin is still enforced"; tail -3 "$W/lab.log"; }; }
grep -q 'LAB ONLY' "$W/lab.log" && ok "lab mode announced in build.log" || bad "lab mode announced in build.log"
check "lab mode: no ISO, no SHA256SUMS left" test ! -e "$W/out-lab/SHA256SUMS" -a ! -e "$W/out-lab/lab-only-SHA256SUMS"
b labrel --lab-key "$W/release.pgp" && bad "--lab-key with a release-looking keyring refused" ||
    { grep -q 'LAB ONLY' "$W/labrel.log" && ! grep -q 'netinst' "$W/labrel.log" &&
        ok "--lab-key with a release-looking keyring refused before any input is read" ||
        { bad "--lab-key with a release-looking keyring refused early"; tail -3 "$W/labrel.log"; }; }
for e in GITHUB_ACTIONS=true GITHUB_ACTIONS=1 CI=true CI=TRUE; do
    env "$e" bash "$d/iso/build-iso.sh" --no-container --stage iso --repo "$W/repo" --out "$W/out-ci" \
        --keys "$W/keys" --netinst "$W/net/$iso" --cd-keyring "$W/cd.gpg" --lab-key "$W/lab.pgp" > "$W/ci.log" 2>&1 &&
        bad "--lab-key refused with $e" ||
        { grep -q 'refused under GitHub Actions or CI' "$W/ci.log" && ok "--lab-key refused with $e" ||
            { bad "--lab-key refused with $e (message)"; tail -3 "$W/ci.log"; }; }
done
b nolabarg --lab-key && bad "--lab-key without a value refused" || ok "--lab-key without a value refused"
b emptylab --lab-key '' && bad "--lab-key '' refused" ||
    { grep -q 'an empty value is refused' "$W/emptylab.log" && ! grep -q 'F612214267D887A14FCB03FA8FB57350DD0CF4F7' "$W/emptylab.log" &&
        ok "--lab-key '' refused (no silent fall-back to the release mode)" ||
        { bad "--lab-key '' refused"; tail -3 "$W/emptylab.log"; }; }
# las salidas de laboratorio nunca comparten nombre ni directorio con las de versión
check "lab mode: build log is lab-only-build.log, no build.log" \
    test -s "$W/out-lab/lab-only-build.log" -a ! -e "$W/out-lab/build.log"
for f in SHA256SUMS packages.tsv tlania-0.1.0-alpha.3-amd64.iso; do
    rm -rf "$W/out-mixed"; mkdir -p "$W/out-mixed"; : > "$W/out-mixed/$f"
    b mixedout --out "$W/out-mixed" --lab-key "$W/lab.pgp"
    grep -q "holds the release" "$W/mixedout.log" && ! grep -q 'signing' "$W/mixedout.log" &&
        ok "lab mode: an --out holding the release $f is refused before signing" ||
        { bad "lab mode: an --out holding the release $f is refused"; tail -2 "$W/mixedout.log"; }
done
for f in LAB-ONLY.txt lab-only-SHA256SUMS tlania-0.1.0-alpha.3-lab-only-amd64.iso; do
    rm -rf "$W/out-mixed"; mkdir -p "$W/out-mixed"; : > "$W/out-mixed/$f"
    b mixedrel --out "$W/out-mixed" "${SNAP[@]}"
    grep -q "holds the lab" "$W/mixedrel.log" && ok "release mode: an --out holding the lab $f is refused" ||
        { bad "release mode: an --out holding the lab $f is refused"; tail -2 "$W/mixedrel.log"; }
done

# la compuerta de estructura recibe el mismo llavero y rechaza uno que no es de laboratorio antes de leer la ISO
bash "$d/iso/tests/iso_layout_test.sh" "$W/none.iso" "$W/net/$iso" --lab-key "$W/release.pgp" > "$W/layout.log" 2>&1 &&
    bad "iso_layout_test.sh --lab-key refuses a non-lab keyring" ||
    { grep -q 'LAB ONLY' "$W/layout.log" && ok "iso_layout_test.sh --lab-key refuses a non-lab keyring" ||
        { bad "iso_layout_test.sh --lab-key refuses a non-lab keyring"; tail -3 "$W/layout.log"; }; }

echo "$pass passed, $failed failed"
[ "$failed" -eq 0 ]
