#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# guitest_guard.sh: read-only check, as root on a Tlania target after tlania-import, that no
# GUITEST name the batteries create or delete belongs to imported foreign data (T19.5: "los
# objetos GUITEST nunca chocan con los datos importados"). The rules are those of the guard of
# docker/tests/gui_functional_a.sh, plus the objects of tlaniaPBX tests/real-server (extensions
# 7901-7903 and 7905-7907, the GUITEST9 port of stage 11). Imported battery objects (labelled
# GUITEST on the source) are not collisions.
#
#   guitest_guard.sh [ROOT]      ROOT (default /) prefixes the SQLite and config paths (tests)
# MariaDB is reached as root with mysqlrootpwd of ROOT/etc/tlania.conf (MYSQL_PWD, never argv);
# MARIADB (default mariadb) names the client. Prints "foreign: WHAT VALUES" per collision and
# "guitest-guard: N". Exit 0 when N is 0, 1 on a collision, 2 when a query cannot run.
set -u
LC_ALL=C; export LC_ALL
R=${1:-/}; R=${R%/}
pw=$(sed -n 's/^mysqlrootpwd=//p' "$R/etc/tlania.conf" 2> /dev/null | tail -n1)
n=0
# the queries run in command substitutions (subshells): a failure is recorded in a file
errf=$(mktemp); trap 'rm -f "$errf"' EXIT
my() { # DB SQL
    local out e
    e=$(mktemp)
    if ! out=$(MYSQL_PWD=$pw "${MARIADB:-mariadb}" -uroot -N -B "$1" -e "$2" 2> "$e"); then
        # a database the source never had is not a collision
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
# a query that could not run proves nothing: no count line, so no caller can read it as 0
if [ -s "$errf" ]; then echo "guitest-guard: error (a query could not run)"; exit 2; fi
echo "guitest-guard: $n"
[ "$n" = 0 ]
