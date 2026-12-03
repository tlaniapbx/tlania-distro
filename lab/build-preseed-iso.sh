#!/usr/bin/env bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# Construye la ISO de instalación desatendida de laboratorio a partir de la netinst oficial de Debian 13.
#
#   lab/build-preseed-iso.sh --pubkey FILE --root-hash-file FILE --out DIR
#                            [--version X.Y.Z] [--mirror URL]
#
# Pasos: descarga la netinst y SHA512SUMS{,.sign}; verifica la firma
# con la llave de firma de Debian CD (huella fijada abajo) y el checksum de la
# ISO; agrega preseed.cfg, la llave pública SSH y lab-late.sh al
# initrd del instalador; reemplaza el menú UEFI de GRUB; conserva los registros
# de arranque originales (xorriso "replay"). El resultado arranca solo por UEFI hacia la
# instalación desatendida y BORRA EL PRIMER DISCO de la máquina que arranca.
#
# Se ejecuta en cualquier sistema Debian 13 con: xorriso cpio gzip gpgv wget
# debian-keyring. No necesita acceso a Proxmox ni ningún secreto: la contraseña
# de root llega como un hash crypt(3) en un archivo.
set -euo pipefail

CD_KEY_FPR=DF9B9C49EAA9298432589D76DA87E80D6294BE9B
ROLE_KEYRING=/usr/share/keyrings/debian-role-keys.gpg
here=$(cd "$(dirname "$0")" && pwd)

die() { printf 'ERROR: %s\n' "$*" >&2; exit 1; }
usage() { sed -n '2,17p' "$0" | sed 's/^# \{0,1\}//'; }

pubkey="" hash_file="" out="" version="" mirror="https://cdimage.debian.org/debian-cd"
while [ $# -gt 0 ]; do
    case $1 in
        --pubkey) pubkey=$2; shift 2 ;;
        --root-hash-file) hash_file=$2; shift 2 ;;
        --out) out=$2; shift 2 ;;
        --version) version=$2; shift 2 ;;
        --mirror) mirror=$2; shift 2 ;;
        -h|--help) usage; exit 0 ;;
        *) die "unknown option: $1" ;;
    esac
done
[ -r "$pubkey" ] || die "--pubkey FILE is required"
[ -r "$hash_file" ] || die "--root-hash-file FILE is required"
[ -n "$out" ] || die "--out DIR is required"
for tool in xorriso cpio gzip gpgv gpg wget sha512sum; do
    command -v "$tool" >/dev/null || die "missing tool: $tool"
done
[ -r "$ROLE_KEYRING" ] || die "missing $ROLE_KEYRING (package debian-keyring)"
pubkey=$(realpath "$pubkey")
root_hash=$(tr -d '\n' < "$hash_file")
[[ $root_hash == \$[0-9a-z]*\$* ]] || die "the root hash file does not hold a crypt(3) hash"

mkdir -p "$out"
out=$(cd "$out" && pwd)
dir=${version:-current}
base="$mirror/$dir/amd64/iso-cd"

cd "$out"
wget -q -O SHA512SUMS "$base/SHA512SUMS"
wget -q -O SHA512SUMS.sign "$base/SHA512SUMS.sign"

# Se confía solo en la llave de firma fijada de Debian CD, tomada de debian-keyring.
keyring=$(mktemp)
trap 'rm -f "$keyring"' EXIT
gpg --batch --no-default-keyring --keyring "$ROLE_KEYRING" --export "$CD_KEY_FPR" > "$keyring"
[ -s "$keyring" ] || die "Debian CD signing key $CD_KEY_FPR not found in $ROLE_KEYRING"
gpgv --keyring "$keyring" SHA512SUMS.sign SHA512SUMS

iso=$(awk '$2 ~ /^debian-[0-9.]+-amd64-netinst\.iso$/ {print $2}' SHA512SUMS)
[ -n "$iso" ] || die "no netinst entry in SHA512SUMS"
[ -f "$iso" ] || wget -q -O "$iso.part" "$base/$iso"
[ -f "$iso" ] || mv "$iso.part" "$iso"
grep " $iso\$" SHA512SUMS | sha512sum -c -

work=$(mktemp -d)
trap 'rm -rf "$keyring" "$work"' EXIT
mkdir "$work/extra"
sed "s|@ROOT_PASSWORD_HASH@|$root_hash|" "$here/preseed/trixie-minimal.cfg" > "$work/extra/preseed.cfg"
grep -q '@ROOT_PASSWORD_HASH@' "$work/extra/preseed.cfg" && die "placeholder left in preseed.cfg"
cp "$pubkey" "$work/extra/lab-authorized_keys"
cp "$here/preseed/lab-late.sh" "$work/extra/lab-late.sh"

# El kernel desempaqueta en orden los archivos initramfs concatenados.
xorriso -osirrox on -indev "$iso" -extract /install.amd/initrd.gz "$work/initrd.gz" 2>/dev/null
chmod u+w "$work/initrd.gz"
(cd "$work/extra" && find . -type f | cpio --quiet -o -H newc -R 0:0 | gzip -9) >> "$work/initrd.gz"

result="tlania-lab-${iso%.iso}-preseed.iso"
rm -f "$result"
xorriso -indev "$iso" -outdev "$result" \
    -boot_image any replay \
    -map "$work/initrd.gz" /install.amd/initrd.gz \
    -map "$here/preseed/grub.cfg" /boot/grub/grub.cfg 2>"$work/xorriso.log" ||
    { cat "$work/xorriso.log" >&2; die "xorriso failed"; }
sha512sum "$result" > "$result.sha512"
printf 'source=%s\nsource_sha512=%s\nresult=%s\n' "$iso" \
    "$(awk -v f="$iso" '$2 == f {print $1}' SHA512SUMS)" "$out/$result"
