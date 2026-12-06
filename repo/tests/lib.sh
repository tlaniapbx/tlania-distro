# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# shellcheck shell=bash
# Auxiliares compartidos de las pruebas de repo/ (se cargan con source, nunca se ejecutan).
#
# Toda llave creada aquí es una llave desechable dentro de un GNUPGHOME de mktemp -d fuera del worktree;
# la llave real de Tlania nunca participa en una prueba (solo su huella está fijada en otro lugar).

pass=0
failed=0
ok()  { pass=$((pass + 1)); echo "ok   - $*"; }
bad() { failed=$((failed + 1)); echo "FAIL - $*"; }

# check <description> <command...>: ok cuando el comando sale con 0
check() {
    local d=$1; shift
    if "$@" >/dev/null 2>&1; then ok "$d"; else bad "$d"; fi
}

# refuse <description> <command...>: ok cuando el comando sale con código distinto de cero
refuse() {
    local d=$1; shift
    if "$@" >/dev/null 2>&1; then bad "$d (exit 0)"; else ok "$d"; fi
}

summary() {
    echo "$pass passed, $failed failed"
    [ "$failed" -eq 0 ]
}

# tree_sum <dir>: una suma de verificación sobre cada archivo (ruta + contenido) de un árbol
tree_sum() {
    (cd "$1" && find . -type f -print0 | LC_ALL=C sort -z | xargs -0 -r sha256sum) | sha256sum | cut -d' ' -f1
}

# Las líneas de digest de docs/release/key-rotation.md: sin ellas GnuPG firma con SHA-256.
gpg_conf() {
    printf 'digest-algo SHA512\npersonal-digest-preferences SHA512\ncert-digest-algo SHA512\n' > "$1/gpg.conf"
}

# gen_key <gnupghome> <passfile> [subkey-expiry] [faked-epoch]
# Llave RSA-4096 desechable con la forma de la llave de Tlania: primaria solo de certificación + subllave de firma,
# protegida con frase de contraseña. Imprime "<primary-fpr> <subkey-fpr>".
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
# Nuevo GNUPGHOME que contiene solo la subllave secreta de firma (la primaria es un stub, "sec#"), que es
# lo que recibe CI (export-secret-subkeys, docs/release/key-rotation.md).
subkey_home() {
    local full=$1 pass=$2 sub=$3 new=$4
    install -d -m 700 "$new"
    gpg_conf "$new"
    GNUPGHOME=$full gpg --batch -q --pinentry-mode loopback --passphrase-file "$pass" \
        --export-secret-subkeys "${sub}!" 2>/dev/null |
        GNUPGHOME=$new gpg --batch -q --pinentry-mode loopback --passphrase-file "$pass" --import 2>/dev/null
}

# mk_fixture <outdir> <name> <version>: paquete fuente nativo diminuto (Architecture: all),
# construido con dpkg-buildpackage (.deb, .dsc, .tar.xz, .buildinfo, .changes en <outdir>)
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
    (cd "$b/$name" && dpkg-buildpackage -us -uc > "$b/build.log" 2>&1) ||
        { echo "fixture $name $ver: build failed" >&2; tail -5 "$b/build.log" >&2; return 1; }
    cp "$b"/*.deb "$b"/*.dsc "$b"/*.tar.xz "$out"/
    rm -rf "$b"
}

# apt_env <dir> <uri> <llavero> [suite] [deb-src: yes|no]
# Estado privado de apt (sin root): escribe <dir>/apt.conf y <dir>/sources.list.d/tlania.sources;
# después ejecute apt con APT_CONFIG=<dir>/apt.conf.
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

# apt_update <dir>: apt-get update en el estado privado; salida en <dir>/update.log.
# Sale con 0 solo cuando apt sale con 0 y no imprime ninguna línea W:/E:.
apt_update() {
    rm -rf "$1/lists" && mkdir -p "$1/lists/partial"
    APT_CONFIG=$1/apt.conf apt-get update > "$1/update.log" 2>&1 || return 1
    ! grep -qE '^(W: |E: |Err:)' "$1/update.log"
}

# tree_checks <tree> <keyring> <primary-fpr> <testing-snapshot> [other-keyring]
# Verificaciones de un árbol publicado válidas para cualquier release (publish_test.sh sobre su árbol de fixture,
# tree_check.sh sobre el árbol de una ejecución de release): campos de Release, firmas SHA-512 aceptadas por
# gpgv/sqv solo con el llavero público (y rechazadas con otra llave), cada binario con su
# fuente en la misma versión, la suite tlania-13 firmada, los archivos raíz y los manifiestos.
tree_checks() {
    local R=$1 key=$2 pri=$3 snap=$4 other=${5:-} T S13 l f algos orph fp
    T=$R/debian/dists/tlania-13-testing
    S13=$R/debian/dists/tlania-13
    for l in 'Origin: Tlania' 'Label: Tlania' 'Suite: tlania-13-testing' 'Codename: tlania-13-testing' \
             'Components: main' 'Architectures: amd64' 'SHA512:'; do
        check "testing Release has '$l'" grep -qx "$l" "$T/Release"
    done
    # aptly 1.6.1 lista los paquetes Architecture: all dentro de binary-amd64/Packages (sin binary-all)
    check "Architecture: all packages are listed in binary-amd64/Packages" grep -qx 'Architecture: all' "$T/main/binary-amd64/Packages"
    if [ ! -e "$T/main/binary-all" ]; then ok "no separate binary-all index"; else bad "no separate binary-all index"; fi
    for f in InRelease Release.gpg; do
        check "$f exists" test -s "$T/$f"
        # entrada con firma en claro: se listan solo los paquetes del bloque de firma
        algos=$(sed -n '/^-----BEGIN PGP SIGNATURE-----$/,/^-----END PGP SIGNATURE-----$/p' "$T/$f" |
                gpg --list-packets 2>/dev/null | grep -o 'digest algo [0-9]*' | sort -u)
        if [ "$algos" = "digest algo 10" ]; then ok "$f signature is SHA-512 (digest algo 10)"
        else bad "$f signature is SHA-512 (got: ${algos:-none})"; fi
    done
    check "InRelease header says Hash: SHA512" grep -qx 'Hash: SHA512' "$T/InRelease"
    check "gpgv with only the public key accepts InRelease" gpgv --keyring "$key" "$T/InRelease"
    check "gpgv with only the public key accepts Release.gpg" gpgv --keyring "$key" "$T/Release.gpg" "$T/Release"
    f=$(mktemp)
    rm -f "$f"
    check "sqv accepts InRelease" sqv --keyring "$key" --cleartext --output "$f" "$T/InRelease"
    # el salto de línea que termina el texto en claro no forma parte del texto firmado
    check "InRelease signs exactly Release" cmp -s <(cat "$f"; echo) "$T/Release"
    rm -f "$f"
    check "sqv accepts Release.gpg" sqv --keyring "$key" --signature-file "$T/Release.gpg" "$T/Release"
    if [ -n "$other" ]; then
        refuse "sqv with another key rejects InRelease" sqv --keyring "$other" --cleartext --output "$f.other" "$T/InRelease"
        rm -f "$f.other"
    fi
    check "Sources lists at least one .dsc" grep -qE '\.dsc$' "$T/main/source/Sources"

    # cada binario tiene su fuente en la misma versión (equivalente a "SRPM por cada binario")
    orph=0
    while IFS=$'\t' read -r src ver; do
        awk -v p="$src" -v v="$ver" 'BEGIN{RS=""} index($0, "\nVersion: " v "\n") && index($0, "Package: " p "\n") == 1 {f=1} END{exit !f}' \
            "$T/main/source/Sources" || { orph=$((orph + 1)); echo "  orphan: $src $ver"; }
    done < <(awk 'BEGIN{RS=""; FS="\n"} {p=""; v=""; s=""; for (i=1;i<=NF;i++) {if ($i ~ /^Package: /) p=substr($i,10); if ($i ~ /^Version: /) v=substr($i,10); if ($i ~ /^Source: /) s=substr($i,9)} if (s == "") s=p; split(s, a, " "); if (a[2] != "") v=substr(a[2],2,length(a[2])-2); print a[1] "\t" v}' "$T/main/binary-amd64/Packages")
    if [ "$orph" -eq 0 ]; then ok "every binary in Packages has its source in Sources (0 orphans)"; else bad "$orph binaries without source"; fi

    # tlania-13 (estable) existe como suite firmada, de modo que el stanza deshabilitado es válido
    check "tlania-13 is published" test -s "$S13/InRelease"
    check "tlania-13 Release has 'Suite: tlania-13'" grep -qx 'Suite: tlania-13' "$S13/Release"
    check "tlania-13 Release has 'Origin: Tlania'" grep -qx 'Origin: Tlania' "$S13/Release"
    check "tlania-13 InRelease verifies" gpgv --keyring "$key" "$S13/InRelease"

    # archivos en la raíz del árbol publicado
    check "index.html exists" test -s "$R/index.html"
    fp=$(echo "$pri" | sed -E 's/(.{4})/\1 /g; s/ $//')
    check "index.html shows the primary fingerprint" grep -qF "$fp" "$R/index.html"
    check "tlania-archive-keyring.pgp = the keyring given" cmp -s "$R/tlania-archive-keyring.pgp" "$key"
    check "tlania-archive-keyring.pgp.sha256 matches" sh -c "cd '$R' && sha256sum -c tlania-archive-keyring.pgp.sha256"
    check "tlania-archive-keyring.asc is armored" grep -q 'BEGIN PGP PUBLIC KEY BLOCK' "$R/tlania-archive-keyring.asc"
    if grep -rlq 'PRIVATE KEY' "$R"; then bad "no private key material in the tree"; else ok "no private key material in the tree"; fi
    check "release-manifest.txt signature verifies" gpgv --keyring "$key" "$R/release-manifest.txt.asc" "$R/release-manifest.txt"
    check "release-manifest.txt names snapshot $snap for testing" grep -qx "tlania-13-testing: $snap" "$R/release-manifest.txt"
    check "release-manifest.txt checksums match the tree" sh -c "cd '$R' && grep -E '^[0-9a-f]{64}  ' release-manifest.txt | sha256sum -c --quiet"
    check "manifests/$snap.txt signature verifies" gpgv --keyring "$key" "$R/manifests/$snap.txt.asc" "$R/manifests/$snap.txt"
}
