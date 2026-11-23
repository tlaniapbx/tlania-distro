#!/bin/bash
# inventory-check.sh: the package inventory of a system installed from the Tlania ISO, checked
# against the ISO's two package lists (FX-91, FX-90). Runs anywhere with bash and awk (the lab
# host, no dpkg needed): lab/qemu-iso-install.sh runs it on the guest's saved dpkg-query.txt.
#
#   inventory-check.sh DPKG_QUERY PACKAGES_TSV NETINST_TSV
#
#   DPKG_QUERY    `dpkg-query -W` of the installed system: "name[:arch]<TAB>version" per line
#                 (lines starting with # and packages without a version are skipped)
#   PACKAGES_TSV  packages.tsv of the ISO (iso/build-iso.sh): the packages of its two pools
#   NETINST_TSV   netinst-packages.tsv of the ISO: the binary packages of the netinst it was
#                 made from, which d-i installs the base system and the kernel from
# Rules:
#   1 (FX-91) every installed name=version is a row of PACKAGES_TSV or of NETINST_TSV: nothing
#     on the system comes from anywhere but the medium;
#   2 (FX-90) every installed package that PACKAGES_TSV carries is at one of its versions: the
#     pool wins over the netinst (a base package left at the netinst's version while the pool
#     carries a security update fails here).
# Prints one PASS/FAIL line per rule, the offending name=version list on FAIL, and
# "RESUMEN: PASS=n FAIL=m". Exit 0 when both pass, 1 when one fails, 2 on a missing, unreadable
# or empty input (never a pass).
set -u
[ $# = 3 ] || { sed -n '2,/^set -u/p' "$0" | sed '$d; s/^# \{0,1\}//' >&2; exit 2; }
for f in "$@"; do
    if [ ! -f "$f" ] || [ ! -r "$f" ]; then echo "inventory-check: not readable: $f" >&2; exit 2; fi
    grep -qv '^#' "$f" || { echo "inventory-check: no package line in $f" >&2; exit 2; }
done

awk -F'\t' '
    FILENAME == ARGV[1] {                       # packages.tsv: name, version, ...
        if ($0 ~ /^#/ || $1 == "") next
        pool[$1 "=" $2] = 1; poolname[$1] = poolname[$1] " " $2; next
    }
    FILENAME == ARGV[2] {                       # netinst-packages.tsv: name, version, arch
        if ($0 ~ /^#/ || $1 == "") next
        net[$1 "=" $2] = 1; next
    }
    {                                           # dpkg-query -W
        if ($0 ~ /^#/ || $1 == "" || $2 == "") next
        n = $1; sub(/:.*/, "", n); nv = n "=" $2
        total++
        if (!(nv in pool) && !(nv in net)) out1 = out1 " " nv
        if ((n in poolname) && !(nv in pool)) out2 = out2 " " nv " (pool" poolname[n] ")"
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
