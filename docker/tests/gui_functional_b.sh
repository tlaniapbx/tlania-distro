#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# Functional test of the web GUI modules of reports, security (+portknock,
# geoip), agenda, email_admin (+packetbl), endpointconfig2, storage, extras,
# prosody-auth and tlania-control-panel, inside the running pbx container, logged in
# as admin. Every module is exercised through the HTTP requests the browser
# makes (list/filter/paginate/export, create/edit/delete with persistence
# checked in SQLite/MariaDB, apply actions, AJAX/SSE endpoints) and each request
# fails on: unexpected HTTP status, the login form, PHP/SQL error text in the
# body, or new error lines in the PHP-FPM, Apache and tlaniapbx logs.
#
# Test data is marked GUITEST (CDRs, trunk 9901, devices 1001-1003, rates,
# contacts, events, domain guitest.invalid, MAC 00:00:5E:00:53:01, TEST-NET
# addresses 192.0.2.0/24); the run refuses to start when those ids hold foreign
# data, removes leftovers of an interrupted run first, and on exit removes its
# data and restores the files, tables and service states it changes.
# Not done on purpose: formatting/mounting disks, real Let's Encrypt requests,
# mail to external domains, a firewall policy without loopback (the firewall
# cycle is skipped when the firewall is already active).
#
# Usage: DOCKER="sudo docker" docker/tests/gui_functional_b.sh [container]
set -uo pipefail
D=${DOCKER:-docker}
C=${1:-tlania-dev-pbx-1}
OUT=${GUI_OUT:-$(mktemp -d)}

for i in $(seq 1 180); do
    pending=$($D exec "$C" sh -c 'for u in $(systemctl list-unit-files "tlania*init*.service" --no-legend | awk "{print \$1}"); do s=$(systemctl is-active $u); [ "$s" = active ] || [ "$s" = failed ] || echo $u; done' 2>/dev/null)
    [ -z "$pending" ] && break
    sleep 5
done
[ -n "${pending:-}" ] && { echo "FATAL: first-boot services still running: $pending"; exit 2; }

$D exec -i "$C" bash -s <<'INNER' > "$OUT/report.txt" 2>&1
set -uo pipefail
. /etc/tlania-docker.env
export LC_ALL=C
base=https://127.0.0.1
W=$(mktemp -d /var/tmp/guiB.XXXXXX); jar=$W/jar; SNAP=$W/snap; mkdir -p $SNAP
CYRBIN=; CYRQUOTA=cyr_quota; SIEVEDIR=/var/lib/imap/sieve; TFTP=/tftpboot
if [ -e /etc/debian_version ]; then
    CYRBIN=/usr/lib/cyrus/bin/; CYRQUOTA=/usr/lib/cyrus/bin/quota; TFTP=/srv/tftp
    SIEVEDIR=$(sed -n 's/^sievedir:[[:space:]]*//p' /etc/imapd.conf | head -1); SIEVEDIR=${SIEVEDIR:-/var/spool/sieve}
fi
# Debian 13 error logs (FX-77): the tlania PHP-FPM pool, the php-fpm master,
# Apache and tlaniaPBX. The pool and tlaniaPBX logs only appear on their first
# write, so they are created (owner of their directory, as logrotate does) only
# after checking that the product configuration names that path; any other
# missing log, or a missing log directory, stops the run: a wrong path must
# never pass silently with nothing inspected.
logs=(/var/log/tlania-php/error.log /var/log/php8.4-fpm.log /var/log/apache2/error.log /var/log/asterisk/tlaniapbx.log)
grep -qsE '^php_admin_value\[error_log\] *= */var/log/tlania-php/error\.log$' /etc/php/8.4/fpm/pool.d/tlania.conf \
    || { echo "FATAL: the tlania PHP-FPM pool does not log to /var/log/tlania-php/error.log"; exit 2; }
grep -qs '^/var/log/asterisk/tlaniapbx\.log ' /etc/logrotate.d/tlaniapbx \
    || { echo "FATAL: /etc/logrotate.d/tlaniapbx does not name /var/log/asterisk/tlaniapbx.log"; exit 2; }
for f in /var/log/tlania-php/error.log /var/log/asterisk/tlaniapbx.log; do
    [ -d "${f%/*}" ] || { echo "FATAL: log directory ${f%/*} missing"; exit 2; }
    [ -f "$f" ] || install -m 0640 -o "$(stat -c %U "${f%/*}")" -g "$(stat -c %G "${f%/*}")" /dev/null "$f"
done
for f in "${logs[@]}"; do [ -f "$f" ] || { echo "FATAL: log file $f missing: the log checks would inspect nothing"; exit 2; }; done
logpat='PHP (Fatal|Parse|Warning|Notice|Deprecated)|\[(PHP-[A-Z]+|ERROR|FATAL|CRITICAL)\]|Uncaught|SQLSTATE'
count_logs() { for f in "${logs[@]}"; do if [ -f "$f" ]; then wc -l < "$f"; else echo 0; fi; done | paste -sd' '; }
new_log_lines() { local i=0 f n; read -ra before <<< "$1"
    for f in "${logs[@]}"; do n=${before[$i]:-0}; i=$((i+1)); [ -f "$f" ] || { echo "$f: log file missing"; continue; }
        tail -n "+$((n+1))" "$f" | grep -E "$logpat" | sed "s|^|$(basename "$f"): |"; done; }
login() { rm -f $jar; curl -sk -c $jar -b $jar -o /dev/null $base/
  printf '%s' "$TLANIA_ADMIN_PW" | curl -sk -c $jar -b $jar -o /dev/null --data-urlencode input_user=admin --data-urlencode "input_pass@-" --data-urlencode submit_login= $base/index.php
  # no "curl | grep -q" under pipefail: grep exiting early makes curl fail (SIGPIPE)
  curl -sk -b $jar -o $W/login_home.html $base/index.php; grep -q logout=yes $W/login_home.html; }
PASS=0; FAIL=0; SEC=''
section() { SEC=$1; echo "== $1"; }
# req LABEL EXPECTED-CODE-REGEX curl-args... : body in $W/out, status in $CODE
req() { local label=$1 exp=$2; shift 2; local before; before=$(count_logs)
  CODE=$(curl -sk -b $jar -c $jar -o $W/out -w '%{http_code}' "$@")
  local p=()
  [[ "$CODE" =~ ^($exp)$ ]] || p+=("HTTP $CODE")
  grep -q 'name="input_user"' $W/out && p+=("login form")
  local be; be=$(grep -aoE "(Fatal error|Parse error|Warning|Notice|Deprecated)</b>:[^<]{0,160}|(Fatal error|Warning|Deprecated|Notice): [^<]{0,120} in /[^<]{0,80}|Uncaught [A-Za-z]+[^<]{0,120}|SQLSTATE\[[^<]{0,120}|DB Error[^<]{0,100}|SQL error[^<]{0,100}" $W/out | head -3)
  [ -n "$be" ] && p+=("page: $(echo "$be"|tr '\n' ' ')")
  sleep 0.2; local ln; ln=$(new_log_lines "$before" | head -4)
  [ -n "$ln" ] && p+=("log: $(echo "$ln"|cut -c1-260|tr '\n' ' ')")
  if [ ${#p[@]} -eq 0 ]; then PASS=$((PASS+1)); echo "PASS: $label"; else FAIL=$((FAIL+1)); echo "FAIL: [$SEC] $label — ${p[*]}"; fi; }
expect() { local label=$1; shift; if "$@"; then PASS=$((PASS+1)); echo "PASS: $label"; else FAIL=$((FAIL+1)); echo "FAIL: [$SEC] $label"; fi; }
has() { grep -aq -- "$1" $W/out; }
U() { echo "$base/index.php?menu=$1${2:+&$2}"; }
my() { MYSQL_PWD="$TLANIA_MYSQL_PW" mariadb -uroot -N -B "$@" 2>/dev/null; }
fields() { sed -n '/tlania_framework_webCommon/,/neo-sticky-note-textarea/p' $W/out | grep -aoiE '<(input|select|textarea|button|form)[^>]*>' | grep -aoiE '^<[a-z]+|(name|type|value|action|id)="[^"]{0,60}"' | paste -sd' ' | sed 's/ <\([a-z]\)/\n<\1/g' | head -${1:-40}; }
links() { grep -aoE "(href|src|url *:|location[^=]*=)[ =]*['\"][^'\"]*(menu=$1|rawmode|action=)[^'\"]*" $W/out | sort -u | head -${2:-20}; }
txt() { sed -n '/tlania_framework_webCommon/,$p' $W/out | sed 's/<[^>]*>/ /g' | tr -s ' \t' | grep -v '^\s*$' | head -${1:-30}; }

# ---------------------------------------------------------------- foreign data
fatal() { echo "FATAL: $*"; exit 2; }
[ "$(my -e "select count(*) from asterisk.trunks where trunkid=9901 and name<>'GUITEST'")" = 0 ] || fatal "asterisk.trunks 9901 is not GUITEST data"
[ "$(my -e "select count(*) from asterisk.devices where id in ('1001','1002','1003') and coalesce(description,'') not like 'GUITEST%'")" = 0 ] || fatal "devices 1001-1003 are not GUITEST data"
[ "$(my -e "select count(*) from asterisk.sip where id in ('1001','1002','1003')")" = 0 ] || [ "$(my -e "select count(*) from asterisk.devices where id='1001' and description like 'GUITEST%'")" = 1 ] || fatal "asterisk.sip 1001 is not GUITEST data"
[ -z "$(sqlite3 /var/www/db/acl.db "select id from acl_user where name='guitest_pk' and coalesce(description,'')<>'GUITEST'")" ] || fatal "ACL user guitest_pk is not GUITEST data"
[ -z "$(sqlite3 /var/www/db/iptables.db "select id from whitelist where ip_address in ('192.0.2.88') and coalesce(note,'') not like 'GUITEST%'" 2>/dev/null)" ] || fatal "whitelist 192.0.2.88 is not GUITEST data"
login || fatal "admin login failed"

# ---------------------------------------------------------------- snapshot
for f in /etc/postfix/master.cf /etc/postfix/network_table /etc/mail/spamassassin/local.cf /etc/geoip_key.conf; do
    [ -e "$f" ] && cp -p "$f" "$SNAP/$(echo $f | tr / _)" || touch "$SNAP/$(echo $f | tr / _).absent"; done
sqlite3 /var/www/db/control_panel_design.db .dump | grep -E '^INSERT INTO "?(area|item_box)"? ' > $SNAP/cp.sql
sqlite3 /var/www/db/email.db .dump | grep -E '^INSERT INTO "?email_relay"? ' > $SNAP/email_relay.sql
sqlite3 /var/www/db/settings.db "select key||'|'||value from settings where key in ('default_rate','default_rate_offset','activatedTlaniaPBX')" > $SNAP/settings.txt
[ -s /var/www/db/meet.db ] && sqlite3 -readonly /var/www/db/meet.db .dump 2>/dev/null | grep -E '^INSERT INTO "?emailconfig"? ' > $SNAP/meet.sql
for s in cyrus-imapd postfix fail2ban spamassassin; do echo "$s $(systemctl is-active $s) $(systemctl is-enabled $s 2>/dev/null)"; done > $SNAP/services.txt
FW_WAS_ACTIVE=0; [ "$(sqlite3 /var/www/db/iptables.db 'select first_time from tmp_execute')" = 0 ] && FW_WAS_ACTIVE=1
nft list chain inet tlania tlania_input >/dev/null 2>&1 && nft list chain inet tlania tlania_input | grep -q reject && FW_WAS_ACTIVE=1

# ---------------------------------------------------------------- cleanup
clean_markers() {
    my -e "DELETE FROM asteriskcdrdb.cdr WHERE uniqueid LIKE 'GUITEST%'; DELETE FROM asteriskcdrdb.cel WHERE uniqueid LIKE 'GUITEST%';
           DELETE FROM asterisk.sip WHERE id IN ('1001','1002','1003') AND id IN (SELECT id FROM asterisk.devices WHERE description LIKE 'GUITEST%');
           DELETE FROM asterisk.trunks WHERE trunkid=9901 AND name='GUITEST'; DELETE FROM asterisk.devices WHERE id IN ('1001','1002','1003') AND description LIKE 'GUITEST%';
           DELETE FROM endpointconfig.endpoint WHERE mac_address='00:00:5E:00:53:01'"
    sqlite3 /var/www/db/rate.db "DELETE FROM rate WHERE name LIKE 'GUITEST%'"
    sqlite3 /var/www/db/trunk.db "DELETE FROM trunk_bill WHERE trunk='PJSIP/GUITESTtrunk'"
    sqlite3 /var/www/db/iptables.db "DELETE FROM filter WHERE ip_source='192.0.2.77/32'; DELETE FROM port WHERE name LIKE 'GUITEST%'"
    if [ -n "$(sqlite3 /var/www/db/iptables.db "select ip_address from whitelist where note like 'GUITEST%'")" ]; then
        sqlite3 /var/www/db/iptables.db "DELETE FROM whitelist WHERE note LIKE 'GUITEST%'"
        /usr/bin/tlania-helper fwconfig --remove_wl=192.0.2.88 >/dev/null 2>&1; fi
    [ -n "$(sqlite3 /var/www/db/iptables.db "select id from filter where protocol='GEOIP' and countries='AQ'")" ] && /usr/bin/tlania-helper fwconfig --none_country=AQ >/dev/null 2>&1
    local pk; pk=$(sqlite3 /var/www/db/acl.db "select id from acl_user where name='guitest_pk' and description='GUITEST'")
    [ -n "$pk" ] && { sqlite3 /var/www/db/iptables.db "DELETE FROM portknock_user_auth WHERE id_user=$pk"; sqlite3 /var/www/db/acl.db "DELETE FROM acl_user WHERE id=$pk"; }
    for i in $(sqlite3 /var/www/db/address_book.db "select id from contact where name like 'GUITEST%'"); do rm -f /var/www/address_book_images/$i.* /var/www/address_book_images/${i}_Thumbnail.*; done
    sqlite3 /var/www/db/address_book.db "DELETE FROM contact WHERE name LIKE 'GUITEST%'"
    sqlite3 /var/www/db/calendar.db "DELETE FROM events WHERE subject LIKE 'GUITEST%'"
    sqlite3 /var/www/db/email.db "DELETE FROM messages_vacations WHERE account='guitest@guitest.invalid'"
    # e-mail account and domain go through the module (Cyrus and Postfix)
    local did; did=$(sqlite3 /var/www/db/email.db "select id from domain where domain_name='guitest.invalid'")
    if [ -n "$did" ]; then
        local t
        if [ -n "$(sqlite3 /var/www/db/email.db "select username from accountuser where username='guitest@guitest.invalid'")" ]; then
            curl -sk -b $jar -c $jar -o $W/cl "$(U email_accounts "action=view&username=guitest%40guitest.invalid")"
            t=$(grep -aoE "name=['\"]email_csrf['\"][^>]*value=['\"][a-f0-9]+" $W/cl | grep -oE '[a-f0-9]{32,}' | head -1)
            curl -sk -b $jar -c $jar -o /dev/null "$(U email_accounts)" -d delete=Delete -d email_csrf=$t -d username=guitest@guitest.invalid -d domain=$did -d id_domain=$did
        fi
        curl -sk -b $jar -c $jar -o $W/cl "$(U email_domains "action=view&id=$did")"
        t=$(grep -aoE "name=['\"]email_csrf['\"][^>]*value=['\"][a-f0-9]+" $W/cl | grep -oE '[a-f0-9]{32,}' | head -1)
        curl -sk -b $jar -c $jar -o /dev/null "$(U email_domains)" -d delete=Delete -d email_csrf=$t -d id=$did
    fi
}
restore_snapshot() {
    local f s st en changed=0
    for f in /etc/postfix/master.cf /etc/postfix/network_table /etc/mail/spamassassin/local.cf /etc/geoip_key.conf; do
        s="$SNAP/$(echo $f | tr / _)"
        if [ -e "$s.absent" ]; then [ -e "$f" ] && { rm -f "$f"; changed=1; }
        elif ! cmp -s "$s" "$f"; then cp -p "$s" "$f"; changed=1; fi
    done
    sqlite3 /var/www/db/control_panel_design.db "DELETE FROM area; DELETE FROM item_box;"
    sqlite3 /var/www/db/control_panel_design.db < $SNAP/cp.sql
    sqlite3 /var/www/db/email.db "DELETE FROM email_relay;"; sqlite3 /var/www/db/email.db < $SNAP/email_relay.sql
    [ -s $SNAP/meet.sql ] && { sqlite3 /var/www/db/meet.db "DELETE FROM emailconfig;"; sqlite3 /var/www/db/meet.db < $SNAP/meet.sql; }
    while IFS='|' read -r k v; do sqlite3 /var/www/db/settings.db "UPDATE settings SET value='$v' WHERE key='$k'"; done < $SNAP/settings.txt
    while read -r s st en; do
        [ "$en" = enabled ] && systemctl -q enable $s 2>/dev/null; [ "$en" = disabled ] && systemctl -q disable $s 2>/dev/null
        if [ "$st" = active ]; then systemctl -q is-active $s || systemctl start $s; else systemctl -q is-active $s && systemctl stop $s; fi
    done < $SNAP/services.txt
    systemctl -q is-active postfix && [ $changed = 1 ] && systemctl reload postfix
}
finish() { trap - EXIT; clean_markers; restore_snapshot; ui_lang_restore; rm -rf "$W"; echo "RESUMEN: PASS=$PASS FAIL=$FAIL"; [ "$FAIL" -eq 0 ]; exit $?; }

# ---------------------------------------------------------------- setup
clean_markers
trap finish EXIT
# The message checks expect the English texts: English UI while the suite runs,
# the original language (Spanish on a real server) restored at exit
UI_LANG0=$(sqlite3 /var/www/db/settings.db "select value from settings where key='language'" 2>/dev/null)
ui_lang_restore() { [ -n "$UI_LANG0" ] && sqlite3 /var/www/db/settings.db "update settings set value='$UI_LANG0' where key='language'"; }
[ -n "$UI_LANG0" ] && sqlite3 /var/www/db/settings.db "update settings set value='en' where key='language'"
for s in cyrus-imapd postfix; do systemctl -q is-active $s || systemctl start $s; done
D0=$(date +%F)
for i in 1 2 3 4 5 6; do
 case $i in 1) disp=ANSWERED; src=1001; dst=1002; ch="PJSIP/1001-0000000$i"; dch="PJSIP/1002-0000001$i"; bs=65;;
            2) disp="NO ANSWER"; src=1003; dst=1001; ch="PJSIP/1003-0000000$i"; dch="PJSIP/1001-0000001$i"; bs=0;;
            3) disp=BUSY; src=1001; dst=1003; ch="PJSIP/1001-0000000$i"; dch="PJSIP/1003-0000001$i"; bs=0;;
            4) disp=ANSWERED; src=1001; dst=0051998877; ch="PJSIP/1001-0000000$i"; dch="PJSIP/GUITESTtrunk-0000001$i"; bs=125;;
            5) disp=ANSWERED; src=5551234; dst=1002; ch="PJSIP/GUITESTtrunk-0000000$i"; dch="PJSIP/1002-0000001$i"; bs=30;;
            6) disp=FAILED; src=1002; dst=0051998877; ch="PJSIP/1002-0000000$i"; dch=""; bs=0;;
 esac
 my -e "INSERT INTO asteriskcdrdb.cdr (calldate,clid,src,dst,dcontext,channel,dstchannel,lastapp,lastdata,duration,billsec,disposition,amaflags,accountcode,uniqueid,userfield,did,recordingfile,cnum,cnam,outbound_cnum,outbound_cnam,dst_cnam,linkedid,peeraccount,sequence) VALUES ('$D0 10:0$i:00','\"GUITEST\" <$src>','$src','$dst','from-internal','$ch','$dch','Dial','PJSIP/x',$((bs+5)),$bs,'$disp',3,'GUITEST','GUITEST.$i','','','','$src','GUITEST','','','','GUITEST.$i','',$i);
 INSERT INTO asteriskcdrdb.cel (eventtype,eventtime,cid_name,cid_num,cid_ani,cid_rdnis,cid_dnid,exten,context,channame,appname,appdata,amaflags,accountcode,uniqueid,linkedid,peer,userdeftype,eventextra,userfield) VALUES ('CHAN_START','$D0 10:0$i:00','GUITEST','$src','$src','','$dst','$dst','from-internal','$ch','','',3,'GUITEST','GUITEST.$i','GUITEST.$i','','','','');"
done
my -e "INSERT INTO asterisk.trunks (trunkid,name,tech,channelid,disabled) VALUES (9901,'GUITEST','pjsip','GUITESTtrunk','on')"
for e in 1001 1002 1003; do my -e "INSERT INTO asterisk.devices (id,tech,dial,devicetype,user,description,emergency_cid) VALUES ('$e','pjsip','PJSIP/$e','fixed','$e','GUITEST $e','')"; done

section "reports: cdrreport"
DS=$(date '+%d %b %Y')
F="date_start=$(date '+%d+%b+%Y')&date_end=$(date '+%d+%b+%Y')&field_name=accountcode&field_pattern=GUITEST&status=ALL&limit=100000"
req cdr_list 200 "$(U cdrreport)"
req cdr_filter 200 "$(U cdrreport "$F")"; expect cdr_filter_rows test $(grep -o 'GUITEST\.[0-9]' $W/out | sort -u | wc -l) -ge 6
req cdr_filter_status 200 "$(U cdrreport "${F/status=ALL/status=BUSY}")"; expect cdr_status_rows sh -c "grep -q 'GUITEST.3' $W/out && ! grep -q 'GUITEST.1' $W/out"
req cdr_timesecs 200 "$(U cdrreport "$F&timeInSecs=on")"
req cdr_cel 200 "$(U cdrreport "rawmode=yes&uniqueid=GUITEST.1")"; expect cdr_cel_row has CHAN_START
req cdr_loading 200 "$(U cdrreport "rawmode=yes&loading=yes")"
echo 'NOTE: cdrreport CSV/PDF/XLS exports are generated in the browser (DataTables buttons)'
req cdr_page 200 "$(U cdrreport)"; tok=$(grep -oE "CSRF_TOKEN *= *['\"][a-f0-9]+" $W/out | grep -oE '[a-f0-9]{32,}'); echo "tok=${tok:0:8}"
DS=$(date '+%d %b %Y')
req cdr_del_badtok 200 $base/index.php --data-urlencode rawmode=yes --data-urlencode delete=delete --data-urlencode "date_start=$DS" --data-urlencode "date_end=$DS" --data-urlencode UIDsList=GUITEST.6 --data-urlencode cdrreport_csrf=bad; cat $W/out; echo
req cdr_del 200 $base/index.php --data-urlencode rawmode=yes --data-urlencode delete=delete --data-urlencode "date_start=$DS" --data-urlencode "date_end=$DS" --data-urlencode UIDsList=GUITEST.6 --data-urlencode cdrreport_csrf=$tok; cat $W/out|head -c 300; echo
expect cdr_del_persist test "$(my -e "select count(*) from asteriskcdrdb.cdr where uniqueid='GUITEST.6'")" = 0

section "reports: other"
T=$(date '+%d+%b+%Y'); TD=$(date +%F)
req chusage 200 "$(U channelusage)"; expect chusage_json has 'var hours = \['
req alog 200 "$(U asterisk_log)"; req alog_filter 200 "$(U asterisk_log "filter=$TD&show=Show")"
req alog_search 200 "$(U asterisk_log)" --data-urlencode filter=$TD --data-urlencode busqueda=Asterisk --data-urlencode searchnext=Search --data-urlencode offset=0
req alog_next 200 "$(U asterisk_log "filter=$TD&offset=0&nav=next&start=1")"
req alog_end 200 "$(U asterisk_log "filter=$TD&offset=0&nav=end&start=1")"
req alog_bypage 200 "$(U asterisk_log)" -d filter=$TD -d nav=bypage -d page=2
req graph 200 "$(U graphic_report)"
for c in Extension Queue Trunk; do req graph_show_$c 200 "$(U graphic_report)" -d classify_by=$c -d call_to=1001 -d trunks= -d show=Show -d "date_from=$(date '+%d %b %Y')" -d "date_to=$(date '+%d %b %Y')"; done
sed -n '/tlania_framework_webCommon/,$p' $W/out | grep -oE '<select name="(classify_by|trunks)"[^§]{0,400}' | head -3 
req sum 200 "$(U summary_by_extension)"
req sum_show 200 "$(U summary_by_extension "option_fil=Ext&value_fil=100&date_from=$T&date_to=$T&show=Show")"; expect sum_has_1001 has 1001
for o in 1 2 3 4 5 6; do req sum_order$o 200 "$(U summary_by_extension "option_fil=Ext&value_fil=&date_from=$T&date_to=$T&order_by=$o&order_type=asc")"; done
req sum_user 200 "$(U summary_by_extension "option_fil=User&value_fil=GUI&date_from=$T&date_to=$T&show=Show")"
req missed 200 "$(U missed_calls)"; 
for f in "" src dst; do req missed_f$f 200 "$(U missed_calls "filter_field=$f&filter_value=100&date_start=$T+00%3A00&date_end=$T+23%3A59&show=Show")"; done
for e in csv spreadsheet; do req missed_$e 200 "$(U missed_calls "filter_field=&filter_value=&date_start=$T+00%3A00&date_end=$T+23%3A59&export$e=yes&rawmode=yes")"; file -b $W/out | cut -c1-60; done
req missed_csv2 200 "$(U missed_calls "filter_field=&filter_value=&date_start=$T+00%3A00&date_end=$T+23%3A59&exportcsv=yes&rawmode=yes")"; expect missed_csv_has_1003 has 1003
# PDF export: the framework vendors TCPDF 6.11.4 in libs/tcpdf (paloSantoGrid::fetchGridPDF)
req missed_pdf 200 "$(U missed_calls "filter_field=&filter_value=&date_start=$T+00%3A00&date_end=$T+23%3A59&exportpdf=yes&rawmode=yes")"; expect missed_pdf_is_pdf has '^%PDF-1'
req br_pdf 200 "$(U billing_rates "exportpdf=yes&rawmode=yes")"; expect br_pdf_is_pdf has '^%PDF-1'
req sum_top10 200 "$(U summary_by_extension "action=graph&rawmode=yes&ext=1001&dini=$(date +%F)+00%3A00%3A00&dfin=$(date +%F)+23%3A59%3A59")"; expect sum_top10_data has "Top 10"

section "reports: billing"
T=$(date '+%d %b %Y'); TR='PJSIP/GUITESTtrunk'; B64=$(printf %s "$TR" | base64)
tokof() { grep -aoE "name=['\"]$1['\"] value=['\"][a-f0-9]+" $W/out | grep -oE '[a-f0-9]{32,}' | head -1; }
req bs 200 "$(U billing_setup)"; expect bs_trunk_listed has GUITESTtrunk; tk=$(tokof billing_setup_csrf); echo tk=${tk:0:6}
req bs_edit 200 "$(U billing_setup)" -d edit_default=Edit; fields 20 | grep -E 'save|cancel|rate'
dr=$(sqlite3 /var/www/db/settings.db "select value from settings where key='default_rate'"); dro=$(sqlite3 /var/www/db/settings.db "select value from settings where key='default_rate_offset'"); echo "default=$dr/$dro"
req bs_save_badtok 200 "$(U billing_setup)" -d save_default=Save -d default_rate=0.77 -d default_rate_offset=2 -d billing_setup_csrf=bad
expect bs_badtok_nochange test "$(sqlite3 /var/www/db/settings.db "select value from settings where key='default_rate'")" = "$dr"
req bs_save 200\|302 "$(U billing_setup)" -d save_default=Save -d default_rate=0.77 -d default_rate_offset=2 -d billing_setup_csrf=$tk
expect bs_save_persist test "$(sqlite3 /var/www/db/settings.db "select value from settings where key='default_rate'")" = 0.77
req bs_restore 200\|302 "$(U billing_setup)" -d save_default=Save -d default_rate=$dr -d default_rate_offset=$dro -d billing_setup_csrf=$tk
req bs_save_invalid 200 "$(U billing_setup)" -d save_default=Save -d default_rate=abc -d default_rate_offset=2 -d billing_setup_csrf=$tk; has 'not valid' && echo "  invalid msg ok"
# keep foreign billing trunks selected
args=(); for t in $(sqlite3 /var/www/db/trunk.db "select trunk from trunk_bill" | grep -v GUITEST); do args+=(-d "trunksBills[$(printf %s "$t"|base64)]=on"); done
req bs_trunk_on 200 "$(U billing_setup)" -d submit_bill_trunks=1 -d "trunksBills[$B64]=on" "${args[@]}" -d billing_setup_csrf=$tk
expect bs_trunk_persist test "$(sqlite3 /var/www/db/trunk.db "select count(*) from trunk_bill where trunk='$TR'")" = 1
# rates
req br 200 "$(U billing_rates)"
req br_new 200 "$(U billing_rates)" -d new_rate=1; rt=$(tokof billing_rates_csrf); echo rt=${rt:0:6}
sed -n '/name="Trunk"/,/select>/p' $W/out | head -5
req br_save_new 200 "$(U billing_rates)" -d submit_save_rate=Save -d billing_rates_csrf=$rt -d Prefix=0051 -d Name=GUITEST_rate -d Rate=0.10 -d Rate_offset=0.5 -d Hidden_Digits=0 --data-urlencode "Trunk=$TR"
id=$(sqlite3 /var/www/db/rate.db "select id from rate where name='GUITEST_rate' and estado='activo'"); expect br_new_persist test -n "$id"; echo id=$id
req br_dup 200 "$(U billing_rates)" -d submit_save_rate=Save -d billing_rates_csrf=$rt -d Prefix=0051 -d Name=GUITEST_rate2 -d Rate=0.10 -d Rate_offset=0.5 -d Hidden_Digits=0 --data-urlencode "Trunk=$TR"; grep -aoE 'mb_message[^<]{0,0}|class="[^"]*alert[^"]*"[^<]*<[^<]*' $W/out | head -2
req br_view 200 "$(U billing_rates "action=view&id=$id")"; expect br_view_has has GUITEST_rate
req br_edit_form 200 "$(U billing_rates "id=$id&namerate=GUITEST_rate")" -d edit=Edit -d billing_rates_csrf=$rt; fields 30 | grep -E 'submit|Rate'
req br_save_edit 200 "$(U billing_rates "id=$id&namerate=GUITEST_rate")" -d submit_apply_changes=Apply -d billing_rates_csrf=$rt -d Name=GUITEST_rate -d Rate=0.20 -d Rate_offset=0.5 -d Hidden_Digits=1 --data-urlencode "Trunk=$TR"
sqlite3 /var/www/db/rate.db "select id,name,prefix,rate,estado,hided_digits,idParent from rate where name like 'GUITEST%'"
expect br_edit_persist test "$(sqlite3 /var/www/db/rate.db "select rate from rate where name='GUITEST_rate' and estado='activo'")" = 0.2
printf '"Prefix","Name","Rate","Rate Offset","Hidden Digits","Trunk"\n"0053","GUITEST_ok","0.3","0","0","%s"\n"x","GUITEST_bad","a","0","0","%s"\n' "$TR" "$TR" > $W/rates_bad.csv
req br_import_bad 200 "$(U billing_rates)" -F submit_import_changes=Save -F billing_rates_csrf=$rt -F "importcsv=@$W/rates_bad.csv;type=text/csv"; expect br_import_bad_msg has 'Error on line'
expect br_import_reject test "$(sqlite3 /var/www/db/rate.db "select count(*) from rate where name like 'GUITEST_ok' or name like 'GUITEST_bad'")" = 0
printf '"Prefix","Name","Rate","Rate Offset","Hidden Digits","Trunk"\n"0052","GUITEST_imp","0.3","0","0","%s"\n' "$TR" > $W/rates.csv
req br_import 200 "$(U billing_rates)" -F submit_import_changes=Save -F billing_rates_csrf=$rt -F "importcsv=@$W/rates.csv;type=text/csv"
expect br_import_persist test "$(sqlite3 /var/www/db/rate.db "select count(*) from rate where name='GUITEST_imp' and estado='activo'")" = 1
req br_csv 200 "$(U billing_rates "exportcsv=yes&rawmode=yes")"; expect br_csv_has has GUITEST_imp; head -3 $W/out
req br_next 200 "$(U billing_rates "nav=next&start=1")"
# report
# a rate applies only to calls placed after its creation date; the fixture CDRs
# are dated $D0 10:0x, so backdate the test rates to the start of the day
# (otherwise the result depends on the time of day the test runs)
sqlite3 /var/www/db/rate.db "UPDATE rate SET fecha_creacion='$D0 00:00:00' WHERE name LIKE 'GUITEST%' AND estado='activo'"
req brep 200 "$(U billing_report)"
req brep_f 200 "$(U billing_report)" --data-urlencode "date_start=$T" --data-urlencode "date_end=$T" -d filter_field=dst -d filter_value=0051 -d show=Show; expect brep_has has '005199887\*'
grep -aoE '0051998877.{0,400}' $W/out | sed 's/<[^>]*>/ /g' | tr -s ' ' | head -2
req brep_dur 200 "$(U billing_report)" --data-urlencode "date_start=$T" --data-urlencode "date_end=$T" -d filter_field=duration -d horas=0 -d minutos=1 -d segundos=0 -d show=Show
for e in csv spreadsheet; do req brep_$e 200 "$(U billing_report)&date_start=$(date '+%d+%b+%Y')&date_end=$(date '+%d+%b+%Y')&export$e=yes&rawmode=yes"; file -b $W/out|cut -c1-40; done
req dd 200 "$(U dest_distribution)"
for c in minutes num_calls charge; do req dd_$c 200 "$(U dest_distribution)" --data-urlencode "date_start=$T" --data-urlencode "date_end=$T" -d criteria=$c -d filter=Filter; done
links dest_distribution | grep -v address_book; grep -aoE '<img[^>]*>' $W/out | grep -v images/ | head -3
req br_view2 200 "$(U billing_rates "action=view&id=$id")"; rt2=$(tokof billing_rates_csrf); [ -n "$rt2" ] && rt=$rt2
for rid in $(sqlite3 /var/www/db/rate.db "select id from rate where name like 'GUITEST%'"); do
  req br_delete_$rid 200 "$(U billing_rates "id=$rid")" -d delete=Delete -d id=$rid -d billing_rates_csrf=$rt; done
expect br_delete_persist test "$(sqlite3 /var/www/db/rate.db "select count(*) from rate where name like 'GUITEST%' and estado='activo'")" = 0
req bs_trunk_off 200 "$(U billing_setup)" -d submit_bill_trunks=1 "${args[@]}" -d billing_setup_csrf=$tk
expect bs_trunk_off_persist test "$(sqlite3 /var/www/db/trunk.db "select count(*) from trunk_bill where trunk='$TR'")" = 0

section "security: firewall rules"
DB=/var/www/db/iptables.db; IP=192.0.2.77
jsonok() { python3 -c "import json,sys; d=json.load(open('$W/out')); sys.exit(0 if $1 else 1)"; }
req rules 200 "$(U sec_rules)"
# session CSRF token of the sec_* modules, as the page publishes it to its JS (var sec_csrf)
ST=$(grep -aoE 'var sec_csrf = "[a-f0-9]{64}"' $W/out | grep -oE '[a-f0-9]{64}'); expect sec_csrf_token test -n "$ST"; echo st=${ST:0:6}
SH=(-H "X-CSRF-Token: $ST")
req rules_get 200 "$(U sec_rules "action=getRules&rawmode=yes")"; expect rules_get_json jsonok "len(d['message'])>=20"
req rules_geo 200 "$(U sec_rules "action=getRulesGEOIP&rawmode=yes")"; expect rules_geo_json jsonok "'message' in d"
req rules_ports_tcp 200 "$(U sec_rules "action=getPorts&protocol=TCP&rawmode=yes")"; expect rules_ports_json jsonok "'ANY' in d['message']"
req rules_ports_udp 200 "$(U sec_rules "action=getPorts&protocol=UDP&rawmode=yes")"
req rules_new 200 "$(U sec_rules "new=1&rawmode=yes")"; fields 40 | grep -oE 'name="[^"]+"' | sort -u | paste -sd' '
req rules_isexec 200 $base/index.php -d menu=sec_rules -d action=isexecute -d rawmode=yes; cat $W/out; echo
req rules_save_notoken 403 $base/index.php -d menu=sec_rules -d rawmode=yes -d save=1 -d id_traffic=INPUT -d interface_in=ANY -d ip_source=$IP -d mask_source=32 -d id_protocol=TCP -d port_in=ANY -d port_out=ANY -d target=ACCEPT
expect rules_notoken_refused jsonok "d['status']=='error' and 'token' in d['message']"
expect rules_notoken_nopersist test -z "$(sqlite3 $DB "select id from filter where ip_source='$IP/32'")"
req rules_save_badtoken 403 $base/index.php -d menu=sec_rules -d rawmode=yes -d save=1 -d id_traffic=INPUT -d interface_in=ANY -d ip_source=$IP -d mask_source=32 -d id_protocol=TCP -d target=ACCEPT -d sec_csrf=bad
expect rules_badtoken_nopersist test -z "$(sqlite3 $DB "select id from filter where ip_source='$IP/32'")"
req rules_save_bad 200 $base/index.php "${SH[@]}" -d menu=sec_rules -d rawmode=yes -d save=1 -d id_traffic=INPUT -d interface_in=ANY -d ip_source=999.1.1.1 -d mask_source=32 -d id_protocol=ALL -d target=ACCEPT; cat $W/out; echo
expect rules_bad_rejected jsonok "d['status']=='error'"
req rules_save 200 $base/index.php "${SH[@]}" -d menu=sec_rules -d rawmode=yes -d save=1 -d id_traffic=INPUT -d interface_in=ANY -d interface_out= -d ip_source=$IP -d mask_source=32 -d ip_destin=0.0.0.0 -d mask_destin=0 -d id_protocol=TCP -d port_in=ANY -d port_out=ANY -d target=ACCEPT -d orden=; cat $W/out; echo
id=$(sqlite3 $DB "select id from filter where ip_source='$IP/32'"); expect rules_save_persist test -n "$id"; echo id=$id
req rules_edit 200 "$(U sec_rules "action=edit&rawmode=yes&id=$id")"; expect rules_edit_form has "$IP"
req rules_update 200 $base/index.php "${SH[@]}" -d menu=sec_rules -d rawmode=yes -d save=1 -d id=$id -d id_traffic=INPUT -d interface_in=ANY -d ip_source=$IP -d mask_source=32 -d ip_destin=0.0.0.0 -d mask_destin=0 -d id_protocol=UDP -d port_in=ANY -d port_out=ANY -d target=DROP -d orden=$(sqlite3 $DB "select rule_order from filter where id=$id"); cat $W/out; echo
expect rules_update_persist test "$(sqlite3 $DB "select protocol||target from filter where id=$id")" = UDPDROP
req rules_deact_get 403 "$(U sec_rules "action=Desactivate&rawmode=yes&id=$id")"; expect rules_deact_get_nochange test "$(sqlite3 $DB "select activated from filter where id=$id")" = 1
req rules_deact 200 $base/index.php "${SH[@]}" -d menu=sec_rules -d action=Desactivate -d rawmode=yes -d id=$id; expect rules_deact_persist test "$(sqlite3 $DB "select activated from filter where id=$id")" = 0
req rules_act 200 $base/index.php "${SH[@]}" -d menu=sec_rules -d action=Activate -d rawmode=yes -d id=$id; expect rules_act_persist test "$(sqlite3 $DB "select activated from filter where id=$id")" = 1
last=$(sqlite3 $DB "select rule_order from filter where id=$id"); prev=$((last-1)); other=$(sqlite3 $DB "select id from filter where rule_order=$prev")
req rules_sort 200 $base/index.php "${SH[@]}" -d menu=sec_rules -d action=sort -d rawmode=yes --data-urlencode "json=[{\"oldPosition\":$((last-1)),\"newPosition\":$((prev-1))},{\"oldPosition\":$((prev-1)),\"newPosition\":$((last-1))}]"; expect rules_sort_ok has '"ok"'
expect rules_sort_persist test "$(sqlite3 $DB "select rule_order from filter where id=$id")/$(sqlite3 $DB "select rule_order from filter where id=$other")" = "$prev/$last"
# put them back
req rules_sort_back 200 $base/index.php "${SH[@]}" -d menu=sec_rules -d action=sort -d rawmode=yes --data-urlencode "json=[{\"oldPosition\":$((prev-1)),\"newPosition\":$((last-1))},{\"oldPosition\":$((last-1)),\"newPosition\":$((prev-1))}]"
req rules_del_notoken 403 $base/index.php -d menu=sec_rules -d action=deleterules -d rawmode=yes -d rules=$id; expect rules_del_notoken_kept test -n "$(sqlite3 $DB "select id from filter where id=$id")"
req rules_del 200 $base/index.php "${SH[@]}" -d menu=sec_rules -d action=deleterules -d rawmode=yes -d rules=$id; cat $W/out; echo
expect rules_del_persist test -z "$(sqlite3 $DB "select id from filter where ip_source='$IP/32'")"

section "security: firewall on/off"
if [ "$FW_WAS_ACTIVE" = 0 ]; then
req fw_activate_notoken 403 $base/index.php -d menu=sec_rules -d activatefirewall=1 -d rawmode=yes
expect fw_notoken_inactive test "$(sqlite3 /var/www/db/iptables.db 'select first_time from tmp_execute')" = 1
req fw_activate 200 $base/index.php "${SH[@]}" -d menu=sec_rules -d activatefirewall=1 -d rawmode=yes; cat $W/out; echo
expect fw_nft_loaded sh -c 'nft list tables | grep -q "inet tlania"'
req fw_isexec 200 $base/index.php -d menu=sec_rules -d action=isexecute -d rawmode=yes; cat $W/out; echo
req fw_page_after 200 "$(U sec_rules)"
req fw_deactivate 200 $base/index.php "${SH[@]}" -d menu=sec_rules -d desactivatefirewall=1 -d rawmode=yes; cat $W/out; echo
expect fw_nft_flushed sh -c '! nft list chain inet tlania tlania_input >/dev/null 2>&1 || [ $(nft list chain inet tlania tlania_input | grep -c reject) = 0 ]'
else echo "SKIP: firewall active before the run, activate/deactivate cycle not exercised"; fi

section "security: ports"
DB=/var/www/db/iptables.db
sqlite3 $DB "delete from port where name like 'GUITEST%'"
req ports_filter 200 "$(U sec_ports "filter_type=name&filter_txt=HTTP&show=Show")"; expect ports_filter_has has HTTP
req ports_filter_proto 200 "$(U sec_ports "filter_type=protocol&filter_txt=UDP&show=Show")"
req ports_next 200 "$(U sec_ports "filter_type=&filter_txt=&nav=next&start=1")"
req ports_save_notoken 403 "$(U sec_ports)" -d save=Save -d mode=new -d name=GUITESTp -d protocol=TCP -d port=40001 -d port2=; expect ports_notoken_msg has 'security token'
expect ports_notoken_nopersist test -z "$(sqlite3 $DB "select id from port where name='GUITESTp'")"
req ports_save_bad 200 "$(U sec_ports)" -d sec_csrf=$ST -d save=Save -d mode=new -d name=GUITESTp -d protocol=TCP -d port=99999 -d port2=; expect ports_bad_nopersist test -z "$(sqlite3 $DB "select id from port where name='GUITESTp'")"
req ports_save 200\|302 "$(U sec_ports)" -d sec_csrf=$ST -d save=Save -d mode=new -d name=GUITESTp -d protocol=TCP -d port=40001 -d port2=40002 -d comment=GUITEST
id=$(sqlite3 $DB "select id from port where name='GUITESTp'"); expect ports_save_persist test -n "$id"; sqlite3 $DB "select * from port where id=$id"
req ports_view 200 "$(U sec_ports "action=view&id=$id")"; expect ports_view_has has 40001
req ports_edit_form 200 "$(U sec_ports)" -d edit=Edit -d mode=view -d idtemp=$id
req ports_update 200\|302 "$(U sec_ports)" -d sec_csrf=$ST -d save=Save -d mode=edit -d idtemp=$id -d name=GUITESTp -d protocol=UDP -d port=40003 -d port2= -d comment=GUITEST2
sqlite3 $DB "select * from port where id=$id"; expect ports_update_persist test "$(sqlite3 $DB "select protocol||details from port where id=$id")" = UDP40003
req ports_save_icmp 200\|302 "$(U sec_ports)" -d sec_csrf=$ST -d save=Save -d mode=new -d name=GUITESTi -d protocol=ICMP -d type=8 -d code=0 -d comment=GUITEST
req ports_save_ip 200\|302 "$(U sec_ports)" -d sec_csrf=$ST -d save=Save -d mode=new -d name=GUITESTn -d protocol=IP -d protocol_number=47 -d comment=GUITEST
sqlite3 $DB "select * from port where name like 'GUITEST%'"
ids=$(sqlite3 $DB "select id from port where name like 'GUITEST%'"); args=(); for i in $ids; do args+=(-d "$i=on"); done
req ports_delete 200\|302 "$(U sec_ports)" -d sec_csrf=$ST -d delete=Delete "${args[@]}"
expect ports_delete_persist test -z "$(sqlite3 $DB "select id from port where name like 'GUITEST%'")"

section "security: whitelist + port knocking"
DB=/var/www/db/iptables.db; ACL=/var/www/db/acl.db; WIP=192.0.2.88
# whitelist
req wl_new 200 "$(U sec_whitelist)" -d new=1
req wl_save_notoken 403 "$(U sec_whitelist)" -d save=Save -d mode=new -d ip_address=$WIP -d note=GUITEST; expect wl_notoken_nopersist test -z "$(sqlite3 $DB "select * from whitelist where note='GUITEST'")"
req wl_save_bad 200 "$(U sec_whitelist)" -d sec_csrf=$ST -d save=Save -d mode=new -d 'ip_address=1.2.3.4;id' -d note=GUITEST; expect wl_bad_nopersist test -z "$(sqlite3 $DB "select * from whitelist where note='GUITEST'")"
req wl_save 200\|302 "$(U sec_whitelist)" -d sec_csrf=$ST -d save=Save -d mode=new -d ip_address=$WIP -d note=GUITEST
expect wl_save_persist test "$(sqlite3 $DB "select count(*) from whitelist where note='GUITEST' and ip_address='$WIP'")" = 1
req wl_list 200 "$(U sec_whitelist)"; expect wl_list_has has $WIP
req wl_delete 200\|302 "$(U sec_whitelist)" -d sec_csrf=$ST -d delete=Delete -d "ips[]=$WIP"
expect wl_delete_persist test "$(sqlite3 $DB "select count(*) from whitelist where note='GUITEST'")" = 0
# portknock interfaces
# eth0 only: protecting a real interface of a live server would gate its traffic
# behind port knocking during the test (a server without eth0 skips this part)
ETH=eth0; was=$(sqlite3 $DB "select udp_port from portknock_eth where eth_in='$ETH'")
if ! ip link show "$ETH" >/dev/null 2>&1; then echo "SKIP: no $ETH interface, port knocking interface test not exercised"
elif [ -z "$was" ]; then
req pkif_form 200 "$(U sec_portknock_if "action=setport&eth_in=$ETH")"; expect pkif_form_has has 'name="port"'
req pkif_save_notoken 403 "$(U sec_portknock_if "action=setport")" -d save=Save -d eth_in=$ETH -d port=40123; expect pkif_notoken_nopersist test -z "$(sqlite3 $DB "select * from portknock_eth where eth_in='$ETH'")"
req pkif_save_bad 200 "$(U sec_portknock_if "action=setport")" -d sec_csrf=$ST -d save=Save -d eth_in=$ETH -d port=70000; expect pkif_bad_nopersist test -z "$(sqlite3 $DB "select * from portknock_eth where eth_in='$ETH'")"
req pkif_save 200\|302 "$(U sec_portknock_if "action=setport")" -d sec_csrf=$ST -d save=Save -d eth_in=$ETH -d port=40123
expect pkif_save_persist test "$(sqlite3 $DB "select udp_port from portknock_eth where eth_in='$ETH'")" = 40123
req pkif_list 200 "$(U sec_portknock_if)"; expect pkif_list_has has 40123
req pkif_auths 200 "$(U sec_portknock_if "action=viewauths&eth_in=$ETH")"
req pkif_unprotect 200\|302 "$(U sec_portknock_if)" -d sec_csrf=$ST -d unprotect=1 -d eth_in=$ETH
expect pkif_unprotect_persist test -z "$(sqlite3 $DB "select * from portknock_eth where eth_in='$ETH'")"
else echo "SKIP: $ETH already protected (foreign config)"; fi
# portknock users: GUITEST ACL user
[ -z "$(sqlite3 $ACL "select id from acl_user where name='guitest_pk' and description<>'GUITEST'")" ] || { echo FATAL foreign guitest_pk; exit 2; }
sqlite3 $ACL "delete from acl_user where name='guitest_pk'; insert into acl_user (name,description,md5_password,extension) values ('guitest_pk','GUITEST','x','')"
uid=$(sqlite3 $ACL "select id from acl_user where name='guitest_pk'")
req pku_form 200 "$(U sec_portknock_users "action=new&id_user=$uid")"; expect pku_form_user has guitest_pk
req pku_apply 200\|302 "$(U sec_portknock_users "action=new")" -d sec_csrf=$ST -d id_user=$uid -d apply=1 -d 'auth_port[1]=on' -d 'auth_port[3]=on'
expect pku_apply_persist test "$(sqlite3 $DB "select count(*) from portknock_user_auth where id_user=$uid")" = 2
req pku_list 200 "$(U sec_portknock_users)"; expect pku_list_has has guitest_pk
req pku_edit 200 "$(U sec_portknock_users "action=edit&id_user=$uid")"
req pku_apply2 200\|302 "$(U sec_portknock_users "action=edit")" -d sec_csrf=$ST -d id_user=$uid -d apply=1 -d 'auth_port[1]=on'
expect pku_apply2_persist test "$(sqlite3 $DB "select count(*) from portknock_user_auth where id_user=$uid")" = 1
req pku_revoke_notoken 403 "$(U sec_portknock_users)" -d delete=1 -d id_user=$uid; expect pku_revoke_notoken_kept test "$(sqlite3 $DB "select count(*) from portknock_user_auth where id_user=$uid")" = 1
req pku_revoke 200\|302 "$(U sec_portknock_users)" -d sec_csrf=$ST -d delete=1 -d id_user=$uid
expect pku_revoke_persist test "$(sqlite3 $DB "select count(*) from portknock_user_auth where id_user=$uid")" = 0
sqlite3 $ACL "delete from acl_user where name='guitest_pk'"

section "security: geoip"
req gk 200 "$(U sec_geoip_key)"; orig=$(grep -aoE 'name="key" value="[^"]*"' $W/out | sed 's/.*value="//;s/"$//'); echo "orig=[${orig:0:4}...]"
req gk_bad 200 "$(U sec_geoip_key)" -d sec_csrf=$ST -d save_new=Save --data-urlencode 'key=bad key;rm' ; txt 6 | grep -iE "error|invalid|updated"
req gk_save_notoken 403 "$(U sec_geoip_key)" -d save_new=Save -d key=GUITESTkey0123456789; expect gk_notoken_msg has 'security token'
req gk_save 200 "$(U sec_geoip_key)" -d sec_csrf=$ST -d save_new=Save -d key=GUITESTkey0123456789; expect gk_save_msg has updated
req gk_reload 200 "$(U sec_geoip_key)"; expect gk_persist has 'value="GUITESTkey0123456789"'
[ -n "$orig" ] && req gk_restore 200 "$(U sec_geoip_key)" -d sec_csrf=$ST -d save_new=Save --data-urlencode "key=$orig"
[ -n "$orig" ] && expect gk_restored test "$(/usr/bin/tlania-helper manage_geoip_key get 2>/dev/null)" = "$orig"   # an empty key is restored from the snapshot
req gm 200 "$(U sec_geoip_map)"
for a in f2b homecountry pass blocked getattacks; do req gm_$a 200 "$(U sec_geoip_map "rawmode=yes&$a=1")"; head -c 120 $W/out; echo; done
req gm_block_get 403 "$(U sec_geoip_map "rawmode=yes&block=AQ")"; expect gm_block_get_nopersist test -z "$(sqlite3 /var/www/db/iptables.db "select id from filter where protocol='GEOIP' and countries='AQ'")"
req gm_block_notoken 403 $base/index.php -d menu=sec_geoip_map -d rawmode=yes -d block=AQ; expect gm_block_notoken_nopersist test -z "$(sqlite3 /var/www/db/iptables.db "select id from filter where protocol='GEOIP' and countries='AQ'")"
req gm_block 200 $base/index.php "${SH[@]}" -d menu=sec_geoip_map -d rawmode=yes -d block=AQ; cat $W/out; echo
expect gm_block_persist test "$(sqlite3 /var/www/db/iptables.db "select target from filter where protocol='GEOIP' and countries='AQ'")" = DROP
req gm_unblock 200 $base/index.php "${SH[@]}" -d menu=sec_geoip_map -d rawmode=yes -d unblock=AQ; cat $W/out; echo
expect gm_unblock_persist test "$(sqlite3 /var/www/db/iptables.db "select target from filter where protocol='GEOIP' and countries='AQ'")" = ACCEPT
req gm_none 200 $base/index.php "${SH[@]}" -d menu=sec_geoip_map -d rawmode=yes -d noneblock=AQ; cat $W/out; echo
expect gm_none_persist test -z "$(sqlite3 /var/www/db/iptables.db "select id from filter where protocol='GEOIP' and countries='AQ'")"
req gm_badcc 200 $base/index.php "${SH[@]}" -d menu=sec_geoip_map -d rawmode=yes --data-urlencode 'block=A;Q'; cat $W/out; echo

section "security: fail2ban"
DB=/var/www/db/iptables.db; BIP=10.255.255.77
JID=2
f2bwas=$(systemctl is-active fail2ban); [ "$f2bwas" = active ] || f2bwas=inactive
req fb_start_notoken 403 "$(U sec_fb_admin)" -d start=1; expect fb_start_notoken_msg has 'security token'
req fb_start 200 "$(U sec_fb_admin)" -d sec_csrf=$ST -d start=1; expect fb_start_msg has 'Fail2ban has been activated'
for i in $(seq 1 30); do fail2ban-client ping >/dev/null 2>&1 && break; sleep 1; done
expect fb_running sh -c 'systemctl is-active -q fail2ban'
req fb_list 200 "$(U sec_fb_admin)"; expect fb_list_stop has 'name="stop"'
orig=$(sqlite3 $DB "select maxretry||'|'||bantime||'|'||ignoreip||'|'||enabled from jails where id=$JID"); echo "orig=$orig"
req fb_view 200 "$(U sec_fb_admin "action=view&id=$JID")"
req fb_save_bad 200 "$(U sec_fb_admin)" -d sec_csrf=$ST -d save=Save -d mode=edit -d idtemp=$JID -d maxretry=abc -d bantime=12 --data-urlencode 'ignoreip=127.0.0.1 ::1' -d enabled=on
expect fb_bad_nopersist test "$(sqlite3 $DB "select maxretry from jails where id=$JID")" = "${orig%%|*}"
req fb_save 200 "$(U sec_fb_admin)" -d sec_csrf=$ST -d save=Save -d mode=edit -d idtemp=$JID -d maxretry=7 -d bantime=13 --data-urlencode 'ignoreip=127.0.0.1 ::1 192.0.2.0/24' -d enabled=on
sqlite3 $DB "select * from jails where id=$JID"; expect fb_save_persist test "$(sqlite3 $DB "select maxretry||bantime from jails where id=$JID")" = 713
expect fb_save_conf sh -c "grep -A8 '^\[sshd' /etc/fail2ban/jail.d/tlania.conf | grep -qE 'maxretry *= *7'"
IFS='|' read -r mr bt ig en <<< "$orig"
req fb_restore 200 "$(U sec_fb_admin)" -d sec_csrf=$ST -d save=Save -d mode=edit -d idtemp=$JID -d maxretry=$mr -d bantime=$bt --data-urlencode "ignoreip=$ig" -d enabled=$([ "$en" = 1 ] && echo on || echo off)
expect fb_restored test "$(sqlite3 $DB "select maxretry||'|'||bantime||'|'||ignoreip||'|'||enabled from jails where id=$JID")" = "$orig"
# ban list + unban
fail2ban-client set sshd banip $BIP >/dev/null
req fb_banned 200 "$(U sec_fb_banned)"; expect fb_banned_has has $BIP
rid=$(grep -aB8 "$BIP" $W/out | grep -oE "name='[0-9]+'" | tail -1 | grep -oE '[0-9]+'); echo rid=$rid
req fb_unban 200 "$(U sec_fb_banned)" -d sec_csrf=$ST -d delete=Unban -d "$rid=on"; expect fb_unban_msg has 'Unbanned correctly'
expect fb_unban_persist sh -c "! fail2ban-client status sshd | grep -q $BIP"
if [ "$f2bwas" != active ]; then req fb_stop 200 "$(U sec_fb_admin)" -d sec_csrf=$ST -d stop=1; expect fb_stop_msg has 'deactivated'; sleep 2; expect fb_stopped sh -c '! systemctl is-active -q fail2ban'; fi

section "security: audit, weak keys, advanced, letsencrypt; userlist webmail plugin"
TD=$(date +%F)
req aud 200 "$(U sec_accessaudit)"
req aud_filter 200 "$(U sec_accessaudit "filter=$TD&show=Show")"; expect aud_has_login has admin
req aud_search 200 "$(U sec_accessaudit)" -d filter=$TD -d busqueda=admin -d searchnext=Search -d offset=0
req aud_next 200 "$(U sec_accessaudit "filter=$TD&offset=0&nav=next&start=1")"
req aud_end 200 "$(U sec_accessaudit "filter=$TD&offset=0&nav=end&start=1")"
req aud_bypage 200 "$(U sec_accessaudit)" -d filter=$TD -d nav=bypage -d page=2
req aud_csv 200 "$(U sec_accessaudit "filter=$TD&offset=0&exportcsv=yes&rawmode=yes")"; file -b $W/out | cut -c1-30
req aud_xls 200 "$(U sec_accessaudit "filter=$TD&offset=0&exportspreadsheet=yes&rawmode=yes")"
# weak keys (GUITEST devices 1001)
n=$(my -e "select count(*) from asterisk.sip where id='1001'"); [ "$n" = 0 ] || [ "$(my -e "select count(*) from asterisk.devices where id='1001' and description like 'GUITEST%'")" = 1 ] || { echo FATAL foreign sip 1001; exit 2; }
my -e "DELETE FROM asterisk.sip WHERE id='1001'; INSERT INTO asterisk.sip (id,keyword,data,flags) VALUES ('1001','secret','1001',2)"
req wk 200 "$(U sec_weak_keys)"; expect wk_lists_1001 has 'GUITEST 1001'
req wk_filter 200 "$(U sec_weak_keys "filter_field=id&filter_value=1001&show=Show")"
fields 4 >/dev/null; links sec_weak_keys | grep change | head -2
req wk_csv 200 "$(U sec_weak_keys "filter_field=&filter_value=&exportcsv=yes&rawmode=yes")"; expect wk_csv_has has 1001
req wk_change 200 "$(U sec_weak_keys "action=change&id=1001")"; fields 12 | grep -v hidden
req wk_save_weak 200 "$(U sec_weak_keys)" -d sec_csrf=$ST -d save=Save -d Extension=1001 -d Current_Secret=1001 -d New_Secret=abc -d Confirm_New_Secret=abc; expect wk_weak_rejected test "$(my -e "select data from asterisk.sip where id='1001' and keyword='secret'")" = 1001
req wk_save 200 "$(U sec_weak_keys)" -d sec_csrf=$ST -d save=Save -d Extension=1001 -d Current_Secret=1001 -d New_Secret=GuiTestStr0ngKey9 -d Confirm_New_Secret=GuiTestStr0ngKey9; txt 4
expect wk_save_persist test "$(my -e "select data from asterisk.sip where id='1001' and keyword='secret'")" = GuiTestStr0ngKey9
my -e "DELETE FROM asterisk.sip WHERE id='1001'"
# advanced settings
st=$(sqlite3 /var/www/db/settings.db "select value from settings where key='activatedTlaniaPBX'")
req adv_on_notoken 403 "$(U sec_advanced_settings)" -d action=update_status_ipbx_frontend -d new_status_ipbx_frontend=1 -d rawmode=yes; expect adv_notoken_nochange test "$(sqlite3 /var/www/db/settings.db "select value from settings where key='activatedTlaniaPBX'")" = "$st"
req adv_on 200 "$(U sec_advanced_settings)" "${SH[@]}" -d action=update_status_ipbx_frontend -d new_status_ipbx_frontend=1 -d rawmode=yes; cat $W/out; echo
expect adv_on_persist test "$(sqlite3 /var/www/db/settings.db "select value from settings where key='activatedTlaniaPBX'")" = 1
req adv_restore 200 "$(U sec_advanced_settings)" "${SH[@]}" -d action=update_status_ipbx_frontend -d new_status_ipbx_frontend=${st:-0} -d rawmode=yes
expect adv_restored test "$(sqlite3 /var/www/db/settings.db "select value from settings where key='activatedTlaniaPBX'")" = "${st:-0}"
req adv_sip 200 "$(U sec_advanced_settings)" "${SH[@]}" -d action=update_status_anonymous_sip -d new_status_anonymous_sip=1 -d rawmode=yes; cat $W/out; echo
req adv_pw_mismatch 200 "$(U sec_advanced_settings)" -d sec_csrf=$ST -d update_advanced_security_settings=Save -d status_ipbx_frontend=off -d oldstatus_ipbx_frontend=0 -d ipbx_password=GuiTest.Pw1 -d ipbx_confirm_passwrod=Other.Pw2; txt 6 | head -4
req le 200 "$(U sec_letsencrypt)"
req ul_webmail 200 "$(U userlist "action=view&id=1")"

section "agenda: address book"
ADB=/var/www/db/address_book.db
sqlite3 $ADB "delete from contact where name like 'GUITEST%'"
tok() { grep -aoE "name=['\"]agenda_csrf['\"][^>]*value=['\"][a-f0-9]+|agenda_csrf['\"]? *[:=] *['\"][a-f0-9]{32,}" $W/out | grep -oE '[a-f0-9]{32,}' | head -1; }
req ab_new 200 "$(U address_book)" -d new=1; T=$(tok); echo tok=${T:0:6}
php -r '$i=imagecreatetruecolor(320,240); imagepng($i, $argv[1]);' $W/pic.png
req ab_save_notoken 200 "$(U address_book)" -F save=Save -F type=external -F id= -F address_book_options=new_contact -F name=GUITEST_nt -F last_name=X -F work_phone=5551000 -F address_book_status=isPublic
expect ab_notoken_rejected test -z "$(sqlite3 $ADB "select id from contact where name='GUITEST_nt'")"
req ab_save 200\|302 "$(U address_book)" -F save=Save -F agenda_csrf=$T -F type=external -F id= -F address_book_options=new_contact -F name=GUITEST_ab -F last_name=Contact -F work_phone=5551001 -F cell_phone=5551002 -F email=guitest@example.invalid -F company=GUITEST -F notes=GUITEST -F address_book_status=isPublic -F "picture=@$W/pic.png;type=image/png"
id=$(sqlite3 $ADB "select id from contact where name='GUITEST_ab'"); expect ab_save_persist test -n "$id"; sqlite3 $ADB "select id,name,telefono,cell_phone,status,directory,picture from contact where id=$id"
req ab_list_ext 200 "$(U address_book "select_directory_type=external")"; expect ab_list_has has GUITEST_ab
req ab_filter 200 "$(U address_book "select_directory_type=external&field=name&pattern=GUITEST&report=Show")"; expect ab_filter_has has GUITEST_ab
req ab_filter_int 200 "$(U address_book "select_directory_type=internal&field=name&pattern=GUITEST&report=Show")"
req ab_show 200 "$(U address_book "action=show&type=external&id=$id")"; expect ab_show_has has 5551001
req ab_img 200 "$(U address_book "type=external&action=getImage&idPhoto=$id&rawmode=yes")"; expect ab_img_resized sh -c "file -b $W/out | grep -q '280 x 210'"
req ab_thumb 200 "$(U address_book "type=external&action=getImage&idPhoto=$id&thumbnail=yes&rawmode=yes")"; expect ab_thumb_48 sh -c "file -b $W/out | grep -q '48 x 36'"
req ab_edit 200 "$(U address_book "action=show&type=external&id=$id")" ; sed -n "/tlania_framework_webCommon/,\$p" $W/out | grep -aoE "<input[^>]*(submit|hidden)[^>]*>" | head -8; T2=$(tok)
req ab_commit 200\|302 "$(U address_book)" -F commit=Save -F agenda_csrf=${T2:-$T} -F id=$id -F type=external -F address_book_options=new_contact -F name=GUITEST_ab -F last_name=Edited -F work_phone=5551009 -F address_book_status=isPrivate
sqlite3 $ADB "select id,name,last_name,telefono,status from contact where id=$id"; expect ab_commit_persist test "$(sqlite3 $ADB "select last_name||telefono from contact where id=$id")" = Edited5551009
req ab_csv 200 "$(U address_book "action=download_csv&rawmode=yes")"; expect ab_csv_has has GUITEST_ab; head -2 $W/out
printf 'Name,Last Name,Phone Number,Cell Phone Number,Home Phone Number,Fax Number 1,Fax Number 2,Email,Province,City,Address,Company,Contact person,Contact person current position,Notes\nGUITEST_csv,Imported,5552001,,,,,,,,,,,,GUITEST\n' > $W/ab.csv
req ab_import 200 "$(U address_book)" -F save=Save -F agenda_csrf=$T -F address_book_options=address_from_csv -F "userfile=@$W/ab.csv;type=text/csv"; txt 6 | head -3
expect ab_import_persist test -n "$(sqlite3 $ADB "select id from contact where name='GUITEST_csv'")"
req ab_microsip 200 "$(U address_book "action=microsip&rawmode=yes")"; expect ab_microsip_json python3 -c "import json;json.load(open('$W/out'))"
req ab_call 200 "$(U address_book)" -d action=call2phone -d rawmode=yes -d agenda_csrf=$T -d id=$id -d type=external -d phone_type=work_phone; head -c 200 $W/out; echo
args=(); for i in $(sqlite3 $ADB "select id from contact where name like 'GUITEST%'"); do args+=(-d "contact_$i=on"); done
req ab_delete 200\|302 "$(U address_book "select_directory_type=external")" -d delete=Delete -d agenda_csrf=$T "${args[@]}"
expect ab_delete_persist test -z "$(sqlite3 $ADB "select id from contact where name like 'GUITEST%'")"
expect ab_delete_images sh -c "! ls /var/www/address_book_images/ 2>/dev/null | grep -qE '^$id(_Thumbnail)?\.'"

section "agenda: calendar"
CDB=/var/www/db/calendar.db
sqlite3 $CDB "delete from events where subject like 'GUITEST%'"
req cal 200 "$(U calendar)"; CT=$(grep -aoE "name=\"agenda_csrf\" value=\"[a-f0-9]+" $W/out | grep -oE '[a-f0-9]{32,}'); echo ct=${CT:0:6}
D=$(date -u +%F); S0=$(date -u -d "$D" +%s); S1=$((S0+86400*2))
req cal_feed 200 "$base/rest.php/calendar/CalendarEvent?format=fullcalendar&start=$S0&end=$S1"; head -c 100 $W/out; echo
req cal_add_nocsrf 400\|403\|401 "$base/rest.php/calendar/CalendarEvent" -d startdate=${D}T10:00:00.000Z -d enddate=${D}T11:00:00.000Z -d subject=GUITEST_nocsrf -d description=x -d color=#3366CC -d asterisk_call=false
expect cal_nocsrf_nopersist test -z "$(sqlite3 $CDB "select id from events where subject='GUITEST_nocsrf'")"
req cal_add 200\|201 "$base/rest.php/calendar/CalendarEvent" -H "X-CSRF-Token: $CT" -d startdate=${D}T10:00:00.000Z -d enddate=${D}T11:00:00.000Z -d subject=GUITEST_ev -d description=GUITEST -d color=#3366CC -d asterisk_call=false -d recording= -d call_to= -d reminder_timer=10; echo "code=$CODE $(head -c 200 $W/out)"
id=$(sqlite3 $CDB "select id from events where subject='GUITEST_ev'"); expect cal_add_persist test -n "$id"; sqlite3 $CDB "select id,startdate,enddate,starttime,endtime,subject,asterisk_call,color from events where id=$id"
req cal_feed2 200 "$base/rest.php/calendar/CalendarEvent?format=fullcalendar&start=$S0&end=$S1"; expect cal_feed_has has GUITEST_ev
req cal_get 200 "$base/rest.php/calendar/CalendarEvent/$id"; expect cal_get_has has GUITEST_ev; head -c 300 $W/out; echo
req cal_ical 200 "$base/rest.php/calendar/CalendarEvent?format=ical"; expect cal_ical_has has 'BEGIN:VCALENDAR'
req cal_upd 200\|204 "$base/rest.php/calendar/CalendarEvent/$id" -H "X-CSRF-Token: $CT" -d startdate=${D}T12:00:00.000Z -d enddate=${D}T13:30:00.000Z -d subject=GUITEST_ev2 -d description=GUITEST -d color=#FF0000 -d asterisk_call=false -d recording= -d call_to= -d reminder_timer=10; echo "code=$CODE $(head -c 200 $W/out)"
expect cal_upd_persist test "$(sqlite3 $CDB "select subject||color from events where id=$id")" = 'GUITEST_ev2#FF0000'
req cal_display 200 "$(U calendar "action=display&id=$id")"
req cal_search 200 "$(U calendar "action=searchcontacts&search=GUI&rawmode=yes")"; head -c 120 $W/out; echo
req cal_phones 200 "$(U calendar "action=phone_numbers&rawmode=yes")"
req cal_phones_ext 200 "$(U calendar "action=phone_numbers&rawmode=yes")" -d select_directory_type=External
req cal_tts_bad 200 "$(U calendar)" -d action=previewtts -d rawmode=yes -d agenda_csrf=$CT -d call_to=99999 -d tts=hello; head -c 200 $W/out; echo
req cal_unimpl 200 "$(U calendar "action=bogus&rawmode=yes")"; head -c 120 $W/out; echo
req cal_del_nocsrf 400\|403\|401 -X DELETE "$base/rest.php/calendar/CalendarEvent/$id"
req cal_del 200\|204 -X DELETE -H "X-CSRF-Token: $CT" "$base/rest.php/calendar/CalendarEvent/$id"; echo "code=$CODE $(head -c 100 $W/out)"
expect cal_del_persist test -z "$(sqlite3 $CDB "select id from events where id=$id")"

section "email: domains + accounts"
EDB=/var/www/db/email.db; DOM=guitest.invalid
etok() { grep -aoE "name=['\"]email_csrf['\"][^>]*value=['\"][a-f0-9]+" $W/out | grep -oE '[a-f0-9]{32,}' | head -1; }
req dom_new 200 "$(U email_domains)" -d submit_create_domain=1; ET=$(etok); echo et=${ET:0:6}
req dom_save_badtok 200 "$(U email_domains)" -d save=Save -d domain_name=$DOM -d id_domain= -d email_csrf=bad; expect dom_badtok_nopersist test -z "$(sqlite3 $EDB "select id from domain where domain_name='$DOM'")"
req dom_save_bad 200 "$(U email_domains)" -d save=Save -d 'domain_name=bad domain;x' -d id_domain= -d email_csrf=$ET; expect dom_bad_nopersist test -z "$(sqlite3 $EDB "select id from domain where domain_name like 'bad%'")"
req dom_save 200\|302 "$(U email_domains)" -d save=Save -d domain_name=$DOM -d id_domain= -d email_csrf=$ET; txt 3
did=$(sqlite3 $EDB "select id from domain where domain_name='$DOM'"); expect dom_save_persist test -n "$did"
expect dom_postfix_vdomain sh -c "postconf -h virtual_mailbox_domains mydestination | grep -q $DOM || grep -rqs $DOM /etc/postfix/"
req dom_list 200 "$(U email_domains)"; expect dom_list_has has $DOM
req dom_view 200 "$(U email_domains "action=view&id=$did")"; fields 12 | grep -v hidden
# accounts
req acc_list 200 "$(U email_accounts "domain=$did")"
req acc_new 200 "$(U email_accounts)" -d submit_create_account=1 -d domain=$did; ET=$(etok); fields 20 | grep -vE 'hidden|neo'
req acc_save_badpw 200 "$(U email_accounts)" -d save=Save -d email_csrf=$ET -d id_domain=$did -d domain_name=$DOM -d option_create_account=by_account -d address=guitest -d password1=Gu1Test.pw -d password2=other -d quota=10240
expect acc_badpw_nopersist test -z "$(sqlite3 $EDB "select username from accountuser where username like 'guitest%'")"
req acc_save 200\|302 "$(U email_accounts)" -d save=Save -d email_csrf=$ET -d id_domain=$did -d domain_name=$DOM -d option_create_account=by_account -d address=guitest -d password1=Gu1Test.pw -d password2=Gu1Test.pw -d quota=10240; txt 3
sqlite3 $EDB "select * from accountuser"; expect acc_save_persist test -n "$(sqlite3 $EDB "select username from accountuser where username='guitest@$DOM'")"
expect acc_cyrus_mbox sh -c "su -s /bin/sh cyrus -c '${CYRBIN}ctl_mboxlist -d' | grep -q '$DOM!user.guitest'"
req acc_list2 200 "$(U email_accounts "domain=$did")"; expect acc_list_has has "guitest@$DOM"; links email_accounts | grep -v address | head -5
U1="guitest@$DOM"; UE=guitest%40$DOM
req acc_view 200 "$(U email_accounts "action=view&username=$UE")"; ET=$(etok); fields 20 | grep -vE 'neo'
req acc_edit 200 "$(U email_accounts)" -d edit=Edit -d username=$U1 -d email_csrf=$ET; fields 20 | grep -vE 'neo|hidden" id'
req acc_apply 200\|302 "$(U email_accounts)" -d apply_changes=Apply -d email_csrf=$ET -d username=$U1 -d password1=Gu1Test.pw2 -d password2=Gu1Test.pw2 -d quota=20480 -d old_quota=10240 -d id_domain=$did; txt 3
expect acc_apply_persist test "$(sqlite3 $EDB "select password||quota from accountuser where username='$U1'")" = 20480
expect acc_cyrus_quota sh -c "su -s /bin/sh cyrus -c $CYRQUOTA | grep 'user/$U1' | grep -q 20480"
# curl's IMAP client (openssl and nc are not installed on Debian; Debian's cyrus.conf has no imaps)
expect acc_imap_login sh -c "curl -sk --max-time 5 --user '$U1:Gu1Test.pw2' imaps://127.0.0.1/ >/dev/null || curl -s --max-time 5 --user '$U1:Gu1Test.pw2' imap://127.0.0.1/ >/dev/null"
req acc_quota_form 200 "$(U email_accounts "action=viewFormEditQuota&username=$UE&domain=$did")"; ET=$(etok)
req acc_quota 200\|302 "$(U email_accounts)" -d edit_quota=Save -d email_csrf=$ET -d username=$U1 -d quota=30720 -d old_quota=20480 -d domain=$did; txt 3
expect acc_quota_persist test "$(sqlite3 $EDB "select quota from accountuser where username='$U1'")" = 30720
req acc_export 200 "$(U email_accounts "action=export&domain=$did&rawmode=yes")"; expect acc_export_has has '"guitest","'; head -3 $W/out
req acc_rebuild 200\|302 "$(U email_accounts "action=reconstruir&username=$UE&domain=$did&email_csrf=$ET")"; txt 3

section "email: relay, stats, remote smtp, antispam, vacations"
EDB=/var/www/db/email.db; DOM=guitest.invalid; U1="guitest@$DOM"
etok() { grep -aoE "name=['\"]email_csrf['\"][^>]*value=['\"][a-f0-9]+" $W/out | grep -oE '[a-f0-9]{32,}' | head -1; }
# relay
req relay 200 "$(U email_relay)"; RT=$(grep -aoE "email_relay_csrf['\"] value=['\"][a-f0-9]+" $W/out | grep -oE '[a-f0-9]{32,}'); echo rt=${RT:0:6}
orig=$(sqlite3 $EDB "select value from email_relay where name='mynetworks'" 2>/dev/null); [ -n "$orig" ] || orig=$(grep -v '^\s*$' /etc/postfix/network_table | paste -sd' '); echo "orig=[$orig]"
req relay_badtok 200 "$(U email_relay)" -d update_relay=1 --data-urlencode "redes_relay=$orig 192.0.2.0/24" -d email_relay_csrf=bad
expect relay_badtok_nochange sh -c "! postconf -h mynetworks | grep -q 192.0.2.0; ! grep -rqs 192.0.2.0/24 /etc/postfix/network_table"
req relay_bad 200 "$(U email_relay)" -d update_relay=1 --data-urlencode "redes_relay=$orig 999.1.1.1/40" -d email_relay_csrf=$RT; txt 4 | head -2
req relay_save 200 "$(U email_relay)" -d update_relay=1 --data-urlencode "redes_relay=$(printf '%s\n192.0.2.0/24' "$orig")" -d email_relay_csrf=$RT
expect relay_save_persist sh -c "grep -qs 192.0.2.0/24 /etc/postfix/network_table || postconf -h mynetworks | grep -q 192.0.2.0"
req relay_restore 200 "$(U email_relay)" -d update_relay=1 --data-urlencode "redes_relay=$(echo "$orig" | tr ' ' '\n')" -d email_relay_csrf=$RT
expect relay_restored sh -c "! grep -qs 192.0.2.0/24 /etc/postfix/network_table"
# stats
# charts drawn in the browser with the framework Chart.js from embedded JSON (no JpGraph images)
req stats 200 "$(U email_stats)"
expect stats_chartjs_canvases sh -c "grep -aq 'src=\"libs/js/chart.js/chart.umd.min.js\"' $W/out && [ \$(grep -aoE 'canvas id=\"email_stats_chart_[012]\"' $W/out | sort -u | wc -l) -eq 3 ] && ! grep -aq 'image=0' $W/out"
expect stats_chart_json php -r '$h = file_get_contents($argv[1]); if (!preg_match("/var emailStatsCharts = (.*?); var emailStatsNothing/", $h, $m)) exit(1);
    $c = json_decode($m[1], TRUE); if (!is_array($c) || count($c) != 3) exit(1);
    foreach ($c as $i => $x) { if ($x["id"] !== $i || !is_array($x["labels"]) || !is_array($x["values"]) || !is_bool($x["has_data"]) || $x["color"] !== "#0000cc") exit(1); }' $W/out
req stats_chartjs_lib 200 "$base/libs/js/chart.js/chart.umd.min.js"; expect stats_chartjs_lib_v4 has 'Chart.js v4.'
expect stats_chartjs_lib_type sh -c "curl -sk -o /dev/null -w '%{content_type}' $base/libs/js/chart.js/chart.umd.min.js | grep -q javascript"
# remote smtp
req rs 200 "$(U remote_smtp)"; RS=$(grep -aoE "remote_smtp_csrf' value='[a-f0-9]+" $W/out | grep -oE '[a-f0-9]{32,}'); echo rs=${RS:0:6}
req rs_bad 200 "$(U remote_smtp)" -d save=Save -d remote_smtp_csrf=$RS -d status=on -d SMTP_Server=custom --data-urlencode 'relayhost=bad host;x' -d port=25 -d user= -d password= -d autentification=off; txt 3 | head -2
req rs_on_unreach 200 "$(U remote_smtp)" -d save=Save -d remote_smtp_csrf=$RS -d status=on -d SMTP_Server=custom -d relayhost=127.0.0.1 -d port=2 -d user= -d password= -d autentification=off; txt 3 | head -2
expect rs_unreach_nochange test -z "$(postconf -h relayhost)"
req rs_off 200 "$(U remote_smtp)" -d save=Save -d remote_smtp_csrf=$RS -d status=off -d SMTP_Server=custom -d relayhost=smtp.guitest.invalid -d port=587 -d user= -d password= -d autentification=off; txt 3 | head -2
expect rs_off_relayhost_empty test -z "$(postconf -h relayhost)"
# antispam
req as 200 "$(U antispam)"; AT=$(etok); was=$(grep -aoE 'id="statusSpam" name="statusSpam"|name="statusSpam"[^>]*' $W/out | grep -oE 'value="[a-z]+"' | head -1); grep -aoE '<input[^>]*statusSpam[^>]*>' $W/out
req as_on 200\|302 "$(U antispam)" -d update=Save -d email_csrf=$AT -d status=on -d levelnum=6 -d politica=marcar_asusto --data-urlencode 'header=[SPAM]' -d time_spam=; txt 3 | head -2
expect as_on_master sh -c "grep -q 'content_filter=spamfilter\|spamfilter' /etc/postfix/master.cf"
expect as_on_level sh -c "grep -qE '^required_(hits|score)\s+6' /etc/mail/spamassassin/local.cf"
req as_off 200\|302 "$(U antispam)" -d update=Save -d email_csrf=$AT -d status=off -d levelnum=5 -d politica=marcar_asusto --data-urlencode 'header=[SPAM]' -d time_spam=; txt 3 | head -2
expect as_off_spamd_stopped sh -c '! systemctl is-active -q spamassassin'
# vacations
req vac_all 200 "$(U vacations "action=showAllEmails&rawmode=yes")"; expect vac_all_has has "$U1"
req vac_pick 200 "$(U vacations "email=$U1")"; VT=$(etok)
D1=$(date '+%d %b %Y'); D2=$(date -d '+3 days' '+%d %b %Y')
req vac_bad 200 "$(U vacations)" -d activate=1 -d email_csrf=$VT --data-urlencode "email=$U1" -d subject= -d body= --data-urlencode "ini_date=$D1" --data-urlencode "end_date=$D2"; txt 3 | head -2
req vac_on 200 "$(U vacations)" -d activate=1 -d email_csrf=$VT --data-urlencode "email=$U1" --data-urlencode 'subject=GUITEST away' --data-urlencode 'body=GUITEST body' --data-urlencode "ini_date=$D1" --data-urlencode "end_date=$D2"; txt 3 | head -2
sqlite3 $EDB "select * from messages_vacations"
expect vac_on_persist test -n "$(sqlite3 $EDB "select id from messages_vacations where account='$U1' and vacation='yes'")"
MBID=$(su -s /bin/sh cyrus -c "${CYRBIN}ctl_mboxlist -d" | grep -o '"guitest.invalid!user.guitest".*' | grep -oE '"uniqueid": "[^"]+' | cut -d'"' -f4)
expect vac_sieve sh -c "ls $SIEVEDIR/uuid/*/*/$MBID/vacations.sieve* >/dev/null 2>&1"
req vac_show 200 "$(U vacations)" --data-urlencode "email=$U1"; expect vac_show_btn has 'name="disactivate"'
req vac_off 200 "$(U vacations)" -d disactivate=1 -d email_csrf=$VT --data-urlencode "email=$U1" --data-urlencode 'subject=GUITEST away' --data-urlencode 'body=GUITEST body' --data-urlencode "ini_date=$D1" --data-urlencode "end_date=$D2"; txt 3 | head -2
expect vac_off_persist test -z "$(sqlite3 $EDB "select id from messages_vacations where account='$U1' and vacation='yes'")"

section "email: lists, delete"
EDB=/var/www/db/email.db; DOM=guitest.invalid; U1="guitest@$DOM"
etok() { grep -aoE "name=['\"]email_csrf['\"][^>]*value=['\"][a-f0-9]+" $W/out | grep -oE '[a-f0-9]{32,}' | head -1; }
did=$(sqlite3 $EDB "select id from domain where domain_name='$DOM'")
req el 200 "$(U email_list)"; expect el_unavailable has 'Mailman is not packaged'
req el_dom 200 "$(U email_list "domain=$did&show=Show")"
req el_new 200 "$(U email_list "action=new_emaillist")"
req acc_view 200 "$(U email_accounts "action=view&username=guitest%40$DOM")"; ET=$(etok)
req acc_delete 200\|302 "$(U email_accounts)" -d delete=Delete -d email_csrf=$ET -d username=$U1 -d domain=$did -d id_domain=$did; txt 3 | head -2
expect acc_delete_persist test -z "$(sqlite3 $EDB "select username from accountuser where username='$U1'")"
expect acc_delete_mbox sh -c "! su -s /bin/sh cyrus -c '${CYRBIN}ctl_mboxlist -d' | grep '\"$DOM!user.guitest\":' | grep -qv '\"mbtype\": \"[a-z]*d'"
req dom_view 200 "$(U email_domains "action=view&id=$did")"; ET=$(etok)
req dom_delete 200\|302 "$(U email_domains)" -d delete=Delete -d email_csrf=$ET -d id=$did; txt 3 | head -2
expect dom_delete_persist test -z "$(sqlite3 $EDB "select id from domain where domain_name='$DOM'")"
expect dom_delete_postfix sh -c "! grep -rqs '$DOM' /etc/postfix/virtual /etc/postfix/main.cf"

section "endpointconfig2"
MAC=00:00:5E:00:53:01; EPQ() { my -e "use endpointconfig; $1"; }
req ep 200 "$(U endpoint_configurator)"; ECT=$(grep -aoE "endpointconfig_csrf['\"][^>]*value=['\"][a-f0-9]+" $W/out | grep -oE '[a-f0-9]{32,}' | head -1); [ -z "$ECT" ] && ECT=$(grep -aoE 'CSRF_TOKEN[^;]{0,20}"[a-f0-9]{32,}' $W/out | grep -oE '[a-f0-9]{32,}' | head -1); echo ect=${ECT:0:6}
EST=$(grep -aoE 'endpointconfig_stream = "[0-9a-f]{64}"' $W/out | grep -oE '[0-9a-f]{64}'); echo est=${EST:0:6}
jsonok() { python3 -c "import json,sys; d=json.load(open('$W/out')); sys.exit(0 if $1 else 1)"; }
P() { curl -sk -b $jar -c $jar -o $W/out -w '%{http_code}' -H "X-CSRF-Token: $ECT" "$base/index.php?menu=endpoint_configurator&rawmode=yes" -d menu=endpoint_configurator -d rawmode=yes "$@"; }
req ep_models 200 "$(U endpoint_configurator "rawmode=yes&action=loadModels")"; expect ep_models_json jsonok "len(str(d))>100"
req ep_status 200 "$base/index.php" -d menu=endpoint_configurator -d rawmode=yes -d action=loadStatus; head -c 150 $W/out; echo
req ep_list 200 "$(U endpoint_configurator "rawmode=yes&action=loadEndpoints")"; head -c 100 $W/out; echo
EPQ "delete from endpoint where mac_address='$MAC'"
req ep_unassigned 200 "$(U endpoint_configurator "rawmode=yes&action=loadUnassignedAccounts")"; expect ep_unassigned_has has 1001
EPQ "delete from endpoint where mac_address='$MAC'"
printf 'Vendor,Model,MAC,Ext,IP,Mask,GW,DNS1,Bridge,Time_Zone,DNS2\nYealink,SIP-T20/T20P,%s,1001,192.0.2.51,255.255.255.0,192.0.2.1,192.0.2.1,1,,\n' $MAC > $W/ep.csv
req ep_upload_notok 200 "$(U endpoint_configurator "rawmode=yes&action=upload")" -F "endpointfile=@$W/ep.csv;type=text/csv"; expect ep_upload_notok_err jsonok "d['status']=='error'"
req ep_upload 200 "$(U endpoint_configurator "rawmode=yes&action=upload")" -H "X-CSRF-Token: $ECT" -F "endpointfile=@$W/ep.csv;type=text/csv"; head -c 200 $W/out; echo
id=$(EPQ "select id from endpoint where mac_address='$MAC'"); expect ep_upload_persist test -n "$id"; echo id=$id
EPQ "select e.id,e.mac_address,e.last_known_ipv4,mo.name,a.account from endpoint e left join model mo on mo.id=e.id_model left join endpoint_account a on a.id_endpoint=e.id where e.id=$id" 
req ep_list2 200 "$(U endpoint_configurator "rawmode=yes&action=loadEndpoints")"; expect ep_list_has has "$MAC"
req ep_download 200 "$(U endpoint_configurator "rawmode=yes&action=download&format=legacy")"; expect ep_download_has has "$MAC"
for f in xml nested; do req ep_download_$f 200 "$(U endpoint_configurator "rawmode=yes&action=download&format=$f")"; head -c 80 $W/out | tr '\n' ' '; echo; done
req ep_details 200 "$(U endpoint_configurator "rawmode=yes&action=standard_loadDetails&id_endpoint=$id")"; head -c 300 $W/out; echo
mid=$(EPQ "select id from model where name='SIP-T22/T22P' limit 1")
CODE=$(P -d action=setEndpointModel -d id_endpoint=$id -d id_model=$mid); echo "setModel $CODE $(head -c 120 $W/out)"
expect ep_setmodel_persist test "$(EPQ "select id_model from endpoint where id=$id")" = "$mid"
req ep_details2 200 "$(U endpoint_configurator "rawmode=yes&action=standard_loadDetails&id_endpoint=$id")"; head -c 400 $W/out; echo
CODE=$(P -d action=standard_saveDetails -d id_endpoint=$id -d max_sip_accounts=2 -d max_iax2_accounts=0 -d http_username=admin -d http_password=GuiTest1 -d dhcp=false -d static_ip=192.0.2.52 -d static_gw=192.0.2.1 -d static_mask=255.255.255.0 -d static_dns1=192.0.2.1 -d 'endpoint_account[0][tech]=pjsip' -d 'endpoint_account[0][account]=1001' -d 'endpoint_account[0][priority]=1'); echo "save $CODE $(head -c 150 $W/out)"
expect ep_save_ok jsonok "d['status']=='success'"
props=$(EPQ "select concat(property_key,'=',property_value) from endpoint_properties where id_endpoint=$id"); echo "props: $(echo $props)"
expect ep_save_persist test -n "$(echo "$props" | grep 'static_ip=192.0.2.52')"
CODE=$(P -d action=standard_saveDetails -d id_endpoint=$id -d dhcp=false -d static_ip=999.1.1.1 -d static_mask=255.255.255.0 -d static_dns1=192.0.2.1 -d 'endpoint_account[0][tech]=pjsip' -d 'endpoint_account[0][account]=1001' -d 'endpoint_account[0][priority]=1'); expect ep_save_badip jsonok "d['status']=='error'"
# scan on loopback only
CODE=$(P -d action=scanStart -d scanMask=127.0.0.1/32); echo "scan $CODE $(head -c 150 $W/out)"; expect ep_scan_start jsonok "d['status']=='success'"
H=$(python3 -c "import json; print(json.load(open('$W/out')).get('estadoClienteHash') or '')")
req ep_scan_sse 200 --max-time 6 "$(U endpoint_configurator "rawmode=yes&action=scanStatus&clientstatehash=$H&endpointconfig_stream=$EST")"; head -c 200 $W/out; echo
for i in $(seq 1 20); do P -d action=loadStatus >/dev/null; python3 -c "import json,sys; sys.exit(0 if json.load(open('$W/out'))['scanInProgress'] else 1)" || break; sleep 1; done
expect ep_scan_done jsonok "not d['scanInProgress']"
CODE=$(P -d action=scanCancel); echo "cancel $CODE $(head -c 100 $W/out)"
# configuration without an address from a network scan is refused (it used to
# report success doing nothing)
CODE=$(P -d action=configStart -d 'selection[]='$id); echo "config/no-ip $CODE $(head -c 150 $W/out)"
expect ep_config_noip_refused jsonok "d['status']=='error' and 'known IP' in d['message']"
# as a scan would, record the phone's address (192.0.2.52, TEST-NET: unreachable)
EPQ "UPDATE endpoint SET last_known_ipv4='192.0.2.52' WHERE mac_address='$MAC'"
# configuration (writes TFTP files; the phone at 192.0.2.52 is unreachable)
CODE=$(P -d action=configStart -d 'selection[]='$id); echo "config $CODE $(head -c 150 $W/out)"; expect ep_config_start jsonok "d['status']=='success'"
H=$(python3 -c "import json; print(json.load(open('$W/out')).get('estadoClienteHash') or '')")
# poll the progress like the browser does (long-polling without serverevents) until it reports the end
for i in $(seq 1 30); do curl -sk -b $jar -c $jar -o $W/out --max-time 10 "$(U endpoint_configurator "rawmode=yes&action=configStatus&clientstatehash=$H&endpointconfig_stream=$EST")"
  H2=$(python3 -c "import json; print(json.load(open('$W/out')).get('estadoClienteHash') or '')" 2>/dev/null); grep -q quit $W/out && break; [ -n "$H2" ] && [ "$H2" != mismatch ] && H=$H2; done
head -c 200 $W/out; echo
P -d action=loadStatus >/dev/null; expect ep_config_done jsonok "not d['configInProgress']"
req ep_log 200 "$base/index.php" -H "X-CSRF-Token: $ECT" -d menu=endpoint_configurator -d rawmode=yes -d action=getConfigLog; head -c 300 $W/out; echo
ls $TFTP | grep -i 00005e005301 | head
expect ep_config_tftp_file sh -c "ls $TFTP | grep -qi 00005e005301"
# forget
CODE=$(P -d action=forgetSelected -d "selection[]=$id"); echo "forget $CODE $(head -c 100 $W/out)"
expect ep_forget_persist test -z "$(EPQ "select id from endpoint where mac_address='$MAC'")"
expect ep_forget_tftp sh -c "! ls $TFTP | grep -qi 00005e005301"

section "extras meet, storage, operator panel"
jsonok() { python3 -c "import json,sys; d=json.load(open('$W/out')); sys.exit(0 if $1 else 1)"; }
# Meet (extras)
MDB=/var/www/db/meet.db
req meet 200 "$(U meet)"; MT=$(grep -aoE "meet_csrf['\"][^>]*value=['\"][a-f0-9]+" $W/out | grep -oE '[a-f0-9]{32,}' | head -1); echo mt=${MT:0:6}
req meet_badtok 200 "$(U meet)" -d action=join -d join=GUITESTroom -d meet_csrf=bad; expect meet_badtok_msg has 'expired'
req meet_join 200 "$(U meet)" -d action=join -d join=GUITESTroom -d meet_csrf=$MT; expect meet_join_room has GUITESTroom
req meet_join_bad 200 "$(U meet)" -d action=join --data-urlencode 'join=<x>"' -d meet_csrf=$MT; expect meet_join_bad_msg has 'Invalid Conference ID'
req meet_create 200 "$(U meet)" -d action=create -d invite= -d meet_csrf=$MT; expect meet_create_video has 'roomid\|meet.jit\|iframe\|JitsiMeet'
req meet_create_badmail 200 "$(U meet)" -d action=create --data-urlencode 'invite=not-an-address' -d meet_csrf=$MT; expect meet_badmail_msg has 'could not be sent'
req meet_tpl 200 "$(U meet "edittemplate=1")"; fields 12 | grep -v neo
orig_s=$(sqlite3 $MDB "select subject from emailconfig where id=1"); orig_c=$(sqlite3 $MDB "select content from emailconfig where id=1")
req meet_tpl_bad 200 "$(U meet "edittemplate=1")" -d action=savetemplate -d emailsubject= -d emailcontent=x -d meet_csrf=$MT; expect meet_tpl_bad_msg has 'between 1 and 255'
req meet_tpl_save 200 "$(U meet "edittemplate=1")" -d action=savetemplate -d 'emailsubject=GUITEST subject' -d 'emailcontent=GUITEST content {ROOM}' -d meet_csrf=$MT
expect meet_tpl_persist test "$(sqlite3 $MDB "select subject from emailconfig where id=1")" = 'GUITEST subject'
req meet_tpl_restore 200 "$(U meet "edittemplate=1")" -d action=savetemplate --data-urlencode "emailsubject=$orig_s" --data-urlencode "emailcontent=$orig_c" -d meet_csrf=$MT
expect meet_tpl_restored test "$(sqlite3 $MDB "select subject||content from emailconfig where id=1")" = "$orig_s$orig_c"
req meet_cancel 200 "$(U meet "edittemplate=1")" -d cancel=Cancel -d meet_csrf=$MT; expect meet_cancel_input has 'name="join"'
# Storage: list and refusals only (no removable disk in Docker; never format a real disk)
req stg 200 "$(U storage)"; ST=$(grep -aoE "storage_csrf['\"][^>]*value=['\"][a-f0-9]+" $W/out | grep -oE '[a-f0-9]{32,}' | head -1); echo st=${ST:0:6}
req stg_badtok 200 "$(U storage)" -d targetaction=mount -d targetdevice=sdzz -d storage_csrf=bad; expect stg_badtok_msg has 'Invalid request token'
req stg_baddev 200 "$(U storage)" -d targetaction=format --data-urlencode 'targetdevice=sdz;reboot' -d format=vfat -d storage_csrf=$ST; expect stg_baddev_msg has 'Invalid device'
req stg_nodev 200 "$(U storage)" -d targetaction=mount -d targetdevice=sdzz -d storage_csrf=$ST; expect stg_nodev_msg has 'Permission denied'
req stg_badfmt 200 "$(U storage)" -d targetaction=format -d targetdevice=sdzz -d 'format=ext4;x' -d storage_csrf=$ST; expect stg_badfmt_msg has 'Invalid format'
# Operator panel (tlania-control-panel)
CPDB=/var/www/db/control_panel_design.db
req cp 200 "$(U control_panel)"; CT=$(grep -aoE '\\?"CSRF_TOKEN\\?"\s*:\s*\\?"[a-f0-9]+' $W/out | grep -oE '[a-f0-9]{32,}' | head -1); echo ct=${CT:0:6}
C() { curl -sk -b $jar -c $jar -o $W/out -w '%{http_code}' "$base/index.php?menu=control_panel&rawmode=yes" -d menu=control_panel -d rawmode=yes "$@"; }
req cp_status 200 --max-time 5 "$(U control_panel "rawmode=yes&action=pbxStatus")"; head -c 150 $W/out; echo
req cp_queues 200 "$(U control_panel "rawmode=yes&action=queueStats")"; head -c 100 $W/out; echo
CODE=$(C -d action=updatePanelDesc -d panel=Area9 -d 'description=GUITEST area'); expect cp_desc_notoken jsonok "d['status']=='error'"
CODE=$(C -d action=updatePanelDesc -d panel=Area9 -d 'description=GUITEST area' -d control_panel_csrf=$CT); expect cp_desc jsonok "d['status']=='success'"
expect cp_desc_persist test "$(sqlite3 $CPDB "select description from area where name='Area9'")" = 'GUITEST area'
CODE=$(C -d action=updatePanelDesc -d panel=Area9 -d 'description={{x}}' -d control_panel_csrf=$CT); expect cp_desc_bad jsonok "d['status']=='error'"
CODE=$(C -d action=updatePanelSize -d panelgroup=right -d width=400 -d control_panel_csrf=$CT); expect cp_size jsonok "d['status']=='success'"
expect cp_size_persist test "$(sqlite3 $CPDB "select width||'/'||no_column from area where name='Area1'")" = 400/2
CODE=$(C -d action=updateExtensionPanel -d panel=Area1 -d extension=1001 -d control_panel_csrf=$CT); echo "extpanel $(head -c 100 $W/out)"; expect cp_extpanel jsonok "d['status']=='success'"
CODE=$(C -d action=callExtension -d source=1001 -d target=1002 -d control_panel_csrf=$CT); echo "call $(head -c 160 $W/out)"; expect cp_call_json jsonok "'status' in d"
CODE=$(C -d action=hangupExtension -d target=1001 -d control_panel_csrf=$CT); echo "hangup $(head -c 160 $W/out)"; expect cp_hangup_json jsonok "'status' in d"
CODE=$(C -d action=voicemailExtension -d source=1001 -d control_panel_csrf=$CT); echo "vm $(head -c 160 $W/out)"; expect cp_vm_json jsonok "'status' in d"
CODE=$(C -d action=resetQueueStats -d 'queue=9;x' -d control_panel_csrf=$CT); expect cp_resetq_bad jsonok "d['status']=='error'"
CODE=$(C -d action=pbxStatusShutdown -d control_panel_csrf=$CT); echo "shutdown-sse $CODE $(head -c 80 $W/out)"
INNER
rc=$?
grep -E '^(FAIL|FATAL|SKIP|NOTE|RESUMEN)' "$OUT/report.txt"
echo "report: $OUT/report.txt"
exit $rc
