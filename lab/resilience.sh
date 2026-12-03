#!/usr/bin/env bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# Reinicios y cortes de energía en reposo en un invitado Tlania instalado con lab/qemu-iso-install.sh (el
# QEMU local sustituye al laboratorio Proxmox).
#
#   lab/resilience.sh --run-dir DIR --ssh-port N [--reboots N] [--resets N]
#                     [--battery "11"] [--no-battery] [--boot-timeout S]
#
# DIR es el directorio de ejecución de lab/iso-answers.sh + lab/qemu-iso-install.sh: id_ed25519,
# admin.pw, root.pw, media/firstboot.answers y qmp.sock (el monitor QMP del invitado en ejecución).
# Eventos, en orden: --reboots (por omisión 3) "systemctl reboot" desde el invitado, luego --resets
# (por omisión 1) QMP "system_reset" en DIR/qmp.sock: el botón de encendido virtual no se presiona, la
# máquina se reinicia de inmediato y pierde toda escritura que el invitado aún no había entregado a su disco (el
# proceso QEMU sigue vivo, así que lo que llegó al disco virtual permanece: un corte de energía del invitado, no
# del host). Antes de cada evento el invitado debe estar en reposo (0 llamadas activas); después:
#   1 boot     el id de arranque cambia y SSH regresa dentro de --boot-timeout s (por omisión 900)
#   2 checks   lab/lib/resilience-checks.sh: sistema en ejecución, los servicios de la PBX activos, 0 unidades
#              fallidas, mariadb-check --all-databases OK, PRAGMA integrity_check ok en cada
#              /var/www/db/*.db
#   3 guest    iso/lib/guest-checks.sh (las verificaciones de la instalación): RESUMEN FAIL=0
#   4 battery  lab/qemu-iso-stages.sh --stages battery --battery "11" (la etapa 11 de la batería de
#              servidor real, servicios; --battery cambia la lista de etapas, --no-battery la omite).
#              La etapa setup de la batería debe haberse ejecutado antes (lab/soak.sh o los
#              --stages "checks battery" --battery "setup 00 01" de la instalación)
# Resultados: DIR/resilience-<hora UTC>/ con un directorio por evento (checks.txt, guest-checks.txt,
# stages-run.log, battery.log: la copia de ese evento, con sus primeras líneas "FAIL:" en el resumen
# cuando la batería falla) y summary.txt, una línea por evento y paso, luego "RESILIENCE: PASS" o
# "RESILIENCE: FAIL (...)". Sale con 0 solo ante PASS, 1 ante un fallo, 2 ante opciones incorrectas.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
# shellcheck source=lab/lib/soak.sh
. "$here/lib/soak.sh"
usage() { sed -n '2,/^set -euo/p' "$0" | sed '$d; s/^# \{0,1\}//'; }
[ $# -ge 1 ] || { usage >&2; exit 2; }
run="" port="" reboots=3 resets=1 battery=11 btimeout=900
while [ $# -gt 0 ]; do
    case $1 in
        -h|--help) usage; exit 0 ;;
        --run-dir) run=$2; shift 2 ;;
        --ssh-port) port=$2; shift 2 ;;
        --reboots) reboots=$2; shift 2 ;;
        --resets) resets=$2; shift 2 ;;
        --battery) battery=$2; shift 2 ;;
        --no-battery) battery=""; shift ;;
        --boot-timeout) btimeout=$2; shift 2 ;;
        *) echo "unknown option: $1" >&2; exit 2 ;;
    esac
done
bad() { echo "resilience: $*" >&2; exit 2; }
for n in "$port" "$reboots" "$resets" "$btimeout"; do
    case $n in ''|*[!0-9]*) bad "--ssh-port, --reboots, --resets and --boot-timeout take whole numbers" ;; esac
done
[ $((reboots + resets)) -gt 0 ] || bad "nothing to do: --reboots 0 and --resets 0"
{ [ -d "$run" ] && [ -r "$run/id_ed25519" ] && [ -r "$run/admin.pw" ] && [ -r "$run/root.pw" ]; } ||
    bad "--run-dir DIR from lab/iso-answers.sh is required"
run=$(cd "$run" && pwd)
[ "$resets" = 0 ] || [ -S "$run/qmp.sock" ] || bad "--resets needs the guest's QMP socket $run/qmp.sock (lab/qemu-iso-install.sh)"
sshopts=(-F none -i "$run/id_ed25519" -p "$port" -o UserKnownHostsFile="$run/known_hosts"
      -o StrictHostKeyChecking=accept-new -o ConnectTimeout=10 -o BatchMode=yes -o LogLevel=ERROR)
sshc=(ssh "${sshopts[@]}" root@127.0.0.1)   # stdin hacia el invitado
sshn=(ssh -n "${sshopts[@]}" root@127.0.0.1) # sin stdin
"${sshn[@]}" true || { echo "resilience: no SSH as root on 127.0.0.1:$port" >&2; exit 1; }
out=$run/resilience-$(date -u +%Y%m%dT%H%M%SZ)-$$
mkdir -m 700 "$out"
S=$out/summary.txt
failed=""
log() { printf '[%s] %s\n' "$(date +%T)" "$*"; }
# install_provenance SUMMARY: las líneas "iso sha256" y "tlania packages:" que
# lab/qemu-iso-install.sh escribió en el summary.txt de la instalación (la ISO y las versiones de los
# paquetes de Tlania que ejecuta este invitado), o una línea que dice que se desconocen
install_provenance() {
    grep -aE '^(iso sha256|tlania packages:) ' "$1" 2>/dev/null ||
        echo "iso sha256 unknown (no 'iso sha256' line in $1)"
}
note() { echo "$*" | tee -a "$S"; }
step() { # EVENT STEP RC DETAIL
    if [ "$3" = 0 ]; then note "$1 $2: PASS $4"; else note "$1 $2: FAIL $4"; failed="$failed $1/$2"; fi
}
install_provenance "$run/summary.txt" | tee -a "$S"
boot_id() { "${sshn[@]}" 'cat /proc/sys/kernel/random/boot_id' 2>/dev/null; }
wait_boot() { # OLD_BOOT_ID: SSH regresa con otro id de arranque
    local waited=0 id
    while [ "$waited" -lt "$btimeout" ]; do
        id=$(boot_id || true)
        [ -n "$id" ] && [ "$id" != "$1" ] && return 0
        sleep 10; waited=$((waited + 10))
    done
    return 1
}
# las filas de CPU y firmware de la instalación (la primera línea de su summary.txt) para guest-checks.sh
first=$(head -n1 "$run/summary.txt" 2>/dev/null || true)
case $(sed -n 's/.*cpu \([^ ]*\).*/\1/p' <<< "$first") in
    qemu64|kvm64) row=v1 ;; Nehalem*) row=v2 ;; *) row=host ;;
esac
fwrow=$(sed -n 's/^local qemu firmware \([^ ]*\).*/\1/p' <<< "$first")

events=()
for i in $(seq 1 "$reboots"); do events+=("reboot-$i"); done
for i in $(seq 1 "$resets"); do events+=("reset-$i"); done
for ev in "${events[@]}"; do
    d=$out/$ev; mkdir -m 700 "$d"
    # en reposo: ninguna llamada en curso (el generador de soak se detuvo)
    calls=$("${sshn[@]}" "asterisk -rx 'core show channels count'" 2>/dev/null | awk '/active call/ {print $1}')
    if [ "${calls:-x}" != 0 ]; then step "$ev" idle 1 "(active calls: ${calls:-unknown})"; continue; fi
    old=$(boot_id) t0=$(date +%s)
    log "$ev"
    case $ev in
        reboot-*) "${sshn[@]}" 'systemctl reboot' 2>/dev/null || true ;;
        reset-*) rc=0; qmp_exec "$run/qmp.sock" system_reset 2> "$d/qmp.txt" || rc=$?
                 [ "$rc" = 0 ] || { step "$ev" reset 1 "($(cat "$d/qmp.txt"))"; continue; } ;;
    esac
    if ! wait_boot "$old"; then step "$ev" boot 1 "(no SSH with a new boot id after ${btimeout}s)"; break; fi
    step "$ev" boot 0 "($(( $(date +%s) - t0 )) s to SSH)"
    rc=0; timeout 900 "${sshc[@]}" bash -s < "$here/lib/resilience-checks.sh" > "$d/checks.txt" 2>&1 || rc=$?
    step "$ev" checks "$rc" "($(grep -E '^RESUMEN' "$d/checks.txt" || echo "rc $rc"); $(grep -E '^FAIL' "$d/checks.txt" | head -3 | tr '\n' ' '))"
    rc=0
    "${sshc[@]}" 'umask 077; cat > /root/t197-admin.pw' < "$run/admin.pw"
    timeout 1200 "${sshc[@]}" bash -s /root/t197-admin.pw "$row" ${fwrow:+"$fwrow"} < "$here/../iso/lib/guest-checks.sh" > "$d/guest-checks.txt" 2>&1 || rc=$?
    "${sshn[@]}" 'rm -f /root/t197-admin.pw' || true
    step "$ev" guest-checks "$rc" "($(grep -E '^RESUMEN' "$d/guest-checks.txt" || echo "rc $rc"); $(grep -E '^FAIL' "$d/guest-checks.txt" | head -3 | tr '\n' ' '))"
    if [ -n "$battery" ]; then
        rc=0
        "$here/qemu-iso-stages.sh" --run-dir "$run" --ssh-port "$port" --stages battery --battery "$battery" \
            > "$d/stages-run.log" 2>&1 || rc=$?
        # el ejecutor reescribe DIR/battery.log en cada llamada: se conserva la copia de este evento
        cp "$run/battery.log" "$d/battery.log" 2>/dev/null || true
        step "$ev" "battery-${battery// /+}" "$rc" "($(grep -E '^battery' "$d/stages-run.log" | tail -1)$(
            [ "$rc" = 0 ] || grep -E '^FAIL: ' "$d/battery.log" 2>/dev/null | head -3 | sed 's/^/; /' | tr -d '\n'))"
    fi
done
if [ -n "$failed" ]; then note "RESILIENCE: FAIL (${failed# })"; exit 1; fi
note "RESILIENCE: PASS (${#events[@]} events: ${events[*]})"
