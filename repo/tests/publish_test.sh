#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# publish_test.sh: repo/publish.sh builds a signed APT tree with aptly (T16.2, T16.5).
#
# Runs in tlania/deb-build:13 as the unprivileged build user:
#   sudo docker run --rm -v "$PWD:/src/tlania-distro:ro" tlania/deb-build:13 \
#       bash /src/tlania-distro/repo/tests/publish_test.sh
# A throwaway RSA-4096 key (certify-only primary + signing subkey, SHA-512 gpg.conf) is made in a
# mktemp -d GNUPGHOME; CI receives only the secret subkey, so publish.sh runs with a "sec#" home.
# With PUBLISH_TEST_EXPORT=<dir> the final tree and the public keyrings are copied there for
# client_test.sh (clean debian:13 container over local HTTP).
set -u
here=$(cd "$(dirname "$0")" && pwd)
top=$(cd "$here/../.." && pwd)
# shellcheck source=repo/tests/lib.sh
. "$here/lib.sh"
pub=$top/repo/publish.sh
chk=$top/repo/check-key.sh

if [ ! -f "$pub" ]; then
    bad "repo/publish.sh exists"
    summary; exit 1
fi

W=$(mktemp -d)
echo "scratch: $W"
read -r PRI SUB < <(gen_key "$W/full" "$W/pass")
subkey_home "$W/full" "$W/pass" "$SUB" "$W/gnupg"
GNUPGHOME=$W/full gpg --export "$PRI" > "$W/keyring.pgp"
read -r OPRI _ < <(gen_key "$W/other" "$W/other.pass")
GNUPGHOME=$W/other gpg --export "$OPRI" > "$W/other-keyring.pgp"

export GNUPGHOME=$W/gnupg TLANIA_APTLY_ROOT=$W/aptly TLANIA_PUBLISH_ROOT=$W/tree \
    TLANIA_SIGNING_KEY_FPR=$SUB TLANIA_PASSPHRASE_FILE=$W/pass TLANIA_KEYRING=$W/keyring.pgp

mk_fixture "$W/in1" tlania-fx-a 1.0
mk_fixture "$W/in1" tlania-fx-b 1.0
mk_fixture "$W/in2" tlania-fx-a 1.1
mk_fixture "$W/in3" tlania-fx-b 1.1

D=$W/tree/debian/dists
T=$D/tlania-13-testing
fld() { grep -qx "$2" "$1"; }   # exact line in a file
pkgs() { grep -E '^(Package|Version):' "$1" | paste - - | LC_ALL=C sort; }

# --- refusals before anything exists: unknown channel, missing key --------------------------
refuse "unknown channel 'stable' refused" "$pub" stable s0 "$W/in1"
refuse "no arguments refused" "$pub"
refuse "invalid snapshot name refused" "$pub" testing 'bad name' "$W/in1"
refuse "a --skip-signing argument is refused" "$pub" --skip-signing testing s0 "$W/in1"
refuse "missing signing key refused" env TLANIA_SIGNING_KEY_FPR=0123456789ABCDEF0123456789ABCDEF01234567 "$pub" testing s0 "$W/in1"
if [ ! -e "$W/tree/debian" ]; then ok "refusals published nothing"; else bad "refusals published nothing"; fi

# --- an empty tree is a first release only when the caller says so (FX-37) ---------------------
refuse "empty tree without TLANIA_FIRST_RELEASE refused (a failed fetch must not look like a first release)" \
    "$pub" testing s1 "$W/in1"
refuse "empty tree with TLANIA_FIRST_RELEASE=false refused" env TLANIA_FIRST_RELEASE=false "$pub" testing s1 "$W/in1"
refuse "TLANIA_FIRST_RELEASE=yes (not true/false) refused" env TLANIA_FIRST_RELEASE=yes "$pub" testing s1 "$W/in1"
mkdir -p "$W/tree" && touch "$W/tree/.nojekyll"
refuse "a tree holding only .nojekyll is empty: refused without TLANIA_FIRST_RELEASE" "$pub" testing s1 "$W/in1"
if [ ! -e "$W/tree/debian" ] && [ ! -e "$W/tree/release-manifest.txt" ]; then ok "the empty-tree refusals published nothing"
else bad "the empty-tree refusals published nothing"; fi
mkdir -p "$W/junk" && echo x > "$W/junk/index.html"
refuse "a non-empty tree without release-manifest.txt refused, even as first release" \
    env TLANIA_PUBLISH_ROOT="$W/junk" TLANIA_FIRST_RELEASE=true "$pub" testing s1 "$W/in1"

# --- first publication -----------------------------------------------------------------------
if TLANIA_FIRST_RELEASE=true "$pub" testing s1 "$W/in1" > "$W/s1.log" 2>&1; then ok "publish.sh testing s1 (TLANIA_FIRST_RELEASE=true) exits 0"
else bad "publish.sh testing s1 (TLANIA_FIRST_RELEASE=true) exits 0"; tail -20 "$W/s1.log"; fi
refuse "TLANIA_FIRST_RELEASE=true on a published tree refused" env TLANIA_FIRST_RELEASE=true "$pub" testing s1b "$W/in2"
# a later release whose fetch of the published tree came back empty (the FX-37 failure mode)
refuse "a later release into an empty tree is refused" env TLANIA_PUBLISH_ROOT="$W/tree-lost" "$pub" testing s1c "$W/in2"
if [ ! -e "$W/tree-lost/debian" ]; then ok "the refused later release wrote no tree"; else bad "the refused later release wrote no tree"; fi

# tree-level checks shared with tree_check.sh (lib.sh: tree_checks)
tree_checks "$W/tree" "$W/keyring.pgp" "$PRI" s1 "$W/other-keyring.pgp"
check "Sources lists the fixture .dsc" grep -q 'tlania-fx-a_1.0.dsc' "$T/main/source/Sources"
if [ ! -s "$D/tlania-13/main/binary-amd64/Packages" ]; then ok "tlania-13 is empty"; else bad "tlania-13 is empty"; fi
R=$W/tree
S13=$D/tlania-13

# apt client without root, Signed-By the throwaway key, file: transport
apt_env "$W/apt" "file://$R/debian" "$W/keyring.pgp" tlania-13-testing yes
if apt_update "$W/apt"; then ok "apt-get update (sqv) exits 0 with no W:/E: line"
else bad "apt-get update (sqv) exits 0 with no W:/E: line"; cat "$W/apt/update.log"; fi
mkdir -p "$W/src" && rm -f "$W/src"/*
if (cd "$W/src" && APT_CONFIG=$W/apt/apt.conf apt-get source --download-only tlania-fx-a=1.0) > "$W/src.log" 2>&1; then
    ok "apt-get source --download-only tlania-fx-a exits 0"
else bad "apt-get source --download-only tlania-fx-a exits 0"; tail -5 "$W/src.log"; fi
want=$(awk 'BEGIN{RS=""} /^Package: tlania-fx-a\n/ && /\nVersion: 1.0\n/' "$T/main/source/Sources" |
       awk '/^Checksums-Sha256:/{f=1; next} /^[^ ]/{f=0} f && $3 ~ /\.tar\.xz$/ {print $1}')
got=$(sha256sum "$W/src/tlania-fx-a_1.0.tar.xz" 2>/dev/null | cut -d' ' -f1)
if [ -n "$want" ] && [ "$want" = "$got" ]; then ok "downloaded tarball sha256 = Sources"; else bad "downloaded tarball sha256 = Sources ($want / $got)"; fi
pkgs "$T/main/binary-amd64/Packages" > "$W/packages.s1"

# --- second publication keeps the first version ------------------------------------------------
if "$pub" testing s2 "$W/in2" > "$W/s2.log" 2>&1; then ok "publish.sh testing s2 exits 0"
else bad "publish.sh testing s2 exits 0"; tail -20 "$W/s2.log"; fi
check "pool keeps tlania-fx-a 1.0" test -f "$R/debian/pool/main/t/tlania-fx-a/tlania-fx-a_1.0_all.deb"
pkgs "$T/main/binary-amd64/Packages" > "$W/packages.s2"
check "Packages lists tlania-fx-a 1.0" grep -qP 'tlania-fx-a\tVersion: 1.0$' "$W/packages.s2"
check "Packages lists tlania-fx-a 1.1" grep -qP 'tlania-fx-a\tVersion: 1.1$' "$W/packages.s2"
check "InRelease of s2 verifies" gpgv --keyring "$W/keyring.pgp" "$T/InRelease"

# --- rollback restores the previous Packages ---------------------------------------------------
if "$pub" rollback s1 > "$W/rb.log" 2>&1; then ok "publish.sh rollback s1 exits 0"
else bad "publish.sh rollback s1 exits 0"; tail -20 "$W/rb.log"; fi
pkgs "$T/main/binary-amd64/Packages" > "$W/packages.rb"
check "rollback restores the Packages of s1" cmp -s "$W/packages.s1" "$W/packages.rb"
check "InRelease after rollback verifies" gpgv --keyring "$W/keyring.pgp" "$T/InRelease"
check "release-manifest.txt names s1 after rollback" grep -qx 'tlania-13-testing: s1' "$R/release-manifest.txt"
check "the rolled-back package stays in pool (pool is append-only)" test -f "$R/debian/pool/main/t/tlania-fx-a/tlania-fx-a_1.1_all.deb"

# --- a later run with no aptly database (the CI model) -----------------------------------------
rm -rf "$W/aptly"
if "$pub" testing s3 "$W/in3" > "$W/s3.log" 2>&1; then ok "publish.sh testing s3 with a fresh aptly root exits 0"
else bad "publish.sh testing s3 with a fresh aptly root exits 0"; tail -20 "$W/s3.log"; fi
pkgs "$T/main/binary-amd64/Packages" > "$W/packages.s3"
if grep -qP 'tlania-fx-b\tVersion: 1.1$' "$W/packages.s3" && grep -qP 'tlania-fx-a\tVersion: 1.0$' "$W/packages.s3" \
   && grep -qP 'tlania-fx-b\tVersion: 1.0$' "$W/packages.s3"; then ok "s3 keeps every version of the current snapshot and adds the new one"
else bad "s3 keeps every version of the current snapshot and adds the new one"; cat "$W/packages.s3"; fi
if ! grep -qP 'tlania-fx-a\tVersion: 1.1$' "$W/packages.s3"; then ok "a rolled-back version is not brought back by the next run"
else bad "a rolled-back version is not brought back by the next run"; fi
check "InRelease of s3 verifies" gpgv --keyring "$W/keyring.pgp" "$T/InRelease"
check "tlania-13 still verifies after a fresh-database run" gpgv --keyring "$W/keyring.pgp" "$S13/InRelease"
if apt_update "$W/apt"; then ok "apt-get update after s3 exits 0 with no W:/E: line"
else bad "apt-get update after s3"; cat "$W/apt/update.log"; fi

# --- promotion: the same snapshot under tlania-13 ----------------------------------------------
rm -rf "$W/aptly"
if "$pub" promote s1 > "$W/pr.log" 2>&1; then ok "publish.sh promote s1 exits 0"
else bad "publish.sh promote s1 exits 0"; tail -20 "$W/pr.log"; fi
pkgs "$S13/main/binary-amd64/Packages" > "$W/packages.13"
check "tlania-13 lists the packages of s1" cmp -s "$W/packages.s1" "$W/packages.13"
check "tlania-13 InRelease verifies after promotion" gpgv --keyring "$W/keyring.pgp" "$S13/InRelease"
pkgs "$T/main/binary-amd64/Packages" > "$W/packages.t13"
check "testing is untouched by promotion" cmp -s "$W/packages.s3" "$W/packages.t13"

# --- refusals on an existing tree leave it unchanged -------------------------------------------
before=$(tree_sum "$R")
refuse "unknown channel refused on an existing tree" "$pub" unstable s9 "$W/in3"
refuse "missing key refused on an existing tree" env TLANIA_SIGNING_KEY_FPR=0123456789ABCDEF0123456789ABCDEF01234567 "$pub" testing s9 "$W/in3"
refuse "empty GNUPGHOME refused" env GNUPGHOME="$(mktemp -d)" "$pub" testing s9 "$W/in3"
gpgconf --kill gpg-agent   # forget the passphrase cached by the earlier runs
refuse "wrong passphrase refused" env TLANIA_PASSPHRASE_FILE=/dev/null "$pub" testing s9 "$W/in3"
refuse "rollback to an unknown snapshot refused" "$pub" rollback nope
refuse "an existing snapshot name is refused" "$pub" testing s1 "$W/in3"
refuse "aptly root inside the worktree refused" env TLANIA_APTLY_ROOT="$top/repo/aptly-db" "$pub" testing s9 "$W/in3"
after=$(tree_sum "$R")
if [ "$before" = "$after" ]; then ok "refused runs left the tree unchanged (checksum list)"; else bad "refused runs left the tree unchanged"; fi

# --- check-key.sh: the workflow's pre-signing gate ---------------------------------------------
if [ -f "$chk" ]; then
    check "check-key.sh accepts the subkey-only home" "$chk" "$SUB" 90
    refuse "check-key.sh refuses a home with the primary secret key (sec, not sec#)" env GNUPGHOME="$W/full" "$chk" "$SUB" 90
    refuse "check-key.sh refuses another subkey fingerprint" "$chk" 0123456789ABCDEF0123456789ABCDEF01234567 90
    refuse "check-key.sh refuses a subkey expiring within the lead time" "$chk" "$SUB" 1000
else
    bad "repo/check-key.sh exists"
fi

if [ -n "${PUBLISH_TEST_EXPORT:-}" ]; then
    cp -a "$R" "$PUBLISH_TEST_EXPORT/tree"
    cp "$W/keyring.pgp" "$W/other-keyring.pgp" "$PUBLISH_TEST_EXPORT/"
    echo "exported to $PUBLISH_TEST_EXPORT"
fi
gpgconf --kill all 2>/dev/null
for h in full other gnupg; do GNUPGHOME=$W/$h gpgconf --kill all 2>/dev/null; done
summary
