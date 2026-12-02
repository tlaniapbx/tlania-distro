#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# fetch-ovmf.sh: firmware de Secure Boot para las pruebas de instalación con QEMU (lo usa
# lab/qemu-iso-install.sh --firmware uefi-sb).
#
#   iso/fetch-ovmf.sh OUTDIR
#
# Descarga el paquete "ovmf" de Debian 13 con apt en la imagen de compilación tlania/deb-build:13 (DOCKER,
# por omisión "sudo -n docker"; apt verifica el paquete contra el archivo Release firmado) y conserva,
# de ese único paquete, para que el código y las variables provengan de la misma compilación:
#   OVMF_CODE_4M.secboot.fd  código con Secure Boot y SMM (OVMF_CODE_4M.ms.fd es un enlace simbólico a él)
#   OVMF_VARS_4M.ms.fd       variables con las llaves de Microsoft inscritas y Secure Boot activado: se
#                            confía en la Microsoft UEFI CA que firma el shim de Debian, como en hardware
#                            real
# más SOURCE.txt (nombre de archivo del paquete y su sha256). QEMU necesita -machine q35,smm=on y
# -global driver=cfi.pflash01,property=secure,value=on con este código.
set -euo pipefail
case ${1:-} in -h|--help|'') sed -n '2,15p' "$0" | sed 's/^# \{0,1\}//'; [ -n "${1:-}" ]; exit $? ;; esac
out=$(readlink -f "$1")
mkdir -p "$out"
DOCKER=${DOCKER:-sudo -n docker}
w=$(mktemp -d); chmod 777 "$w"
trap 'rm -rf "$w"' EXIT
# shellcheck disable=SC2086  # DOCKER may be "sudo -n docker"
$DOCKER run --rm -u 0 -v "$w:/o" "${DEB_BUILD_IMAGE:-tlania/deb-build:13}" bash -c '
    set -e; apt-get -qq update >/dev/null; cd /o; apt-get -qq download ovmf >/dev/null
    dpkg-deb -x ovmf_*.deb x
    cp x/usr/share/OVMF/OVMF_CODE_4M.secboot.fd x/usr/share/OVMF/OVMF_VARS_4M.ms.fd x/usr/share/OVMF/OVMF_CODE_4M.fd x/usr/share/OVMF/OVMF_VARS_4M.fd .
    rm -rf x; chown -R '"$(id -u):$(id -g)"' /o'
cp "$w/OVMF_CODE_4M.secboot.fd" "$w/OVMF_VARS_4M.ms.fd" "$w/OVMF_CODE_4M.fd" "$w/OVMF_VARS_4M.fd" "$out/"
(cd "$w" && sha256sum ovmf_*.deb) > "$out/SOURCE.txt"
cat "$out/SOURCE.txt"
