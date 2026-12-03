#!/usr/bin/env bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# Verificaciones diferidas heredadas sobre una VM de laboratorio instalada: News sin conexión, páginas de módulos,
# sipsettings, mapa GeoIP sin conexión y SOAP.
#
#
#   lab/pve-deferred-checks.sh VMID --run-dir DIR [--checks "modules news sipsettings geoip soap"]
#                              [--snapshot installed] [--no-rollback] [--pass N] [--tests-ref REF]
#   lab/pve-deferred-checks.sh --print-guest     the guest program (below), for review
#
# DIR es el directorio de ejecución de la instalación (lab/iso-answers.sh, luego lab/pve-iso-install.sh
# --snapshot installed): id_ed25519, known_hosts, admin.pw (o media/firstboot.answers). Pasos:
#   1 guard     VMID 200-249 (lab_vmid_ok) y toda verificación de uso, antes de cualquier llamada
#   2 out dir   DIR/deferred-N/ (0700, no debe existir; N por omisión: el primero libre)
#   3 rollback  etiqueta de propietario, reversión a SNAPSHOT, inicio, agente de invitado, IPv4 del invitado (lab/lib/pve.sh;
#               guardada en una variable, nunca impresa). --no-rollback omite la reversión, el inicio y la detención
#               (la VM debe estar en ejecución); VM=<dirección> en el entorno (estilo vm.sh) reemplaza
#               la consulta al agente de invitado
#   4 checks    el programa del invitado (de este script; con --tests-ref REF, por omisión
#               TLANIA_TESTS_REF, de lab/pve-deferred-checks.sh de tlania-distro en REF, la etiqueta
#               rc: TLANIA_DISTRO_REPO o este checkout, resuelto antes de cualquier llamada) va a
#               /root/tlania-guitest-deferred/checks.sh y se ejecuta como
#               root con CHECKS; la contraseña de administrador le llega por stdin, la contraseña de la base de datos
#               se lee en el invitado (/etc/tlania.conf). Nunca se usa PSTN; el programa solo
#               lee la configuración (páginas, las tablas de sipsettings antes/después, llamadas SOAP a
#               una operación que no existe y a listVoicemail); sus cambios son
#               la tabla de nftables inet guitest_offline, presente solo durante news y geoip, y la
#               extensión ACL del administrador durante la llamada a listVoicemail cuando no tenía ninguna (se restaura)
#   5 cleanup   programa eliminado, guitest_offline eliminada (también por el trap de salida), VM detenida
# Verificaciones (lado del invitado), después de que el arranque del invitado se asentó (systemctl is-system-running --wait, como máximo
# GUITEST_SETTLE s, por omisión 300: trabajos de arranque como amportal-reload.service escriben líneas de registro que
# la verificación de páginas de otro modo atribuiría a la página que se carga):
#   modules      cada página de menu.db y cada página config.php?display= de los módulos habilitados de tlaniaPBX:
#                HTTP 200, sin formulario de acceso, sin texto de error de PHP/SQL, sin línea nueva en el registro de errores
#                ("RESUMEN: PASS=n FAIL=m"; tools/release/rc-evidence.sh compara n con 160)
#   news         red bloqueada (una solicitud de control hacia el exterior debe fallar), luego el applet News
#                responde HTTP 200 con estado JSON success|error en 10 s (sin bloqueo)
#   sipsettings  display=sipsettings y display=pjsipsettings cargan limpias; el campo de IP externa
#                está en pjsipsettings (sin chan_sip, Asterisk 21+, sipsettings solo muestra un
#                aviso) y toda página que lo muestra muestra el valor almacenado de su tabla; el botón
#                de detección está deshabilitado (NAT_IP_DETECTION_URL vacío); ambas tablas sin cambios
#   geoip        red bloqueada; la página del mapa y su consulta de homecountry cargan, sin script
#                externo ni referencia a ipwhois
#   soap         según scenarios/soap.php: ?wsdl tiene urn:tlania:webservices y ningún nombre de la plataforma anterior, una
#                llamada sin autenticar se rechaza, una llamada autenticada de una operación desconocida
#                recibe un fault de SOAP; luego una operación real de solo lectura, voicemail listVoicemail
#                (startdate/enddate, autenticada como admin), responde listVoicemail_Response con
#                totalVoicemail y sin fault. Necesita una extensión ACL: un administrador sin ella recibe
#                GUITEST_SOAP_EXT (por omisión 7999) en acl.db solo para esa llamada, y acl.db se devuelve
#                byte por byte justo después (y desde el trap de salida) ("RESUMEN: PASS=n FAIL=m")
# DIR/deferred-N/summary: "vmid N snapshot S checks ...", "tests-ref REF tlania-distro SHA" (REF
# "worktree" sin --tests-ref: SHA es el HEAD del checkout, "+modified" cuando este script difiere
# de él, "unknown" fuera de git), una línea "NAME: PASS|FAIL (detail)" por
# verificación (una verificación sin línea de resultado es FAIL), "DEFERRED: PASS (n/n)" o "DEFERRED: FAIL (...)";
# DIR/deferred-N/guest.log: la salida completa del invitado. Sale con 0 ante PASS, 1 ante FAIL (una verificación en rojo o un
# paso de laboratorio fallido), 2 ante un error de uso.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)

print_guest() {
    cat <<'GUEST'
#!/bin/bash
# Deferred Phase 3 checks of lab/pve-deferred-checks.sh (T19.2). Runs as root on the guest:
#   CHECKS="modules news sipsettings geoip soap" checks.sh     (admin password: line 1 of stdin)
# One "NAME: PASS|FAIL (detail)" line per check, after its "PASS:"/"FAIL:" detail lines. Reads
# the configuration only; the nftables table inet guitest_offline (new outgoing connections
# dropped, loopback and established connections kept) exists only during news and geoip and is
# removed on exit. Exit 0 when every check passed.
set -uo pipefail
BASE=${GUITEST_BASE:-https://127.0.0.1}
WEBROOT=${GUITEST_WEBROOT:-/var/www/html}
MENUDB=${GUITEST_MENUDB:-/var/www/db/menu.db}
CONF=${GUITEST_TLANIA_CONF:-/etc/tlania.conf}
LIMIT=${GUITEST_LIMIT:-10}
SETTLE=${GUITEST_SETTLE:-300}
[[ $SETTLE =~ ^[0-9]{1,4}$ ]] || SETTLE=300
CONTROL_URL=${GUITEST_CONTROL_URL:-https://github.com/}
read -ra LOGS <<< "${GUITEST_LOGS:-/var/log/tlania-php/error.log /var/log/apache2/error.log /var/log/asterisk/tlaniapbx.log}"
CHECKS=${CHECKS:-modules news sipsettings geoip soap}
ACLDB=${GUITEST_ACLDB:-/var/www/db/acl.db}
SOAP_EXT=${GUITEST_SOAP_EXT:-7999}
[[ $SOAP_EXT =~ ^[0-9]{3,6}$ ]] || SOAP_EXT=7999
ADMIN_PW=''
IFS= read -r ADMIN_PW || true
W=$(mktemp -d)
JAR=$W/jar
failed=0

offline_on() {
    nft add table inet guitest_offline &&
        nft add chain inet guitest_offline out '{ type filter hook output priority -10 ; policy accept ; }' &&
        nft add rule inet guitest_offline out oifname lo accept &&
        nft add rule inet guitest_offline out ct state established,related accept &&
        nft add rule inet guitest_offline out counter drop
}
offline_off() {
    if nft list table inet guitest_offline >/dev/null 2>&1; then nft delete table inet guitest_offline; fi
}
# acl_restore: acl.db back to the copy taken before the admin got GUITEST_SOAP_EXT (same inode,
# owner and mode: the bytes are written over it); 1 when the bytes still differ
acl_restore() {
    [ -e "$W/acl.db.orig" ] || return 0
    cat "$W/acl.db.orig" > "$ACLDB" && cmp -s "$W/acl.db.orig" "$ACLDB" && rm -f "$W/acl.db.orig"
}
trap 'acl_restore; offline_off; rm -rf "$W"' EXIT

verdict() { echo "$1: $2 ($3)"; [ "$2" = PASS ] || failed=1; }
# get URL OUT [curl args]: "HTTP-CODE SECONDS" (000 when the request failed)
get() {
    local u=$1 o=$2
    shift 2
    curl -sk -b "$JAR" -c "$JAR" -o "$o" -w '%{http_code} %{time_total}' --max-time 30 "$@" "$u" || true
}
within() { awk -v t="$1" -v l="$LIMIT" 'BEGIN { exit !(t + 0 <= l + 0) }'; }
login() {
    rm -f "$JAR"
    get "$BASE/" /dev/null >/dev/null
    printf '%s' "$ADMIN_PW" | curl -sk -c "$JAR" -b "$JAR" -o /dev/null --max-time 30 --data-urlencode input_user=admin \
        --data-urlencode 'input_pass@-' --data-urlencode submit_login= "$BASE/index.php" || true
    get "$BASE/index.php" "$W/home.html" >/dev/null
    grep -q logout=yes "$W/home.html" 2>/dev/null
}
dbpw() { sed -n 's/^mysqlrootpwd=//p' "$CONF" 2>/dev/null | head -n1; }
sql() { MYSQL_PWD=$1 mariadb -N -B -u root asterisk -e "$2"; }
logpat='PHP (Fatal|Parse|Warning|Notice|Deprecated)|\[(PHP-[A-Z]+|ERROR|FATAL|CRITICAL)\]|Uncaught|SQLSTATE'
count_logs() { local f; for f in "${LOGS[@]}"; do if [ -f "$f" ]; then wc -l < "$f"; else echo 0; fi; done | paste -sd' '; }
new_log_lines() {
    local i=0 f n before
    read -ra before <<< "$1"
    for f in "${LOGS[@]}"; do
        n=${before[$i]:-0}
        i=$((i + 1))
        [ -f "$f" ] || continue
        tail -n "+$((n + 1))" "$f" | grep -aE "$logpat" | sed "s|^|$(basename "$f"): |"
    done
}
body_errors() {
    grep -aoE "(Fatal error|Parse error|Warning|Notice|Deprecated)</b>:[^<]{0,160}|Uncaught [A-Za-z]+[^<]{0,120}|SQLSTATE\[[^<]{0,120}" "$1" | head -3
}
# page URL LABEL: one PASS:/FAIL: line; 0 when the page is clean
page() {
    local before r code p=() e
    before=$(count_logs)
    r=$(get "$1" "$W/page.html")
    code=${r%% *}
    [ "$code" = 200 ] || p+=("HTTP $code")
    if grep -q 'name="input_user"' "$W/page.html" 2>/dev/null; then p+=("login form shown"); fi
    e=$(body_errors "$W/page.html")
    [ -z "$e" ] || p+=("page: $(tr '\n' ' ' <<<"$e")")
    e=$(new_log_lines "$before" | head -4)
    [ -z "$e" ] || p+=("log: $(cut -c1-220 <<<"$e" | tr '\n' ' ')")
    if [ ${#p[@]} -eq 0 ]; then echo "PASS: page $2"; return 0; fi
    echo "FAIL: page $2 - ${p[*]}"
    return 1
}
blocked() { ! curl -s -o /dev/null --max-time 5 "$CONTROL_URL"; }
menuitems() {
    python3 -I -c 'import sys, xml.etree.ElementTree as E
m = E.parse(sys.argv[1]).getroot().find("menuitems")
print("\n".join(c.tag for c in (m if m is not None else [])))' "$1" 2>/dev/null
}

c_modules() {
    local pw pass=0 fail=0 id name mods m item
    pw=$(dbpw)
    [ -n "$pw" ] || { verdict modules FAIL "no mysqlrootpwd in $CONF"; return; }
    login || { verdict modules FAIL "admin login failed"; return; }
    while IFS='|' read -r id _ _ name _; do
        [ -n "$id" ] || continue
        if page "$BASE/index.php?menu=$id" "menu=$id ($name)"; then pass=$((pass + 1)); else fail=$((fail + 1)); fi
    done < <(sqlite3 -separator '|' "$MENUDB" "SELECT id, IdParent, Link, Name, Type FROM menu ORDER BY IdParent, id")
    mods=$(sql "$pw" "SELECT modulename FROM modules WHERE enabled=1 ORDER BY modulename") ||
        { verdict modules FAIL "enabled tlaniaPBX modules not readable"; return; }
    for m in $mods; do
        if ! [[ $m =~ ^[A-Za-z0-9_-]+$ ]] || [ ! -f "$WEBROOT/admin/modules/$m/module.xml" ]; then continue; fi
        for item in $(menuitems "$WEBROOT/admin/modules/$m/module.xml"); do
            [[ $item =~ ^[A-Za-z0-9_-]+$ ]] || continue
            if page "$BASE/admin/config.php?display=$item" "display=$item ($m)"; then pass=$((pass + 1)); else fail=$((fail + 1)); fi
        done
    done
    if [ "$fail" = 0 ] && [ "$pass" -gt 0 ]; then verdict modules PASS "RESUMEN: PASS=$pass FAIL=$fail"
    else verdict modules FAIL "RESUMEN: PASS=$pass FAIL=$fail"; fi
}

c_news() {
    local r code t st
    login || { verdict news FAIL "admin login failed"; return; }
    offline_on || { offline_off; verdict news FAIL "nftables table inet guitest_offline not added"; return; }
    if ! blocked; then offline_off; verdict news FAIL "network not blocked: the control request answered"; return; fi
    r=$(get "$BASE/index.php?menu=dashboard&applet=News&action=getContent&rawmode=yes" "$W/news.json")
    offline_off
    code=${r%% *} t=${r#* }
    st=$(python3 -I -c 'import json, sys
d = json.load(open(sys.argv[1]))
print(d.get("status", "") + "|" + str(d.get("message", "")))' "$W/news.json" 2>/dev/null) || st='|'
    if [ "$code" != 200 ]; then verdict news FAIL "applet HTTP $code in $t s"
    elif ! within "$t"; then verdict news FAIL "applet took $t s, limit $LIMIT s (hang)"
    elif [ -n "$(body_errors "$W/news.json")" ]; then verdict news FAIL "PHP error in the applet answer"
    elif [[ ${st%%|*} != success && ${st%%|*} != error ]] || grep -qi unimplemented <<<"$st"; then
        verdict news FAIL "applet answer is not News JSON (${st:0:120})"
    else verdict news PASS "network blocked (control failed); applet HTTP 200 status ${st%%|*} in $t s"; fi
}

# Both pages of the sipsettings module. Without chan_sip (Asterisk 21+) display=sipsettings only
# shows a notice pointing to PJSIP Settings, so the external IP field is required on
# display=pjsipsettings; a page that shows the field must show its own table's stored value.
c_sipsettings() {
    local pw before after d val stored bad='' pj=0
    pw=$(dbpw)
    [ -n "$pw" ] || { verdict sipsettings FAIL "no mysqlrootpwd in $CONF"; return; }
    login || { verdict sipsettings FAIL "admin login failed"; return; }
    before=$(sql "$pw" "SELECT keyword, data FROM sipsettings ORDER BY keyword; SELECT keyword, data FROM pjsipsettings ORDER BY keyword" 2>&1 | sha256sum)
    for d in sipsettings pjsipsettings; do
        if ! page "$BASE/admin/config.php?display=$d" "display=$d"; then bad="${bad}$d page not clean; "; continue; fi
        grep -aq 'name="externip_val"' "$W/page.html" || continue
        [ "$d" = sipsettings ] || pj=1
        val=$(grep -aoE 'name="externip_val" value="[^"]*"' "$W/page.html" | head -n1 | sed 's/.*value="//; s/"$//')
        stored=$(sql "$pw" "SELECT data FROM $d WHERE keyword='externip_val'" 2>/dev/null)
        if [ -n "$val$stored" ] && ! grep -qxF -- "$val" <<<"$stored"; then bad="${bad}$d external IP field differs from the stored value; "; fi
        if ! grep -aqE 'id="nat-auto-configure"[^>]* disabled' "$W/page.html"; then
            bad="${bad}$d detect button enabled (NAT_IP_DETECTION_URL is empty on a fresh install); "
        fi
    done
    after=$(sql "$pw" "SELECT keyword, data FROM sipsettings ORDER BY keyword; SELECT keyword, data FROM pjsipsettings ORDER BY keyword" 2>&1 | sha256sum)
    [ "$pj" = 1 ] || [[ $bad == *"pjsipsettings page not clean"* ]] || bad="${bad}no external IP field on display=pjsipsettings; "
    [ "$before" = "$after" ] || bad="${bad}sipsettings/pjsipsettings changed by the page loads; "
    if [ -n "$bad" ]; then verdict sipsettings FAIL "${bad%; }"
    else verdict sipsettings PASS "HTTP 200; external IP field present (pjsipsettings); detect button disabled; settings unchanged"; fi
}

c_geoip() {
    local r code t bad=''
    login || { verdict geoip FAIL "admin login failed"; return; }
    offline_on || { offline_off; verdict geoip FAIL "nftables table inet guitest_offline not added"; return; }
    if ! blocked; then offline_off; verdict geoip FAIL "network not blocked: the control request answered"; return; fi
    page "$BASE/index.php?menu=sec_geoip_map" "menu=sec_geoip_map" || bad="map page not clean; "
    cp "$W/page.html" "$W/map.html" 2>/dev/null || true
    r=$(get "$BASE/index.php?menu=sec_geoip_map&rawmode=yes&homecountry=1" "$W/home.json")
    offline_off
    code=${r%% *} t=${r#* }
    [ "$code" = 200 ] || bad="${bad}homecountry HTTP $code; "
    within "$t" || bad="${bad}homecountry took $t s, limit $LIMIT s; "
    if grep -aiE '<script[^>]+src="(https?:)?//' "$W/map.html" | grep -qviE '//(127\.0\.0\.1|localhost)[:/"]'; then bad="${bad}external script in the map page; "; fi
    if grep -aqi ipwhois "$W/map.html" "$W/home.json"; then bad="${bad}ipwhois reference; "; fi
    if [ -n "$bad" ]; then verdict geoip FAIL "${bad%; }"
    else verdict geoip PASS "network blocked; map HTTP 200, homecountry HTTP 200 in $t s; no external script"; fi
}

# vm_list: voicemail listVoicemail (read-only, document/literal) as admin, inside c_soap (one, auth.cfg)
vm_list() {
    local rel=modules/voicemail/scenarios/soap.php ext r code n=''
    [ -f "$WEBROOT/$rel" ] || { one 1 "listVoicemail: no $rel"; return; }
    ext=$(sqlite3 "$ACLDB" "SELECT IFNULL(extension,'') FROM acl_user WHERE name='admin'" 2>/dev/null)
    if [ -z "$ext" ]; then
        if ! cp -p "$ACLDB" "$W/acl.db.orig" ||
            ! sqlite3 "$ACLDB" "UPDATE acl_user SET extension='$SOAP_EXT' WHERE name='admin'"; then
            one 1 "$rel listVoicemail: admin has no ACL extension and $ACLDB could not give it $SOAP_EXT"
            acl_restore; return
        fi
        ext="$SOAP_EXT (GUITEST, for this call)"
    fi
    printf '<?xml version="1.0"?><SOAP-ENV:Envelope xmlns:SOAP-ENV="http://schemas.xmlsoap.org/soap/envelope/" xmlns:ns1="urn:tlania:webservices"><SOAP-ENV:Body><ns1:listVoicemail><ns1:startdate>2000-01-01</ns1:startdate><ns1:enddate>2037-12-31</ns1:enddate></ns1:listVoicemail></SOAP-ENV:Body></SOAP-ENV:Envelope>' > "$W/list.xml"
    r=$(get "$BASE/$rel" "$W/list-out.xml" -K "$W/auth.cfg" -H 'Content-Type: text/xml; charset=utf-8' --data-binary "@$W/list.xml")
    code=${r%% *}
    if [ -e "$W/acl.db.orig" ]; then acl_restore; one $? "$rel listVoicemail: $ACLDB restored byte for byte"; fi
    n=$(grep -aoE 'totalVoicemail>[0-9]+<' "$W/list-out.xml" | grep -oE '[0-9]+' | head -n1)
    [ "$code" = 200 ] && grep -aq 'listVoicemail_Response' "$W/list-out.xml" && [ -n "$n" ] &&
        ! grep -aqE 'Fault|UNAUTHORIZED' "$W/list-out.xml" && [ -z "$(body_errors "$W/list-out.xml")" ]
    one $? "$rel listVoicemail (authenticated, read-only, admin extension $ext) answers without a fault (HTTP $code, totalVoicemail ${n:-none})"
}

c_soap() {
    local pass=0 fail=0 f url rel r code q
    printf '<?xml version="1.0"?><SOAP-ENV:Envelope xmlns:SOAP-ENV="http://schemas.xmlsoap.org/soap/envelope/"><SOAP-ENV:Body><guitestNoSuchOp/></SOAP-ENV:Body></SOAP-ENV:Envelope>' > "$W/call.xml"
    q=${ADMIN_PW//\\/\\\\}
    q=${q//\"/\\\"}
    (umask 077 && printf 'user = "admin:%s"\n' "$q" > "$W/auth.cfg")
    one() { if [ "$1" = 0 ]; then echo "PASS: soap $2"; pass=$((pass + 1)); else echo "FAIL: soap $2"; fail=$((fail + 1)); fi; }
    while IFS= read -r f; do
        rel=${f#"$WEBROOT"/}
        url=$BASE/$rel
        r=$(get "$url?wsdl" "$W/wsdl.xml")
        code=${r%% *}
        [ "$code" = 200 ] && grep -aq 'urn:tlania:webservices' "$W/wsdl.xml" && ! grep -aqi issabel "$W/wsdl.xml"
        one $? "$rel wsdl (HTTP $code, urn:tlania:webservices, no issabel)"
        r=$(get "$url" "$W/anon.xml" -H 'Content-Type: text/xml; charset=utf-8' --data-binary "@$W/call.xml")
        grep -aq UNAUTHORIZED "$W/anon.xml"
        one $? "$rel unauthenticated call refused (HTTP ${r%% *})"
        r=$(get "$url" "$W/auth.xml" -K "$W/auth.cfg" -H 'Content-Type: text/xml; charset=utf-8' --data-binary "@$W/call.xml")
        code=${r%% *}
        { [ "$code" = 200 ] || [ "$code" = 500 ]; } && grep -aq Fault "$W/auth.xml" && ! grep -aq UNAUTHORIZED "$W/auth.xml" &&
            [ -z "$(body_errors "$W/auth.xml")" ]
        one $? "$rel authenticated unknown operation gets a SOAP fault (HTTP $code)"
    done < <(find "$WEBROOT/modules" -path '*/scenarios/soap.php' -type f 2>/dev/null | sort)
    vm_list
    rm -f "$W/auth.cfg"
    if [ $((pass + fail)) = 0 ]; then verdict soap FAIL "no scenarios/soap.php under $WEBROOT/modules"
    elif [ "$fail" = 0 ]; then verdict soap PASS "RESUMEN: PASS=$pass FAIL=$fail"
    else verdict soap FAIL "RESUMEN: PASS=$pass FAIL=$fail"; fi
}

# Boot settle: right after the rollback the boot jobs are still running (amportal-reload.service
# runs "module_admin reload", whose log lines would be blamed on the page being loaded). Wait up
# to SETTLE seconds for systemd to finish starting (state running or degraded); 0 skips.
if [ "$SETTLE" != 0 ]; then
    st=$(timeout "$SETTLE" systemctl is-system-running --wait 2>/dev/null) || true
    case $st in running|degraded) ;; *) echo "NOTE: boot not settled after $SETTLE s (state ${st:-unknown})" ;; esac
fi
for c in $CHECKS; do
    case $c in
        modules) c_modules ;; news) c_news ;; sipsettings) c_sipsettings ;; geoip) c_geoip ;; soap) c_soap ;;
        *) verdict "$c" FAIL "unknown check" ;;
    esac
done
exit "$failed"
GUEST
}

usage() { awk 'NR == 1 { next } !/^#/ { exit } { sub(/^# ?/, ""); print }' "$0"; }
die() { printf 'pve-deferred-checks: %s\n' "$*" >&2; exit 2; }
log() { printf '[%s] %s\n' "$(date +%T)" "$*" >&2; }

[ $# -ge 1 ] || { usage >&2; exit 2; }
case $1 in
    -h|--help) usage; exit 0 ;;
    --print-guest) print_guest; exit 0 ;;
esac
vmid=$1; shift
# shellcheck source=lab/lib/pve.sh
. "$here/lib/pve.sh"
lab_vmid_ok "$vmid" || exit 2
ALL="modules news sipsettings geoip soap"
run="" pass="" checks=$ALL snap=installed rollback=1
tests_ref=${TLANIA_TESTS_REF:-} tests_ref_set=${TLANIA_TESTS_REF:+1}
while [ $# -gt 0 ]; do
    case $1 in
        --no-rollback) rollback=0; shift; continue ;;
    esac
    [ $# -ge 2 ] || die "$1 needs a value"
    case $1 in
        --run-dir) run=$2 ;;
        --checks) checks=$2 ;;
        --snapshot) snap=$2 ;;
        --pass) pass=$2 ;;
        --tests-ref) tests_ref=$2; tests_ref_set=1 ;;
        *) die "unknown option: $1" ;;
    esac
    shift 2
done
for w in $checks; do case " $ALL " in *" $w "*) ;; *) die "--checks: unknown check '$w'" ;; esac; done
[ -n "${checks// /}" ] || die "--checks: give at least one check"
read -ra cw <<< "$checks"
checks="${cw[*]}"
[[ $snap =~ ^[A-Za-z][A-Za-z0-9_-]{0,39}$ ]] || die "--snapshot: bad name '$snap'"
# el programa del invitado y su fuente registrada, asentados antes de cualquier llamada
distro_repo=${TLANIA_DISTRO_REPO:-$(dirname "$here")}
if [ -n "$tests_ref_set" ]; then
    lab_ref_ok "$tests_ref" || die "--tests-ref: bad revision"
    src_sha=$(git -C "$distro_repo" rev-parse -q --verify "$tests_ref^{commit}" 2>/dev/null) ||
        die "--tests-ref: tlania-distro has no revision '$tests_ref'"
    # el heredoc de print_guest en el script de esa revisión (se lee, nunca se ejecuta)
    guest_prog=$(git -C "$distro_repo" show "$src_sha:lab/pve-deferred-checks.sh" 2>/dev/null |
        awk '$0 == "GUEST" { exit } go { print } $0 == "    cat <<'"'GUEST'"'" { go = 1 }') || guest_prog=''
    [ -n "$guest_prog" ] || die "--tests-ref: no guest program in lab/pve-deferred-checks.sh at '$tests_ref'"
    src_line="tests-ref $tests_ref tlania-distro $src_sha"
else
    guest_prog=$(print_guest)
    src_sha=$(git -C "$distro_repo" rev-parse -q --verify 'HEAD^{commit}' 2>/dev/null) || src_sha=unknown
    if [ "$src_sha" != unknown ] && ! git -C "$distro_repo" show "HEAD:lab/pve-deferred-checks.sh" 2>/dev/null |
        cmp -s - "$here/pve-deferred-checks.sh"; then src_sha=$src_sha+modified; fi
    src_line="tests-ref worktree tlania-distro $src_sha"
fi
{ [ -n "$run" ] && [ -d "$run" ] && [ -r "$run/id_ed25519" ] &&
    { [ -r "$run/admin.pw" ] || [ -r "$run/media/firstboot.answers" ]; }; } ||
    die "--run-dir DIR from lab/iso-answers.sh is required"
run=$(cd "$run" && pwd)
if [ -z "$pass" ]; then
    pass=1
    while [ -e "$run/deferred-$pass" ]; do pass=$((pass + 1)); done
fi
[[ $pass =~ ^[1-9][0-9]{0,2}$ ]] || die "--pass: a number from 1"
D=$run/deferred-$pass
[ ! -e "$D" ] || die "result directory exists: deferred-$pass"
# jq interpreta las respuestas de la API (reversión, consulta al agente de invitado)
{ [ "$rollback" = 0 ] && [ -n "${VM:-}" ]; } || command -v jq >/dev/null || die "missing tool: jq"
if [ -r "$run/admin.pw" ]; then adminpw=$(head -n1 "$run/admin.pw")
else adminpw=$(sed -n 's/^TLANIA_ADMIN_PASSWORD=//p' "$run/media/firstboot.answers" | head -n1); fi
(umask 077 && mkdir "$D")

if [ "$rollback" = 1 ]; then snapline="snapshot $snap"; else snapline="snapshot none (no rollback)"; fi
addr="" started=0 stopped=0
sshopt=(-i "$run/id_ed25519" -o UserKnownHostsFile="$run/known_hosts" -o StrictHostKeyChecking=accept-new
        -o BatchMode=yes -o LogLevel=ERROR -o ConnectTimeout=10)
# shellcheck disable=SC2029  # the remote commands are built here from checked words on purpose
gssh() { ssh "${sshopt[@]}" "root@$addr" "$@"; }
guest_cleanup() {
    [ -n "$addr" ] || return 0
    gssh 'nft delete table inet guitest_offline 2>/dev/null; rm -rf /root/tlania-guitest-deferred' </dev/null >/dev/null 2>&1 || true
}
stop_vm() {
    [ "$started" = 1 ] && [ "$stopped" = 0 ] || return 0
    stopped=1
    lab_vm_stop "$vmid"
}
cleanup() {
    guest_cleanup
    addr=""
    stop_vm || true
}
trap cleanup EXIT
trap 'exit 143' TERM
trap 'exit 130' INT
trap 'exit 129' HUP

# write_summary VERDICT: encabezado, una línea por verificación solicitada, veredicto
write_summary() {
    local c l
    {
        echo "vmid $vmid $snapline checks $checks"
        echo "$src_line"
        for c in $checks; do
            l=$(grep -aE "^$c: (PASS|FAIL)( |$)" "$D/guest.log" 2>/dev/null | tail -n1 || true)
            echo "${l:-$c: FAIL (no result from the guest)}"
        done
        echo "DEFERRED: $1"
    } > "$D/summary"
    cat "$D/summary"
}
red() { log "$1"; guest_cleanup; addr=""; stop_vm || true; : >> "$D/guest.log"; write_summary "FAIL (lab step: $1)"; exit 1; }

if [ "$rollback" = 1 ]; then
    log "VM $vmid: rollback to $snap"
    lab_require_tag "$vmid" || red "owner tag check failed"
    lab_vm_rollback "$vmid" "$snap" || red "rollback to $snap failed"
    started=1
    lab_vm_start "$vmid" || red "start failed"
fi
if [ -n "${VM:-}" ]; then
    target=$VM
else
    lab_guest_agent_wait "$vmid" "${LAB_AGENT_TIMEOUT:-300}" || red "no guest agent"
    waited=0
    until lab_guest_addr "$vmid" 2>/dev/null; do
        [ "$waited" -lt "${LAB_ADDR_TIMEOUT:-180}" ] || red "no guest address"
        sleep "${LAB_POLL_INTERVAL:-3}"; waited=$((waited + ${LAB_POLL_INTERVAL:-3} + 1))
    done
    target=$LAB_GUEST_ADDR
fi
waited=0
until ssh "${sshopt[@]}" "root@$target" true </dev/null >/dev/null 2>&1; do
    [ "$waited" -lt "${LAB_SSH_TIMEOUT:-300}" ] || red "no SSH on the guest"
    sleep 10; waited=$((waited + 10))
done
addr=$target

log "checks '$checks' on VM $vmid into deferred-$pass"
printf '%s\n' "$guest_prog" | gssh 'install -d -m 700 /root/tlania-guitest-deferred && install -m 700 /dev/stdin /root/tlania-guitest-deferred/checks.sh' \
    >/dev/null 2>&1 || red "guest program not installed"
set +e
printf '%s\n' "$adminpw" | gssh "CHECKS='$checks' /root/tlania-guitest-deferred/checks.sh" > "$D/guest.log" 2>&1
grc=$?
set -e
guest_cleanup
addr=""
stop_vm || log "stop failed"
write_summary PASS > /dev/null
bad=$(grep -aE '^[a-z]+: FAIL' "$D/summary" | cut -d: -f1 | paste -sd' ' | sed 's/ /, /g' || true)
n=$(wc -w <<<"$checks")
if [ -n "$bad" ]; then write_summary "FAIL ($bad)"; exit 1
elif [ "$grc" != 0 ]; then write_summary "FAIL (guest program exit $grc)"; exit 1
else write_summary "PASS ($n/$n)"; fi
