# shellcheck shell=bash
# Shared helpers of the repo/ tests (sourced, never executed).
#
# Every key made here is a throwaway key inside a mktemp -d GNUPGHOME outside the worktree;
# the real Tlania key never takes part in a test (only its fingerprint is pinned elsewhere).

pass=0
failed=0
ok()  { pass=$((pass + 1)); echo "ok   - $*"; }
bad() { failed=$((failed + 1)); echo "FAIL - $*"; }

# check <description> <command...>: ok when the command exits 0
check() {
    local d=$1; shift
    if "$@" >/dev/null 2>&1; then ok "$d"; else bad "$d"; fi
}

# refuse <description> <command...>: ok when the command exits non-zero
refuse() {
    local d=$1; shift
    if "$@" >/dev/null 2>&1; then bad "$d (exit 0)"; else ok "$d"; fi
}

summary() {
    echo "$pass passed, $failed failed"
    [ "$failed" -eq 0 ]
}

# tree_sum <dir>: one checksum over every file (path + content) of a tree
tree_sum() {
    (cd "$1" && find . -type f -print0 | LC_ALL=C sort -z | xargs -0 -r sha256sum) | sha256sum | cut -d' ' -f1
}

# The digest lines of docs/release/key-rotation.md: without them GnuPG signs with SHA-256.
gpg_conf() {
    printf 'digest-algo SHA512\npersonal-digest-preferences SHA512\ncert-digest-algo SHA512\n' > "$1/gpg.conf"
}

# gen_key <gnupghome> <passfile> [subkey-expiry] [faked-epoch]
# Throwaway RSA-4096 key shaped like the Tlania key: certify-only primary + signing subkey,
# passphrase protected. Prints "<primary-fpr> <subkey-fpr>".
gen_key() {
    local home=$1 pass=$2 exp=${3:-2y} at=${4:-} faked=() pri sub
    install -d -m 700 "$home"
    gpg_conf "$home"
    if [ ! -s "$pass" ]; then
        (umask 077; head -c 30 /dev/urandom | base64 > "$pass")
    fi
    [ -n "$at" ] && faked=(--faked-system-time "${at}!")
    GNUPGHOME=$home gpg --batch -q "${faked[@]}" --pinentry-mode loopback --passphrase-file "$pass" \
        --quick-gen-key "Tlania Test Key $RANDOM <test@tlania.invalid>" rsa4096 cert 3y 2>/dev/null
    pri=$(GNUPGHOME=$home gpg --with-colons --list-keys 2>/dev/null | awk -F: '/^fpr/ {print $10; exit}')
    GNUPGHOME=$home gpg --batch -q "${faked[@]}" --pinentry-mode loopback --passphrase-file "$pass" \
        --quick-add-key "$pri" rsa4096 sign "$exp" 2>/dev/null
    sub=$(GNUPGHOME=$home gpg --with-colons --list-keys "$pri" 2>/dev/null | awk -F: '/^fpr/ {n++; if (n == 2) {print $10; exit}}')
    echo "$pri $sub"
}

# subkey_home <full-home> <passfile> <subkey-fpr> <new-home>
# New GNUPGHOME holding only the secret signing subkey (primary is a stub, "sec#"), which is
# what CI receives (export-secret-subkeys, docs/release/key-rotation.md).
subkey_home() {
    local full=$1 pass=$2 sub=$3 new=$4
    install -d -m 700 "$new"
    gpg_conf "$new"
    GNUPGHOME=$full gpg --batch -q --pinentry-mode loopback --passphrase-file "$pass" \
        --export-secret-subkeys "${sub}!" 2>/dev/null |
        GNUPGHOME=$new gpg --batch -q --pinentry-mode loopback --passphrase-file "$pass" --import 2>/dev/null
}

# mk_fixture <outdir> <name> <version>: tiny native source package (Architecture: all),
# built with dpkg-buildpackage (.deb, .dsc, .tar.xz, .buildinfo, .changes into <outdir>)
mk_fixture() {
    local out=$1 name=$2 ver=$3 b
    b=$(mktemp -d)
    mkdir -p "$b/$name/debian/source" "$out"
    echo '3.0 (native)' > "$b/$name/debian/source/format"
    cat > "$b/$name/debian/control" <<EOF
Source: $name
Section: misc
Priority: optional
Maintainer: Tlania Test <test@tlania.invalid>
Build-Depends: debhelper-compat (= 13)
Standards-Version: 4.7.2
Rules-Requires-Root: no

Package: $name
Architecture: all
Depends: \${misc:Depends}
Description: Tlania repository test fixture
 Throwaway package built by the repo/ tests; never published.
EOF
    printf '#!/usr/bin/make -f\n%%:\n\tdh $@\n' > "$b/$name/debian/rules"
    chmod +x "$b/$name/debian/rules"
    printf '%s (%s) unstable; urgency=medium\n\n  * Test fixture.\n\n -- Tlania Test <test@tlania.invalid>  Sat, 21 Nov 2026 12:00:00 +0000\n' \
        "$name" "$ver" > "$b/$name/debian/changelog"
    printf '%s %s\n' "$name" "$ver" > "$b/$name/fixture.txt"
    printf 'fixture.txt usr/share/%s\n' "$name" > "$b/$name/debian/install"
    (cd "$b/$name" && dpkg-buildpackage -us -uc >/dev/null 2>&1) || { echo "fixture $name $ver: build failed" >&2; return 1; }
    cp "$b"/*.deb "$b"/*.dsc "$b"/*.tar.xz "$out"/
    rm -rf "$b"
}

# apt_env <dir> <uri> <keyring> [suite] [deb-src: yes|no]
# Private apt state (no root): writes <dir>/apt.conf and <dir>/sources.list.d/tlania.sources;
# run apt with APT_CONFIG=<dir>/apt.conf afterwards.
apt_env() {
    local d=$1 uri=$2 key=$3 suite=${4:-tlania-13-testing} src=${5:-no}
    mkdir -p "$d/lists/partial" "$d/cache/archives/partial" "$d/sources.list.d" "$d/empty"
    cat > "$d/apt.conf" <<EOF
Dir::State::Lists "$d/lists";
Dir::State::status "$d/empty/status";
Dir::Cache "$d/cache";
Dir::Etc::SourceList "/dev/null";
Dir::Etc::SourceParts "$d/sources.list.d";
Dir::Etc::Parts "$d/empty";
Dir::Etc::Preferences "/dev/null";
Dir::Etc::PreferencesParts "$d/empty";
Dir::Etc::TrustedParts "$d/empty";
APT::Sandbox::User "$(id -un)";
Debug::NoLocking "true";
EOF
    : > "$d/empty/status"
    cat > "$d/sources.list.d/tlania.sources" <<EOF
Types: deb
URIs: $uri
Suites: $suite
Components: main
Architectures: amd64
Signed-By: $key

Types: deb-src
URIs: $uri
Suites: $suite
Components: main
Enabled: $src
Signed-By: $key
EOF
}

# apt_update <dir>: apt-get update in the private state; output in <dir>/update.log.
# Exit 0 only when apt exits 0 and prints no W:/E: line.
apt_update() {
    rm -rf "$1/lists" && mkdir -p "$1/lists/partial"
    APT_CONFIG=$1/apt.conf apt-get update > "$1/update.log" 2>&1 || return 1
    ! grep -qE '^(W: |E: |Err:)' "$1/update.log"
}
