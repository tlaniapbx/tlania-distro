#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# shellcheck disable=SC2015  # the usage branch only runs when a test fails
# Choques de archivos entre los paquetes binarios de Tlania.
#
#   tests/deb/file_clash.sh <directorio con los archivos .deb>
#
# Lista el payload de cada .deb del directorio (`dpkg-deb -c`; cuando un paquete aparece en
# varias versiones solo cuenta la más alta) y compara cada par de paquetes: una ruta
# entregada por dos paquetes se permite solo cuando ambos la entregan como directorio. Cualquier otra ruta
# compartida (archivo regular, symlink, un directorio en uno y un archivo en el otro) es un choque que dpkg
# reportaría como "trying to overwrite". Se ejecuta donde existan dpkg-deb y dpkg (sin root).
# La mitad de la verificación en tiempo de instalación (dpkg -i de todo el conjunto en un sistema, sin "trying to
# overwrite") está en tests/deb/seam.sh (fase clash).
# Salida: una línea por choque, luego "tests: pass=N fail=M" (N paquetes comparados sin choque, M choques).
set -u
D=${1:-}
[ -n "$D" ] && [ -d "$D" ] || { sed -n '2,/^set /p' "$0" | sed '$d; s/^# \{0,1\}//' >&2; exit 2; }
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT

# versión más alta de cada paquete
declare -A best ver
for f in "$D"/*.deb; do
    [ -f "$f" ] || continue
    p=$(dpkg-deb -f "$f" Package) || { echo "FAIL: unreadable $f"; exit 1; }
    v=$(dpkg-deb -f "$f" Version)
    if [ -z "${best[$p]:-}" ] || dpkg --compare-versions "$v" gt "${ver[$p]}"; then
        best[$p]=$f; ver[$p]=$v
    fi
done
[ "${#best[@]}" -gt 0 ] || { echo "FAIL: no .deb in $D"; echo "tests: pass=0 fail=1"; exit 1; }

# <tipo> <ruta> por entrada, la ruta normalizada (sin "./" inicial, sin "/" final, sin destino de enlace)
for p in "${!best[@]}"; do
    dpkg-deb -c "${best[$p]}" | awk -v pkg="$p" '{
        t = substr($1, 1, 1); path = $0
        sub(/^([^ ]+ +){5}/, "", path)          # descarta modo, propietario, tamaño, fecha, hora
        if (t == "l") sub(/ -> .*$/, "", path)
        sub(/^\.\//, "/", path); sub(/\/$/, "", path)
        if (path != "" && path != ".") print pkg "\t" t "\t" path
    }'
done | sort -t$'\t' -k3,3 -k1,1 > "$T/all"

# toda ruta entregada por más de un paquete donde al menos una entrada no es un directorio
awk -F'\t' '
    { n[$3]++; pk[$3] = pk[$3] " " $1 "(" $2 ")"; if ($2 != "d") nd[$3] = 1 }
    END { for (p in n) if (n[p] > 1 && nd[p]) print "CLASH: " p " :" pk[p] }
' "$T/all" | sort > "$T/clash"

fail=$(wc -l < "$T/clash")
cat "$T/clash"
bad=$(sed -n 's/^CLASH: [^:]* ://p' "$T/clash" | grep -o '[a-z0-9.+-]*(' | tr -d '(' | sort -u)
pass=0
for p in "${!best[@]}"; do grep -qx "$p" <<< "$bad" || pass=$((pass + 1)); done
echo "packages: ${#best[@]} paths: $(cut -f3 "$T/all" | sort -u | wc -l) shared directories: $(awk -F'\t' '{n[$3]++; if ($2 != "d") nd[$3] = 1} END {c=0; for (p in n) if (n[p] > 1 && !nd[p]) c++; print c}' "$T/all")"
echo "tests: pass=$pass fail=$fail"
[ "$fail" -eq 0 ]
