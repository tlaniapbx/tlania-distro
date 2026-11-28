#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# publish.sh: build and sign the Tlania APT repository tree with aptly (T16.2, D35).
#
# Usage:
#   publish.sh testing  <snapshot> <dir-with-artifacts>   new snapshot -> tlania-13-testing
#   publish.sh promote  <snapshot>                        same snapshot -> tlania-13 (not used in the alpha, D21)
#   publish.sh rollback <snapshot>                        tlania-13-testing back to an earlier snapshot
#
# Environment (all required; none may point inside this worktree):
#   TLANIA_APTLY_ROOT       aptly rootDir (database + aptly's own pool); may be new on every run
#   TLANIA_PUBLISH_ROOT     the published tree (content of the repository site)
#   TLANIA_SIGNING_KEY_FPR  40-hex fingerprint of the signing subkey
#   TLANIA_PASSPHRASE_FILE  passphrase of that subkey (mode 0600, inside GNUPGHOME in CI)
#   TLANIA_KEYRING          public keyring as shipped by tlania-archive-keyring (binary or armored)
#   GNUPGHOME               holds the secret signing subkey; gpg.conf with the SHA-512 lines
# Optional:
#   TLANIA_FIRST_RELEASE    true only for the very first publication: the one case in which
#                           TLANIA_PUBLISH_ROOT may be empty (testing only). Default false: an
#                           empty tree is refused, and true is refused on a published tree.
#
# State between runs: the aptly database is not needed. Each run rebuilds the local repository
# from the files of the current snapshot (listed in the signed manifests/<snapshot>.txt of the
# published tree, every checksum verified) plus the new artifacts, so every earlier version stays
# installable and a rolled-back version does not come back. The pool is append-only: aptly
# cleanup is never run, nothing published is deleted.
#
# aptly 1.6.1 passes "--digest-algo SHA256" to gpg itself, so aptly publishes unsigned
# (-skip-signing) and this script signs every Release it touched with SHA-512 (InRelease
# clearsigned + Release.gpg detached), the form tested in S-KEY. There is no option to skip
# signing: a run that cannot sign stops before it writes anything.
set -euo pipefail

TESTING=tlania-13-testing
STABLE=tlania-13
ORIGIN=Tlania
LABEL=Tlania
ENDPOINT=filesystem:tlania:debian

here=$(cd "$(dirname "$0")" && pwd)
top=$(cd "$here/.." && pwd)

die() { echo "publish.sh: $*" >&2; exit 1; }
log() { echo "publish.sh: $*"; }
usage() {
    sed -n '4,7p' "$0" | sed 's/^# \{0,1\}//' >&2
    exit 2
}

# --- arguments --------------------------------------------------------------------------------
[ $# -ge 2 ] || usage
cmd=$1 snap=$2 in=${3:-}
case $cmd in
    testing) [ $# -eq 3 ] || usage; [ -d "$in" ] || die "artifact directory not found: $in" ;;
    promote | rollback) [ $# -eq 2 ] || usage ;;
    *) die "unknown channel or command '$cmd' (testing, promote, rollback)" ;;
esac
[[ $snap =~ ^[A-Za-z0-9][A-Za-z0-9._+~-]{0,99}$ ]] || die "invalid snapshot name '$snap'"
[ "$snap" != empty ] || die "'empty' is reserved for the empty $STABLE suite"

# --- environment ------------------------------------------------------------------------------
for v in TLANIA_APTLY_ROOT TLANIA_PUBLISH_ROOT TLANIA_SIGNING_KEY_FPR TLANIA_PASSPHRASE_FILE TLANIA_KEYRING GNUPGHOME; do
    [ -n "${!v:-}" ] || die "$v is not set"
done
FPR=$(echo "$TLANIA_SIGNING_KEY_FPR" | tr -d ' ' | tr '[:lower:]' '[:upper:]')
[[ $FPR =~ ^[0-9A-F]{40}$ ]] || die "TLANIA_SIGNING_KEY_FPR is not a 40-hex fingerprint"
[ -r "$TLANIA_PASSPHRASE_FILE" ] || die "passphrase file not readable"
[ -s "$TLANIA_KEYRING" ] || die "public keyring not found: $TLANIA_KEYRING"
FIRST=${TLANIA_FIRST_RELEASE:-false}
abs() { realpath -m -- "$1"; }
ROOT=$(abs "$TLANIA_PUBLISH_ROOT")
ADB=$(abs "$TLANIA_APTLY_ROOT")
for p in "$ROOT" "$ADB"; do
    case "$p/" in "$top/"*) die "$p is inside the worktree ($top)" ;; esac
    case $p in *[\"\\]*) die "unsupported character in path $p" ;; esac
done
[ "$ROOT" != "$ADB" ] || die "TLANIA_APTLY_ROOT and TLANIA_PUBLISH_ROOT must differ"

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

gpgs() { # sign with the subkey only ("!"), SHA-512 whatever gpg.conf says
    gpg --batch --yes --quiet --pinentry-mode loopback --passphrase-file "$TLANIA_PASSPHRASE_FILE" \
        --digest-algo SHA512 --local-user "${FPR}!" "$@"
}
verify() { # <sig> [data]: only the public keyring given (dearmored copy) decides
    gpgv --keyring "$tmp/keyring.pgp" "$@" >/dev/null 2>&1
}

# --- key preflight: nothing is written unless the subkey signs and the keyring verifies it ------
case $(head -c 36 "$TLANIA_KEYRING" | tr -d '\000') in
    "-----BEGIN PGP PUBLIC KEY BLOCK-----") gpg --dearmor < "$TLANIA_KEYRING" > "$tmp/keyring.pgp" ;;
    -----BEGIN*) die "TLANIA_KEYRING is not a public keyring" ;;
    *) cp "$TLANIA_KEYRING" "$tmp/keyring.pgp" ;;
esac
if gpg --batch --list-packets "$tmp/keyring.pgp" 2>/dev/null | grep -qE '^:secret (sub)?key packet:'; then
    die "TLANIA_KEYRING contains secret key material"
fi
echo "tlania publish preflight" > "$tmp/probe"
gpgs --detach-sign -o "$tmp/probe.sig" "$tmp/probe" 2>/dev/null || die "cannot sign with subkey $FPR (missing key or wrong passphrase)"
verify "$tmp/probe.sig" "$tmp/probe" || die "the public keyring does not verify signatures of $FPR"
gpg --list-packets "$tmp/probe.sig" 2>/dev/null | grep -q 'digest algo 10' || die "signature is not SHA-512"

# --- published state: trusted only through the signed release manifest ------------------------
# An empty tree (nothing but .nojekyll) is a first release only when the caller says so: a fetch
# of the published tree that failed must never look like a first release (FX-37).
MAN=$ROOT/release-manifest.txt
cur_testing="" cur_stable=""
case $FIRST in true | false) ;; *) die "TLANIA_FIRST_RELEASE must be true or false (got '$FIRST')" ;; esac
if [ -n "$(find "$ROOT" -mindepth 1 -maxdepth 1 ! -name .nojekyll -print -quit 2>/dev/null)" ]; then
    [ "$FIRST" = false ] || die "TLANIA_FIRST_RELEASE=true but $ROOT already holds a published tree"
    verify "$MAN.asc" "$MAN" || die "release-manifest.txt missing or its signature does not verify; refusing to build on this tree"
    cur_testing=$(sed -n "s/^$TESTING: //p" "$MAN")
    cur_stable=$(sed -n "s/^$STABLE: //p" "$MAN")
elif [ "$cmd" != testing ] || [ "$FIRST" != true ]; then
    die "the published tree $ROOT is empty: a later release never starts from an empty tree; set TLANIA_FIRST_RELEASE=true only for the first release (testing)"
fi

manifest_files() { # <snapshot>: pool files of a published snapshot (signature and checksums verified)
    local m=$ROOT/manifests/$1.txt
    if [ ! -f "$m" ] || ! verify "$m.asc" "$m"; then die "no signed manifest for snapshot '$1'"; fi
    (cd "$ROOT/debian" && grep -E '^[0-9a-f]{64}  pool/' "$m" | sha256sum -c --quiet --strict) >&2 ||
        die "pool files of snapshot '$1' do not match its manifest"
    grep -E '^[0-9a-f]{64}  pool/' "$m" | cut -c67- | sed "s|^|$ROOT/debian/|"
}

case $cmd in
    testing)
        [ ! -e "$ROOT/manifests/$snap.txt" ] || die "snapshot '$snap' was already published"
        n=$(find "$in" -type f \( -name '*.deb' -o -name '*.dsc' \) | wc -l)
        [ "$n" -gt 0 ] || die "no .deb or .dsc in $in"
        ;;
    promote | rollback)
        manifest_files "$snap" > "$tmp/restore.list"
        ;;
esac

# --- aptly ------------------------------------------------------------------------------------
mkdir -p "$ADB" "$ROOT"
sed -e "s|@APTLY_ROOT@|$ADB|" -e "s|@PUBLISH_ROOT@|$ROOT|" "$here/aptly.conf" > "$tmp/aptly.conf"
A() { aptly -config="$tmp/aptly.conf" "$@"; }

have_snapshot() { A snapshot list -raw 2>/dev/null | grep -xF -- "$1" >/dev/null; }
is_published() { A publish list -raw 2>/dev/null | grep -xF "filesystem:tlania:debian $1" >/dev/null; }

# repo_from <repo> <file-list>: a fresh local repository holding exactly those files
repo_from() {
    if A repo show "$1" >/dev/null 2>&1; then A repo drop -force "$1" >/dev/null; fi
    A repo create -distribution="$TESTING" -component=main "$1" >/dev/null
    if [ -s "$2" ]; then
        grep -E '\.(deb|dsc)$' "$2" | xargs -r -d '\n' aptly -config="$tmp/aptly.conf" repo add "$1" >/dev/null
    fi
}

# restore_snapshot <snapshot> <file-list>: recreate a published snapshot when the database is new
restore_snapshot() {
    have_snapshot "$1" && return 0
    repo_from "restore-$1" "$2"
    A snapshot create "$1" from repo "restore-$1" >/dev/null
    A repo drop -force "restore-$1" >/dev/null
}

sign_suite() {
    local d=$ROOT/debian/dists/$1
    rm -f "$d/InRelease" "$d/Release.gpg"
    gpgs --clearsign -o "$d/InRelease" "$d/Release"
    gpgs --armor --detach-sign -o "$d/Release.gpg" "$d/Release"
    if ! verify "$d/InRelease" || ! verify "$d/Release.gpg" "$d/Release"; then die "signature of $1 does not verify"; fi
}

# write_manifest <snapshot> <suite>: pool files referenced by the suite's indices, signed
write_manifest() {
    local m=$ROOT/manifests/$1.txt d=$ROOT/debian/dists/$2/main
    [ -e "$m" ] && return 0
    mkdir -p "$ROOT/manifests"
    {
        awk '/^Filename: / {print $2}' "$d/binary-amd64/Packages"
        awk '/^Directory: / {dir = $2} /^Checksums-Sha256:/ {f = 1; next} /^[^ ]/ {f = 0} f && NF == 3 {print dir "/" $3}' \
            "$d/source/Sources"
    } | LC_ALL=C sort -u > "$tmp/files"
    {
        echo "# Tlania APT snapshot manifest (repo/publish.sh): pool files of one snapshot,"
        echo "# paths relative to debian/. Signed with the repository signing subkey."
        echo "Snapshot: $1"
        (cd "$ROOT/debian" && xargs -r -d '\n' sha256sum < "$tmp/files")
    } > "$m"
    gpgs --armor --detach-sign -o "$m.asc" "$m"
}

# publish_suite <suite> <snapshot>
publish_suite() {
    if is_published "$1"; then
        A publish switch -skip-signing -skip-cleanup "$1" "$ENDPOINT" "$2" >/dev/null
    else
        A publish snapshot -distribution="$1" -origin="$ORIGIN" -label="$LABEL" -architectures=amd64,source \
            -skip-signing "$2" "$ENDPOINT" >/dev/null
    fi
    sign_suite "$1"
    write_manifest "$2" "$1"
    log "$1 -> snapshot $2"
}

case $cmd in
    testing)
        have_snapshot "$snap" && die "snapshot '$snap' already exists in the aptly database"
        : > "$tmp/current.list"
        [ -z "$cur_testing" ] || manifest_files "$cur_testing" > "$tmp/current.list"
        [ -z "$cur_testing" ] || restore_snapshot "$cur_testing" "$tmp/current.list"
        repo_from "$TESTING" "$tmp/current.list"
        A repo add "$TESTING" "$in" >/dev/null
        A snapshot create "$snap" from repo "$TESTING" >/dev/null
        publish_suite "$TESTING" "$snap"
        cur_testing=$snap
        if [ -z "$cur_stable" ]; then
            # tlania-13 exists from the first run on, empty and signed, so the disabled stanza of
            # tlania.sources is valid the day an admin enables it
            have_snapshot empty || A snapshot create empty empty >/dev/null
            publish_suite "$STABLE" empty
            cur_stable=empty
        fi
        ;;
    promote)
        restore_snapshot "$snap" "$tmp/restore.list"
        publish_suite "$STABLE" "$snap"
        cur_stable=$snap
        ;;
    rollback)
        restore_snapshot "$snap" "$tmp/restore.list"
        publish_suite "$TESTING" "$snap"
        cur_testing=$snap
        ;;
esac

# --- files at the root of the site --------------------------------------------------------------
cp "$tmp/keyring.pgp" "$ROOT/tlania-archive-keyring.pgp"
(cd "$ROOT" && sha256sum tlania-archive-keyring.pgp > tlania-archive-keyring.pgp.sha256)
install -d -m 700 "$tmp/kh"
gpg --homedir "$tmp/kh" --batch --quiet --import "$tmp/keyring.pgp" 2>/dev/null
gpg --homedir "$tmp/kh" --batch --armor --export > "$ROOT/tlania-archive-keyring.asc"
gpgconf --homedir "$tmp/kh" --kill all 2>/dev/null || true
fprs=$(gpg --batch --show-keys --with-colons "$tmp/keyring.pgp" 2>/dev/null |
       awk -F: '/^pub/ {p = 1; next} p && /^fpr/ {print $10; p = 0}' | sed -E 's/(.{4})/\1 /g; s/ $//')
fp_html=$(echo "$fprs" | sed 's|^|<code>|; s|$|</code><br>|')
awk -v fp="$fp_html" '{ if ($0 ~ /@FINGERPRINTS@/) print fp; else print }' "$here/site/index.html.in" > "$ROOT/index.html"

{
    echo "# Tlania APT repository manifest (repo/publish.sh): current snapshot per suite and the"
    echo "# sha256 of every published file. Signed with the repository signing subkey."
    echo "$TESTING: $cur_testing"
    echo "$STABLE: $cur_stable"
    (cd "$ROOT" && find . -path ./.git -prune -o -type f ! -name release-manifest.txt ! -name release-manifest.txt.asc -print0 |
        LC_ALL=C sort -z | xargs -0 -r sha256sum | sed 's|  \./|  |')
} > "$tmp/release-manifest.txt"
mv "$tmp/release-manifest.txt" "$MAN"
gpgs --armor --detach-sign -o "$MAN.asc" "$MAN"
verify "$MAN.asc" "$MAN" || die "release-manifest.txt signature does not verify"
log "done: $TESTING=$cur_testing $STABLE=$cur_stable ($ROOT)"
