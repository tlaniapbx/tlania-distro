#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# shellcheck disable=SC2015  # ok/bad siempre devuelven 0
# build_inputs_test.sh: la verificación de la entrada netinst de iso/build-iso.sh. Sin red, sin
# root, sin docker: llaves OpenPGP desechables creadas en un GNUPGHOME temporal sustituyen a la llave
# de Debian CD. Necesita bash, gpg, gpgv, sha512sum, dpkg-deb.
#   bash iso/tests/build_inputs_test.sh
# 1. verify_netinst (iso/lib/iso-build.sh) con la llave desechable fijada: el fixture correcto
#    pasa; una línea de SHA512SUMS alterada, una firma de otra llave, el nombre de la ISO ausente de
#    las sumas y un sha512 incorrecto fallan cada uno.
# 2. build-iso.sh --stage input --no-container sobre los mismos fixtures: todos terminan con error
#    antes de descargar cualquier paquete (el pin real rechaza la llave desechable, un
#    archivo alterado falla primero la firma) y nombran el motivo.
# Opcional, cuando están definidos TLANIA_NETINST (netinst oficial con SHA512SUMS{,.sign} a su lado),
# TLANIA_CD_KEYRING y TLANIA_REPO (un directorio de .deb de Tlania): --stage input sobre
# los archivos reales pasa.
set -u
d=$(cd "$(dirname "$0")/../.." && pwd)
pass=0 failed=0
ok()  { pass=$((pass + 1)); echo "ok   - $*"; }
bad() { failed=$((failed + 1)); echo "FAIL - $*"; }

W=$(mktemp -d)
trap 'gpgconf --homedir "$W/gnupg" --kill all 2>/dev/null; rm -rf "$W"' EXIT
export GNUPGHOME=$W/gnupg
mkdir -m 700 "$GNUPGHOME"
gen() { gpg --batch --quiet --passphrase '' --quick-gen-key "$1" ed25519 sign never 2>/dev/null; }
gen 'Test CD key <cd@example.invalid>'
gen 'Other key <other@example.invalid>'
fpr() { gpg --with-colons --list-keys "$1" 2>/dev/null | awk -F: '$1 == "fpr" {print $10; exit}'; }
A=$(fpr cd@example.invalid) B=$(fpr other@example.invalid)
gpg --export "$A" > "$W/cd.gpg"
gpg --export "$A" "$B" > "$W/both.gpg"

iso=debian-13.9.0-amd64-netinst.iso
mkfix() { # mkfix NAME SIGNER [mutation]: directorio de fixture con la ISO, SHA512SUMS, SHA512SUMS.sign
    local f=$W/$1
    mkdir -p "$f"
    head -c 4096 /dev/urandom > "$f/$iso"
    {
        echo "$(head -c 64 /dev/urandom | sha512sum | cut -d' ' -f1)  debian-edu-13.9.0-amd64-netinst.iso"
        [ "${3:-}" = absent ] || echo "$(sha512sum < "$f/$iso" | cut -d' ' -f1)  $iso"
    } > "$f/SHA512SUMS"
    gpg --batch --quiet --yes --local-user "$2" --detach-sign -o "$f/SHA512SUMS.sign" "$f/SHA512SUMS"
    case ${3:-} in
        tampered) sed -i "1s/^[0-9a-f]*/$(printf tampered | sha512sum | cut -d' ' -f1)/" "$f/SHA512SUMS" ;;
        wrongsum) printf x >> "$f/$iso" ;;
    esac
}
mkfix good "$A"
mkfix tampered "$A" tampered
mkfix otherkey "$B"
mkfix absent "$A" absent
mkfix wrongsum "$A" wrongsum
cmp -s "$W/good/SHA512SUMS" "$W/tampered/SHA512SUMS" && bad "fixture: tampered sums differ from the signed text"

# shellcheck source=iso/lib/iso-build.sh
. "$d/iso/lib/iso-build.sh"
v() { (verify_netinst "$2" "$A" "$W/$1/SHA512SUMS" "$W/$1/SHA512SUMS.sign" "$W/$1/$iso") > "$W/$1.log" 2>&1; }
if v good "$W/cd.gpg"; then ok "verify_netinst: good fixture passes"; else bad "verify_netinst: good fixture passes"; cat "$W/good.log"; fi
for c in tampered otherkey absent wrongsum; do
    if v "$c" "$W/both.gpg"; then bad "verify_netinst: $c fails"
    else ok "verify_netinst: $c fails ($(sed 's/^build-iso: ERROR: //' "$W/$c.log" | head -1))"; fi
done
grep -q 'not signed by the pinned' "$W/otherkey.log" && ok "otherkey: rejected by the pin" || bad "otherkey: rejected by the pin"
grep -q 'expected one line' "$W/absent.log" && ok "absent: name not in the signed sums" || bad "absent: name not in the signed sums"
grep -q 'sha512 mismatch' "$W/wrongsum.log" && ok "wrongsum: checksum mismatch" || bad "wrongsum: checksum mismatch"
grep -q 'does not verify' "$W/tampered.log" && ok "tampered: signature fails before the sum is read" || bad "tampered: signature fails before the sum is read"

# --- 2. el script: la etapa input se detiene antes de cualquier descarga
mkdir -p "$W/repo"
PIN=$(sed -n 's/^TLANIA_DEBIAN_SNAPSHOT=//p' "$d/iso/lib/iso-build.sh")  # una compilación de versión toma el pin de la rc
for c in good tampered otherkey absent wrongsum; do
    rm -rf "$W/out-$c"
    bash "$d/iso/build-iso.sh" --no-container --stage input --repo "$W/repo" --out "$W/out-$c" \
        --netinst "$W/$c/$iso" --cd-keyring "$W/both.gpg" --snapshot "$PIN" > "$W/script-$c.log" 2>&1
    rc=$?
    if [ $rc -ne 0 ] && [ ! -e "$W/out-$c/.work/debs" ] && [ ! -e "$W/out-$c/.work/closure.uris" ] &&
       [ ! -e "$W/out-$c/.work/tlania-in" ]; then
        ok "build-iso.sh --stage input, $c fixture: exit $rc before any package download"
    else
        bad "build-iso.sh --stage input, $c fixture: exit $rc before any package download"; tail -3 "$W/script-$c.log"
    fi
done
grep -q 'not signed by the pinned Debian CD key DF9B9C49EAA9298432589D76DA87E80D6294BE9B' "$W/script-good.log" &&
    ok "the script pins the Debian CD key (a throwaway key is refused)" || bad "the script pins the Debian CD key"
grep -q 'does not verify' "$W/script-tampered.log" && ok "the script checks the signature first" || bad "the script checks the signature first"

# --- opcional: las entradas reales
if [ -n "${TLANIA_NETINST:-}" ] && [ -n "${TLANIA_CD_KEYRING:-}" ] && [ -n "${TLANIA_REPO:-}" ]; then
    if bash "$d/iso/build-iso.sh" --no-container --stage input --repo "$TLANIA_REPO" --out "$W/out-real" \
        --netinst "$TLANIA_NETINST" --cd-keyring "$TLANIA_CD_KEYRING" --snapshot "$PIN" \
        > "$W/real.log" 2>&1; then
        ok "real netinst + Tlania packages: --stage input passes ($(grep -o 'netinst verified: [^ ]*' "$W/real.log"))"
    else bad "real netinst + Tlania packages: --stage input passes"; tail -5 "$W/real.log"; fi
else
    echo "skip - real inputs (set TLANIA_NETINST, TLANIA_CD_KEYRING, TLANIA_REPO)"
fi

echo "$pass passed, $failed failed"
[ "$failed" -eq 0 ]
