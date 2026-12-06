#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# shellcheck disable=SC2015,SC2016,SC2317,SC2329  # ok/bad always return 0; literal $run in the sed pattern; stubs called by the cut blocks (SC2317 on shellcheck 0.10, SC2329 on 0.11+)
# Paso 4 (resumen) de lab/pve-iso-install.sh (encontrado en una ejecución del laboratorio): el script se ejecuta
# bajo `set -euo pipefail`, así que un bloque de resumen cuyo `grep '^FAIL'` no encuentra nada (una
# ejecución en verde) no debe abortar el script antes de que se escriban "packages N" y "result GREEN". El bloque
# se recorta del script y se ejecuta con archivos de fixture; una ejecución en rojo aún lista sus líneas FAIL.
# No ejecuta ninguna herramienta de red.
set -u
# shellcheck source=lab/tests/lib.sh
. "$(dirname "$0")/lib.sh"

script=$LAB_TOP/lab/pve-iso-install.sh
W=$(mktemp -d)
trap 'rm -rf "$W"' EXIT

# el bloque de resumen: desde la línea que abre el grupo hasta "} > "$run/summary.txt""
sed -n '/stamp "checks-end/,/} > "\$run\/summary.txt"/p' "$script" | sed 1d > "$W/block.sh"
if grep -q 'summary.txt' "$W/block.sh"; then ok "summary block found in pve-iso-install.sh"; else bad "summary block found in pve-iso-install.sh"; fi

# run_block CRC CHECKS_TEXT: ejecuta el bloque en un shell estricto; imprime su código de salida
run_block() {
    local run=$W/run-$1
    rm -rf "$run"; mkdir -p "$run"
    printf '%s\n' "$2" > "$run/checks.txt"
    printf 'pkg-a\t1\npkg-b\t2\npkg-c\t3\n' > "$run/dpkg-query.txt"
    printf '2026-01-01T00:00:00Z 100 install-start\n2026-01-01T00:10:00Z 700 install-end\n' > "$run/timings.txt"
    (
        set -euo pipefail
        # shellcheck disable=SC2034  # used by the block
        vmid=202 fw=bios cpu=host crc=$1 T=$run/timings.txt
        # shellcheck source=/dev/null
        . "$W/block.sh"
    ) >/dev/null 2>&1
    echo $?
}

rc=$(run_block 0 "$(printf 'PASS: a\nPASS: b\nRESUMEN: PASS=2 FAIL=0')")
[ "$rc" = 0 ] && ok "green run: summary block exits 0 (rc $rc)" || bad "green run: summary block exits 0 (rc $rc)"
s=$W/run-0/summary.txt
grep -qx 'result GREEN' "$s" && ok "green run: summary says result GREEN" || bad "green run: summary says result GREEN"
grep -qx 'packages 3' "$s" && ok "green run: summary counts the packages" || bad "green run: summary counts the packages"
grep -qx 'RESUMEN: PASS=2 FAIL=0' "$s" && ok "green run: summary keeps the RESUMEN line" || bad "green run: summary keeps the RESUMEN line"

rc=$(run_block 1 "$(printf 'PASS: a\nFAIL: b broke\nRESUMEN: PASS=1 FAIL=1')")
s=$W/run-1/summary.txt
[ "$rc" = 0 ] && ok "red run: summary block completes (rc $rc)" || bad "red run: summary block completes (rc $rc)"
grep -qx 'FAIL: b broke' "$s" && ok "red run: summary lists the FAIL line" || bad "red run: summary lists the FAIL line"
grep -qx 'result RED' "$s" && ok "red run: summary says result RED" || bad "red run: summary says result RED"

# --- ningún detalle del laboratorio en lo que imprime el script (verificación de disponibilidad del laboratorio) ---------------
# La dirección del invitado y los ID de volumen del almacenamiento de ISO permanecen en archivos del directorio de ejecución (DIR/ipv4,
# 0600); las líneas del registro nombran solo los nombres de archivo de la ISO y "the guest".
if grep -nE '^[^#]*(lab_log|lab_die|echo|printf)[^#]*\$(\{)?(iso|answers|ip)([^A-Za-z0-9_#]|$)' "$script" |
    grep -vE '"\$run/(ipv4|summary.txt)"'; then
    bad "no log line prints the guest address or an ISO volume ID"
else
    ok "no log line prints the guest address or an ISO volume ID"
fi
grep -qE '^lab_log "VM \$vmid: .*ISO \$\{iso##\*\[:/\]\}, answers \$\{answers##\*\[:/\]\}"' "$script" &&
    ok "the first log line names the ISO and answers file names only" || bad "the first log line names the ISO and answers file names only"
grep -Eq -- '-N -L "127\.0\.0\.1:\$port:127\.0\.0\.1:22" "root@\$ip" < /dev/null > /dev/null 2>&1 &' "$script" &&
    ok "the stages tunnel's own errors (they name the guest) are discarded" || bad "the stages tunnel's own errors are discarded"

# el bloque de red: enlace arriba, dirección, DIR/ipv4, espera de SSH; se ejecuta con sustitutos y un SSH que falla
sed -n '/^# network begin/,/^# network end/p' "$script" > "$W/net.sh"
grep -q 'ipv4' "$W/net.sh" && ok "network block found in pve-iso-install.sh" || bad "network block found in pve-iso-install.sh"
ADDR=$(printf '%s.%s.%s.%s' 198 51 100 23)
n=$W/net; mkdir -p "$n/run" "$n/bin"; : > "$n/calls"
# ssh: siempre rechazado, con el mensaje que imprime ssh (nombra la dirección)
printf '#!/bin/sh\necho "ssh $*" >> %q\nfor a; do h=$a; done\necho "ssh: connect to host ${h#root@} port 22: Connection refused" >&2\nexit 255\n' \
    "$n/calls" > "$n/bin/ssh"
chmod +x "$n/bin/ssh"
(
    set -euo pipefail
    PATH=$n/bin:$PATH
    # shellcheck disable=SC2034  # used by the block
    vmid=203 run=$n/run base=/nodes/n/qemu/203 LAB_SSH_TIMEOUT=0
    stamp() { echo "stamp $*" >> "$n/calls"; }
    lab_log() { printf '[t] %s\n' "$*" >&2; }
    lab_die() { printf 'ERROR: %s\n' "$*" >&2; exit 1; }
    lab_api_data() { [ "$1" = GET ] && echo '{"net0":"virtio,bridge=vmbr0,link_down=1"}'; return 0; }
    lab_wait_ipv4() { printf '%s\n' "$ADDR"; }
    # shellcheck source=/dev/null
    . "$W/net.sh"
) > "$n/out" 2>&1
rc=$?
[ "$rc" = 1 ] && grep -q 'no SSH' "$n/out" && ok "SSH failure: the script stops with 'no SSH'" || bad "SSH failure stops ($rc: $(cat "$n/out"))"
grep -qF "$ADDR" "$n/out" && bad "SSH failure: the output never names the guest address ($(cat "$n/out"))" || ok "SSH failure: the output never names the guest address"
grep -E '^stamp ' "$n/calls" | grep -qF "$ADDR" && bad "timings never record the address" || ok "timings never record the address"
# con un agente SSH que tiene muchas llaves, ofrecerlas todas cuenta como fallos en sshd y fail2ban del
# invitado banea la estación: cada llamada usa solo la llave de la ejecución
grep -q '^ssh ' "$n/calls" && ! grep '^ssh ' "$n/calls" | grep -qv -- '-o IdentitiesOnly=yes' &&
    ok "every SSH call offers only the run key (IdentitiesOnly=yes)" || bad "every SSH call offers only the run key ($(grep '^ssh ' "$n/calls" | head -1))"
[ "$(cat "$n/run/ipv4" 2>/dev/null)" = "$ADDR" ] && ok "DIR/ipv4 keeps the address for the tools" || bad "DIR/ipv4 keeps the address"
[ "$(stat -c %a "$n/run/ipv4" 2>/dev/null)" = 600 ] && ok "DIR/ipv4 is 0600" || bad "DIR/ipv4 is 0600 ($(stat -c %a "$n/run/ipv4" 2>/dev/null))"

summary
