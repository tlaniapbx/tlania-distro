#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# soak-sample.sh: one soak sample of an installed Tlania guest (T19.7), run as root on the guest
# (bash -s over SSH from lab/soak.sh). Prints exactly one tab-separated row, the columns of
# SOAK_COLUMNS in lab/lib/soak.sh, in that order:
#   ts epoch asterisk_rss_kb mariadbd_rss_kb phpfpm_rss_kb apache2_rss_kb load1 mem_avail_kb
#   active_calls ok_calls failed_calls journal_err failed_units nft_hash f2b_banned aa_denials
#   php_fatal
#
#   soak-sample.sh START_EPOCH STAT_CSV PHP_FATAL_BASE
#
# START_EPOCH     the soak's start (guest clock): journal_err (priority err and worse) and
#                 aa_denials (kernel 'apparmor="DENIED"') count journal entries since then
# STAT_CSV        SIPp's -trace_stat file of the generator: ok_calls and failed_calls are its
#                 last SuccessfulCall(C) and FailedCall(C) (0 before the first dump)
# PHP_FATAL_BASE  "PHP Fatal" lines in the web logs at the start: php_fatal is the count now
#                 minus this base (new fatals during the soak)
# RSS values are sums in kB over every process of that name (php-fpm*: the pool workers and the
# master; asterisk: the daemon only, never an "asterisk -r" console). A value the guest cannot
# give is NA (fail2ban not installed, for example), never empty: the row always has 17 fields.
# Test hooks: SOAK_PROC (default /proc) for loadavg and meminfo, SOAK_WEBLOGS (a space-separated
# file list) for the web logs.
set -u
start=${1:?START_EPOCH} stat=${2:?STAT_CSV} fbase=${3:-0}
proc=${SOAK_PROC:-/proc}
# Debian's web logs, the same list as WEBLOGS in tlaniaPBX tests/real-server/lib.sh
weblogs=${SOAK_WEBLOGS:-"/var/log/tlania-php/error.log $(echo /var/log/php*-fpm.log) /var/log/apache2/error.log /var/log/asterisk/tlaniapbx.log"}
na() { local v; v=$("$@" 2>/dev/null) && [ -n "$v" ] && echo "$v" || echo NA; }
# each probe fails (NA) when its first command fails: pipefail, and a zero count is not a failure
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

# process sizes first, before any "asterisk -rx" client exists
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
