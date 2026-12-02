#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# shellcheck disable=SC2015,SC2016  # ok/bad always return 0; literal patterns in fixtures
# lab/pve-battery.sh (dos pasadas desde el snapshot instalado) con herramientas de red falsas:
# una copia del script, de lab/lib/pve.sh y un lab/qemu-iso-stages.sh de relleno se ejecutan en un árbol
# temporal; curl responde por ruta de API, ssh registra sus argumentos (el túnel -N sigue vivo como
# ssh -N), pve_ssh proviene del archivo de entorno falso del laboratorio. No contacta a ningún host.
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
printf 'printf "env-sourced\\n" >> "$FAKE_LOG"\n' >> "$W/pve.env"
export TLANIA_PVE_ENV=$W/pve.env LAB_POLL_INTERVAL=0 LAB_TUNNEL_SETTLE=0
# una dirección de invitado de rango de documentación, construida en tiempo de ejecución (sin direcciones literales en lab/tests)
FAKE_ADDR=$(printf '%s.%s.%s.%s' 192 0 2 77)
export FAKE_ADDR

# curl: una respuesta por ruta de API; registra "curl METHOD PATH"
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
# FAKE_NOADDR: a file with N; the first N address queries see only the loopback (agent up,
# network not yet configured)
case "$m $p" in
    "GET "*/agent/network-get-interfaces)
        if [ -n "${FAKE_NOADDR:-}" ] && [ "$(cat "$FAKE_NOADDR")" -gt 0 ]; then
            echo $(($(cat "$FAKE_NOADDR") - 1)) > "$FAKE_NOADDR"
            # loopback built at run time: lab/tests/pve_lib_test.sh forbids address literals here
            lo=$(printf '%d.%d.%d.%d' 127 0 0 1)
            body='{"data":{"result":[{"name":"lo","ip-addresses":[{"ip-address-type":"ipv4","ip-address":"'"$lo"'"}]}]}}'
        fi ;;
esac
printf '%s\n%s' "$body" "${FAKE_CURL_CODE:-200}"
EOF
# ssh: el túnel (-N) registra su pid y sigue vivo; la sonda de Asterisk ("core show version")
# falla mientras FAKE_AST_DOWN (un archivo con N) cuenta hacia atrás, luego imprime el banner de versión; cualquier
# otra llamada tiene éxito de inmediato
cat > "$W/bin/ssh" <<'EOF'
#!/bin/sh
case " $* " in
    *" -N "*) echo "ssh-tunnel $*" >> "$FAKE_LOG"; echo $$ > "$FAKE_TUNNEL_PID"; exec sleep 30 ;;
    *"core show version"*)
        echo "ssh-asterisk $*" >> "$FAKE_LOG"
        if [ -n "${FAKE_AST_DOWN:-}" ] && [ "$(cat "$FAKE_AST_DOWN")" -gt 0 ]; then
            echo $(($(cat "$FAKE_AST_DOWN") - 1)) > "$FAKE_AST_DOWN"
            echo 'Unable to connect to remote asterisk (does /var/run/asterisk/asterisk.ctl exist?)'
            exit 1
        fi
        echo 'Asterisk 22.6.0 built by root @ build on a x86_64 running Linux'; exit 0 ;;
    *) echo "ssh $*" >> "$FAKE_LOG"; exit 0 ;;
esac
EOF
chmod +x "$W/bin/curl" "$W/bin/ssh"
export FAKE_TUNNEL_PID=$W/tunnel.pid

# el script bajo prueba, su biblioteca y un qemu-iso-stages.sh de relleno en un árbol temporal
mkdir -p "$W/lab/lib"
cp "$LAB_TOP/lab/pve-battery.sh" "$W/lab/" 2>/dev/null
cp "$LAB_TOP/lab/lib/pve.sh" "$W/lab/lib/"
cat > "$W/lab/qemu-iso-stages.sh" <<'EOF'
#!/bin/bash
# stub: records its arguments and PSTN, appends one line per suite like the real script
echo "stages $* PSTN=${PSTN-unset}" >> "$FAKE_LOG"
dir='' st='' bat='' tr=''
while [ $# -gt 0 ]; do
    case $1 in --run-dir) dir=$2 ;; --stages) st=$2 ;; --battery) bat=$2 ;; --tests-ref) tr=$2 ;; esac
    shift 2
done
printf 'tests-ref %s tlania-distro %040d tlaniaPBX %040d tlania-security none\n' "${tr:-gui=HEAD,battery=debian13}" 1 2 >> "$dir/stages.txt"
echo "battery source: tlaniaPBX debian13 0000000" >> "$dir/stages.txt"
for s in $st; do
    n=$s; [ "$s" = battery ] && n="battery ($bat)"
    if [ "${FAKE_STAGES_RC:-0}" = 0 ]; then echo "$n: PASS (RESUMEN 5/0/0) [1s]" >> "$dir/stages.txt"
    else echo "$n: FAIL rc=1 (RESUMEN 4/1/0) [1s]" >> "$dir/stages.txt"; fi
done
[ -z "${FAKE_KILL_PARENT:-}" ] || kill -TERM "$PPID"
exit "${FAKE_STAGES_RC:-0}"
EOF
chmod +x "$W/lab/qemu-iso-stages.sh"

# un directorio de ejecución como lo deja lab/iso-answers.sh, más el stages.txt de la instalación
R=$W/run
mkdir -p "$R/media"
for f in id_ed25519 root.pw admin.pw mariadb.pw known_hosts; do echo "x-$f" > "$R/$f"; done
echo 'TLANIA_ADMIN_PASSWORD=x' > "$R/media/firstboot.answers"
echo 'pages: PASS (install run) [9s]' > "$R/stages.txt"

reset() { : > "$FAKE_LOG"; rm -f "$FAKE_TUNNEL_PID"; }
battery() { bash "$W/lab/pve-battery.sh" "$@" > "$W/out" 2>&1; }
line() { grep -n -m1 -E "$1" "$FAKE_LOG" | cut -d: -f1; }

[ -f "$W/lab/pve-battery.sh" ] && ok "lab/pve-battery.sh exists" || bad "lab/pve-battery.sh exists"

# --- la protección de VMID: se rechaza antes de leer el archivo de entorno y antes de cualquier llamada de red ---
for v in 199 250 100 9000 020 abc ''; do
    reset
    battery "$v" --run-dir "$R" --pass 1; rc=$?
    if [ "$rc" != 0 ] && [ ! -s "$FAKE_LOG" ] && [ ! -e "$R/pass-1" ]; then ok "VMID '$v' refused before any API call"
    else bad "VMID '$v' refused before any API call (rc $rc: $(cat "$FAKE_LOG"))"; fi
done
reset
battery 206 --run-dir "$W/nope"; rc=$?
[ "$rc" != 0 ] && [ ! -s "$FAKE_LOG" ] && ok "missing run directory refused before any API call" || bad "missing run directory refused (rc $rc)"
reset
battery 206 --run-dir "$R" --stages 'setup 0;0'; rc=$?
[ "$rc" != 0 ] && [ ! -s "$FAKE_LOG" ] && ok "bad stage word refused before any API call" || bad "bad stage word refused (rc $rc)"

# --- primera pasada en verde ------------------------------------------------------------------------------
reset
battery 206 --run-dir "$R" --pass 1; rc=$?
P=$R/pass-1
[ "$rc" = 0 ] && ok "green pass: exit 0" || bad "green pass: exit 0 (rc $rc: $(cat "$W/out"))"
[ -r "$P/id_ed25519" ] && [ -r "$P/root.pw" ] && [ -r "$P/media/firstboot.answers" ] && ok "pass-1 holds a copy of the run directory" || bad "pass-1 holds a copy of the run directory"
[ "$(stat -c %a "$P")" = 700 ] && ok "pass-1 is 0700" || bad "pass-1 is 0700 ($(stat -c %a "$P"))"
[ "$(cat "$R/stages.txt")" = 'pages: PASS (install run) [9s]' ] && ok "the run directory's stages.txt is untouched" || bad "the run directory's stages.txt is untouched"
! grep -q 'install run' "$P/stages.txt" 2>/dev/null && ok "pass-1 starts a fresh stages.txt" || bad "pass-1 starts a fresh stages.txt"
grep -Eq "^stages --run-dir $P --ssh-port 28206 --stages battery --battery setup 00 01 02 03 04 05 06 11 10 09 PSTN=0$" "$FAKE_LOG" &&
    ok "stages: pass dir, port 28000+VMID, default battery stages, PSTN=0" || bad "stages call ($(grep '^stages' "$FAKE_LOG"))"
grep -Eq '^curl POST /nodes/testnode/qemu/206/snapshot/installed/rollback$' "$FAKE_LOG" && ok "rolls back to snapshot installed" || bad "rolls back to snapshot installed"
grep -Eq "^ssh-tunnel .*-N .*-L 127\.0\.0\.1:28206:127\.0\.0\.1:22 .*root@" "$FAKE_LOG" && ok "loopback tunnel to the guest's port 22" || bad "loopback tunnel ($(grep ssh-tunnel "$FAKE_LOG"))"
grep -Eq "^ssh-tunnel .*-i $P/id_ed25519 " "$FAKE_LOG" && ok "tunnel uses the run key" || bad "tunnel uses the run key"
grep -qx 'pve_ssh qm stop 206' "$FAKE_LOG" && ok "VM stopped through pve_ssh" || bad "VM stopped through pve_ssh"
# orden de llamadas: etiqueta de propietario, rollback, inicio, agente, túnel, etapas, detención
o_tag=$(line '^curl GET .*/qemu/206/config$'); o_rb=$(line 'rollback$'); o_st=$(line '/status/start$')
o_ag=$(line '/agent/ping$'); o_tu=$(line '^ssh-tunnel'); o_sg=$(line '^stages'); o_sp=$(line '^pve_ssh qm stop')
if [ -n "$o_tag" ] && [ -n "$o_sp" ] && [ "$o_tag" -lt "$o_rb" ] && [ "$o_rb" -lt "$o_st" ] && [ "$o_st" -lt "$o_ag" ] &&
    [ "$o_ag" -lt "$o_tu" ] && [ "$o_tu" -lt "$o_sg" ] && [ "$o_sg" -lt "$o_sp" ]; then
    ok "call order: tag, rollback, start, agent, tunnel, stages, stop"
else
    bad "call order ($o_tag $o_rb $o_st $o_ag $o_tu $o_sg $o_sp)"
fi
tp=$(cat "$FAKE_TUNNEL_PID" 2>/dev/null)
[ -n "$tp" ] && ! kill -0 "$tp" 2>/dev/null && ok "tunnel closed" || bad "tunnel closed (pid '$tp')"
grep -qx 'battery (setup 00 01 02 03 04 05 06 11 10 09): PASS (RESUMEN 5/0/0) \[1s\]' "$P/summary" && ok "summary has the stage line" || bad "summary has the stage line ($(cat "$P/summary" 2>/dev/null))"
grep -q 'battery source' "$P/summary" 2>/dev/null && bad "summary holds only stage lines" || ok "summary holds only stage lines"
[ "$(tail -1 "$P/summary" 2>/dev/null)" = 'result GREEN' ] && ok "summary ends with result GREEN" || bad "summary ends with result GREEN"
grep -q "$FAKE_ADDR" "$W/out" "$P/summary" && bad "guest address never printed" || ok "guest address never printed"
grep -q 'FAKE-SECRET-VALUE\|pve.invalid' "$W/out" && bad "no secret or host printed" || ok "no secret or host printed"

# --- directorios por pasada ----------------------------------------------------------------------
cp "$P/summary" "$W/summary-1"
reset
battery 206 --run-dir "$R" --stages "setup 05"; rc=$?
[ "$rc" = 0 ] && [ -f "$R/pass-2/summary" ] && ok "without --pass: the next free pass (pass-2)" || bad "without --pass: the next free pass (rc $rc)"
cmp -s "$W/summary-1" "$P/summary" && [ "$(grep -c ': PASS' "$P/stages.txt")" = 1 ] && ok "pass-1 untouched by pass 2" || bad "pass-1 untouched by pass 2"
grep -Eq "^stages --run-dir $R/pass-2 .*--battery setup 05 PSTN=0$" "$FAKE_LOG" && ok "--stages reaches the battery list" || bad "--stages reaches the battery list"
reset
battery 206 --run-dir "$R" --pass 1; rc=$?
[ "$rc" != 0 ] && [ ! -s "$FAKE_LOG" ] && ok "an existing pass directory is refused before any API call" || bad "an existing pass directory is refused (rc $rc)"

# --- un directorio de ejecución cuyo media/ se eliminó tras la instalación (los directorios de ejecución del laboratorio conservan solo los
# archivos de contraseñas): la pasada reconstruye media/firstboot.answers como lab/iso-answers.sh -----------
R2=$W/run-nomedia
mkdir -p "$R2"
for f in id_ed25519 root.pw known_hosts; do echo "x-$f" > "$R2/$f"; done
printf 'adm-pw' > "$R2/admin.pw"; printf 'db-pw' > "$R2/mariadb.pw"
reset
battery 206 --run-dir "$R2" --pass 1; rc=$?
[ "$rc" = 0 ] && ok "run dir without media/: green pass" || bad "run dir without media/: green pass (rc $rc: $(cat "$W/out"))"
[ "$(cat "$R2/pass-1/media/firstboot.answers" 2>/dev/null)" = "$(printf 'TLANIA_MARIADB_PASSWORD=db-pw\nTLANIA_ADMIN_PASSWORD=adm-pw')" ] &&
    ok "run dir without media/: firstboot.answers rebuilt from the password files" || bad "run dir without media/: firstboot.answers rebuilt ($(cat "$R2/pass-1/media/firstboot.answers" 2>&1))"
[ "$(stat -c %a "$R2/pass-1/media/firstboot.answers" 2>/dev/null)" = 600 ] && ok "rebuilt firstboot.answers is 0600" || bad "rebuilt firstboot.answers is 0600"
[ ! -e "$R2/media" ] && ok "run dir without media/: the run directory is not written" || bad "run dir without media/: the run directory is not written"
rm "$R2/mariadb.pw"
reset
battery 206 --run-dir "$R2" --pass 2; rc=$?
[ "$rc" = 2 ] && [ ! -s "$FAKE_LOG" ] && [ ! -e "$R2/pass-2" ] && ok "no media/ and no mariadb.pw: refused before any API call" || bad "no media/ and no mariadb.pw: refused (rc $rc)"

# --- el agente de invitado responde antes de que la red esté activa: se consulta la dirección -------------------
reset
echo 2 > "$W/noaddr"
FAKE_NOADDR=$W/noaddr battery 206 --run-dir "$R" --pass 6; rc=$?
[ "$rc" = 0 ] && ok "address not ready at the first query: still a green pass" || bad "address not ready at the first query: green pass (rc $rc: $(cat "$W/out"))"
[ "$(grep -c 'network-get-interfaces$' "$FAKE_LOG")" = 3 ] && ok "address polled until the guest reports one" || bad "address polled ($(grep -c 'network-get-interfaces$' "$FAKE_LOG") queries)"
reset
echo 1000 > "$W/noaddr"
FAKE_NOADDR=$W/noaddr LAB_ADDR_TIMEOUT=2 battery 206 --run-dir "$R" --pass 7; rc=$?
[ "$rc" = 1 ] && grep -q '^no guest address$' "$R/pass-7/summary" 2>/dev/null && ok "no address within LAB_ADDR_TIMEOUT: RED" || bad "no address within LAB_ADDR_TIMEOUT: RED (rc $rc)"
grep -qx 'pve_ssh qm stop 206' "$FAKE_LOG" && ok "no address: VM still stopped" || bad "no address: VM still stopped"

# --- Asterisk responde solo tras el arranque: las suites lo esperan (observado en ejecuciones anteriores,
# "Unable to connect to remote asterisk" justo después del rollback) -----------------------
reset
battery 206 --run-dir "$R" --pass 8; rc=$?
o_ssh=$(line '^ssh .* true$'); o_ast=$(line '^ssh-asterisk '); o_tu=$(line '^ssh-tunnel'); o_sg=$(line '^stages')
if [ "$rc" = 0 ] && [ -n "$o_ssh" ] && [ -n "$o_ast" ] && [ -n "$o_tu" ] && [ "$o_ssh" -lt "$o_ast" ] && [ "$o_ast" -lt "$o_tu" ] &&
    [ "$o_tu" -lt "$o_sg" ]; then
    ok "Asterisk probed after SSH answers and before the tunnel and the suites"
else
    bad "Asterisk probed after SSH, before the suites (rc $rc: $o_ssh $o_ast $o_tu $o_sg)"
fi
grep -Eq "^ssh-asterisk .*-i $R/pass-8/id_ed25519 .*root@.* asterisk -rx 'core show version'" "$FAKE_LOG" &&
    ok "the probe runs asterisk -rx 'core show version' as root with the run key" || bad "the probe command ($(grep '^ssh-asterisk' "$FAKE_LOG"))"
reset
echo 3 > "$W/astdown"
FAKE_AST_DOWN=$W/astdown battery 206 --run-dir "$R" --pass 9; rc=$?
[ "$rc" = 0 ] && ok "Asterisk not up at the first probes: still a green pass" || bad "Asterisk not up at the first probes: green pass (rc $rc: $(cat "$W/out"))"
[ "$(grep -c '^ssh-asterisk ' "$FAKE_LOG")" = 4 ] && ok "Asterisk polled until it answers" || bad "Asterisk polled ($(grep -c '^ssh-asterisk ' "$FAKE_LOG") probes)"
o_last=$(grep -n '^ssh-asterisk ' "$FAKE_LOG" | tail -1 | cut -d: -f1); o_sg=$(line '^stages')
[ -n "$o_sg" ] && [ "$o_last" -lt "$o_sg" ] && ok "the suites start only after Asterisk answered" || bad "the suites start only after Asterisk answered ($o_last $o_sg)"
reset
echo 1000 > "$W/astdown"
FAKE_AST_DOWN=$W/astdown LAB_ASTERISK_TIMEOUT=3 battery 206 --run-dir "$R" --pass 10; rc=$?
[ "$rc" = 1 ] && grep -q '^Asterisk not answering on the guest$' "$R/pass-10/summary" 2>/dev/null &&
    [ "$(tail -1 "$R/pass-10/summary")" = 'result RED' ] && ok "Asterisk down within LAB_ASTERISK_TIMEOUT: RED" || bad "Asterisk down within LAB_ASTERISK_TIMEOUT: RED (rc $rc: $(cat "$R/pass-10/summary" 2>&1))"
n=$(grep -c '^ssh-asterisk ' "$FAKE_LOG")
[ "$n" -ge 1 ] && [ "$n" -le 4 ] && ok "Asterisk wait is bounded ($n probes)" || bad "Asterisk wait is bounded ($n probes)"
grep -q '^stages\|^ssh-tunnel' "$FAKE_LOG" && bad "Asterisk down: no tunnel, no suites" || ok "Asterisk down: no tunnel, no suites"
grep -qx 'pve_ssh qm stop 206' "$FAKE_LOG" && ok "Asterisk down: VM still stopped" || bad "Asterisk down: VM still stopped"
grep -q "$FAKE_ADDR" "$W/out" "$R/pass-10/summary" && bad "Asterisk down: guest address never printed" || ok "Asterisk down: guest address never printed"

# --- una etapa en rojo -------------------------------------------------------------------------------
reset
FAKE_STAGES_RC=1 battery 206 --run-dir "$R" --pass 3; rc=$?
[ "$rc" = 1 ] && ok "red stage: exit 1" || bad "red stage: exit 1 (rc $rc)"
[ "$(tail -1 "$R/pass-3/summary" 2>/dev/null)" = 'result RED' ] && ok "red stage: result RED" || bad "red stage: result RED"
grep -q ': FAIL' "$R/pass-3/summary" && ok "red stage: the FAIL line is in the summary" || bad "red stage: the FAIL line is in the summary"
grep -qx 'pve_ssh qm stop 206' "$FAKE_LOG" && ok "red stage: VM still stopped" || bad "red stage: VM still stopped"
tp=$(cat "$FAKE_TUNNEL_PID" 2>/dev/null)
[ -n "$tp" ] && ! kill -0 "$tp" 2>/dev/null && ok "red stage: tunnel closed" || bad "red stage: tunnel closed"

# --- terminado durante las etapas: el trap cierra el túnel --------------------------------------
reset
FAKE_KILL_PARENT=1 battery 206 --run-dir "$R" --pass 4; rc=$?
tp=$(cat "$FAKE_TUNNEL_PID" 2>/dev/null)
[ "$rc" != 0 ] && ok "terminated: non-zero exit" || bad "terminated: non-zero exit"
[ -n "$tp" ] && ! kill -0 "$tp" 2>/dev/null && ok "terminated: tunnel closed by the trap" || bad "terminated: tunnel closed by the trap (pid '$tp')"

# --- un fallo de API antes de las etapas: RED, sin etapas, sin túnel residual ---------------------------
reset
FAKE_CURL_CODE=500 battery 206 --run-dir "$R" --pass 5; rc=$?
[ "$rc" = 1 ] && [ "$(tail -1 "$R/pass-5/summary" 2>/dev/null)" = 'result RED' ] && ok "API failure: result RED, exit 1" || bad "API failure: result RED, exit 1 (rc $rc)"
grep -q '^stages\|^ssh-tunnel' "$FAKE_LOG" && bad "API failure: no tunnel, no stages" || ok "API failure: no tunnel, no stages"

# --- --tests-ref / TLANIA_TESTS_REF: se pasa a las etapas, se registra en el resumen -------------
TREF=tlania-0.1.0-alpha.3-rc1
grep -q '^tests-ref gui=HEAD,battery=debian13 ' "$R/pass-1/summary" && ok "default: the summary records the default sources" ||
    bad "default: the summary records the default sources ($(cat "$R/pass-1/summary"))"
reset
battery 206 --run-dir "$R" --pass 16 --tests-ref "$TREF"; rc=$?
[ "$rc" = 0 ] && grep -Eq "^stages --run-dir $R/pass-16 --ssh-port 28206 --stages battery --battery setup 00 01 02 03 04 05 06 11 10 09 --tests-ref $TREF PSTN=0$" "$FAKE_LOG" &&
    ok "--tests-ref: passed to qemu-iso-stages.sh" || bad "--tests-ref passed (rc $rc: $(grep '^stages' "$FAKE_LOG"))"
grep -q "^tests-ref $TREF tlania-distro " "$R/pass-16/summary" && ok "--tests-ref: the summary records the revision" || bad "--tests-ref recorded ($(cat "$R/pass-16/summary"))"
reset
TLANIA_TESTS_REF=$TREF battery 206 --run-dir "$R" --pass 27; rc=$?
[ "$rc" = 0 ] && grep -Eq -- "--tests-ref $TREF PSTN=0$" "$FAKE_LOG" && ok "TLANIA_TESTS_REF: passed as --tests-ref" || bad "TLANIA_TESTS_REF ($(grep '^stages' "$FAKE_LOG"))"
for r in '-x' 'a..b' 'a b' ''; do
    reset
    battery 206 --run-dir "$R" --pass 18 --tests-ref "$r"; rc=$?
    [ "$rc" = 2 ] && [ ! -s "$FAKE_LOG" ] && [ ! -e "$R/pass-18" ] && ok "--tests-ref '$r' refused before any API call" || bad "--tests-ref '$r' refused (rc $rc)"
done

# --- ShellCheck (la imagen de CI lo tiene) ------------------------------------------------------------
if command -v shellcheck >/dev/null; then
    shellcheck -x -P "$LAB_TOP" -S info "$LAB_TOP/lab/pve-battery.sh" "$LAB_TOP/lab/lib/pve.sh" "$LAB_TOP/lab/tests/pve_battery_test.sh" &&
        ok "shellcheck clean" || bad "shellcheck clean"
else
    echo "note - shellcheck not installed here; the CI image (tlania/ci-deb13) runs it"
fi

summary
