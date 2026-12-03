#!/bin/sh
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# late-di.sh: preseed/late_command de la ISO de Tlania. Se ejecuta en el ramdisk de d-i (busybox
# sh) desde el initrd adicional como /tlania-di/late-di.sh, con el sistema instalado en /target.
# Todo paso debe tener éxito: una salida distinta de cero hace que d-i muestre "Failed to run preseeded command"
# en lugar de terminar con un disco a medio configurar.
#
#   1. la fuente APT sin conexión: los dos pools desempaquetados por 55tlania-pool y sus entradas
#      de apt-setup están presentes (falla en caso contrario);
#   2. in-target.sh: entradas cdrom comentadas, extras de hardware desde el pool, cada
#      paquete instalado a la versión del pool cuando el pool tiene una más nueva, nombre de host (y
#      /etc/hosts que lo resuelve), unidades de primer arranque habilitadas, purga de la configuración de los paquetes
#      reemplazados durante la instalación (estado rc), y luego las fuentes deb822 de Debian (que nunca se
#      usan durante la instalación);
#   3. entrega del medio de respuestas: firstboot.answers -> /target/etc/tlania-firstboot.answers
#      (root 0600), y luego el late.sh del medio en el sistema destino;
#   4. /target/root/tlania-install.log (0600): lo que se hizo, nunca el valor de una respuesta.
set -e
T=/target
LOG=$T/root/tlania-install.log
KEEP=/var/lib/tlania-answers
POOL=/var/lib/tlania/pool

umask 077
: >> "$LOG"
chmod 600 "$LOG"
log() { echo "$(date -u +%Y-%m-%dT%H:%M:%SZ) late-di: $*" >> "$LOG"; logger -t tlania-late "$*"; }
fail() { log "FAILED: $*"; exit 1; }

log "start"
for d in tlania/dists/tlania-13-testing debian/dists/trixie-tlania-iso; do
    [ -f "$T$POOL/$d/InRelease" ] || fail "pool $POOL/$d missing on the target"
done
grep -q "^deb .*file:$POOL/tlania " "$T/etc/apt/sources.list" || fail "no apt entry for $POOL/tlania"
grep -q "^deb .*file:$POOL/debian " "$T/etc/apt/sources.list" || fail "no apt entry for $POOL/debian"
log "offline APT source: $POOL (tlania-13-testing, trixie-tlania-iso)"

cp /tlania-di/in-target.sh "$T/root/tlania-in-target.sh"
in-target sh /root/tlania-in-target.sh || { rm -f "$T/root/tlania-in-target.sh"; fail "in-target.sh"; }
rm -f "$T/root/tlania-in-target.sh"

if [ -f "$KEEP/firstboot.answers" ]; then
    cp "$KEEP/firstboot.answers" "$T/etc/tlania-firstboot.answers"
    chown 0:0 "$T/etc/tlania-firstboot.answers"
    chmod 600 "$T/etc/tlania-firstboot.answers"
    log "answers medium: firstboot.answers installed as /etc/tlania-firstboot.answers (0600)"
fi
if [ -f "$KEEP/late.sh" ]; then
    cp "$KEEP/late.sh" "$T/root/tlania-answers-late.sh"
    log "answers medium: running its late.sh in the target"
    in-target sh /root/tlania-answers-late.sh || { rm -f "$T/root/tlania-answers-late.sh"; fail "answers late.sh"; }
    rm -f "$T/root/tlania-answers-late.sh"
fi
rm -rf "$KEEP"
log "done"
