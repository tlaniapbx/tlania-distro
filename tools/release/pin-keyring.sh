#!/usr/bin/env bash
# shellcheck disable=SC2015  # A && B || die: die always exits
# pin-keyring.sh: writes the netinstall trust-anchor pins (FX-52, T20.7) from the published
# tlania-archive-keyring package itself, so no sum is ever typed by hand.
#
#   tools/release/pin-keyring.sh DEB [--repo-url URL] [--script PATH]
#
# DEB is tlania-archive-keyring_<version>_all.deb taken from the rc's tlania-repo-tree artifact
# (docs/release/repository.md, "Constantes fijadas del netinstall"). Before writing anything it
# checks that DEB is a readable .deb whose Package is tlania-archive-keyring, Architecture all,
# Version without an epoch; that its payload carries exactly one keyring file,
# usr/share/keyrings/tlania-archive-keyring.pgp (no other *.gpg/*.pgp/*.asc/*.kbx, nothing under
# etc/apt/trusted.gpg*); and that this keyring holds exactly the Tlania release key: one public
# primary key with fingerprint TLANIA_KEY_FPR and one subkey TLANIA_SUBKEY (iso/lib/iso-build.sh),
# none revoked or expired, no secret key material. A lab key, a throwaway key or an extra key next
# to the Tlania one is refused.
# Then it rewrites, in place, the KEYRING_VERSION= and KEYRING_SHA256= lines (and OFFICIAL_REPO=
# with --repo-url, an https URL without a trailing slash) of PATH (default
# netinstall/tlania-netinstall.sh); each line must appear exactly once. Running it again with
# the same package leaves the file byte-identical and says "unchanged".
# Needs dpkg-deb, gpg and sha256sum (Debian, or the tlania/ci-deb13:local image). Exit 0 on
# success, 1 when the package or the script is refused, 2 on a usage error. Messages start with
# "pin-keyring: ".
set -euo pipefail
d=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
PKG=tlania-archive-keyring
KEYPATH=usr/share/keyrings/tlania-archive-keyring.pgp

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
    [[ $repo =~ ^https://[A-Za-z0-9.-]+(/[A-Za-z0-9._~-]+)*$ ]] ||
        usage "--repo-url must be https://HOST[/PATH] without a trailing slash or special characters: '$repo'"
fi
for t in dpkg-deb gpg sha256sum; do command -v "$t" >/dev/null || die "$t not found"; done

# expected fingerprints: the release pins of the ISO build (single place, iso/lib/iso-build.sh)
pins=$d/iso/lib/iso-build.sh
primary=$(sed -n 's/^TLANIA_KEY_FPR=\([0-9A-F]\{40\}\)$/\1/p' "$pins")
subkey=$(sed -n 's/^TLANIA_SUBKEY=\([0-9A-F]\{40\}\)$/\1/p' "$pins")
[ "$(wc -l <<<"$primary")" = 1 ] && [ -n "$primary" ] && [ "$(wc -l <<<"$subkey")" = 1 ] && [ -n "$subkey" ] ||
    die "cannot read TLANIA_KEY_FPR/TLANIA_SUBKEY from $pins"

# the target script: each pin line exactly once
[ -f "$script" ] && [ -w "$script" ] || die "netinstall script $script missing or not writable"
for v in KEYRING_VERSION KEYRING_SHA256 OFFICIAL_REPO; do
    n=$(grep -c "^$v=" "$script" || true)
    [ "$n" = 1 ] || die "$script has $n '$v=' lines, expected exactly 1: not rewritten"
done

# the package
[ -f "$deb" ] || die "$deb: no such file"
w=$(mktemp -d)
trap 'rm -rf "$w"' EXIT
field() { dpkg-deb -f "$deb" "$1" 2>/dev/null; }
dpkg-deb -I "$deb" >/dev/null 2>&1 || die "$deb is not a readable .deb"
p=$(field Package); ver=$(field Version); arch=$(field Architecture)
[ "$p" = "$PKG" ] || die "$deb is package '$p', not $PKG"
[ "$arch" = all ] || die "$deb has Architecture '$arch', not all"
[[ $ver =~ ^[0-9][A-Za-z0-9.+~-]*$ ]] || die "$deb has Version '$ver': not a plain version without epoch"
dpkg-deb -x "$deb" "$w/root" 2>/dev/null || die "$deb: payload cannot be extracted"
keys=$(cd "$w/root" && find . \( -path './etc/apt/trusted.gpg*' -o -path './usr/share/keyrings/*' \
        -o -name '*.gpg' -o -name '*.pgp' -o -name '*.asc' -o -name '*.kbx' \) ! -type d | sed 's|^\./||' | sort)
[ "$keys" = "$KEYPATH" ] || die "$deb must carry exactly one keyring, $KEYPATH; found: ${keys:-none}"
[ -f "$w/root/$KEYPATH" ] && [ ! -L "$w/root/$KEYPATH" ] && [ -s "$w/root/$KEYPATH" ] ||
    die "$deb: $KEYPATH is not a non-empty regular file"

# the keyring: exactly the Tlania release key
mkdir -m 700 "$w/gnupg"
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

sha=$(sha256sum "$deb" | cut -d' ' -f1)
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
