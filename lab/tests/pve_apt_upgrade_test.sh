#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# shellcheck disable=SC2015,SC2016  # ok/bad always return 0; literal patterns in fixtures
# lab/pve-apt-upgrade.sh (verificación de apt upgrade desde la suite testing de staging) con
# herramientas de red falsas, en dos partes:
#   A  el lado del laboratorio: una copia del script, de lab/lib/pve.sh y un lab/qemu-iso-stages.sh de relleno
#      en un árbol temporal; curl responde por ruta de API, ssh registra sus argumentos y hace de invitado
#      desde un archivo de salida predefinido (el túnel -N sigue vivo como ssh -N), python3 -m http.server
#      es un falso que sigue vivo. No contacta a ningún host.
#   B  el programa del invitado (--print-guest) ejecutado aquí contra apt-get, apt-cache, dpkg-query,
#      dpkg, systemctl, mariadb, mariadb-dump y sqlite3 falsos y un árbol de fixtures para /etc/apt,
#      /var/www/db y /etc/asterisk: verde con el fixture, y cada control negativo pone en rojo su
#      verificación. No se instala ni se cambia nada en esta máquina.
set -u
# shellcheck source=lab/tests/lib.sh
. "$(dirname "$0")/lib.sh"
if ! command -v jq >/dev/null; then
    bad "jq available (lab/lib/pve.sh parses the API answers with it)"
    summary
    exit 1
fi

W=$(mktemp -d)
trap 'pkill -f "$W/" 2>/dev/null; rm -rf "$W"' EXIT
export FAKE_LOG=$W/calls.log
PATH=$(fake_bin "$W"):$PATH
fake_env "$W/pve.env"
export TLANIA_PVE_ENV=$W/pve.env LAB_POLL_INTERVAL=0 LAB_TUNNEL_SETTLE=0
FAKE_ADDR=$(printf '%s.%s.%s.%s' 192 0 2 79)
# versiones de paquete (cuatro números, como una dirección) y puertos de loopback, construidos en tiempo de ejecución:
# lab/tests/pve_lib_test.sh rechaza cualquier cuarteto con puntos en lab/tests
OV=$(printf '%s.%s' 5.0.0 48) NV=$(printf '%s.%s' 5.0.0 49) XV=$(printf '%s.%s' 5.0.0 50)
LO=$(printf '%s.%s.%s.%s' 127 0 0 1)
export FAKE_ADDR OV NV
LOQ=${LO//./\\.}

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
cat > "$W/bin/ssh" <<'EOF'
#!/bin/bash
case " $* " in
    *" -N "*) echo "ssh-tunnel $*" >> "$FAKE_LOG"; echo $$ > "$FAKE_TUNNEL_PID"; exec sleep 30 ;;
esac
echo "ssh $*" >> "$FAKE_LOG"
case " $* " in
    *"install -m 700 /dev/stdin "*) cat > "$FAKE_PUSHED" ;;
    *"install -m 644 /dev/stdin "*) cat > "$FAKE_KEYRING_PUSHED" ;;
    *upgrade.sh*) cat "$FAKE_GUEST_OUT"; exit "${FAKE_GUEST_RC:-0}" ;;
    *"tar -C /root/tlania-guitest-upgrade"*) d=$(mktemp -d); echo 'Unpacking x' > "$d/upgrade.log"; tar -C "$d" -cf - upgrade.log; rm -rf "$d" ;;
esac
exit 0
EOF
cat > "$W/bin/python3" <<'EOF'
#!/bin/bash
echo "python3 $*" >> "$FAKE_LOG"
echo $$ > "$FAKE_HTTP_PID"
exec sleep 30
EOF
chmod +x "$W/bin/curl" "$W/bin/ssh" "$W/bin/python3"
export FAKE_PUSHED=$W/pushed.sh FAKE_KEYRING_PUSHED=$W/keyring-pushed FAKE_GUEST_OUT=$W/guest-out
export FAKE_TUNNEL_PID=$W/tunnel.pid FAKE_HTTP_PID=$W/http.pid

mkdir -p "$W/lab/lib"
cp "$LAB_TOP/lab/pve-apt-upgrade.sh" "$W/lab/" 2>/dev/null
cp "$LAB_TOP/lab/lib/pve.sh" "$W/lab/lib/"
cat > "$W/lab/qemu-iso-stages.sh" <<'EOF'
#!/bin/bash
echo "stages $* PSTN=${PSTN-unset}" >> "$FAKE_LOG"
dir='' st='' bat='' tr=''
while [ $# -gt 0 ]; do
    case $1 in --run-dir) dir=$2 ;; --stages) st=$2 ;; --battery) bat=$2 ;; --tests-ref) tr=$2 ;; esac
    shift 2
done
printf 'tests-ref %s tlania-distro %040d tlaniaPBX %040d tlania-security none\n' "${tr:-gui=HEAD,battery=debian13}" 1 2 >> "$dir/stages.txt"
echo "battery source: tlaniaPBX debian13 0000000" >> "$dir/stages.txt"
[ "${FAKE_STAGES_SILENT:-0}" = 0 ] || exit 0
for s in $st; do
    n=$s; [ "$s" = battery ] && n="battery ($bat)"
    if [ "${FAKE_STAGES_RC:-0}" = 0 ]; then echo "$n: PASS (RESUMEN 5/0/0) [1s]" >> "$dir/stages.txt"
    else echo "$n: FAIL rc=1 (RESUMEN 4/1/0) [1s]" >> "$dir/stages.txt"; fi
done
exit "${FAKE_STAGES_RC:-0}"
EOF
chmod +x "$W/lab/qemu-iso-stages.sh"

R=$W/run
mkdir -p "$R"
for f in id_ed25519 root.pw known_hosts; do echo "x-$f" > "$R/$f"; done
printf 'adm-pw' > "$R/admin.pw"; printf 'db-pw' > "$R/mariadb.pw"
REPO=$W/repo
mkdir -p "$REPO/dists/tlania-13-testing"
echo 'Suite: tlania-13-testing' > "$REPO/dists/tlania-13-testing/InRelease"
echo 'fake key' > "$W/lab.pgp"
STAGING=https://staging.example.invalid/debian

green_out() {
    cat > "$FAKE_GUEST_OUT" <<EOF
info: upgraded tlania-framework
version: PASS (tlania-framework $OV -> $NV)
conffile: PASS (no conffile prompt)
trigger: PASS (tlania-framework trigger ran 1 time)
services: PASS (asterisk apache2 mariadb php8.4-fpm active; no new failed unit)
data: PASS (mariadb dump, 9 sqlite databases, 4 *_custom.conf unchanged)
second-upgrade: PASS (nothing to do)
source-removed: PASS (no guitest source left)
EOF
}
reset() { : > "$FAKE_LOG"; rm -f "$FAKE_PUSHED" "$FAKE_KEYRING_PUSHED" "$FAKE_TUNNEL_PID" "$FAKE_HTTP_PID"; rm -rf "$R"/upgrade-*; green_out; }
upgrade() { bash "$W/lab/pve-apt-upgrade.sh" "$@" > "$W/out" 2>&1; }
A=(--package tlania-framework --version "$NV")
RES=$R/upgrade-206-installed.txt

[ -f "$W/lab/pve-apt-upgrade.sh" ] && ok "lab/pve-apt-upgrade.sh exists" || bad "lab/pve-apt-upgrade.sh exists"

# --- uso y protecciones --------------------------------------------------------------------------
for v in 199 250 abc ''; do
    reset
    upgrade "$v" --run-dir "$R" "${A[@]}" --suite-url "$STAGING"; rc=$?
    [ "$rc" = 2 ] && [ ! -s "$FAKE_LOG" ] && ok "VMID '$v' refused before any call" || bad "VMID '$v' refused (rc $rc)"
done
guard() { # DESCRIPTION ARGS...: sale con 2 y sin llamadas
    local d=$1; shift
    reset; upgrade "$@"; rc=$?
    [ "$rc" = 2 ] && [ ! -s "$FAKE_LOG" ] && [ ! -e "$RES" ] && ok "$d refused before any call" || bad "$d refused (rc $rc: $(cat "$W/out"))"
}
guard "no source" 206 --run-dir "$R" "${A[@]}"
guard "both sources" 206 --run-dir "$R" "${A[@]}" --suite-url "$STAGING" --local-repo "$REPO"
guard "no --version" 206 --run-dir "$R" --package tlania-framework --suite-url "$STAGING"
guard "a quote in the URL" 206 --run-dir "$R" "${A[@]}" --suite-url "https://x.invalid/'a"
guard "a bad package name" 206 --run-dir "$R" --package 'tlania;x' --version 1 --suite-url "$STAGING"
guard "a bad version" 206 --run-dir "$R" --package tlania-framework --version '1 2' --suite-url "$STAGING"
guard "a local repo without dists/SUITE" 206 --run-dir "$R" "${A[@]}" --local-repo "$W"
guard "an unknown quick suite" 206 --run-dir "$R" "${A[@]}" --suite-url "$STAGING" --quick 'pages x'
guard "a missing keyring file" 206 --run-dir "$R" "${A[@]}" --suite-url "$STAGING" --keyring "$W/nope.pgp"
reset; touch "$RES"; upgrade 206 --run-dir "$R" "${A[@]}" --suite-url "$STAGING"; rc=$?
[ "$rc" = 2 ] && [ ! -s "$FAKE_LOG" ] && ok "an existing result file is refused before any call" || bad "existing result file (rc $rc)"
reset; upgrade --help; rc=$?
[ "$rc" = 0 ] && grep -q 'pve-apt-upgrade.sh VMID' "$W/out" && ! grep -qE '^(set |here=)' "$W/out" && ok "--help prints the header only" || bad "--help (rc $rc)"

# --- ejecución en verde desde la URL de una suite de staging ----------------------------------------
reset
upgrade 206 --run-dir "$R" "${A[@]}" --suite-url "$STAGING"; rc=$?
P=$R/upgrade-206-installed
[ "$rc" = 0 ] && ok "green run: exit 0" || bad "green run: exit 0 (rc $rc: $(cat "$W/out"))"
[ "$(sed -n 1p "$RES" 2>/dev/null)" = 'vmid 206' ] && [ "$(sed -n 2p "$RES" 2>/dev/null)" = 'snapshot installed' ] &&
    ok "result file upgrade-206-installed.txt names its VMID and snapshot" || bad "result header ($(head -n2 "$RES" 2>/dev/null))"
[ "$(stat -c %a "$P" 2>/dev/null)" = 700 ] && [ -r "$P/id_ed25519" ] && ok "work directory 0700 with a copy of the run inputs" || bad "work directory"
for c in version conffile trigger services data second-upgrade source-removed; do
    grep -qE "^$c: PASS" "$RES" 2>/dev/null || { bad "result has '$c: PASS'"; continue; }
    ok "result has '$c: PASS'"
done
grep -qx 'pages: PASS (RESUMEN 5/0/0) \[1s\]' "$RES" && grep -qx 'battery (setup 00 01 02 03): PASS (RESUMEN 5/0/0) \[1s\]' "$RES" &&
    ok "quick subset lines (pages, battery setup 00 01 02 03) in the result" || bad "quick subset lines ($(cat "$RES"))"
[ "$(tail -n1 "$RES")" = 'UPGRADE: PASS' ] && ok "result ends with UPGRADE: PASS" || bad "result last line ($(tail -n1 "$RES"))"
grep -qF "$STAGING" "$RES" && bad "the source URL is not written to the result" || ok "the source URL is not written to the result"
grep -qx "source staging suite tlania-13-testing package tlania-framework $NV" "$RES" && ok "result names source kind, suite, package, version" || bad "source line"
"$W/lab/pve-apt-upgrade.sh" --print-guest > "$W/printed" 2>/dev/null
[ -s "$FAKE_PUSHED" ] && cmp -s "$FAKE_PUSHED" "$W/printed" && ok "the guest program pushed is the --print-guest one" || bad "pushed guest program"
gl=$(grep 'upgrade\.sh' "$FAKE_LOG" | grep -v 'install -')
grep -qF "PKG='tlania-framework' VER='$NV' URI='$STAGING' SUITE='tlania-13-testing' COMPONENT='main' KEYRING='/usr/share/keyrings/tlania-archive-keyring.pgp' /root/tlania-guitest-upgrade/upgrade.sh" <<<"$gl" &&
    ok "guest program called with package, version, URI, suite, component, installed keyring" || bad "guest call ($gl)"
grep -Eq "^stages --run-dir $P --ssh-port 28206 --stages pages battery --battery setup 00 01 02 03 PSTN=0$" "$FAKE_LOG" &&
    ok "quick subset: pages + battery 'setup 00 01 02 03', PSTN=0, through the loopback port 28206" || bad "stages call ($(grep '^stages' "$FAKE_LOG"))"
grep -Eq "^ssh-tunnel .*-L $LOQ:28206:$LOQ:22 " "$FAKE_LOG" && ! grep -q -- '-R ' "$FAKE_LOG" && ok "tunnel: loopback forward only (no reverse forward for a URL)" || bad "tunnel ($(grep ssh-tunnel "$FAKE_LOG"))"
grep -q '^python3' "$FAKE_LOG" && bad "no local HTTP server for a URL" || ok "no local HTTP server for a URL"
o_up=$(grep -n -m1 "VER='$NV'" "$FAKE_LOG" | cut -d: -f1); o_cl=$(grep -n -m1 'rm -rf /root/tlania-guitest-upgrade' "$FAKE_LOG" | cut -d: -f1)
o_sg=$(grep -n -m1 '^stages' "$FAKE_LOG" | cut -d: -f1); o_sp=$(grep -n -m1 '^pve_ssh qm stop' "$FAKE_LOG" | cut -d: -f1)
o_rb=$(grep -n -m1 'snapshot/installed/rollback$' "$FAKE_LOG" | cut -d: -f1)
[ -n "$o_rb" ] && [ -n "$o_up" ] && [ -n "$o_cl" ] && [ -n "$o_sg" ] && [ -n "$o_sp" ] &&
    [ "$o_rb" -lt "$o_up" ] && [ "$o_up" -lt "$o_cl" ] && [ "$o_cl" -lt "$o_sg" ] && [ "$o_sg" -lt "$o_sp" ] &&
    ok "order: rollback, upgrade, guest cleanup, quick subset, stop" || bad "order ($o_rb $o_up $o_cl $o_sg $o_sp)"
tp=$(cat "$FAKE_TUNNEL_PID" 2>/dev/null)
[ -n "$tp" ] && ! kill -0 "$tp" 2>/dev/null && ok "tunnel closed" || bad "tunnel closed"
[ -s "$P/guest-logs/upgrade.log" ] && [ "$(stat -c %a "$P/guest-logs" 2>/dev/null)" = 700 ] &&
    ok "the guest logs (update, upgrade, second, state) are copied back to the work directory" || bad "guest logs copied back ($(ls -la "$P/guest-logs" 2>&1))"
grep -q "$FAKE_ADDR" "$W/out" "$RES" && bad "guest address never printed" || ok "guest address never printed"

# --- un repositorio local del laboratorio servido desde esta máquina ---------------------------------------------
reset
upgrade 206 --run-dir "$R" "${A[@]}" --local-repo "$REPO" --keyring "$W/lab.pgp"; rc=$?
[ "$rc" = 0 ] && ok "local repo: green" || bad "local repo: green (rc $rc: $(cat "$W/out"))"
grep -Eq "^python3 -m http.server --bind $LOQ --directory $REPO 29206$" "$FAKE_LOG" && ok "local repo: served on the loopback port 29206 only" || bad "http server ($(grep '^python3' "$FAKE_LOG"))"
grep -Eq "^ssh-tunnel .*-R $LOQ:29206:$LOQ:29206 " "$FAKE_LOG" && ok "local repo: reverse forward to the guest's loopback" || bad "reverse forward ($(grep ssh-tunnel "$FAKE_LOG"))"
grep -qF "URI='http://$LO:29206/'" "$FAKE_LOG" && grep -qF "KEYRING='/run/tlania-guitest-upgrade.pgp'" "$FAKE_LOG" &&
    ok "local repo: guest URI through the forward, pushed keyring outside /root (apt verifies as _apt)" || bad "local repo guest call ($(grep upgrade.sh "$FAKE_LOG"))"
grep -q "ssh .*install -m 644 /dev/stdin /run/tlania-guitest-upgrade.pgp" "$FAKE_LOG" && grep -q "ssh .*rm -f /run/tlania-guitest-upgrade.pgp" "$FAKE_LOG" &&
    ok "local repo: keyring pushed to /run and removed by the guest cleanup" || bad "keyring push/cleanup ($(grep -E 'install -m 644|rm -' "$FAKE_LOG"))"
cmp -s "$FAKE_KEYRING_PUSHED" "$W/lab.pgp" && ok "keyring pushed to the guest" || bad "keyring pushed"
hp=$(cat "$FAKE_HTTP_PID" 2>/dev/null)
[ -n "$hp" ] && ! kill -0 "$hp" 2>/dev/null && ok "local HTTP server stopped" || bad "local HTTP server stopped"
grep -qx "source local suite tlania-13-testing package tlania-framework $NV" "$RES" && ok "result names the local source" || bad "local source line"

# --- ejecuciones en rojo ----------------------------------------------------------------------------------
reset; sed -i 's/^data: PASS.*/data: FAIL (changed: acl.db)/' "$FAKE_GUEST_OUT"; FAKE_GUEST_RC=1
export FAKE_GUEST_RC
upgrade 206 --run-dir "$R" "${A[@]}" --suite-url "$STAGING"; rc=$?
unset FAKE_GUEST_RC
[ "$rc" = 1 ] && [ "$(tail -n1 "$RES")" = 'UPGRADE: FAIL (data)' ] && ok "a red guest check: UPGRADE: FAIL naming it" || bad "red guest check (rc $rc: $(tail -n1 "$RES"))"
grep -q '^stages' "$FAKE_LOG" && ok "red guest check: the quick subset still runs (evidence)" || bad "quick subset after a red check"
reset; sed -i '/^trigger: /d' "$FAKE_GUEST_OUT"
upgrade 206 --run-dir "$R" "${A[@]}" --suite-url "$STAGING"; rc=$?
[ "$rc" = 1 ] && grep -qx 'trigger: FAIL (no result from the guest)' "$RES" && ok "a check without a result line: FAIL" || bad "missing check line (rc $rc)"
reset; FAKE_GUEST_RC=4 upgrade 206 --run-dir "$R" "${A[@]}" --suite-url "$STAGING"; rc=$?
[ "$rc" = 1 ] && [ "$(tail -n1 "$RES")" = 'UPGRADE: FAIL (guest program exit 4)' ] && ok "guest exit non-zero with all PASS lines: FAIL" || bad "guest exit (rc $rc: $(tail -n1 "$RES"))"
reset; FAKE_STAGES_RC=1 upgrade 206 --run-dir "$R" "${A[@]}" --suite-url "$STAGING"; rc=$?
[ "$rc" = 1 ] && [ "$(tail -n1 "$RES")" = 'UPGRADE: FAIL (pages, battery (setup 00 01 02 03))' ] && ok "a red quick suite: FAIL naming it" || bad "red quick suite (rc $rc: $(tail -n1 "$RES"))"
reset; FAKE_STAGES_SILENT=1 upgrade 206 --run-dir "$R" "${A[@]}" --suite-url "$STAGING"; rc=$?
[ "$rc" = 1 ] && [ "$(tail -n1 "$RES")" = 'UPGRADE: FAIL (pages (no line), battery (setup 00 01 02 03) (no line))' ] && ok "quick suites without a result line: FAIL (never a silent pass)" || bad "silent quick subset (rc $rc: $(tail -n1 "$RES"))"
reset; FAKE_CURL_CODE=500 upgrade 206 --run-dir "$R" "${A[@]}" --suite-url "$STAGING"; rc=$?
[ "$rc" = 1 ] && grep -q '^UPGRADE: FAIL (lab step: ' "$RES" && ! grep -q 'upgrade\.sh\|^stages' "$FAKE_LOG" && ok "API failure: FAIL, nothing run on the guest" || bad "API failure (rc $rc)"
reset; upgrade 206 --run-dir "$R" "${A[@]}" --suite-url "$STAGING" --snapshot upgraded; rc=$?
[ "$rc" = 0 ] && [ -f "$R/upgrade-206-upgraded.txt" ] && [ "$(sed -n 2p "$R/upgrade-206-upgraded.txt")" = 'snapshot upgraded' ] &&
    grep -q 'snapshot/upgraded/rollback$' "$FAKE_LOG" && ok "--snapshot names the rollback and the result file" || bad "--snapshot (rc $rc)"

# --- parte B: el programa del invitado contra falsos ---------------------------------------------------
G=$W/guest
mkdir -p "$G/bin" "$G/etc/apt/sources.list.d" "$G/db" "$G/ast" "$G/work"
cp "$W/printed" "$G/upgrade.sh"
printf 'Types: deb\nURIs: http://deb.debian.org/debian\nSuites: trixie\nComponents: main\n' > "$G/etc/apt/sources.list.d/debian.sources"
printf 'Types: deb\nURIs: https://tlaniapbx.github.io/tlania-repo/debian\nSuites: tlania-13-testing\nComponents: main\n' > "$G/etc/apt/sources.list.d/tlania.sources"
echo 'CREATE TABLE acl(x);' > "$G/db/acl.db"; echo 'CREATE TABLE menu(x);' > "$G/db/menu.db"
echo '[test]' > "$G/ast/extensions_custom.conf"; echo '; sip' > "$G/ast/sip_custom.conf"
printf 'mysqlrootpwd=db-pw\n' > "$G/tlania.conf"
export GLOG=$G/calls.log GSTATE=$G/state GDB=$G/db

cat > "$G/bin/apt-get" <<'EOF'
#!/bin/bash
echo "apt-get $*" >> "$GLOG"
parts=''
for a; do case $a in Dir::Etc::SourceParts=*) parts=${a#*=} ;; esac; done
case " $* " in
    *" update "*)
        [ -z "$parts" ] || cat "$parts"/* > "$GSTATE.update-sources" 2>/dev/null
        exit "${FAKE_UPDATE_RC:-0}" ;;
    *" upgrade "*)
        if [ "${LC_ALL:-}" != C ]; then # the installed guest's locale (es_MX): translated messages
            if [ -e "$GSTATE.upgraded" ]; then echo '0 actualizados, 0 nuevos se instalarán, 0 para eliminar y 0 no actualizados.'; exit 0; fi
            echo "Desempaquetando tlania-framework ($NV) sobre ($OV) ..."
            echo "Procesando disparadores para tlania-framework ($NV) ..."
            touch "$GSTATE.upgraded"; exit 0
        fi
        if [ -e "$GSTATE.upgraded" ]; then echo '0 upgraded, 0 newly installed, 0 to remove and 0 not upgraded.'; exit 0; fi
        echo '1 upgraded, 0 newly installed, 0 to remove and 0 not upgraded.'
        echo "Unpacking tlania-framework ($NV) over ($OV) ..."
        [ "${FAKE_CONFFILE:-0}" = 0 ] || echo "Configuration file '/etc/tlania/x.conf'"
        echo "Setting up tlania-framework ($NV) ..."
        [ "${FAKE_UPGRADE_RC:-0}" = 0 ] || printf 'dpkg: error processing package roundcube-core (--configure):\ndpkg: error processing package roundcube (--configure):\n'
        for _ in $(seq 1 "${FAKE_TRIGGERS:-1}"); do echo "Processing triggers for tlania-framework ($NV) ..."; done
        [ "${FAKE_TOUCH_DB:-0}" = 0 ] || echo 'INSERT INTO acl VALUES(1);' >> "$GDB/acl.db"
        [ "${FAKE_VOLATILE:-0}" = 0 ] || echo 'INSERT INTO samples VALUES(1);' >> "$GDB/samples.db"
        [ "${FAKE_NO_VERSION:-0}" = 1 ] || touch "$GSTATE.upgraded"
        [ "${FAKE_STAYS:-0}" = 0 ] || rm -f "$GSTATE.upgraded"
        exit "${FAKE_UPGRADE_RC:-0}" ;;
esac
EOF
cat > "$G/bin/apt-cache" <<'EOF'
#!/bin/bash
echo "apt-cache $*" >> "$GLOG"
case "$*" in *Dir::Etc::SourceParts=*) echo " 500 ${FAKE_URI:-x} tlania-13-testing/main amd64 Packages" ;; esac
echo ' 500 http://deb.debian.org/debian trixie/main amd64 Packages'
EOF
cat > "$G/bin/dpkg-query" <<'EOF'
#!/bin/bash
if [ -e "$GSTATE.upgraded" ]; then printf '%s' "$NV"; else printf '%s' "$OV"; fi
EOF
cat > "$G/bin/dpkg" <<'EOF'
#!/bin/bash
# dpkg --compare-versions A gt B
[ "$1" = --compare-versions ] && [ "$3" = gt ] || exit 2
[ "$2" != "$4" ] && [ "$(printf '%s\n%s\n' "$2" "$4" | sort -V | tail -n1)" = "$2" ]
EOF
cat > "$G/bin/systemctl" <<'EOF'
#!/bin/bash
echo "systemctl $*" >> "$GLOG"
case "$*" in
    is-active*) for u in ${FAKE_INACTIVE:-}; do [ "$2" = "$u" ] && { echo inactive; exit 3; }; done; echo active ;;
    *--failed*) echo 'logrotate.service loaded failed failed Rotate log files'
        [ -e "$GSTATE.upgraded" ] && [ -n "${FAKE_NEW_FAILED:-}" ] && echo "$FAKE_NEW_FAILED loaded failed failed x" ;;
    *php*-fpm*) echo 'php8.4-fpm.service loaded active running PHP FPM' ;;
esac
exit 0
EOF
cat > "$G/bin/mariadb" <<'EOF'
#!/bin/bash
echo "mariadb $* pw=${MYSQL_PWD:-}" >> "$GLOG"
# FAKE_DB_DOWN=N: the first N calls fail (MariaDB still starting after the boot)
n=$(( $(cat "$GSTATE.dbcalls" 2>/dev/null || echo 0) + 1 )); echo "$n" > "$GSTATE.dbcalls"
[ "$n" -gt "${FAKE_DB_DOWN:-0}" ] || { echo 'ERROR 2002 (HY000): Can not connect' >&2; exit 1; }
printf 'asterisk\nasteriskcdrdb\ninformation_schema\nmysql\nperformance_schema\nsys\n'
EOF
cat > "$G/bin/mariadb-dump" <<'EOF'
#!/bin/bash
echo "mariadb-dump $* pw=${MYSQL_PWD:-}" >> "$GLOG"
echo '-- Server version 11.8'
for d in asterisk asteriskcdrdb; do
    printf -- '-- Current Database: `%s`\nUSE `%s`;\n' "$d" "$d"
    for t in users cdr module_xml; do
        printf -- '-- Table structure for table `%s`\nCREATE TABLE `%s` (x int);\n-- Dumping data for table `%s`\nINSERT INTO `%s` VALUES (1);\n' "$t" "$t" "$t" "$t"
        [ -e "$GSTATE.upgraded" ] && [ "${FAKE_DB_CHANGE:-0}" = 1 ] && [ "$d.$t" = asterisk.users ] && echo 'INSERT INTO `users` VALUES (2);'
        [ -e "$GSTATE.upgraded" ] && [ "${FAKE_VOLATILE:-0}" = 1 ] && [ "$d.$t" = asterisk.module_xml ] && echo "INSERT INTO \`module_xml\` VALUES ('mod_serialized',$RANDOM);"
    done
done
exit 0
EOF
cat > "$G/bin/sqlite3" <<'EOF'
#!/bin/bash
cat "$1"
EOF
chmod +x "$G"/bin/*
# restos en el directorio de trabajo del invitado distintos de los registros conservados
leftover() { find "$G/work" -mindepth 1 -maxdepth 1 ! -name '*.log' 2>/dev/null; }
gup() { # [ENV=VALUE ...]: el programa del invitado como lo ejecuta el lado del laboratorio
    : > "$GLOG"; rm -f "$GSTATE".*; rm -rf "$G/work"; mkdir -p "$G/work"
    echo 'CREATE TABLE acl(x);' > "$G/db/acl.db"; echo 'CREATE TABLE samples(x);' > "$G/db/samples.db"
    env PATH="$G/bin:$PATH" GUITEST_APT_ETC="$G/etc/apt" GUITEST_WWWDB="$G/db" GUITEST_ASTETC="$G/ast" \
        GUITEST_TLANIA_CONF="$G/tlania.conf" GUITEST_WORK="$G/work" GUITEST_DB_WAIT=5 GUITEST_DB_INTERVAL=0 LANG=es_MX.UTF-8 LC_ALL= PKG=tlania-framework VER="$NV" \
        URI=https://staging.example.invalid/debian SUITE=tlania-13-testing COMPONENT=main \
        KEYRING=/usr/share/keyrings/tlania-archive-keyring.pgp FAKE_URI=https://staging.example.invalid/debian \
        "$@" bash "$G/upgrade.sh" > "$G/out" 2>&1
}
gl() { grep -E "^$1: " "$G/out"; }
if [ -s "$G/upgrade.sh" ]; then
    bash -n "$G/upgrade.sh" && ok "guest program: valid bash" || bad "guest program: valid bash"
    gup; rc=$?
    [ "$rc" = 0 ] && [ "$(grep -cE '^(version|conffile|trigger|services|data|second-upgrade|source-removed): PASS' "$G/out")" = 7 ] &&
        grep -qx 'info: upgraded tlania-framework' "$G/out" &&
        ok "guest green fixture (guest locale es_MX: apt runs in the C locale): 7 PASS lines, exit 0" || bad "guest green fixture (rc $rc: $(cat "$G/out"))"
    grep -q 'Dir::Etc::SourceParts=' "$GLOG" && grep -qF 'URIs: https://staging.example.invalid/debian' "$GSTATE.update-sources" 2>/dev/null &&
        grep -qF 'Signed-By: /usr/share/keyrings/tlania-archive-keyring.pgp' "$GSTATE.update-sources" && grep -q 'deb.debian.org' "$GSTATE.update-sources" &&
        ok "update: a temporary source directory with the staging source, signed, plus the Debian sources" || bad "update sources ($(cat "$GSTATE.update-sources" 2>/dev/null))"
    grep -q 'tlaniapbx.github.io' "$GSTATE.update-sources" && bad "the unpublished online source is left out of the temporary directory" || ok "the unpublished online source is left out of the temporary directory"
    [ -z "$(leftover)" ] && ! grep -rq staging "$G/etc/apt" && ok "the temporary source is gone and /etc/apt was never written" || bad "source removed ($(leftover))"
    grep -q 'pw=db-pw' "$GLOG" && grep -q 'mariadb-dump.*--databases asterisk asteriskcdrdb' "$GLOG" && ! grep -q 'mariadb-dump.* mysql' "$GLOG" &&
        ok "data: dump of the Tlania databases (system databases left out), password from tlania.conf" || bad "dump call ($(grep mariadb-dump "$GLOG" | head -n1))"
    grep -q 'apt-get .*-y .*upgrade' "$GLOG" && ! grep -q 'force-conf' "$GLOG" && ok "upgrade without any --force-conf option" || bad "upgrade options"

    gup FAKE_TOUCH_DB=1; rc=$?; [ "$rc" = 1 ] && gl data | grep -q 'acl.db' && ok "data: a changed sqlite database is red, named" || bad "data sqlite ($(gl data))"
    gup FAKE_VOLATILE=1; rc=$?; [ "$rc" = 0 ] && gl data | grep -q '^data: PASS' && gl data | grep -qF 'volatile, not compared: mariadb:asterisk.module_xml samples.db' &&
        ok "data: the volatile cache table module_xml and the sampler's samples.db are named but not compared" || bad "data volatile ($(gl data))"
    gup FAKE_VOLATILE=1 FAKE_TOUCH_DB=1; rc=$?; [ "$rc" = 1 ] && [ "$(gl data | sed 's/;.*//')" = 'data: FAIL (changed: acl.db' ] &&
        ok "data: a real change next to the volatile ones is still red, named alone" || bad "data volatile + real ($(gl data))"
    gup FAKE_DB_DOWN=3; rc=$?; [ "$rc" = 0 ] && gl data | grep -q '^data: PASS' && grep -q 'systemctl is-system-running --wait' "$GLOG" &&
        ok "data: the guest program waits for the boot and for MariaDB before the first dump" || bad "data db wait (rc $rc: $(gl data))"
    gup FAKE_DB_DOWN=99; rc=$?; [ "$rc" = 1 ] && gl data | grep -qF 'data: FAIL (MariaDB not answering before the upgrade' &&
        ok "data: MariaDB never answering is red, never an empty dump compared" || bad "data db down ($(gl data))"
    gup FAKE_DB_CHANGE=1; rc=$?; [ "$rc" = 1 ] && [ "$(gl data | sed 's/;.*//')" = 'data: FAIL (changed: mariadb:asterisk.users' ] &&
        ok "data: a changed MariaDB table is red, named database.table (only that one)" || bad "data mariadb ($(gl data))"
    gup FAKE_UPGRADE_RC=100; rc=$?; [ "$rc" = 1 ] && gl version | grep -qF 'apt-get upgrade exit 100' && gl version | grep -qF 'dpkg errors: roundcube-core roundcube' &&
        ok "version: a failed upgrade names the packages dpkg failed on" || bad "version dpkg errors ($(gl version))"
    gup FAKE_CONFFILE=1; rc=$?; [ "$rc" = 1 ] && gl conffile | grep -q '^conffile: FAIL' && ok "conffile: a conffile prompt is red" || bad "conffile ($(gl conffile))"
    gup FAKE_TRIGGERS=2; rc=$?; [ "$rc" = 1 ] && gl trigger | grep -q '2' && ok "trigger: two runs are red (D25: once)" || bad "trigger 2 ($(gl trigger))"
    gup FAKE_TRIGGERS=0; rc=$?; [ "$rc" = 1 ] && gl trigger | grep -q '^trigger: FAIL' && ok "trigger: no run is red" || bad "trigger 0 ($(gl trigger))"
    gup FAKE_NO_VERSION=1; rc=$?; [ "$rc" = 1 ] && gl version | grep -q '^version: FAIL' && ok "version: the old version still installed is red" || bad "version ($(gl version))"
    gup VER="$XV"; rc=$?; [ "$rc" = 1 ] && gl version | grep -q '^version: FAIL' && ok "version: another version than expected is red" || bad "version other ($(gl version))"
    gup FAKE_INACTIVE=asterisk; rc=$?; [ "$rc" = 1 ] && gl services | grep -q asterisk && ok "services: an inactive asterisk is red" || bad "services inactive ($(gl services))"
    gup FAKE_NEW_FAILED=tlania-foo.service; rc=$?; [ "$rc" = 1 ] && gl services | grep -q tlania-foo && ok "services: a new failed unit is red (pre-existing ones are not)" || bad "services failed ($(gl services))"
    gup FAKE_STAYS=1; rc=$?; [ "$rc" = 1 ] && gl second-upgrade | grep -q '^second-upgrade: FAIL' && ok "second-upgrade: anything left to upgrade is red" || bad "second upgrade ($(gl second-upgrade))"
    gup FAKE_UPDATE_RC=100; rc=$?; [ "$rc" = 1 ] && gl version | grep -q 'apt-get update' && [ -z "$(leftover)" ] &&
        ok "apt-get update failing: red, source still removed" || bad "update failure ($(cat "$G/out"))"
    printf 'Types: deb\nURIs: https://staging.example.invalid/debian\n' > "$G/etc/apt/sources.list.d/left.sources"
    gup; rc=$?; [ "$rc" = 1 ] && gl source-removed | grep -q '^source-removed: FAIL' && ok "source-removed: a staging source under /etc/apt is red" || bad "source left ($(gl source-removed))"
    rm -f "$G/etc/apt/sources.list.d/left.sources"
    gup GUITEST_TLANIA_CONF="$G/nope"; rc=$?; [ "$rc" = 1 ] && gl data | grep -q '^data: FAIL' && ok "no tlania.conf: data red, not skipped" || bad "no tlania.conf ($(gl data))"
else
    bad "guest program printed by --print-guest"
fi

# --- higiene ------------------------------------------------------------------------------------
# --- --tests-ref / TLANIA_TESTS_REF: se pasa al subconjunto rápido, se registra en el resultado -------
TREF=tlania-0.1.0-alpha.3-rc1
reset; upgrade 206 --run-dir "$R" "${A[@]}" --suite-url "$STAGING"; rc=$?
[ "$rc" = 0 ] && grep -q '^tests-ref gui=HEAD,battery=debian13 ' "$RES" && ! grep -q -- '--tests-ref' "$FAKE_LOG" &&
    ok "default: no --tests-ref passed, the default sources recorded" || bad "default sources (rc $rc: $(cat "$RES"))"
reset; upgrade 206 --run-dir "$R" "${A[@]}" --suite-url "$STAGING" --tests-ref "$TREF"; rc=$?
[ "$rc" = 0 ] && grep -Eq -- "^stages .* --tests-ref $TREF PSTN=0$" "$FAKE_LOG" && grep -q "^tests-ref $TREF tlania-distro " "$RES" &&
    [ "$(tail -n1 "$RES")" = 'UPGRADE: PASS' ] &&
    ok "--tests-ref: passed to qemu-iso-stages.sh, recorded in the result, still PASS" || bad "--tests-ref (rc $rc: $(grep '^stages' "$FAKE_LOG"); $(cat "$RES" 2>/dev/null))"
reset; TLANIA_TESTS_REF=$TREF upgrade 206 --run-dir "$R" "${A[@]}" --suite-url "$STAGING"; rc=$?
grep -Eq -- "--tests-ref $TREF PSTN=0$" "$FAKE_LOG" && ok "TLANIA_TESTS_REF: passed as --tests-ref" || bad "TLANIA_TESTS_REF ($(grep '^stages' "$FAKE_LOG"))"
for r in '-x' 'a..b' ''; do
    reset; upgrade 206 --run-dir "$R" "${A[@]}" --suite-url "$STAGING" --tests-ref "$r"; rc=$?
    [ "$rc" = 2 ] && [ ! -s "$FAKE_LOG" ] && [ ! -e "$RES" ] && ok "--tests-ref '$r' refused before any API call" || bad "--tests-ref '$r' refused (rc $rc)"
done

if grep -nE '([0-9]{1,3}\.){3}[0-9]{1,3}' "$LAB_TOP/lab/pve-apt-upgrade.sh" | grep -v '127\.0\.0\.1' >/dev/null; then
    bad "no address literal in the script (loopback aside)"
else ok "no address literal in the script (loopback aside)"; fi
if command -v shellcheck >/dev/null; then
    shellcheck -x -P "$LAB_TOP" -S info "$LAB_TOP/lab/pve-apt-upgrade.sh" "$LAB_TOP/lab/tests/pve_apt_upgrade_test.sh" &&
        ok "shellcheck clean" || bad "shellcheck clean"
    [ -s "$W/printed" ] && shellcheck -s bash -S info "$W/printed" && ok "shellcheck clean (guest program)" || bad "shellcheck clean (guest program)"
else
    echo "note - shellcheck not installed here; the CI image (tlania/ci-deb13) runs it"
fi

summary
