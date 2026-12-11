#!/usr/bin/env bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# Crea un directorio de ejecución y su medio de respuestas desatendido para una prueba de instalación de la ISO.
#
#   lab/iso-answers.sh RUNDIR [--disk /dev/vda] [--hostname NAME] [--no-cfg]
#
# RUNDIR (creado 0700, no debe existir) recibe contraseñas aleatorias (root.pw, admin.pw,
# mariadb.pw), una llave SSH de la ejecución (id_ed25519), las fuentes del medio bajo media/ y
# answers.iso: ISO 9660, etiqueta de volumen TLANIAANS, creada con xorriso en tlania/deb-build:13
# (DOCKER, por omisión "sudo -n docker"). En él:
#   tlania-answers.cfg  contraseña de root (crypt SHA-512), usuario "usuario" en el grupo sudo, el disco
#                       y cada clave de confirmación, nombre de host, claves sin conexión, apagado al final
#   firstboot.answers   contraseñas de root y de administrador de MariaDB (late-di.sh lo instala 0600)
#   late.sh             authorized_keys de root = la llave de la ejecución; una marca TLANIA-LATE-DONE con
#                       la cuenta de paquetes en ttyS0
# --no-cfg omite tlania-answers.cfg: el medio entonces NO debe hacer la instalación
# desatendida (ruta de fallo).
# Quien arranque una máquina con este medio conectado verá ese disco borrado sin
# ninguna pregunta: úselo solo con invitados de prueba desechables.
set -euo pipefail
usage() { sed -n '2,19p' "$0" | sed 's/^# \{0,1\}//'; }
[ $# -ge 1 ] || { usage >&2; exit 2; }
case $1 in -h|--help) usage; exit 0 ;; esac
run=$1; shift
disk=/dev/vda host=tlania nocfg=0
while [ $# -gt 0 ]; do
    case $1 in
        --disk) disk=$2; shift 2 ;;
        --hostname) host=$2; shift 2 ;;
        --no-cfg) nocfg=1; shift ;;
        *) echo "unknown option: $1" >&2; exit 2 ;;
    esac
done
DOCKER=${DOCKER:-sudo -n docker}
[ ! -e "$run" ] || { echo "$run exists" >&2; exit 1; }
mkdir -p "$run"; chmod 700 "$run"; umask 077
# docker toma una fuente -v no absoluta como un volumen con nombre: se monta la ruta absoluta
run=$(cd "$run" && pwd)
mkdir "$run/media"
for p in root admin mariadb; do
    # 20 caracteres de [A-Za-z0-9] más una cola fija con un dígito y un símbolo: pasa cracklib
    printf '%s-T1a' "$(tr -dc 'A-Za-z0-9' < /dev/urandom | head -c 20)" > "$run/$p.pw"
done
ssh-keygen -q -t ed25519 -N '' -C "t175-run" -f "$run/id_ed25519"
hash=$(openssl passwd -6 -stdin < "$run/root.pw")

if [ "$nocfg" = 0 ]; then
cat > "$run/media/tlania-answers.cfg" <<EOF
# Respuestas solo para pruebas: instalación desatendida y sin red de un invitado desechable
d-i debian-installer/locale string es_MX.UTF-8
d-i debian-installer/language string es
d-i debian-installer/country string MX
d-i keyboard-configuration/xkb-keymap select latam
d-i netcfg/enable boolean false
d-i ethdetect/module_select select no ethernet card
d-i netcfg/get_hostname string $host
d-i netcfg/get_domain string localdomain
d-i hw-detect/load_firmware boolean false
d-i passwd/root-login boolean true
d-i passwd/root-password-crypted password $hash
d-i passwd/make-user boolean true
d-i passwd/user-fullname string Usuario
d-i passwd/username string usuario
d-i passwd/user-password-crypted password $hash
d-i passwd/user-default-groups string audio cdrom video sudo
d-i time/zone string America/Mexico_City
d-i clock-setup/utc boolean true
d-i clock-setup/ntp boolean false
d-i partman-auto/disk string $disk
d-i partman-lvm/device_remove_lvm boolean true
d-i partman-md/device_remove_md boolean true
d-i partman-lvm/confirm boolean true
d-i partman-lvm/confirm_nooverwrite boolean true
d-i partman-partitioning/confirm_write_new_label boolean true
d-i partman/choose_partition select finish
d-i partman/confirm boolean true
d-i partman/confirm_nooverwrite boolean true
d-i apt-setup/no_mirror boolean true
d-i apt-setup/cdrom/set-next boolean false
d-i apt-setup/cdrom/set-failed boolean false
d-i grub-installer/bootdev string default
d-i finish-install/reboot_in_progress note
d-i debian-installer/exit/poweroff boolean true
EOF
fi
{ printf 'TLANIA_MARIADB_PASSWORD=%s\n' "$(cat "$run/mariadb.pw")"
  printf 'TLANIA_ADMIN_PASSWORD=%s\n' "$(cat "$run/admin.pw")"; } > "$run/media/firstboot.answers"
cat > "$run/media/late.sh" <<EOF
#!/bin/sh
# late.sh solo para pruebas: deja la llave de root de la corrida y la marca de fin en ttyS0
mkdir -p /root/.ssh && chmod 700 /root/.ssh
echo '$(cat "$run/id_ed25519.pub")' > /root/.ssh/authorized_keys
chmod 600 /root/.ssh/authorized_keys
echo "TLANIA-LATE-DONE packages=\$(dpkg-query -W | wc -l)" > /dev/ttyS0 2>/dev/null || true
EOF
chmod 0644 "$run/media/"*
# shellcheck disable=SC2086  # DOCKER may be "sudo -n docker"
$DOCKER run --rm -u "$(id -u):$(id -g)" -v "$run:/r" tlania/deb-build:13 \
    xorriso -as mkisofs -quiet -V TLANIAANS -J -r -o /r/answers.iso /r/media
chmod 0600 "$run/answers.iso"
echo "run directory: $run (answers.iso $(stat -c %s "$run/answers.iso") bytes)"
