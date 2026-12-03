#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# Verificación estática de docker/deb/Dockerfile: la fuente apt local usada para instalar el conjunto de .deb
# (file:/opt/tlania-repo) es solo de compilación. El RUN que la agrega también la elimina junto con el
# repositorio copiado, así que `apt-get update` en la imagen nunca lee una fuente que ya no existe.
# Uso: bash docker/tests/deb_image_sources_test.sh   (no necesita docker)
set -u
df=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/deb/Dockerfile
fail=0
ok() { echo "PASS: $1"; }
bad() { echo "FAIL: $1"; fail=1; }
[ -f "$df" ] || { echo "FAIL: $df not found"; exit 1; }
# las instrucciones RUN, una por línea (continuaciones unidas)
runs=$(sed -e ':a' -e '/\\$/N; s/\\\n//; ta' "$df" | grep -E '^RUN ')
adder=$(printf '%s\n' "$runs" | grep -F 'tlania-local.list' | grep -F 'file:/opt/tlania-repo')
[ -n "$adder" ] && ok "a RUN adds the local source" || bad "no RUN adds file:/opt/tlania-repo"
printf '%s\n' "$adder" | grep -Eq 'rm -f /etc/apt/sources.list.d/tlania-local.list' \
    && ok "the same RUN removes /etc/apt/sources.list.d/tlania-local.list" \
    || bad "the RUN that adds the local source does not remove tlania-local.list"
printf '%s\n' "$adder" | grep -Eq 'rm -rf (.* )?/opt/tlania-repo( |$)' \
    && ok "the same RUN removes /opt/tlania-repo" \
    || bad "the RUN that adds the local source does not remove /opt/tlania-repo"
exit $fail
