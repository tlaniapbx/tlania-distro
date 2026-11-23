#!/bin/bash
# shellcheck disable=SC2015,SC2016  # ok/bad always return 0; literal $ in fixtures and greps
# lab_key_test.sh: the lab mode of iso/build-iso.sh (--lab-key KEYRING, T19.1b stage 8) and the
# release pins it must leave alone. No network, no root, no docker: throwaway OpenPGP keys made
# in a scratch GNUPGHOME. Needs bash, gpg, gpgv, sha512sum.
#   bash iso/tests/lab_key_test.sh
# 1. lab_key_load (iso/lib/iso-build.sh): a key shaped like the one stage 6 makes (uid with
#    "LAB ONLY" and an address in .invalid, expiry within 31 days, one signing subkey) is
#    accepted and its fingerprints returned; a release-looking uid, a .invalid-less address, a
#    second uid without the marker, no expiry, a long expiry, no signing subkey and two keys in
#    one keyring are each refused.
# 2. lab_iso_name / lab_marker_text: the ISO file name and the /LAB-ONLY.txt marker.
# 3. build-iso.sh without --lab-key: the pinned subkey and archive fingerprint are enforced
#    exactly as before (a throwaway key cannot sign; an environment variable does not switch the
#    lab mode on). With --lab-key: the lab subkey signs, the pinned Debian CD key is still
#    enforced, a non-lab keyring and GITHUB_ACTIONS=true are refused before anything is signed.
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
unset GITHUB_ACTIONS
PW=lab-test-passphrase
g=(gpg --batch --quiet --pinentry-mode loopback --passphrase "$PW")
fpr_of() { gpg --batch --with-colons --list-keys "$1" 2>/dev/null | awk -F: '$1 == "fpr" {print $10; exit}'; }
sub_of() { gpg --batch --with-colons --list-keys "$1" 2>/dev/null | awk -F: '$1 == "sub" && $12 ~ /s/ {s = 1; next} s && $1 == "fpr" {print $10; exit}'; }
# mkkey NAME UID EXPIRY [nosub]: a cert-only primary (+ a signing subkey) exported to $W/NAME.pgp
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
gpg --batch --armor --export "$LAB" > "$W/lab.asc"

# --- 1. lab_key_load
# shellcheck source=iso/lib/iso-build.sh
. "$d/iso/lib/iso-build.sh"
load() { (lab_key_load "$1" && echo "$LAB_KEY_FPR $LAB_SUBKEY_FPR") 2>&1; }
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
o=$(load "$W/missing.pgp") && bad "missing keyring refused" || ok "missing keyring refused"

# --- 2. names and marker
check "lab ISO name" test "$(lab_iso_name tlania-0.1.0-alpha.1-amd64.iso)" = tlania-0.1.0-alpha.1-lab-only-amd64.iso
check "lab volume id differs from the release one and fits 32 chars" \
    test "$LAB_VOLID" != TLANIA-0-1-ALPHA-AMD64 -a "${#LAB_VOLID}" -le 32
case $LAB_VOLID in *LAB*) ok "lab volume id says LAB ($LAB_VOLID)" ;; *) bad "lab volume id says LAB ($LAB_VOLID)" ;; esac
m=$(lab_marker_text "$LAB" "$LABSUB")
check "marker: LAB ONLY, not for distribution, both fingerprints" sh -c '
    printf "%s\n" "$1" | grep -q "LAB ONLY" && printf "%s\n" "$1" | grep -qi "not for distribution" &&
    printf "%s\n" "$1" | grep -q "$2" && printf "%s\n" "$1" | grep -q "$3"' _ "$m" "$LAB" "$LABSUB"

# --- 3. build-iso.sh: pins without --lab-key, lab subkey with it
check "the release subkey pin is unchanged in build-iso.sh" \
    grep -qx 'TLANIA_SUBKEY=F612214267D887A14FCB03FA8FB57350DD0CF4F7' "$d/iso/build-iso.sh"
check "the archive key pin is unchanged in iso-build.sh" \
    grep -qx 'TLANIA_KEY_FPR=A6D248297AB2E6CEE70A5C5E755FC7779BC99E1A' "$d/iso/lib/iso-build.sh"
mkdir -m 700 "$W/keys"
"${g[@]}" --armor --export-secret-subkeys "$LABSUB!" > "$W/keys/tlania-signing-subkey-secret.asc" 2>/dev/null
printf '%s\n' "$PW" > "$W/keys/passphrase.txt"
# netinst fixture signed by a throwaway "CD" key: the real Debian CD pin must still refuse it
"${g[@]}" --quick-gen-key 'Test CD key <cd@example.invalid>' ed25519 sign never 2>/dev/null
gpg --batch --export "$(fpr_of '=Test CD key <cd@example.invalid>')" > "$W/cd.gpg"
mkdir -p "$W/net" "$W/repo"
iso=debian-13.9.0-amd64-netinst.iso
head -c 4096 /dev/urandom > "$W/net/$iso"
echo "$(sha512sum < "$W/net/$iso" | cut -d' ' -f1)  $iso" > "$W/net/SHA512SUMS"
"${g[@]}" --yes --local-user "$(fpr_of '=Test CD key <cd@example.invalid>')" --detach-sign \
    -o "$W/net/SHA512SUMS.sign" "$W/net/SHA512SUMS" 2>/dev/null
b() { # b NAME [args...]: build-iso.sh --stage iso on the fixtures, log in $W/NAME.log
    local n=$1; shift
    bash "$d/iso/build-iso.sh" --no-container --stage iso --repo "$W/repo" --out "$W/out-$n" \
        --keys "$W/keys" --netinst "$W/net/$iso" --cd-keyring "$W/cd.gpg" "$@" > "$W/$n.log" 2>&1
}
b pinned && bad "without --lab-key: a throwaway key cannot sign" ||
    { grep -q 'signing with subkey F612214267D887A14FCB03FA8FB57350DD0CF4F7 failed' "$W/pinned.log" &&
        ok "without --lab-key: the pinned release subkey is required (a throwaway key cannot sign)" ||
        { bad "without --lab-key: pinned subkey message"; tail -3 "$W/pinned.log"; }; }
grep -qE 'LAB ONLY|lab mode' "$W/pinned.log" && bad "without --lab-key: no lab mode in the log" || ok "without --lab-key: no lab mode in the log"
for v in lab_key LAB_KEY TLANIA_LAB_KEY; do
    env "$v=$W/lab.pgp" bash "$d/iso/build-iso.sh" --no-container --stage iso --repo "$W/repo" \
        --out "$W/out-env" --keys "$W/keys" --netinst "$W/net/$iso" --cd-keyring "$W/cd.gpg" \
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
check "lab mode: no ISO, no SHA256SUMS left" test ! -e "$W/out-lab/SHA256SUMS"
b labrel --lab-key "$W/release.pgp" && bad "--lab-key with a release-looking keyring refused" ||
    { grep -q 'LAB ONLY' "$W/labrel.log" && ! grep -q 'netinst' "$W/labrel.log" &&
        ok "--lab-key with a release-looking keyring refused before any input is read" ||
        { bad "--lab-key with a release-looking keyring refused early"; tail -3 "$W/labrel.log"; }; }
GITHUB_ACTIONS=true b gha --lab-key "$W/lab.pgp" && bad "--lab-key refused in GitHub Actions" ||
    { grep -q 'GitHub Actions' "$W/gha.log" && ok "--lab-key refused in GitHub Actions" ||
        { bad "--lab-key refused in GitHub Actions (message)"; tail -3 "$W/gha.log"; }; }
b nolabarg --lab-key && bad "--lab-key without a value refused" || ok "--lab-key without a value refused"

# the layout gate takes the same keyring and refuses a non-lab one before reading the ISO
bash "$d/iso/tests/iso_layout_test.sh" "$W/none.iso" "$W/net/$iso" --lab-key "$W/release.pgp" > "$W/layout.log" 2>&1 &&
    bad "iso_layout_test.sh --lab-key refuses a non-lab keyring" ||
    { grep -q 'LAB ONLY' "$W/layout.log" && ok "iso_layout_test.sh --lab-key refuses a non-lab keyring" ||
        { bad "iso_layout_test.sh --lab-key refuses a non-lab keyring"; tail -3 "$W/layout.log"; }; }

echo "$pass passed, $failed failed"
[ "$failed" -eq 0 ]
