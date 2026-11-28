#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# inventory-check.sh: the package inventory of a system installed from the Tlania ISO, checked
# against the ISO's two package lists (FX-91, FX-90). Runs anywhere with bash and awk (the lab
# host, no dpkg needed): lab/qemu-iso-install.sh runs it on the guest's saved dpkg-query.txt.
#
#   inventory-check.sh DPKG_QUERY PACKAGES_TSV NETINST_TSV
#
#   DPKG_QUERY    `dpkg-query -W` of the installed system: "name[:arch]<TAB>version" per line
#                 (lines starting with # and packages without a version are skipped)
#   PACKAGES_TSV  packages.tsv of the ISO (iso/build-iso.sh): the packages of its two pools;
#                 it has no architecture column: the pools are published for amd64 only
#                 (aptly -architectures=amd64), so every row is an amd64 or an all package
#   NETINST_TSV   netinst-packages.tsv of the ISO: the binary packages of the netinst it was
#                 made from, which d-i installs the base system and the kernel from (name,
#                 version, architecture)
# Architecture (FX-94): an installed "name:arch" (dpkg-query qualifies foreign and Multi-Arch:
# same packages) matches a packages.tsv row only for amd64, a netinst row only when that row's
# architecture is arch or all; an unqualified name is amd64 or all. A "libc6:i386" at the
# amd64 version therefore fails rule 1: the medium carries no i386 build.
# Rules:
#   1 (FX-91) every installed name=version is a row of PACKAGES_TSV or of NETINST_TSV: nothing
#     on the system comes from anywhere but the medium;
#   2 (FX-90) every installed package that PACKAGES_TSV carries is at one of its versions: the
#     pool wins over the netinst (a base package left at the netinst's version while the pool
#     carries a security update fails here).
# Prints one PASS/FAIL line per rule, the offending name=version list on FAIL, and
# "RESUMEN: PASS=n FAIL=m". Exit 0 when both pass, 1 when one fails, 2 on a missing, unreadable
# or empty input, or one with only comments and blank lines (never a pass).
set -u
[ $# = 3 ] || { sed -n '2,/^set -u/p' "$0" | sed '$d; s/^# \{0,1\}//' >&2; exit 2; }
for f in "$@"; do
    if [ ! -f "$f" ] || [ ! -r "$f" ]; then echo "inventory-check: not readable: $f" >&2; exit 2; fi
    grep -q '^[^#[:space:]]' "$f" || { echo "inventory-check: no package line in $f" >&2; exit 2; }
done

awk -F'\t' -v native=amd64 '
    FILENAME == ARGV[1] {                       # packages.tsv: name, version, ...
        if ($0 ~ /^#/ || $1 == "") next
        pool[$1 "=" $2] = 1; poolname[$1] = poolname[$1] " " $2; next
    }
    FILENAME == ARGV[2] {                       # netinst-packages.tsv: name, version, arch
        if ($0 ~ /^#/ || $1 == "") next
        a = ($3 == "all" || $3 == "") ? native : $3   # an all package installs as native
        net[$1 "=" $2 ":" a] = 1; next
    }
    {                                           # dpkg-query -W
        if ($0 ~ /^#/ || $1 == "" || $2 == "") next
        n = $1; a = native
        if (n ~ /:/) { a = n; sub(/^[^:]*:/, "", a); sub(/:.*/, "", n) }
        nv = n "=" $2; shown = (a == native) ? nv : $1 "=" $2   # foreign rows keep their :arch
        total++
        inpool = (a == native) && (nv in pool)
        if (!inpool && !((nv ":" a) in net)) out1 = out1 " " shown
        if (a == native && (n in poolname) && !inpool) out2 = out2 " " shown " (pool" poolname[n] ")"
    }
    END {
        p = f = 0
        if (total == 0) { print "inventory-check: no installed package in the inventory"; exit 2 }
        if (out1 == "") { print "PASS: every installed name=version is in packages.tsv or netinst-packages.tsv (" total " packages, FX-91)"; p++ }
        else { print "FAIL: installed name=version in neither packages.tsv nor netinst-packages.tsv (FX-91):" out1; f++ }
        if (out2 == "") { print "PASS: every installed package the pools carry is at a pool version (FX-90)"; p++ }
        else { print "FAIL: installed packages not at a pool version (FX-90):" out2; f++ }
        print "RESUMEN: PASS=" p " FAIL=" f
        exit f ? 1 : 0
    }' "$2" "$3" "$1"
