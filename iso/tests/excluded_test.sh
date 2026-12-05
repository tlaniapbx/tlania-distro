#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# shellcheck disable=SC2015  # ok/bad siempre devuelven 0
# excluded_test.sh: los paquetes de Tlania que el repositorio APT publica pero la ISO no lleva
# (iso/lists/excluded-tlania.list). Sin red, sin root, sin docker. Necesita bash y dpkg-deb.
#   bash iso/tests/excluded_test.sh
# 1. tlania-extras (paquete de transición que retira Tlania Meet, EXT-001) sigue en repo/components.list:
#    el repositorio APT lo publica para que las centrales existentes lo reciban al actualizar;
# 2. la lista de exclusión de la ISO lo nombra;
# 3. drop_excluded (iso/lib/iso-build.sh) borra del directorio de entrada los .deb excluidos y conserva los demás;
# 4. el paso input de iso/build-iso.sh aplica la exclusión;
# 5. ningún script del instalador (iso/, netinstall/) pide tlania-extras fuera de la lista de exclusión;
# 2b. lo mismo para tlaniapbx-module-tts y tlaniapbx-module-digium-phones (módulos GPL-2.0-only, UL-058).
set -u
d=$(cd "$(dirname "$0")/../.." && pwd)
# shellcheck source=iso/lib/iso-build.sh
. "$d/iso/lib/iso-build.sh"
pass=0 failed=0
ok()  { pass=$((pass + 1)); echo "ok   - $*"; }
bad() { failed=$((failed + 1)); echo "FAIL - $*"; }
W=$(mktemp -d)
trap 'rm -rf "$W"' EXIT
excl=$d/iso/lists/excluded-tlania.list

# --- 1. el repositorio APT conserva el paquete de transición
grep -vE '^\s*(#|$)' "$d/repo/components.list" | grep -qx tlania-extras &&
    ok "repo/components.list keeps tlania-extras (the APT repository publishes it)" ||
    bad "repo/components.list keeps tlania-extras (the APT repository publishes it)"

# --- 2. la ISO lo excluye
[ -f "$excl" ] && list_names "$excl" | grep -qx tlania-extras &&
    ok "iso/lists/excluded-tlania.list names tlania-extras" ||
    bad "iso/lists/excluded-tlania.list names tlania-extras"

# --- 2b. los módulos GPL-2.0-only de tlaniaPBX (UL-058, decisión D3): sus paquetes opcionales se publican en el
# repositorio APT para quien los quiera, pero la ISO no los lleva y ningún script del instalador los pide
for n in tlaniapbx-module-tts tlaniapbx-module-digium-phones; do
    [ -f "$excl" ] && list_names "$excl" | grep -qx "$n" &&
        ok "iso/lists/excluded-tlania.list names $n" ||
        bad "iso/lists/excluded-tlania.list names $n"
    hits=$(cd "$d" && grep -rn "$n" iso netinstall 2>/dev/null |
        grep -vE '^iso/lists/excluded-tlania\.list:|^iso/tests/excluded_test\.sh:')
    [ -z "$hits" ] && ok "no installer script asks for $n" ||
        { bad "installer scripts that name $n:"; echo "$hits"; }
done

# --- 3. drop_excluded sobre .deb mínimos
mkdeb() { # mkdeb NAME: un .deb mínimo con Package: NAME en $W/in
    local p=$W/src/$1
    mkdir -p "$p/DEBIAN" "$W/in"
    printf 'Package: %s\nVersion: 1.0\nArchitecture: all\nMaintainer: t <t@example.invalid>\nDescription: t\n' \
        "$1" > "$p/DEBIAN/control"
    dpkg-deb --root-owner-group -Zgzip --build "$p" "$W/in/${1}_1.0_all.deb" > /dev/null 2>&1
}
for n in tlania-extras tlania-pbx tlania-release; do mkdeb "$n"; done
if declare -F drop_excluded > /dev/null; then
    out=$( (drop_excluded "$W/in" "$excl") 2>&1); rc=$?
    [ "$rc" -eq 0 ] && ok "drop_excluded exits 0" || bad "drop_excluded exits 0 (rc $rc: $out)"
    [ ! -e "$W/in/tlania-extras_1.0_all.deb" ] && ok "drop_excluded removes tlania-extras" ||
        bad "drop_excluded removes tlania-extras"
    [ -e "$W/in/tlania-pbx_1.0_all.deb" ] && [ -e "$W/in/tlania-release_1.0_all.deb" ] &&
        ok "drop_excluded keeps the other Tlania packages" || bad "drop_excluded keeps the other Tlania packages"
    grep -q 'tlania-extras' <<< "$out" && ok "drop_excluded names what it leaves out" ||
        bad "drop_excluded names what it leaves out (got: $out)"
else
    bad "iso/lib/iso-build.sh defines drop_excluded"
fi

# --- 4. el paso input la aplica
# Se busca el texto literal "$W" y "$here", no su valor.
# shellcheck disable=SC2016
grep -qE '^[[:space:]]*drop_excluded "\$W/tlania-in" "\$here/lists/excluded-tlania.list"' "$d/iso/build-iso.sh" &&
    ok "iso/build-iso.sh input step applies the exclusion list" ||
    bad "iso/build-iso.sh input step applies the exclusion list"

# --- 5. nada del instalador lo pide
hits=$(cd "$d" && grep -rn 'tlania-extras' iso netinstall 2>/dev/null |
    grep -vE '^iso/lists/excluded-tlania\.list:|^iso/tests/excluded_test\.sh:|^iso/README\.md:')
[ -z "$hits" ] && ok "no installer script asks for tlania-extras" ||
    { bad "installer scripts that name tlania-extras:"; echo "$hits"; }

echo "$pass passed, $failed failed"
[ "$failed" -eq 0 ]
