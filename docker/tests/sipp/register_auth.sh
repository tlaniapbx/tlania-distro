#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# Registro PJSIP con auth + fallo de autenticación 401 — escenario determinístico
# para el lab docker (misión §11.4: "Registro PJSIP" y "fallos de autenticación").
#
# Requiere: stack `up` (PBX_IMAGE=tlania/pbx:deb13) y el servicio
# sipptest con IP fija SIPPTEST_IP (compose.yaml, 172.30.0.50 por omisión). El rig
# agrega en el pbx un trio pjsip 700 (endpoint/auth/aor) + identify /32 hacia esa IP durante
# el test y lo remueve al terminar (cleanup garantizado por trap).
#
# Uso: DOCKER="sudo docker" ./register_auth.sh
set -u
cd "$(dirname "$0")"
DOCKER="${DOCKER:-sudo docker}"
COMPOSE="$DOCKER compose --profile test"
PROJECT="${COMPOSE_PROJECT_NAME:-tlania-dev}"
PBX_C="$PROJECT-pbx-1"
SIPP_C="$PROJECT-sipptest-1"
PBX_IP="${PBX_IP:-172.30.0.10}"
SIPPTEST_IP="${SIPPTEST_IP:-172.30.0.50}"
PASSED=0; FAILED=0
check() { if [ "$2" -ge "$3" ]; then echo "PASS: $1"; PASSED=$((PASSED+1)); else echo "FAIL: $1 — obtenido $2, esperado >= $3"; FAILED=$((FAILED+1)); fi; }
check_eq() { if [ "$2" = "$3" ]; then echo "PASS: $1"; PASSED=$((PASSED+1)); else echo "FAIL: $1 — obtenido $2, esperado $3"; FAILED=$((FAILED+1)); fi; }
contacts700() { $DOCKER exec "$PBX_C" asterisk -rx "pjsip show contacts" 2>&1 | grep -cE "700/sip|/sip:700"; }

cleanup() {
  $DOCKER exec "$PBX_C" bash -c '
    python3 - <<PYEOF
s = open("/etc/asterisk/pjsip_custom.conf").read()
i = s.find("\n[700]\ntype=endpoint")
if i >= 0:
    s = s[:i] + "\n"
j = s.find("\n[test700]")
if j >= 0:
    s = s[:j] + "\n"
open("/etc/asterisk/pjsip_custom.conf","w").write(s.rstrip() + "\n")
print("fixture removido")
PYEOF
    for m in res_pjsip.so res_pjsip_endpoint_identifier_ip.so; do asterisk -rx "module reload $m" >/dev/null 2>&1; done
  ' >/dev/null 2>&1
  $COMPOSE stop sipptest >/dev/null 2>&1 || true
}
trap cleanup EXIT

echo "=== setup: servicio sipptest (IP fija) + fixture pjsip 700 ==="
$COMPOSE up -d sipptest >/dev/null 2>&1
sleep 2
IP=$($DOCKER inspect "$SIPP_C" --format '{{range .NetworkSettings.Networks}}{{.IPAddress}}{{end}}' 2>/dev/null)
check_eq "IP de sipptest es $SIPPTEST_IP" "$IP" "$SIPPTEST_IP" || exit 2
echo "IP=$IP"

$DOCKER exec -e SIPPTEST_IP="$SIPPTEST_IP" "$PBX_C" bash -c '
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
match=$SIPPTEST_IP/32
"""
open("/etc/asterisk/pjsip_custom.conf","w").write(s)
print("fixture ok")
PYEOF
for m in res_pjsip.so res_pjsip_endpoint_identifier_ip.so; do asterisk -rx "module reload $m" >/dev/null 2>&1; done
sleep 2'
AOR_OK=$($DOCKER exec "$PBX_C" asterisk -rx "pjsip show aor 700" 2>&1 | grep -c "Aor:  700")
check_eq "fixture: aor 700 cargado" "$AOR_OK" "1" || exit 2

$DOCKER cp "$PWD/reg_ok.xml" "$SIPP_C":/tmp/reg_ok.xml >/dev/null 2>&1
$DOCKER cp "$PWD/reg_bad.xml" "$SIPP_C":/tmp/reg_bad.xml >/dev/null 2>&1

echo '=== TEST A: password incorrecto (esperado: rechazo, sin contacto) ==='
$COMPOSE exec -T sipptest sh -c 'printf "SEQUENTIAL\nwrongpass\n" > /tmp/inf.txt; sipp -sf /tmp/reg_bad.xml -inf /tmp/inf.txt '"$PBX_IP"':5060 -timeout 12s -m 1 >/dev/null 2>&1'
sleep 1
N=$(contacts700)
check_eq "TEST A: registro con password incorrecto rechazado (contactos=0)" "$N" "0"

echo '=== TEST B: password correcto (esperado: contacto registrado) ==='
$COMPOSE exec -T sipptest sh -c 'printf "SEQUENTIAL\ngoodpass\n" > /tmp/inf.txt; sipp -sf /tmp/reg_ok.xml -inf /tmp/inf.txt '"$PBX_IP"':5060 -timeout 12s -m 1 >/dev/null 2>&1'
sleep 1
N=$(contacts700)
check "TEST B: registro con password correcto aceptado (contactos>=1)" "$N" "1"

echo '=== TEST C: cleanup remueve fixture y el contacto caduca/desaparece ==='
cleanup
sleep 2
N=$(contacts700)
check_eq "TEST C: contactos 700 tras cleanup" "$N" "0"

echo "----------------------------------------"
echo "RESUMEN: PASS=$PASSED FAIL=$FAILED"
exit $FAILED
