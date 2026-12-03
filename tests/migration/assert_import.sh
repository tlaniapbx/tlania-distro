#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# assert_import.sh: las aserciones R1-R18 de la validación de la importación, una línea PASS/FAIL/SKIP cada una.
#
#   assert_import.sh EXPECTED TARGET
#     EXPECTED  expected.env escrito por load_source.sh en el origen (hechos de probe.sh más los
#               parámetros de los datos cargados)
#     TARGET    el directorio de resultado de rehearse.sh para el destino Tlania, que contiene:
#               facts.env (probe.sh tras la importación), facts-pre.env (antes de ella), compare.txt,
#               battery.tsv (códigos de salida de las etapas de batería y sondas ejecutadas en el destino),
#               import.out (reporte de tlania-import), unchanged.txt (source_unchanged.sh),
#               manifest.json (de la exportación), snap-dst/mariadb.tsv (snapshot.sh del destino)
# La evaluación es local y sin conexión; una entrada faltante hace FAIL su aserción (R11 es SKIP mientras
# no exista un escenario automatizado). Exit 0 cuando ninguna aserción falló, 1 en otro caso, 2 por uso.
set -u
LC_ALL=C; export LC_ALL
here=$(cd "$(dirname "$0")/../.." && pwd)
MAP=${TLANIA_PATH_MAP:-$here/docs/migration/path-map.tsv}
# shellcheck disable=SC2015  # C must run when either test fails
[ $# = 2 ] && [ -r "$1" ] && [ -d "$2" ] || { sed -n '2,13p' "$0" | sed 's/^# \{0,1\}//' >&2; exit 2; }
E=$1 T=$2
nfail=0 npass=0 nskip=0
res() { # R status text
    echo "$2 $1: $3"
    case $2 in PASS) npass=$((npass + 1)) ;; FAIL) nfail=$((nfail + 1)) ;; *) nskip=$((nskip + 1)) ;; esac
}
kv() { sed -n "s/^$1=//p" "$2" 2> /dev/null | tail -n1; }
ex() { kv "$1" "$E"; }
fa() { kv "$1" "$T/facts.env"; }
bat() { awk -F'\t' -v k="$1" '$1 == k { v = $2 } END { print v }' "$T/battery.tsv" 2> /dev/null; }
verdict() { sed -n "s/^\(PASS\|FAIL\|SKIP\) $1: .*/\1/p" "$T/compare.txt" 2> /dev/null | tail -n1; }

# eq R KEY...: cada hecho es igual al valor esperado (y es conocido)
eq() {
    local r=$1 k bad="" ok=""
    shift
    for k; do
        local e f; e=$(ex "$k"); f=$(fa "$k")
        if [ -z "$e" ] || [ "$e" = unknown ]; then bad="$bad $k: no expected value;"
        elif [ "$f" != "$e" ]; then bad="$bad $k: $f (expected $e);"
        else ok="$ok $k=$f"; fi
    done
    if [ -z "$bad" ]; then res "$r" PASS "${ok# }"; else res "$r" FAIL "${bad# }"; fi
}
# cmpv R ITEM...: los veredictos de compare.sh deben ser PASS (o SKIP para los elementos listados tras "--")
cmpv() {
    local r=$1 k v bad="" ok="" opt=0
    shift
    for k; do
        [ "$k" = -- ] && { opt=1; continue; }
        v=$(verdict "$k")
        if [ "$v" = PASS ] || { [ "$opt" = 1 ] && [ "$v" = SKIP ]; }; then ok="$ok $k=$v"; else bad="$bad $k=${v:-missing}"; fi
    done
    if [ -z "$bad" ]; then echo "${ok# }"; return 0; fi
    echo "compare.sh:${bad}"; return 1
}
batok() { [ "$(bat "$1")" = 0 ]; }
# límite conocido L7 (docs/migration/known-limits.md): install_amp agrega la única llave de tlaniapbx_settings que
# faltaba en el origen; se acepta solo cuando el reporte de importación lo declara ("N rows (imported N-1)")
l7=$(sed -n 's/.*tlaniapbx_settings: \([0-9][0-9]*\) rows (imported \([0-9][0-9]*\)).*/\1 \2/p' "$T/import.out" 2> /dev/null | tail -n1)
l7ok() { [ -n "$l7" ] && [ "$l7" = "$1 $2" ] && [ "$1" = $(($2 + 1)) ]; }

# R1, R2: conteos de objetos
eq R1 users devices
eq R2 trunks queues queue_members ivrs announcements incoming

# R3: filas de CDR >= esperadas, calldate más antigua y más reciente iguales
e=$(ex cdr_rows) f=$(fa cdr_rows)
if [ -n "$e" ] && [ "$e" != unknown ] && [ "${f:-x}" != unknown ] && [ "${f:-0}" -ge "$e" ] 2> /dev/null &&
    [ "$(fa cdr_min)" = "$(ex cdr_min)" ] && [ "$(fa cdr_max)" = "$(ex cdr_max)" ] && [ -n "$(ex cdr_min)" ]; then
    res R3 PASS "cdr rows $f >= $e, calldate $(fa cdr_min) .. $(fa cdr_max)"
else
    res R3 FAIL "cdr rows ${f:-?} (expected >= ${e:-?}), min $(fa cdr_min) (expected $(ex cdr_min)), max $(fa cdr_max) (expected $(ex cdr_max))"
fi

# R4: filas por tabla de cada base de datos importada = manifiesto (tablas vivas >=)
if [ -r "$T/manifest.json" ] && [ -r "$T/snap-dst/mariadb.tsv" ] && command -v python3 > /dev/null; then
    out=$(python3 -I - "$T/manifest.json" "$T/snap-dst/mariadb.tsv" "$MAP" "${l7:-}" << 'EOF'
import json, sys
m = json.load(open(sys.argv[1]))
l7 = tuple(int(x) for x in sys.argv[4].split()) if len(sys.argv[4].split()) == 2 else None
known = []
rows = {}
for l in open(sys.argv[2]):
    p = l.rstrip('\n').split('\t')
    if len(p) == 4 and p[2] == '#rows': rows[(p[0], p[1])] = int(p[3])
copy = set()
for i, l in enumerate(open(sys.argv[3])):
    p = l.rstrip('\n').split('\t')
    if i and len(p) > 9 and p[9] == 'copiar': copy.add(p[0])
bad, n = [], 0
for d in m['mariadb']['databases']:
    if d.get('item') not in copy: continue
    for t in d['tables']:
        name = t['name']
        if (d['name'], name) not in rows and name.startswith('issabelpbx_'): name = 'tlaniapbx_' + name[11:]
        got = rows.get((d['name'], name))
        n += 1
        if got is None: bad.append('%s.%s missing' % (d['name'], name))
        elif name == 'tlaniapbx_settings' and l7 == (got, t['rows']) and got == t['rows'] + 1:
            known.append('known L7: %s.%s %d = manifest %d + the key install_amp adds' % (d['name'], name, got, t['rows']))
        elif (got < t['rows']) if t.get('live') else (got != t['rows']): bad.append('%s.%s %d (manifest %d)' % (d['name'], name, got, t['rows']))
print(('FAIL ' + '; '.join(bad[:10])) if bad else ('PASS %d tables equal to the manifest' % n) + ''.join('; ' + k for k in known))
EOF
)
    res R4 "${out%% *}" "${out#* }"
else
    res R4 FAIL "manifest.json, snap-dst/mariadb.tsv or python3 missing"
fi

# R5: archivos de buzón de voz y bytes por buzón, propietario asterisk (elemento asterisk-voicemail de compare.sh)
if t=$(cmpv R5 asterisk-voicemail); then res R5 PASS "$t"; else res R5 FAIL "$t"; fi
# R6: grabaciones personalizadas y MOH, lista y sha256
if t=$(cmpv R6 asterisk-sounds-custom -- asterisk-moh asterisk-mohmp3); then res R6 PASS "$t"; else res R6 FAIL "$t"; fi

# R7: inicios de sesión de la GUI
if [ "$(fa gui_admin_login)" = ok ] && [ "$(fa gui_user2_login)" = ok ] && [ "$(fa gui_user2_menus)" = ok ]; then
    res R7 PASS "admin with the source password; $(ex GUI_USER2) sees only its menus"
else
    res R7 FAIL "admin login $(fa gui_admin_login), second user login $(fa gui_user2_login), its menus $(fa gui_user2_menus)"
fi

# R8: filas de tlaniapbx_settings = origen; 0 coincidencias sin clasificar de la plataforma anterior (--scan de la migración de nombres)
if [ "$(fa settings_table)" = tlaniapbx_settings ] && [ -n "$(ex settings_rows)" ] && [ "$(fa settings_rows)" = "$(ex settings_rows)" ] && [ "$(fa name_scan_rc)" = 0 ]; then
    res R8 PASS "tlaniapbx_settings $(fa settings_rows) rows; name scan clean"
elif [ "$(fa settings_table)" = tlaniapbx_settings ] && [ -n "$(ex settings_rows)" ] && l7ok "$(fa settings_rows)" "$(ex settings_rows)" && [ "$(fa name_scan_rc)" = 0 ]; then
    res R8 PASS "tlaniapbx_settings $(fa settings_rows) rows = source $(ex settings_rows) + the key install_amp adds (known L7, import report); name scan clean"
else
    res R8 FAIL "settings table $(fa settings_table) rows $(fa settings_rows) (expected $(ex settings_rows)); tlania-name-migration --scan rc $(fa name_scan_rc)"
fi

# R9: registro con los secretos del origen y una llamada contestada con CDR + grabación
if batok 02 && batok 03; then res R9 PASS "battery 02 (register) and 03 (call, CDR, recording) passed"
else res R9 FAIL "battery 02 rc $(bat 02), 03 rc $(bat 03)"; fi
# R10: el IVR reproduce la grabación personalizada importada
if batok 05:ivr && [ "$(bat ivr_sound_played)" -ge 1 ] 2> /dev/null; then res R10 PASS "IVR call passed, custom recording opened $(bat ivr_sound_played) time(s)"
else res R10 FAIL "battery 05 ivr rc $(bat 05:ivr), custom recording opened $(bat ivr_sound_played)"; fi
# R11: recuperación de buzón de voz con el PIN del origen
if [ -n "$(bat vm_pin)" ]; then
    if batok vm_pin; then res R11 PASS "voicemail reached with the source PIN"; else res R11 FAIL "voicemail retrieval rc $(bat vm_pin)"; fi
else
    res R11 SKIP "no automated scenario yet (dial the voicemail with the source PIN by hand in the lab)"
fi
# R12: conteo de llaves astdb = manifiesto, cada llave y valor iguales (elemento astdb de compare.sh)
mk=""
[ -r "$T/manifest.json" ] && command -v python3 > /dev/null &&
    mk=$(python3 -I -c 'import json,sys; a=json.load(open(sys.argv[1]))["astdb"]; print(a["keys"] if a else "")' "$T/manifest.json" 2> /dev/null)
# los contactos de /registrar/ que vencieron entre la exportación y la importación los elimina Asterisk
# (compare.sh trata la familia como volátil): el conteo puede diferir exactamente por esas llaves
reg() { if [ -r "$1" ]; then awk -F'\t' '$1 ~ /^\/registrar\// { n++ } END { print n + 0 }' "$1"; else echo 0; fi; }
mkr=""; [ -z "$mk" ] || mkr=$((mk - $(reg "$T/snap-src/astdb.tsv") + $(reg "$T/snap-dst/astdb.tsv")))
if t=$(cmpv R12 astdb) && [ -n "$mk" ] && [ "$(fa astdb_keys)" = "$mk" ]; then res R12 PASS "$(fa astdb_keys) keys = manifest; $t"
elif t=$(cmpv R12 astdb) && [ -n "$mk" ] && [ "$mk" != "$mkr" ] && [ "$(fa astdb_keys)" = "$mkr" ]; then
    res R12 PASS "$(fa astdb_keys) keys = manifest $mk without the expired /registrar/ contacts; $t"
else res R12 FAIL "astdb keys $(fa astdb_keys) (manifest ${mk:-?}); $t"; fi
# R13: inicio de sesión IMAP con la contraseña del origen, mismos mensajes y cuerpos; un mensaje nuevo entregado
if t=$(cmpv R13 mail-spool mail-sasldb) && batok mail; then res R13 PASS "$t; new message delivered and read"
else res R13 FAIL "$t; new message rc $(bat mail)"; fi
# R14: regla de firewall y entrada de whitelist activas, port-knock abre, ignoreip de fail2ban conservado
if t=$(cmpv R14 sqlite-iptables fail2ban-ignoreip) && [ "$(fa nft_rule_port)" = yes ] && [ "$(fa nft_whitelist)" = yes ] &&
    [ "$(fa f2b_ignoreip)" = yes ] && batok portknock; then
    res R14 PASS "nft rule and whitelist present, ignoreip kept, port-knock opened; $t"
else
    res R14 FAIL "nft rule $(fa nft_rule_port), whitelist $(fa nft_whitelist), ignoreip $(fa f2b_ignoreip), port-knock rc $(bat portknock); $t"
fi
# R15: Apache sirve el certificado importado
if t=$(cmpv R15 tls-cert tls-key) && [ -n "$(fa tls_served_sha256)" ] && [ "$(fa tls_served_sha256)" = "$(fa tls_file_sha256)" ] &&
    [ "$(fa tls_served_sha256)" = "$(ex tls_served_sha256)" ]; then
    res R15 PASS "served fingerprint = imported certificate = source"
else
    res R15 FAIL "served $(fa tls_served_sha256), file $(fa tls_file_sha256), source $(ex tls_served_sha256); $t"
fi
# R16: sin unidades fallidas, sin denegaciones de AppArmor, etapa de servicios en verde
ad=$(fa apparmor_denied)
if [ "$(fa failed_units)" = 0 ] && { [ "$ad" = 0 ] || [ "$ad" = n/a ]; } && batok 11; then res R16 PASS "0 failed units, AppArmor denials $ad, battery 11 passed"
else res R16 FAIL "failed units $(fa failed_units), AppArmor denials $ad, battery 11 rc $(bat 11)"; fi
# R17: identidad de red y tareas cron reportadas, red del destino sin cambios
if [ -r "$T/import.out" ] && grep -qE '^ITEM[[:space:]]+network-identity[[:space:]]+report' "$T/import.out" &&
    grep -qE '^ITEM[[:space:]]+crontabs[[:space:]]+report' "$T/import.out" &&
    [ -n "$(fa network_sha)" ] && [ "$(fa network_sha)" = "$(kv network_sha "$T/facts-pre.env")" ]; then
    res R17 PASS "network identity and cron jobs reported; network configuration unchanged"
else
    res R17 FAIL "import report lines or network digest differ (before $(kv network_sha "$T/facts-pre.env"), after $(fa network_sha))"
fi
# R18: origen sin cambios alrededor de la exportación
if [ -r "$T/unchanged.txt" ] && tail -n1 "$T/unchanged.txt" | grep -q '^source_unchanged: PASS'; then res R18 PASS "$(tail -n1 "$T/unchanged.txt")"
else res R18 FAIL "$(tail -n1 "$T/unchanged.txt" 2> /dev/null || echo 'unchanged.txt missing')"; fi

echo "assert_import: $npass passed, $nfail failed, $nskip skipped"
[ "$nfail" = 0 ]
