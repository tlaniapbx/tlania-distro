#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# gui_restore_target_test.sh: autoprueba sin conexión de gui_restore_target.sh (origen (a) camino 1)
# con una GUI sustituta (curl), un cliente MariaDB sustituto y una raíz falsa; solo datos sintéticos.
set -u
LC_ALL=C; export LC_ALL
H=$(cd "$(dirname "$0")" && pwd)
command -v sqlite3 > /dev/null || { echo "SKIP: sqlite3 not installed"; exit 0; }
W=$(mktemp -d); trap 'rm -rf "$W"' EXIT
fail=0
check() { if eval "$2"; then echo "PASS: $1"; else echo "FAIL: $1"; fail=1; fi; }

R=$W/root; mkdir -p "$R/var/www/backup" "$R/var/www/db" "$R/usr/share/tlania/migration" "$W/bin" "$W/src/backup"
mk() { # dir: menu.db con ids $2, acl.db con recursos $3
    sqlite3 "$1/menu.db" "create table menu(id text, Name text);"
    for i in $2; do sqlite3 "$1/menu.db" "insert into menu values('$i','$i')"; done
    sqlite3 "$1/acl.db" "create table acl_resource(id integer primary key, name text); create table acl_user(id integer primary key, name text);"
    for i in $3; do sqlite3 "$1/acl.db" "insert into acl_resource(name) values('$i')"; done
    sqlite3 "$1/acl.db" "insert into acl_user(name) values('admin')"
}
mk "$W/src/backup" "sysinfo pbxconfig faxmaster" "sysinfo pbxconfig faxmaster"
tar -C "$W/src" -cf "$W/issabelbackup-20261120235100-t0.tar" backup
printf 'Synthetic-Fresh-1\n' > "$W/gp"; printf 'Synthetic-Old-2\n' > "$W/sgp"; chmod 600 "$W/gp" "$W/sgp"
# scan sustituto: registra su argv (la herramienta real sale con 2 ante un error de uso como un --scan sin argumento)
# shellcheck disable=SC2016  # the stub's body expands when it runs
printf '#!/bin/sh\necho "$*" > "%s/scan.args"\nexit ${SCAN_RC:-0}\n' "$W" > "$R/usr/share/tlania/migration/tlania-name-migration"
mkdir -p "$R/etc"; printf 'mysqlrootpwd=Synthetic-Db-4\n' > "$R/etc/tlania.conf"
chmod 755 "$R/usr/share/tlania/migration/tlania-name-migration"
# GUI sustituta: el inicio de sesión funciona con la contraseña de GOOD_PW; la subida guarda el archivo; la restauración
# "restaura" copiando las bases de destino desde RESTORED_DIR y responde el estado STATE
cat > "$W/bin/curl" <<'EOF'
#!/bin/bash
o=/dev/null; args="$*"; prev=""
for a in "$@"; do [ "$prev" = -o ] && o=$a; prev=$a; done
printf '%s\n' "$args" >> "$STUB_LOG"
case $args in
    *input_pass@*) f=${args#*input_pass@}; f=${f%% *}; [ "$(cat "$f")" = "$GOOD_PW" ] && : > "$STUB_DIR/in" || rm -f "$STUB_DIR/in"; echo page > "$o" ;;
    *uploadbk=Upload*) f=${args#*upload_backup_file=@}; f=${f%%;*}
        [ -e "$STUB_DIR/in" ] && [ "${NO_STORE:-0}" = 0 ] && cp "$f" "$BKDIR/tlaniabackup-20261123000000-up.tar"; echo page > "$o" ;;
    *process=Process*) echo '<div id="restore_status" data-status-url="x">' > "$o"; cp "$RESTORED_DIR"/*.db "$DBDIR/" ;;
    *action=restore_status*) echo "{\"state\":\"$STATE\"}" > "$o" ;;
    *) if [ -e "$STUB_DIR/in" ]; then echo dashboard > "$o"; else echo '<input name="input_pass">' > "$o"; fi ;;
esac
exit 0
EOF
cat > "$W/bin/mariadb" <<'EOF'
#!/bin/bash
case "$*" in
    *'select 1'*) echo 1 ;;
    *'show databases'*) printf '%s\n' asterisk asteriskcdrdb endpointconfig meetme ${NO_RC:+} information_schema $([ -z "${NO_RC:-}" ] && echo roundcubedb) mysql ;;
    *tlaniapbx_settings*) echo "${SETTINGS:-240}" ;;
    *issabelpbx*) [ -n "${OLD_TABLE:-}" ] && echo issabelpbx_settings ;;
esac
exit 0
EOF
# shellcheck disable=SC2016  # the stub's body expands when it runs
printf '#!/bin/sh\n[ -z "${FAILED_UNIT:-}" ] || echo "$FAILED_UNIT loaded failed failed x"\n' > "$W/bin/systemctl"
chmod 755 "$W/bin"/*
run() { # restored-dir state [extra args]
    local rd=$1 st=$2; shift 2
    : > "$W/log"; rm -f "$R"/var/www/backup/* "$R"/var/www/db/* "$W/in"
    mk "$R/var/www/db" "x" "x"
    env STUB_LOG="$W/log" STUB_DIR="$W" GOOD_PW=Synthetic-Fresh-1 BKDIR="$R/var/www/backup" DBDIR="$R/var/www/db" \
        RESTORED_DIR="$rd" STATE="$st" TLANIA_GR_SYSTEMCTL="$W/bin/systemctl" TLANIA_GR_CURL="$W/bin/curl" TLANIA_GR_MYSQL="$W/bin/mariadb" TLANIA_GR_ROOT="$R" \
        bash "$H/gui_restore_target.sh" --tar "$W/issabelbackup-20261120235100-t0.tar" --gui-pass "$W/gp" --timeout 4 "$@" > "$W/out" 2>&1
}
same=$W/same; mkdir -p "$same"; mk "$same" "sysinfo pbxconfig faxmaster" "sysinfo pbxconfig faxmaster"
less=$W/less; mkdir -p "$less"; mk "$less" "sysinfo pbxconfig" "sysinfo pbxconfig"

run "$same" ok; r=$?
check "restore through the GUI, every assertion PASS (rc=$r)" "[ $r = 0 ] && ! grep -q '^FAIL' '$W/out' && [ \$(grep -c '^PASS' '$W/out') = 9 ]" || cat "$W/out"
check "upload is the multipart uploadbk form, restore posts process=Process with as_db and menus_permissions" "grep -q 'uploadbk=Upload -F upload_backup_file=@.*issabelbackup-20261120235100-t0.tar' '$W/log' && grep -q 'process=Process&option_url=restore&backup_file=tlaniabackup-20261123000000-up.tar&.*as_db=on.*menus_permissions=on' '$W/log'"
check "R8 scans the asterisk database and the SQLite files that exist, password in a file" "grep -q -- '--scan --mariadb asterisk --password-file .* --sqlite $R/var/www/db/menu.db --sqlite $R/var/www/db/acl.db\$' '$W/scan.args' && ! grep -q Synthetic-Db-4 '$W/scan.args' '$W/out'"
check "R7 SKIP without the backup's password" "grep -q \$'^SKIP\tR7' '$W/out'"
check "the uploaded copy is deleted at the end" "[ -z \"\$(ls '$R/var/www/backup')\" ]"
check "no password in the result" "! grep -q 'Synthetic-' '$W/out'"

run "$same" ok --source-gui-pass "$W/sgp"; r=$?
check "R7 FAIL when the backup's password does not log in (rc=$r)" "[ $r = 1 ] && grep -q \$'^FAIL\tR7' '$W/out'"

run "$less" ok; r=$?
check "menu/acl rows missing on the target: A4/A5 FAIL naming faxmaster (rc=$r)" "[ $r = 1 ] && grep -q \$'^FAIL\tA4\t.*menu:3->2.*faxmaster' '$W/out' && grep -q \$'^FAIL\tA5\t.*faxmaster' '$W/out'"

run "$same" failed; r=$?
check "restore_status failed: FAIL restore (rc=$r)" "[ $r = 1 ] && grep -q \$'^FAIL\trestore\trestore_status failed' '$W/out'"

SETTINGS=241 run "$same" ok; r=$?
check "241 settings rows: PASS known L7 (rc=$r)" "[ $r = 0 ] && grep -q \$'^PASS\tA2\t.*known L7' '$W/out'"
SETTINGS=0 OLD_TABLE=1 NO_RC=1 SCAN_RC=2 run "$same" ok; r=$?
check "wrong settings count, old table, missing database, scan rc 2: A1 A2 A3 R8 FAIL (rc=$r)" "[ $r = 1 ] && grep -q \$'^FAIL\tA1\tmissing: roundcubedb' '$W/out' && grep -q \$'^FAIL\tA2' '$W/out' && grep -q \$'^FAIL\tA3' '$W/out' && grep -q \$'^FAIL\tR8\t--scan rc 2' '$W/out'"

FAILED_UNIT=roundcube-cleandb.service run "$same" ok; r=$?
check "a failed unit: R16 FAIL naming it (rc=$r)" "[ $r = 1 ] && grep -q \$'^FAIL\tR16\tfailed units: roundcube-cleandb.service' '$W/out'"
NO_STORE=1 run "$same" ok; r=$?
check "upload stores nothing: FAIL upload, no restore posted (rc=$r)" "[ $r = 1 ] && grep -q \$'^FAIL\tupload' '$W/out' && ! grep -q process=Process '$W/log'"
printf 'wrong\n' > "$W/gp2"
env TLANIA_GR_CURL="$W/bin/curl" STUB_LOG="$W/log" STUB_DIR="$W" GOOD_PW=x TLANIA_GR_ROOT="$R" bash "$H/gui_restore_target.sh" --tar "$W/issabelbackup-20261120235100-t0.tar" --gui-pass "$W/gp2" > "$W/out" 2>&1; r=$?
check "fresh target's password refused: FAIL upload, rc 1" "[ $r = 1 ] && grep -q 'admin login with the fresh target' '$W/out'"
bash "$H/gui_restore_target.sh" --tar "$W/none" --gui-pass "$W/gp" > /dev/null 2>&1; r=$?
check "unreadable tar: usage rc 2" "[ $r = 2 ]"

# el controlador del lado de control en --dry-run: sin red, script y contraseñas enviados, nada impreso
mkdir -p "$W/nbin"; for t in ssh sshpass; do printf '#!/bin/sh\necho "%s $*" >> "%s/net.log"\nexit 99\n' "$t" "$W" > "$W/nbin/$t"; done; chmod 755 "$W/nbin"/*
printf 'Synthetic-Ssh-3\n' > "$W/ssh.pw"; chmod 600 "$W/ssh.pw"
o=$(env -i PATH="$W/nbin:$PATH" HOME="$W" VM=target.invalid VMUSER=tester SSHPASS_FILE="$W/ssh.pw" GUI_PASS_FILE="$W/gp" SOURCE_GUI_PASS_FILE="$W/sgp" \
    bash "$H/gui_restore.sh" --dry-run --tar "$W/issabelbackup-20261120235100-t0.tar" --out "$W/gr" 2>&1); r=$?
check "gui_restore.sh --dry-run: runs gui_restore_target.sh as root with both password files, no network (rc=$r)" "[ $r = 0 ] && printf '%s\n' \"\$o\" | grep -q 'gui_restore_target.sh --tar /var/tmp/tlania-rehearsal/gr/issabelbackup-20261120235100-t0.tar --gui-pass /var/tmp/tlania-rehearsal/gr/gp --source-gui-pass /var/tmp/tlania-rehearsal/gr/sgp; rm -rf' && [ ! -e '$W/net.log' ] && ! printf '%s\n' \"\$o\" | grep -q Synthetic-"
o=$(env -i PATH="$W/nbin:$PATH" HOME="$W" VM=target.invalid VMUSER=tester SSHPASS_FILE="$W/ssh.pw" bash "$H/gui_restore.sh" --tar "$W/issabelbackup-20261120235100-t0.tar" --out "$W/gr" 2>&1); r=$?
check "gui_restore.sh without GUI_PASS_FILE: rc 2" "[ $r = 2 ] && printf '%s\n' \"\$o\" | grep -q GUI_PASS_FILE"
# shellcheck disable=SC2034  # o is read by the check expression below (eval)
o=$(env -i PATH="$W/nbin:$PATH" HOME="$W" VM=target.invalid VMUSER=tester SSHPASS_FILE="$W/ssh.pw" GUI_PASS_FILE="$W/gp" bash "$H/gui_restore.sh" --tar "$H/README.md" --out "$W/gr" 2>&1); r=$?
check "gui_restore.sh refuses a tar inside the repository: rc 2" "[ $r = 2 ] && printf '%s\n' \"\$o\" | grep -q 'outside the repository'"

if [ $fail = 0 ]; then echo "gui_restore_target_test: all passed"; else echo "gui_restore_target_test: FAILED"; exit 1; fi
