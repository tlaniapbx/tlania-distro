#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# shellcheck disable=SC2015,SC2016  # ok/bad always return 0; literal patterns in fixtures
# lab/pve-egress.sh (0 consultas DNS a dominios de terceros durante la batería, con una
# consulta de control) con herramientas de red falsas: una copia del script, de lab/lib/pve.sh, de
# lab/lib/from-zero-stages.sh (fz_dns_names, fz_egress_check), de la lista de permitidos y un
# lab/qemu-iso-stages.sh de relleno se ejecutan en un árbol temporal. curl responde por ruta de API; ssh hace de invitado:
# registra cada comando remoto y responde el inicio del sniffer, la verificación de listo, las consultas
# de control, la detención y la descarga de la captura (FAKE_CAPTURE). No contacta a ningún host.
set -u
# shellcheck source=lab/tests/lib.sh
. "$(dirname "$0")/lib.sh"
for t in jq python3; do
    if ! command -v "$t" >/dev/null; then
        bad "$t available"
        summary
        exit 1
    fi
done

W=$(mktemp -d)
trap 'rm -rf "$W"' EXIT
export FAKE_LOG=$W/calls.log
PATH=$(fake_bin "$W"):$PATH
fake_env "$W/pve.env"
export TLANIA_PVE_ENV=$W/pve.env LAB_POLL_INTERVAL=0 LAB_TUNNEL_SETTLE=0 LAB_SNIFF_READY_TIMEOUT=2
# una dirección de invitado de rango de documentación, construida en tiempo de ejecución (sin direcciones literales en lab/tests)
FAKE_ADDR=$(printf '%s.%s.%s.%s' 192 0 2 77)
export FAKE_ADDR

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
upid='UPID:testnode:0000ABCD:0000ABCD:0000ABCD:qmtask:204:root@pam:'
case "$m $p" in
    "GET "*/config) body='{"data":{"tags":"tlania-test"}}' ;;
    "GET "*/tasks/*/status) body='{"data":{"status":"stopped","exitstatus":"OK"}}' ;;
    "GET "*/status/current) body='{"data":{"status":"stopped"}}' ;;
    "POST "*/rollback | "POST "*/status/start) body="{\"data\":\"$upid\"}" ;;
    "POST "*/agent/ping) body='{"data":{}}' ;;
    "GET "*/agent/network-get-interfaces)
        body="{\"data\":{\"result\":[{\"name\":\"ens18\",\"ip-addresses\":[{\"ip-address-type\":\"ipv4\",\"ip-address\":\"$FAKE_ADDR\"}]}]}}" ;;
    *) body='{"data":null}' ;;
esac
printf '%s\n%s' "$body" "${FAKE_CURL_CODE:-200}"
EOF
# ssh: el túnel (-N) sigue vivo; los comandos remotos se registran por su primera palabra de interés
cat > "$W/bin/ssh" <<'EOF'
#!/bin/bash
case " $* " in
    *" -N "*) echo "ssh-tunnel $*" >> "$FAKE_LOG"; echo $$ > "$FAKE_TUNNEL_PID"; exec sleep 30 ;;
esac
cmd=${!#}
case $cmd in
    *"cat > "*sniff.py*) cat > "$FAKE_SNIFFER"; echo "guest upload-sniffer" >> "$FAKE_LOG" ;;
    *nohup*sniff.py*) echo "guest start-sniffer" >> "$FAKE_LOG" ;;
    *"# ready"*) echo "guest ready-check" >> "$FAKE_LOG"; [ -z "${FAKE_NOT_READY:-}" ] || exit 1 ;;
    *start.tlania-egress-control*) echo "guest control-start" >> "$FAKE_LOG" ;;
    *end.tlania-egress-control*) echo "guest control-end" >> "$FAKE_LOG" ;;
    *"kill "*) echo "guest stop-sniffer" >> "$FAKE_LOG" ;;
    *"cat /run/tlania-egress/dns.txt"*) echo "guest fetch" >> "$FAKE_LOG"; cat "$FAKE_CAPTURE" ;;
    *hostname*) echo "guest hostname" >> "$FAKE_LOG"; printf 'tlania204\ntlania204.localdomain\n' ;;
    *) echo "ssh $*" >> "$FAKE_LOG" ;;
esac
exit 0
EOF
chmod +x "$W/bin/curl" "$W/bin/ssh"
export FAKE_TUNNEL_PID=$W/tunnel.pid FAKE_SNIFFER=$W/uploaded-sniff.py FAKE_CAPTURE=$W/capture.txt

mkdir -p "$W/lab/lib"
cp "$LAB_TOP/lab/pve-egress.sh" "$W/lab/" 2>/dev/null
cp "$LAB_TOP/lab/lib/pve.sh" "$LAB_TOP/lab/lib/from-zero-stages.sh" "$W/lab/lib/"
cp "$LAB_TOP"/lab/egress-allow*.txt "$W/lab/"
cat > "$W/lab/qemu-iso-stages.sh" <<'EOF'
#!/bin/bash
echo "stages $* PSTN=${PSTN-unset}" >> "$FAKE_LOG"
dir='' st='' bat='' tr=''
while [ $# -gt 0 ]; do
    case $1 in --run-dir) dir=$2 ;; --stages) st=$2 ;; --battery) bat=$2 ;; --tests-ref) tr=$2 ;; esac
    shift 2
done
printf 'tests-ref %s tlania-distro %040d tlaniaPBX %040d tlania-security none\n' "${tr:-gui=HEAD,battery=debian13}" 1 2 >> "$dir/stages.txt"
for s in $st; do
    n=$s; [ "$s" = battery ] && n="battery ($bat)"
    if [ "${FAKE_STAGES_RC:-0}" = 0 ]; then echo "$n: PASS (RESUMEN 5/0/0) [1s]" >> "$dir/stages.txt"
    else echo "$n: FAIL rc=1 (RESUMEN 4/1/0) [1s]" >> "$dir/stages.txt"; fi
done
exit "${FAKE_STAGES_RC:-0}"
EOF
chmod +x "$W/lab/qemu-iso-stages.sh"

R=$W/run
mkdir -p "$R/media"
for f in id_ed25519 root.pw admin.pw mariadb.pw known_hosts; do echo "x-$f" > "$R/$f"; done
echo 'TLANIA_ADMIN_PASSWORD=x' > "$R/media/firstboot.answers"

# líneas de captura en el formato del sniffer (estilo tcpdump -n: "<hora> <proto> <id>+ <TYPE>? <name>.")
q() { printf '1700000000.000001 udp 4242+ %s? %s.\n' "$1" "$2"; }
PRIV_PTR=$(printf '%s.%s.%s.%s.in-addr.arpa' 9 1 168 192)
PUB_PTR=$(printf '%s.%s.%s.%s.in-addr.arpa' 8 8 8 8)
clean_capture() {
    echo '# ready'
    q A start.tlania-egress-control.invalid
    q A deb.debian.org
    q AAAA deb.debian.org
    q SRV _http._tcp.deb.debian.org
    q A security.debian.org
    q A tlaniapbx.github.io
    q PTR "$PRIV_PTR"
    q A tlania204.localdomain
    q A end.tlania-egress-control.invalid
}

reset() { : > "$FAKE_LOG"; rm -f "$FAKE_TUNNEL_PID" "$R/egress.txt"; rm -rf "$R/egress"; }
egress() { bash "$W/lab/pve-egress.sh" "$@" > "$W/out" 2>&1; }
line() { grep -n -m1 -E "$1" "$FAKE_LOG" | cut -d: -f1; }
E=$R/egress.txt

[ -f "$W/lab/pve-egress.sh" ] && ok "lab/pve-egress.sh exists" || bad "lab/pve-egress.sh exists"
[ -f "$LAB_TOP/lab/egress-allow-t19.3.txt" ] && ok "lab/egress-allow-t19.3.txt exists" || bad "lab/egress-allow-t19.3.txt exists"
! grep -Eiq '^[^#]*(issabel|ipwhois|patreon)' "$LAB_TOP/lab/egress-allow-t19.3.txt" 2>/dev/null &&
    ok "the egress allow list names no issabel.* or third party" || bad "the egress allow list names no issabel.* or third party"

# --- la protección de VMID y las verificaciones de uso: se rechaza antes de cualquier llamada ------------------------------
for v in 199 250 100 9000 020 abc ''; do
    reset
    egress "$v" --run-dir "$R"; rc=$?
    if [ "$rc" = 2 ] && [ ! -s "$FAKE_LOG" ] && [ ! -e "$R/egress" ] && [ ! -e "$E" ]; then ok "VMID '$v' refused before any call"
    else bad "VMID '$v' refused before any call (rc $rc: $(cat "$FAKE_LOG"))"; fi
done
reset
egress 204 --run-dir "$W/nope"; rc=$?
[ "$rc" = 2 ] && [ ! -s "$FAKE_LOG" ] && ok "missing run directory refused" || bad "missing run directory refused (rc $rc)"
reset
egress 204 --run-dir "$R" --stages 'setup 0;0'; rc=$?
[ "$rc" = 2 ] && [ ! -s "$FAKE_LOG" ] && ok "bad stage word refused" || bad "bad stage word refused (rc $rc)"
reset
egress 204 --run-dir "$R" --allow "$W/none.txt"; rc=$?
[ "$rc" = 2 ] && [ ! -s "$FAKE_LOG" ] && ok "unreadable allow list refused" || bad "unreadable allow list refused (rc $rc)"
reset
echo old > "$E"
egress 204 --run-dir "$R"; rc=$?
[ "$rc" = 2 ] && [ ! -s "$FAKE_LOG" ] && [ "$(cat "$E")" = old ] && ok "an existing egress.txt is never overwritten" || bad "an existing egress.txt is never overwritten (rc $rc)"

# --- captura limpia: PASS ----------------------------------------------------------------------
reset
clean_capture > "$FAKE_CAPTURE"
egress 204 --run-dir "$R"; rc=$?
[ "$rc" = 0 ] && ok "clean capture, green battery: exit 0" || bad "clean capture: exit 0 (rc $rc: $(cat "$W/out"))"
grep -qx 'vmid 204' "$E" 2>/dev/null && ok "egress.txt names the VMID" || bad "egress.txt names the VMID ($(cat "$E" 2>&1))"
grep -qx 'snapshot installed' "$E" 2>/dev/null && ok "egress.txt names the snapshot" || bad "egress.txt names the snapshot"
grep -qx 'control start.tlania-egress-control.invalid seen' "$E" && grep -qx 'control end.tlania-egress-control.invalid seen' "$E" &&
    ok "both control queries reported as seen" || bad "control queries reported ($(grep '^control' "$E"))"
grep -qx 'name deb.debian.org allowed' "$E" && grep -qx 'name tlaniapbx.github.io allowed' "$E" &&
    grep -qx 'name _http._tcp.deb.debian.org allowed' "$E" && ok "Debian mirrors and the Tlania repository allowed" || bad "allowed names ($(grep '^name' "$E"))"
grep -qx 'name tlania204.localdomain own-host' "$E" && ok "the guest's own name is own-host" || bad "own host name ($(grep '^name' "$E"))"
! grep -q 'in-addr.arpa' "$E" "$W/out" && grep -qx 'local-reverse 1' "$E" &&
    ok "private reverse lookups counted, never printed" || bad "private reverse lookups ($(grep -i 'reverse\|arpa' "$E" "$W/out"))"
grep -qx 'outside 0' "$E" && ok "outside 0" || bad "outside 0 ($(grep '^outside' "$E"))"
grep -qx 'battery GREEN' "$E" && ok "battery result recorded" || bad "battery result recorded"
grep -q '^battery (setup 00 01 02 03 04 05 06 11 10 09): PASS' "$E" && ok "battery stage lines copied" || bad "battery stage lines copied"
[ "$(tail -1 "$E")" = 'result PASS' ] && ok "egress.txt ends with result PASS" || bad "egress.txt ends with result PASS ($(tail -1 "$E"))"
[ -s "$R/egress/dns-capture.txt" ] && [ -s "$R/egress/dns-names.txt" ] && ok "raw capture and names kept in DIR/egress" || bad "raw capture and names kept"
[ "$(stat -c %a "$R/egress")" = 700 ] && ok "DIR/egress is 0700" || bad "DIR/egress is 0700"
grep -Eq "^stages --run-dir $R/egress --ssh-port 28204 --stages battery --battery setup 00 01 02 03 04 05 06 11 10 09 PSTN=0$" "$FAKE_LOG" &&
    ok "battery through 28000+VMID with PSTN=0" || bad "stages call ($(grep '^stages' "$FAKE_LOG"))"
grep -Eq '^curl POST /nodes/testnode/qemu/204/snapshot/installed/rollback$' "$FAKE_LOG" && ok "rolls back to installed" || bad "rolls back to installed"
grep -qx 'pve_ssh qm stop 204' "$FAKE_LOG" && ok "VM stopped" || bad "VM stopped"
cmp -s "$FAKE_SNIFFER" <(bash "$W/lab/pve-egress.sh" --print-sniffer) && ok "the guest gets the --print-sniffer program" || bad "the guest gets the --print-sniffer program"
o_rb=$(line 'rollback$'); o_up=$(line '^guest upload-sniffer'); o_ss=$(line '^guest start-sniffer'); o_rd=$(line '^guest ready-check')
o_c1=$(line '^guest control-start'); o_sg=$(line '^stages'); o_c2=$(line '^guest control-end'); o_k=$(line '^guest stop-sniffer')
o_f=$(line '^guest fetch'); o_sp=$(line '^pve_ssh qm stop')
if [ -n "$o_rb" ] && [ -n "$o_sp" ] && [ -n "$o_f" ] && [ "$o_rb" -lt "$o_up" ] && [ "$o_up" -lt "$o_ss" ] && [ "$o_ss" -lt "$o_rd" ] &&
    [ "$o_rd" -lt "$o_c1" ] && [ "$o_c1" -lt "$o_sg" ] && [ "$o_sg" -lt "$o_c2" ] && [ "$o_c2" -lt "$o_k" ] &&
    [ "$o_k" -lt "$o_f" ] && [ "$o_f" -lt "$o_sp" ]; then
    ok "order: rollback, sniffer up, ready, control, battery, control, stop, fetch, VM stop"
else
    bad "order ($o_rb $o_up $o_ss $o_rd $o_c1 $o_sg $o_c2 $o_k $o_f $o_sp)"
fi
tp=$(cat "$FAKE_TUNNEL_PID" 2>/dev/null)
[ -n "$tp" ] && ! kill -0 "$tp" 2>/dev/null && ok "tunnel closed" || bad "tunnel closed (pid '$tp')"
grep -q "$FAKE_ADDR" "$W/out" "$E" && bad "guest address never printed" || ok "guest address never printed"
grep -q 'FAKE-SECRET-VALUE\|pve.invalid' "$W/out" "$E" && bad "no secret or host printed" || ok "no secret or host printed"

# --- nombres de terceros: FAIL --------------------------------------------------------
reset
{ clean_capture; q A news.issabel.org; q AAAA ipwhois.app; q PTR "$PUB_PTR"; q TYPE65 www.patreon.com; } > "$FAKE_CAPTURE"
egress 204 --run-dir "$R"; rc=$?
[ "$rc" = 1 ] && [ "$(tail -1 "$E")" = 'result FAIL' ] && ok "names outside the list: result FAIL, exit 1" || bad "outside names: FAIL (rc $rc)"
grep -qx 'name news.issabel.org OUTSIDE' "$E" && grep -qx 'name ipwhois.app OUTSIDE' "$E" &&
    grep -qx 'name www.patreon.com OUTSIDE' "$E" && ok "issabel.*, third parties and unknown types named OUTSIDE" || bad "OUTSIDE names ($(grep OUTSIDE "$E"))"
grep -qx "name $PUB_PTR OUTSIDE" "$E" && ok "a public reverse lookup is OUTSIDE" || bad "public reverse lookup OUTSIDE"
grep -qx 'outside 4' "$E" && ok "outside 4" || bad "outside 4 ($(grep '^outside' "$E"))"

# --- falta la consulta de control: la captura no está comprobada -------------------------------------
reset
clean_capture | grep -v 'end.tlania-egress-control' > "$FAKE_CAPTURE"
egress 204 --run-dir "$R"; rc=$?
[ "$rc" = 1 ] && [ "$(tail -1 "$E")" = 'result FAIL' ] && grep -qx 'control end.tlania-egress-control.invalid missing' "$E" &&
    ok "a missing control query fails the run" || bad "missing control query fails (rc $rc: $(grep '^control\|^result' "$E" 2>&1))"

# --- una captura vacía (ninguna consulta, ni siquiera las de control): FAIL, nunca una salida silenciosa -----
reset
echo '# ready' > "$FAKE_CAPTURE"
egress 204 --run-dir "$R"; rc=$?
[ "$rc" = 1 ] && [ "$(tail -1 "$E" 2>/dev/null)" = 'result FAIL' ] && grep -qx 'queries 0' "$E" &&
    grep -qx 'control start.tlania-egress-control.invalid missing' "$E" && ok "empty capture: result FAIL, queries 0" || bad "empty capture (rc $rc: $(cat "$E" 2>&1))"

# --- el sniffer nunca está listo: RED antes de la batería, VM detenida -------------------------------
reset
clean_capture > "$FAKE_CAPTURE"
FAKE_NOT_READY=1 egress 204 --run-dir "$R"; rc=$?
[ "$rc" = 1 ] && [ "$(tail -1 "$E" 2>/dev/null)" = 'result FAIL' ] && grep -q '^note capture did not start' "$E" &&
    ok "sniffer not ready: result FAIL with the reason" || bad "sniffer not ready (rc $rc: $(cat "$E" 2>&1))"
grep -q '^stages' "$FAKE_LOG" && bad "sniffer not ready: no battery" || ok "sniffer not ready: no battery"
grep -qx 'pve_ssh qm stop 204' "$FAKE_LOG" && ok "sniffer not ready: VM stopped" || bad "sniffer not ready: VM stopped"
grep -qx 'vmid 204' "$E" && grep -qx 'snapshot installed' "$E" && ok "a failed run still names VMID and snapshot" || bad "failed run names VMID and snapshot"

# --- una batería en rojo con una captura limpia: egress PASS registrado, exit 1 -------------------------
reset
FAKE_STAGES_RC=1 egress 204 --run-dir "$R"; rc=$?
[ "$rc" = 1 ] && grep -qx 'battery RED' "$E" && [ "$(tail -1 "$E")" = 'result PASS' ] &&
    ok "red battery: egress result still PASS, battery RED, exit 1" || bad "red battery (rc $rc: $(cat "$E" 2>&1))"
grep -qx 'guest fetch' "$FAKE_LOG" && ok "red battery: capture still fetched" || bad "red battery: capture still fetched"

# --- el programa del invitado: extrae consultas DNS de tramas crudas (IPv4/IPv6, UDP/TCP) ----------------
bash "$W/lab/pve-egress.sh" --print-sniffer > "$W/sniff.py"
python3 - "$W/sniff.py" > "$W/frames.hex" <<'EOF'
import struct, sys
def qname(n):
    return b''.join(bytes([len(l)]) + l.encode() for l in n.split('.')) + b'\0'
def dns(name, qtype, resp=False):
    flags = 0x8180 if resp else 0x0100
    return struct.pack('!HHHHHH', 0x1234, flags, 1, 0, 0, 0) + qname(name) + struct.pack('!HH', qtype, 1)
def udp(payload, dport=53):
    return struct.pack('!HHHH', 40000, dport, 8 + len(payload), 0) + payload
def tcp(payload, dport=53):
    return struct.pack('!HHIIBBHHH', 40001, dport, 1, 0, 5 << 4, 0x18, 512, 0, 0) + struct.pack('!H', len(payload)) + payload
def v4(proto, l4):
    return b'\0' * 12 + b'\x08\x00' + struct.pack('!BBHHHBBH4s4s', 0x45, 0, 20 + len(l4), 0, 0, 64, proto, 0, bytes(4), bytes(4)) + l4
def v6(nh, l4):
    return b'\0' * 12 + b'\x86\xdd' + struct.pack('!IHBB16s16s', 6 << 28, len(l4), nh, 64, bytes(16), bytes(16)) + l4
for f in (v4(17, udp(dns('deb.debian.org', 1))), v6(17, udp(dns('security.debian.org', 28))),
          v4(6, tcp(dns('tlaniapbx.github.io', 1))), v4(17, udp(dns('x.example', 65534))),
          v4(17, udp(dns('reply.example', 1, resp=True))), v4(17, udp(dns('other.example', 1), dport=5353)),
          b'\x01\x02'):
    print(f.hex())
EOF
python3 "$W/sniff.py" --parse-hex < "$W/frames.hex" > "$W/parsed.txt" 2>"$W/parsed.err"; rc=$?
[ "$rc" = 0 ] && ok "sniffer --parse-hex runs" || bad "sniffer --parse-hex runs (rc $rc: $(cat "$W/parsed.err"))"
grep -Eq ' udp [0-9]+\+ A\? deb\.debian\.org\.$' "$W/parsed.txt" && ok "IPv4 UDP A query parsed" || bad "IPv4 UDP A query ($(cat "$W/parsed.txt"))"
grep -Eq ' udp [0-9]+\+ AAAA\? security\.debian\.org\.$' "$W/parsed.txt" && ok "IPv6 UDP AAAA query parsed" || bad "IPv6 UDP AAAA query"
grep -Eq ' tcp [0-9]+\+ A\? tlaniapbx\.github\.io\.$' "$W/parsed.txt" && ok "TCP query parsed" || bad "TCP query"
grep -Eq ' TYPE65534\? x\.example\.$' "$W/parsed.txt" && ok "unknown query type kept as TYPEn" || bad "unknown query type"
! grep -q 'reply.example\|other.example' "$W/parsed.txt" && ok "answers and other ports ignored" || bad "answers and other ports ignored"
[ "$(wc -l < "$W/parsed.txt")" = 4 ] && ok "one line per query, junk frame ignored" || bad "one line per query ($(wc -l < "$W/parsed.txt"))"

# --- --tests-ref / TLANIA_TESTS_REF: se pasa a las etapas, se registra en egress.txt --------------
TREF=tlania-0.1.0-alpha.3-rc1
reset
egress 204 --run-dir "$R"; rc=$?
grep -q '^tests-ref gui=HEAD,battery=debian13 ' "$E" && ! grep -q -- '--tests-ref' "$FAKE_LOG" &&
    ok "default: no --tests-ref passed, the default sources recorded" || bad "default sources ($(grep '^stages' "$FAKE_LOG"))"
reset
egress 204 --run-dir "$R" --tests-ref "$TREF"; rc=$?
grep -Eq -- "^stages .* --tests-ref $TREF PSTN=0$" "$FAKE_LOG" && grep -q "^tests-ref $TREF tlania-distro " "$E" &&
    ok "--tests-ref: passed to qemu-iso-stages.sh and recorded in egress.txt" || bad "--tests-ref (rc $rc: $(grep '^stages' "$FAKE_LOG"); $(cat "$E" 2>/dev/null))"
reset
TLANIA_TESTS_REF=$TREF egress 204 --run-dir "$R"; rc=$?
grep -Eq -- "--tests-ref $TREF PSTN=0$" "$FAKE_LOG" && ok "TLANIA_TESTS_REF: passed as --tests-ref" || bad "TLANIA_TESTS_REF ($(grep '^stages' "$FAKE_LOG"))"
for r in '-x' 'a..b' ''; do
    reset
    egress 204 --run-dir "$R" --tests-ref "$r"; rc=$?
    [ "$rc" = 2 ] && [ ! -s "$FAKE_LOG" ] && [ ! -e "$E" ] && ok "--tests-ref '$r' refused before any API call" || bad "--tests-ref '$r' refused (rc $rc)"
done

if command -v shellcheck >/dev/null; then
    shellcheck -x -P "$LAB_TOP" -S info "$LAB_TOP/lab/pve-egress.sh" "$LAB_TOP/lab/tests/pve_egress_test.sh" &&
        ok "shellcheck clean" || bad "shellcheck clean"
else
    echo "note - shellcheck not installed here; the CI image (tlania/ci-deb13) runs it"
fi

summary
