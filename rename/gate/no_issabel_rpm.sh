#!/bin/bash
# Package gate of the Tlania rename (T5.5, S8): fails when a built RPM carries `issabel` (any case)
# in its file list, scriptlets, triggers, dependencies or header text, except:
#   - Obsoletes/Provides/Conflicts naming the old packages issabel-*, issabelPBX, elastix-* (D5 upgrade path)
#   - the migration tool tlania-migrate-from-issabel (T7.3): its file names and the scriptlet lines calling it
#   - header text kept by keep.txt: the credits "basada en Issabel" / "based on Issabel", "Issabel Foundation",
#     IssabelFoundation and the hosts issabel.org/.com/.guru
#   - %changelog (history, never checked)
# Usage: bash no_issabel_rpm.sh RPM...   Exit: 0 clean, 1 hits, 2 usage/tool error. Needs rpm.
set -u
[ $# -gt 0 ] || { echo "usage: $0 RPM..." >&2; exit 2; }
command -v rpm >/dev/null || { echo "no_issabel_rpm: rpm not found" >&2; exit 2; }
word='[Ii][Ss][Ss][Aa][Bb][Ee][Ll]'
tool='tlania-migrate-from-issabel'
dep_ok="^(${word}[A-Za-z0-9_.+-]*|elastix[A-Za-z0-9_.+-]*)([[:space:]]|\$)"
text_ok="[Bb]asad[ao]s?[[:space:]]+en[[:space:]]+Issabel|[Bb]ased[[:space:]]+on[[:space:]]+Issabel|Issabel[[:space:]]Foundation|IssabelFoundation|([A-Za-z0-9-]+\.)*${word}\.(org|com|guru)"
total=0
report() {    # $1 rpm, $2 section, stdin: lines
    local n=0 line
    while IFS= read -r line; do
        n=$((n+1)); [ $n -le "${NO_ISSABEL_SHOW:-20}" ] && printf '  %s [%s] %s\n' "$1" "$2" "${line:0:200}"
    done
    total=$((total+n))
}
for r in "$@"; do
    [ -f "$r" ] || { echo "no_issabel_rpm: $r: no such file" >&2; exit 2; }
    b=$(basename "$r")
    rpm -qp --qf '%{NAME}\n' "$r" >/dev/null 2>&1 || { echo "no_issabel_rpm: $r: not an RPM" >&2; exit 2; }
    before=$total
    report "$b" name < <(rpm -qp --qf '%{NAME}\n' "$r" 2>/dev/null | grep "$word")
    report "$b" files < <(rpm -qlp "$r" 2>/dev/null | grep "$word" | grep -v "$tool")
    report "$b" scripts < <({ rpm -qp --scripts "$r"; rpm -qp --triggers "$r"; rpm -qp --filetriggers "$r"; } 2>/dev/null \
        | grep "$word" | grep -v "$tool")
    report "$b" requires < <(rpm -qp --requires "$r" 2>/dev/null | grep "$word")
    report "$b" provides < <({ rpm -qp --provides "$r"; rpm -qp --obsoletes "$r"; rpm -qp --conflicts "$r"; } 2>/dev/null \
        | grep "$word" | grep -Ev "$dep_ok")
    report "$b" header < <(rpm -qp --qf '%{SUMMARY}\n%{DESCRIPTION}\n%{URL}\n%{VENDOR}\n%{PACKAGER}\n' "$r" 2>/dev/null \
        | sed -E "s/$text_ok//g" | grep "$word")
    echo "$b: $((total-before)) issabel hit(s)"
done
echo "no_issabel_rpm: $total issabel hit(s) in $# package(s)"
[ "$total" = 0 ]
