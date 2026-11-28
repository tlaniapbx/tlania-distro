#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# Package gate of the Tlania rename for Debian packages (T15.6; port of no_issabel_rpm.sh, T5.5 S8):
# fails when a built .deb carries `issabel` (any case) in its package name, its file list
# (`dpkg-deb -c`), its control files (`dpkg-deb -e`: maintainer scripts, triggers, conffiles,
# templates, md5sums...), its relation fields or the rest of its control text (`dpkg-deb -f`), except:
#   - Provides/Replaces/Breaks/Conflicts naming the old packages issabel-*, issabelPBX, elastix-*
#     (D5 upgrade path; the Debian form of the RPM Obsoletes/Provides/Conflicts)
#   - the migration tool name tlania-migrate-from-issabel (T7.3) and the name of the source gate
#     no_issabel / no-issabel (keep.txt `span no[_-]issabel`: tests/no_issabel_test.sh and
#     tests/no_issabel/ shipped by tlaniapbx under /usr/src/tlaniaPBX) in file names and control
#     files: only those tokens are exempt, the rest of the line is still checked
#   - control text kept by keep.txt: the credits "basada en Issabel" / "based on Issabel",
#     "Issabel Foundation", IssabelFoundation and the hosts issabel.org/.com/.guru/.video
#   - maintainer-script text that reads old systems (packetbl switches the old Issabel RBL off)
#   - debian/changelog (history: it ships as a gzip file, whose content is never read)
# Sections (one file each in fixture mode):
#   name      the Package field
#   files     paths of `dpkg-deb -c` (and symlink targets)
#   scripts   every DEBIAN/* file but control, each line prefixed "<file>: "
#   requires  Depends, Pre-Depends, Recommends, Suggests, Enhances, Built-Using: "<Field>: <relation>"
#             one relation (alternatives split) per line
#   provides  Provides, Replaces, Breaks, Conflicts, the same one-relation-per-line form
#   header    every other control field (Description, Maintainer, Homepage, Source...)
# Usage:
#   bash no_issabel_deb.sh DEB...                 live mode, needs dpkg-deb
#   bash no_issabel_deb.sh --fixture DIR...       same checks on captured output (no dpkg-deb needed):
#                                                 DIR/{name,files,scripts,requires,provides,header}
#   bash no_issabel_deb.sh --capture DEB DIR      write those six files from DEB (needs dpkg-deb)
# Exit: 0 clean, 1 hits, 2 usage/tool error or missing input.
set -u
usage() { echo "usage: $0 DEB... | --fixture DIR... | --capture DEB DIR" >&2; exit 2; }
word='[Ii][Ss][Ss][Aa][Bb][Ee][Ll]'
tool='tlania-migrate-from-issabel'
sections='name files scripts requires provides header'
dep_ok="^[A-Za-z-]+:[[:space:]]+(${word}[A-Za-z0-9_.+-]*|elastix[A-Za-z0-9_.+-]*)([[:space:]:]|\$)"
text_ok="[Bb]asad[ao]s?[[:space:]]+en[[:space:]]+Issabel|[Bb]ased[[:space:]]+on[[:space:]]+Issabel|Issabel[[:space:]]Foundation|IssabelFoundation|([A-Za-z0-9-]+\.)*${word}\.(org|com|guru|video)"
# maintainer-script text that reads old systems (S9): packetbl postinst switches the old Issabel RBL off
script_ok="rbl(\\\\)?\.${word}(\\\\)?\.guru|${word}[[:space:]]RBL|RBL[[:space:]]de[[:space:]]${word}"

control() {    # stdin: one deb822 paragraph; $1 section (name|requires|provides|header)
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
query() {    # $1 deb, $2 section: the raw dpkg-deb output the section checks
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
report() {    # $1 package, $2 section, stdin: offending lines
    local n=0 line
    while IFS= read -r line; do
        n=$((n+1)); [ $n -le "${NO_ISSABEL_SHOW:-20}" ] && printf '  %s [%s] %s\n' "$1" "$2" "${line:0:200}"
    done
    total=$((total+n))
}
outside_tool() {    # lines that still contain the word once every tool-name and gate-name token is removed
    local line
    while IFS= read -r line; do
        [[ $line =~ $word ]] || continue
        local rest=${line//"$tool"/}
        rest=${rest//no_issabel/}; rest=${rest//no-issabel/}    # keep.txt span no[_-]issabel: the source gate's name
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
