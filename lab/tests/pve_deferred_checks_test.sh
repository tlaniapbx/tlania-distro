#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# shellcheck disable=SC2015,SC2016  # ok/bad always return 0; literal patterns in fixtures
# lab/pve-deferred-checks.sh (verificaciones diferidas heredadas de la fase 3 del producto) con
# herramientas de red falsas, en dos partes:
#   A  el lado del laboratorio: una copia del script y de lab/lib/pve.sh en un árbol temporal; curl responde
#      por ruta de API, ssh registra sus argumentos y hace de invitado desde un archivo de salida predefinido,
#      pve_ssh proviene del archivo de entorno falso del laboratorio. No contacta a ningún host.
#   B  el programa del invitado (--print-guest) ejecutado aquí contra curl, nft, sqlite3 y mariadb falsos
#      y una raíz web de fixtures: cada verificación pasa con el fixture en verde y cada control
#      negativo pone en rojo exactamente su verificación. No se instala ni se cambia nada en esta máquina.
set -u
# shellcheck source=lab/tests/lib.sh
. "$(dirname "$0")/lib.sh"
if ! command -v jq >/dev/null; then
    bad "jq available (lab/lib/pve.sh parses the API answers with it)"
    summary
    exit 1
fi

W=$(mktemp -d)
trap 'rm -rf "$W"' EXIT
export FAKE_LOG=$W/calls.log
PATH=$(fake_bin "$W"):$PATH
fake_env "$W/pve.env"
export TLANIA_PVE_ENV=$W/pve.env LAB_POLL_INTERVAL=0
FAKE_ADDR=$(printf '%s.%s.%s.%s' 192 0 2 78)
# valores de rango de documentación de los fixtures del invitado (parte B), construidos de la misma manera
DOCIP=$(printf '%s.%s.%s.%s' 203 0 113 5) DOCIP2=$(printf '%s.%s.%s.%s' 198 51 100 1)
export FAKE_ADDR DOCIP DOCIP2

# --- parte A: falsos ---------------------------------------------------------------------------
cat > "$W/bin/curl" <<'EOF'
#!/bin/bash
m=GET url='' prev=''
for a; do
    [ "$prev" = -X ] && m=$a
    case $a in https://*) url=$a ;; esac
    prev=$a
done
p=${url#*/api2/json}
printf 'curl %s %s\n' "$m" "$p" >> "$FAKE_LOG"
upid='UPID:testnode:0000ABCD:0000ABCD:0000ABCD:qmtask:206:root@pam:'
case "$m $p" in
    "GET "*/config) body='{"data":{"tags":"tlania-test"}}' ;;
    "GET "*/tasks/*/status) body='{"data":{"status":"stopped","exitstatus":"OK"}}' ;;
    "GET "*/status/current) body='{"data":{"status":"stopped"}}' ;;
    "POST "*/rollback | "POST "*/status/start) body="{\"data\":\"$upid\"}" ;;
    "POST "*/agent/ping) body='{"data":{}}' ;;
    "GET "*/agent/network-get-interfaces)
        body="{\"data\":{\"result\":[{\"name\":\"enp1s0\",\"ip-addresses\":[{\"ip-address-type\":\"ipv4\",\"ip-address\":\"$FAKE_ADDR\"}]}]}}" ;;
    *) body='{"data":null}' ;;
esac
printf '%s\n%s' "$body" "${FAKE_CURL_CODE:-200}"
EOF
# ssh: "install ..." guarda el programa del invitado enviado; un comando que nombra checks.sh hace de
# invitado (stdin guardado, salida predefinida, exit FAKE_GUEST_RC); cualquier otra cosa tiene éxito de inmediato
cat > "$W/bin/ssh" <<'EOF'
#!/bin/bash
echo "ssh $*" >> "$FAKE_LOG"
case " $* " in
    *"install -m 700 /dev/stdin "*) cat > "$FAKE_PUSHED" ;;
    *checks.sh*) cat > "$FAKE_STDIN"; cat "$FAKE_GUEST_OUT"; exit "${FAKE_GUEST_RC:-0}" ;;
esac
exit 0
EOF
chmod +x "$W/bin/curl" "$W/bin/ssh"
export FAKE_PUSHED=$W/pushed.sh FAKE_STDIN=$W/guest-stdin FAKE_GUEST_OUT=$W/guest-out

mkdir -p "$W/lab/lib"
cp "$LAB_TOP/lab/pve-deferred-checks.sh" "$W/lab/" 2>/dev/null
cp "$LAB_TOP/lab/lib/pve.sh" "$W/lab/lib/"

R=$W/run
mkdir -p "$R"
for f in id_ed25519 root.pw known_hosts; do echo "x-$f" > "$R/$f"; done
printf 'ADMIN-PW-GUITEST' > "$R/admin.pw"; printf 'db-pw' > "$R/mariadb.pw"

green_out() {
    cat > "$FAKE_GUEST_OUT" <<'EOF'
PASS: page index.php?menu=dashboard
modules: PASS (RESUMEN: PASS=160 FAIL=0)
news: PASS (network blocked (control failed); applet HTTP 200 status error in 3.1 s)
sipsettings: PASS (HTTP 200; external IP field present; detect button disabled; settings unchanged)
geoip: PASS (network blocked; map HTTP 200, homecountry HTTP 200; no external script)
soap: PASS (RESUMEN: PASS=15 FAIL=0)
EOF
}
reset() { : > "$FAKE_LOG"; rm -f "$FAKE_PUSHED" "$FAKE_STDIN"; green_out; }
deferred() { bash "$W/lab/pve-deferred-checks.sh" "$@" > "$W/out" 2>&1; }

[ -f "$W/lab/pve-deferred-checks.sh" ] && ok "lab/pve-deferred-checks.sh exists" || bad "lab/pve-deferred-checks.sh exists"

# --- uso y protecciones: se rechaza antes de leer el archivo de entorno y antes de cualquier llamada --------
for v in 199 250 100 020 abc ''; do
    reset
    deferred "$v" --run-dir "$R"; rc=$?
    [ "$rc" = 2 ] && [ ! -s "$FAKE_LOG" ] && ok "VMID '$v' refused before any call" || bad "VMID '$v' refused before any call (rc $rc: $(cat "$FAKE_LOG"))"
done
reset
deferred 206 --run-dir "$W/nope"; rc=$?
[ "$rc" = 2 ] && [ ! -s "$FAKE_LOG" ] && ok "missing run directory refused" || bad "missing run directory refused (rc $rc)"
reset
deferred 206 --run-dir "$R" --checks 'news rm-rf'; rc=$?
[ "$rc" = 2 ] && [ ! -s "$FAKE_LOG" ] && ok "unknown check refused before any call" || bad "unknown check refused (rc $rc)"
reset
deferred 206 --run-dir "$R" --snapshot 'bad;name'; rc=$?
[ "$rc" = 2 ] && [ ! -s "$FAKE_LOG" ] && ok "bad snapshot name refused" || bad "bad snapshot name refused (rc $rc)"
reset
deferred --help; rc=$?
[ "$rc" = 0 ] && grep -q 'pve-deferred-checks.sh VMID' "$W/out" && ! grep -qE '^(set |here=)' "$W/out" && ok "--help prints the header only" || bad "--help (rc $rc)"

# --- ejecución en verde -------------------------------------------------------------------------------
reset
deferred 206 --run-dir "$R"; rc=$?
D=$R/deferred-1
[ "$rc" = 0 ] && ok "green run: exit 0" || bad "green run: exit 0 (rc $rc: $(cat "$W/out"))"
[ "$(stat -c %a "$D" 2>/dev/null)" = 700 ] && ok "deferred-1 is 0700" || bad "deferred-1 is 0700"
[ "$(head -n1 "$D/summary" 2>/dev/null)" = 'vmid 206 snapshot installed checks modules news sipsettings geoip soap' ] &&
    ok "summary names VMID, snapshot and checks" || bad "summary first line ($(head -n1 "$D/summary" 2>/dev/null))"
[ "$(grep -cE '^(modules|news|sipsettings|geoip|soap): PASS' "$D/summary" 2>/dev/null)" = 5 ] && ok "one PASS line per check" || bad "one PASS line per check ($(cat "$D/summary" 2>/dev/null))"
grep -q '^PASS: page' "$D/summary" && bad "summary holds only the check lines" || ok "summary holds only the check lines"
[ "$(tail -n1 "$D/summary" 2>/dev/null)" = 'DEFERRED: PASS (5/5)' ] && ok "summary ends with DEFERRED: PASS (5/5)" || bad "summary last line ($(tail -n1 "$D/summary" 2>/dev/null))"
grep -q '^PASS: page' "$D/guest.log" 2>/dev/null && ok "full guest output kept in guest.log" || bad "full guest output kept in guest.log"
grep -Eq '^curl POST /nodes/testnode/qemu/206/snapshot/installed/rollback$' "$FAKE_LOG" && ok "rolls back to snapshot installed" || bad "rolls back to snapshot installed"
grep -qx 'pve_ssh qm stop 206' "$FAKE_LOG" && ok "VM stopped after the run" || bad "VM stopped after the run"
"$W/lab/pve-deferred-checks.sh" --print-guest > "$W/printed" 2>/dev/null
[ -s "$FAKE_PUSHED" ] && cmp -s "$FAKE_PUSHED" "$W/printed" && ok "the guest program pushed is the --print-guest one" || bad "pushed guest program"
grep -Eq '^ssh .*-i [^ ]*/id_ed25519 .*root@.* CHECKS=.modules news sipsettings geoip soap. .*/root/tlania-guitest-deferred/checks\.sh' "$FAKE_LOG" &&
    ok "guest program run as root with the run key and the check list" || bad "guest run call ($(grep checks.sh "$FAKE_LOG"))"
[ "$(head -n1 "$FAKE_STDIN" 2>/dev/null)" = 'ADMIN-PW-GUITEST' ] && ok "admin password reaches the guest on stdin" || bad "admin password on stdin"
grep -q 'ADMIN-PW-GUITEST' "$FAKE_LOG" "$W/out" "$D/summary" && bad "admin password never on argv or in the output" || ok "admin password never on argv or in the output"
o_run=$(grep -n -m1 'checks\.sh' "$FAKE_LOG" | cut -d: -f1); o_clean=$(grep -n 'rm -rf /root/tlania-guitest-deferred' "$FAKE_LOG" | tail -n1 | cut -d: -f1)
[ -n "$o_run" ] && [ -n "$o_clean" ] && [ "$o_clean" -gt "$o_run" ] && grep -q 'nft delete table inet guitest_offline' "$FAKE_LOG" &&
    ok "guest cleanup after the run: program removed, offline table dropped" || bad "guest cleanup after the run ($o_run/$o_clean)"
grep -q "$FAKE_ADDR" "$W/out" "$D/summary" && bad "guest address never printed" || ok "guest address never printed"
grep -q 'FAKE-SECRET-VALUE\|pve.invalid' "$W/out" && bad "no secret or host printed" || ok "no secret or host printed"

# --- ejecuciones en rojo ---------------------------------------------------------------------------------
reset
sed -i 's/^news: PASS.*/news: FAIL (applet took 12.0 s, limit 10 s)/' "$FAKE_GUEST_OUT"
deferred 206 --run-dir "$R"; rc=$?
[ "$rc" = 1 ] && [ "$(tail -n1 "$R/deferred-2/summary" 2>/dev/null)" = 'DEFERRED: FAIL (news)' ] && ok "a red check: exit 1, DEFERRED: FAIL naming it" || bad "a red check (rc $rc: $(tail -n1 "$R/deferred-2/summary" 2>/dev/null))"
reset
sed -i '/^soap: /d' "$FAKE_GUEST_OUT"
deferred 206 --run-dir "$R" --pass 9; rc=$?
[ "$rc" = 1 ] && grep -qx 'soap: FAIL (no result from the guest)' "$R/deferred-9/summary" 2>/dev/null &&
    ok "a check without a result line: FAIL (never a silent pass)" || bad "missing result line (rc $rc)"
reset
FAKE_GUEST_RC=3 deferred 206 --run-dir "$R" --pass 10; rc=$?
[ "$rc" = 1 ] && grep -q '^DEFERRED: FAIL (guest program exit 3)' "$R/deferred-10/summary" 2>/dev/null &&
    ok "guest program exit non-zero with all PASS lines: FAIL" || bad "guest exit non-zero (rc $rc: $(tail -n1 "$R/deferred-10/summary" 2>/dev/null))"
reset
deferred 206 --run-dir "$R" --pass 10; rc=$?
[ "$rc" = 2 ] && [ ! -s "$FAKE_LOG" ] && ok "an existing result directory is refused before any call" || bad "existing result directory (rc $rc)"
reset
FAKE_CURL_CODE=500 deferred 206 --run-dir "$R" --pass 11; rc=$?
[ "$rc" = 1 ] && grep -q '^DEFERRED: FAIL (lab step: ' "$R/deferred-11/summary" 2>/dev/null && ! grep -q 'checks\.sh' "$FAKE_LOG" &&
    ok "API failure: DEFERRED: FAIL, guest program never run" || bad "API failure (rc $rc)"

# --- subconjunto y VM= (estilo vm.sh, sin rollback) -----------------------------------------------
reset
deferred 206 --run-dir "$R" --checks 'news soap' --pass 12; rc=$?
[ "$rc" = 0 ] && grep -q "CHECKS='news soap'" "$FAKE_LOG" && [ "$(tail -n1 "$R/deferred-12/summary")" = 'DEFERRED: PASS (2/2)' ] &&
    ok "--checks subset reaches the guest and the summary" || bad "--checks subset (rc $rc: $(tail -n1 "$R/deferred-12/summary" 2>/dev/null))"
reset
VM=$FAKE_ADDR deferred 206 --run-dir "$R" --no-rollback --pass 13; rc=$?
[ "$rc" = 0 ] && ! grep -q 'rollback\|status/start\|network-get-interfaces' "$FAKE_LOG" && ! grep -q 'pve_ssh' "$FAKE_LOG" &&
    ok "VM= with --no-rollback: no rollback, start, lookup or stop" || bad "VM= --no-rollback (rc $rc: $(cat "$FAKE_LOG"))"
grep -q "root@$FAKE_ADDR" "$FAKE_LOG" && ok "VM= is the SSH target" || bad "VM= is the SSH target"
[ "$(head -n1 "$R/deferred-13/summary" 2>/dev/null)" = 'vmid 206 snapshot none (no rollback) checks modules news sipsettings geoip soap' ] &&
    ok "--no-rollback: summary says no snapshot" || bad "--no-rollback summary ($(head -n1 "$R/deferred-13/summary" 2>/dev/null))"

# --- parte B: el programa del invitado contra falsos ---------------------------------------------------
G=$W/guest
mkdir -p "$G/bin" "$G/www/admin/modules/core" "$G/www/admin/modules/sipsettings" "$G/www/admin/modules/fax" \
    "$G/www/modules/calendar/scenarios" "$G/www/modules/cdrreport/scenarios" "$G/www/modules/voicemail/scenarios" "$G/logs"
cp "$W/printed" "$G/checks.sh"
printf '<module><rawname>core</rawname><menuitems><extensions>Extensions</extensions><did>Inbound Routes</did></menuitems></module>\n' > "$G/www/admin/modules/core/module.xml"
printf '<module><rawname>sipsettings</rawname><menuitems><sipsettings>SIP Settings</sipsettings><pjsipsettings>PJSIP Settings</pjsipsettings></menuitems></module>\n' > "$G/www/admin/modules/sipsettings/module.xml"
printf '<module><rawname>fax</rawname><menuitems><fax>Fax</fax></menuitems></module>\n' > "$G/www/admin/modules/fax/module.xml"
touch "$G/www/modules/calendar/scenarios/soap.php" "$G/www/modules/cdrreport/scenarios/soap.php" "$G/www/modules/voicemail/scenarios/soap.php"
printf 'mysqlrootpwd=db-pw\n' > "$G/tlania.conf"
: > "$G/logs/error.log"
export GLOG=$G/guest-calls.log NFT_STATE=$G/nft-table

# curl: responde por URL; -o FILE, -w FORMAT (%{http_code} %{time_total}), -K FILE (configuración de autenticación)
cat > "$G/bin/curl" <<'EOF'
#!/bin/bash
out=/dev/stdout fmt='' url='' prev='' auth=0 data=0 req=''
for a; do
    case $prev in -o) out=$a ;; -w) fmt=$a ;; -K) auth=1 ;; --data-binary) req=${a#@} ;; esac
    case $a in http*://*) url=$a ;; --data*|-d) data=1 ;; esac
    prev=$a
done
op=''; [ -z "$req" ] || ! grep -q listVoicemail "$req" || op=' op=listVoicemail'
echo "curl $url auth=$auth$op" >> "$GLOG"
code=200 t=0.2
case $url in
    *github.com*|*example.invalid*)
        [ "${FAKE_ONLINE:-0}" = 1 ] && exit 0
        exit 28 ;;
    *'menu=dashboard&applet=News'*)
        t=${FAKE_NEWS_TIME:-3.1}
        body='{"status":"error","message":"Could not get web server information"}' ;;
    *'menu=sec_geoip_map&rawmode=yes&homecountry=1'*) body='{"homecountry":"MX"}' ;;
    *'menu=sec_geoip_map'*) body="<html><script src=\"modules/sec_geoip_map/themes/default/js/map.js\"></script>${FAKE_MAP_EXTRA:-}</html>" ;;
    # Asterisk 21+ (no chan_sip): display=sipsettings is a notice, the field is on pjsipsettings
    *'display=sipsettings'*|*'display=pjsipsettings'*)
        if [[ $url == *display=sipsettings* && ${FAKE_CHAN_SIP:-0} != 1 ]]; then
            body="<article class='message is-warning'>chan_sip is not available on this Asterisk <a href='config.php?display=pjsipsettings'>PJSIP</a></article>"
        elif [[ $url == *display=pjsipsettings* && ${FAKE_PJ_NOFIELD:-0} = 1 ]]; then body='<form>no NAT section</form>'
        else
            body="<input type=\"text\" class=\"input\" id=\"externip_val\" name=\"externip_val\" value=\"${FAKE_PJ_VAL:-$DOCIP}\">"
            if [ "${FAKE_DETECT_ON:-0}" = 1 ]; then body="$body<input type=\"button\" id=\"nat-auto-configure\" value=\"Auto\"/>"
            else body="$body<input type=\"button\" id=\"nat-auto-configure\" value=\"Auto\" disabled title=\"Set NAT_IP_DETECTION_URL\"/>"; fi
        fi
        [ -z "${FAKE_SIP_WRITE:-}" ] || echo changed > "$FAKE_SIP_WRITE" ;;
    *'soap.php?wsdl')
        body="<definitions targetNamespace=\"${FAKE_NS:-urn:tlania:webservices}\"></definitions>" ;;
    # listVoicemail (document/literal): the admin's ACL extension (in the fake acl.db) is needed
    *voicemail/scenarios/soap.php)
        if [ -n "$op" ] && [ "$auth" = 1 ]; then
            if [ "${FAKE_VM_FAULT:-0}" = 1 ] || ! grep -q '^admin-ext=[0-9]' "$GUITEST_ACLDB"; then
                body='<SOAP-ENV:Fault><faultcode>EXTENSION</faultcode><faultstring>Extension lookup failed</faultstring></SOAP-ENV:Fault>'; code=500
            else body='<SOAP-ENV:Envelope><SOAP-ENV:Body><ns1:listVoicemail_Response><ns1:totalVoicemail>0</ns1:totalVoicemail></ns1:listVoicemail_Response></SOAP-ENV:Body></SOAP-ENV:Envelope>'; fi
        elif [ "$auth" = 1 ]; then body="<SOAP-ENV:Fault><faultstring>Procedure 'guitestNoSuchOp' not present</faultstring></SOAP-ENV:Fault>"; code=500
        elif [ "${FAKE_SOAP_OPEN:-0}" = 1 ]; then body='<ok/>'
        else body='<SOAP-ENV:Fault><faultcode>UNAUTHORIZED</faultcode></SOAP-ENV:Fault>'; fi ;;
    *soap.php)
        if [ "$auth" = 1 ]; then body="<SOAP-ENV:Fault><faultstring>Procedure 'guitestNoSuchOp' not present</faultstring></SOAP-ENV:Fault>"; code=500
        elif [ "${FAKE_SOAP_OPEN:-0}" = 1 ]; then body='<ok/>'
        else body='<SOAP-ENV:Fault><faultcode>UNAUTHORIZED</faultcode></SOAP-ENV:Fault>'; fi ;;
    */index.php) body='<a href="?logout=yes">logout</a>' ;;
    *) body='<html><a href="?logout=yes">ok</a></html>' ;;
esac
case $url in *"${FAKE_BROKEN:-no-such-url}"*) body="$body<b>Fatal error</b>: boom"; echo 'PHP Fatal error: boom' >> "$FAKE_LOGFILE" ;; esac
printf '%s' "$body" > "$out"
[ -z "$fmt" ] || { f=${fmt//%\{http_code\}/$code}; f=${f//%\{time_total\}/$t}; printf '%s' "$f"; }
exit 0
EOF
cat > "$G/bin/nft" <<'EOF'
#!/bin/bash
echo "nft $*" >> "$GLOG"
case "$*" in
    "add table inet guitest_offline") touch "$NFT_STATE" ;;
    "delete table inet guitest_offline") [ -e "$NFT_STATE" ] || exit 1; rm -f "$NFT_STATE" ;;
    "list table inet guitest_offline") [ -e "$NFT_STATE" ] ;;
esac
EOF
cat > "$G/bin/sqlite3" <<'EOF'
#!/bin/bash
echo "sqlite3 $*" >> "$GLOG"
# acl.db (GUITEST_ACLDB): one "admin-ext=EXT" line holds the admin's ACL extension
case "$*" in
    *"SELECT"*acl_user*) sed -n 's/^admin-ext=//p' "$1"; exit 0 ;;
    *"UPDATE acl_user SET extension='"*) a=$*; e=${a#*extension=\'}; e=${e%%\'*}; printf 'acl-db\nadmin-ext=%s\n' "$e" > "$1"; exit 0 ;;
esac
printf 'dashboard|||Dashboard|module\nsysinfo|dashboard||System Info|module\n'
EOF
cat > "$G/bin/mariadb" <<'EOF'
#!/bin/bash
echo "mariadb $* pw=${MYSQL_PWD:-}" >> "$GLOG"
case "$*" in
    *"FROM modules"*) printf 'core\nsipsettings\n' ;;
    *externip_val*) printf '%s\n' "$DOCIP" ;;
    *sipsettings*) if [ -n "${FAKE_SIP_WRITE:-}" ] && [ -e "$FAKE_SIP_WRITE" ]; then echo "externip_val|$DOCIP2"; else echo "externip_val|$DOCIP"; fi ;;
esac
EOF
# systemctl is-system-running --wait: un trabajo de arranque que aún escribe su línea de registro (FAKE_BOOT_LOG=1)
cat > "$G/bin/systemctl" <<'EOF'
#!/bin/bash
echo "systemctl $*" >> "$GLOG"
[ "${FAKE_BOOT_LOG:-0}" = 1 ] && echo '[PHP-WARNING] (accountcodepreserve/functions.inc.php:76) - foreach() argument must be of type array|object, null given' >> "$FAKE_LOGFILE"
echo "${FAKE_SYSTEM_STATE:-running}"
[ "${FAKE_SYSTEM_STATE:-running}" = running ]
EOF
chmod +x "$G"/bin/*
export FAKE_LOGFILE=$G/logs/error.log
export GUITEST_ACLDB=$G/acl.db
guest() { # [ENV=VALUE ...]: ejecuta el programa del invitado como lo hace el lado del laboratorio (contraseña por stdin)
    : > "$GLOG"; rm -f "$NFT_STATE" "$G/sipwrite"
    [ -n "${KEEP_ACL:-}" ] || printf 'acl-db\nadmin-ext=\n' > "$GUITEST_ACLDB"
    printf 'ADMIN-PW-GUITEST\n' | env PATH="$G/bin:$PATH" GUITEST_WEBROOT="$G/www" GUITEST_TLANIA_CONF="$G/tlania.conf" \
        GUITEST_LOGS="$G/logs/error.log" GUITEST_SETTLE=0 "$@" bash "$G/checks.sh" > "$G/out" 2>&1
}
gl() { grep -E "^$1: " "$G/out"; }

if [ -s "$G/checks.sh" ]; then
    bash -n "$G/checks.sh" && ok "guest program: valid bash" || bad "guest program: valid bash"
    guest CHECKS='modules news sipsettings geoip soap'; rc=$?
    [ "$rc" = 0 ] && [ "$(grep -cE '^(modules|news|sipsettings|geoip|soap): PASS' "$G/out")" = 5 ] &&
        ok "guest green fixture: 5 PASS lines, exit 0" || bad "guest green fixture (rc $rc: $(cat "$G/out"))"
    gl modules | grep -q 'RESUMEN: PASS=6 FAIL=0' && ok "modules: 2 framework pages + 4 PBX pages of the enabled modules" || bad "modules count ($(gl modules))"
    grep -q 'display=fax' "$GLOG" && bad "a disabled module's page is not crawled" || ok "a disabled module's page is not crawled"
    grep -q 'pw=db-pw' "$GLOG" && ok "database password read on the guest (tlania.conf)" || bad "database password read on the guest"
    grep -q 'ADMIN-PW-GUITEST' "$GLOG" && bad "admin password never on a command line" || ok "admin password never on a command line"
    [ ! -e "$NFT_STATE" ] && grep -q 'nft add table inet guitest_offline' "$GLOG" && ok "offline table added for news/geoip and removed at the end" || bad "offline table lifecycle ($(grep nft "$GLOG"))"
    gl soap | grep -q 'RESUMEN: PASS=11 FAIL=0' && ok "soap: wsdl, unauthenticated refusal, authenticated fault per endpoint (3 x 3), listVoicemail and acl.db restored" || bad "soap count ($(gl soap))"
    grep -q 'soap.php auth=1' "$GLOG" && ok "soap: authenticated call made through a curl config file" || bad "soap: authenticated call"
    # sonda de actualización: una operación real de solo lectura (listVoicemail) responde sin fallo
    grep -q 'voicemail/scenarios/soap.php auth=1 op=listVoicemail' "$GLOG" && grep -q '^PASS: soap modules/voicemail/scenarios/soap.php listVoicemail' "$G/out" &&
        ok "soap: authenticated listVoicemail answers without a fault (totalVoicemail)" || bad "soap listVoicemail ($(grep -i listvoicemail "$G/out" "$GLOG"))"
    [ "$(cat "$GUITEST_ACLDB")" = "$(printf 'acl-db\nadmin-ext=')" ] && grep -q "UPDATE acl_user SET extension='7999' WHERE name='admin'" "$GLOG" &&
        ok "soap: admin without an extension gets GUITEST 7999 for the call, acl.db restored byte for byte" || bad "soap acl.db restore ($(cat "$GUITEST_ACLDB"))"
    guest CHECKS=soap FAKE_VM_FAULT=1; rc=$?
    [ "$rc" = 1 ] && gl soap | grep -q '^soap: FAIL' && grep -q '^FAIL: soap modules/voicemail/scenarios/soap.php listVoicemail' "$G/out" &&
        ok "soap: a SOAP fault from listVoicemail is red" || bad "soap listVoicemail fault ($(gl soap))"
    printf 'acl-db\nadmin-ext=7001\n' > "$GUITEST_ACLDB"
    KEEP_ACL=1 guest CHECKS=soap; rc=$?
    [ "$rc" = 0 ] && ! grep -q 'UPDATE acl_user' "$GLOG" && grep -q 'admin-ext=7001' "$GUITEST_ACLDB" && grep -q 'listVoicemail.*extension 7001' "$G/out" &&
        ok "soap: an admin with an extension is used as is (acl.db never written)" || bad "soap admin ext ($(grep -i -e listvoicemail -e acl "$G/out" "$GLOG"))"
    rm "$G/www/modules/voicemail/scenarios/soap.php"
    guest CHECKS=soap; rc=$?
    [ "$rc" = 1 ] && grep -q '^FAIL: soap listVoicemail: no modules/voicemail/scenarios/soap.php' "$G/out" &&
        ok "soap: no voicemail endpoint: listVoicemail red" || bad "soap no voicemail ($(gl soap))"
    touch "$G/www/modules/voicemail/scenarios/soap.php"

    guest CHECKS=modules FAKE_BROKEN='display=did'; rc=$?
    [ "$rc" = 1 ] && gl modules | grep -q '^modules: FAIL' && grep -q 'did' "$G/out" && ok "modules: a page with a PHP fatal turns modules red, naming it" || bad "modules red ($(gl modules))"
    guest CHECKS=news FAKE_NEWS_TIME=12.4; rc=$?
    [ "$rc" = 1 ] && gl news | grep -q '^news: FAIL' && ok "news: an applet slower than the limit is red (hang)" || bad "news slow ($(gl news))"
    guest CHECKS=news FAKE_ONLINE=1; rc=$?
    [ "$rc" = 1 ] && gl news | grep -q 'not blocked' && ok "news: a reachable control host is red (network not blocked)" || bad "news online ($(gl news))"
    [ ! -e "$NFT_STATE" ] && ok "offline table removed after a red check" || bad "offline table removed after a red check"
    guest CHECKS=sipsettings; rc=$?
    [ "$rc" = 0 ] && gl sipsettings | grep -q '^sipsettings: PASS' && grep -q 'display=pjsipsettings' "$GLOG" &&
        ok "sipsettings: without chan_sip the external IP field is checked on display=pjsipsettings" || bad "sipsettings pjsip ($(gl sipsettings))"
    guest CHECKS=sipsettings FAKE_CHAN_SIP=1; rc=$?
    [ "$rc" = 0 ] && gl sipsettings | grep -q '^sipsettings: PASS' && ok "sipsettings: with chan_sip both pages show the field and pass" || bad "sipsettings chan_sip ($(gl sipsettings))"
    guest CHECKS=sipsettings FAKE_PJ_NOFIELD=1; rc=$?
    [ "$rc" = 1 ] && gl sipsettings | grep -q 'no external IP field on display=pjsipsettings' && ok "sipsettings: no field on pjsipsettings is red" || bad "sipsettings no field ($(gl sipsettings))"
    guest CHECKS=sipsettings FAKE_PJ_VAL="$DOCIP2"; rc=$?
    [ "$rc" = 1 ] && gl sipsettings | grep -q 'pjsipsettings external IP field differs' && ok "sipsettings: a field value other than the stored one is red" || bad "sipsettings value ($(gl sipsettings))"
    guest CHECKS=modules GUITEST_SETTLE=5 FAKE_BOOT_LOG=1; rc=$?
    [ "$rc" = 0 ] && gl modules | grep -q 'RESUMEN: PASS=6 FAIL=0' && [ "$(grep -m1 -E '^(systemctl|curl) ' "$GLOG" | cut -d' ' -f1)" = systemctl ] &&
        ok "boot settle: waits for systemd before the first page; a boot job's log line is not blamed on a page" || bad "boot settle (rc $rc: $(head -n3 "$GLOG"); $(gl modules))"
    guest CHECKS=news GUITEST_SETTLE=5 FAKE_SYSTEM_STATE=starting
    grep -q '^NOTE: boot not settled after 5 s (state starting)' "$G/out" && ok "boot settle: an unsettled boot is noted in the guest log" || bad "boot unsettled note ($(head -n2 "$G/out"))"
    guest CHECKS=sipsettings FAKE_DETECT_ON=1; rc=$?
    [ "$rc" = 1 ] && gl sipsettings | grep -q '^sipsettings: FAIL' && ok "sipsettings: an enabled detect button is red" || bad "sipsettings detect ($(gl sipsettings))"
    guest CHECKS=sipsettings FAKE_SIP_WRITE="$G/sipwrite"; rc=$?
    [ "$rc" = 1 ] && gl sipsettings | grep -q 'changed' && ok "sipsettings: settings changed by the page load is red" || bad "sipsettings changed ($(gl sipsettings))"
    guest CHECKS=geoip FAKE_MAP_EXTRA='<script src="https://ipwhois.app/x.js"></script>'; rc=$?
    [ "$rc" = 1 ] && gl geoip | grep -q '^geoip: FAIL' && ok "geoip: an external script in the map page is red" || bad "geoip external ($(gl geoip))"
    guest CHECKS=soap FAKE_NS='http://cloud.issabel.org/webservices'; rc=$?
    [ "$rc" = 1 ] && gl soap | grep -q '^soap: FAIL' && ok "soap: the old namespace is red" || bad "soap ns ($(gl soap))"
    guest CHECKS=soap FAKE_SOAP_OPEN=1; rc=$?
    [ "$rc" = 1 ] && gl soap | grep -q '^soap: FAIL' && ok "soap: an endpoint that answers without credentials is red" || bad "soap open ($(gl soap))"
    : > "$GLOG"; printf 'wrong\n' | env PATH="$G/bin:$PATH" GUITEST_WEBROOT="$G/www" GUITEST_TLANIA_CONF="$G/nope.conf" \
        GUITEST_LOGS="$G/logs/error.log" CHECKS=modules bash "$G/checks.sh" > "$G/out" 2>&1; rc=$?
    [ "$rc" = 1 ] && gl modules | grep -q '^modules: FAIL' && ok "no /etc/tlania.conf: modules red, not skipped" || bad "no tlania.conf ($(cat "$G/out"))"
else
    bad "guest program printed by --print-guest"
fi

# --- higiene ------------------------------------------------------------------------------------
# --- --tests-ref / TLANIA_TESTS_REF: el programa del invitado de esa revisión, registrado ------------
TREF=tlania-0.1.0-alpha.3-rc1
grep -qx 'tests-ref worktree tlania-distro unknown' "$R/deferred-1/summary" &&
    ok "default: the working-tree guest program, recorded as worktree" || bad "default recorded ($(cat "$R/deferred-1/summary"))"
G=$W/distro-git
mkdir -p "$G/lab"
# el script etiquetado: el mismo script, su programa del invitado lleva una línea marcadora
sed 's/^set -uo pipefail$/set -uo pipefail\n# tagged guest program/' "$LAB_TOP/lab/pve-deferred-checks.sh" > "$G/lab/pve-deferred-checks.sh"
( cd "$G" && export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1 GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@example.invalid \
      GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@example.invalid
  git init -q -b main . && git add -A && git commit -qm rc && git tag -a -m rc "$TREF"
  echo '# later' >> lab/pve-deferred-checks.sh && git commit -qam later ) >/dev/null 2>&1
gsha=$(git -C "$G" rev-parse "$TREF^{commit}" 2>/dev/null)
reset
TLANIA_DISTRO_REPO=$G deferred 206 --run-dir "$R" --pass 41 --tests-ref "$TREF"; rc=$?
[ "$rc" = 0 ] && grep -qx '# tagged guest program' "$FAKE_PUSHED" 2>/dev/null &&
    cmp -s "$FAKE_PUSHED" <(git -C "$G" show "$TREF:lab/pve-deferred-checks.sh" | bash -s -- --print-guest) &&
    ok "--tests-ref: the guest program pushed is the one at that revision" || bad "--tests-ref guest program (rc $rc: $(cat "$W/out"))"
[ "$(sed -n 2p "$R/deferred-41/summary" 2>/dev/null)" = "tests-ref $TREF tlania-distro $gsha" ] &&
    ok "--tests-ref: the summary records the revision and its commit" || bad "--tests-ref recorded ($(cat "$R/deferred-41/summary" 2>/dev/null))"
reset
TLANIA_TESTS_REF=$TREF TLANIA_DISTRO_REPO=$G deferred 206 --run-dir "$R" --pass 42; rc=$?
[ "$rc" = 0 ] && grep -qx '# tagged guest program' "$FAKE_PUSHED" 2>/dev/null && ok "TLANIA_TESTS_REF: same as --tests-ref" || bad "TLANIA_TESTS_REF (rc $rc)"
for r in no-such-ref '-x' 'a..b' ''; do
    reset
    TLANIA_DISTRO_REPO=$G deferred 206 --run-dir "$R" --pass 43 --tests-ref "$r"; rc=$?
    [ "$rc" = 2 ] && [ ! -s "$FAKE_LOG" ] && [ ! -e "$R/deferred-43" ] && ok "--tests-ref '$r' refused before any call" || bad "--tests-ref '$r' refused (rc $rc: $(cat "$W/out"))"
done

if grep -nE '([0-9]{1,3}\.){3}[0-9]{1,3}' "$LAB_TOP/lab/pve-deferred-checks.sh" | grep -v '127\.0\.0\.1' >/dev/null; then
    bad "no address literal in the script (loopback aside)"
else ok "no address literal in the script (loopback aside)"; fi
if command -v shellcheck >/dev/null; then
    shellcheck -x -P "$LAB_TOP" -S info "$LAB_TOP/lab/pve-deferred-checks.sh" "$LAB_TOP/lab/tests/pve_deferred_checks_test.sh" &&
        ok "shellcheck clean" || bad "shellcheck clean"
    [ -s "$W/printed" ] && shellcheck -s bash -S info "$W/printed" && ok "shellcheck clean (guest program)" || bad "shellcheck clean (guest program)"
else
    echo "note - shellcheck not installed here; the CI image (tlania/ci-deb13) runs it"
fi

summary
