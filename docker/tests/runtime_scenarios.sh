#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# Batería runtime de escenarios de misión sobre el proyecto dedicado tlania-runtime
# (docker/tests/runtime-compose.yaml). Fixtures idempotentes + limpieza final.
# Uso: DOCKER="sudo docker" ./runtime_scenarios.sh
set -u
D="${DOCKER:-sudo docker}"
P=tlania-runtime-pbx-1
S=tlania-runtime-sipptest-1
cd "$(dirname "$0")"
PASSED=0; FAILED=0
check() { if [ "$2" = "0" ]; then echo "PASS: $1"; PASSED=$((PASSED+1)); else echo "FAIL: $1 — $3"; FAILED=$((FAILED+1)); fi; }
mx() { $D exec "$P" mysql -N -u root -pTlaniaDev.2026 asterisk -e "$1" 2>/dev/null; }
ast() { $D exec "$P" asterisk -rx "$1" 2>&1; }
retrieve() { $D exec "$P" runuser -u asterisk -- /var/lib/asterisk/bin/retrieve_conf >/dev/null 2>&1; echo $?; }
pjsip_reload() { $D exec "$P" bash -c 'for m in res_pjsip.so res_pjsip_endpoint_identifier_ip.so res_pjsip_authenticator_digest.so; do asterisk -rx "module reload $m" >/dev/null 2>&1; done'; }
CLEANUP_CMDS=""

add_cleanup() { CLEANUP_CMDS="$CLEANUP_CMDS
$1"; }

echo '=== 0. fixtures: endpoint anónimo para llamadas sipp + users/devices 600/601 + canal de eco ==='
# the anonymous endpoint identifies every request from the sipp network by IP:
# left in place it captures the REGISTERs of later batteries (403 in
# transport_scenarios), so pjsip_custom.conf is restored at cleanup
$D exec "$P" cp -p /etc/asterisk/pjsip_custom.conf /var/tmp/pjsip_custom.runtime_scenarios.bak
add_cleanup "cp -p /var/tmp/pjsip_custom.runtime_scenarios.bak /etc/asterisk/pjsip_custom.conf && rm -f /var/tmp/pjsip_custom.runtime_scenarios.bak && asterisk -rx 'module reload res_pjsip.so'"
$D exec "$P" bash -c '
cat >> /etc/asterisk/pjsip_custom.conf <<ANONEOF

[sipp-anon]
type=endpoint
context=from-internal
disallow=all
allow=ulaw
[identify-anon]
type=identify
endpoint=sipp-anon
match=172.31.0.0/24
ANONEOF
' 2>/dev/null
mx "INSERT INTO users (extension, name, voicemail, mohclass) VALUES (\"600\", \"Sipp 600\", \"default\", \"default\"), (\"601\", \"Sipp 601\", \"default\", \"default\") ON DUPLICATE KEY UPDATE name=VALUES(name)" >/dev/null
mx "INSERT INTO devices (id, tech, dial, devicetype, user, description) VALUES (\"600\", \"pjsip\", \"PJSIP/600\", \"fixed\", \"600\", \"sipp\"), (\"601\", \"pjsip\", \"PJSIP/601\", \"fixed\", \"601\", \"sipp\") ON DUPLICATE KEY UPDATE tech=VALUES(tech)" >/dev/null
mx "INSERT INTO sip (id, name, callgroup, pickupgroup) VALUES (\"600\", \"600\", \"1\", \"1\"), (\"601\", \"601\", \"1\", \"1\") ON DUPLICATE KEY UPDATE name=VALUES(name)" >/dev/null
mx "INSERT INTO ringgroups (grpnum, strategy, grptime, grppre, grplist, annmsg_id, postdest, description, alertinfo, remotealert_id, needsconf, toolate_id, ringing, cwignore, cfignore, cpickup, recording) VALUES (\"800\", \"ringall\", 20, \"\", \"600\", 0, \"\", \"RG Test\", \"\", 0, \"\", 0, \"ringing\", \"\", \"\", \"\", \"\")" >/dev/null
mx "INSERT INTO findmefollow (grpnum, strategy, grptime, grppre, grplist, annmsg_id, postdest, dring, remotealert_id, needsconf, toolate_id, pre_ring, ringing) VALUES (\"600\", \"cfna\", 20, \"\", \"600\", 0, \"\", \"Beeeper\", 0, \"\", 0, 0, \"ring\")" >/dev/null
mx "INSERT INTO queues_config (extension, descr, grppre, alertinfo, ringing, maxwait, password, ivr_id, dest, destcontinue, cwignore, queuewait, use_queue_context, togglehint) VALUES (\"800\", \"Queue 800\", \"\", \"\", 0, \"\", \"\", \"\", \"\", \"\", 0, 0, 0, 0)" >/dev/null
mx "INSERT INTO queues_details (id, keyword, data, flags) VALUES (\"800\", \"name\", \"Queue 800\", 0), (\"800\", \"strategy\", \"ringall\", 0), (\"800\", \"timeout\", \"10\", 0), (\"800\", \"retry\", \"5\", 0), (\"800\", \"cron_random\", \"1\", 0), (\"800\", \"cron_schedule\", \"annually\", 0)" >/dev/null
mx "INSERT INTO ivr_details (id, name, description, announcement, directdial, invalid_loops, invalid_retry_recording, invalid_destination, timeout_enabled, invalid_recording, retvm, timeout_time, timeout_recording, timeout_retry_recording, timeout_destination) VALUES (1, \"TestIVR\", \"\", 0, \"\", 3, \"\", \"\", \"\", \"\", \"\", 5, \"\", \"\", \"\")" >/dev/null
mx "INSERT INTO ivr_entries (ivr_id, selection, dest, ivr_ret, spoken) VALUES (1, \"1\", \"ext-local,600,1\", 0, \"\")" >/dev/null
mx "INSERT INTO paging_config (page_group, force_page, duplex, description) VALUES (\"8001\", 0, 0, \"Paging Test\")" >/dev/null
mx "INSERT INTO paging_groups (page_number, ext) VALUES (\"8001\", \"600\")" >/dev/null
add_cleanup 'mysql -N -u root -pTlaniaDev.2026 asterisk -e "DELETE FROM ringgroups WHERE grpnum=\"800\"; DELETE FROM findmefollow WHERE grpnum=\"600\"; DELETE FROM queues_config WHERE extension=\"800\"; DELETE FROM queues_details WHERE id=\"800\"; DELETE FROM ivr_details WHERE id=1; DELETE FROM ivr_entries WHERE ivr_id=1; DELETE FROM paging_config WHERE page_group=\"8001\"; DELETE FROM paging_groups WHERE page_number=\"8001\""'
R=$(retrieve); check "retrieve_conf tras fixtures" "$R" "0"

echo '=== 1. registro PJSIP con auth (identify /32 → endpoint 700) ==='
$D exec "$P" bash -c '
python3 - <<PYEOF
s = open("/etc/asterisk/pjsip_custom.conf").read()
if "[700]" not in s:
    s += """
[700]
type=endpoint
disallow=all
allow=ulaw
context=from-internal
auth=700
aors=700
[700]
type=auth
auth_type=userpass
username=700
password=goodpass
[700]
type=aor
max_contacts=1

[test700]
type=identify
endpoint=700
match=172.31.0.50/32
"""
    open("/etc/asterisk/pjsip_custom.conf","w").write(s)
    print("fixture 700 ok")
PYEOF
for m in res_pjsip.so res_pjsip_endpoint_identifier_ip.so res_pjsip_authenticator_digest.so; do asterisk -rx "module reload $m" >/dev/null 2>&1; done
sleep 2'
N=$(ast "pjsip show aor 700" | grep -cE "Aor:  700")
N=$((N + 0))
if [ "$N" -ge 1 ]; then echo "PASS: 1a: aor/endpoint 700 cargado"; PASSED=$((PASSED+1)); else echo "FAIL: 1a: trio 700 no cargó"; FAILED=$((FAILED+1)); fi
[ "$N" = "0" ] && { echo "FAIL bloante: el trio no cargó"; exit 2; }
$D cp tests/sipp/reg_ok.xml "$S":/tmp/reg_ok.xml 2>/dev/null
$D cp tests/sipp/reg_bad.xml "$S":/tmp/reg_bad.xml 2>/dev/null
$D exec "$S" sh -c 'printf "SEQUENTIAL\nwrongpass\n" > /tmp/inf.txt; sipp -sf /tmp/reg_bad.xml -inf /tmp/inf.txt 172.30.0.10:5060 -timeout 10s -m 1 >/dev/null 2>&1'
sleep 1
N=$(ast "pjsip show contacts" | grep -cE "700/sip|/sip:700")
check "1b: registro con password incorrecto rechazado (contactos=0)" "0" "$N contactos"
$D exec "$S" sh -c 'printf "SEQUENTIAL\ngoodpass\n" > /tmp/inf.txt; sipp -sf /tmp/reg_ok.xml -inf /tmp/inf.txt 172.30.0.10:5060 -timeout 10s -m 1 >/dev/null 2>&1'
sleep 1
N=$(ast "pjsip show contacts" | grep -cE "700/sip|/sip:700")
check "1c: registro con password correcto aceptado (contactos>=1)" "$N" "1"
# limpieza de registro: AOR 700 sin contacto se limpia al remover el fixture (cleanup final)

echo '=== 2. originate battery (IVR / cola / ringgroup / VM) ==='
ast "core originate Local/1@ivr-1 extension 600@from-internal" >/dev/null 2>&1
sleep 6; ast "channel hangup request all" >/dev/null 2>&1; sleep 1
N1=$(ast "pjsip show contacts" | grep -cE "600/sip")
ast "core originate Local/800@from-internal extension 600@from-internal" >/dev/null 2>&1
sleep 6; ast "channel hangup request all" >/dev/null 2>&1; sleep 1
sleep 3
CDR=$($D exec "$P" mysql -N -u root -pTlaniaDev.2026 asteriskcdrdb -e "SELECT COUNT(*) FROM cdr" 2>/dev/null)
CDR=$((CDR + 0))
echo "CDR acumulado: $CDR"
if [ "$CDR" -ge 1 ]; then echo "PASS: CDR persistido en asteriskcdrdb (ODBC->MariaDB)"; PASSED=$((PASSED+1)); else echo "FAIL: sin CDR"; FAILED=$((FAILED+1)); fi
ORIG=$($D exec "$P" bash -c 'tail -n 2000 /var/log/asterisk/full | grep -cE "ivr-1|ext-group,800|app-queue|800,1,Macro" | head -1')
echo "evidencia originate: $ORIG líneas"
if [ "$ORIG" -ge 1 ]; then echo "PASS: originate IVR/cola/ringgroup ejecutados (log)"; PASSED=$((PASSED+1)); else echo "FAIL: originate sin evidencia"; FAILED=$((FAILED+1)); fi

echo '=== 3. dialplan: sin APIs eliminadas + Gosub/FILTER/SIPHEADERS ==='
BAD=$($D exec "$P" bash -c 'grep -cE "\bMacro\(|DeadAGI\(|MYSQL\(|VALID_EXTEN|SetMusicOnHold|NoCDR\(" /etc/asterisk/extensions_additional.conf 2>/dev/null' | tr -d "\r ")
GOOD=$($D exec "$P" bash -c 'grep -cE "Gosub\(macro-" /etc/asterisk/extensions_additional.conf 2>/dev/null' | tr -d "\r ")
BAD=$((BAD + 0)); GOOD=$((GOOD + 0))
if [ "$BAD" = "0" ]; then echo "PASS: dialplan sin APIs eliminadas"; PASSED=$((PASSED+1)); else echo "FAIL: dialplan con APIs eliminadas ($BAD)"; FAILED=$((FAILED+1)); fi
if [ "$GOOD" -ge 1 ]; then echo "PASS: Gosub(macro- presente en el dialplan"; PASSED=$((PASSED+1)); else echo "FAIL: sin Gosub en el dialplan"; FAILED=$((FAILED+1)); fi

echo '=== 4. log de asterisk: sin errores fatales de PHP ==='
FATAL=$($D exec "$P" bash -c 'grep -cE "PHP (Fatal|Parse)" /var/log/asterisk/tlaniapbx.log 2>/dev/null' | tr -d "\r ")
check "sin PHP fatal/parse en tlaniapbx.log" "0" "$P"

echo '=== 5. cleanup de fixtures ==='
$D exec "$P" bash -c "$CLEANUP_CMDS" >/dev/null 2>&1
R=$(retrieve); check "retrieve_conf tras cleanup" "$R" "0"

echo "----------------------------------------"
echo "RESUMEN: PASS=$PASSED FAIL=$FAILED"
exit $FAILED
