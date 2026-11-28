#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# Package gate of the Tlania rename (T5.5, S8): fails when a built RPM carries `issabel` (any case)
# in its file list, scriptlets, triggers, dependencies or header text, except:
#   - Obsoletes/Provides/Conflicts naming the old packages issabel-*, issabelPBX, elastix-* (D5 upgrade path)
#   - the migration tool name tlania-migrate-from-issabel (T7.3) in file names and scriptlets: only the
#     tool-name token is exempt, the rest of the line is still checked
#   - header text kept by keep.txt: the credits "basada en Issabel" / "based on Issabel", "Issabel Foundation",
#     IssabelFoundation and the hosts issabel.org/.com/.guru
#   - %changelog (history, never checked)
# Usage:
#   bash no_issabel_rpm.sh RPM...                 live mode, needs rpm
#   bash no_issabel_rpm.sh --fixture DIR...       same checks on captured query output (no rpm needed):
#                                                 DIR/{name,files,scripts,requires,provides,header}
#   bash no_issabel_rpm.sh --capture RPM DIR      write those six files from RPM (needs rpm)
# Exit: 0 clean, 1 hits, 2 usage/tool error or missing input.
set -u
usage() { echo "usage: $0 RPM... | --fixture DIR... | --capture RPM DIR" >&2; exit 2; }
word='[Ii][Ss][Ss][Aa][Bb][Ee][Ll]'
tool='tlania-migrate-from-issabel'
sections='name files scripts requires provides header'
dep_ok="^(${word}[A-Za-z0-9_.+-]*|elastix[A-Za-z0-9_.+-]*)([[:space:]]|\$)"
text_ok="[Bb]asad[ao]s?[[:space:]]+en[[:space:]]+Issabel|[Bb]ased[[:space:]]+on[[:space:]]+Issabel|Issabel[[:space:]]Foundation|IssabelFoundation|([A-Za-z0-9-]+\.)*${word}\.(org|com|guru|video)"
# scriptlet text that reads old systems (S9): packetbl %post switches the old Issabel RBL off
script_ok="rbl(\\\\)?\.${word}(\\\\)?\.guru|${word}[[:space:]]RBL|RBL[[:space:]]de[[:space:]]${word}"

query() {    # $1 rpm, $2 section: the raw rpm output the section checks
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
report() {    # $1 package, $2 section, stdin: offending lines
    local n=0 line
    while IFS= read -r line; do
        n=$((n+1)); [ $n -le "${NO_ISSABEL_SHOW:-20}" ] && printf '  %s [%s] %s\n' "$1" "$2" "${line:0:200}"
    done
    total=$((total+n))
}
outside_tool() {    # lines that still contain the word once every tool-name token is removed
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
