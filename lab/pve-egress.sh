#!/usr/bin/env bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# Verificación de salida DNS de un invitado de laboratorio instalado durante la batería.
#
#   lab/pve-egress.sh VMID --run-dir DIR [--suites "battery"]
#                     [--stages "setup 00 01 02 03 04 05 06 11 10 09"] [--allow FILE]
#                     [--tests-ref REF]
#   lab/pve-egress.sh --print-sniffer      el programa del invitado (abajo), para revisión
#
# DIR es el directorio de ejecución de la instalación (lab/iso-answers.sh, luego lab/pve-iso-install.sh
# --snapshot installed). Pasos:
#   1 guard     VMID 200-249 (lab_vmid_ok) y toda verificación de uso, antes de cualquier llamada
#   2 work dir  DIR/egress/ (0700, no debe existir; DIR/egress.txt tampoco debe existir) recibe una
#               copia de las entradas del directorio de ejecución, como lab/pve-battery.sh crea un directorio de pasada
#   3 rollback  etiqueta de propietario, reversión a `installed`, inicio, agente de invitado, IPv4 del invitado (guardada en una
#               variable, nunca impresa), SSH con la llave de la ejecución
#   4 capture   en el invitado, nunca en el puente del host (así no se ve el tráfico de otra VM y no se
#               necesita ninguna credencial nueva): un sniffer python3 AF_PACKET (root) escribe una línea
#               por cada consulta DNS saliente (puerto UDP/TCP 53, IPv4/IPv6, todas las interfaces) en la
#               forma de texto de `tcpdump -n`; la ejecución espera su línea `# ready`, y luego hace la
#               consulta de control start.tlania-egress-control.invalid
#   5 battery   túnel SSH 127.0.0.1:(28000+VMID), lab/qemu-iso-stages.sh --run-dir DIR/egress
#               --stages SUITES --battery STAGES con PSTN=0; --tests-ref REF (por omisión
#               TLANIA_TESTS_REF; sin definir: las suites GUI en HEAD, la batería en debian13) toma
#               cada suite de esa revisión (la etiqueta rc)
#   6 report    consulta de control end.tlania-egress-control.invalid, sniffer detenido, captura
#               descargada (DIR/egress/dns-capture.txt), nombres extraídos con fz_dns_names
#               (DIR/egress/dns-names.txt), comparados con FILE mediante fz_egress_check
#               (por omisión lab/egress-allow-t19.3.txt), VM detenida
# DIR/egress.txt: `vmid N`, `snapshot installed`, la línea `tests-ref REF tlania-distro SHA ...`
# y las líneas de batería de DIR/egress/stages.txt, ambas consultas de control
# (seen|missing), `name NAME allowed|own-host|OUTSIDE` por nombre consultado (las búsquedas inversas
# privadas solo se cuentan: llevan direcciones del laboratorio), `outside N`, `result PASS|FAIL`.
# PASS = ambas consultas de control capturadas y ningún nombre fuera de la lista. Sale con 0 ante PASS con una
# batería en verde, 1 en otro caso (FAIL, una batería en roja o un paso de laboratorio fallido), 2 ante un error de uso.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)

print_sniffer() {
    cat <<'EOF'
#!/usr/bin/env python3
# Espía de consultas DNS de lab/pve-egress.sh. Corre como root on the guest:
#   sniff.py OUT        appends "# ready", then one line per outgoing DNS query
#   sniff.py --parse-hex  reads hex frames on stdin, prints the lines (tests)
# Line: "<time> udp|tcp <id>+ <TYPE>? <name>." (the `tcpdump -n` form fz_dns_names reads).
import socket
import struct
import sys
import time

TYPES = {1: 'A', 2: 'NS', 5: 'CNAME', 6: 'SOA', 12: 'PTR', 15: 'MX', 16: 'TXT', 28: 'AAAA',
         33: 'SRV', 64: 'SVCB', 65: 'HTTPS', 255: 'ANY'}
SAFE = set(b'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-_')


def qname(d, o):
    labels = []
    while o < len(d) and len(labels) < 128:
        n = d[o]
        if n == 0:
            return '.'.join(labels), o + 1
        if n & 0xC0 or o + 1 + n > len(d):
            return None, o
        labels.append(''.join(chr(c) if c in SAFE else '_' for c in d[o + 1:o + 1 + n]))
        o += 1 + n
    return None, o


def query(d):
    if len(d) < 12:
        return None
    qid, flags, qd = struct.unpack('!HHH', d[:6])
    if flags & 0x8000 or qd < 1:
        return None
    name, o = qname(d, 12)
    if not name or o + 4 > len(d):
        return None
    qtype = struct.unpack('!H', d[o:o + 2])[0]
    return qid, TYPES.get(qtype, 'TYPE%d' % qtype), name


def parse(f):
    if len(f) < 14:
        return None
    et = struct.unpack('!H', f[12:14])[0]
    p = f[14:]
    if et == 0x0800 and len(p) >= 20 and p[0] >> 4 == 4:
        proto, l4 = p[9], p[(p[0] & 15) * 4:]
    elif et == 0x86DD and len(p) >= 40:
        proto, l4 = p[6], p[40:]
    else:
        return None
    if proto == 17 and len(l4) >= 8 and struct.unpack('!H', l4[2:4])[0] == 53:
        kind, q = 'udp', query(l4[8:])
    elif proto == 6 and len(l4) >= 20 and struct.unpack('!H', l4[2:4])[0] == 53:
        kind, q = 'tcp', query(l4[(l4[12] >> 4) * 4 + 2:])
    else:
        return None
    if q is None:
        return None
    return '%.6f %s %d+ %s? %s.' % (time.time(), kind, q[0], q[1], q[2])


def main():
    if sys.argv[1:] == ['--parse-hex']:
        for line in sys.stdin:
            try:
                r = parse(bytes.fromhex(line.strip()))
            except ValueError:
                continue
            if r:
                print(r)
        return
    out = open(sys.argv[1], 'a', buffering=1)
    s = socket.socket(socket.AF_PACKET, socket.SOCK_RAW, socket.ntohs(0x0003))
    outgoing = getattr(socket, 'PACKET_OUTGOING', 4)
    out.write('# ready\n')
    while True:
        f, a = s.recvfrom(65535)
        if a[2] != outgoing:
            continue
        r = parse(f)
        if r:
            out.write(r + '\n')


main()
EOF
}

usage() { sed -n '2,35p' "$0" | sed 's/^# \{0,1\}//'; }
die() { printf 'pve-egress: %s\n' "$*" >&2; exit 2; }
log() { printf '[%s] %s\n' "$(date +%T)" "$*" >&2; }

[ $# -ge 1 ] || { usage >&2; exit 2; }
case $1 in
    -h|--help) usage; exit 0 ;;
    --print-sniffer) print_sniffer; exit 0 ;;
esac
# shellcheck source=lab/lib/pve.sh
. "$here/lib/pve.sh"
vmid=$1; shift
lab_vmid_ok "$vmid" || exit 2
run="" stages="setup 00 01 02 03 04 05 06 11 10 09" suites=battery allow=$here/egress-allow-t19.3.txt
tests_ref=${TLANIA_TESTS_REF:-} tests_ref_set=${TLANIA_TESTS_REF:+1}
while [ $# -gt 0 ]; do
    [ $# -ge 2 ] || die "$1 needs a value"
    case $1 in
        --run-dir) run=$2 ;;
        --stages) stages=$2 ;;
        --suites) suites=$2 ;;
        --allow) allow=$2 ;;
        --tests-ref) tests_ref=$2; tests_ref_set=1 ;;
        *) die "unknown option: $1" ;;
    esac
    shift 2
done
for w in $stages; do [[ $w =~ ^[a-z0-9]+$ ]] || die "--stages: bad stage '$w'"; done
[ -n "${stages// /}" ] || die "--stages: give at least one stage"
for w in $suites; do case $w in pages|funca|funcb|battery) ;; *) die "--suites: unknown suite '$w'" ;; esac; done
[ -n "${suites// /}" ] || die "--suites: give at least one suite"
[ -z "$tests_ref_set" ] || lab_ref_ok "$tests_ref" || die "--tests-ref: bad revision"
# shellcheck disable=SC2015  # C must run when either test fails
[ -r "$allow" ] && [ -f "$allow" ] || die "--allow: not a readable file"
{ [ -n "$run" ] && [ -d "$run" ] && [ -r "$run/id_ed25519" ] && [ -r "$run/root.pw" ] &&
    { [ -r "$run/media/firstboot.answers" ] || { [ -r "$run/admin.pw" ] && [ -r "$run/mariadb.pw" ]; }; }; } ||
    die "--run-dir DIR from lab/iso-answers.sh is required"
run=$(cd "$run" && pwd)
P=$run/egress OUT=$run/egress.txt
# shellcheck disable=SC2015  # C must run when either test fails
[ ! -e "$P" ] && [ ! -e "$OUT" ] || die "egress/ or egress.txt exists in the run directory (each run needs its own)"
command -v jq >/dev/null || die "missing tool: jq"
# shellcheck source=lab/lib/from-zero-stages.sh
. "$here/lib/from-zero-stages.sh"

(umask 077 && mkdir "$P")
for f in id_ed25519 id_ed25519.pub root.pw admin.pw mariadb.pw known_hosts; do
    [ ! -e "$run/$f" ] || cp -p "$run/$f" "$P/$f"
done
if [ -d "$run/media" ]; then
    cp -pR "$run/media" "$P/media"
else
    (umask 077 && mkdir "$P/media" &&
        { printf 'TLANIA_MARIADB_PASSWORD=%s\n' "$(cat "$run/mariadb.pw")"
          printf 'TLANIA_ADMIN_PASSWORD=%s\n' "$(cat "$run/admin.pw")"; } > "$P/media/firstboot.answers")
fi

CTL_START=start.tlania-egress-control.invalid CTL_END=end.tlania-egress-control.invalid
GD=/run/tlania-egress
port=$((28000 + vmid)) tunnel="" started=0 stopped=0 addr=""
close_tunnel() {
    [ -n "$tunnel" ] || return 0
    kill "$tunnel" 2>/dev/null || true
    wait "$tunnel" 2>/dev/null || true
    tunnel=""
}
stop_vm() {
    [ "$started" = 1 ] && [ "$stopped" = 0 ] || return 0
    stopped=1
    lab_vm_stop "$vmid"
}
cleanup() {
    close_tunnel
    stop_vm || true
}
trap cleanup EXIT
trap 'exit 143' TERM
trap 'exit 130' INT
trap 'exit 129' HUP

sshkey=(-i "$P/id_ed25519" -o UserKnownHostsFile="$P/known_hosts" -o StrictHostKeyChecking=accept-new
        -o BatchMode=yes -o LogLevel=ERROR)
# guest CMD: un comando remoto; los errores propios de ssh nombrarían la dirección del invitado: se descartan
guest() { ssh "${sshkey[@]}" -o ConnectTimeout=10 "root@$addr" "$1" 2>/dev/null; }

head_lines() {
    echo "vmid $vmid"
    echo "snapshot installed"
    echo "date $(date -u +%Y-%m-%dT%H:%M:%SZ)"
    echo "suites $suites battery-stages $stages"
    echo "allow $(basename "$allow")"
}
# red NOTE: un paso de laboratorio falló antes de que la captura pudiera juzgarse
red() {
    log "$1"
    close_tunnel
    stop_vm || true
    { head_lines; echo "battery not-judged"; echo "note $1"; echo "result FAIL"; } > "$OUT"
    cat "$OUT"
    exit 1
}

log "VM $vmid: rollback to installed"
lab_require_tag "$vmid" || red "owner tag check failed"
lab_vm_rollback "$vmid" installed || red "rollback to installed failed"
started=1
lab_vm_start "$vmid" || red "start failed"
lab_guest_agent_wait "$vmid" "${LAB_AGENT_TIMEOUT:-300}" || red "no guest agent"
waited=0
until lab_guest_addr "$vmid" 2>/dev/null; do
    [ "$waited" -lt "${LAB_ADDR_TIMEOUT:-180}" ] || red "no guest address"
    sleep "${LAB_POLL_INTERVAL:-3}"; waited=$((waited + ${LAB_POLL_INTERVAL:-3} + 1))
done
addr=$LAB_GUEST_ADDR
waited=0
until guest true </dev/null >/dev/null; do
    [ "$waited" -lt "${LAB_SSH_TIMEOUT:-300}" ] || red "no SSH on the guest"
    sleep 10; waited=$((waited + 10))
done

# la captura: iniciada y comprobada antes de la batería
print_sniffer | guest "umask 077 && mkdir -p $GD && cat > $GD/sniff.py" || red "capture did not start (upload)"
guest "cd $GD || exit 1; rm -f dns.txt; setsid nohup python3 sniff.py dns.txt > sniff.log 2>&1 < /dev/null & echo \$! > $GD/sniff.pid" </dev/null ||
    red "capture did not start (launch)"
waited=0
until guest "grep -q '^# ready' $GD/dns.txt" </dev/null; do
    [ "$waited" -lt "${LAB_SNIFF_READY_TIMEOUT:-30}" ] || red "capture did not start (no ready line)"
    sleep "${LAB_POLL_INTERVAL:-3}"; waited=$((waited + ${LAB_POLL_INTERVAL:-3} + 1))
done
control() { guest "dig +tries=1 +time=2 $1 A >/dev/null 2>&1 || getent hosts $1 >/dev/null 2>&1; sleep 1; true" </dev/null; }
control "$CTL_START" || true
own=$(guest "hostname; hostname -f" </dev/null | tr '[:upper:]' '[:lower:]') || own=""
log "capture running on the guest; control query made"

ssh "${sshkey[@]}" -o ExitOnForwardFailure=yes -o ServerAliveInterval=30 \
    -N -L "127.0.0.1:$port:127.0.0.1:22" "root@$addr" </dev/null >/dev/null 2>&1 &
tunnel=$!
sleep "${LAB_TUNNEL_SETTLE:-3}"
kill -0 "$tunnel" 2>/dev/null || { tunnel=""; red "tunnel on 127.0.0.1:$port failed"; }
log "suites '$suites' (battery: $stages) through 127.0.0.1:$port into egress/"
set +e
PSTN=0 "$here/qemu-iso-stages.sh" --run-dir "$P" --ssh-port "$port" --stages "$suites" --battery "$stages" \
    ${tests_ref_set:+--tests-ref "$tests_ref"}
src=$?
set -e
close_tunnel
battery=RED
if [ "$src" = 0 ] && grep -aqE '^[^:]+: PASS' "$P/stages.txt" 2>/dev/null &&
    ! grep -aqE '^[^:]+: FAIL' "$P/stages.txt"; then
    battery=GREEN
fi

control "$CTL_END" || true
guest "kill \$(cat $GD/sniff.pid) 2>/dev/null; true" </dev/null || true
guest "cat $GD/dns.txt" </dev/null > "$P/dns-capture.txt" || red "capture could not be fetched"
stop_vm || log "stop failed"

# nombres: fz_dns_names (el lector de from-zero) más los tipos de consulta que no lista
{ fz_dns_names < "$P/dns-capture.txt" || true
  { grep -oE ' TYPE[0-9]+\? [^ ]+' "$P/dns-capture.txt" || true; } | awk '{print $2}' | sed 's/\.$//' |
      tr '[:upper:]' '[:lower:]'
} | LC_ALL=C sort -u > "$P/dns-names.txt"

# reverse_local NAME: 0 para una búsqueda inversa de una dirección de loopback, privada o link-local
reverse_local() {
    local n=$1 r k o1 o2='' nib='' i
    local -a L
    case $n in
        *.in-addr.arpa)
            r=${n%.in-addr.arpa}
            IFS=. read -ra L <<<"$r"
            k=${#L[@]}
            o1=${L[k-1]}
            [ "$k" -lt 2 ] || o2=${L[k-2]}
            case $o1 in
                10|127) return 0 ;;
                192) [ "$o2" = 168 ] ;;
                169) [ "$o2" = 254 ] ;;
                172) [[ $o2 =~ ^[0-9]+$ ]] && [ "$o2" -ge 16 ] && [ "$o2" -le 31 ] ;;
                *) return 1 ;;
            esac ;;
        *.ip6.arpa)
            r=${n%.ip6.arpa}
            IFS=. read -ra L <<<"$r"
            for ((i = ${#L[@]} - 1; i >= 0; i--)); do nib=$nib${L[i]}; done
            case $nib in
                fe[89ab]*|f[cd]*|0000000000000000000000000000001) return 0 ;;
                *) return 1 ;;
            esac ;;
        *) return 1 ;;
    esac
}

ctl_start=missing ctl_end=missing localrev=0 nout=0
: > "$P/dns-check.txt"
while read -r n; do
    [ -n "$n" ] || continue
    if [ "$n" = "$CTL_START" ]; then ctl_start=seen
    elif [ "$n" = "$CTL_END" ]; then ctl_end=seen
    elif [ "$n" = localhost ] || grep -qxF -- "$n" <<<"$own"; then echo "name $n own-host" >> "$P/dns-check.txt"
    elif reverse_local "$n"; then localrev=$((localrev + 1))
    else echo "$n" >> "$P/dns-check.txt.todo"
    fi
done < "$P/dns-names.txt"
if [ -s "$P/dns-check.txt.todo" ]; then
    outside=$(fz_egress_check "$allow" "$P/dns-check.txt.todo") || true
    while read -r n; do
        if grep -qxF -- "$n" <<<"$outside"; then echo "name $n OUTSIDE"; nout=$((nout + 1))
        else echo "name $n allowed"; fi
    done < "$P/dns-check.txt.todo" >> "$P/dns-check.txt"
fi
rm -f "$P/dns-check.txt.todo"
result=PASS
[ "$ctl_start" = seen ] && [ "$ctl_end" = seen ] && [ "$nout" = 0 ] || result=FAIL
{
    head_lines
    grep -a '^tests-ref ' "$P/stages.txt" 2>/dev/null | tail -n1 || true
    grep -aE '^[^:]+: (PASS|FAIL)' "$P/stages.txt" 2>/dev/null || true
    echo "battery $battery"
    echo "queries $(grep -c '? ' "$P/dns-capture.txt" || true)"
    echo "control $CTL_START $ctl_start"
    echo "control $CTL_END $ctl_end"
    echo "local-reverse $localrev"
    cat "$P/dns-check.txt"
    echo "outside $nout"
    [ "$ctl_start" = seen ] && [ "$ctl_end" = seen ] || echo "note a control query was not captured: the capture is not proven"
    echo "result $result"
} > "$OUT"
cat "$OUT"
[ "$result" = PASS ] && [ "$battery" = GREEN ]
