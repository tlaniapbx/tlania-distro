#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# Compuerta de paquetes del renombrado de Tlania: falla cuando un RPM lleva el nombre antiguo (en cualquier capitalización)
# en su lista de archivos, scriptlets, triggers, dependencias o texto de encabezado, excepto:
#   - Obsoletes/Provides/Conflicts que nombran los paquetes antiguos (los de la plataforma anterior y elastix-*) (ruta de actualización)
#   - el nombre de la herramienta de migración desde la plataforma anterior en nombres de archivo y scriptlets: solo el
#     token del nombre de la herramienta está exento, el resto de la línea se sigue verificando
#   - texto de encabezado conservado por keep.txt: los créditos "basada en ..." / "based on ...", la fundación de origen
#     y sus hosts de dominio .org/.com/.guru
#   - %changelog (historial, nunca se verifica)
# Uso:
#   bash no_issabel_rpm.sh RPM...                 modo en vivo, necesita rpm
#   bash no_issabel_rpm.sh --fixture DIR...       las mismas verificaciones sobre salida de consulta capturada (sin rpm):
#                                                 DIR/{name,files,scripts,requires,provides,header}
#   bash no_issabel_rpm.sh --capture RPM DIR      escribe esos seis archivos a partir de RPM (necesita rpm)
# Salida: 0 limpio, 1 hallazgos, 2 error de uso/herramienta o entrada faltante.
set -u
usage() { echo "usage: $0 RPM... | --fixture DIR... | --capture RPM DIR" >&2; exit 2; }
word='[Ii][Ss][Ss][Aa][Bb][Ee][Ll]'
tool='tlania-migrate-from-issabel'
sections='name files scripts requires provides header'
dep_ok="^(${word}[A-Za-z0-9_.+-]*|elastix[A-Za-z0-9_.+-]*)([[:space:]]|\$)"
text_ok="[Bb]asad[ao]s?[[:space:]]+en[[:space:]]+Issabel|[Bb]ased[[:space:]]+on[[:space:]]+Issabel|Issabel[[:space:]]Foundation|IssabelFoundation|([A-Za-z0-9-]+\.)*${word}\.(org|com|guru|video)"
# texto de scriptlets que lee sistemas antiguos: el %post de packetbl desactiva la RBL antigua
script_ok="rbl(\\\\)?\.${word}(\\\\)?\.guru|${word}[[:space:]]RBL|RBL[[:space:]]de[[:space:]]${word}"

query() {    # $1 rpm, $2 sección: la salida cruda de rpm que verifica la sección
    case $2 in
        name)     rpm -qp --qf '%{NAME}\n' "$1" ;;
        files)    rpm -qlp "$1" ;;
        scripts)  rpm -qp --scripts "$1"; rpm -qp --triggers "$1"; rpm -qp --filetriggers "$1" ;;
        requires) rpm -qp --requires "$1" ;;
        provides) rpm -qp --provides "$1"; rpm -qp --obsoletes "$1"; rpm -qp --conflicts "$1" ;;
        header)   rpm -qp --qf '%{SUMMARY}\n%{DESCRIPTION}\n%{URL}\n%{VENDOR}\n%{PACKAGER}\n' "$1" ;;
    esac 2>/dev/null
}
need_rpm() { command -v rpm >/dev/null || { echo "no_issabel_rpm: rpm not found" >&2; exit 2; }; }
is_rpm() { [ -f "$1" ] || { echo "no_issabel_rpm: $1: no such file" >&2; exit 2; }
           rpm -qp --qf '%{NAME}\n' "$1" >/dev/null 2>&1 || { echo "no_issabel_rpm: $1: not an RPM" >&2; exit 2; }; }

mode=live
case ${1:-} in
    '') usage ;;
    --fixture) mode=fixture; shift; [ $# -gt 0 ] || usage ;;
    --capture)
        [ $# = 3 ] || usage
        need_rpm; is_rpm "$2"; mkdir -p "$3" || exit 2
        for s in $sections; do query "$2" "$s" > "$3/$s"; done
        echo "no_issabel_rpm: captured $(basename "$2") into $3"; exit 0 ;;
    -*) usage ;;
esac
if [ $mode = live ]; then
    need_rpm
    for r in "$@"; do is_rpm "$r"; done
else
    for d in "$@"; do
        for s in $sections; do
            [ -f "$d/$s" ] || { echo "no_issabel_rpm: $d/$s: missing fixture file (need: $sections)" >&2; exit 2; }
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
outside_tool() {    # líneas que aún contienen la palabra una vez eliminado todo token de nombre de herramienta
    local line
    while IFS= read -r line; do
        local rest=${line//"$tool"/}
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
echo "no_issabel_rpm: $total issabel hit(s) in $# package(s)"
[ "$total" = 0 ]
