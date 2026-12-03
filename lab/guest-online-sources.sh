#!/usr/bin/env bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# Prepara las fuentes APT de un invitado instalado desde la ISO para las etapas en línea (solo de prueba).
# Se ejecuta en el invitado como root mediante lab/qemu-iso-install.sh (ssh ... bash -s < este archivo):
#
#   guest-online-sources.sh [DIR]      DIR por omisión es /etc/apt/sources.list.d
#
# 1. todo *.sources / *.list cuyos URI apunten a un host de Tlania (el repositorio en línea de Tlania,
#    aún no publicado) se renombra a *.disabled; el pool del medio (file:/var/lib/tlania/
#    pool) y las fuentes de Debian permanecen, incluso cuando sus comentarios mencionan a Tlania;
# 2. se agrega una fuente de espejo de Debian (DIR/t175-debian.sources) solo cuando ninguna fuente habilitada
#    apunta a deb.debian.org (la etapa setup de la batería instala herramientas de compilación con apt-get).
# Una línea por cambio en stdout: "disabled PATH" o "added PATH".
set -euo pipefail
dir=${1:-/etc/apt/sources.list.d}
shopt -s nullglob
for f in "$dir"/*.sources "$dir"/*.list; do
    # URI de un stanza deb822 o el campo URI de una entrada "deb" de una línea
    uris=$(sed -nE 's/^URIs:[[:space:]]*//p; s/^deb(-src)?[[:space:]]+(\[[^]]*\][[:space:]]+)?([^[:space:]]+).*/\3/p' "$f")
    grep -qi 'tlania' <<< "$uris" || continue
    grep -qv '^file:' <<< "$uris" || continue
    mv "$f" "$f.disabled"
    echo "disabled $f"
done
enabled=("$dir"/*.sources "$dir"/*.list)
if [ ${#enabled[@]} = 0 ] || ! grep -qsE '^(URIs:[[:space:]]*|deb[[:space:]]+(\[[^]]*\][[:space:]]+)?)https?://deb\.debian\.org/debian([[:space:]/]|$)' \
        "${enabled[@]}"; then
    printf '%s\n' "Types: deb" "URIs: http://deb.debian.org/debian" "Suites: trixie trixie-updates" \
        "Components: main" "Signed-By: /usr/share/keyrings/debian-archive-keyring.pgp" "" "Types: deb" \
        "URIs: http://deb.debian.org/debian-security" "Suites: trixie-security" "Components: main" \
        "Signed-By: /usr/share/keyrings/debian-archive-keyring.pgp" > "$dir/t175-debian.sources"
    echo "added $dir/t175-debian.sources"
fi
