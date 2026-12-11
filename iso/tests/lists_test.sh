#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# shellcheck disable=SC2015  # ok/bad siempre devuelven 0
# lists_test.sh: las listas y nombres de paquetes del instalador.
#   bash iso/tests/lists_test.sh
# 1. todo nombre en iso/packages/*.list existe en trixie (main o non-free-firmware, amd64), excepto los
#    paquetes de Tlania nombrados en tlania_own (tlania-dahdi y los tres de voice.list),
#    verificado con apt-cache en un árbol apt sin privilegios (necesita red hacia deb.debian.org;
#    TLANIA_TEST_OFFLINE=1 omite esta parte y lo indica);
# 2. ningún nombre de componente (previo al renombrado) en los scripts del instalador: iso/ y netinstall/, excepto
#    iso/lists/component-names.conf (la propia correspondencia);
# 3. las respuestas debconf de paquetes tienen un solo archivo, iso/preseed/debconf-product.cfg: el preseed
#    lo incluye y el netinstall lo aplica (esa mitad espera al netinstall de Debian
#    y se informa como tal mientras el script siga siendo el de EL10).
set -u
d=$(cd "$(dirname "$0")/../.." && pwd)
# shellcheck source=iso/lib/iso-build.sh
. "$d/iso/lib/iso-build.sh"
pass=0 failed=0
ok()  { pass=$((pass + 1)); echo "ok   - $*"; }
bad() { failed=$((failed + 1)); echo "FAIL - $*"; }
W=$(mktemp -d)
trap 'rm -rf "$W"' EXIT

# --- 1. los nombres existen en trixie
lists=("$d"/iso/packages/*.list)
names=$(list_names "${lists[@]}" | sort -u)
[ -n "$names" ] && ok "lists: $(wc -w <<< "$names") names in ${#lists[@]} files" || bad "no names in iso/packages/*.list"
if [ "${TLANIA_TEST_OFFLINE:-0}" = 1 ]; then
    echo "skip - trixie name check (TLANIA_TEST_OFFLINE=1)"
else
    r=$W/apt
    apt_root_init "$r"
    printf 'Types: deb\nURIs: http://deb.debian.org/debian\nSuites: trixie\nComponents: main non-free-firmware\nSigned-By: /usr/share/keyrings/debian-archive-keyring.pgp\n' \
        > "$r/etc/apt/sources.list.d/debian.sources"
    if APT_CONFIG=$r/apt.conf apt-get -qq update > "$W/update.log" 2>&1; then
        # los nombres que Tlania publica por sí misma (tlania-dahdi de la fuente tlania-release; el módulo de voz,
        # tlania-piper y sus voces de la fuente tlaniapbx) no están
        # en Debian: se listan aquí uno por uno, de modo que un nombre de Debian mal escrito siga fallando
        tlania_own=" tlania-dahdi tlaniapbx-module-ttsprompts tlania-piper tlania-piper-voices-es-mx "
        for n in $names; do
            if [[ $tlania_own == *" $n "* ]]; then
                ok "Tlania package, not looked up in trixie: $n"
            elif APT_CONFIG=$r/apt.conf apt-cache show --no-all-versions "$n" 2>/dev/null | grep -q "^Package: $n$"; then
                ok "in trixie: $n"
            else bad "not in trixie: $n"; fi
        done
    else
        bad "apt-get update against deb.debian.org (set TLANIA_TEST_OFFLINE=1 without network)"; tail -3 "$W/update.log"
    fi
fi

# --- 2. ningún nombre de componente previo al renombrado en los scripts del instalador
hits=$(cd "$d" && grep -rniE 'issabel' iso netinstall 2>/dev/null |
    grep -vE '^iso/lists/component-names\.conf:|^iso/tests/lists_test\.sh:')
if [ -z "$hits" ]; then ok "no component (pre-rename) name in iso/ and netinstall/"
else bad "component names outside iso/lists/component-names.conf:"; echo "$hits"; fi
# la propia correspondencia contiene los nombres de Debian/Tlania: no queda ningún nombre de la plataforma anterior en ella
hits=$(grep -niE 'issabel' "$d/iso/lists/component-names.conf" | grep -v '^[0-9]*:#')
if [ -z "$hits" ]; then ok "iso/lists/component-names.conf holds no Issabel name"
else bad "Issabel names in iso/lists/component-names.conf:"; echo "$hits"; fi

# --- 3. un archivo de respuestas debconf para ambos instaladores
if grep -qE '^d-i preseed/include string debconf-product.cfg$' "$d/iso/preseed/preseed.cfg" &&
   [ -s "$d/iso/preseed/debconf-product.cfg" ]; then
    ok "the ISO preseed includes iso/preseed/debconf-product.cfg"
else bad "the ISO preseed includes iso/preseed/debconf-product.cfg"; fi
ni=$d/netinstall/tlania-netinstall.sh
if grep -q 'debconf-product.cfg' "$ni" 2>/dev/null; then
    ok "the netinstall applies debconf-product.cfg"
elif grep -qE '\bdnf\b' "$ni" 2>/dev/null; then
    echo "skip - the netinstall is still the EL10 script; its use of debconf-product.cfg is T17.4"
else
    bad "the netinstall does not apply iso/preseed/debconf-product.cfg"
fi

echo "$pass passed, $failed failed"
[ "$failed" -eq 0 ]
