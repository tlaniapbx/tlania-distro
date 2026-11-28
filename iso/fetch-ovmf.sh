#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# fetch-ovmf.sh: Secure Boot firmware for the QEMU install tests (T17.5a; used by
# lab/qemu-iso-install.sh --firmware uefi-sb).
#
#   iso/fetch-ovmf.sh OUTDIR
#
# Downloads Debian 13's "ovmf" package with apt in the build image tlania/deb-build:13 (DOCKER,
# default "sudo -n docker"; apt checks the package against the signed Release file) and keeps,
# from that one package, so code and variables come from the same build:
#   OVMF_CODE_4M.secboot.fd  code with Secure Boot and SMM (OVMF_CODE_4M.ms.fd is a symlink to it)
#   OVMF_VARS_4M.ms.fd       variables with the Microsoft keys enrolled and Secure Boot on: the
#                            Microsoft UEFI CA that signs Debian's shim is trusted, as on real
#                            hardware
# plus SOURCE.txt (package file name and its sha256). QEMU needs -machine q35,smm=on and
# -global driver=cfi.pflash01,property=secure,value=on with this code.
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
