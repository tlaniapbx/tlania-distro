#!/bin/bash
# shellcheck disable=SC2015  # ok/bad return 0
# pin_keyring_test.sh: tools/release/pin-keyring.sh (FX-52, T20.7) against fixture .debs built
# here with dpkg-deb -b. The right-key fixture carries the real public keyring
# iso/lib/tlania-archive-keyring.pgp; the wrong keys are throwaway keys made in a temporary
# GNUPGHOME. Every run rewrites a temporary copy of netinstall/tlania-netinstall.sh, never the
# real one. Needs bash, dpkg-deb, gpg and sha256sum (e.g. the tlania/ci-deb13:local image):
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
mkdeb() { # OUT PACKAGE VERSION KEYRING|- [EXTRA_PATH]: a tiny keyring package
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
refused() { # NAME ARGS...: exit != 0, says why, copy untouched
    local name=$1 before out rc; shift
    before=$(fresh)
    out=$(bash "$F" --script "$W/ni.sh" "$@" 2>&1); rc=$?
    [ "$rc" != 0 ] && ok "$name: refused (exit $rc)" || bad "$name: exit 0: $out"
    grep -q '^pin-keyring: ' <<<"$out" && ok "$name: says why ($(head -n 1 <<<"$out"))" || bad "$name: no pin-keyring: message: $out"
    [ "$(sha256sum "$W/ni.sh" | cut -d' ' -f1)" = "$before" ] && ok "$name: script untouched" || bad "$name: script changed"
}

# --- the right package ------------------------------------------------------------------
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

# idempotent: the same package again changes nothing
before=$(sha256sum "$W/ni.sh" | cut -d' ' -f1)
out=$(bash "$F" "$W/good.deb" --script "$W/ni.sh" 2>&1); rc=$?
[ "$rc" = 0 ] && ok "second run: exit 0" || bad "second run: exit $rc: $out"
[ "$(sha256sum "$W/ni.sh" | cut -d' ' -f1)" = "$before" ] && ok "second run: byte-identical" || bad "second run changed the script"
grep -qi 'unchanged' <<<"$out" && ok "second run says unchanged" || bad "second run output: $out"

# a newer package replaces the pins of the previous one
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

# --- refusals ---------------------------------------------------------------------------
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

# a script whose pins are missing or duplicated is not rewritten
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
