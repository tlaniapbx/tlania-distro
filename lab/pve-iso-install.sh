#!/usr/bin/env bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# Instala la ISO de Tlania de forma desatendida en una VM de laboratorio nueva y verifica el resultado.
#
#   lab/pve-iso-install.sh VMID --run-dir DIR --iso VOLID --answers VOLID
#                          [--firmware bios|uefi|uefi-sb] [--cpu TYPE] [--memory MB]
#                          [--install-timeout S] [--firstboot-timeout S]
#                          [--stages "pages funca funcb battery"] [--snapshot NAME]
#                          [--offline-apt "PKG ..."] [--tests-ref REF]
#
# DIR es un directorio de ejecución creado por lab/iso-answers.sh (0700: admin.pw, id_ed25519, ...);
# la ISO y el medio de respuestas (ISO 9660 con etiqueta TLANIAANS) ya están en el almacenamiento de ISO
# del laboratorio. Pasos, cada uno cronometrado en DIR/timings.txt:
#   1 install   VM nueva (disco virtio = /dev/vda, NIC con el enlace caído: sin red en
#               absoluto), arranca la ISO; d-i apaga el invitado al final
#   2 firstboot ambos CD retirados, arranque desde el disco con el enlace aún caído; el agente
#               de invitado (virtio-serial, sin red) informa cuando desaparece cada marca de primer arranque
#   2b offline  (--offline-apt) aún con el enlace caído: iso/lib/guest-checks.sh mediante el
#               agente de invitado (el script y la contraseña de administrador entran por stdin, nunca en una
#               línea de comandos) hacia DIR/checks-offline.txt, una prueba de "no default route", luego
#               `apt-get install -y PKG` para cada PKG de los pools del medio;
#               resultados en DIR/offline.txt, repetidos en summary.txt; en rojo se omiten 5 y 6
#   3 network   enlace arriba, IPv4 desde el agente, guardada en DIR/ipv4 (0600); nunca se imprime, y el
#               registro nombra la ISO y los medios de respuestas solo por nombre de archivo (sin ID de volumen de almacenamiento)
#   4 checks    iso/lib/guest-checks.sh por SSH (llave de root de la ejecución), inventario
#               (dpkg-query -W, unidades habilitadas) guardado en DIR; summary.txt
#   5 stages    (--stages) lab/qemu-iso-stages.sh mediante un túnel SSH en 127.0.0.1 (puerto
#               28000+VMID; ese script solo se conecta al loopback); solo tras verificaciones en verde;
#               --tests-ref REF (por omisión TLANIA_TESTS_REF; sin definir: las suites GUI en HEAD, la
#               batería en debian13) toma las suites de esa revisión, registrada en summary.txt
#               como su línea "tests-ref REF tlania-distro SHA ..."
#   6 snapshot  (--snapshot) invitado apagado, snapshot NAME tomado con el invitado apagado; se omite, dejando
#               el invitado en ejecución para inspección, cuando las verificaciones o una suite están en rojo
# La fila de CPU de las verificaciones del invitado sigue --cpu (qemu64/kvm64 v1, Nehalem* v2, otro host).
# Sin --snapshot la VM queda en ejecución para más suites; lab/pve-guest.sh VMID
# --force-owned destroy la elimina. Nunca detenga el invitado mientras se ejecutan los pasos 1-2.
set -euo pipefail
# shellcheck source-path=SCRIPTDIR source=lib.sh
. "$(dirname "$0")/lib.sh"
here=$(cd "$(dirname "$0")" && pwd)

usage() { sed -n '2,37p' "$0" | sed 's/^# \{0,1\}//'; }
[ $# -ge 1 ] || { usage >&2; exit 2; }
case $1 in -h|--help) usage; exit 0 ;; esac
vmid=$1; shift
run="" iso="" answers="" stages="" snapname="" offline_pkgs="" offline_set=0 fw=uefi cpu=host memory=4096 itimeout=3600 ftimeout=2400
tests_ref=${TLANIA_TESTS_REF:-} tests_ref_set=${TLANIA_TESTS_REF:+1}
while [ $# -gt 0 ]; do
    case $1 in
        --run-dir) run=$2; shift 2 ;;
        --iso) iso=$2; shift 2 ;;
        --answers) answers=$2; shift 2 ;;
        --firmware) fw=$2; shift 2 ;;
        --cpu) cpu=$2; shift 2 ;;
        --memory) memory=$2; shift 2 ;;
        --install-timeout) itimeout=$2; shift 2 ;;
        --firstboot-timeout) ftimeout=$2; shift 2 ;;
        --stages) stages=$2; shift 2 ;;
        --snapshot) snapname=$2; shift 2 ;;
        --offline-apt) offline_pkgs=$2; offline_set=1; shift 2 ;;
        --tests-ref) tests_ref=$2; tests_ref_set=1; shift 2 ;;
        *) lab_die "unknown option: $1" ;;
    esac
done
{ [ -d "$run" ] && [ -r "$run/admin.pw" ] && [ -r "$run/id_ed25519" ]; } || lab_die "--run-dir DIR from lab/iso-answers.sh is required"
{ [ -n "$iso" ] && [ -n "$answers" ]; } || lab_die "--iso and --answers are required"
for st in $stages; do
    case $st in pages|funca|funcb|battery) ;; *) lab_die "--stages: unknown stage: $st" ;; esac
done
if [ "$offline_set" = 1 ]; then
    [ -n "${offline_pkgs// /}" ] || lab_die "--offline-apt: give at least one package name"
    for p in $offline_pkgs; do
        [[ $p =~ ^[a-z0-9][a-z0-9+.-]+$ ]] || lab_die "--offline-apt: bad package name '$p'"
    done
fi
if [ -n "$tests_ref_set" ]; then
    { [[ $tests_ref =~ ^[A-Za-z0-9][A-Za-z0-9._/+-]*$ ]] && [[ $tests_ref != *..* ]]; } ||
        lab_die "--tests-ref: bad revision '$tests_ref' (a branch, tag or commit name)"
fi
[ -z "$snapname" ] || [[ $snapname =~ ^[A-Za-z][A-Za-z0-9_-]{0,39}$ ]] ||
    lab_die "--snapshot: bad snapshot name '$snapname' (a letter, then letters, digits, _ or -)"
case $fw in
    bios) fwargs=(--data-urlencode "bios=seabios") ;;
    uefi) fwargs=(--data-urlencode "bios=ovmf" --data-urlencode "efidisk0=@STORAGE@:1,format=qcow2,efitype=4m,pre-enrolled-keys=0") ;;
    uefi-sb) fwargs=(--data-urlencode "bios=ovmf" --data-urlencode "efidisk0=@STORAGE@:1,format=qcow2,efitype=4m,pre-enrolled-keys=1") ;;
    *) lab_die "--firmware bios|uefi|uefi-sb" ;;
esac

lab_init
lab_require_vmid "$vmid"
lab_require_absent "$vmid"
storage=${PVE_TEST_STORAGE_DISK:?PVE_TEST_STORAGE_DISK is not set (lab environment file)}
# el disco EFI va al mismo almacenamiento, conocido solo una vez que se lee el archivo de entorno del laboratorio
fwargs=("${fwargs[@]//@STORAGE@/$storage}")
base=/nodes/$LAB_NODE/qemu/$vmid
T=$run/timings.txt
stamp() { printf '%s %s %s\n' "$(date -u +%FT%TZ)" "$(date +%s)" "$1" >> "$T"; }
# agent_sh CMD [STDIN_FILE]: ejecuta "sh -c CMD" mediante el agente de invitado, con STDIN_FILE (si se da) como
# su stdin (curl lee el archivo: su contenido nunca llega a una línea de comandos); imprime stdout,
# el stderr del invitado en stderr, devuelve su código de salida
agent_sh() {
    local pid result
    pid=$(lab_api_data POST "$base/agent/exec" --data-urlencode "command=sh" \
        --data-urlencode "command=-c" --data-urlencode "command=$1" \
        ${2:+--data-urlencode "input-data@$2"} | jq -r '.pid') || return 1
    while :; do
        result=$(lab_api_data GET "$base/agent/exec-status?pid=$pid") || return 1
        [ "$(jq -r '.exited' <<<"$result")" = 1 ] && break
        sleep 1
    done
    jq -r '."out-data" // empty' <<<"$result"
    jq -r '."err-data" // empty' <<<"$result" >&2
    return "$(jq -r '.exitcode // 1' <<<"$result")"
}

lab_log "VM $vmid: firmware $fw, cpu $cpu, ISO ${iso##*[:/]}, answers ${answers##*[:/]}"
created=$(lab_api_data POST "/nodes/$LAB_NODE/qemu" \
    --data-urlencode "vmid=$vmid" --data-urlencode "name=t175-$fw-${cpu,,}" \
    --data-urlencode "machine=q35" --data-urlencode "cpu=$cpu" \
    --data-urlencode "cores=2" --data-urlencode "memory=$memory" "${fwargs[@]}" \
    --data-urlencode "virtio0=$storage:20,format=qcow2,discard=on" \
    --data-urlencode "net0=virtio,bridge=${PVE_TEST_BRIDGE:-vmbr0},firewall=0,link_down=1" \
    --data-urlencode "ide2=$iso,media=cdrom" --data-urlencode "ide0=$answers,media=cdrom" \
    --data-urlencode "boot=order=virtio0;ide2" --data-urlencode "serial0=socket" \
    --data-urlencode "ostype=l26" --data-urlencode "agent=1" \
    --data-urlencode "tags=$LAB_OWNER_TAG" | jq -r '. // empty')
[[ $created != UPID:* ]] || lab_wait_task "$created"

stamp install-start
lab_task POST "$base/status/start"
waited=0
while [ "$(lab_guest_status "$vmid" qemu)" != stopped ]; do
    [ "$waited" -lt "$itimeout" ] || { stamp install-timeout; lab_die "install did not power off in ${itimeout}s"; }
    sleep 20; waited=$((waited + 20))
done
stamp install-end
lab_log "install powered off after ~${waited}s"

lab_api_data PUT "$base/config" --data-urlencode "ide2=none,media=cdrom" \
    --data-urlencode "ide0=none,media=cdrom" --data-urlencode "boot=order=virtio0" >/dev/null
stamp firstboot-start
lab_task POST "$base/status/start"
waited=0
until lab_api GET "$base/agent/info" | jq -e '.data.result.version' >/dev/null 2>&1; do
    [ "$waited" -lt "$ftimeout" ] || { stamp agent-timeout; lab_die "no guest agent after ${ftimeout}s"; }
    sleep 10; waited=$((waited + 10))
done
stamp agent-up
markers='test -e /var/lib/tlania-firstboot/pending || test -e /var/lib/tlania-firstboot/firewall-pending || test -e /installamp'
until ! agent_sh "$markers" >/dev/null 2>&1; do
    [ "$waited" -lt "$ftimeout" ] || { stamp firstboot-timeout; lab_die "first-boot markers still present after ${ftimeout}s"; }
    sleep 15; waited=$((waited + 15))
done
stamp firstboot-end
agent_sh 'systemctl show -p ActiveState,Result,ExecMainStatus tlania-firstboot.service; journalctl -b -u tlania-firstboot --no-pager | tail -40' \
    > "$run/firstboot-journal.txt" 2>&1 || true
lab_log "first boot complete (offline)"
case $cpu in qemu64|kvm64) row=v1 ;; Nehalem*) row=v2 ;; *) row=host ;; esac

# offline begin: --offline-apt, mediante el agente de invitado mientras el enlace sigue caído
ocrc=0
if [ -n "$offline_pkgs" ]; then
    : > "$run/offline.txt"
    agent_sh 'umask 077; cat > /root/t175-admin.pw' "$run/admin.pw" >/dev/null 2>&1 || ocrc=1
    agent_sh "bash -s /root/t175-admin.pw $row $fw" "$here/../iso/lib/guest-checks.sh" \
        > "$run/checks-offline.txt" 2>&1 && orc=0 || orc=$?
    echo "offline checks $(grep -m1 '^RESUMEN' "$run/checks-offline.txt" || echo 'RESUMEN missing') rc=$orc" >> "$run/offline.txt"
    [ "$orc" = 0 ] || ocrc=1
    if agent_sh '! ip -4 route show default | grep -q .' >/dev/null 2>&1; then
        echo "offline network: no default route" >> "$run/offline.txt"
    else
        echo "offline network: default route present" >> "$run/offline.txt"; ocrc=1
    fi
    for p in $offline_pkgs; do
        agent_sh "DEBIAN_FRONTEND=noninteractive apt-get install -y $p && dpkg-query -W $p" \
            > "$run/offline-apt-$p.txt" 2>&1 && arc=0 || arc=$?
        echo "offline apt-get install $p rc=$arc" >> "$run/offline.txt"
        [ "$arc" = 0 ] || ocrc=1
    done
    agent_sh 'rm -f /root/t175-admin.pw' >/dev/null 2>&1 || true
    stamp "offline-end rc=$ocrc"
fi
# offline end

# network begin: la dirección del invitado va solo a DIR/ipv4 (0600), nunca al registro ni a los tiempos
lab_api_data PUT "$base/config" \
    --data-urlencode "net0=$(lab_api_data GET "$base/config" | jq -r '.net0' | sed 's/,link_down=1//')" >/dev/null
ip=$(lab_wait_ipv4 "$vmid" qemu 300)
stamp network-up
(umask 077 && printf '%s\n' "$ip" > "$run/ipv4")
chmod 600 "$run/ipv4"

sshc=(ssh -i "$run/id_ed25519" -o IdentitiesOnly=yes -o UserKnownHostsFile="$run/known_hosts" -o StrictHostKeyChecking=accept-new
      -o ConnectTimeout=10 -o BatchMode=yes "root@$ip")
waited=0
until "${sshc[@]}" true </dev/null >/dev/null 2>&1; do
    [ "$waited" -lt "${LAB_SSH_TIMEOUT:-300}" ] || lab_die "no SSH to the guest after ${waited}s (its address is in DIR/ipv4)"
    sleep 10; waited=$((waited + 10))
done
# network end
"${sshc[@]}" 'umask 077; cat > /root/t175-admin.pw' < "$run/admin.pw"
set +e
"${sshc[@]}" bash -s /root/t175-admin.pw "$row" "$fw" < "$here/../iso/lib/guest-checks.sh" > "$run/checks.txt" 2>&1
crc=$?
set -e
"${sshc[@]}" 'rm -f /root/t175-admin.pw; dpkg-query -W' > "$run/dpkg-query.txt"
"${sshc[@]}" 'systemctl list-unit-files --state=enabled --no-legend --plain' > "$run/units-enabled.txt"
stamp "checks-end rc=$crc"
{
    echo "vmid $vmid firmware $fw cpu $cpu"
    awk 'NR>1{print $3, $2-p} {p=$2}' "$T" | sed 's/^/seconds since previous step: /'
    grep -E '^RESUMEN' "$run/checks.txt"
    grep -E '^FAIL' "$run/checks.txt" || true  # ninguno en una ejecución en verde: no debe activar set -e
    echo "packages $(wc -l < "$run/dpkg-query.txt")"
    [ ! -s "$run/offline.txt" ] || cat "$run/offline.txt"
    if [ "$crc" = 0 ] && [ "${ocrc:-0}" = 0 ]; then echo "result GREEN"; else echo "result RED"; fi
} > "$run/summary.txt"
# post-checks begin: --stages mediante un túnel SSH de loopback, luego --snapshot con el invitado apagado
# summary_set KEY LINE: LINE reemplaza toda línea "KEY ..." anterior de summary.txt (una etapa reanudada o
# reintentada, o su snapshot, nunca deja la línea del intento anterior)
summary_set() {
    { grep -v "^$1 " "$run/summary.txt" || true; printf '%s\n' "$2"; } > "$run/summary.txt.new"
    mv -f "$run/summary.txt.new" "$run/summary.txt"
}
if [ -n "$stages$snapname" ]; then
    green=1 why=""
    [ "${ocrc:-0}" = 0 ] || { green=0; why="offline result red"; }
    [ "$crc" = 0 ] || { green=0; why="guest checks red"; }
    if [ -n "$stages" ] && [ "$green" = 0 ]; then
        summary_set stages "stages $stages skipped ($why)"
    elif [ -n "$stages" ]; then
        port=$((28000 + vmid))
        ssh -i "$run/id_ed25519" -o IdentitiesOnly=yes -o UserKnownHostsFile="$run/known_hosts" -o StrictHostKeyChecking=accept-new \
            -o BatchMode=yes -o ExitOnForwardFailure=yes -o ServerAliveInterval=30 \
            -N -L "127.0.0.1:$port:127.0.0.1:22" "root@$ip" < /dev/null > /dev/null 2>&1 &
        tunnel=$!
        sleep 3
        lab_log "stages '$stages' through 127.0.0.1:$port"
        set +e
        "$here/qemu-iso-stages.sh" --run-dir "$run" --ssh-port "$port" --stages "$stages" \
            ${tests_ref_set:+--tests-ref "$tests_ref"}
        src=$?
        set -e
        tl=$(grep -a '^tests-ref ' "$run/stages.txt" 2>/dev/null | tail -n1 || true)
        [ -z "$tl" ] || summary_set tests-ref "$tl"
        kill "$tunnel" 2>/dev/null || true
        wait "$tunnel" 2>/dev/null || true
        stamp "stages-end rc=$src"
        summary_set stages "stages $stages rc=$src"
        [ "$src" = 0 ] || { green=0; why="stages red"; }
    fi
    if [ -n "$snapname" ] && [ "$green" = 1 ]; then
        lab_task POST "$base/status/shutdown" --data-urlencode "timeout=180"
        lab_wait_status "$vmid" qemu stopped 240
        lab_task POST "$base/snapshot" --data-urlencode "snapname=$snapname" \
            --data-urlencode "description=Tlania ${iso##*/} unattended $fw install, cpu $cpu, first boot done, $(grep -m1 '^RESUMEN' "$run/checks.txt" 2>/dev/null || echo 'checks green')${stages:+, stages $stages green}, powered off"
        stamp "snapshot $snapname"
        summary_set snapshot "snapshot $snapname (powered off)"
    elif [ -n "$snapname" ]; then
        summary_set snapshot "snapshot skipped ($why; guest left running)"
    fi
fi
# post-checks end
cat "$run/summary.txt"
