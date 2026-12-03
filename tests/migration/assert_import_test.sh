#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# shellcheck disable=SC2034  # check strings are eval'd: the variables they name are used there
# assert_import_test.sh: autoprueba sin conexión de assert_import.sh (R1-R18) sobre entradas
# sintéticas: hechos completos e iguales dan PASS en todo R excepto R11 (SKIP, aún sin escenario);
# cada diferencia plantada falla exactamente su aserción. Necesita bash, awk, sed, python3 (R4, R12).
set -u
LC_ALL=C; export LC_ALL
H=$(cd "$(dirname "$0")" && pwd)
command -v python3 > /dev/null || { echo "SKIP: python3 not installed (R4, R12 read the manifest)"; exit 0; }
W=$(mktemp -d) || exit 2
trap 'rm -rf "$W"' EXIT
fail=0
check() { if eval "$2"; then echo "PASS: $1"; else echo "FAIL: $1"; fail=1; fi; }

FACTS='users=6
devices=6
trunks=2
queues=1
queue_members=2
ivrs=1
announcements=1
incoming=1
cdr_rows=40
cdr_min=2026-11-01 10:00:00
cdr_max=2026-11-30 18:00:00
settings_rows=240
astdb_keys=3
failed_units=0
apparmor_denied=0
network_sha=aaaa
tls_served_sha256=AB:CD
tls_file_sha256=AB:CD
nft_rule_port=yes
nft_whitelist=yes
f2b_ignoreip=yes
gui_admin_login=ok
gui_user2_login=ok
gui_user2_menus=ok'
mkbase() {
    B=$W/t; rm -rf "$B"; mkdir -p "$B/snap-dst"
    { printf 'GUI_USER2=operator\nIVR_SOUND=ivr-welcome\n'; printf '%s\n' "$FACTS" | grep -v '^settings_rows'
      printf 'settings_table=issabelpbx_settings\nsettings_rows=240\n'; } > "$W/expected.env"
    { printf '%s\n' "$FACTS"; printf 'settings_table=tlaniapbx_settings\nname_scan_rc=0\n'; } > "$B/facts.env"
    printf 'network_sha=aaaa\n' > "$B/facts-pre.env"
    for i in asterisk-voicemail asterisk-sounds-custom astdb mail-spool mail-sasldb sqlite-iptables fail2ban-ignoreip tls-cert tls-key; do
        echo "PASS $i: ok"; done > "$B/compare.txt"
    printf 'SKIP asterisk-moh: absent on the source\nSKIP asterisk-mohmp3: absent on the source\ncompare: 9 passed, 0 failed, 2 skipped\n' >> "$B/compare.txt"
    printf '02\t0\n03\t0\n05:ivr\t0\nmail\t0\nportknock\t0\n11\t0\nivr_sound_played\t1\n' > "$B/battery.tsv"
    printf 'STEP\tverify\tdone\nITEM\tnetwork-identity\treport\tprinted\nITEM\tcrontabs\treport\tprinted\nREMOVED\toldmod\tissabel-oldmod\n' > "$B/import.out"
    printf 'source_unchanged: PASS (100 entries)\n' > "$B/unchanged.txt"
    cat > "$B/manifest.json" << 'EOF'
{"format": 1, "mariadb": {"databases": [
  {"name": "asterisk", "item": "mariadb-asterisk", "tables": [
    {"name": "devices", "rows": 6, "live": false}, {"name": "issabelpbx_settings", "rows": 240, "live": false},
    {"name": "queue_log", "rows": 5, "live": true}]},
  {"name": "call_center", "item": "mariadb-call_center", "tables": [{"name": "agent", "rows": 9, "live": false}]}]},
 "astdb": {"item": "astdb", "keys": 3}}
EOF
    printf 'asterisk\tdevices\t#rows\t6\nasterisk\ttlaniapbx_settings\t#rows\t240\nasterisk\tqueue_log\t#rows\t7\n' > "$B/snap-dst/mariadb.tsv"
}
A() { bash "$H/assert_import.sh" "$W/expected.env" "$W/t"; }

mkbase
o=$(A); r=$?
check "complete inputs: exit 0, R1-R18 PASS except R11 SKIP (rc=$r)" "[ $r = 0 ] && [ \"\$(printf '%s\n' \"\$o\" | grep -c '^PASS R')\" = 17 ] && printf '%s\n' \"\$o\" | grep -q '^SKIP R11:'" || printf '%s\n' "$o" | grep -v '^PASS'
check "R4 ignores informar databases, maps the rename, live table >=" "printf '%s\n' \"\$o\" | grep -q '^PASS R4: 3 tables equal to the manifest'"
check "no secret in the output (assert reads no password)" "! printf '%s\n' \"\$o\" | grep -qi password="

plant() { # name R setup
    mkbase; eval "$3"; o=$(A); r=$?
    f=$(printf '%s\n' "$o" | grep '^FAIL' | cut -d: -f1 | paste -sd' ')
    check "$1 -> FAIL $2 (rc=$r; got: ${f:-none})" "[ $r = 1 ] && [ '$f' = 'FAIL $2' ]"
}
set_fact() { sed -i "s/^$1=.*/$1=$2/" "$W/t/facts.env"; }
plant "extension count" R1 "set_fact users 5"
plant "queue members" R2 "set_fact queue_members 1"
plant "fewer CDR rows" R3 "set_fact cdr_rows 39"
plant "newest calldate differs" R3 "set_fact cdr_max '2026-11-29 18:00:00'"
plant "table rows differ from the manifest" R4 "sed -i 's/devices\t#rows\t6/devices\t#rows\t5/' '$W/t/snap-dst/mariadb.tsv'"
plant "live table below the manifest" R4 "sed -i 's/queue_log\t#rows\t7/queue_log\t#rows\t4/' '$W/t/snap-dst/mariadb.tsv'"
plant "voicemail comparison failed" R5 "sed -i 's/^PASS asterisk-voicemail/FAIL asterisk-voicemail/' '$W/t/compare.txt'"
plant "custom recordings missing in compare" R6 "sed -i '/asterisk-sounds-custom/d' '$W/t/compare.txt'"
plant "admin login with the source password fails" R7 "set_fact gui_admin_login fail"
plant "second user sees a forbidden menu" R7 "set_fact gui_user2_menus fail"
plant "unclassified issabel match" R8 "set_fact name_scan_rc 3"
plant "settings table not renamed" R8 "set_fact settings_table issabelpbx_settings"
plant "call stage failed" R9 "printf '03\t1\n' >> '$W/t/battery.tsv'"
plant "IVR recording not played" R10 "printf 'ivr_sound_played\t0\n' >> '$W/t/battery.tsv'"
plant "voicemail PIN scenario failed" R11 "printf 'vm_pin\t1\n' >> '$W/t/battery.tsv'"
plant "astdb keys differ from the manifest" R12 "set_fact astdb_keys 2"
plant "astdb lost a key outside /registrar/" R12 "set_fact astdb_keys 2; mkdir -p '$W/t/snap-src'; printf '/registrar/contact/7902;@a\tx\n/CF/7902\tx\n' > '$W/t/snap-src/astdb.tsv'; printf '/CF/7902\tx\n' > '$W/t/snap-dst/astdb.tsv'; set_fact astdb_keys 1"
mkbase; set_fact astdb_keys 2; mkdir -p "$W/t/snap-src"; printf '/registrar/contact/7902;@a\tx\n/CF/7902\tx\n' > "$W/t/snap-src/astdb.tsv"; printf '/CF/7902\tx\n' > "$W/t/snap-dst/astdb.tsv"
o=$(A); r=$?
check "R12 PASS when only expired /registrar/ contacts are missing (rc=$r)" "[ $r = 0 ] && printf '%s\n' \"\$o\" | grep -q '^PASS R12: 2 keys = manifest 3 without the expired /registrar/ contacts'"
plant "mail spool comparison failed" R13 "sed -i 's/^PASS mail-spool/FAIL mail-spool/' '$W/t/compare.txt'"
plant "new mail not delivered" R13 "printf 'mail\t1\n' >> '$W/t/battery.tsv'"
plant "firewall rule not in nft" R14 "set_fact nft_rule_port no"
plant "port-knock failed" R14 "printf 'portknock\t1\n' >> '$W/t/battery.tsv'"
plant "Apache serves another certificate" R15 "set_fact tls_served_sha256 EF:01"
plant "a failed unit" R16 "set_fact failed_units 1"
plant "AppArmor denial" R16 "set_fact apparmor_denied 2"
plant "network identity not reported" R17 "sed -i '/network-identity/d' '$W/t/import.out'"
plant "network configuration changed" R17 "set_fact network_sha bbbb"
plant "source changed by the export" R18 "printf -- '- /etc/x: added\nsource_unchanged: FAIL (1 difference(s))\n' > '$W/t/unchanged.txt'"
# límite conocido L7 (docs/migration/known-limits.md): install_amp agrega una llave faltante a tlaniapbx_settings
# (origen (a): 240 -> 241); se acepta en R4 y R8 solo con la línea del reporte de importación que lo declara
l7() { # rows report-line
    mkbase; set_fact settings_rows "$1"
    sed -i "s/tlaniapbx_settings\t#rows\t240/tlaniapbx_settings\t#rows\t$1/" "$W/t/snap-dst/mariadb.tsv"
    [ -z "$2" ] || printf '%s\n' "$2" >> "$W/t/import.out"
    o=$(A); r=$?; f=$(printf '%s\n' "$o" | grep '^FAIL' | cut -d: -f1 | paste -sd' ')
}
l7 241 '  asterisk.tlaniapbx_settings: 241 rows (imported 240), no second settings table'
check "known L7: 241 rows with the import report line -> R4, R8 PASS (rc=$r)" "[ $r = 0 ] && printf '%s\n' \"\$o\" | grep -q '^PASS R4: .*known L7' && printf '%s\n' \"\$o\" | grep -q '^PASS R8: .*known L7'" || printf '%s\n' "$o" | grep -E '^(FAIL|PASS) R(4|8):'
l7 241 ''
check "241 rows without the import report line -> FAIL R4 R8 (rc=$r; got: ${f:-none})" "[ $r = 1 ] && [ '$f' = 'FAIL R4 FAIL R8' ]"
l7 242 '  asterisk.tlaniapbx_settings: 242 rows (imported 240), no second settings table'
check "two added keys are not L7 -> FAIL R4 R8 (rc=$r; got: ${f:-none})" "[ $r = 1 ] && [ '$f' = 'FAIL R4 FAIL R8' ]"
mkbase; printf 'vm_pin\t0\n' >> "$W/t/battery.tsv"; o=$(A); r=$?
check "R11 PASS when the voicemail PIN scenario ran (rc=$r)" "[ $r = 0 ] && printf '%s\n' \"\$o\" | grep -q '^PASS R11:'"
mkbase; rm "$W/t/facts.env"; o=$(A); r=$?
check "no facts at all: R1 FAIL (unknown is never a pass)" "[ $r = 1 ] && printf '%s\n' \"\$o\" | grep -q '^FAIL R1:'"
bash "$H/assert_import.sh" "$W/expected.env" > /dev/null 2>&1; r=$?
check "usage error: exit 2" "[ $r = 2 ]"
[ "$fail" = 0 ] && echo "assert_import_test: all passed" || echo "assert_import_test: FAILED"
exit $fail
