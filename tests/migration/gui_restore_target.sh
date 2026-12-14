#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# gui_restore_target.sh: origen (a) "camino 1" en el destino Tlania, como root: un tar de backupengine
# de la plataforma anterior (issabelbackup-*.tar) se sube y se restaura mediante el módulo de respaldo
# de la GUI (menú backup_restore, las mismas solicitudes que envía la página), luego se verifica contra
# la captura del sistema de referencia. Lo ejecuta gui_restore.sh; usable solo en un destino de laboratorio.
#
#   gui_restore_target.sh --tar TAR --gui-pass FILE [--source-gui-pass FILE] [--out RESULT]
#                         [--base URL] [--timeout SECONDS]
#
# --gui-pass         archivo 0600: la contraseña de admin del destino limpio (inicio de sesión antes de la restauración)
# --source-gui-pass  archivo 0600: la contraseña de admin del respaldo (R7 tras la restauración; SKIP sin ella)
# --base             dirección de la GUI (por omisión https://127.0.0.1)
# Salida (RESULT, por omisión stdout): una línea "PASS|FAIL|SKIP<TAB>id<TAB>detail" por aserción:
#   upload, restore (restore_status ok), A1 cinco bases de datos de aplicación, A2 filas de tlaniapbx_settings
#   = 240 (mariadb.txt de la línea base; 241 es el "límite conocido L7": install_amp agrega una llave faltante), A3 ninguna
#   tabla issabelpbx_*, A4/A5 filas por tabla de menu.db/acl.db = las del respaldo (cada id faltante
#   nombrado), R7 inicio de sesión de admin con la contraseña del respaldo, R8 tlania-name-migration --scan rc 0,
#   R16 0 unidades fallidas y 0 denegaciones de AppArmor.
# Exit: 0 sin FAIL; 1 un FAIL; 2 uso. La copia subida se elimina al final (contiene secretos).
# Sustituciones de autoprueba: TLANIA_GR_CURL, TLANIA_GR_MYSQL, TLANIA_GR_SYSTEMCTL (comandos),
# TLANIA_GR_ROOT (prefijo de archivo).
set -u
LC_ALL=C; export LC_ALL
umask 077
tar="" gp="" sgp="" out=/dev/stdout base=https://127.0.0.1 tmo=1800
while [ $# -gt 0 ]; do
    case $1 in
        --tar) tar=${2:-}; shift 2 ;;
        --gui-pass) gp=${2:-}; shift 2 ;;
        --source-gui-pass) sgp=${2:-}; shift 2 ;;
        --out) out=${2:-}; shift 2 ;;
        --base) base=${2:-}; shift 2 ;;
        --timeout) tmo=${2:-}; shift 2 ;;
        *) sed -n '2,20p' "$0" | sed 's/^# \{0,1\}//' >&2; exit 2 ;;
    esac
done
# shellcheck disable=SC2015  # C must run when either test fails
[ -r "$tar" ] && [ -r "$gp" ] || { echo "gui_restore_target.sh: --tar and --gui-pass are required and readable" >&2; exit 2; }
case $tmo in ''|*[!0-9]*) echo "gui_restore_target.sh: --timeout must be a number" >&2; exit 2 ;; esac
R=${TLANIA_GR_ROOT:-}
CURL=${TLANIA_GR_CURL:-curl}
MYSQL=${TLANIA_GR_MYSQL:-mariadb}
BK=$R/var/www/backup DB=$R/var/www/db
W=$(mktemp -d); trap 'rm -rf "$W"' EXIT
jar=$W/jar U="$base/index.php?menu=backup_restore"
: > "$W/res"; fails=0
res() { printf '%s\t%s\t%s\n' "$1" "$2" "$3" >> "$W/res"; [ "$1" != FAIL ] || fails=$((fails + 1)); }
c() { $CURL -sk -b "$jar" -c "$jar" --max-time 120 "$@"; }
login() { # password file -> 0 cuando regresa el tablero (sin formulario de inicio de sesión)
    rm -f "$jar"; c -o /dev/null "$base/index.php" || return 1
    c -o "$W/page" --data-urlencode input_user=admin --data-urlencode "input_pass@$1" --data-urlencode submit_login=Submit "$base/index.php" || return 1
    c -o "$W/page" "$base/index.php" || return 1
    ! grep -q 'name="input_pass"' "$W/page"
}
finish() {
    [ -z "${name:-}" ] || rm -f "$BK/$name"
    cat "$W/res" > "$out"
    [ "$fails" = 0 ]; exit $?
}
tr -d '\n' < "$gp" > "$W/gp"

# ---- subida y restauración mediante el módulo de la GUI
login "$W/gp" || { res FAIL upload "admin login with the fresh target's password failed"; finish; }
# shellcheck disable=SC2012  # backup file names written by the GUI module; ls output compared before/after
before=$(ls "$BK" 2> /dev/null | sort)
c -o "$W/page" -F uploadbk=Upload -F "upload_backup_file=@$tar;filename=$(basename "$tar")" "$U"
# shellcheck disable=SC2012  # same listing as above
name=$(comm -13 <(printf '%s\n' "$before") <(ls "$BK" 2> /dev/null | sort) | head -n1)
if [ -z "$name" ]; then res FAIL upload "no new file in /var/www/backup after the upload"; finish; fi
res PASS upload "$(basename "$tar") stored by the GUI as $name"
c -o "$W/page" --data "submit_restore[$name]=Restore" "$U"
comp=""
for k in as_config_files as_db as_monitor as_sounds as_voicemail em_db em_mailbox ep_db ep_config_files menus_permissions calendar_db address_db conference_db eop_db fx_db fx_pdf; do
    comp="$comp&$k=on"
done
c -o "$W/page" --data "process=Process&option_url=restore&backup_file=$name$comp" "$U"
grep -q 'id="restore_status"' "$W/page" || { res FAIL restore "the restore did not start (no restore_status on the page)"; finish; }
st="" end=$((SECONDS + tmo))
while [ $SECONDS -lt $end ]; do
    c -o "$W/rs.json" --max-time 20 "$U&action=restore_status&rawmode=yes"
    st=$(grep -aoE '"state":"[a-z]+"' "$W/rs.json" | head -n1 | cut -d'"' -f4)
    case $st in ok|failed|none) break ;; esac
    sleep 3
done
if [ "$st" = ok ]; then res PASS restore "restore_status state ok"
else res FAIL restore "restore_status ${st:-no final state after $tmo s}: $(head -c 200 "$W/rs.json" | tr '\n\t' '  ')"; fi
for _ in $(seq 1 60); do $MYSQL -N -e 'select 1' > /dev/null 2>&1 && break; sleep 1; done

# ---- aserciones contra la captura del sistema de referencia
dbs=$($MYSQL -N -e 'show databases' 2> /dev/null)
miss=""
for d in asterisk asteriskcdrdb endpointconfig meetme roundcubedb; do printf '%s\n' "$dbs" | grep -qx "$d" || miss="$miss $d"; done
if [ -z "$miss" ]; then res PASS A1 "5 application databases present"; else res FAIL A1 "missing:$miss"; fi
n=$($MYSQL -N -e 'select count(*) from asterisk.tlaniapbx_settings' 2> /dev/null)
case $n in
    240) res PASS A2 "tlaniapbx_settings 240 rows = baseline" ;;
    241) res PASS A2 "tlaniapbx_settings 241 rows: baseline 240 + the key install_amp adds (known L7)" ;;
    *) res FAIL A2 "tlaniapbx_settings rows ${n:-unreadable} (baseline 240)" ;;
esac
old=$($MYSQL -N -e "select table_name from information_schema.tables where table_schema='asterisk' and table_name like 'issabelpbx%'" 2> /dev/null | paste -sd' ')
if [ -z "$old" ]; then res PASS A3 "no issabelpbx_* table left"; else res FAIL A3 "old tables: $old"; fi
# menu/acl: filas por tabla del archivo del respaldo contra el restaurado; se nombran los ids faltantes
mkdir -p "$W/bk"
tar -C "$W/bk" -xf "$tar" backup/menu.db backup/acl.db 2> /dev/null
for f in menu acl; do
    id=A4; [ $f = acl ] && id=A5
    if [ ! -r "$W/bk/backup/$f.db" ] || [ ! -r "$DB/$f.db" ]; then res FAIL $id "$f.db missing in the backup or on the target"; continue; fi
    d=""
    for t in $(sqlite3 "$W/bk/backup/$f.db" "select name from sqlite_master where type='table' and name not like 'sqlite_%' order by 1"); do
        a=$(sqlite3 "$W/bk/backup/$f.db" "select count(*) from \"$t\""); b=$(sqlite3 "$DB/$f.db" "select count(*) from \"$t\"" 2> /dev/null)
        [ "$a" = "$b" ] || d="$d $t:$a->${b:-absent}"
    done
    if [ -z "$d" ]; then res PASS $id "$f.db rows per table = the backup's"
    else
        gone=""
        [ $f = menu ] && gone=$(sqlite3 "$W/bk/backup/$f.db" 'select id from menu' | sort > "$W/i1"; sqlite3 "$DB/$f.db" 'select id from menu' | sort > "$W/i2"; comm -23 "$W/i1" "$W/i2" | paste -sd' ')
        [ $f = acl ] && gone=$(sqlite3 "$W/bk/backup/$f.db" 'select name from acl_resource' | sort > "$W/i1"; sqlite3 "$DB/$f.db" 'select name from acl_resource' | sort > "$W/i2"; comm -23 "$W/i1" "$W/i2" | paste -sd' ')
        res FAIL $id "$f.db rows differ:$d; ids not on the target: ${gone:-none}"
    fi
done
if [ -n "$sgp" ] && [ -r "$sgp" ]; then
    tr -d '\n' < "$sgp" > "$W/sgp"
    if login "$W/sgp"; then res PASS R7 "admin logs in with the backup's password"; else res FAIL R7 "admin login with the backup's password failed"; fi
else
    res SKIP R7 "no --source-gui-pass (the backup's admin password)"
fi
scan=$R/usr/share/tlania/migration/tlania-name-migration
conf=""; for f in "$R/etc/tlania.conf" "$R/etc/issabel.conf"; do [ -r "$f" ] && { conf=$f; break; }; done
dbpw=""; [ -z "$conf" ] || dbpw=$(sed -n 's/^mysqlrootpwd=//p' "$conf" | head -n1 | tr -d '\r')
if [ -x "$scan" ] && [ -n "$dbpw" ]; then
    # como probe.sh (R8): la base de datos asterisk y los archivos SQLite que existen (un --sqlite
    # faltante es un error de configuración, exit 2, de la herramienta); la contraseña solo en un archivo 0600
    printf '%s\n' "$dbpw" > "$W/dbpw"
    sq=(); for f in settings.db menu.db acl.db; do [ -f "$DB/$f" ] && sq+=(--sqlite "$DB/$f"); done
    "$scan" --scan --mariadb asterisk --password-file "$W/dbpw" "${sq[@]}" > "$W/scan" 2>&1; rc=$?
    if [ $rc = 0 ]; then res PASS R8 "tlania-name-migration --scan rc 0"; else res FAIL R8 "--scan rc $rc: $(tail -n3 "$W/scan" | tr '\n\t' '  ' | cut -c1-200)"; fi
else res FAIL R8 "tlania-name-migration not installed or no mysqlrootpwd in /etc/tlania.conf"; fi
fu=$(${TLANIA_GR_SYSTEMCTL:-systemctl} --failed --no-legend --plain 2> /dev/null | awk '{print $1}' | paste -sd' ')
if [ -d "$R/etc/apparmor.d" ] && command -v journalctl > /dev/null; then ad=$(journalctl -k -b --no-pager 2> /dev/null | grep -c 'apparmor="DENIED"'); else ad=n/a; fi
if [ -z "$fu" ] && { [ "$ad" = 0 ] || [ "$ad" = n/a ]; }; then res PASS R16 "0 failed units, AppArmor denials $ad"
else res FAIL R16 "failed units: ${fu:-none}; AppArmor denials $ad"; fi
finish
