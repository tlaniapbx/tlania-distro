#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# shellcheck disable=SC2016  # bash -c programs expand their own arguments; literal $ in fixtures
# Autoprueba de lab/qemu-migrate.sh, lab/lib/migrate.sh y tests/migration/guitest_guard.sh:
# solo archivos locales, sin invitado, sin red, sin QEMU.
set -u
LC_ALL=C; export LC_ALL
here=$(cd "$(dirname "$0")" && pwd)
repo=$(cd "$here/../.." && pwd)
# shellcheck source=lab/lib/migrate.sh
. "$repo/lab/lib/migrate.sh"
W=$(mktemp -d); trap 'rm -rf "$W"' EXIT
pass=0 fail=0
ok() { echo "PASS: $1"; pass=$((pass + 1)); }
ko() { echo "FAIL: $1"; fail=$((fail + 1)); }
t() { local n=$1; shift; if "$@"; then ok "$n"; else ko "$n"; fi; }

# una exportación sintética de formato 1
mkexp() { # DIR
    mkdir -p "$1/mariadb" "$1/files" "$1/sqlite"
    cat > "$1/mariadb/asterisk.sql" << 'EOF'
INSERT INTO `sip` VALUES ('7901','account','7901',2),('7901','secret','Gtaaa111',3),('7902','secret','Gtbbb222',3),('8001','secret','other',3);
EOF
    printf '[default]\n7901 => 1234,GUITEST one,,,\n7902 => 4321,GUITEST two,,,\n' > "$W/voicemail.conf"
    tar -C "$W" -cf "$1/files/asterisk-etc-custom.tar" voicemail.conf
    echo db > "$1/sqlite/acl.db"
    echo '{}' > "$1/manifest.json"
    # shellcheck disable=SC2094  # find skips SHA256SUMS, the file being written
    (cd "$1" && find . -type f ! -name SHA256SUMS | sed 's#^\./##' | sort | xargs sha256sum > SHA256SUMS)
}
E=$W/exp; mkexp "$E"
id=$(t195_export_identity "$E" 2> /dev/null); rc=$?
t "identity: intact export rc 0" test "$rc" = 0
t "identity: is sha256 of SHA256SUMS" test "$id" = "$(sha256sum < "$E/SHA256SUMS" | cut -d' ' -f1)"
t "check_identity: PASS on the recorded digest" bash -c '. "$1"; t195_check_identity "$2" "$3" | grep -q "^PASS export-identity"' _ "$repo/lab/lib/migrate.sh" "$E" "$id"
t "check_identity: FAIL on another digest" bash -c '. "$1"; ! t195_check_identity "$2" "$3" | grep -q "^PASS"' _ "$repo/lab/lib/migrate.sh" "$E" "$(printf '0%.0s' $(seq 64))"
cp -a "$E" "$W/x1"; echo extra > "$W/x1/files/extra.tar"
t "identity: an unlisted file fails" bash -c '. "$1"; ! t195_export_identity "$2" 2>/dev/null' _ "$repo/lab/lib/migrate.sh" "$W/x1"
cp -a "$E" "$W/x2"; rm "$W/x2/sqlite/acl.db"
t "identity: a missing file fails" bash -c '. "$1"; ! t195_export_identity "$2" 2>/dev/null' _ "$repo/lab/lib/migrate.sh" "$W/x2"
cp -a "$E" "$W/x3"; echo changed > "$W/x3/sqlite/acl.db"
t "identity: a changed file fails" bash -c '. "$1"; ! t195_export_identity "$2" 2>/dev/null' _ "$repo/lab/lib/migrate.sh" "$W/x3"
mkdir -p "$W/x4"
t195_export_identity "$W/x4" 2> /dev/null; t "identity: no SHA256SUMS rc 2" test $? = 2

t "ext_secrets: battery extensions only, EXT=SECRET" test "$(t195_ext_secrets "$E" | tr '\n' ' ')" = "7901=Gtaaa111 7902=Gtbbb222 "
t "vm_pin: PIN of the mailbox" test "$(t195_vm_pin "$E" 7902)" = 4321
t "vm_pin: unknown mailbox empty" test -z "$(t195_vm_pin "$E" 7999)"
printf 'TLANIA_MARIADB_PASSWORD=db1\nTLANIA_ADMIN_PASSWORD=target\nX=1\n' > "$W/answers"
t "answers_admin: admin replaced, the rest kept" test "$(t195_answers_admin "$W/answers" 'src pw$1' | tr '\n' '|')" = 'TLANIA_MARIADB_PASSWORD=db1|TLANIA_ADMIN_PASSWORD=src pw$1|X=1|'

printf '%s\n' 'GUI battery source: x' 'pages: PASS (RESUMEN: PASS=84 FAIL=0) [19s]' 'battery (02 03 05 06 11 10): PASS (== stages) [900s]' > "$W/st1"
t "pages: 84/0 PASS" bash -c '. "$1"; t195_pages_verdict "$2" 84 | grep -q "^PASS pages: 84/0"' _ "$repo/lab/lib/migrate.sh" "$W/st1"
t "pages: another count FAILs" bash -c '. "$1"; t195_pages_verdict "$2" 85 | grep -q "^FAIL pages"' _ "$repo/lab/lib/migrate.sh" "$W/st1"
printf '%s\n' 'pages: FAIL rc=1 (RESUMEN: PASS=83 FAIL=1) [19s]' > "$W/st2"
t "pages: a FAIL line FAILs" bash -c '. "$1"; t195_pages_verdict "$2" 84 | grep -q "^FAIL pages: 83/1"' _ "$repo/lab/lib/migrate.sh" "$W/st2"
t "stage_line: the battery line" test "$(t195_stage_line "$W/st1" battery | cut -c1-30)" = "battery (02 03 05 06 11 10): P"
printf 'guitest-guard: 0\n' > "$W/g0"; printf 'foreign: extensions 7901\nguitest-guard: 1\n' > "$W/g1"
t "guard_verdict: 0 collisions PASS" bash -c '. "$1"; t195_guard_verdict "$2" 0 | grep -q "^PASS"' _ "$repo/lab/lib/migrate.sh" "$W/g0"
t "guard_verdict: a collision FAILs and names it" bash -c '. "$1"; t195_guard_verdict "$2" 1 | grep -q "^FAIL guitest-guard: 1 .*extensions 7901"' _ "$repo/lab/lib/migrate.sh" "$W/g1"
t "guard_verdict: guard not run FAILs" bash -c '. "$1"; t195_guard_verdict /nonexistent 0 | grep -q "^FAIL guitest-guard: not run"' _ "$repo/lab/lib/migrate.sh"

# las baterías R9-R16 se ejecutan: 05:ivr debe filtrar la etapa 05 al escenario IVR (T05=ivr), mail y
# portknock filtran la etapa 11 (T11); el caso "*:*:*" de rehearse.sh absorbía "05:ivr:" (etapa 05 completa)
t "battery_runs: 05:ivr is stage 05 with T05=ivr" test "$(t195_battery_runs | grep '^05:ivr ')" = "05:ivr 05 ivr -"
t "battery_runs: mail is stage 11 with T11=mail" test "$(t195_battery_runs | grep '^mail ')" = "mail 11 - mail"
t "battery_runs: portknock is stage 11 with T11=xmpp_pk" test "$(t195_battery_runs | grep '^portknock ')" = "portknock 11 - xmpp_pk"
t "battery_runs: 02 03 11 unfiltered, in order" test "$(t195_battery_runs | awk '{print $1}' | tr '\n' ' ')" = "02 03 05:ivr mail portknock 11 "

# la detención de SIPp entre las dos baterías: mata el SIPp de una batería y nada más, y su propio
# shell (cuya línea de comandos contiene el patrón) sobrevive para reportar rc 0
SD=$W/t45; mkdir -p "$SD"
bash -c 'exec -a "$0/sipp-3.7.3/sipp -aa -sf uas_media.xml -p 27020" sleep 300' "$SD" &
spid=$!
sleep 300 & opid=$!
sleep 1
T195_SIPP_DIR=$SD bash -c "$T195_SIPP_STOP"; rc=$?
t "sipp_stop: rc 0 once the battery SIPp is gone" test "$rc" = 0
t "sipp_stop: the battery SIPp is stopped" sh -c '! kill -0 "$1" 2>/dev/null' _ "$spid"
t "sipp_stop: another process is left alone" kill -0 "$opid"
kill "$opid" "$spid" 2> /dev/null; wait 2> /dev/null

# guitest_guard.sh sobre una raíz falsa (sqlite3 real, cliente MariaDB sustituto)
if command -v sqlite3 > /dev/null; then
    R=$W/root; mkdir -p "$R/var/www/db" "$R/etc/asterisk"
    printf 'mysqlrootpwd=s3cret\n' > "$R/etc/tlania.conf"
    sqlite3 "$R/var/www/db/acl.db" "CREATE TABLE acl_user(name,description); CREATE TABLE acl_group(name,description); INSERT INTO acl_user VALUES('admin','x'),('guitest1','GUITEST user')"
    sqlite3 "$R/var/www/db/iptables.db" "CREATE TABLE port(name,comment); INSERT INTO port VALUES('GUITEST9','GUITEST')"
    cat > "$W/mariadb" << 'EOF'
#!/bin/bash
# sustituto: argv no debe llevar la contraseña; responde desde archivos STUB_<db>
[ "$MYSQL_PWD" = s3cret ] || { echo "no password" >&2; exit 1; }
case "$*" in *s3cret*) echo "password in argv" >&2; exit 1 ;; esac
tbl=$(printf '%s' "$6" | sed -n 's/.* FROM \([a-z_]*\).*/\1/p'); f=$STUB_DIR/$4.$tbl; [ -f "$f" ] && cat "$f"; exit 0
EOF
    chmod 700 "$W/mariadb"; mkdir -p "$W/stub"
    out=$(STUB_DIR=$W/stub MARIADB=$W/mariadb bash "$here/guitest_guard.sh" "$R" 2>&1); rc=$?
    t "guard: imported GUITEST-labelled objects are no collision (rc 0)" test "$rc" = 0
    t "guard: prints guitest-guard: 0" sh -c 'printf "%s\n" "$1" | grep -qx "guitest-guard: 0"' _ "$out"
    sqlite3 "$R/var/www/db/acl.db" "INSERT INTO acl_user VALUES('guitest2','a real user')"
    echo 7902 > "$W/stub/asterisk.users"
    out=$(STUB_DIR=$W/stub MARIADB=$W/mariadb bash "$here/guitest_guard.sh" "$R" 2>&1); rc=$?
    t "guard: foreign data rc 1" test "$rc" = 1
    t "guard: names the acl user and the extension" sh -c 'printf "%s\n" "$1" | grep -q "^foreign: acl user guitest2" && printf "%s\n" "$1" | grep -q "^foreign: extensions 7902" && printf "%s\n" "$1" | grep -qx "guitest-guard: 2"' _ "$out"
    printf '#!/bin/bash\necho "ERROR 2002 (HY000): cannot connect" >&2; exit 1\n' > "$W/mariadb-down"; chmod 700 "$W/mariadb-down"
    rm -f "$W/stub/asterisk.users"; sqlite3 "$R/var/www/db/acl.db" "DELETE FROM acl_user WHERE name='guitest2'"
    STUB_DIR=$W/stub MARIADB=$W/mariadb-down bash "$here/guitest_guard.sh" "$R" > /dev/null 2>&1
    t "guard: a query that cannot run is rc 2, never a pass" test $? = 2
    STUB_DIR=$W/stub MARIADB=$W/mariadb-down bash "$here/guitest_guard.sh" "$R" > "$W/guard-down.txt" 2>&1; grc=$?
    t "guard: a query that cannot run prints no count line" sh -c '! grep -qx "guitest-guard: [0-9]*" "$1"' _ "$W/guard-down.txt"
    t "verdict: the guard output of a failed query is a FAIL, never a PASS" bash -c '. "$1"; ! t195_guard_verdict "$2" "$3" > /dev/null' _ "$repo/lab/lib/migrate.sh" "$W/guard-down.txt" "$grc"
    printf 'guitest-guard: 0\n' > "$W/guard-zero.txt"
    t "verdict: a count of 0 with a non-zero rc is a FAIL" bash -c '. "$1"; ! t195_guard_verdict "$2" 2 > /dev/null' _ "$repo/lab/lib/migrate.sh" "$W/guard-zero.txt"
    t "verdict: a count of 0 with rc 0 is a PASS" bash -c '. "$1"; t195_guard_verdict "$2" 0 > /dev/null' _ "$repo/lab/lib/migrate.sh" "$W/guard-zero.txt"
else
    echo "SKIP: guitest_guard.sh tests (no sqlite3)"
fi

# el ejecutor: uso y la ejecución en seco (sin ssh, sin QEMU)
Q=$repo/lab/qemu-migrate.sh
REH=$W/reh; mkdir -p "$REH/snap-src"; cp -a "$E" "$REH/export"
printf 'IVR_SOUND=migtest-ivr\n' > "$REH/expected.env"; printf 'GUI_ADMIN_PASSWORD=x\n' > "$REH/secrets.env"; echo 'source_unchanged: PASS' > "$REH/unchanged.txt"
"$Q" --run-dir "$W/run" --rehearsal "$REH" > /dev/null 2>&1; t "runner: --export-digest is required (rc 2)" test $? = 2
"$Q" --run-dir "$W/run" --rehearsal "$W/x4" --export-digest "$id" > /dev/null 2>&1; t "runner: a non-T18.5 directory is refused (rc 2)" test $? = 2
"$Q" --run-dir "$W/run" --rehearsal "$REH" --export-digest "$id" --steps "identity bogus" > /dev/null 2>&1; t "runner: an unknown step is refused (rc 2)" test $? = 2
"$Q" --run-dir "$W/run" --rehearsal "$REH" --export-digest "$id" > /dev/null 2>&1; t "runner: the install step needs --iso (rc 2)" test $? = 2
mkdir -p "$W/bin"; for b in ssh sshpass qemu-system-x86_64 qemu-img; do printf '#!/bin/sh\necho "%s called" >> %s/called\nexit 1\n' "$b" "$W" > "$W/bin/$b"; chmod 700 "$W/bin/$b"; done
out=$(PATH="$W/bin:$PATH" "$Q" --dry-run --run-dir "$W/run" --iso /dev/null --rehearsal "$REH" --export-digest "$id" 2>&1); rc=$?
t "runner: --dry-run rc 0" test "$rc" = 0
t "runner: --dry-run lists every step" sh -c 'for w in "check the identity" "qemu-iso-install.sh" "snapshot -c installed" "rehearse.sh" "guitest_guard.sh" "02 03 05 06 11 10" "t195-summary.txt"; do printf "%s\n" "$1" | grep -qF "$w" || exit 1; done' _ "$out"
t "runner: --dry-run runs the import stages of rehearse.sh only on the target" sh -c 'printf "%s\n" "$1" | grep -q "^DRY \[target as root\] tlania-import --dry-run" && ! printf "%s\n" "$1" | grep -q "^DRY \[source"' _ "$out"
# la batería GUITEST es un paso propio y comienza solo después de detener todo SIPp que la batería del ensayo dejó
# en ejecución (los UAS de uas_start 2702x-2707x siguen enlazados 1200 s: etapa 02 REG rc 254)
t "runner: t195-battery is a default step after battery" sh -c 'printf "%s\n" "$1" | grep -n "step " | awk "{print \$NF}" | tr "\n" " " | grep -q "battery t195-battery report"' _ "$out"
t "runner: the battery SIPp are stopped before the T19.5 battery" sh -c 'a=$(printf "%s\n" "$1" | grep -n "stop every SIPp of the battery" | cut -d: -f1 | head -n1); b=$(printf "%s\n" "$1" | grep -n "02 03 05 06 11 10" | cut -d: -f1 | tail -n1); [ -n "$a" ] && [ -n "$b" ] && [ "$a" -le "$b" ]' _ "$out"
# la etapa 10 cuenta denegaciones de AppArmor y unidades fallidas desde la marca de inicio de la etapa 00: sin 00
# falla con "no start mark ... run stage 00 first"
t "runner: the T19.5 battery starts with stage 00 (window of stage 10)" sh -c 'printf "%s\n" "$1" | grep -qF -- "--battery '"'"'00 02 03 05 06 11 10'"'"'"' _ "$out"
t "runner: --dry-run starts no ssh, sshpass or QEMU" test ! -e "$W/called"
t "runner: --dry-run writes nothing" test ! -e "$W/run"

echo "RESUMEN: PASS=$pass FAIL=$fail"
[ "$fail" = 0 ]
