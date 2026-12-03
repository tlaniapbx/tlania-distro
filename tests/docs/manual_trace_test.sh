#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# manual_trace_test.sh: todo comando en un bloque de código del manual de usuario tiene una fila en
# docs/manual/TRACE.md.
#   bash tests/docs/manual_trace_test.sh [MANUAL_DIR]
# MANUAL_DIR por omisión es docs/manual. Para cada página *.md excepto TRACE.md:
# 1. los comandos son las líneas de los bloques delimitados etiquetados sh, bash, console o sin etiqueta
#    (los bloques text e ini son contenido de archivos, no comandos). Una línea con sangría bajo la
#    delimitación, o que sigue a una línea que termina en "\", continúa el comando anterior; las líneas en blanco y
#    las líneas de comentario "#" se omiten; un " # comentario" final se descarta; las series de espacios cuentan
#    como uno. La primera línea de cada comando es su llave.
# 2. TRACE.md tiene una sección "## <nombre de archivo de la página>" cuya tabla tiene una fila con esa llave como
#    tramo `...` en su primera celda ("\|" dentro de un tramo se lee como "|").
# Exit 0 cuando todo comando está trazado, 1 en otro caso, 2 por un error de uso.
d=$(cd "$(dirname "$0")/../.." && pwd)
dir=${1:-$d/docs/manual}
trace=$dir/TRACE.md
[ -r "$trace" ] || { echo "manual_trace_test: cannot read $trace" >&2; exit 2; }

# page<TAB>tramo para cada tramo `...` en la primera celda de una fila de tabla de TRACE.md
trace_spans() {
    awk '
        /^## / { split(substr($0, 4), w, " "); page = w[1]; next }
        page != "" && /^\|/ && !/^\|[-| ]*$/ {
            row = $0; gsub(/\\\|/, "\001", row)
            split(row, cell, "|"); c = cell[2]
            while (match(c, /`[^`]+`/)) {
                s = substr(c, RSTART + 1, RLENGTH - 2); c = substr(c, RSTART + RLENGTH)
                gsub(/\001/, "|", s); gsub(/[ \t]+/, " ", s); sub(/^ /, "", s); sub(/ $/, "", s)
                print page "\t" s
            }
        }' "$trace"
}

# page<TAB>primera línea de cada comando en los bloques sh/bash/console/sin etiqueta de una página
page_commands() { # FILE
    awk -v page="$(basename "$1")" '
        function key(l) {
            sub(/[ \t]+#[ \t].*$/, "", l); sub(/[ \t]*\\$/, "", l)
            gsub(/[ \t]+/, " ", l); sub(/^ /, "", l); sub(/ $/, "", l)
            return l
        }
        !inb && /^[ \t]*```/ {
            inb = 1; ind = $0; sub(/```.*/, "", ind); tag = $0; sub(/^[ \t]*```/, "", tag)
            gsub(/[ \t]/, "", tag); cmd = (tag == "" || tag == "sh" || tag == "bash" || tag == "console")
            cont = 0; next
        }
        inb && /^[ \t]*```[ \t]*$/ { inb = 0; next }
        inb && cmd {
            l = $0; if (substr(l, 1, length(ind)) == ind) l = substr(l, length(ind) + 1)
            if (l ~ /^[ \t]*$/) { cont = 0; next }
            if (cont || l ~ /^[ \t]/) { cont = (l ~ /\\[ \t]*$/); next }
            cont = (l ~ /\\[ \t]*$/)
            if (l ~ /^#/) next
            sub(/^\$ /, "", l)
            print page "\t" key(l)
        }' "$1"
}

spans=$(trace_spans)
P=0 F=0
for f in "$dir"/*.md; do
    [ "$(basename "$f")" = TRACE.md ] && continue
    while IFS=$'\t' read -r page c; do
        [ -n "$c" ] || continue
        if grep -qxF -- "$page"$'\t'"$c" <<< "$spans"; then
            echo "ok   - $page: $c"; P=$((P + 1))
        else
            echo "FAIL - $page: no TRACE.md row for: $c"; F=$((F + 1))
        fi
    done < <(page_commands "$f")
done
echo "manual_trace_test: commands $((P + F)), traced $P, untraced $F"
[ "$P" -gt 0 ] || { echo "FAIL - no command found under $dir"; exit 1; }
[ "$F" -eq 0 ]
