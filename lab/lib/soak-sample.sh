#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# soak-sample.sh: una muestra de soak de un invitado Tlania instalado, ejecutada como root en el invitado
# (bash -s por SSH desde lab/soak.sh). Imprime exactamente una fila separada por tabuladores, las columnas de
# SOAK_COLUMNS en lab/lib/soak.sh, en ese orden:
#   ts epoch asterisk_rss_kb mariadbd_rss_kb phpfpm_rss_kb apache2_rss_kb load1 mem_avail_kb
#   active_calls ok_calls failed_calls journal_err failed_units nft_hash f2b_banned aa_denials
#   php_fatal
#
#   soak-sample.sh START_EPOCH STAT_CSV PHP_FATAL_BASE
#
# START_EPOCH     el inicio del soak (reloj del invitado): journal_err (prioridad err y peor) y
#                 aa_denials (kernel 'apparmor="DENIED"') cuentan las entradas del journal desde entonces
# STAT_CSV        el archivo -trace_stat de SIPp del generador: ok_calls y failed_calls son su
#                 último SuccessfulCall(C) y FailedCall(C) (0 antes del primer volcado)
# PHP_FATAL_BASE  líneas "PHP Fatal" en los registros web al inicio: php_fatal es la cuenta actual
#                 menos esta base (errores fatales nuevos durante el soak)
# Los valores de RSS son sumas en kB sobre cada proceso con ese nombre (php-fpm*: los workers del pool y el
# maestro; asterisk: solo el demonio, nunca una consola "asterisk -r"). Un valor que el invitado no puede
# dar es NA (fail2ban no instalado, por ejemplo), nunca vacío: la fila siempre tiene 17 campos.
# Ganchos de prueba: SOAK_PROC (por omisión /proc) para loadavg y meminfo, SOAK_WEBLOGS (una lista de
# archivos separada por espacios) para los registros web.
set -u
start=${1:?START_EPOCH} stat=${2:?STAT_CSV} fbase=${3:-0}
proc=${SOAK_PROC:-/proc}
# los registros web de Debian, la misma lista que WEBLOGS en tests/real-server/lib.sh de tlaniaPBX
weblogs=${SOAK_WEBLOGS:-"/var/log/tlania-php/error.log $(echo /var/log/php*-fpm.log) /var/log/apache2/error.log /var/log/asterisk/tlaniapbx.log"}
na() { local v; v=$("$@" 2>/dev/null) && [ -n "$v" ] && echo "$v" || echo NA; }
# cada sonda falla (NA) cuando falla su primer comando: pipefail, y una cuenta de cero no es un fallo
active_calls() { set -o pipefail; asterisk -rx 'core show channels count' | awk '/active call/ {print $1; f = 1} END {exit !f}'; }
journal_err() { set -o pipefail; journalctl -q --no-pager -p err --since "@$start" | wc -l; }
failed_units() { set -o pipefail; systemctl list-units --state=failed --no-legend --plain | wc -l; }
nft_hash() { set -o pipefail; nft list ruleset | sha256sum | cut -c1-16; }
f2b_banned() {
    set -o pipefail; local jails j
    jails=$(fail2ban-client status | sed -n 's/.*Jail list:[[:space:]]*//p' | tr ',' ' ') || return 1
    [ -n "${jails// /}" ] || return 1
    for j in $jails; do fail2ban-client status "$j" | sed -n 's/.*Currently banned:[[:space:]]*//p' || return 1; done |
        awk '{s += $1} END {print s + 0}'
}
aa_denials() { set -o pipefail; journalctl -q --no-pager -k --since "@$start" | { grep -c 'apparmor="DENIED"' || true; }; }

# los tamaños de proceso primero, antes de que exista cualquier cliente "asterisk -rx"
rss=$(ps -eo comm=,rss=,args= 2>/dev/null | awk '
    $1 == "asterisk" && $0 !~ / -r/ { a += $2 }
    $1 == "mariadbd" { m += $2 }
    $1 ~ /^php-fpm/ { p += $2 }
    $1 == "apache2" { h += $2 }
    END { printf "%d\t%d\t%d\t%d", a, m, p, h }')
load=$(awk '{print $1}' "$proc/loadavg" 2>/dev/null || echo NA)
mem=$(awk '$1 == "MemAvailable:" {print $2}' "$proc/meminfo" 2>/dev/null)
calls=$(printf '0\t0')
[ ! -r "$stat" ] || calls=$(awk -F';' '
    NR == 1 { for (i = 1; i <= NF; i++) { if ($i == "SuccessfulCall(C)") s = i; if ($i == "FailedCall(C)") f = i } next }
    s && f { ok = $s; bad = $f }
    END { printf "%d\t%d", ok, bad }' "$stat")
# shellcheck disable=SC2086  # weblogs is a word list of paths
fat=$(cat $weblogs 2>/dev/null | grep -c 'PHP Fatal')
printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n' \
    "$(date -u +%FT%TZ)" "$(date +%s)" "$rss" "$load" "${mem:-NA}" "$(na active_calls)" "$calls" \
    "$(na journal_err)" "$(na failed_units)" "$(na nft_hash)" "$(na f2b_banned)" "$(na aa_denials)" "$((fat - fbase))"
