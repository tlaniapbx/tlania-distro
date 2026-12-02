#!/bin/sh
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# Se ejecuta dentro del sistema instalado al final del instalador de Debian
# (late_command del preseed). Solo comodidades de laboratorio; nada específico de Tlania.
set -eu

# Nombre de host a partir del número de serie SMBIOS que establece lab/pve-create-vm.sh.
serial=$(cat /sys/class/dmi/id/product_serial 2>/dev/null || true)
if printf '%s' "$serial" | grep -Eq '^[a-z][a-z0-9-]{1,62}$'; then
    printf '%s\n' "$serial" > /etc/hostname
    sed -i "s/^127\.0\.1\.1.*/127.0.1.1\t$serial/" /etc/hosts
fi

# SSH: solo llave.
cat > /etc/ssh/sshd_config.d/10-lab.conf <<'CONF'
PermitRootLogin prohibit-password
PasswordAuthentication no
CONF

# Consola serial como vía de recuperación (`qm terminal` de Proxmox).
mkdir -p /etc/default/grub.d
cat > /etc/default/grub.d/10-lab-serial.cfg <<'CONF'
GRUB_CMDLINE_LINUX="console=tty0 console=ttyS0,115200"
GRUB_TERMINAL="console serial"
GRUB_SERIAL_COMMAND="serial --unit=0 --speed=115200"
CONF
update-grub
