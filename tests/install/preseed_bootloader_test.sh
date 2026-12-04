#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# preseed_bootloader_test.sh [PRESEED]: respuestas de grub-installer en el preseed de la ISO.
#   bash tests/install/preseed_bootloader_test.sh     # verifica iso/preseed/preseed.cfg
# Con firmware BIOS (SeaBIOS), sin grub-installer/bootdev d-i se detiene en "Dispositivo donde
# instalar el cargador de arranque" (grub-pc); "default" es el dispositivo principal según el
# ejemplo de preseed de Debian trixie (https://www.debian.org/releases/trixie/example-preseed.txt).
# 1. el verificador falla sobre una copia sin grub-installer/bootdev y sin grub-installer/only_debian;
# 2. el archivo real responde bootdev "default" y only_debian true, cada uno una sola vez.
# Necesita bash, sed, grep, awk. Sin root, sin red.
set -u
d=$(cd "$(dirname "$0")/../.." && pwd)
P=${1:-$d/iso/preseed/preseed.cfg}
pass=0 failed=0
ok()  { pass=$((pass + 1)); echo "ok   - $*"; }
bad() { failed=$((failed + 1)); echo "FAIL - $*"; }

REQUIRED='d-i grub-installer/bootdev string default
d-i grub-installer/only_debian boolean true'

# check_bootloader FILE: 0 cuando cada línea REQUIRED aparece exactamente una vez (sin comentarios,
# espacios normalizados) y su clave no se responde con otro valor; en otro caso imprime el motivo.
check_bootloader() {
    local f=$1 norm line k rc=0
    norm=$(sed -e 's/#.*//' -e 's/[[:space:]]\{1,\}/ /g' -e 's/^ //' -e 's/ $//' "$f" | grep -v '^$')
    while IFS= read -r line; do
        k=$(awk '{print $2}' <<< "$line")
        [ "$(awk -v k="$k" '$2 == k' <<< "$norm" | wc -l)" = 1 ] || { echo "  $k not answered exactly once"; rc=1; }
        grep -qxF "$line" <<< "$norm" || { echo "  missing: $line"; rc=1; }
    done <<< "$REQUIRED"
    return $rc
}

W=$(mktemp -d)
trap 'rm -rf "$W"' EXIT

# --- 1. el verificador
grep -v 'grub-installer/bootdev' "$P" > "$W/nobootdev.cfg"
if check_bootloader "$W/nobootdev.cfg" >/dev/null; then bad "check_bootloader fails without grub-installer/bootdev"; else ok "check_bootloader fails without grub-installer/bootdev"; fi
grep -v 'grub-installer/only_debian' "$P" > "$W/noonly.cfg"
if check_bootloader "$W/noonly.cfg" >/dev/null; then bad "check_bootloader fails without grub-installer/only_debian"; else ok "check_bootloader fails without grub-installer/only_debian"; fi
{ cat "$P"; echo 'd-i grub-installer/bootdev string /dev/sda'; } > "$W/twobootdev.cfg"
if check_bootloader "$W/twobootdev.cfg" >/dev/null; then bad "check_bootloader fails with a second bootdev answer"; else ok "check_bootloader fails with a second bootdev answer"; fi

# --- 2. el archivo real
if out=$(check_bootloader "$P"); then ok "$(basename "$P"): grub-installer/bootdev default and only_debian true"
else bad "$(basename "$P"): grub-installer answers"; echo "$out"; fi

echo "preseed_bootloader: pass=$pass fail=$failed"
[ "$failed" -eq 0 ]
