#!/bin/sh
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# early.sh STAGE: preseed/early_command de la ISO de Tlania. Se ejecuta en el ramdisk de d-i
# (busybox sh) desde el initrd adicional, como /tlania-di/early.sh.
#
#   boot   justo después de leer /preseed.cfg (antes de la primera pregunta)
#   cdrom  después de montar el medio (file-preseed carga /cdrom/tlania/stage2.cfg)
#
# 1. Error #1110957 de Debian: finish-install.d/08hw-detect puede entrar en bucle con "insert the media"
#    cuando sources.list ya no tiene una entrada cdrom activa; se elimina. Lo que instalaría (agente de
#    invitado, microcódigo de CPU) lo instala en su lugar in-target.sh desde el pool.
# 2. Instala el generador de apt-setup 55tlania-pool (copia los pools firmados a /target)
#    antes de que se desempaquete el udeb de apt-setup; udpkg conserva un archivo que no le pertenece.
# 3. Instala el paso de finish-install 94tlania-quiesce (detiene los procesos que quedan en /target
#    antes de 95umount, para que el primer arranque no recupere el journal de ext4).
# 4. Medio de respuestas (función del producto, documentada en iso/README.md): un volumen con etiqueta
#    TLANIAANS (ISO 9660 o FAT) con tlania-answers.cfg hace la instalación desatendida; sus
#    respuestas se cargan con debconf-set-selections. Archivos opcionales en él: firstboot.answers
#    y late.sh, conservados en el ramdisk para late-di.sh. Sin el volumen, o sin
#    tlania-answers.cfg en él, nada cambia y la instalación sigue siendo asistida.
#    RIESGO: cualquier equipo que arranque desde esta ISO con un volumen así conectado se borra
#    y se instala sin hacer ninguna pregunta.
stage=${1:-boot}
# R: prefijo de raíz, vacío en d-i; iso/tests/preseed_test.sh ejecuta este script en un árbol temporal.
R=${TLANIA_DI_ROOT:-}
LABEL=TLANIAANS
KEEP=$R/var/lib/tlania-answers
DONE=$R/var/run/tlania-answers.done
MNT=$R/media/tlaniaans

log() { logger -t tlania-early "$*"; }

rm -f "$R/usr/lib/finish-install.d/08hw-detect"

mkdir -p "$R/usr/lib/apt-setup/generators"
cp "$R/tlania-di/55tlania-pool" "$R/usr/lib/apt-setup/generators/55tlania-pool"
chmod 755 "$R/usr/lib/apt-setup/generators/55tlania-pool"

mkdir -p "$R/usr/lib/finish-install.d"
cp "$R/tlania-di/94tlania-quiesce" "$R/usr/lib/finish-install.d/94tlania-quiesce"
chmod 755 "$R/usr/lib/finish-install.d/94tlania-quiesce"

[ -e "$DONE" ] && exit 0

find_answers_volume() {
    if [ -e "$R/dev/disk/by-label/$LABEL" ]; then
        readlink -f "$R/dev/disk/by-label/$LABEL"
        return 0
    fi
    for dev in "$R"/dev/sr* "$R"/dev/vd* "$R"/dev/sd* "$R"/dev/hd* "$R"/dev/nvme*n* "$R"/dev/mmcblk*; do
        [ -b "$dev" ] || { [ -n "$R" ] && [ -f "$dev" ]; } || continue
        if [ "$(blkid -o value -s LABEL "$dev" 2>/dev/null)" = "$LABEL" ]; then
            echo "$dev"
            return 0
        fi
    done
    return 1
}

modprobe isofs 2>/dev/null || true
modprobe vfat 2>/dev/null || true
dev=$(find_answers_volume) || { log "stage $stage: no $LABEL volume"; exit 0; }
mkdir -p "$MNT"
if ! mount -t iso9660 -o ro "$dev" "$MNT" 2>/dev/null &&
   ! mount -t vfat -o ro "$dev" "$MNT" 2>/dev/null; then
    log "stage $stage: $LABEL on $dev cannot be mounted; attended install"
    exit 0
fi
if [ -f "$MNT/tlania-answers.cfg" ]; then
    mkdir -p "$KEEP"
    chmod 700 "$KEEP"
    for f in firstboot.answers late.sh; do
        if [ -f "$MNT/$f" ]; then
            cp "$MNT/$f" "$KEEP/$f"
            chmod 600 "$KEEP/$f"
        fi
    done
    if debconf-set-selections "$MNT/tlania-answers.cfg"; then
        : > "$DONE"
        log "stage $stage: answers loaded from $LABEL on $dev (unattended install)"
    else
        log "stage $stage: tlania-answers.cfg on $dev does not load; attended install"
        rm -rf "$KEEP"
    fi
else
    : > "$DONE"
    log "stage $stage: $LABEL on $dev has no tlania-answers.cfg; attended install"
fi
umount "$MNT" 2>/dev/null || true
# Un disco de respuestas en una segunda unidad óptica haría después que el `apt-cdrom add` de apt-setup
# falle ("no package files", recorre cada unidad; visto en QEMU 2026-11-22): una vez leído, la
# unidad se desconecta del kernel durante el resto de la instalación.
case $dev in
    */sr[0-9]*)
        if echo 1 > "$R/sys/block/${dev##*/}/device/delete" 2>/dev/null; then
            log "stage $stage: optical drive ${dev##*/} with $LABEL detached"
        fi ;;
esac
exit 0
