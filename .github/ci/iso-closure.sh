#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# iso-closure.sh: comprobación del cierre de la ISO en CI (.github/workflows/iso-closure.yml). Ejecuta las
# etapas input y closure de la construcción de la ISO (iso/build-iso), que no firman ni producen ISO:
# verifica el netinst de Debian con la firma de SHA512SUMS (llave fijada de los CD de Debian) y resuelve
# el cierre de dependencias contra el snapshot fijado (TLANIA_DEBIAN_SNAPSHOT de iso/lib/iso-build.sh) y el árbol APT publicado de Tlania,
# que apt verifica con la llave fijada. Sin llaves, sin secretos, sin escribir fuera de los directorios dados.
#
# Uso, desde un contenedor debian:13 (como root: las etapas se ejecutan como el usuario tlaniaci):
#   bash .github/ci/iso-closure.sh tools                          instala las herramientas (apt-get)
#   bash .github/ci/iso-closure.sh info                           imprime netinst=<versión> y snapshot=<marca>
#   bash .github/ci/iso-closure.sh netinst DIR                    descarga el netinst, SHA512SUMS y
#                                                                 SHA512SUMS.sign a DIR si falta la ISO
#   bash .github/ci/iso-closure.sh input|closure DIR WORK OUT     una etapa de la construcción (closure
#                                                                 repite input); WORK es la caché de descargas
# En local:
#   docker run --rm -v "$PWD:/w:ro" -v /ruta/netinst:/n -v /ruta/trabajo:/t -w /w debian:13 \
#       sh -c 'bash .github/ci/iso-closure.sh tools && bash .github/ci/iso-closure.sh closure /n /t/work /t/out'
set -euo pipefail
# las rutas relativas de los argumentos son las del directorio de quien llama
top=$(cd "$(dirname "$0")/../.." && pwd)

# netinst de la versión puntual de Debian de TLANIA_DEBIAN_SNAPSHOT: cámbielos juntos
netinst_version=13.8.0
repo_url=https://tlaniapbx.github.io/tlania-repo/debian
PACKAGES="ca-certificates wget gnupg gpgv xorriso dpkg-dev"
ciuser=tlaniaci

die() { echo "::error::iso-closure: $*" >&2; exit 1; }
snapshot() { sed -n 's/^TLANIA_DEBIAN_SNAPSHOT=//p' "$top/iso/lib/iso-build.sh"; }

case ${1:-} in
    tools)
        apt-get -qq update
        # shellcheck disable=SC2086 # una palabra por paquete
        apt-get -y -qq install --no-install-recommends $PACKAGES
        ;;
    info)
        echo "netinst=$netinst_version"
        echo "snapshot=$(snapshot)"
        ;;
    netinst)
        [ $# = 2 ] || die "usage: $0 netinst DIR"
        dir=$2 iso=debian-$netinst_version-amd64-netinst.iso
        mkdir -p "$dir"
        if [ -s "$dir/$iso" ] && [ -s "$dir/SHA512SUMS" ] && [ -s "$dir/SHA512SUMS.sign" ]; then
            echo "netinst: $iso from the cache (the input stage verifies it again)"
            exit 0
        fi
        # la versión vigente está en debian-cd/; las anteriores pasan a cdimage/archive/
        for base in "https://cdimage.debian.org/debian-cd/$netinst_version/amd64/iso-cd" \
                    "https://cdimage.debian.org/cdimage/archive/$netinst_version/amd64/iso-cd"; do
            if wget -q -O "$dir/SHA512SUMS" "$base/SHA512SUMS"; then
                wget -q -O "$dir/SHA512SUMS.sign" "$base/SHA512SUMS.sign" || die "cannot download $base/SHA512SUMS.sign"
                wget -q -O "$dir/$iso" "$base/$iso" || die "cannot download $base/$iso"
                echo "netinst: $iso from $base"
                exit 0
            fi
        done
        die "$iso is neither in debian-cd/ nor in cdimage/archive/"
        ;;
    input|closure)
        [ $# = 4 ] || die "usage: $0 input|closure NETINST_DIR WORK OUT"
        stage=$1 dir=$2 work=$3 out=$4
        if [ "$(id -u)" = 0 ]; then
            # apt, gpg y la construcción se ejecutan sin privilegios, como en el equipo de un desarrollador
            id "$ciuser" > /dev/null 2>&1 || useradd -m -s /bin/bash "$ciuser" || die "cannot create the user $ciuser"
            mkdir -p "$work" "$out"
            chown -R "$ciuser:" "$work" "$out"
            exec runuser -u "$ciuser" -- env HOME="/home/$ciuser" USER="$ciuser" LOGNAME="$ciuser" \
                bash "$0" "$@"
        fi
        TLANIA_DEBIAN_SNAPSHOT=$(snapshot)
        [ -n "$TLANIA_DEBIAN_SNAPSHOT" ] || die "TLANIA_DEBIAN_SNAPSHOT not found in iso/lib/iso-build.sh"
        bash "$top/iso/build-iso.sh" --no-container --stage "$stage" --snapshot "$TLANIA_DEBIAN_SNAPSHOT" --repo "$repo_url" --netinst "$dir/debian-$netinst_version-amd64-netinst.iso" --work "$work" --out "$out"
        ;;
    *)
        echo "usage: $0 tools | info | netinst DIR | input|closure NETINST_DIR WORK OUT" >&2
        exit 2
        ;;
esac
