#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# probe.sh: facts for the R1-R18 assertions of T18.5, collected on one host as root. On the
# source (after load_source.sh) its output becomes expected.env; on the target (after the
# import) it becomes facts.env; assert_import.sh compares them. Read-only: it writes only OUT.
#
#   probe.sh --out OUT.env [--params PARAMS.env] [--secrets SECRETS.env] [--root R]
#     --params   non-secret parameters (expected.env of load_source.sh): FW_RULE_PORT,
#                FW_WHITELIST_IP, F2B_IGNOREIP, GUI_USER2, GUI_USER2_ALLOWED_MENU,
#                GUI_USER2_FORBIDDEN_MENU
#     --secrets  0600 file: GUI_ADMIN_PASSWORD, GUI_USER2_PASSWORD (used for the GUI logins of R7;
#                never printed; the probe writes them only to 0600 files under a mktemp directory)
#
# Facts (KEY=VALUE, one per line, no secret): users devices trunks queues queue_members ivrs
# announcements incoming cdr_rows cdr_min cdr_max settings_table settings_rows astdb_keys
# failed_units apparmor_denied network_sha tls_served_sha256 tls_file_sha256 nft_rule_port
# nft_whitelist f2b_ignoreip name_scan_rc gui_admin_login gui_user2_login gui_user2_menus.
# A fact that cannot be read is written as "unknown".
set -u
LC_ALL=C; export LC_ALL
umask 077
out="" params="" secrets="" R=""
while [ $# -gt 0 ]; do
    case $1 in
        --out) out=${2:-}; shift 2 ;;
        --params) params=${2:-}; shift 2 ;;
        --secrets) secrets=${2:-}; shift 2 ;;
        --root) R=${2%/}; shift 2 ;;
        *) sed -n '2,17p' "$0" | sed 's/^# \{0,1\}//' >&2; exit 2 ;;
    esac
done
[ -n "$out" ] || { echo "probe.sh: --out is required" >&2; exit 2; }
kv() { sed -n "s/^$1=//p" "$2" 2> /dev/null | tail -n1; }
param() { [ -n "$params" ] && kv "$1" "$params"; }
fact() { printf '%s=%s\n' "$1" "$(printf '%s' "${2:-unknown}" | tr '\n' ' ' | sed 's/ $//')" >> "$out"; }
tmp=$(mktemp -d) || exit 1
trap 'rm -rf "$tmp"' EXIT
: > "$out"

# ---------------------------------------------------------------- MariaDB ------------------
conf=""
for c in /etc/tlania.conf /etc/issabel.conf; do [ -r "$R$c" ] && { conf=$R$c; break; }; done
DBPW=""; [ -z "$conf" ] || DBPW=$(sed -n 's/^mysqlrootpwd=//p' "$conf" | head -1)
DBPW=${DBPW%$'\r'}
DBCLIENT=$(command -v mariadb || command -v mysql || true)
cnf_text() {
    local p=${DBPW//\\/\\\\}
    p=${p//\"/\\\"}
    printf '[client]\nuser=root\n'
    [ -z "$DBPW" ] || printf 'password="%s"\n' "$p"
}
q() { # db sql -> first value or empty
    [ -n "$DBCLIENT" ] || return 1
    printf '%s\n' "$2" | "$DBCLIENT" --defaults-extra-file=/dev/fd/3 -N -B "$1" 3< <(cnf_text) 2> /dev/null | head -1
}
fact users "$(q asterisk 'SELECT COUNT(*) FROM users')"
fact devices "$(q asterisk 'SELECT COUNT(*) FROM devices')"
fact trunks "$(q asterisk 'SELECT COUNT(*) FROM trunks')"
fact queues "$(q asterisk 'SELECT COUNT(*) FROM queues_config')"
fact queue_members "$(q asterisk "SELECT COUNT(*) FROM queues_details WHERE keyword = 'member'")"
fact ivrs "$(q asterisk 'SELECT COUNT(*) FROM ivr_details')"
fact announcements "$(q asterisk 'SELECT COUNT(*) FROM announcement')"
fact incoming "$(q asterisk 'SELECT COUNT(*) FROM incoming')"
fact cdr_rows "$(q asteriskcdrdb 'SELECT COUNT(*) FROM cdr')"
fact cdr_min "$(q asteriskcdrdb 'SELECT MIN(calldate) FROM cdr')"
fact cdr_max "$(q asteriskcdrdb 'SELECT MAX(calldate) FROM cdr')"
st=$(q asterisk "SELECT table_name FROM information_schema.tables WHERE table_schema = 'asterisk' AND table_name IN ('tlaniapbx_settings', 'issabelpbx_settings') ORDER BY table_name DESC")
fact settings_table "$st"
fact settings_rows "$([ -n "$st" ] && q asterisk "SELECT COUNT(*) FROM \`$st\`")"

# ---------------------------------------------------------------- astdb, units, network ----
ad=$R/var/lib/asterisk/astdb.sqlite3
fact astdb_keys "$([ -f "$ad" ] && command -v sqlite3 > /dev/null && sqlite3 "$ad" 'select count(*) from astdb;' 2> /dev/null)"
fact failed_units "$(command -v systemctl > /dev/null && systemctl --failed --no-legend --plain 2> /dev/null | grep -c .)"
if command -v journalctl > /dev/null && [ -d "$R/etc/apparmor.d" ]; then
    fact apparmor_denied "$(journalctl -k -b --no-pager 2> /dev/null | grep -c 'apparmor="DENIED"')"
else
    fact apparmor_denied "n/a"
fi
{
    hostname 2> /dev/null
    if command -v ip > /dev/null; then ip -o addr show 2> /dev/null | awk '{ print $2, $3, $4 }'; ip route show 2> /dev/null | sed 's/ expires [0-9]*sec//'; fi
    for f in /etc/resolv.conf /etc/network/interfaces /etc/hosts /etc/hostname; do [ -f "$R$f" ] && cat "$R$f"; done
} > "$tmp/net" 2>&1
fact network_sha "$(sha256sum < "$tmp/net" | cut -c1-64)"

# ---------------------------------------------------------------- TLS ----------------------
served=""
if command -v openssl > /dev/null; then
    served=$(echo | timeout 10 openssl s_client -connect 127.0.0.1:443 2> /dev/null | openssl x509 -noout -fingerprint -sha256 2> /dev/null | sed 's/.*=//')
fi
fact tls_served_sha256 "$served"
crt=""
for f in /etc/ssl/tlania/tlania.crt /etc/pki/tls/certs/localhost.crt; do [ -f "$R$f" ] && { crt=$R$f; break; }; done
fact tls_file_sha256 "$([ -n "$crt" ] && openssl x509 -in "$crt" -noout -fingerprint -sha256 2> /dev/null | sed 's/.*=//')"

# ---------------------------------------------------------------- firewall -----------------
if command -v nft > /dev/null; then
    nft list ruleset > "$tmp/nft" 2> /dev/null
    p=$(param FW_RULE_PORT); w=$(param FW_WHITELIST_IP)
    fact nft_rule_port "$([ -n "$p" ] && { grep -Eq "dport (\{[^}]*[ ,])?$p([ ,}]|$)" "$tmp/nft" && echo yes || echo no; })"
    fact nft_whitelist "$([ -n "$w" ] && { grep -qF "$w" "$tmp/nft" && echo yes || echo no; })"
else
    fact nft_rule_port; fact nft_whitelist
fi
ig=$(param F2B_IGNOREIP)
if [ -n "$ig" ] && command -v fail2ban-client > /dev/null; then
    fact f2b_ignoreip "$(fail2ban-client status 2> /dev/null | sed -n 's/.*Jail list:[[:space:]]*//p' | tr ', ' '\n' | grep . | while read -r j; do
        fail2ban-client get "$j" ignoreip 2> /dev/null; done | grep -qF "$ig" && echo yes || echo no)"
else
    fact f2b_ignoreip
fi

# ---------------------------------------------------------------- name migration (T18.4) ---
nm=$R/usr/share/tlania/migration/tlania-name-migration
if [ -x "$nm" ] && [ -n "$DBPW" ]; then
    printf '%s\n' "$DBPW" > "$tmp/dbpw"
    # only the files that exist: meet.db appears on first use of the meet module, and a missing
    # --sqlite file is a setup error (exit 2) of the tool, not a scan result (FX-32)
    sq=()
    for f in settings.db menu.db acl.db meet.db; do [ -f "$R/var/www/db/$f" ] && sq+=(--sqlite "$R/var/www/db/$f"); done
    "$nm" --scan --mariadb asterisk --password-file "$tmp/dbpw" "${sq[@]}" > "$tmp/scan" 2>&1
    fact name_scan_rc "$?"
else
    fact name_scan_rc
fi

# ---------------------------------------------------------------- GUI logins (R7) ----------
login() { # user password_file jar -> ok|fail
    curl -sk -c "$3" -b "$3" -o /dev/null https://127.0.0.1/index.php || { echo fail; return; }
    curl -sk -c "$3" -b "$3" -o "$3.html" --data-urlencode "input_user=$1" --data-urlencode "input_pass@$2" \
        --data-urlencode submit_login=Submit https://127.0.0.1/index.php || { echo fail; return; }
    curl -sk -c "$3" -b "$3" -o "$3.html" https://127.0.0.1/index.php || { echo fail; return; }
    if grep -q 'name="input_pass"' "$3.html"; then echo fail; else echo ok; fi
}
if [ -n "$secrets" ] && [ -r "$secrets" ] && command -v curl > /dev/null; then
    kv GUI_ADMIN_PASSWORD "$secrets" | tr -d '\n' > "$tmp/p1"
    fact gui_admin_login "$([ -s "$tmp/p1" ] && login admin "$tmp/p1" "$tmp/j1")"
    u2=$(param GUI_USER2)
    kv GUI_USER2_PASSWORD "$secrets" | tr -d '\n' > "$tmp/p2"
    r=""; menus=""
    if [ -n "$u2" ] && [ -s "$tmp/p2" ]; then
        r=$(login "$u2" "$tmp/p2" "$tmp/j2")
        a=$(param GUI_USER2_ALLOWED_MENU); f=$(param GUI_USER2_FORBIDDEN_MENU)
        if [ "$r" = ok ] && [ -n "$a" ] && [ -n "$f" ]; then
            if grep -q "menu=$a" "$tmp/j2.html" && ! grep -q "menu=$f" "$tmp/j2.html"; then menus=ok; else menus=fail; fi
        fi
    fi
    fact gui_user2_login "$r"; fact gui_user2_menus "$menus"
else
    fact gui_admin_login; fact gui_user2_login; fact gui_user2_menus
fi
echo "probe: $(grep -c . "$out") facts in $out"
