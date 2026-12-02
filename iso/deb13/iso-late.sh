#!/bin/sh
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# Script tardío de prueba de concepto (se ejecuta in-target, como root, desde el late_command
# del preseed). Los dos repositorios de pool firmados llegan como tars opacos
# en el medio (apt-cdrom recorre todo el medio y falla con árboles
# dists/ firmados, véase build-remaster-iso.sh); late_command ya los
# desempaquetó en /opt/tlania-iso y copió el llavero público a
# /root. Este script instala las fuentes del pool (file:/opt, Signed-By,
# dos Origins), instala desde ellas los paquetes que el sistema sin conexión necesita, define el nombre de host e instala la
# unidad oneshot de primer arranque que
# registra en la consola serial la evidencia de verificación del pool (apt-get update + reinstalación,
# gpgv sobre Release.gpg).
set -eu

KEYRING_SRC=/root/tlania-archive-keyring.gpg
KEYRING=/etc/apt/keyrings/tlania-archive-keyring.gpg

# 1. Ancla de confianza: solo la llave pública de Tlania (signed-by más abajo).
mkdir -p /etc/apt/keyrings
cp "$KEYRING_SRC" "$KEYRING"

# 1b. Nombre de host: netcfg está deshabilitado (instalación sin conexión, véase preseed.cfg), por lo que
# nadie escribió /etc/hostname: debootstrap deja "debian". lab-late.sh
# (se ejecuta después de este) lo sobrescribe con el serial SMBIOS del laboratorio cuando hay uno.
if [ "$(cat /etc/hostname 2>/dev/null || true)" = debian ]; then
    echo tlania > /etc/hostname
    grep -q '^127\.0\.1\.1' /etc/hosts || printf '127.0.1.1\ttlania\n' >> /etc/hosts
fi

# 2. Los dos repositorios del disco (Origins distintos), desempaquetados en
#    /opt/tlania-iso por late_command.
#    - Tlania (nuestros paquetes, fijados por encima de 500 con las preferences de abajo)
#    - Tlania-ISO-Debian (cerradura congelada de Debian 13.8.0, prioridad por omisión)
cat > /etc/apt/sources.list.d/tlania-iso.sources <<'SOURCES'
Types: deb
URIs: file:/opt/tlania-iso/tlania
Suites: tlania-13
Components: main
Signed-By: /etc/apt/keyrings/tlania-archive-keyring.gpg

Types: deb
URIs: file:/opt/tlania-iso/debian
Suites: trixie-13.8.0
Components: main
Signed-By: /etc/apt/keyrings/tlania-archive-keyring.gpg
SOURCES

cat > /etc/apt/preferences.d/tlania-iso <<'PIN'
# D43: one Origin pinned above the default so Tlania packages always win
# against the frozen Debian closure; the closure stays at priority 500.
Package: *
Pin: release o=Tlania
Pin-Priority: 600
PIN

# 2b. Causa raíz de un intento anterior (observada 2026-11-21, logs/bios-install.log y
#     /var/log/installer/syslog del disco instalado): base-installer y
#     apt-setup dejan una línea `deb cdrom:` ACTIVA en /etc/apt/sources.list
#     mientras corre late_command (finish-install.d/10apt-cdrom-setup la comenta
#     solo DESPUÉS de que 07preseed haya ejecutado late_command). in-target no
#     monta el medio en /media/cdrom, así que apt-get update sale con 100:
#       Err:3 cdrom://[Debian GNU/Linux 13.8.0 ...] trixie Release
#       E: The repository 'cdrom://[...] trixie Release' does not have a
#          Release file.
#     El sistema instalado no debe depender del medio (todo lo que va más allá
#     del sistema base proviene del pool firmado), por lo que las entradas cdrom
#     se comentan aquí, exactamente como lo hará 10apt-cdrom-setup más tarde
#     con apt-setup/disable-cdrom-entries=true (su sed es idempotente).
sed -i 's/^\(deb\(-src\)\{0,1\} cdrom:\)/#\1/' /etc/apt/sources.list

# 3. Instalación sin conexión desde el pool. apt verifica Release.gpg/InRelease de
# ambos repositorios con el llavero anterior (se comprobó que apt 3.0/sqv
# aplica Signed-By incluso para fuentes file:).
apt-get update
DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
    openssh-server qemu-guest-agent gpgv tlania-hello

# 4. Oneshot de primer arranque: evidencia de verificación del pool en la consola serial
# (el patrón de "unidad oneshot de primer arranque", usado aquí
# como sonda de medición de la prueba de concepto).
mkdir -p /usr/local/lib/tlania-spike
cat > /usr/local/lib/tlania-spike/iso-pool-verify.sh <<'VERIFY'
#!/bin/sh
# S-ISO evidence probe: booted-system facts + on-disc pool verification
# (apt-get update, reinstall from the pool, gpgv on Release.gpg) against
# the unpacked pool and, when attached, the install media. Output goes to
# the serial console; the END marker carries the real exit status (every
# failed check increments rc).
exec >/dev/console 2>&1 </dev/null
export PAGER=cat SYSTEMD_PAGER=cat
KEYRING=/etc/apt/keyrings/tlania-archive-keyring.gpg
POOL_T=/opt/tlania-iso/tlania
POOL_D=/opt/tlania-iso/debian
rc=0
check() { "$@" || { rc=$((rc + 1)); echo "CHECK FAILED: $*"; }; }
echo "===== S-ISO VERIFY BEGIN ====="
n=$(cat /var/lib/tlania-spike/boot-count 2>/dev/null || echo 0)
n=$((n + 1)); mkdir -p /var/lib/tlania-spike; echo "$n" > /var/lib/tlania-spike/boot-count
echo "--- boot #$n from disk (systemd $(systemctl is-system-running || true)) ---"
date -u
uname -a
cat /proc/cmdline /etc/debian_version /etc/hostname
echo "--- firmware mode / SecureBoot state ---"
if [ -d /sys/firmware/efi ]; then
    echo "boot mode: UEFI"
    for v in /sys/firmware/efi/efivars/SecureBoot-*; do
        [ -e "$v" ] || { echo "SecureBoot variable: absent"; continue; }
        # 4 attribute bytes + 1 value byte
        echo "SecureBoot variable (1=enabled): $(od -An -tu1 "$v" | awk '{print $NF}')"
    done
    command -v mokutil >/dev/null && mokutil --sb-state
    dmesg | grep -i 'secure boot' || true
else
    echo "boot mode: BIOS (SeaBIOS)"
fi
echo "--- pool-installed packages ---"
check dpkg-query -W -f='${Package}\t${Version}\t${Status}\n' \
    openssh-server qemu-guest-agent gpgv tlania-hello
echo "--- apt sources (no cdrom entry may be active) ---"
grep -n cdrom /etc/apt/sources.list || true
echo "--- apt-get update against the on-disc pool (file:/opt/tlania-iso, Signed-By) ---"
check apt-get update
echo "--- apt-cache policy tlania-hello (origin + D43 pin) ---"
# apt-cache, not apt: apt 3.0's `apt policy` pipes through a pager, which
# blocked this oneshot on /dev/console ("Press RETURN to continue",
# observed in the first SB boot, logs/sb-boot.log.fw-retry1).
apt-cache policy tlania-hello
echo "--- install one pool package: tlania-hello (reinstall = fresh fetch) ---"
check env DEBIAN_FRONTEND=noninteractive apt-get install -y --reinstall tlania-hello
check tlania-hello
echo "--- gpgv: verify the pool Release signatures (unpacked from the media) ---"
check gpgv --keyring "$KEYRING" \
    $POOL_T/dists/tlania-13/Release.gpg $POOL_T/dists/tlania-13/Release
check gpgv --keyring "$KEYRING" \
    $POOL_D/dists/trixie-13.8.0/Release.gpg $POOL_D/dists/trixie-13.8.0/Release
echo "--- on-disc media evidence (if the ISO is still attached) ---"
mkdir -p /cdrom
if mount -t iso9660 -o ro /dev/sr0 /cdrom 2>/dev/null; then
    sha256sum /cdrom/pool/tlania-pool.tar /cdrom/pool/debian-pool.tar
    check cmp /cdrom/pool/tlania-archive-keyring.gpg "$KEYRING"
    echo "media keyring == installed keyring"
    umount /cdrom
else
    echo "(install media not attached; pool already unpacked on disk)"
fi
echo "--- pool closure facts ---"
echo "Tlania repo Packages entries:   $(grep -c '^Package:' $POOL_T/dists/tlania-13/main/binary-amd64/Packages)"
echo "Debian closure entries:         $(grep -c '^Package:' $POOL_D/dists/trixie-13.8.0/main/binary-amd64/Packages)"
sha256sum $POOL_T/pool/main/t/tlania-hello/tlania-hello_*.deb
echo "===== S-ISO VERIFY END rc=$rc ====="
exit "$rc"
VERIFY
chmod 755 /usr/local/lib/tlania-spike/iso-pool-verify.sh

cat > /etc/systemd/system/tlania-iso-verify.service <<'UNIT'
[Unit]
Description=S-ISO spike: on-disc pool verification evidence
After=multi-user.target

[Service]
Type=oneshot
ExecStart=/usr/local/lib/tlania-spike/iso-pool-verify.sh
RemainAfterExit=yes

[Install]
WantedBy=multi-user.target
UNIT

systemctl enable tlania-iso-verify.service

# 5. Prueba de inicio de sesión en la consola serial para las pruebas de arranque: inicio de sesión automático de root
# en ttyS0 (lab-late.sh agrega console=ttyS0 a la línea de comandos del kernel
# instalado), de modo que el registro serial muestra un shell accesible sin
# teclear nada. Solo para medios desechables de prueba de concepto.
mkdir -p /etc/systemd/system/serial-getty@ttyS0.service.d
cat > /etc/systemd/system/serial-getty@ttyS0.service.d/autologin.conf <<'GETTY'
[Service]
ExecStart=
ExecStart=-/sbin/agetty --autologin root -o '-p -f root' 115200 ttyS0 $TERM
GETTY

# Marca para el registro del instalador: todo lo que aparece arriba de esta línea y menciona
# "Setting up" en esta ejecución in-target proviene del pool del disco.
echo "S-ISO-LATE-DONE"
