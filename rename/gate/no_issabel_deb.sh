#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# Compuerta de paquetes del renombrado de Tlania para paquetes Debian (portada de la compuerta RPM):
# falla cuando un .deb lleva el nombre antiguo (en cualquier capitalización) en su nombre de paquete, su lista de archivos
# (`dpkg-deb -c`), sus archivos de control (`dpkg-deb -e`: scripts de mantenedor, triggers, conffiles,
# plantillas, md5sums...), sus campos de relación o el resto de su texto de control (`dpkg-deb -f`), excepto:
#   - Provides/Replaces/Breaks/Conflicts que nombran los paquetes antiguos (los de la plataforma anterior y elastix-*)
#     (ruta de actualización; la forma Debian de Obsoletes/Provides/Conflicts de RPM)
#   - el nombre de la herramienta de migración desde la plataforma anterior y el nombre de la compuerta de
#     fuentes (la entrada span de keep.txt: la prueba y el directorio de la compuerta que tlaniapbx
#     entrega bajo /usr/src/tlaniaPBX) en nombres de archivo y archivos de
#     control: solo esos tokens están exentos, el resto de la línea se sigue verificando
#   - texto de control conservado por keep.txt: los créditos "basada en ..." / "based on ...",
#     la fundación de origen y sus hosts de dominio .org/.com/.guru/.video
#   - texto de scripts de mantenedor que lee sistemas antiguos (packetbl desactiva la RBL antigua)
#   - debian/changelog (historial: se entrega como archivo gzip, cuyo contenido nunca se lee)
# Secciones (un archivo cada una en modo fixture):
#   name      el campo Package
#   files     rutas de `dpkg-deb -c` (y destinos de enlaces simbólicos)
#   scripts   cada archivo DEBIAN/* salvo control, cada línea con el prefijo "<file>: "
#   requires  Depends, Pre-Depends, Recommends, Suggests, Enhances, Built-Using: "<Field>: <relation>"
#             una relación (alternativas separadas) por línea
#   provides  Provides, Replaces, Breaks, Conflicts, la misma forma de una relación por línea
#   header    cualquier otro campo de control (Description, Maintainer, Homepage, Source...)
# Uso:
#   bash no_issabel_deb.sh DEB...                 modo en vivo, necesita dpkg-deb
#   bash no_issabel_deb.sh --fixture DIR...       las mismas verificaciones sobre salida capturada (sin dpkg-deb):
#                                                 DIR/{name,files,scripts,requires,provides,header}
#   bash no_issabel_deb.sh --capture DEB DIR      escribe esos seis archivos a partir de DEB (necesita dpkg-deb)
# Salida: 0 limpio, 1 hallazgos, 2 error de uso/herramienta o entrada faltante.
set -u
usage() { echo "usage: $0 DEB... | --fixture DIR... | --capture DEB DIR" >&2; exit 2; }
word='[Ii][Ss][Ss][Aa][Bb][Ee][Ll]'
tool='tlania-migrate-from-issabel'
sections='name files scripts requires provides header'
dep_ok="^[A-Za-z-]+:[[:space:]]+(${word}[A-Za-z0-9_.+-]*|elastix[A-Za-z0-9_.+-]*)([[:space:]:]|\$)"
text_ok="[Bb]asad[ao]s?[[:space:]]+en[[:space:]]+Issabel|[Bb]ased[[:space:]]+on[[:space:]]+Issabel|Issabel[[:space:]]Foundation|IssabelFoundation|([A-Za-z0-9-]+\.)*${word}\.(org|com|guru|video)"
# texto de scripts de mantenedor que lee sistemas antiguos: el postinst de packetbl desactiva la RBL antigua
script_ok="rbl(\\\\)?\.${word}(\\\\)?\.guru|${word}[[:space:]]RBL|RBL[[:space:]]de[[:space:]]${word}"

control() {    # stdin: un párrafo deb822; $1 sección (name|requires|provides|header)
    awk -v want="$1" '
        function trim(s) { sub(/^[ \t\n]+/, "", s); sub(/[ \t\n]+$/, "", s); return s }
        function class(f) {
            if (f == "Package") return "name"
            if (f ~ /^(Depends|Pre-Depends|Recommends|Suggests|Enhances|Built-Using|Static-Built-Using)$/) return "requires"
            if (f ~ /^(Provides|Replaces|Breaks|Conflicts)$/) return "provides"
            return "header"
        }
        function flush(   v, n, a, i, t) {
            if (field == "" || class(field) != want) { field = ""; return }
            if (want == "name") print trim(val)
            else if (want == "header") print field ":" val
            else {
                v = val; gsub(/\n/, " ", v); n = split(v, a, /[,|]/)
                for (i = 1; i <= n; i++) { t = trim(a[i]); if (t != "") print field ": " t }
            }
            field = ""
        }
        /^[ \t]/ { val = val "\n" $0; next }
        /^[^:]+:/ { flush(); i = index($0, ":"); field = substr($0, 1, i - 1); val = substr($0, i + 1); next }
        END { flush() }'
}
query() {    # $1 deb, $2 sección: la salida cruda de dpkg-deb que verifica la sección
    case $2 in
        name|requires|provides|header) dpkg-deb -f "$1" | control "$2" ;;
        files)    dpkg-deb -c "$1" | sed -E 's/^([^ ]+ +){5}//' ;;
        scripts)
            local t f
            t=$(mktemp -d) || return 2
            dpkg-deb -e "$1" "$t/DEBIAN"
            for f in "$t"/DEBIAN/*; do
                [ -f "$f" ] && [ "${f##*/}" != control ] && sed "s|^|${f##*/}: |" "$f"
            done
            rm -rf "$t" ;;
    esac 2>/dev/null
}
need_dpkg() { command -v dpkg-deb >/dev/null || { echo "no_issabel_deb: dpkg-deb not found" >&2; exit 2; }; }
is_deb() { [ -f "$1" ] || { echo "no_issabel_deb: $1: no such file" >&2; exit 2; }
           dpkg-deb -f "$1" Package >/dev/null 2>&1 || { echo "no_issabel_deb: $1: not a .deb" >&2; exit 2; }; }

mode=live
case ${1:-} in
    '') usage ;;
    --fixture) mode=fixture; shift; [ $# -gt 0 ] || usage ;;
    --capture)
        [ $# = 3 ] || usage
        need_dpkg; is_deb "$2"; mkdir -p "$3" || exit 2
        for s in $sections; do query "$2" "$s" > "$3/$s"; done
        echo "no_issabel_deb: captured $(basename "$2") into $3"; exit 0 ;;
    -*) usage ;;
esac
if [ $mode = live ]; then
    need_dpkg
    for r in "$@"; do is_deb "$r"; done
else
    for d in "$@"; do
        for s in $sections; do
            [ -f "$d/$s" ] || { echo "no_issabel_deb: $d/$s: missing fixture file (need: $sections)" >&2; exit 2; }
        done
    done
fi
get() { if [ $mode = live ]; then query "$1" "$2"; else cat "$1/$2"; fi; }

total=0
report() {    # $1 paquete, $2 sección, stdin: líneas infractoras
    local n=0 line
    while IFS= read -r line; do
        n=$((n+1)); [ $n -le "${NO_ISSABEL_SHOW:-20}" ] && printf '  %s [%s] %s\n' "$1" "$2" "${line:0:200}"
    done
    total=$((total+n))
}
outside_tool() {    # líneas que aún contienen la palabra una vez eliminado todo token de nombre de herramienta y de compuerta
    local line
    while IFS= read -r line; do
        [[ $line =~ $word ]] || continue
        local rest=${line//"$tool"/}
        rest=${rest//no_issabel/}; rest=${rest//no-issabel/}    # span de keep.txt: el nombre de la compuerta de fuentes
        [ -n "${2:-}" ] && rest=$(sed -E "s/$2//g" <<<"$rest")
        [[ $rest =~ $word ]] && printf '%s\n' "$line"
    done
    return 0
}
for r in "$@"; do
    b=$(basename "$r")
    before=$total
    report "$b" name < <(get "$r" name | grep "$word")
    report "$b" files < <(get "$r" files | outside_tool)
    report "$b" scripts < <(get "$r" scripts | outside_tool "" "$script_ok")
    report "$b" requires < <(get "$r" requires | grep "$word")
    report "$b" provides < <(get "$r" provides | grep "$word" | grep -Ev "$dep_ok")
    report "$b" header < <(get "$r" header | sed -E "s/$text_ok//g" | grep "$word")
    echo "$b: $((total-before)) issabel hit(s)"
done
echo "no_issabel_deb: $total issabel hit(s) in $# package(s)"
[ "$total" = 0 ]
