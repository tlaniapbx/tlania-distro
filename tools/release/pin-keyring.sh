#!/usr/bin/env bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# shellcheck disable=SC2015  # A && B || die: die always exits
# pin-keyring.sh: writes the netinstall trust-anchor pins (FX-52, T20.7) from the published
# tlania-archive-keyring package itself, so no sum is ever typed by hand.
#
#   tools/release/pin-keyring.sh DEB [--repo-url URL] [--script PATH]
#
# DEB is tlania-archive-keyring_<version>_all.deb taken from the rc's tlania-repo-tree artifact
# (docs/release/repository.md, "Constantes fijadas del netinstall"). netinstall runs `dpkg -i` on it
# as root, so everything is an allowlist. DEB is read once into a private temporary copy, and only
# that copy is checked and hashed. Before writing anything it checks:
#  - control area: only the members control and md5sums (no maintainer scripts, triggers,
#    conffiles); control is one well-formed paragraph whose fields (case-insensitive) are all in
#    CONTROL_FIELDS, each once (so no Depends, Pre-Depends, Recommends, Conflicts, Breaks,
#    Replaces, Provides, Essential...); Package tlania-archive-keyring, Architecture all, Version
#    without an epoch;
#  - payload: only regular files and directories (no symlink, hardlink, device or fifo), each path
#    in the allowlist: usr/share/keyrings/tlania-archive-keyring.pgp, plain files directly under
#    usr/share/doc/tlania-archive-keyring/, and their parent directories;
#  - the keyring holds exactly the Tlania release key: one public primary key with fingerprint
#    TLANIA_KEY_FPR and one subkey TLANIA_SUBKEY (iso/lib/iso-build.sh), none revoked or expired,
#    no secret key material; and its bytes are exactly `gpg --export` of that key imported into a
#    temporary GNUPGHOME (binary, no armor, no trailing, unbound or unsigned packets).
# Then it rewrites, in place, the KEYRING_VERSION= and KEYRING_SHA256= lines (and OFFICIAL_REPO=
# with --repo-url: https://, a host made of DNS labels, optional path without "." or ".."
# segments, no trailing slash) of PATH (default netinstall/tlania-netinstall.sh, a regular file,
# not a symlink); each line must appear exactly once. Running it again with the same package
# leaves the file byte-identical and says "unchanged".
# Needs dpkg-deb, gpg, tar and sha256sum (Debian, or the tlania/ci-deb13:local image). Exit 0 on
# success, 1 when the package or the script is refused, 2 on a usage error. Messages start with
# "pin-keyring: ".
set -euo pipefail
d=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
PKG=tlania-archive-keyring
KEYPATH=usr/share/keyrings/tlania-archive-keyring.pgp
DOCDIR=usr/share/doc/$PKG
# binary control fields allowed (lowercase): those of the real package, built by tlania-release/debian
CONTROL_FIELDS=' package source version architecture maintainer installed-size section priority multi-arch homepage description '

die()   { echo "pin-keyring: $*" >&2; exit 1; }
usage() { echo "pin-keyring: $*" >&2; echo "usage: pin-keyring.sh DEB [--repo-url URL] [--script PATH]" >&2; exit 2; }

deb='' repo='' repo_set=0 script=$d/netinstall/tlania-netinstall.sh
while [ $# -gt 0 ]; do
    case $1 in
        --repo-url) [ $# -ge 2 ] || usage "--repo-url needs a URL"; repo=$2; repo_set=1; shift ;;
        --script)   [ $# -ge 2 ] || usage "--script needs a path"; script=$2; shift ;;
        -*)         usage "unknown option $1" ;;
        *)          [ -z "$deb" ] || usage "only one package: $deb and $1"; deb=$1 ;;
    esac
    shift
done
[ -n "$deb" ] || usage "no package given"
if [ "$repo_set" = 1 ]; then
    label='[A-Za-z0-9]([A-Za-z0-9-]{0,61}[A-Za-z0-9])?'
    [[ $repo =~ ^https://$label(\.$label)*(/[A-Za-z0-9._~-]+)*$ ]] && [[ "$repo/" != */./* && "$repo/" != */../* ]] ||
        usage "--repo-url must be https://HOST[/PATH]: a host of DNS labels, no '.' or '..' segments, no trailing slash or special characters: '$repo'"
fi
for t in dpkg-deb gpg tar sha256sum; do command -v "$t" >/dev/null || die "$t not found"; done

# expected fingerprints: the release pins of the ISO build (single place, iso/lib/iso-build.sh)
pins=$d/iso/lib/iso-build.sh
primary=$(sed -n 's/^TLANIA_KEY_FPR=\([0-9A-F]\{40\}\)$/\1/p' "$pins")
subkey=$(sed -n 's/^TLANIA_SUBKEY=\([0-9A-F]\{40\}\)$/\1/p' "$pins")
[ "$(wc -l <<<"$primary")" = 1 ] && [ -n "$primary" ] && [ "$(wc -l <<<"$subkey")" = 1 ] && [ -n "$subkey" ] ||
    die "cannot read TLANIA_KEY_FPR/TLANIA_SUBKEY from $pins"

# the target script: each pin line exactly once
[ ! -L "$script" ] || die "netinstall script $script is a symlink: give the real file"
[ -f "$script" ] && [ -w "$script" ] || die "netinstall script $script missing or not writable"
for v in KEYRING_VERSION KEYRING_SHA256 OFFICIAL_REPO; do
    n=$(grep -c "^$v=" "$script" || true)
    [ "$n" = 1 ] || die "$script has $n '$v=' lines, expected exactly 1: not rewritten"
done

# the package: one private copy; everything below reads only that copy
[ -f "$deb" ] || die "$deb: no such file"
w=$(mktemp -d)
trap 'rm -rf "$w"' EXIT
pkgf=$w/pkg.deb
cat -- "$deb" > "$pkgf" 2>/dev/null || die "$deb: cannot be read"
dpkg-deb -I "$pkgf" >/dev/null 2>&1 || die "$deb is not a readable .deb"

# control area: only control and md5sums, as regular files
ctl=$(dpkg-deb --ctrl-tarfile "$pkgf" 2>/dev/null | tar -tf - 2>/dev/null) || die "$deb: control area cannot be listed"
while IFS= read -r m; do
    case ${m#./} in
        ''|.|control|md5sums) ;;
        *) die "$deb: control area member '${m#./}' is not allowed (only control and md5sums: no maintainer scripts, triggers or conffiles)" ;;
    esac
done <<<"$ctl"
dpkg-deb -e "$pkgf" "$w/ctrl" 2>/dev/null || die "$deb: control area cannot be extracted"
odd=$(find "$w/ctrl" -mindepth 1 ! -type f -printf '%P ')
[ -z "$odd" ] || die "$deb: control area holds non-regular members: $odd"
[ -f "$w/ctrl/control" ] || die "$deb: no control file"
# one paragraph of 'Name: value' lines and continuation lines; each allowed field at most once
bad=$(awk -v allow="$CONTROL_FIELDS" '
    /^$/ { blank = 1; next }
    blank { print "more than one paragraph"; exit }
    /^[ \t]/ { if (NR == 1) { print "starts with a continuation line"; exit } next }
    /^[A-Za-z0-9][A-Za-z0-9-]*:/ {
        f = tolower(substr($0, 1, index($0, ":") - 1))
        if (index(allow, " " f " ") == 0) { print "field " substr($0, 1, index($0, ":") - 1) " is not allowed"; exit }
        if (seen[f]++) { print "field " substr($0, 1, index($0, ":") - 1) " appears twice"; exit }
        next }
    { print "line " NR " is not a field"; exit }' "$w/ctrl/control")
[ -z "$bad" ] || die "$deb: control: $bad"
dpkg-deb -f "$pkgf" >/dev/null 2>&1 || die "$deb: control cannot be parsed by dpkg-deb"
field() { dpkg-deb -f "$pkgf" "$1" 2>/dev/null; }
p=$(field Package) && ver=$(field Version) && arch=$(field Architecture) || die "$deb: control cannot be parsed by dpkg-deb"
[ "$p" = "$PKG" ] || die "$deb is package '$p', not $PKG"
[ "$arch" = all ] || die "$deb has Architecture '$arch', not all"
[[ $ver =~ ^[0-9][A-Za-z0-9.+~-]*$ ]] || die "$deb has Version '$ver': not a plain version without epoch"

# payload: allowlist of paths; only regular files and directories
names=$(dpkg-deb --fsys-tarfile "$pkgf" 2>/dev/null | tar -tf - 2>/dev/null) &&
    types=$(dpkg-deb --fsys-tarfile "$pkgf" 2>/dev/null | tar -tvf - 2>/dev/null | cut -c1) ||
    die "$deb: payload cannot be listed"
[ "$(wc -l <<<"$names")" = "$(wc -l <<<"$types")" ] || die "$deb: payload listing is inconsistent"
dups=$(sed 's|^\./||; s|/$||' <<<"$names" | sort | uniq -d | tr '\n' ' ')
[ -z "$dups" ] || die "$deb: payload has duplicated members: $dups"
haskey=0
while IFS=' ' read -r t m; do
    m=${m#./}; m=${m%/}; [ "$m" != . ] || m=''
    case $t:$m in
        d:|d:usr|d:usr/share|d:usr/share/keyrings|d:usr/share/doc|"d:$DOCDIR") ;;
        "-:$KEYPATH") haskey=1 ;;
        "-:$DOCDIR"/*) [[ ${m#"$DOCDIR"/} =~ ^[A-Za-z0-9][A-Za-z0-9._+-]*$ ]] ||
                           die "$deb: payload path '$m' is not allowed" ;;
        [-d]:*) die "$deb: payload path '$m' is not allowed (only $KEYPATH and files in $DOCDIR/)" ;;
        *)  die "$deb: payload member '$m' has type '$t': only regular files and directories are allowed (no symlink, hardlink, device or fifo)" ;;
    esac
done < <(paste -d' ' <(printf '%s\n' "$types") <(printf '%s\n' "$names"))
[ "$haskey" = 1 ] || die "$deb must carry the keyring $KEYPATH as a regular file"
dpkg-deb -x "$pkgf" "$w/root" 2>/dev/null || die "$deb: payload cannot be extracted"
[ -f "$w/root/$KEYPATH" ] && [ ! -L "$w/root/$KEYPATH" ] && [ -s "$w/root/$KEYPATH" ] ||
    die "$deb: $KEYPATH is not a non-empty regular file"

# the keyring: exactly the Tlania release key
mkdir -m 700 "$w/gnupg"
head -c 64 "$w/root/$KEYPATH" | grep -aq -- '-----BEGIN PGP' && die "$deb: $KEYPATH is ASCII-armored: it must be a binary keyring"
cols=$(GNUPGHOME=$w/gnupg gpg --batch --no-autostart --with-colons --with-subkey-fingerprints \
        --show-keys "$w/root/$KEYPATH" 2>/dev/null) || die "$deb: $KEYPATH is not an OpenPGP keyring gpg can read"
grep -qE '^(sec|ssb):' <<<"$cols" && die "$deb: $KEYPATH contains secret key material"
want=$(printf '%s\n%s\n' "$primary" "$subkey" | sort)
got=$(awk -F: '$1=="fpr"{print $10}' <<<"$cols" | sort)
[ "$got" = "$want" ] || die "$deb: keyring fingerprints are [$(tr '\n' ' ' <<<"$got")], expected exactly $primary (primary) and $subkey (subkey)"
[ "$(grep -c '^pub:' <<<"$cols")" = 1 ] && [ "$(grep -c '^sub:' <<<"$cols")" = 1 ] ||
    die "$deb: keyring must hold one primary key and one subkey"
[ "$(awk -F: '$1=="pub"{getline; print $10}' <<<"$cols")" = "$primary" ] || die "$deb: primary key is not $primary"
bad=$(awk -F: '($1=="pub"||$1=="sub") && ($2=="r"||$2=="e"||$2=="i"||$2=="d"){print $1":"$2}' <<<"$cols")
[ -z "$bad" ] || die "$deb: revoked, expired or invalid key in the keyring ($bad)"
# canonical bytes: what gpg keeps of it (drops unbound subkeys, unsigned user IDs, junk) must be all of it
GNUPGHOME=$w/gnupg gpg --batch --no-autostart --quiet --import "$w/root/$KEYPATH" 2>/dev/null &&
    GNUPGHOME=$w/gnupg gpg --batch --no-autostart --export "$primary" > "$w/canonical.pgp" 2>/dev/null ||
    die "$deb: $KEYPATH cannot be imported by gpg"
cmp -s "$w/canonical.pgp" "$w/root/$KEYPATH" ||
    die "$deb: $KEYPATH is not byte-identical to gpg --export of the Tlania key (extra, unbound or unsigned packets)"

sha=$(sha256sum "$pkgf" | cut -d' ' -f1)
echo "pin-keyring: $deb: $PKG $ver, sha256 $sha, primary $primary, subkey $subkey"

# rewrite the script in place (same mode, atomic rename)
tmp=$(mktemp "$script.XXXXXX")
trap 'rm -rf "$w"; rm -f "$tmp"' EXIT
PK_VER=$ver PK_SHA=$sha PK_REPO=$repo PK_SETREPO=$repo_set awk '
    /^KEYRING_VERSION=/ { print "KEYRING_VERSION=" ENVIRON["PK_VER"]; next }
    /^KEYRING_SHA256=/  { print "KEYRING_SHA256=" ENVIRON["PK_SHA"]; next }
    /^OFFICIAL_REPO=/ && ENVIRON["PK_SETREPO"] == "1" { print "OFFICIAL_REPO=" ENVIRON["PK_REPO"]; next }
    { print }' "$script" > "$tmp"
if cmp -s "$tmp" "$script"; then
    echo "pin-keyring: $script unchanged (already pins $ver)"
    exit 0
fi
bash -n "$tmp" || die "rewritten $script does not parse: not written"
chmod --reference="$script" "$tmp"
mv -f "$tmp" "$script"
echo "pin-keyring: $script updated: KEYRING_VERSION=$ver KEYRING_SHA256=$sha${repo:+ OFFICIAL_REPO=$repo}"
