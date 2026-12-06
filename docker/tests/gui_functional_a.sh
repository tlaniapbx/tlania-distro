#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# Functional GUI test, group A: framework (users, groups, permissions,
# preferences, session, utilities, registration), system (dashboard, applets,
# network, DHCP, ping, shutdown, hardware, beta channel, backup/restore,
# date/time, currency) and pbx (extensions batch, QR, voicemail, monitoring,
# conference, asterisk CLI, file editor, festival, recordings, PBX frame) and
# my_extension, logged in as admin and as a GUITEST user, inside a running
# Tlania container. Every step must answer the expected HTTP code, show no
# PHP/SQL error in the page and add no PHP/error lines to the PHP-FPM, Apache
# and tlaniapbx logs.
#
# Test records carry the GUITEST marker (users guitest1, group GUITEST_grp,
# extensions 7901/7902 "GUITEST 790x", DID 5557902, conference 79901, CDR
# uniqueids 1999999999.790x, DHCP host guitest-host, file guitest_gui.conf).
# The run refuses to start when one of those names belongs to foreign data,
# removes leftovers of an interrupted run first and cleans up on exit.
# Destructive system actions stop at validation (shutdown, network, DHCP
# server) or save the current values (time zone, currency, beta channel);
# the backup restore only restores the GUITEST sounds it backed up.
#
# Usage: DOCKER="sudo docker" docker/tests/gui_functional_a.sh [container] [base-url]
#   container  default tlania-runtime-pbx-1
#   base-url   as seen inside the container, default https://127.0.0.1
set -uo pipefail
D=${DOCKER:-docker}
C=${1:-tlania-runtime-pbx-1}
BASE=${2:-https://127.0.0.1}

for i in $(seq 1 180); do
    pending=$($D exec "$C" sh -c 'for u in $(systemctl list-unit-files "tlania*init*.service" --no-legend | awk "{print \$1}"); do s=$(systemctl is-active $u); [ "$s" = active ] || [ "$s" = failed ] || echo $u; done' 2>/dev/null)
    [ -z "$pending" ] && break
    sleep 5
done
[ -n "${pending:-}" ] && { echo "FATAL: first-boot services still running: $pending"; exit 2; }

$D exec -i "$C" bash -s "$BASE" <<'INNER'
set -uo pipefail
base=$1
. /etc/tlania-docker.env
W=$(mktemp -d /tmp/guitest.XXXXXX); chmod 755 $W
AJ=$W/admin.jar; UJ=$W/user.jar; J=$AJ
UPW='Gt.Pass.123'; UPW2='Gt.Chg.456'
# Registros de error de Debian 13: el pool PHP-FPM de Tlania, el proceso maestro de php-fpm,
# Apache y tlaniaPBX. Los registros del pool y de tlaniaPBX solo aparecen en su primera
# escritura, así que la prueba los crea (con el propietario de su directorio, como lo hace
# logrotate) únicamente después de comprobar que la configuración del producto nombra esa
# ruta. Cualquier otro registro faltante, o un directorio de registros inexistente, detiene
# la corrida: una ruta equivocada nunca debe pasar en silencio sin haber revisado nada.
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
P=0; F=0; S=0
ok()   { echo "PASS: $1"; P=$((P+1)); }
ko()   { echo "FAIL: $1"; F=$((F+1)); }
skip() { echo "SKIP: $1"; S=$((S+1)); }
check() { local label=$1; shift; if "$@"; then ok "$label"; else ko "$label"; fi; }
count_logs() { for f in "${logs[@]}"; do if [ -f "$f" ]; then wc -l < "$f"; else echo 0; fi; done | paste -sd' '; }
new_log_lines() { local i=0 f n; read -ra before <<< "$1"
    for f in "${logs[@]}"; do n=${before[$i]:-0}; i=$((i+1)); [ -f "$f" ] || { echo "$f: log file missing"; continue; }
        tail -n "+$((n+1))" "$f" | grep -E "$logpat" | sed "s|^|$(basename "$f"): |"; done; }
bodyerr() { grep -oE "(Fatal error|Parse error|Warning|Notice|Deprecated)</b>:[^<]{0,160}|Uncaught [A-Za-z]+[^<]{0,120}|SQLSTATE\[[^<]{0,120}" "${1:-$W/p.html}" | head -2; }
# hit LABEL "CODES" curl-args... : page in $W/p.html, status in $CODE, jar $J
hit() {
    local label=$1 codes=$2; shift 2
    local b; b=$(count_logs)
    CODE=$(curl -sk -b "$J" -c "$J" -o $W/p.html -w '%{http_code}' "$@")
    local probs="" e l
    [[ " $codes " == *" $CODE "* ]] || probs+="HTTP $CODE; "
    grep -q 'name="input_user"' $W/p.html && [[ "$*" != *logout* ]] && probs+="login form shown; "
    e=$(bodyerr); [ -n "$e" ] && probs+="page: $(echo "$e" | tr '\n' ' '); "
    l=$(new_log_lines "$b" | head -3 | cut -c1-200); [ -n "$l" ] && probs+="log: $(echo "$l" | tr '\n' ' ')"
    if [ -z "$probs" ]; then ok "$label"; else ko "$label — $probs"; fi
}
has() { grep -qE -- "$1" $W/p.html; }
# restore_wait URL-DEL-MÓDULO SEGUNDOS: la restauración desde la interfaz corre desacoplada, así
# que su resultado se lee del punto JSON que consulta la página (backup.tpl: GET
# action=restore_status&rawmode=yes con la cookie de sesión). Consulta hasta que hay un estado
# final e imprime "ok", o "<estado>: <respuesta>" si es failed/none, o el tiempo agotado con la
# última respuesta. Una respuesta que no sea JSON o el estado "unknown" (el servidor web se
# reinicia durante la restauración) se reintenta hasta el límite de tiempo, igual que la página.
restore_wait() {
    local url="$1&action=restore_status&rawmode=yes" end=$((SECONDS + $2)) st
    : > $W/rs.json
    while [ $SECONDS -lt $end ]; do
        curl -sk -b "$J" -c "$J" -o $W/rs.json --max-time 20 "$url"
        st=$(grep -oE '"state":"[a-z]+"' $W/rs.json | head -1 | cut -d'"' -f4)
        case $st in
            ok) echo ok; return 0 ;;
            failed|none) echo "$st: $(head -c 300 $W/rs.json | tr '\n' ' ')"; return 1 ;;
        esac
        sleep 2
    done
    echo "no final state after $2 s (last answer, $(stat -c %s $W/rs.json) bytes: $(head -c 200 $W/rs.json | tr '\n' ' '))"; return 1
}
login() { rm -f "$3"; curl -sk -c "$3" -b "$3" -o /dev/null "$base/"
    printf '%s' "$2" | curl -sk -c "$3" -b "$3" -o /dev/null --data-urlencode "input_user=$1" --data-urlencode "input_pass@-" --data-urlencode submit_login= "$base/index.php"
    # no "curl | grep -q" under pipefail: grep exiting early makes curl fail (SIGPIPE)
    curl -sk -b "$3" -c "$3" -o "$3.html" "$base/index.php"; grep -q logout=yes "$3.html"; }
acl()  { sqlite3 /var/www/db/acl.db "$1"; }
nologin() { ! login "$@"; }
# pwok <user id> <password>: acl.db holds a salted PBKDF2-SHA256 hash of the
# password (pbkdf2_sha256$iter$salt$hex) and no MD5 (not a portknock user)
pwok() { local row; row=$(acl "SELECT password_hash||'|'||md5_password FROM acl_user WHERE id=$1")
  PW="$2" ROW="$row" php -r '[$h,$m]=explode("|",getenv("ROW"),2); $p=explode("$",$h);
    exit(count($p)==4 && $p[0]==="pbkdf2_sha256" && (int)$p[1]>=600000 && preg_match("/^[0-9a-f]{32}$/",$p[2])
      && hash_equals($p[3], hash_pbkdf2("sha256", getenv("PW"), $p[2], (int)$p[1], 64, false)) && $m==="" ? 0 : 1);'; }
my()   { MYSQL_PWD="$TLANIA_MYSQL_PW" mysql -uroot -N -B "$@" 2>/dev/null; }
mkwav() { php -r '$n=8000*(int)$argv[2];$d="";for($i=0;$i<$n;$i++)$d.=pack("v",(int)(3000*sin(2*M_PI*440*$i/8000))&0xFFFF);file_put_contents($argv[1],"RIFF".pack("V",36+strlen($d))."WAVEfmt ".pack("VvvVVvv",16,1,1,8000,16000,2,16)."data".pack("V",strlen($d)).$d);' "$1" "$2"; }
pbxadmin() { curl -sk -b $AJ -c $AJ -e "$base/admin/config.php" -o /dev/null "$base/admin/config.php?$1"; }
DAY=$(date +%Y/%m/%d); MONDIR=/var/spool/asterisk/monitor/$DAY

# ---- report deprecations too while the test runs (restored on exit)
INI=/etc/php.d/99-guitest.ini; FPM=php-fpm; CREATED_INI=0
[ -e /etc/debian_version ] && { INI=/etc/php/8.4/fpm/conf.d/99-guitest.ini; FPM=php8.4-fpm; }
if [ ! -f $INI ]; then echo "error_reporting = E_ALL" > $INI; CREATED_INI=1; systemctl reload $FPM 2>/dev/null; sleep 1; fi

# ---- refuse to touch foreign data
foreign=""
u=$(acl "SELECT name FROM acl_user WHERE name='guitest1' AND IFNULL(description,'') NOT LIKE 'GUITEST%'"); [ -n "$u" ] && foreign+="acl user guitest1; "
g=$(acl "SELECT name FROM acl_group WHERE name LIKE 'GUITEST_grp%' AND IFNULL(description,'') NOT LIKE 'GUITEST%'"); [ -n "$g" ] && foreign+="acl group $g; "
e=$(my asterisk -e "SELECT extension FROM users WHERE extension IN ('7901','7902') AND name NOT LIKE 'GUITEST%'"); [ -n "$e" ] && foreign+="extensions $e; "
e=$(my asterisk -e "SELECT extension FROM incoming WHERE extension='5557902' AND destination<>'from-did-direct,7902,1'"); [ -n "$e" ] && foreign+="DID 5557902; "
e=$(my meetme -e "SELECT roomNo FROM booking WHERE roomNo='79901' AND confDesc NOT LIKE 'GUITEST%'"); [ -n "$e" ] && foreign+="conference 79901; "
e=$(my asteriskcdrdb -e "SELECT uniqueid FROM cdr WHERE uniqueid LIKE '1999999999.%' AND userfield<>'GUITEST'"); [ -n "$e" ] && foreign+="CDR 1999999999.*; "
e=$(sqlite3 /var/www/db/network.db "SELECT hostname FROM dhcp_conf WHERE ipaddress IN ('192.0.2.88','192.0.2.89') AND hostname NOT LIKE 'guitest-host%'"); [ -n "$e" ] && foreign+="DHCP $e; "
[ -f /etc/asterisk/guitest_gui.conf ] && ! grep -q '^; GUITEST' /etc/asterisk/guitest_gui.conf && foreign+="/etc/asterisk/guitest_gui.conf; "
if [ -n "$foreign" ]; then echo "FATAL: GUITEST names used by foreign data: $foreign"; rm -rf $W; exit 3; fi

# ---- snapshots
# The message checks expect the English texts: English UI while the suite runs,
# the original language (Spanish on a real server) restored at exit
UI_LANG0=$(sqlite3 /var/www/db/settings.db "select value from settings where key='language'" 2>/dev/null)
ui_lang_restore() { [ -n "$UI_LANG0" ] && sqlite3 /var/www/db/settings.db "update settings set value='$UI_LANG0' where key='language'"; }
[ -n "$UI_LANG0" ] && sqlite3 /var/www/db/settings.db "update settings set value='en' where key='language'"
SET_LANG=$(sqlite3 /var/www/db/settings.db "SELECT value FROM settings WHERE key='language'")
SET_THEME=$(sqlite3 /var/www/db/settings.db "SELECT value FROM settings WHERE key='theme'")
cp -p /var/www/db/FTP.db $W/FTP.db.bak
for f in /etc/kea/kea-dhcp4.conf /var/lib/kea/kea-leases4.csv; do [ -f $f ] && cp -p $f $W/$(basename $f).bak; done
ls /var/www/backup > $W/backups.before 2>/dev/null

cleanup_data() {
    set +e
    J=$AJ; login admin "$TLANIA_ADMIN_PW" $AJ >/dev/null
    asterisk -rx "core show channels concise" 2>/dev/null | grep -E '^(Local/600@test|CBAnn/booking_79901)' | cut -d'!' -f1 | while read -r ch; do asterisk -rx "channel request hangup $ch" >/dev/null; done
    uid=$(acl "SELECT id FROM acl_user WHERE name='guitest1' AND description LIKE 'GUITEST%'")
    [ -n "$uid" ] && curl -sk -b $AJ -o /dev/null "$base/index.php?menu=userlist" --data "delete=Delete&id_user=$uid"
    gid=$(acl "SELECT id FROM acl_group WHERE name LIKE 'GUITEST_grp%' AND description LIKE 'GUITEST%'")
    [ -n "$gid" ] && curl -sk -b $AJ -o /dev/null "$base/index.php?menu=grouplist" --data "delete=Delete&id_group=$gid"
    for x in 7901 7902; do
        [ -n "$(my asterisk -e "SELECT extension FROM users WHERE extension='$x' AND name LIKE 'GUITEST%'")" ] &&
            pbxadmin "type=setup&display=extensions&extdisplay=$x&action=del"
    done
    [ -n "$(my asterisk -e "SELECT extension FROM incoming WHERE extension='5557902' AND destination='from-did-direct,7902,1'")" ] &&
        pbxadmin "type=setup&display=did&extdisplay=5557902%2F&action=delete"
    pbxadmin "handler=reload"
    rm -rf /var/spool/asterisk/voicemail/default/7901 /var/spool/asterisk/voicemail/default/7902 /var/lib/asterisk/sounds/custom/7901
    rm -f /var/spool/asterisk/tmp/7901-guitest*.wav "$MONDIR"/*-1999999999.790[12].wav /etc/asterisk/guitest_gui.conf
    my asteriskcdrdb -e "DELETE FROM cdr WHERE uniqueid LIKE '1999999999.%' AND userfield='GUITEST'"
    my meetme -e "DELETE FROM booking WHERE roomNo='79901' AND confDesc LIKE 'GUITEST%'"
    sqlite3 /var/www/db/network.db "DELETE FROM dhcp_conf WHERE hostname LIKE 'guitest-host%' AND ipaddress LIKE '192.0.2.%'"
    sqlite3 /var/www/db/acl.db "DELETE FROM acl_user WHERE name='guitest1' AND description LIKE 'GUITEST%'"
    [ -z "$(acl "SELECT id FROM acl_user WHERE name='guitest1'")" ] &&
        sqlite3 /var/www/db/dashboard.db "DELETE FROM activated_applet_by_user WHERE username='guitest1'"
}
cleanup() {
    cleanup_data
    [ -f $W/FTP.db.bak ] && cp -p $W/FTP.db.bak /var/www/db/FTP.db
    for f in /etc/kea/kea-dhcp4.conf /var/lib/kea/kea-leases4.csv; do [ -f $W/$(basename $f).bak ] && cp -p $W/$(basename $f).bak $f; done
    [ -n "$SET_LANG" ] && sqlite3 /var/www/db/settings.db "UPDATE settings SET value='$SET_LANG' WHERE key='language'"
    [ -n "$SET_THEME" ] && sqlite3 /var/www/db/settings.db "UPDATE settings SET value='$SET_THEME' WHERE key='theme'"
    if [ -f $W/backups.before ]; then
        for f in $(comm -13 <(sort $W/backups.before) <(ls /var/www/backup | sort)); do
            case $f in tlaniabackup-*) rm -f "/var/www/backup/$f" ;; esac
        done
    fi
    [ "$CREATED_INI" = 1 ] && { rm -f $INI; systemctl reload $FPM 2>/dev/null; }
    ui_lang_restore
    rm -rf $W
}
trap cleanup EXIT

login admin "$TLANIA_ADMIN_PW" $AJ || { echo "FATAL: admin login failed"; exit 2; }
cleanup_data     # leftovers of an interrupted run
login admin "$TLANIA_ADMIN_PW" $AJ || { echo "FATAL: admin login failed"; exit 2; }
if login admin wrong-pass $W/bad.jar; then ko "login: wrong password refused"; else ok "login: wrong password refused"; fi

######## framework: users, groups, permissions
U="$base/index.php?menu=userlist"
hit "userlist: list" "200" "$U"
hit "userlist: new form" "200" "$U&action=new"
hit "userlist: create guitest1" "302" "$U&action=new" --data-urlencode name=guitest1 --data-urlencode description=GUITEST --data-urlencode password1=$UPW --data-urlencode password2=$UPW --data group=2 --data extension= --data id_user= --data save=Save
UID1=$(acl "SELECT id FROM acl_user WHERE name='guitest1'")
check "userlist: user stored in group 2" test "$(acl "SELECT m.id_group FROM acl_membership m WHERE m.id_user=$UID1")" = "2"
check "userlist: password stored as salted PBKDF2, no MD5" pwok $UID1 $UPW
hit "userlist: mismatched passwords rejected" "200" "$U&action=new" --data "name=guitest9&description=GUITEST&password1=a&password2=b&group=2&save=Save"
check "userlist: mismatched passwords not stored" test -z "$(acl "SELECT id FROM acl_user WHERE name='guitest9'")"
G="$base/index.php?menu=grouplist"
hit "grouplist: list" "200" "$G"
hit "grouplist: new form" "200" "$G" --data submit_create_group=1
hit "grouplist: create GUITEST_grp" "302" "$G" --data "submit_save_group=Save&group=GUITEST_grp&description=GUITEST+group"
GID=$(acl "SELECT id FROM acl_group WHERE name='GUITEST_grp'")
check "grouplist: group stored" test -n "$GID"
hit "grouplist: view" "200" "$G&action=view&id=$GID"
hit "grouplist: edit form" "200" "$G" --data "edit=Edit&id_group=$GID"
hit "grouplist: apply edit" "302" "$G" --data "submit_apply_changes=Apply&id_group=$GID&group=GUITEST_grp2&description=GUITEST+edited"
check "grouplist: edit persisted" test "$(acl "SELECT name||'|'||description FROM acl_group WHERE id=$GID")" = "GUITEST_grp2|GUITEST edited"
hit "grouplist: group with users cannot be deleted" "200" "$G" --data "delete=Delete&id_group=2"
check "grouplist: in-use message" has "has users assigned"
GP="$base/index.php?menu=group_permission"
perms() { local d="filter_group=$GID&apply=Apply" r; for r in "$@"; do d+="&resource_access[]=$r"; done; hit "group_permission: apply $*" "200" "$GP" --data "$d"; }
gperms() { acl "SELECT r.name FROM acl_group_permission p JOIN acl_resource r ON r.id=p.id_resource JOIN acl_action a ON a.id=p.id_action WHERE p.id_group=$GID AND a.name='access' ORDER BY 1" | paste -sd' '; }
hit "group_permission: list" "200" "$GP&filter_group=$GID"
perms voicemail monitoring userlist
check "group_permission: stored (with parent menus)" test "$(gperms)" = "monitoring userlist usermgr voicemail"
hit "group_permission: unknown group falls back to admin" "200" "$GP&filter_group=999999"
hit "group_permission: custom privileges form" "200" "$GP&action=assigncustom&id_group=$GID&resource=userlist"
hit "group_permission: grant viewany" "302" "$GP&action=assigncustom&id_group=$GID&resource=userlist" --data "apply=Apply&privileges[]=1"
check "group_permission: viewany stored" test "$(acl "SELECT count(*) FROM acl_module_group_permissions mg JOIN acl_module_privileges mp ON mp.id=mg.id_module_privilege WHERE mg.id_group=$GID AND mp.privilege='viewany'")" = 1
perms voicemail userlist dashboard applet_admin myex_config recordings
gp=" $(gperms) "
check "group_permission: monitoring removed, new ones added" bash -c "[[ '$gp' != *' monitoring '* ]] && for r in voicemail userlist dashboard applet_admin myex_config recordings; do [[ '$gp' == *\" \$r \"* ]] || exit 1; done"
hit "userlist: edit form" "200" "$U&action=edit&id_user=$UID1"
hit "userlist: change password, description and group" "302" "$U&action=edit&id_user=$UID1" --data-urlencode name=guitest1 --data-urlencode "description=GUITEST edited" --data-urlencode password1=$UPW2 --data-urlencode password2=$UPW2 --data "group=$GID&extension=&id_user=$UID1&save=Save"
check "userlist: edit persisted" test "$(acl "SELECT u.description||'|'||m.id_group FROM acl_user u JOIN acl_membership m ON m.id_user=u.id WHERE u.id=$UID1")" = "GUITEST edited|$GID"
check "userlist: new password stored as salted PBKDF2" pwok $UID1 $UPW2
check "session: the MD5 of the password is not accepted as the password" nologin guitest1 "$(echo -n $UPW2 | md5sum | cut -d' ' -f1)" $W/md5.jar
check "session: log in with the new password" login guitest1 $UPW2 $UJ
J=$UJ
hit "userlist (user): list (viewany)" "200" "$U"
hit "userlist (user): create denied" "200" "$U&action=new"
check "userlist (user): not-allowed message" has "not allowed"
hit "userlist (user): edit other user denied" "200" "$U&action=edit&id_user=1"
hit "userlist (user): edit own user" "200" "$U&action=edit&id_user=$UID1"
UT="$base/index.php?menu=_tlaniautils&rawmode=yes"
# dialogRPM/versionRPM are tlania-framework action identifiers (names kept from
# the EL era): the test must use them exactly as the framework spells them
for a in dialogRPM versionRPM dialogPasswordTlania showAboutUs; do hit "_tlaniautils: $a" "200" "$UT&action=$a"; done
hit "_tlaniautils: versionRPM" "200" "$UT&action=versionRPM"; check "_tlaniautils: versionRPM distro parsed" grep -qE '"Distro":\[\["[^"]+","[0-9]+(\.[0-9]+)*"' $W/p.html
hit "_tlaniautils: search_module" "200" "$UT&action=search_module&term=voice"; check "_tlaniautils: search finds voicemail" has 'voicemail'
hit "_tlaniautils: wrong old password" "200" "$UT" --data "action=changePasswordTlania&oldPassword=nope&newPassword=$UPW&newRePassword=$UPW"
check "_tlaniautils: wrong old password refused" has '"statusResponse":"false"'
hit "_tlaniautils: change own password" "200" "$UT" --data "action=changePasswordTlania&oldPassword=$UPW2&newPassword=$UPW&newRePassword=$UPW"
check "_tlaniautils: password changed in acl.db (salted PBKDF2)" pwok $UID1 $UPW
hit "_tlaniautils: save sticky note" "200" "$UT" --data "action=save_sticky_note&id_menu=voicemail&description=GUITEST+note&popup=0"
hit "_tlaniautils: get sticky note" "200" "$UT" --data "action=get_sticky_note&id_menu=voicemail"; check "_tlaniautils: sticky note read back" has 'GUITEST note'
hit "_tlaniautils: add bookmark" "200" "$UT" --data "action=addBookmark&id_menu=voicemail"; check "_tlaniautils: bookmark added" has '"action":"add"'
hit "_tlaniautils: remove bookmark" "200" "$UT" --data "action=deleteBookmark&id_menu=voicemail"; check "_tlaniautils: bookmark removed" has '"action":"delete"'
hit "_tlaniautils: menu color" "200" "$UT" --data "action=changeColorMenu&menuColor=%23123456"
hit "_tlaniautils: toggle tab" "200" "$UT" --data "action=saveNeoToggleTab&id_menu=voicemail&action_status=false"
check "session: re-login with changed password" login guitest1 $UPW $UJ
J=$AJ
# El registro en línea (cloud.issabel.org) se eliminó en tlania-framework 5.0.0-27, por eso no se prueba.
L="$base/index.php?menu=language"
hit "language: form" "200" "$L"
hit "language: switch to es" "302" "$L" --data "language=es&save_language=Save"
check "language: es stored" test "$(sqlite3 /var/www/db/settings.db "SELECT value FROM settings WHERE key='language'")" = es
hit "language: page in Spanish" "200" "$base/index.php?menu=userlist"; check "language: Spanish labels" has 'Usuario'
hit "language: unsupported rejected" "200" "$L" --data "language=xx&save_language=Save"
hit "language: revert" "302" "$L" --data "language=$SET_LANG&save_language=Save"
check "language: reverted" test "$(sqlite3 /var/www/db/settings.db "SELECT value FROM settings WHERE key='language'")" = "$SET_LANG"
T="$base/index.php?menu=themes_system"
hit "themes_system: form" "200" "$T"
hit "themes_system: save current theme" "302" "$T" --data "themes=$SET_THEME&changeTheme=Save"
check "themes_system: theme unchanged" test "$(sqlite3 /var/www/db/settings.db "SELECT value FROM settings WHERE key='theme'")" = "$SET_THEME"

######## pbx: extensions batch (creates the GUITEST extensions)
EB="$base/index.php?menu=extensions_batch"
cat > $W/guitest.csv <<'CSV'
"Display Name","User Extension","Secret","Tech","Voicemail Status","Voicemail Password","Call Waiting","Direct DID"
"GUITEST 7901","7901","Gt7901.Secret.Xy","pjsip","enable","7901","ENABLED",""
"GUITEST 7902","7902","Gt7902.Secret.Xy","pjsip","enable","7902","DISABLED","5557902"
CSV
hit "extensions_batch: form" "200" "$EB"
hit "extensions_batch: import CSV (with Direct DID)" "200" "$EB" -F "csvupload=Upload CSV File" -F "csvfile=@$W/guitest.csv;filename=guitest.csv"
check "extensions_batch: 2 extensions updated" has 'Total extension updated: 2'
check "extensions_batch: users stored" test "$(my asterisk -e "SELECT count(*) FROM users WHERE extension IN ('7901','7902') AND name LIKE 'GUITEST%'")" = 2
check "extensions_batch: secret stored" test "$(my asterisk -e "SELECT data FROM sip WHERE id='7901' AND keyword='secret'")" = Gt7901.Secret.Xy
check "extensions_batch: Direct DID stored" test "$(my asterisk -e "SELECT destination FROM incoming WHERE extension='5557902'")" = "from-did-direct,7902,1"
check "extensions_batch: voicemail.conf entry" grep -q '^7902 => 7902,GUITEST 7902' /etc/asterisk/voicemail.conf
check "extensions_batch: endpoints loaded in Asterisk" test "$(asterisk -rx 'pjsip show endpoints' | grep -cE 'Endpoint:  790[12]/')" = 2
hit "extensions_batch: export CSV" "200" "$EB&action=csvdownload&rawmode=yes"; cp $W/p.html $W/export.csv
check "extensions_batch: export has both extensions" test "$(grep -c '"GUITEST 790[12]","790[12]"' $W/export.csv)" = 2
hit "extensions_batch: re-import the export" "200" "$EB" -F "csvupload=Upload CSV File" -F "csvfile=@$W/export.csv;filename=export.csv"
hit "extensions_batch: export again" "200" "$EB&action=csvdownload&rawmode=yes"
check "extensions_batch: export/import round trip identical" cmp -s $W/p.html $W/export.csv
printf '"Display Name","User Extension"\n"x","7999"\n' > $W/bad.csv
hit "extensions_batch: CSV without required columns" "200" "$EB" -F "csvupload=Upload CSV File" -F "csvfile=@$W/bad.csv;filename=bad.csv"; check "extensions_batch: header error shown" has 'Verify the header'
hit "extensions_batch: non-.csv upload" "200" "$EB" -F "csvupload=Upload CSV File" -F "csvfile=@$W/bad.csv;filename=bad.txt"; check "extensions_batch: extension error shown" has 'It must be csv'
QR="$base/index.php?menu=qr_batch"
hit "qr_batch: form" "200" "$QR"
QIP=$(grep -oE "<option value='[0-9.]+'" $W/p.html | head -1 | grep -oE '[0-9.]+')
QT=$(grep -oE "<option value='[A-Za-z][^']*'" $W/p.html | head -1 | sed "s/<option value='//; s/'//")
hit "qr_batch: QR list" "200" "$QR" --data "action=qrlist&template=$QT&asteriskip=$QIP&generate=Generate"
check "qr_batch: QR images for GUITEST extensions" test "$(grep -c 'data:image/png' $W/p.html)" -ge 2
hit "qr_batch: QR list without parameters" "200" "$QR" --data "action=qrlist"
hit "userlist: assign extension 7901 to guitest1" "302" "$U&action=edit&id_user=$UID1" --data-urlencode name=guitest1 --data-urlencode "description=GUITEST edited" --data "password1=********&password2=********&group=$GID&extension=7901&id_user=$UID1&save=Save"
check "userlist: extension stored" test "$(acl "SELECT extension FROM acl_user WHERE id=$UID1")" = 7901
login guitest1 $UPW $UJ

######## system: dashboard and applets
DB="$base/index.php?menu=dashboard&rawmode=yes"
hit "dashboard: applet grid" "200" "$base/index.php?menu=dashboard"
for a in $(grep -oE 'Applet_[A-Za-z]+' $W/p.html | sort -u | sed 's/Applet_//'); do
    hit "dashboard (admin): $a getContent" "200" "$DB&applet=$a&action=getContent"
done
hit "dashboard: SystemResources update" "200" "$DB&applet=SystemResources&action=updateStatus"; check "dashboard: gauges returned" has 'cpugauge'
hit "dashboard: CommunicationActivity update" "200" "$DB&applet=CommunicationActivity&action=updateStatus"
hit "dashboard: HardDrives dirspacereport" "200" "$DB&applet=HardDrives&action=dirspacereport"
hit "dashboard: HardDrives graphic" "200" "$DB&applet=HardDrives&action=graphic&percent=42"
hit "dashboard: ProcessesStatus rejects unknown service" "200" "$DB&applet=ProcessesStatus&action=processcontrol_restart&process=bogus"; check "dashboard: invalid service message" has 'Invalid service'
hit "applet_admin: form" "200" "$base/index.php?menu=applet_admin"
J=$UJ
hit "applet_admin (user): form" "200" "$base/index.php?menu=applet_admin"
ids=$(grep -oE 'name="chkdau_[0-9]+"' $W/p.html | grep -oE '[0-9]+'); d="save_new=Save"; for i in $ids; do d+="&chkdau_$i=on"; done
hit "applet_admin (user): activate every applet" "200" "$base/index.php?menu=applet_admin" --data "$d"
check "applet_admin (user): all applets active" test "$(grep -c 'checked="checked"' $W/p.html)" = "$(echo $ids | wc -w)"
hit "applet_admin (user): none selected refused" "200" "$base/index.php?menu=applet_admin" --data "save_new=Save"; check "applet_admin: at least one applet message" has 'at least one applet'
hit "dashboard (user): applet grid" "200" "$base/index.php?menu=dashboard"
order=$(grep -oE 'Applet_[A-Za-z]+' $W/p.html | awk '!s[$0]++')
for a in $order; do hit "dashboard (user): ${a#Applet_} getContent" "200" "$DB&applet=${a#Applet_}&action=getContent"; done
rev=$(echo "$order" | tac); d="action=updateOrder"; for a in $rev; do d+="&appletorder[]=$a"; done
hit "dashboard (user): reorder applets" "200" "$DB" --data "$d"; check "dashboard: reorder accepted" has '"status":"success"'
J=$AJ

######## pbx: voicemail
for x in 7901 7902; do
    runuser -u asterisk -- mkdir -p /var/spool/asterisk/voicemail/default/$x/INBOX
    now=$(date +%s); f=/var/spool/asterisk/voicemail/default/$x/INBOX/msg0000
    printf '[message]\norigmailbox=%s\ncontext=from-internal\nmacrocontext=\nexten=%s\nrdnis=unknown\npriority=1\ncallerchan=PJSIP/guitest-00000001\ncallerid="GUITEST" <5550100>\norigdate=%s\norigtime=%s\ncategory=\nmsg_id=%s-%s\nflag=\nduration=2\n' $x $x "$(date -u)" $now $now $x > $f.txt
    mkwav $f.wav 2; chown asterisk:asterisk $f.txt $f.wav
done
VM="$base/index.php?menu=voicemail"
hit "voicemail (admin): list" "200" "$VM"; check "voicemail (admin): both messages listed" test "$(grep -c 5550100 $W/p.html)" = 2
hit "voicemail: listen popup" "200" "$VM&action=display_record&ext=7902&name=msg0000&rawmode=yes"; check "voicemail: audio element" has '<audio'
hit "voicemail: download" "200" "$VM&action=download&ext=7902&name=msg0000&rawmode=yes"
check "voicemail: download identical" cmp -s $W/p.html /var/spool/asterisk/voicemail/default/7902/INBOX/msg0000.wav
hit "voicemail: bad message name" "404" "$VM&action=download&ext=7901&name=../../x&rawmode=yes"
DT=$(LC_ALL=C date +'%d %b %Y')  # the date pickers send English month names; the guest locale is es_MX ("dic")
hit "voicemail: date filter today" "200" "$VM" --data-urlencode "date_start=$DT" --data-urlencode "date_end=$DT" --data filter=Show; check "voicemail: today shows both" test "$(grep -c 5550100 $W/p.html)" = 2
hit "voicemail: date filter 2020" "200" "$VM" --data-urlencode "date_start=01 Jan 2020" --data-urlencode "date_end=02 Jan 2020" --data filter=Show; check "voicemail: 2020 shows none" test "$(grep -c 5550100 $W/p.html)" = 0
J=$UJ
hit "voicemail (user): list own" "200" "$VM"; check "voicemail (user): only own message" test "$(grep -c 5550100 $W/p.html)" = 1
hit "voicemail (user): download other mailbox denied" "403" "$VM&action=download&ext=7902&name=msg0000&rawmode=yes"
hit "voicemail (user): config form" "200" "$VM" --data config=1
hit "voicemail (user): save config" "200" "$VM" --data "save=Save&status=Enable&email=guitest@example.com&pager_email=&password=7911&password_confir=7911&email_attach=Yes&play_cid=No&play_envelope=No&delete_vmail=No"
check "voicemail (user): voicemail.conf updated" grep -q '^7901 => 7911,GUITEST 7901,guitest@example.com,,attach=yes' /etc/asterisk/voicemail.conf
hit "voicemail (user): password mismatch refused" "200" "$VM" --data "save=Save&status=Enable&email=guitest@example.com&password=1&password_confir=2&email_attach=No&play_cid=No&play_envelope=No&delete_vmail=No"
check "voicemail (user): mismatch kept old password" grep -q '^7901 => 7911,' /etc/asterisk/voicemail.conf
hit "voicemail (user): applet" "200" "$DB&applet=Voicemails&action=getContent"; check "voicemail (user): applet lists message" has '5550100'
hit "voicemail (user): delete other mailbox refused" "200" "$VM" --data "submit_eliminar=Delete&voicemails[]=7902,msg0000"
check "voicemail (user): other message kept" test -f /var/spool/asterisk/voicemail/default/7902/INBOX/msg0000.txt
hit "voicemail (user): delete own" "200" "$VM" --data "submit_eliminar=Delete&voicemails[]=7901,msg0000"
check "voicemail (user): own message deleted" test ! -f /var/spool/asterisk/voicemail/default/7901/INBOX/msg0000.txt
J=$AJ
hit "voicemail (admin): delete" "200" "$VM" --data "submit_eliminar=Delete&voicemails[]=7902,msg0000"
check "voicemail (admin): message deleted" test ! -f /var/spool/asterisk/voicemail/default/7902/INBOX/msg0000.wav

######## pbx: monitoring
runuser -u asterisk -- mkdir -p "$MONDIR"
TS=$(date +%Y%m%d-%H%M%S); F1="internal-7902-7901-$TS-1999999999.7901.wav"; F2="out-5551234-7901-$TS-1999999999.7902.wav"
mkwav "$MONDIR/$F1" 1; mkwav "$MONDIR/$F2" 1; chown asterisk:asterisk "$MONDIR/$F1" "$MONDIR/$F2"
my asteriskcdrdb -e "INSERT INTO cdr (calldate,clid,src,dst,dcontext,channel,dstchannel,lastapp,lastdata,duration,billsec,disposition,amaflags,accountcode,uniqueid,userfield,recordingfile,cnum) VALUES
 (NOW(),'\"GUITEST\" <7902>','7902','7901','from-internal','PJSIP/7902-1','PJSIP/7901-2','Dial','PJSIP/7901',12,10,'ANSWERED',3,'','1999999999.7901','GUITEST','$F1','7902'),
 (NOW(),'\"GUITEST\" <7901>','7901','5551234','from-internal','PJSIP/7901-3','','Dial','PJSIP/x',22,20,'ANSWERED',3,'','1999999999.7902','GUITEST','$MONDIR/$F2','7901')"
MO="$base/index.php?menu=monitoring"
hit "monitoring: list" "200" "$MO"; check "monitoring: both recordings listed" test "$(grep -oE '1999999999\.790[12]' $W/p.html | sort -u | wc -l)" = 2
url=$(grep -oE "playaudio\(\\\\?'[^']*1999999999\.7901[^']*" $W/p.html | head -1 | sed "s/.*'//; s#\\\\/#/#g; s/&amp;/\&/g")
hit "monitoring: Listen resolves the audio URL" "200" "$url"; aurl=$(sed 's/&amp;/\&/g' $W/p.html)
check "monitoring: Listen returns a download URL" grep -q 'action=download' <<< "$aurl"
hit "monitoring: play the returned URL" "200" "$aurl"; check "monitoring: played audio is the recording" cmp -s $W/p.html "$MONDIR/$F1"
hit "monitoring: check_recordings" "200" "$MO" --data "action=check_recordings&rawmode=yes&recording_ids[]=1999999999.7901&recording_ids[]=1999999999.7902"
check "monitoring: both recordings available" has '"1999999999.7901":true,"1999999999.7902":true'
hit "monitoring: download by absolute path" "200" "$MO&action=download&id=1999999999.7902&rawmode=yes"; check "monitoring: download identical" cmp -s $W/p.html "$MONDIR/$F2"
hit "monitoring: filter src=7901" "200" "$MO" --data-urlencode "date_start=$DT" --data-urlencode "date_end=$DT" --data "filter_field=src&filter_value=7901&limit=1000"
check "monitoring: filter keeps only 1999999999.7902" test "$(grep -oE '1999999999\.790[12]' $W/p.html | sort -u | paste -sd' ')" = 1999999999.7902
hit "monitoring: filter outgoing" "200" "$MO" --data-urlencode "date_start=$DT" --data-urlencode "date_end=$DT" --data "filter_field=recordingfile&filter_value_recordingfile=outgoing&limit=1000"
check "monitoring: outgoing filter" test "$(grep -oE '1999999999\.790[12]' $W/p.html | sort -u | paste -sd' ')" = 1999999999.7902
perms voicemail userlist dashboard applet_admin myex_config recordings monitoring
J=$UJ
hit "monitoring (user): list own calls" "200" "$MO"; check "monitoring (user): own calls listed" has '1999999999\.7901'
hit "monitoring (user): delete refused" "200" "$MO" --data "submit_eliminar=yes&uniqueid=1999999999.7902"
check "monitoring (user): recording kept" test -f "$MONDIR/$F2"
J=$AJ
hit "monitoring (admin): delete" "200" "$MO" --data "submit_eliminar=yes&uniqueid=1999999999.7902"
check "monitoring: file removed and CDR marked deleted" test ! -f "$MONDIR/$F2" -a "$(my asteriskcdrdb -e "SELECT recordingfile FROM cdr WHERE uniqueid='1999999999.7902'")" = deleted

######## pbx: conference
CF="$base/index.php?menu=conference"
hit "conference: list" "200" "$CF"
hit "conference: new form" "200" "$CF" --data new_conference=New
hit "conference: create GUITEST conf" "302" "$CF" --data-urlencode "start_time=$(date +'%Y-%m-%d %H:%M')" --data "add_conference=Save&conference_name=GUITEST+conf&conference_owner=7901&moderator_pin=4321&moderator_options_1=on&user_pin=1234&user_options_1=on&duration=1&duration_min=0&conference_number=79901&max_participants=5"
BID=$(my meetme -e "SELECT bookId FROM booking WHERE roomNo='79901' AND confDesc='GUITEST conf'")
check "conference: booking stored" test "$(my meetme -e "SELECT CONCAT(roomPass,'|',silPass,'|',maxUser,'|',confOwner) FROM booking WHERE bookId='$BID'")" = "1234|4321|5|7901"
hit "conference: equal PINs refused" "200" "$CF" --data-urlencode "start_time=$(date +'%Y-%m-%d %H:%M')" --data "add_conference=Save&conference_name=GUITEST+bad&moderator_pin=1111&user_pin=1111&duration=1&duration_min=0&conference_number=79902&max_participants=5"
check "conference: equal PIN message" has 'must not be equal'
hit "conference: current list" "200" "$CF&conference=Current_Conferences"; check "conference: listed" has 'GUITEST conf'
hit "conference: name filter" "200" "$CF" --data "conference=Current_Conferences&filter=GUITEST"; check "conference: filter finds it" has 'GUITEST conf'
hit "conference: name filter no match" "200" "$CF" --data "conference=Current_Conferences&filter=nomatchxyz"; check "conference: filter excludes it" bash -c "! grep -q 'GUITEST conf' $W/p.html"
hit "conference: future list" "200" "$CF" --data "conference=Future_Conferences"
hit "conference: past list" "200" "$CF" --data "conference=Past_Conferences"
hit "conference: view" "200" "$CF&accion=view_conference&conferenceId=$BID"
if grep -q 'exten => 600,1,Answer' /etc/asterisk/extensions_custom.conf 2>/dev/null; then
    asterisk -rx "channel originate Local/600@test application ConfBridge booking_79901,default_bridge,default_user" >/dev/null; sleep 2
    hit "conference: callers" "200" "$CF&accion=show_callers&roomNo=79901"
    key=$(grep -oE 'name="mute_[0-9a-f]+"' $W/p.html | head -1 | sed 's/name="mute_//; s/"//')
    check "conference: participant listed" test -n "$key"
    hit "conference: mute" "302" "$CF&accion=show_callers&roomNo=79901" --data "callers_mute=Mute&roomNo=79901&mute_$key=on"
    check "conference: muted in ConfBridge" bash -c "asterisk -rx 'confbridge list booking_79901' | grep -qE 'Local/600@test.* m '"
    hit "conference: callers show Muted" "200" "$CF&accion=show_callers&roomNo=79901"; check "conference: Muted status" has '>Muted<'
    hit "conference: kick all" "302" "$CF&accion=show_callers&roomNo=79901" --data "callers_kick_all=Kick+All&roomNo=79901"
    for i in $(seq 1 30); do [[ "$(asterisk -rx 'confbridge list booking_79901')" == *Local/600* ]] || break; sleep 1; done
    check "conference: participants kicked" bash -c "! asterisk -rx 'confbridge list booking_79901' | grep -q 'Local/600'"
else skip "conference: live participant (test dialplan 600@test missing)"; fi
hit "conference: invite non-numeric device refused" "200" "$CF&accion=show_callers&roomNo=79901" --data "caller_invite=Invite&roomNo=79901&device=abc"; check "conference: numeric device message" has 'must be numeric'
hit "conference: delete" "200" "$CF" --data "delete_conference=Delete&conference_$BID=on"
check "conference: booking deleted" test "$(my meetme -e "SELECT count(*) FROM booking WHERE bookId='$BID'")" = 0

######## pbx: tools
AC="$base/index.php?menu=asterisk_cli"
hit "asterisk_cli: core show version" "200" "$AC" --data-urlencode "txtCommand=core show version"; check "asterisk_cli: version output" has 'Asterisk [0-9]+'
hit "asterisk_cli: write command denied" "200" "$AC" --data-urlencode "txtCommand=core stop now"; check "asterisk_cli: denied message" has 'Command denied'
FE="$base/index.php?menu=file_editor"
hit "file_editor: list" "200" "$FE"
hit "file_editor: filter" "200" "$FE" --data "file=custom&filter=Filter"; check "file_editor: filter shows *_custom.conf" has 'file=extensions_custom\.conf'
hit "file_editor: read extensions_custom.conf" "200" "$FE&action=edit&file=extensions_custom.conf"; check "file_editor: content shown" has 'exten =&gt;'
hit "file_editor: traversal refused" "302" "$FE&action=edit&file=../../etc/passwd"
hit "file_editor: create guitest_gui.conf" "200" "$FE&action=new" --data "Guardar=Save&basename=guitest_gui&content=%3B+GUITEST+v1%0D%0A"
check "file_editor: file created" test "$(cat /etc/asterisk/guitest_gui.conf)" = "; GUITEST v1"
hit "file_editor: write guitest_gui.conf" "200" "$FE&action=edit&file=guitest_gui.conf" --data "Guardar=Save&content=%3B+GUITEST+v2%0D%0A"
check "file_editor: file rewritten (CRLF -> LF)" test "$(cat /etc/asterisk/guitest_gui.conf)" = "; GUITEST v2"
hit "file_editor: existing name refused" "200" "$FE&action=new" --data "Guardar=Save&basename=guitest_gui&content=x"; check "file_editor: exists message" has 'already exists'
hit "file_editor: path in new name refused" "200" "$FE&action=new" --data "Guardar=Save&basename=../guitest&content=x"; check "file_editor: no file outside /etc/asterisk" test ! -e /etc/guitest.conf
hit "file_editor: reload Asterisk" "200" "$FE&action=edit&file=guitest_gui.conf" --data "Reload=Reload"; check "file_editor: reloaded" has 'Asterisk has been reloaded'
FS="$base/index.php?menu=festival"
hit "festival: status" "200" "$FS"
if has 'Festival is not installed'; then
    hit "festival: activate without festival" "200" "$FS&rawmode=yes" --data "action=change&status=activate"; check "festival: not installed message" has 'Festival is not installed'
else skip "festival: activate/deactivate (festival installed, not toggled)"; fi
RC="$base/index.php?menu=recordings"
mkwav $W/guitest_rec.wav 1; cp $W/guitest_rec.wav $W/bad.php
J=$UJ
hit "recordings (user): form" "200" "$RC"
hit "recordings (user): upload wav" "200" "$RC" -F save=Save -F option_record=by_file -F "file_record=@$W/guitest_rec.wav"; check "recordings: saved message" has 'The recording was saved'
check "recordings: file stored" cmp -s $W/guitest_rec.wav /var/lib/asterisk/sounds/custom/7901/guitest_rec.wav
hit "recordings (user): non-audio name refused" "200" "$RC" -F save=Save -F option_record=by_file -F "file_record=@$W/bad.php"; check "recordings: upload attack message" has 'Possible file upload attack'
runuser -u asterisk -- mkdir -p /var/spool/asterisk/tmp; cp $W/guitest_rec.wav /var/spool/asterisk/tmp/7901-guitest.wav; chown asterisk:asterisk /var/spool/asterisk/tmp/7901-guitest.wav
hit "recordings (user): save phone recording" "200" "$RC" --data "save=Save&option_record=by_record&filename=guitest_rec2"
check "recordings: phone recording stored" test -f /var/lib/asterisk/sounds/custom/7901/guitest_rec2.wav
J=$AJ
hit "pbxadmin: frame" "200" "$base/index.php?menu=pbxadmin"; check "pbxadmin: iframe /admin/" has 'src="/admin/"'
hit "pbxadmin: tlaniaPBX with the Tlania session" "200" "$base/admin/config.php"; check "pbxadmin: no separate login" bash -c "! grep -q 'name=\"username\"' $W/p.html"

######## my_extension
MX="$base/index.php?menu=myex_config"
hit "myex_config (admin, no extension)" "200" "$MX"; check "myex_config: no-extension notice" has 'no extension number associated'
J=$UJ
hit "myex_config (user): form" "200" "$MX"; tok=$(grep -oE "name='myex_csrf' value='[0-9a-f]+'" $W/p.html | head -1 | sed "s/.*value='//; s/'//")
check "myex_config: CSRF token and legend" bash -c "[ -n '$tok' ] && grep -q 'GUITEST 7901 (7901)' $W/p.html"
rec="recording_out_external=dontcare&recording_in_internal=dontcare&recording_out_internal=dontcare&recording_ondemand=disabled&recording_priority=10&call_forward_U=off&phone_number_CFU=&call_forward_B=off&phone_number_CFB="
hit "myex_config: save without CSRF token refused" "200" "$MX" --data "save_new=Save&do_not_disturb=on&call_waiting=on&call_forward=off&phone_number_CF=&recording_in_external=dontcare&$rec"; check "myex_config: expired form message" has 'form has expired'
check "myex_config: DND untouched" bash -c "! asterisk -rx 'database show DND/7901' | grep -q YES"
hit "myex_config: enable DND + call forward + recording" "200" "$MX" --data "save_new=Save&myex_csrf=$tok&do_not_disturb=on&call_waiting=off&call_forward=on&phone_number_CF=5551234&recording_in_external=always&$rec"
check "myex_config: saved message" has 'saved correctly'
check "myex_config: astdb DND/CF/CW/recording" bash -c "asterisk -rx 'database show DND/7901' | grep -q YES && asterisk -rx 'database show CF/7901' | grep -q 5551234 && ! asterisk -rx 'database show CW/7901' | grep -q ENABLED && asterisk -rx 'database show AMPUSER/7901/recording/in/external' | grep -q always"
hit "myex_config: revert" "200" "$MX" --data "save_new=Save&myex_csrf=$tok&do_not_disturb=off&call_waiting=on&call_forward=off&phone_number_CF=&recording_in_external=dontcare&$rec"
check "myex_config: astdb reverted" bash -c "! asterisk -rx 'database show DND/7901' | grep -q YES && ! asterisk -rx 'database show CF/7901' | grep -q 5551234 && asterisk -rx 'database show CW/7901' | grep -q ENABLED"
hit "myex_config: QR code" "200" "$MX&action=qrcode&rawmode=yes&template=$QT&asteriskip=$QIP"; check "myex_config: QR PNG" has '^iVBORw0KGgo'
hit "myex_config: QR without brand" "200" "$MX&action=qrcode&rawmode=yes"; check "myex_config: QR hint" has 'Select a phone brand'
hit "dashboard (user): Calls applet with extension" "200" "$DB&applet=Calls&action=getContent"; check "dashboard: Calls applet answers" has '"status":"success"'
J=$AJ

######## system: network, DHCP, ping, shutdown, hardware, beta channel, date/time, currency
NP="$base/index.php?menu=network_parameters"
hit "network_parameters: view" "200" "$NP"
dev=$(grep -oE 'action=editInterfase&(amp;)?id=[A-Za-z0-9.-]+' $W/p.html | head -1 | sed 's/.*id=//')
hit "network_parameters: edit form" "200" "$NP" --data edit=Edit; check "network_parameters: host shown" has 'name="host" value="[^"]+"'
if [ -n "$dev" ]; then
    hit "network_parameters: interface form ($dev)" "200" "$NP&action=editInterfase&id=$dev"; check "network_parameters: interface IP shown" has 'name="ip" value="[0-9.]+"'
    hit "network_parameters: interface validation (not applied)" "200" "$NP" --data "save_interfase_changes=Apply&dev_id=$dev&type=static&ip=300.1.1.1&mask=255.255.255.0"; check "network_parameters: invalid IP refused" has 'following fields contain errors'
else skip "network_parameters: no interface listed"; fi
hit "network_parameters: parameters validation (not applied)" "200" "$NP" --data "save_network_changes=Save&host=bad_host!&dns1=999.1.1.1&dns2=&gateway=1.2.3&gateway_dev="; check "network_parameters: invalid values refused" has 'following fields contain errors'
hit "dhcp_server: status" "200" "$base/index.php?menu=dhcp_server"
hit "dhcp_server: invalid range refused (not applied)" "200" "$base/index.php?menu=dhcp_server" --data "in_actualizar_conf_red=Update&in_ip_ini_1=999&in_ip_ini_2=0&in_ip_ini_3=2&in_ip_ini_4=10&in_ip_fin_1=192&in_ip_fin_2=0&in_ip_fin_3=2&in_ip_fin_4=20&in_lease_time=7200"
check "dhcp_server: Kea config unchanged" cmp -s /etc/kea/kea-dhcp4.conf $W/kea-dhcp4.conf.bak
if [ "$(systemctl is-active kea-dhcp4 2>/dev/null)" != active ] && [ "$(systemctl is-active kea-dhcp4-server 2>/dev/null)" != active ]; then
    exp=$(( $(date +%s) + 3600 ))
    # Debian: /var/lib/kea appears at kea-dhcp4's first start; created for the test, removed after
    KEADIR_NEW=0; [ -d /var/lib/kea ] || { mkdir -p /var/lib/kea; KEADIR_NEW=1; }
    printf 'address,hwaddr,client_id,valid_lifetime,expire,subnet_id,fqdn_fwd,fqdn_rev,hostname,state,user_context,pool_id\n192.0.2.77,02:00:00:00:00:77,,3600,%s,1,0,0,guitest-lease,0,,0\n' $exp > /var/lib/kea/kea-leases4.csv
    hit "dhcp_clientlist: lease listed" "200" "$base/index.php?menu=dhcp_clientlist"; check "dhcp_clientlist: GUITEST lease shown" has '192\.0\.2\.77'
    hit "dhcp_clientlist: lease details" "200" "$base/index.php?menu=dhcp_clientlist&action=see_dhcpclient&id=1"; check "dhcp_clientlist: details" has '02:00:00:00:00:77'
    if [ -f $W/kea-leases4.csv.bak ]; then cp -p $W/kea-leases4.csv.bak /var/lib/kea/kea-leases4.csv; else rm -f /var/lib/kea/kea-leases4.csv; fi
    [ $KEADIR_NEW = 1 ] && rmdir /var/lib/kea
    DM="$base/index.php?menu=dhcp_by_mac"
    hit "dhcp_by_mac: list" "200" "$DM"
    hit "dhcp_by_mac: new form" "200" "$DM" --data new_dhcpconft=1
    hit "dhcp_by_mac: create guitest-host" "302" "$DM" --data "save_dhcp=Save&hostname=guitest-host&ipaddress=192.0.2.88&macaddress=02:00:00:00:00:88"
    HID=$(sqlite3 /var/www/db/network.db "SELECT id FROM dhcp_conf WHERE hostname='guitest-host'")
    check "dhcp_by_mac: stored" test -n "$HID"
    hit "dhcp_by_mac: view" "200" "$DM&action=view_dhcpconf&id=$HID"; check "dhcp_by_mac: view shows host" has 'guitest-host'
    hit "dhcp_by_mac: edit form" "200" "$DM" --data "edit_dhcpconf=Edit&id=$HID"
    hit "dhcp_by_mac: update" "302" "$DM" --data "update_dhacp=Save&id=$HID&hostname=guitest-host2&ipaddress=192.0.2.89&macaddress=02:00:00:00:00:89"
    check "dhcp_by_mac: update stored" test "$(sqlite3 /var/www/db/network.db "SELECT hostname||'|'||ipaddress||'|'||macaddress FROM dhcp_conf WHERE id=$HID")" = "guitest-host2|192.0.2.89|02:00:00:00:00:89"
    hit "dhcp_by_mac: filter" "200" "$DM" --data "filter_field=hostname&filter_value=guitest&show=Show"; check "dhcp_by_mac: filter finds host" has 'guitest-host2'
    hit "dhcp_by_mac: invalid MAC refused" "200" "$DM" --data "save_dhcp=Save&hostname=guitest-bad&ipaddress=192.0.2.90&macaddress=zz"
    check "dhcp_by_mac: invalid not stored" test -z "$(sqlite3 /var/www/db/network.db "SELECT id FROM dhcp_conf WHERE hostname='guitest-bad'")"
    hit "dhcp_by_mac: delete" "302" "$DM" --data "delete_dhcpConf=Delete&DhcpConfID_$HID=on"
    check "dhcp_by_mac: deleted" test -z "$(sqlite3 /var/www/db/network.db "SELECT id FROM dhcp_conf WHERE id=$HID")"
    cp -p $W/kea-dhcp4.conf.bak /etc/kea/kea-dhcp4.conf
else skip "dhcp_clientlist/dhcp_by_mac: kea-dhcp4 is running, leases and reservations not touched"; fi
PG="$base/index.php?menu=ping"
hit "ping: form" "200" "$PG"
hit "ping: ping 127.0.0.1" "200" "$PG" --data "send=ping&ping_hostname=127.0.0.1"; check "ping: frame URL" has 'modules/ping/generate.php'
hit "ping: run ping" "200" "$base/modules/ping/generate.php?send=ping&hostname=127.0.0.1"; check "ping: 0% packet loss" has ' 0% packet loss'
hit "ping: run tracepath" "200" "$base/modules/ping/generate.php?send=tracepath&hostname=127.0.0.1"; check "ping: tracepath resume" has 'Resume: pmtu'
hit "ping: option injection refused" "200" "$PG" --data "send=ping&ping_hostname=-c1;id"; check "ping: invalid host message" has 'Invalid host'
check "ping: generate.php needs a session" bash -c "curl -sk '$base/modules/ping/generate.php?send=ping&hostname=127.0.0.1' | grep -q Unauthorized"
hit "shutdown: confirmation form" "200" "$base/index.php?menu=shutdown"; check "shutdown: halt/reboot choices" has 'name="shutdown_mode" value="2"'
hit "shutdown: invalid mode only (nothing executed)" "200" "$base/index.php?menu=shutdown" --data "submit_accept=Accept&shutdown_mode=9"; check "shutdown: invalid mode message" has 'Invalid mode'
check "shutdown: system still running" bash -c "systemctl is-system-running | grep -qE 'running|degraded'"
hit "hardware_detector: ports" "200" "$base/index.php?menu=hardware_detector"
BC="$base/index.php?menu=betachannel"
hit "betachannel: form" "200" "$BC"
cur=0; [[ "$(grep -oE 'name="beta_channel_status"[^>]*' $W/p.html)" == *checked* ]] && cur=1
# APT sources (deb822 .sources, legacy sources.list and .list files)
REPOS=$(ls /etc/apt/sources.list /etc/apt/sources.list.d/*.sources /etc/apt/sources.list.d/*.list 2>/dev/null)
# La suite puede llegar por la entrada estándar (bash -s sobre ssh): sin nombres de archivo,
# md5sum leería el resto del script y la suite terminaría en silencio con código 0; por eso
# no encontrar archivos de repositorio se considera un fallo.
check "betachannel: repository files found" test -n "$REPOS"
: > $W/repos.md5; [ -n "$REPOS" ] && md5sum $REPOS < /dev/null > $W/repos.md5
hit "betachannel: save current state ($cur)" "200" "$BC&rawmode=yes" --data "action=update_beta_channel_status&new_beta_channel_status=$cur"; check "betachannel: result true" has '"result":true'
check "betachannel: repository files unchanged" bash -c "[ -s $W/repos.md5 ] && md5sum -c --quiet $W/repos.md5 < /dev/null"
TC="$base/index.php?menu=time_config"
hit "time_config: form" "200" "$TC"
TZ0=$(timedatectl show -p Timezone --value); NTP0=$(timedatectl show -p NTP --value)
hit "time_config: save current zone, clock untouched" "200" "$TC" --data-urlencode "date=$(LC_ALL=C date +'%d %b %Y')" --data "ServerDate_Hour=$(date +%H)&ServerDate_Minute=$(date +%M)&ServerDate_Second=$(date +%S)&TimeZone=$TZ0&configurar_hora=0&Actualizar=Apply"
check "time_config: zone and NTP unchanged" test "$(timedatectl show -p Timezone --value)|$(timedatectl show -p NTP --value)" = "$TZ0|$NTP0"
hit "time_config: invalid date refused" "200" "$TC" --data "date=99+Foo+2026&ServerDate_Hour=1&ServerDate_Minute=1&ServerDate_Second=1&TimeZone=$TZ0&Actualizar=Apply"; check "time_config: invalid date message" has 'Date not valid'
CU="$base/index.php?menu=currency"
CUR=$(sqlite3 /var/www/db/settings.db "SELECT value FROM settings WHERE key='currency'"); [ -z "$CUR" ] && CUR='$'
hit "currency: form" "200" "$CU"
hit "currency: save current value" "200" "$CU" --data-urlencode "currency=$CUR" --data save=Save; check "currency: saved message" has 'uccessfully saved'
check "currency: value unchanged" test "$(sqlite3 /var/www/db/settings.db "SELECT value FROM settings WHERE key='currency'")" = "$CUR"

######## system: backup / restore
BR="$base/index.php?menu=backup_restore"
hit "backup_restore: list" "200" "$BR"
hit "backup_restore: backup form" "200" "$BR" --data backup=Backup
before=$(ls /var/www/backup | sort)
hit "backup_restore: backup config files + database" "200" "$BR" --data "process=Process&option_url=backup&as_config_files=on&as_db=on"; check "backup_restore: backup complete" has 'Backup Complete!'
BK=$(comm -13 <(echo "$before") <(ls /var/www/backup | sort) | head -1)
check "backup_restore: tar with options, versions and asterisk dump" bash -c "tar tf /var/www/backup/$BK | grep -q backup/a_options.xml && tar tf /var/www/backup/$BK | grep -q mysqldb_asterisk"
hit "backup_restore: listed" "200" "$BR"; check "backup_restore: new backup in the list" has "$BK"
hit "backup_restore: version detail" "200" "$BR&action=detail&file_name=$BK&rawmode=yes"
hit "backup_restore: download" "200" "$BR&action=download_file&file_name=$BK&rawmode=yes"; check "backup_restore: download identical" cmp -s $W/p.html /var/www/backup/$BK
hit "backup_restore: download outside the directory refused" "403" "$BR&action=download_file&file_name=../../etc/passwd&rawmode=yes"
cp /var/www/backup/$BK $W/guitest.tar; before=$(ls /var/www/backup | sort)
hit "backup_restore: upload" "200" "$BR" -F uploadbk=Upload -F "upload_backup_file=@$W/guitest.tar"; check "backup_restore: upload message" has 'Upload successfully'
UPF=$(comm -13 <(echo "$before") <(ls /var/www/backup | sort) | head -1)
check "backup_restore: upload stored under a managed name" bash -c "[[ '$UPF' =~ ^tlaniabackup-[0-9]{14}-up\.tar$ ]] && cmp -s $W/guitest.tar /var/www/backup/$UPF"
hit "backup_restore: restore form" "200" "$BR" --data "submit_restore[$BK]=Restore"; check "backup_restore: restore options" has 'name="as_config_files"'
hit "backup_restore: restore without options refused" "200" "$BR" --data "process=Process&option_url=restore&backup_file=$BK"; check "backup_restore: choose option message" has 'Choose an option to restore'
hit "backup_restore: restore form with a malformed button" "302" "$BR" --data "submit_restore=x"
hit "backup_restore: decrypt form with a malformed button" "200" "$BR" --data "submit_decrypt=x"
hit "backup_restore: list page" "200" "$BR"; check "backup_restore: no migrate button (Issabel 5 migrates only with tlania-import)" bash -c "! grep -q submit_migrate $W/p.html"
hit "backup_restore: delete uploaded" "200" "$BR" --data "delete_backup=Delete&chk[$UPF]=on"; check "backup_restore: uploaded file deleted" test ! -e /var/www/backup/$UPF
hit "backup_restore: delete invalid name refused" "200" "$BR" --data "delete_backup=Delete&chk[..%2Fx]=on"; check "backup_restore: invalid file message" has 'Invalid files selected'
if [ -z "$(find /var/lib/asterisk/sounds/custom -mindepth 1 -not -path '*/custom/7901' -not -path '*/custom/7901/guitest_rec*.wav' 2>/dev/null)" ]; then
    before=$(ls /var/www/backup | sort)
    hit "backup_restore: backup GUITEST sounds" "200" "$BR" --data "process=Process&option_url=backup&as_sounds=on"; check "backup_restore: sounds backup complete" has 'Backup Complete!'
    SB=$(comm -13 <(echo "$before") <(ls /var/www/backup | sort) | head -1)
    rm -f /var/lib/asterisk/sounds/custom/7901/guitest_rec2.wav
    hit "backup_restore: restore sounds" "200" "$BR" --data "process=Process&option_url=restore&backup_file=$SB&as_sounds=on"; check "backup_restore: restore started (page polls restore_status)" has 'id="restore_status"'
    rr=$(restore_wait "$BR" 600); if [ "$rr" = ok ]; then ok "backup_restore: restore complete (restore_status state ok)"; else ko "backup_restore: restore complete (restore_status state ok) — $rr"; fi
    check "backup_restore: GUITEST sound restored" cmp -s $W/guitest_rec.wav /var/lib/asterisk/sounds/custom/7901/guitest_rec2.wav
    hit "backup_restore: delete sounds backup" "200" "$BR" --data "delete_backup=Delete&chk[$SB]=on"
else skip "backup_restore: restore (custom sounds hold foreign files)"; fi
hit "backup_restore: delete config backup" "200" "$BR" --data "delete_backup=Delete&chk[$BK]=on"; check "backup_restore: backup deleted" test ! -e /var/www/backup/$BK
AUTO=$(sqlite3 /var/www/db/FTP.db "SELECT status FROM automatic_backup WHERE id=1")
if [ -z "$AUTO" -o "$AUTO" = DISABLED ] && [ ! -f /etc/cron.d/automatic_backup.cron ] && [ ! -f /etc/cron.d/tlania-automatic-backup ]; then
    hit "backup_restore: automatic backup weekly" "200" "$BR" --data "automatic=Save&time=WEEKLY"
    check "backup_restore: weekly stored and shown" bash -c "[ \"\$(sqlite3 /var/www/db/FTP.db 'SELECT status FROM automatic_backup WHERE id=1')\" = WEEKLY ] && grep -q '<option value=\"WEEKLY\" selected' $W/p.html && grep -qs backupengine /etc/cron.d/tlania-automatic-backup /etc/cron.d/automatic_backup.cron"
    hit "backup_restore: automatic backup disabled" "200" "$BR" --data "automatic=Save&time=DISABLED"
    check "backup_restore: disabled stored, cron removed" bash -c "[ \"\$(sqlite3 /var/www/db/FTP.db 'SELECT status FROM automatic_backup WHERE id=1')\" = DISABLED ] && [ ! -f /etc/cron.d/automatic_backup.cron ] && [ ! -f /etc/cron.d/tlania-automatic-backup ]"
    hit "backup_restore: automatic delete disabled" "200" "$BR" --data "automatic_del=Save&deltime=DISABLED"
else skip "backup_restore: automatic backup (configured by someone else)"; fi
if [ -z "$(sqlite3 /var/www/db/FTP.db 'SELECT id FROM serverFTP')" ]; then
    hit "backup_restore: FTP form" "200" "$BR" --data view_form_FTP=1
    hit "backup_restore: FTP settings save" "200" "$BR" --data "save_new_FTP=Save&server=127.0.0.1&port=2121&user=guitest&password=GUITESTpw&pathServer=/guitest"
    check "backup_restore: FTP settings stored" test "$(sqlite3 /var/www/db/FTP.db "SELECT server||'|'||user FROM serverFTP")" = "127.0.0.1|guitest"
else skip "backup_restore: FTP settings (configured by someone else)"; fi
cp -p $W/FTP.db.bak /var/www/db/FTP.db

######## cleanup through the GUI, then logout
hit "userlist: current user cannot delete itself" "200" "$U" --data "delete=Delete&id_user=1"
check "userlist: admin kept" test -n "$(acl "SELECT id FROM acl_user WHERE id=1")"
hit "userlist: delete guitest1" "200" "$U" --data "delete=Delete&id_user=$UID1"
check "userlist: guitest1 deleted" test -z "$(acl "SELECT id FROM acl_user WHERE id=$UID1")"
if login guitest1 $UPW $W/x.jar; then ko "session: deleted user cannot log in"; else ok "session: deleted user cannot log in"; fi
hit "grouplist: delete GUITEST group" "200" "$G" --data "delete=Delete&id_group=$GID"
check "grouplist: group deleted" test -z "$(acl "SELECT id FROM acl_group WHERE id=$GID")"
hit "session: logout" "302 200" "$base/index.php?logout=yes"
check "session: logged out" bash -c "curl -sk -b $AJ '$base/index.php?menu=userlist' | grep -q 'name=\"input_user\"'"

echo "RESUMEN: PASS=$P FAIL=$F SKIP=$S"
[ "$F" -eq 0 ]
INNER
rc=$?
exit $rc
