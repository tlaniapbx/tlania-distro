#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# client_test.sh: un contenedor debian:13 limpio confía en el árbol publicado solo a través del llavero
# nombrado en Signed-By (prueba de cliente, portada de una prueba local anterior).
#
# Se ejecuta en el host (necesita docker y python3):
#   DOCKER="sudo docker" bash repo/tests/client_test.sh
# 1. publish_test.sh en tlania/deb-build:13 construye y firma un árbol de fixture con una llave desechable
#    y lo exporta; 2. el árbol y cuatro copias alteradas se sirven con python3 http.server enlazado
#    a 127.0.0.1; 3. un contenedor debian:13 desechable (--network host, eliminado al final) agrega
#    la llave pública desechable mediante Signed-By de deb822 y ejecuta apt-get update / install.
set -u
here=$(cd "$(dirname "$0")" && pwd)
top=$(cd "$here/../.." && pwd)
# shellcheck source=repo/tests/lib.sh
. "$here/lib.sh"
read -r -a DOCKER <<< "${DOCKER:-docker}"
BUILD_IMAGE=${BUILD_IMAGE:-tlania/deb-build:13}
CLIENT_IMAGE=${CLIENT_IMAGE:-debian:13}

W=$(mktemp -d)
echo "scratch: $W"
mkdir -p "$W/export" "$W/www" && chmod 777 "$W/export"
if "${DOCKER[@]}" run --rm -e PUBLISH_TEST_EXPORT=/export -v "$top:/src/tlania-distro:ro" -v "$W/export:/export" \
       "$BUILD_IMAGE" bash /src/tlania-distro/repo/tests/publish_test.sh > "$W/publish_test.log" 2>&1 \
   && [ -d "$W/export/tree" ]; then
    ok "publish_test.sh built and exported a signed fixture tree"
else
    bad "publish_test.sh built and exported a signed fixture tree"; tail -30 "$W/publish_test.log"
    summary; exit 1
fi

# variantes: buena; InRelease con un byte cambiado; Release cambiado sin volver a firmar
cp -a "$W/export/tree" "$W/www/good"
cp -a "$W/export/tree" "$W/www/inrelease-byte"
f=$W/www/inrelease-byte/debian/dists/tlania-13-testing/InRelease
sed -i '0,/^Origin: Tlania$/s//Origin: Tlanib/' "$f"
cp -a "$W/export/tree" "$W/www/release-unsigned"
d=$W/www/release-unsigned/debian/dists/tlania-13-testing
rm "$d/InRelease"
sed -i 's/^Label: Tlania$/Label: Tlania-changed/' "$d/Release"
# Packages cambiado (mismo tamaño, cada copia comprimida reconstruida a partir de él) mientras InRelease sigue siendo el
# original firmado: la firma es buena, el hash del índice no
cp -a "$W/export/tree" "$W/www/packages-tampered"
d=$W/www/packages-tampered/debian/dists/tlania-13-testing/main/binary-amd64
sed -i 's/^Description: Tlania repository test fixture$/Description: Tlania repository test fixturX/' "$d/Packages"
for z in "$d"/Packages.*; do
    case $z in
        *.gz) gzip -9n < "$d/Packages" > "$z" ;;
        *.bz2) bzip2 -9 < "$d/Packages" > "$z" ;;
        *.xz) xz -9 < "$d/Packages" > "$z" ;;
        *) rm -f "$z" ;;
    esac
done
if grep -q 'fixturX' "$d/Packages" && cmp -s "$W/export/tree/debian/dists/tlania-13-testing/InRelease" \
       "$W/www/packages-tampered/debian/dists/tlania-13-testing/InRelease"; then
    ok "packages-tampered copy: Packages changed, InRelease unchanged"
else bad "packages-tampered copy: Packages changed, InRelease unchanged"; fi
cp "$W/export/keyring.pgp" "$W/export/other-keyring.pgp" "$W/www/"

port=$(python3 -c 'import socket; s=socket.socket(); s.bind(("127.0.0.1", 0)); print(s.getsockname()[1])')
python3 -m http.server --bind 127.0.0.1 --directory "$W/www" "$port" > "$W/http.log" 2>&1 &
srv=$!
trap 'kill $srv 2>/dev/null' EXIT
for _ in 1 2 3 4 5 6 7 8 9 10; do
    python3 -c "import urllib.request; urllib.request.urlopen('http://127.0.0.1:$port/keyring.pgp')" 2>/dev/null && break
    sleep 0.5
done

# el script del contenedor imprime líneas ok/FAIL en el formato de lib.sh
"${DOCKER[@]}" run --rm -i --network host -e PORT="$port" "$CLIENT_IMAGE" bash -s > "$W/client.log" 2>&1 <<'EOF'
set -u
export DEBIAN_FRONTEND=noninteractive
base=http://127.0.0.1:$PORT
mkdir -p /etc/apt/keyrings
# apt-get no puede descargar el llavero antes de confiar en algo: el arranque usa el método http
# auxiliar que se entrega con apt
/usr/lib/apt/apt-helper download-file "$base/keyring.pgp" /etc/apt/keyrings/test.pgp >/dev/null 2>&1
/usr/lib/apt/apt-helper download-file "$base/other-keyring.pgp" /etc/apt/keyrings/other.pgp >/dev/null 2>&1
src() { # <variante> <llavero>
    rm -f /etc/apt/sources.list.d/*.sources /etc/apt/sources.list
    rm -rf /var/lib/apt/lists/*
    cat > /etc/apt/sources.list.d/tlania.sources <<S
Types: deb
URIs: $base/$1/debian
Suites: tlania-13-testing
Components: main
Architectures: amd64
Signed-By: /etc/apt/keyrings/$2
S
}
upd() { apt-get update > /tmp/u.log 2>&1; rc=$?; ! grep -qE '^(W: |E: |Err:)' /tmp/u.log && [ $rc -eq 0 ]; }
say() { if [ "$1" = 0 ]; then echo "ok   - $2"; else echo "FAIL - $2"; sed 's/^/    /' /tmp/u.log; fi; }

src good test.pgp
upd; say $? "good tree: apt-get update exits 0 with no W:/E: line (Signed-By, http, sqv)"
apt-get install -y tlania-fx-a tlania-fx-b > /tmp/u.log 2>&1; say $? "good tree: apt-get install tlania-fx-a tlania-fx-b exits 0"
[ "$(dpkg-query -W -f='${Version}' tlania-fx-b 2>/dev/null)" = 1.1 ]; say $? "the newest tlania-fx-b (1.1) is installed"
apt-get install -y --allow-downgrades tlania-fx-b=1.0 > /tmp/u.log 2>&1 \
    && [ "$(dpkg-query -W -f='${Version}' tlania-fx-b)" = 1.0 ]; say $? "an earlier version stays installable (apt install tlania-fx-b=1.0)"
dpkg -P tlania-fx-a tlania-fx-b > /dev/null 2>&1

src inrelease-byte test.pgp
upd; r=$?; grep -qiE 'signature|NO_PUBKEY|BADSIG' /tmp/u.log; s=$?
[ $r -ne 0 ] && [ $s -eq 0 ]; say $? "one byte changed in InRelease: update fails with a signature error"
apt-get install -y tlania-fx-a > /tmp/u.log 2>&1; [ $? -ne 0 ]; say $? "one byte changed in InRelease: nothing installs"

src release-unsigned test.pgp
upd; r=$?; grep -qiE 'signature|NO_PUBKEY|BADSIG' /tmp/u.log; s=$?
[ $r -ne 0 ] && [ $s -eq 0 ]; say $? "Release replaced without re-signing: update fails with a signature error"
apt-get install -y tlania-fx-a > /tmp/u.log 2>&1; [ $? -ne 0 ]; say $? "Release replaced without re-signing: nothing installs"

src packages-tampered test.pgp
upd; r=$?; grep -qiE 'Hash Sum mismatch|unexpected size|Hashes of expected file' /tmp/u.log; s=$?
grep -qE '^E: ' /tmp/u.log; e=$?
[ $r -ne 0 ] && [ $s -eq 0 ] && [ $e -eq 0 ]; say $? "Packages changed without re-signing: update fails with E: hash mismatch"
apt-get install -y tlania-fx-a > /tmp/u.log 2>&1; [ $? -ne 0 ]; say $? "Packages changed without re-signing: nothing installs"

src good other.pgp
upd; r=$?; grep -qiE 'signature|NO_PUBKEY|not signed' /tmp/u.log; s=$?
[ $r -ne 0 ] && [ $s -eq 0 ]; say $? "a keyring holding a different key: update fails"
apt-get install -y tlania-fx-a > /tmp/u.log 2>&1; [ $? -ne 0 ]; say $? "a keyring holding a different key: nothing installs"
EOF
while IFS= read -r line; do
    case $line in
        "ok   - "*) ok "${line#ok   - }" ;;
        "FAIL - "*) bad "${line#FAIL - }" ;;
        *) echo "$line" ;;
    esac
done < "$W/client.log"
[ $((pass + failed)) -ge 14 ] || bad "client container ran every case (see $W/client.log)"
summary
