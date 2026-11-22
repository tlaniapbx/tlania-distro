#!/bin/bash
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

# --- first publication -----------------------------------------------------------------------
if "$pub" testing s1 "$W/in1" > "$W/s1.log" 2>&1; then ok "publish.sh testing s1 exits 0"
else bad "publish.sh testing s1 exits 0"; tail -20 "$W/s1.log"; fi

for l in 'Origin: Tlania' 'Label: Tlania' 'Suite: tlania-13-testing' 'Codename: tlania-13-testing' \
         'Components: main' 'Architectures: amd64' 'SHA512:'; do
    check "testing Release has '$l'" fld "$T/Release" "$l"
done
# aptly 1.6.1 lists Architecture: all packages inside binary-amd64/Packages (no binary-all)
check "Architecture: all packages are listed in binary-amd64/Packages" grep -qx 'Architecture: all' "$T/main/binary-amd64/Packages"
if [ ! -e "$T/main/binary-all" ]; then ok "no separate binary-all index"; else bad "no separate binary-all index"; fi
for f in InRelease Release.gpg; do
    check "$f exists" test -s "$T/$f"
    # clearsigned input: list the packets of the signature block only
    algos=$(sed -n '/^-----BEGIN PGP SIGNATURE-----$/,/^-----END PGP SIGNATURE-----$/p' "$T/$f" |
            gpg --list-packets 2>/dev/null | grep -o 'digest algo [0-9]*' | sort -u)
    if [ "$algos" = "digest algo 10" ]; then ok "$f signature is SHA-512 (digest algo 10)"
    else bad "$f signature is SHA-512 (got: ${algos:-none})"; fi
done
check "InRelease header says Hash: SHA512" grep -qx 'Hash: SHA512' "$T/InRelease"
check "gpgv with only the public key accepts InRelease" gpgv --keyring "$W/keyring.pgp" "$T/InRelease"
check "gpgv with only the public key accepts Release.gpg" gpgv --keyring "$W/keyring.pgp" "$T/Release.gpg" "$T/Release"
rm -f "$W/inrel.out"
check "sqv accepts InRelease" sqv --keyring "$W/keyring.pgp" --cleartext --output "$W/inrel.out" "$T/InRelease"
# the newline that ends the cleartext is not part of the signed text
check "InRelease signs exactly Release" cmp -s <(cat "$W/inrel.out"; echo) "$T/Release"
check "sqv accepts Release.gpg" sqv --keyring "$W/keyring.pgp" --signature-file "$T/Release.gpg" "$T/Release"
refuse "sqv with another key rejects InRelease" sqv --keyring "$W/other-keyring.pgp" --cleartext --output "$W/inrel.other" "$T/InRelease"
check "Sources lists the fixture .dsc" grep -q 'tlania-fx-a_1.0.dsc' "$T/main/source/Sources"

# every binary has its source at the same version (port of "SRPM for every binary", T16.5)
orph=0
while IFS=$'\t' read -r src ver; do
    awk -v p="$src" -v v="$ver" 'BEGIN{RS=""} $0 ~ "\nVersion: " v "\n" && $0 ~ "^Package: " p "\n" {f=1} END{exit !f}' \
        "$T/main/source/Sources" || { orph=$((orph + 1)); echo "  orphan: $src $ver"; }
done < <(awk 'BEGIN{RS=""; FS="\n"} {p=""; v=""; s=""; for (i=1;i<=NF;i++) {if ($i ~ /^Package: /) p=substr($i,10); if ($i ~ /^Version: /) v=substr($i,10); if ($i ~ /^Source: /) s=substr($i,9)} if (s == "") s=p; split(s, a, " "); if (a[2] != "") v=substr(a[2],2,length(a[2])-2); print a[1] "\t" v}' "$T/main/binary-amd64/Packages")
if [ "$orph" -eq 0 ]; then ok "every binary in Packages has its source in Sources (0 orphans)"; else bad "$orph binaries without source"; fi

# tlania-13 (stable) exists as an empty signed suite, so the disabled stanza is valid
S13=$D/tlania-13
check "tlania-13 is published" test -s "$S13/InRelease"
check "tlania-13 Release has 'Suite: tlania-13'" fld "$S13/Release" 'Suite: tlania-13'
check "tlania-13 Release has 'Origin: Tlania'" fld "$S13/Release" 'Origin: Tlania'
check "tlania-13 InRelease verifies" gpgv --keyring "$W/keyring.pgp" "$S13/InRelease"
if [ ! -s "$S13/main/binary-amd64/Packages" ]; then ok "tlania-13 is empty"; else bad "tlania-13 is empty"; fi

# files at the root of the published tree
R=$W/tree
check "index.html exists" test -s "$R/index.html"
fp=$(echo "$PRI" | sed -E 's/(.{4})/\1 /g; s/ $//')
check "index.html shows the primary fingerprint" grep -qF "$fp" "$R/index.html"
check "tlania-archive-keyring.pgp = the keyring given" cmp -s "$R/tlania-archive-keyring.pgp" "$W/keyring.pgp"
check "tlania-archive-keyring.pgp.sha256 matches" sh -c "cd '$R' && sha256sum -c tlania-archive-keyring.pgp.sha256"
check "tlania-archive-keyring.asc is armored" grep -q 'BEGIN PGP PUBLIC KEY BLOCK' "$R/tlania-archive-keyring.asc"
if grep -rlq 'PRIVATE KEY' "$R"; then bad "no private key material in the tree"; else ok "no private key material in the tree"; fi
check "release-manifest.txt signature verifies" gpgv --keyring "$W/keyring.pgp" "$R/release-manifest.txt.asc" "$R/release-manifest.txt"
check "release-manifest.txt names snapshot s1 for testing" grep -qx 'tlania-13-testing: s1' "$R/release-manifest.txt"
check "release-manifest.txt checksums match the tree" sh -c "cd '$R' && grep -E '^[0-9a-f]{64}  ' release-manifest.txt | sha256sum -c --quiet"
check "manifests/s1.txt signature verifies" gpgv --keyring "$W/keyring.pgp" "$R/manifests/s1.txt.asc" "$R/manifests/s1.txt"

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
