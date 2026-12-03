#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# shellcheck disable=SC2015  # ok/bad always return 0
# installer_docs_test.sh: las tablas de archivos de docs/installer/README.md coinciden con el árbol.
#   bash tests/install/installer_docs_test.sh [README]
# README por omisión es docs/installer/README.md; las rutas se resuelven contra la raíz del repositorio.
# 1. toda ruta del repositorio nombrada en la primera columna de la tabla "## Archivos" y de la tabla
#    de pruebas bajo "## Pruebas" existe (una entrada que termina en "/" debe ser un directorio; una entrada con
#    "*" debe coincidir con al menos un archivo);
# 2. cuando el árbol es un checkout de git, todo archivo versionado bajo iso/, netinstall/ y
#    tests/install/ está cubierto por una entrada de "## Archivos" (la misma ruta, una entrada de directorio
#    superior, o un glob que lo coincide). Un archivo auxiliar REUSE (<file>.license, la licencia de un archivo que
#    no puede llevar encabezado) no es una entrada del instalador: lo cubre la entrada del archivo
#    versionado junto al que está, y un auxiliar huérfano se reporta.
d=$(cd "$(dirname "$0")/../.." && pwd)
readme=${1:-$d/docs/installer/README.md}
P=0 F=0
ok() { echo "ok   - $*"; P=$((P + 1)); }
bad() { echo "FAIL - $*"; F=$((F + 1)); }

[ -r "$readme" ] || { echo "installer_docs_test: cannot read $readme" >&2; exit 2; }

# entradas de la primera columna de las filas de tabla de una sección "## ": cada tramo `...`, primera palabra
section_entries() { # SECTION_TITLE
    awk -v want="## $1" '
        /^## / { on = ($0 == want) ; next }
        on && /^\| / && !/^\|---/ {
            split($0, cell, "|"); c = cell[2]
            while (match(c, /`[^`]+`/)) {
                s = substr(c, RSTART + 1, RLENGTH - 2); c = substr(c, RSTART + RLENGTH)
                split(s, w, " "); if (w[1] ~ /\//) print w[1]
            }
        }' "$readme"
}

mapfile -t files < <(section_entries Archivos)
mapfile -t tests < <(section_entries Pruebas)
[ "${#files[@]}" -gt 0 ] && ok "the Archivos table names ${#files[@]} paths" ||
    bad "no paths found in the Archivos table of $readme"

for e in "${files[@]}" "${tests[@]}"; do
    case "$e" in
        */) [ -d "$d/$e" ] && ok "directory $e exists" || bad "directory $e does not exist" ;;
        *\**) if compgen -G "$d/$e" > /dev/null; then ok "glob $e matches"; else bad "glob $e matches nothing"; fi ;;
        *) [ -e "$d/$e" ] && ok "$e exists" || bad "$e does not exist" ;;
    esac
done

covered() { # FILE
    local e
    for e in "${files[@]}"; do
        case "$e" in
            */) [[ $1 == "$e"* ]] && return 0 ;;
            *\**) # shellcheck disable=SC2053  # $e is a glob on purpose
                [[ $1 == $e ]] && return 0 ;;
            *) [ "$1" = "$e" ] && return 0 ;;
        esac
    done
    return 1
}

if git -C "$d" rev-parse --is-inside-work-tree > /dev/null 2>&1; then
    n=0 sidecars=0
    mapfile -t tracked < <(git -C "$d" ls-files iso netinstall tests/install)
    declare -A is_tracked=()
    for f in "${tracked[@]}"; do is_tracked[$f]=1; done
    for f in "${tracked[@]}"; do
        n=$((n + 1))
        covered "$f" && continue
        case "$f" in
            *.license)
                sidecars=$((sidecars + 1))
                if [ -z "${is_tracked[${f%.license}]:-}" ]; then
                    bad "$f is a license sidecar without the file it licenses"
                elif ! covered "${f%.license}"; then
                    bad "$f is in the tree but neither it nor ${f%.license} is in the Archivos table"
                fi ;;
            *) bad "$f is in the tree but not in the Archivos table" ;;
        esac
    done
    ok "coverage checked over $n tracked files under iso/ netinstall/ tests/install/ ($sidecars license sidecars follow their file)"
else
    ok "not a git checkout: coverage of the tree skipped"
fi

echo "RESUMEN: PASS=$P FAIL=$F"
[ "$F" = 0 ]
