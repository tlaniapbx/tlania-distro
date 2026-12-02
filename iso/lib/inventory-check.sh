#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# inventory-check.sh: el inventario de paquetes de un sistema instalado desde la ISO de Tlania, verificado
# contra las dos listas de paquetes de la ISO. Se ejecuta en cualquier lugar con bash y awk (el host del
# laboratorio, sin necesitar dpkg): lab/qemu-iso-install.sh lo ejecuta sobre el dpkg-query.txt guardado del invitado.
#
#   inventory-check.sh DPKG_QUERY PACKAGES_TSV NETINST_TSV
#
#   DPKG_QUERY    `dpkg-query -W` del sistema instalado: "name[:arch]<TAB>version" por línea
#                 (se omiten las líneas que comienzan con # y los paquetes sin versión)
#   PACKAGES_TSV  packages.tsv de la ISO (iso/build-iso.sh): los paquetes de sus dos pools;
#                 no tiene columna de arquitectura: los pools se publican solo para amd64
#                 (aptly -architectures=amd64), por lo que cada fila es un paquete amd64 o all
#   NETINST_TSV   netinst-packages.tsv de la ISO: los paquetes binarios de la netinst de la que se
#                 hizo, desde la cual d-i instala el sistema base y el kernel (nombre,
#                 versión, arquitectura)
# Arquitectura: un "name:arch" instalado (dpkg-query califica los paquetes foráneos y Multi-Arch:
# same) coincide con una fila de packages.tsv solo para amd64, con una fila de netinst solo cuando la
# arquitectura de esa fila es arch o all; un nombre sin calificar es amd64 o all. Un "libc6:i386" a la
# versión amd64 falla por tanto la regla 1: el medio no lleva compilación i386.
# Reglas:
#   1 todo name=version instalado es una fila de PACKAGES_TSV o de NETINST_TSV: nada
#     en el sistema proviene de otro lugar que no sea el medio;
#   2 todo paquete instalado que PACKAGES_TSV lleva está en una de sus versiones: el
#     pool gana sobre la netinst (un paquete base que queda en la versión de la netinst mientras el pool
#     lleva una actualización de seguridad falla aquí).
# Imprime una línea PASS/FAIL por regla, la lista name=version infractora en FAIL, y
# "RESUMEN: PASS=n FAIL=m". Sale con 0 cuando ambas pasan, 1 cuando una falla, 2 ante una entrada faltante, ilegible
# o vacía, o con solo comentarios y líneas en blanco (nunca un pase).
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
