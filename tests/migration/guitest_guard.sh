#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# guitest_guard.sh: verificación de solo lectura, como root en un destino Tlania tras tlania-import, de que ningún
# nombre GUITEST que las baterías crean o eliminan pertenece a datos ajenos importados ("los
# objetos GUITEST nunca chocan con los datos importados"). Las reglas son las de la guardia de
# docker/tests/gui_functional_a.sh, más los objetos de tests/real-server de tlaniaPBX (extensiones
# 7901-7903 y 7905-7907, el puerto GUITEST9 de la etapa 11). Los objetos de batería importados (etiquetados
# GUITEST en el origen) no son colisiones.
#
#   guitest_guard.sh [ROOT]      ROOT (por omisión /) antepone el prefijo a las rutas SQLite y de configuración (pruebas)
# MariaDB se alcanza como root con mysqlrootpwd de ROOT/etc/tlania.conf (MYSQL_PWD, nunca argv);
# MARIADB (por omisión mariadb) nombra el cliente. Imprime "foreign: WHAT VALUES" por colisión y
# "guitest-guard: N". Exit 0 cuando N es 0, 1 ante una colisión, 2 cuando una consulta no puede ejecutarse.
set -u
LC_ALL=C; export LC_ALL
R=${1:-/}; R=${R%/}
pw=$(sed -n 's/^mysqlrootpwd=//p' "$R/etc/tlania.conf" 2> /dev/null | tail -n1)
n=0
# las consultas se ejecutan en sustituciones de comandos (subshells): un fallo se registra en un archivo
errf=$(mktemp); trap 'rm -f "$errf"' EXIT
my() { # DB SQL
    local out e
    e=$(mktemp)
    if ! out=$(MYSQL_PWD=$pw "${MARIADB:-mariadb}" -uroot -N -B "$1" -e "$2" 2> "$e"); then
        # una base de datos que el origen nunca tuvo no es una colisión
        if ! grep -q 'Unknown database' "$e"; then echo "error: $1: $(head -n1 "$e")" >&2; echo 1 > "$errf"; fi
        rm -f "$e"; return 0
    fi
    rm -f "$e"
    printf '%s\n' "$out"
}
lite() { # FILE SQL
    [ -r "$R$1" ] || return 0
    sqlite3 "$R$1" "$2" 2> /dev/null || { echo "error: $1: query failed" >&2; echo 1 > "$errf"; }
}
hit() { # WHAT VALUES
    [ -n "$2" ] || return 0
    echo "foreign: $1 $(printf '%s' "$2" | tr '\n' ' ')"; n=$((n + 1))
}
hit "acl user" "$(lite /var/www/db/acl.db "SELECT name FROM acl_user WHERE name LIKE 'guitest%' AND IFNULL(description,'') NOT LIKE 'GUITEST%'")"
hit "acl group" "$(lite /var/www/db/acl.db "SELECT name FROM acl_group WHERE name LIKE 'GUITEST_grp%' AND IFNULL(description,'') NOT LIKE 'GUITEST%'")"
hit "extensions" "$(my asterisk "SELECT extension FROM users WHERE extension IN ('7901','7902','7903','7905','7906','7907') AND name NOT LIKE 'GUITEST%'")"
hit "DID" "$(my asterisk "SELECT extension FROM incoming WHERE extension='5557902' AND destination<>'from-did-direct,7902,1'")"
hit "conference" "$(my meetme "SELECT roomNo FROM booking WHERE roomNo='79901' AND confDesc NOT LIKE 'GUITEST%'")"
hit "CDR" "$(my asteriskcdrdb "SELECT uniqueid FROM cdr WHERE uniqueid LIKE '1999999999.%' AND userfield<>'GUITEST' LIMIT 3")"
hit "DHCP" "$(lite /var/www/db/network.db "SELECT hostname FROM dhcp_conf WHERE ipaddress IN ('192.0.2.88','192.0.2.89') AND hostname NOT LIKE 'guitest-host%'")"
hit "port" "$(lite /var/www/db/iptables.db "SELECT name FROM port WHERE name LIKE 'GUITEST%' AND IFNULL(comment,'') NOT LIKE 'GUITEST%'")"
f=$R/etc/asterisk/guitest_gui.conf
[ ! -f "$f" ] || grep -q '^; GUITEST' "$f" || hit "file" /etc/asterisk/guitest_gui.conf
# una consulta que no pudo ejecutarse no prueba nada: sin línea de conteo, para que ningún llamante la lea como 0
if [ -s "$errf" ]; then echo "guitest-guard: error (a query could not run)"; exit 2; fi
echo "guitest-guard: $n"
[ "$n" = 0 ]
