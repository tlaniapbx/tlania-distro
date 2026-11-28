#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# shellcheck disable=SC2015  # the usage branch only runs when a test fails
# File clashes between the Tlania binary packages (T15.5, box 2).
#
#   tests/deb/file_clash.sh <dir with the .deb files>
#
# Lists the payload of every .deb in the directory (`dpkg-deb -c`; when one package appears in
# several versions only the highest one counts) and compares every pair of packages: a path
# shipped by two packages is allowed only when both ship it as a directory. Any other shared
# path (regular file, symlink, a directory in one and a file in the other) is a clash dpkg
# would report as "trying to overwrite". Runs anywhere dpkg-deb and dpkg exist (no root).
# The install-time half of the check (dpkg -i of the whole set on a system, no "trying to
# overwrite") is in tests/deb/seam.sh (phase clash).
# Output: one line per clash, then "tests: pass=N fail=M" (N packages compared clean, M clashes).
set -u
D=${1:-}
[ -n "$D" ] && [ -d "$D" ] || { sed -n '2,/^set /p' "$0" | sed '$d; s/^# \{0,1\}//' >&2; exit 2; }
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT

# highest version of each package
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

# <type> <path> per entry, the path normalised (no leading "./", no trailing "/", no link target)
for p in "${!best[@]}"; do
    dpkg-deb -c "${best[$p]}" | awk -v pkg="$p" '{
        t = substr($1, 1, 1); path = $0
        sub(/^([^ ]+ +){5}/, "", path)          # drop mode, owner, size, date, time
        if (t == "l") sub(/ -> .*$/, "", path)
        sub(/^\.\//, "/", path); sub(/\/$/, "", path)
        if (path != "" && path != ".") print pkg "\t" t "\t" path
    }'
done | sort -t$'\t' -k3,3 -k1,1 > "$T/all"

# every path shipped by more than one package where at least one entry is not a directory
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
