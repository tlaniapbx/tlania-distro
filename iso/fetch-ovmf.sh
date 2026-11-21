#!/bin/bash
# fetch-ovmf.sh: Secure Boot firmware for the QEMU tests (test-install.sh --firmware uefi-sb).
#   iso/fetch-ovmf.sh OUTDIR      (default /home/desarrollo/tlania-lab/iso/ovmf-almalinux)
# Downloads AlmaLinux 10's edk2-ovmf (signature checked by dnf/rpm -K) in the ISO build image
# and keeps OVMF_CODE.secboot.fd + OVMF_VARS.secboot.fd ("SB+SMM, SB enabled, MS certs
# enrolled"): the Microsoft UEFI CA that signs shim is enrolled, as on real hardware. The code and
# vars files must come from the same build, so both are taken from this one package.
set -euo pipefail
out=$(readlink -f "${1:-/home/desarrollo/tlania-lab/iso/ovmf-almalinux}")
mkdir -p "$out"
${DOCKER:-docker} run --rm -v "$out:/o" "${ISOBUILD_IMAGE:-tlania/isobuild:alma10}" bash -c '
    set -e; cd /tmp; dnf -q download edk2-ovmf >/dev/null
    rpm -K edk2-ovmf-*.rpm | grep -q "digests signatures OK"
    rpm2cpio edk2-ovmf-*.rpm | cpio -idm --quiet
    cp usr/share/edk2/ovmf/OVMF_CODE.secboot.fd usr/share/edk2/ovmf/OVMF_VARS.secboot.fd /o/
    ls edk2-ovmf-*.rpm > /o/SOURCE.txt
    chown -R '"$(id -u):$(id -g)"' /o'
cat "$out/SOURCE.txt"
