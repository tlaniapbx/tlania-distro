#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# backup-restore-guest.sh: the guest side of lab/backup-restore.sh (T19.7), run as root on a
# Tlania guest (bash -s over SSH). Two modes:
#
#   source ADMIN_PW_FILE MAIL_PW_FILE
#       1 mail     a mail domain and account (BR_ACCOUNT, default t197br@t197br.invalid) made
#                  through the GUI (email_domains, email_accounts: the battery's requests, stage 11
#                  "mail"), unless they exist; BR_MESSAGES (default 2) messages delivered to it with
#                  sendmail(1); read back over IMAPS 993 with the account's password
#       2 facts    the values the target is compared with, one KEY=VALUE line each: extensions
#                  (asterisk.users rows), devices (asterisk.devices rows), ringgroups
#                  (asterisk.ringgroups rows), settings (asterisk.tlaniapbx_settings rows), sasl_users (sasldblistusers2, sorted, space
#                  separated), mail_account, inbox (INBOX messages), subject (one line per message)
#       3 backup   a full backup through the GUI module (menu backup_restore, the battery's request
#                  with every component, em_mailbox included); "Backup Complete!" on the page and a
#                  new file in /var/www/backup: backup_file=NAME, backup_sha256=HEX (the last lines)
#       Exit 0 when every step worked, 1 otherwise (an "ERROR: ..." line says which).
#   target MAIL_PW_FILE FACTS_FILE ADMIN_PW_FILE
#       After the restore, against the source's facts: extensions, devices, ringgroups and settings
#       rows equal; every SASL user of the source present; IMAPS login with the source's account
#       password; INBOX holds at least the source's messages and every source subject; the GUI
#       admin logs in with ADMIN_PW_FILE, the target's own password (backupengine keeps the
#       current admin credentials through a restore).
#       Prints "PASS|FAIL: ..." lines and "RESUMEN: PASS=n FAIL=m"; exit 0 only when FAIL=0.
# The passwords are read from 0600 files, never from argv. Self-test overrides: BR_CURL,
# BR_MYSQL (a command reading SQL from -e), BR_SENDMAIL, BR_MAILQ, BR_IMAP (a command
# "IMAP ACCOUNT PWFILE" printing "LOGIN-OK count=N" and "SUBJECT: ..." lines), BR_SASLLIST,
# BR_ROOT (file prefix), BR_WAIT (seconds to wait for delivery, default 60).
set -u
LC_ALL=C; export LC_ALL
umask 077
mode=${1:-}
R=${BR_ROOT:-}
base=https://127.0.0.1
account=${BR_ACCOUNT:-t197br@t197br.invalid}
domain=${account#*@}
nmsg=${BR_MESSAGES:-2}
wait_s=${BR_WAIT:-60}
W=$(mktemp -d); trap 'rm -rf "$W"' EXIT
jar=$W/jar

sql() { # SQL: rows, tab separated, no header (MariaDB root password from /etc/tlania.conf)
    if [ -n "${BR_MYSQL:-}" ]; then $BR_MYSQL -e "$1"; return; fi
    local pw; pw=$(sed -n 's/^mysqlrootpwd=//p' "$R/etc/tlania.conf" 2>/dev/null | head -n1)
    MYSQL_PWD=$pw mariadb -uroot -N -B -e "$1"
}
c() { ${BR_CURL:-curl} -sk -b "$jar" -c "$jar" --max-time 120 "$@"; }
login() { # PWFILE: 0 when the dashboard (no login form) comes back
    rm -f "$jar"; c -o /dev/null "$base/index.php" || return 1
    c -o "$W/page" --data-urlencode input_user=admin --data-urlencode "input_pass@$1" \
        --data-urlencode submit_login=Submit "$base/index.php" || return 1
    c -o "$W/page" "$base/index.php" || return 1
    ! grep -q 'name="input_pass"' "$W/page"
}
U() { echo "$base/index.php?menu=$1${2:+&$2}"; }
etok() { grep -aoE "name=['\"]email_csrf['\"][^>]*value=['\"][a-f0-9]+" "$W/page" | grep -oE '[a-f0-9]{32,}' | head -n1; }
imap() { # PWFILE: "LOGIN-OK count=N" and "SUBJECT: ..." lines, or "LOGIN-FAIL ..." (exit 1)
    if [ -n "${BR_IMAP:-}" ]; then $BR_IMAP "$account" "$1"; return; fi
    python3 -I -c '
import imaplib, ssl, sys, email
ctx = ssl.create_default_context(); ctx.check_hostname = False; ctx.verify_mode = ssl.CERT_NONE
pw = open(sys.argv[2]).read().rstrip("\r\n")
try:
    c = imaplib.IMAP4_SSL("127.0.0.1", 993, ssl_context=ctx, timeout=20); c.login(sys.argv[1], pw)
except Exception as e:
    print("LOGIN-FAIL %s" % str(e)[:120]); sys.exit(1)
typ, data = c.select("INBOX", readonly=True); n = int(data[0])
print("LOGIN-OK count=%d" % n)
if n:
    typ, data = c.fetch("1:*", "(BODY.PEEK[HEADER.FIELDS (SUBJECT)])")
    for part in data:
        if isinstance(part, tuple):
            s = email.message_from_bytes(part[1]).get("Subject", "")
            print("SUBJECT: %s" % s.strip())
c.logout()' "$account" "$1"
}
sasl_users() { # sorted user@realm names in sasldb2, space separated
    if [ -n "${BR_SASLLIST:-}" ]; then $BR_SASLLIST; else
        local f; for f in "$R/etc/sasldb2" "$R/etc/sasl2/sasldb2"; do [ -e "$f" ] && break; done
        sasldblistusers2 -f "$f" 2>/dev/null
    fi | sed -n 's/: .*//p' | sort -u | paste -sd' '
}
count() { sql "select count(*) from $1" 2>/dev/null | head -n1; }

source_mode() {
    local apw=$1 mpw=$2 did before name i n subj
    # shellcheck disable=SC2015  # the || branch is meant for either test failing
    [ -r "$apw" ] && [ -r "$mpw" ] || { echo "ERROR: ADMIN_PW_FILE and MAIL_PW_FILE must be readable"; return 1; }
    tr -d '\n' < "$apw" > "$W/apw"
    login "$W/apw" || { echo "ERROR: admin login failed"; return 1; }
    # 1 mail domain and account through the GUI (11_services.sh s_mail)
    did=$(sqlite3 "$R/var/www/db/email.db" "select id from domain where domain_name='$domain'" 2>/dev/null)
    if [ -z "$did" ]; then
        c -o "$W/page" "$(U email_domains)" -d submit_create_domain=1
        c -o "$W/page" "$(U email_domains)" -d save=Save -d "domain_name=$domain" -d id_domain= -d "email_csrf=$(etok)"
        did=$(sqlite3 "$R/var/www/db/email.db" "select id from domain where domain_name='$domain'" 2>/dev/null)
        [ -n "$did" ] || { echo "ERROR: email_domains did not store $domain"; return 1; }
    fi
    if [ -z "$(sqlite3 "$R/var/www/db/email.db" "select username from accountuser where username='$account'" 2>/dev/null)" ]; then
        c -o "$W/page" "$(U email_accounts)" -d submit_create_account=1 -d "domain=$did"
        c -o "$W/page" "$(U email_accounts)" -d save=Save -d "email_csrf=$(etok)" -d "id_domain=$did" \
            -d "domain_name=$domain" -d option_create_account=by_account -d "address=${account%@*}" \
            --data-urlencode "password1@$mpw" --data-urlencode "password2@$mpw" -d quota=10240
        [ -n "$(sqlite3 "$R/var/www/db/email.db" "select username from accountuser where username='$account'" 2>/dev/null)" ] ||
            { echo "ERROR: email_accounts did not store $account"; return 1; }
    fi
    before=$(imap "$mpw" | sed -n 's/^LOGIN-OK count=//p')
    [ -n "$before" ] || { echo "ERROR: IMAPS login as $account failed before the delivery: $(imap "$mpw" | head -n1)"; return 1; }
    for i in $(seq 1 "$nmsg"); do
        subj="T197-BR-$(date +%s)-$i"
        printf 'Subject: %s\nFrom: root@localhost\nTo: %s\n\nT19.7 backup/restore message %s\n' "$subj" "$account" "$i" |
            ${BR_SENDMAIL:-/usr/sbin/sendmail} -i "$account" || { echo "ERROR: sendmail rc $?"; return 1; }
    done
    for _ in $(seq 1 "$wait_s"); do
        ${BR_MAILQ:-mailq} 2>/dev/null | grep -q 'Mail queue is empty' &&
            n=$(imap "$mpw" | sed -n 's/^LOGIN-OK count=//p') && [ "${n:-0}" -ge $((before + nmsg)) ] && break
        sleep 1
    done
    imap "$mpw" > "$W/imap"
    n=$(sed -n 's/^LOGIN-OK count=//p' "$W/imap")
    [ "${n:-0}" -ge $((before + nmsg)) ] || { echo "ERROR: INBOX holds ${n:-?} messages, expected $((before + nmsg)) after the delivery"; return 1; }
    # 2 facts
    echo "extensions=$(count asterisk.users)"
    echo "devices=$(count asterisk.devices)"
    echo "ringgroups=$(count asterisk.ringgroups)"
    echo "settings=$(count asterisk.tlaniapbx_settings)"
    echo "sasl_users=$(sasl_users)"
    echo "mail_account=$account"
    echo "inbox=$n"
    sed -n 's/^SUBJECT: /subject=/p' "$W/imap" | grep '^subject=T197-BR-'
    # 3 full backup through the GUI module (11_services.sh s_backup, every component)
    local comp="" k
    for k in as_config_files as_db as_monitor as_voicemail as_sounds em_db em_mailbox ep_db ep_config_files \
             menus_permissions calendar_db address_db conference_db eop_db fx_db fx_pdf; do comp="$comp&$k=on"; done
    # shellcheck disable=SC2012  # backup names are plain tar names written by backupengine
    before=$(ls "$R/var/www/backup" 2>/dev/null | sort)
    c -o "$W/page" "$(U backup_restore)" --data "process=Process&option_url=backup$comp"
    grep -q 'Backup Complete!\|Respaldo Completado!' "$W/page" ||
        { echo "ERROR: the backup page did not say Backup Complete!: $(sed 's/<[^>]*>/ /g' "$W/page" | grep -iE 'error|fail' | head -n2 | tr -s ' \n' '  ')"; return 1; }
    # shellcheck disable=SC2012  # backup names are plain tar names written by backupengine
    name=$(comm -13 <(printf '%s\n' "$before") <(ls "$R/var/www/backup" 2>/dev/null | sort) | head -n1)
    [ -n "$name" ] || { echo "ERROR: no new file in /var/www/backup"; return 1; }
    echo "backup_file=$name"
    echo "backup_sha256=$(sha256sum "$R/var/www/backup/$name" | cut -d' ' -f1)"
}

target_mode() {
    local mpw=$1 facts=$2 apw=$3 pass=0 failed=0 k want got u miss n s
    ok() { pass=$((pass + 1)); echo "PASS: $*"; }
    no() { failed=$((failed + 1)); echo "FAIL: $*"; }
    # shellcheck disable=SC2015  # the || branch is meant for either test failing
    [ -r "$mpw" ] && [ -r "$facts" ] && [ -r "$apw" ] ||
        { echo "FAIL: MAIL_PW_FILE, FACTS_FILE and ADMIN_PW_FILE must be readable"; echo "RESUMEN: PASS=0 FAIL=1"; return 1; }
    fact() { sed -n "s/^$1=//p" "$facts" | head -n1; }
    for k in extensions:asterisk.users devices:asterisk.devices ringgroups:asterisk.ringgroups settings:asterisk.tlaniapbx_settings; do
        want=$(fact "${k%%:*}"); got=$(count "${k#*:}")
        if [ -n "$want" ] && [ "$got" = "$want" ]; then ok "${k%%:*}: ${k#*:} $got rows = the source's"
        else no "${k%%:*}: ${k#*:} ${got:-unreadable} rows, the source had ${want:-?}"; fi
    done
    got=" $(sasl_users) " miss=""
    for u in $(fact sasl_users); do case $got in *" $u "*) ;; *) miss="$miss $u" ;; esac; done
    if [ -z "$(fact sasl_users)" ]; then no "sasl: the source had no SASL user"
    elif [ -z "$miss" ]; then ok "sasl: the source's SASL users present ($(fact sasl_users))"
    else no "sasl: missing on the target:$miss"; fi
    imap "$mpw" > "$W/imap"
    if grep -q '^LOGIN-OK' "$W/imap"; then ok "imap: IMAPS login as $(fact mail_account) with the source's password"
    else no "imap: IMAPS login as $(fact mail_account) failed: $(head -n1 "$W/imap")"; fi
    n=$(sed -n 's/^LOGIN-OK count=//p' "$W/imap"); want=$(fact inbox)
    if [ -n "$n" ] && [ -n "$want" ] && [ "$n" -ge "$want" ]; then ok "spool: INBOX $n messages (the source had $want)"
    else no "spool: INBOX ${n:-unreadable} messages, the source had ${want:-?}"; fi
    miss=""
    while IFS= read -r s; do grep -qxF "SUBJECT: $s" "$W/imap" || miss="$miss $s"; done < <(sed -n 's/^subject=//p' "$facts")
    if [ -z "$(sed -n 's/^subject=//p' "$facts")" ]; then no "spool: the source facts name no message"
    elif [ -z "$miss" ]; then ok "spool: every source message present ($(grep -c '^subject=' "$facts"))"
    else no "spool: messages missing:$miss"; fi
    tr -d '\n' < "$apw" > "$W/apw"
    if login "$W/apw"; then ok "admin: GUI login with the target's own password"
    else no "admin: GUI login with the target's own password failed"; fi
    echo "RESUMEN: PASS=$pass FAIL=$failed"
    [ "$failed" = 0 ]
}

case $mode in
    source) [ $# = 3 ] || { echo "usage: source ADMIN_PW_FILE MAIL_PW_FILE" >&2; exit 2; }; source_mode "$2" "$3" ;;
    target) [ $# = 4 ] || { echo "usage: target MAIL_PW_FILE FACTS_FILE ADMIN_PW_FILE" >&2; exit 2; }; target_mode "$2" "$3" "$4" ;;
    *) sed -n '2,/^set -u/p' "$0" | sed '$d; s/^# \{0,1\}//' >&2; exit 2 ;;
esac
