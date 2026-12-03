#!/usr/bin/env bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# Instala la ISO de Tlania de forma desatendida en un invitado local QEMU/KVM y verifica el resultado
# (equivalente local de lab/pve-iso-install.sh para cuando el laboratorio Proxmox no está disponible).
#
#   lab/qemu-iso-install.sh --run-dir DIR --iso FILE [--firmware bios|uefi|uefi-sb] [--cpu TYPE]
#                           [--memory MB] [--ssh-port N] [--https-port N]
#                           [--install-timeout S] [--firstboot-timeout S]
#                           [--stages "checks pages funca funcb battery"] [--battery "setup 00 ..."]
#                           [--inventory DIR] [--f8-retries N] [--f8-window S]
#                           [--cdrom-bus ahci|scsi]
#
# DIR es un directorio de ejecución creado por lab/iso-answers.sh (0700: admin.pw, id_ed25519,
# answers.iso, ...). Todo lo que el invitado necesita vive en DIR: disk.qcow2 (20 GB, virtio =
# /dev/vda), variables OVMF (uefi), serial.log, qmp.sock (screendump: véase abajo), archivo pid.
# Pasos, cada uno cronometrado en DIR/timings.txt:
#   1 install   ISO + disco de respuestas en un solo controlador virtio-scsi (por omisión), sin NIC en absoluto (-nic none); QEMU termina cuando
#               d-i apaga el invitado; serial.log debe contener la marca TLANIA-LATE-DONE.
#               --cdrom-bus scsi (por omisión desde el estudio de F8: AHCI 19/100 fallos de firmware, scsi 0/118)
#               pone ambos discos en un solo controlador virtio-scsi; --cdrom-bus ahci usa los puertos SATA de q35
#               (scsi-cd, la ISO primero: scsi-id 0 con bootindex 0, el disco de respuestas scsi-id 1);
#               (experimento, véase F8 más abajo)
#   2 firstboot desde el disco, sin CD, NIC en modo usuario restringida al host (restrict=on:
#               el invitado no tiene ruta hacia afuera) con SSH y HTTPS redirigidos a 127.0.0.1;
#               espera hasta que desaparezca cada marca de primer arranque
#   3 checks    iso/lib/guest-checks.sh por SSH (llave de root de la ejecución), inventario
#               (dpkg-query -W, unidades habilitadas) guardado en DIR; iso/lib/inventory-check.sh sobre
#               dpkg-query.txt contra el packages.tsv y netinst-packages.tsv de la ISO
#               (inventory.txt: cada name=version instalado está en uno de ellos, y en una versión
#               del pool cuando los pools llevan el paquete). Las dos listas se leen
#               de --inventory DIR, por omisión el directorio de la ISO (build-iso.sh --out; una
#               *-lab-only-amd64.iso lee lab-only-packages.tsv y
#               lab-only-netinst-packages.tsv); sin ellas no se inicia nada
#   4 reboot    solo cuando --stages nombra pages, funca, funcb o battery: el invitado se apaga
#               y se arranca de nuevo con una NIC en modo usuario sin restricción (la batería instala
#               herramientas de compilación con apt-get); lab/guest-online-sources.sh primero deshabilita la
#               fuente en línea de Tlania, aún no publicada, y agrega un espejo de Debian solo
#               cuando el invitado no tiene ninguno habilitado (cambios solo de prueba, listados en summary.txt)
#   5 stages    lab/qemu-iso-stages.sh (baterías GUI y batería de servidor real)
# F8: un intento de instalación cuyo firmware nunca inicia el instalador (texto serial de OVMF/shim
# "Unexpected return from initial read: Device Error", "Failed to load image
# \EFI\BOOT\grubx64.efi: Device Error" o "BdsDxe: No bootable option", o disk.qcow2 sin
# escribirse dentro de --f8-window S, por omisión 300, al menos 60: d-i escribe el disco mucho antes) se
# detiene de inmediato y se reintenta hasta --f8-retries N veces (por omisión 2); tras el último
# summary.txt dice "F8: firmware could not read the installer from the DVD", clase
# harness/firmware, "result RED", y la salida es 3. SIGINT, SIGTERM o SIGHUP durante la instalación
# detienen el QEMU de ese intento (su grupo de procesos de timeout), conservan disk.qcow2 y el registro serial,
# registran "install-interrupted" en timings.txt y salen con 128+señal.
# summary.txt: tiempos, una línea por suite, "result GREEN" o "result RED". --stages por omisión
# es "checks" (siempre se ejecuta).
# El invitado se deja en ejecución (pid en DIR/qemu.pid) para más verificaciones; deténgalo con
#   ssh -F none -i DIR/id_ed25519 -p PORT root@127.0.0.1 poweroff
# Nunca lo detenga mientras se ejecutan los pasos 1-2. Una instalación detenida (una pregunta en pantalla) se ve con
#   echo '{"execute":"qmp_capabilities"}{"execute":"screendump","arguments":{"filename":"F.ppm"}}' \
#       | socat - UNIX-CONNECT:DIR/qmp.sock
# uefi-sb: Secure Boot con el OVMF de Debian y las llaves de Microsoft inscritas, desde el directorio
# OVMF_SB_DIR que llena iso/fetch-ovmf.sh; las verificaciones del invitado entonces exigen SecureBoot habilitado y
# summary.txt incluye el "mokutil --sb-state" del invitado.
# uefi: el OVMF de Debian sin Secure Boot (OVMF_CODE_4M.fd, OVMF_VARS_4M.fd) desde el directorio
# OVMF_DIR, por omisión OVMF_SB_DIR: iso/fetch-ovmf.sh llena un solo directorio para ambos. Otro
# firmware se elige archivo por archivo con OVMF_CODE y OVMF_VARS (el edk2-ovmf de Arch, por ejemplo:
# /usr/share/edk2/x64/OVMF_CODE.4m.fd y OVMF_VARS.4m.fd; su compilación 202608 se cuelga en el
# logotipo de TianoCore con --cpu qemu64).
# Necesita qemu-system-x86_64, qemu-img, /dev/kvm, OVMF (arriba), ssh, socat. Sale con 0 solo cuando
# la instalación, el primer arranque, las verificaciones, el inventario y cada etapa pasaron; 3 ante F8 (un
# fallo del arnés o del firmware, no del producto); 1 ante cualquier otro fallo.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
usage() { sed -n '2,/^set -euo/p' "$0" | sed '$d; s/^# \{0,1\}//'; }
[ $# -ge 1 ] || { usage >&2; exit 2; }
run="" iso="" fw=uefi cpu=host memory=4096 sport=22401 hport=22443 itimeout=3600 ftimeout=2400
stages=checks battery_stages="" inventory="" f8retries=2 f8window=300 poll=${QEMU_ISO_POLL:-10}
cdbus=scsi
while [ $# -gt 0 ]; do
    case $1 in
        -h|--help) usage; exit 0 ;;
        --run-dir) run=$2; shift 2 ;;
        --iso) iso=$2; shift 2 ;;
        --firmware) fw=$2; shift 2 ;;
        --cpu) cpu=$2; shift 2 ;;
        --memory) memory=$2; shift 2 ;;
        --ssh-port) sport=$2; shift 2 ;;
        --https-port) hport=$2; shift 2 ;;
        --install-timeout) itimeout=$2; shift 2 ;;
        --firstboot-timeout) ftimeout=$2; shift 2 ;;
        --stages) stages=$2; shift 2 ;;
        --battery) battery_stages=$2; shift 2 ;;
        --inventory) inventory=$2; shift 2 ;;
        --f8-retries) f8retries=$2; shift 2 ;;
        --f8-window) f8window=$2; shift 2 ;;
        --cdrom-bus) cdbus=$2; shift 2 ;;
        *) echo "unknown option: $1" >&2; exit 2 ;;
    esac
done
die() { echo "qemu-iso-install: $*" >&2; exit 1; }
{ [ -d "$run" ] && [ -r "$run/admin.pw" ] && [ -r "$run/id_ed25519" ] && [ -r "$run/answers.iso" ]; } ||
    die "--run-dir DIR from lab/iso-answers.sh is required"
[ -r "$iso" ] || die "--iso FILE is required"
# QEMU_ISO_F8_MIN baja el piso de --f8-window para las pruebas propias del arnés (QEMU de sustitución)
f8min=${QEMU_ISO_F8_MIN:-60}
for n in "$f8retries" "$f8window" "$poll" "$f8min"; do
    case $n in ''|*[!0-9]*) die "--f8-retries N, --f8-window S, QEMU_ISO_POLL and QEMU_ISO_F8_MIN must be whole numbers" ;; esac
done
[ "$poll" -gt 0 ] || die "QEMU_ISO_POLL must be at least 1"
[ "$f8window" -ge "$f8min" ] || die "--f8-window S must be at least $f8min seconds (a smaller window stops installs that are still loading)"
case $cdbus in ahci|scsi) ;; *) die "--cdrom-bus ahci|scsi" ;; esac
[ ! -e "$run/disk.qcow2" ] || die "$run/disk.qcow2 exists: one install per run directory"
for st in $stages; do case $st in checks|pages|funca|funcb|battery) ;; *) die "unknown stage $st" ;; esac; done
# las listas de paquetes de la ISO para la verificación del inventario: build-iso.sh las escribe junto a ella
[ -n "$inventory" ] || inventory=$(dirname "$iso")
pfx=''
case $iso in *-lab-only-amd64.iso) pfx=lab-only- ;; esac
inv_pkgs=$inventory/${pfx}packages.tsv inv_net=$inventory/${pfx}netinst-packages.tsv
# provenance [DPKG_QUERY_TXT]: las líneas de resumen que ligan la ejecución con su ISO (sha256 del archivo
# instalado) y con las versiones de los paquetes de Tlania instalados desde ella
iso_sha=$(sha256sum < "$iso" | cut -c1-64)
provenance() {
    echo "iso sha256 $iso_sha $(basename "$iso")"
    [ -z "${1:-}" ] || echo "tlania packages: $(awk -F'\t' '$1 ~ /^tlania/ && $2 != "" { printf "%s%s=%s", s, $1, $2; s = " " } END { if (s == "") printf "none" }' "$1")"
}
{ [ -s "$inv_pkgs" ] && [ -s "$inv_net" ]; } ||
    die "the inventory check needs ${pfx}packages.tsv and ${pfx}netinst-packages.tsv of the ISO in $inventory (build-iso.sh --out; --inventory DIR)"
ovmf=${OVMF_DIR:-${OVMF_SB_DIR:-}}
fwargs=() machine=q35,accel=kvm
case $fw in
    bios) ;;
    uefi)
        code=${OVMF_CODE:-$ovmf/OVMF_CODE_4M.fd} vars=${OVMF_VARS:-$ovmf/OVMF_VARS_4M.fd}
        if [ ! -r "$code" ] || [ ! -r "$vars" ]; then
            die "uefi needs Debian's OVMF (OVMF_CODE_4M.fd, OVMF_VARS_4M.fd) in OVMF_DIR or OVMF_SB_DIR filled by iso/fetch-ovmf.sh, or OVMF_CODE and OVMF_VARS"
        fi
        fwargs=(-drive "if=pflash,format=raw,unit=0,readonly=on,file=$code"
                -drive "if=pflash,format=raw,unit=1,file=$run/ovmf-vars.fd") ;;
    uefi-sb)
        sb=${OVMF_SB_DIR:-}
        if [ ! -r "$sb/OVMF_CODE_4M.secboot.fd" ] || [ ! -r "$sb/OVMF_VARS_4M.ms.fd" ]; then
            die "uefi-sb needs OVMF_SB_DIR filled by iso/fetch-ovmf.sh"
        fi
        vars=$sb/OVMF_VARS_4M.ms.fd machine=q35,accel=kvm,smm=on
        # shellcheck disable=SC2054  # commas belong to the QEMU option value
        fwargs=(-global driver=cfi.pflash01,property=secure,value=on
                -drive "if=pflash,format=raw,unit=0,readonly=on,file=$sb/OVMF_CODE_4M.secboot.fd"
                -drive "if=pflash,format=raw,unit=1,file=$run/ovmf-vars.fd") ;;
    *) die "--firmware bios|uefi|uefi-sb" ;;
esac
T=$run/timings.txt
oneline() { tr -s '\n' ' ' | sed 's/ $//'; } # texto del invitado en una línea, conserva las comillas (no xargs)
stamp() { printf '%s %s %s\n' "$(date -u +%FT%TZ)" "$(date +%s)" "$1" >> "$T"; }
log() { printf '[%s] %s\n' "$(date +%T)" "$*"; }
qemu_common=(qemu-system-x86_64 -name "tlania-$fw-$cpu" -machine "$machine" -cpu "$cpu"
             -smp 2 -m "$memory" "${fwargs[@]}" -display none -vga std
             -qmp "unix:$run/qmp.sock,server=on,wait=off"
             -drive "file=$run/disk.qcow2,if=virtio,format=qcow2,cache=unsafe,discard=unmap")

# los dos discos de la instalación: AHCI (ide-cd en los puertos SATA de q35) o un solo controlador virtio-scsi
# (VirtioScsiDxe de OVMF, arranque virtio-scsi de SeaBIOS); las unidades son las mismas.
# El orden de arranque: -boot order=dc en AHCI; solo bootindex en scsi (QEMU: no los combine)
cdargs=(-drive "if=none,id=cd0,media=cdrom,readonly=on,file=$iso"
        -drive "if=none,id=cd1,media=cdrom,readonly=on,file=$run/answers.iso")
bootargs=()
# shellcheck disable=SC2054  # commas belong to the QEMU option value
if [ "$cdbus" = scsi ]; then
    cdargs+=(-device virtio-scsi-pci,id=scsi0
             -device scsi-cd,bus=scsi0.0,scsi-id=0,lun=0,drive=cd0,bootindex=0
             -device scsi-cd,bus=scsi0.0,scsi-id=1,lun=0,drive=cd1)
else
    bootargs=(-boot order=dc)
    cdargs+=(-device ide-cd,drive=cd0,bus=ide.0 -device ide-cd,drive=cd1,bus=ide.1)
fi
log "install: firmware $fw, cpu $cpu, cdrom bus $cdbus, ISO $iso"
stamp install-start
# QEMU termina con el apagado de d-i; el timeout es la protección ante una instalación detenida. F8: el
# firmware a veces nunca inicia el instalador (shim en el DVD AHCI: "Unexpected return from
# initial read: Device Error, buffersize 0", "Failed to load image \EFI\BOOT\grubx64.efi:
# Device Error", luego el respaldo del administrador de arranque "BdsDxe: No bootable option"; visto con el
# host cargado). Cada intento se vigila cada QEMU_ISO_POLL s (por omisión 10): ese texto serial,
# o un disk.qcow2 aún con su tamaño de creación tras --f8-window s, termina ese QEMU (solo su propio pid)
# de inmediato; su registro serial se conserva como serial-install-f8-N.log y la instalación se reintenta
# hasta --f8-retries veces. Un disco escrito nunca es F8: un bloqueo entonces es el timeout de instalación.
f8_serial() { # SERIALLOG: el texto F8 del firmware
    grep -aqF -e 'Unexpected return from initial read: Device Error' \
        -e 'Failed to load image \EFI\BOOT\grubx64.efi: Device Error' \
        -e 'BdsDxe: No bootable option or device was found' "$1" 2>/dev/null
}
attempt=0 f8="" qpid=""
interrupted() { # SIGNAL CODE: detiene el intento en ejecución (el propio grupo de procesos de timeout), conserva la evidencia
    trap - INT TERM HUP
    if [ -n "$qpid" ]; then
        kill -TERM -- "-$qpid" 2>/dev/null || kill -TERM "$qpid" 2>/dev/null || true
        wait "$qpid" 2>/dev/null || true
    fi
    stamp "install-interrupted $1 attempt $attempt"
    echo "qemu-iso-install: interrupted by $1 during install attempt $attempt; QEMU stopped, $run/disk.qcow2 and serial-install.log kept" >&2
    exit "$2"
}
trap 'interrupted SIGINT 130' INT
trap 'interrupted SIGTERM 143' TERM
trap 'interrupted SIGHUP 129' HUP
while :; do
    attempt=$((attempt + 1))
    rm -f "$run/disk.qcow2"
    qemu-img create -q -f qcow2 "$run/disk.qcow2" 20G
    size0=$(stat -c %s "$run/disk.qcow2")
    [ "$fw" = bios ] || cp "$vars" "$run/ovmf-vars.fd"
    timeout -k 30 "$itimeout" "${qemu_common[@]}" -nic none "${bootargs[@]}" "${cdargs[@]}" \
        -serial "file:$run/serial-install.log" &
    qpid=$!
    f8="" waited=0
    while kill -0 "$qpid" 2>/dev/null; do
        sleep "$poll"; waited=$((waited + poll))
        if f8_serial "$run/serial-install.log" && [ "$(stat -c %s "$run/disk.qcow2")" = "$size0" ]; then
            f8="firmware could not load grubx64.efi from the DVD (serial)"
        elif [ "$waited" -ge "$f8window" ] && [ "$(stat -c %s "$run/disk.qcow2")" = "$size0" ]; then
            f8="disk not written after ${waited}s"
        fi
        if [ -n "$f8" ]; then
            # mejor esfuerzo: la pantalla del intento fallido
            printf '%s' '{"execute":"qmp_capabilities"}{"execute":"screendump","arguments":{"filename":"'"$run/f8-screen-$attempt.ppm"'"}}' |
                timeout 5 socat - "UNIX-CONNECT:$run/qmp.sock" > /dev/null 2>&1 || true
            kill "$qpid" 2>/dev/null || true
            break
        fi
    done
    rc=0; wait "$qpid" || rc=$?; qpid=""
    [ -n "$f8" ] || break
    mv "$run/serial-install.log" "$run/serial-install-f8-$attempt.log" 2>/dev/null || true
    stamp "install-f8 attempt $attempt: $f8"
    [ "$attempt" -le "$f8retries" ] || break
    log "install: F8 on attempt $attempt ($f8), retrying ($attempt of $f8retries retries)"
done
qpid=""
trap - INT TERM HUP
if [ -n "$f8" ]; then
    msg="F8: firmware could not read the installer from the DVD ($attempt attempt$([ "$attempt" = 1 ] || echo s); serial-install-f8-*.log)"
    {
        echo "local qemu firmware $fw cpu $cpu$([ "$cdbus" = scsi ] || echo " cdrom-bus $cdbus")"
        provenance
        awk 'NR>1{print $3, $2-p} {p=$2}' "$T" | sed 's/^/seconds since previous step: /'
        echo "$msg"
        echo "failure class: harness/firmware (F8), not a product failure"
        echo "result RED"
    } > "$run/summary.txt"
    cat "$run/summary.txt"
    echo "qemu-iso-install: $msg" >&2
    exit 3
fi
[ "$rc" = 0 ] || { stamp "install-failed rc=$rc"; die "install did not power off cleanly (rc $rc; 124 = timeout ${itimeout}s)"; }
stamp install-end
grep -a 'TLANIA-LATE-DONE' "$run/serial-install.log" | tr -d '\r' > "$run/late-marker.txt" ||
    die "no TLANIA-LATE-DONE marker on the serial port: late.sh did not run"
log "install powered off: $(cat "$run/late-marker.txt")"

sshc=(ssh -F none -i "$run/id_ed25519" -p "$sport" -o UserKnownHostsFile="$run/known_hosts"
      -o StrictHostKeyChecking=accept-new -o ConnectTimeout=10 -o BatchMode=yes root@127.0.0.1)
boot() { # RESTRICT(on|off) SERIALLOG: arranca el disco instalado en segundo plano, espera SSH
    "${qemu_common[@]}" -boot order=c -daemonize -pidfile "$run/qemu.pid" \
        -nic "user,model=virtio-net-pci,restrict=$1,hostfwd=tcp:127.0.0.1:$sport-:22,hostfwd=tcp:127.0.0.1:$hport-:443" \
        -serial "file:$2"
    waited=0
    until "${sshc[@]}" true 2>/dev/null; do
        [ "$waited" -lt "$ftimeout" ] || { stamp ssh-timeout; die "no SSH after ${ftimeout}s"; }
        sleep 10; waited=$((waited + 10))
    done
}
stamp firstboot-start
boot on "$run/serial-firstboot.log"
stamp ssh-up
markers='test -e /var/lib/tlania-firstboot/pending || test -e /var/lib/tlania-firstboot/firewall-pending || test -e /installamp'
while "${sshc[@]}" "$markers" 2>/dev/null; do
    [ "$waited" -lt "$ftimeout" ] || { stamp firstboot-timeout; die "first-boot markers still present after ${ftimeout}s"; }
    sleep 15; waited=$((waited + 15))
done
stamp firstboot-end
"${sshc[@]}" 'systemctl show -p ActiveState,Result,ExecMainStatus tlania-firstboot.service; journalctl -b -u tlania-firstboot --no-pager | tail -40' \
    > "$run/firstboot-journal.txt" 2>&1 || true
log "first boot complete (offline)"

"${sshc[@]}" 'umask 077; cat > /root/t175-admin.pw' < "$run/admin.pw"
case $cpu in qemu64|kvm64) row=v1 ;; Nehalem*) row=v2 ;; *) row=host ;; esac
set +e
"${sshc[@]}" bash -s /root/t175-admin.pw "$row" "$fw" < "$here/../iso/lib/guest-checks.sh" > "$run/checks.txt" 2>&1
crc=$?
set -e
"${sshc[@]}" 'rm -f /root/t175-admin.pw; dpkg-query -W' > "$run/dpkg-query.txt"
"${sshc[@]}" 'systemctl list-unit-files --state=enabled --no-legend --plain' > "$run/units-enabled.txt"
set +e
bash "$here/../iso/lib/inventory-check.sh" "$run/dpkg-query.txt" "$inv_pkgs" "$inv_net" > "$run/inventory.txt" 2>&1
irc=$?
set -e
"${sshc[@]}" 'mokutil --sb-state 2>&1 | head -1; cat /sys/firmware/efi/fw_platform_size 2>/dev/null || echo bios-boot' \
    > "$run/firmware.txt" 2>&1 || true
stamp "checks-end rc=$crc inventory rc=$irc"

src=0 rest=""
for st in $stages; do [ "$st" = checks ] || rest="$rest $st"; done
: > "$run/stages.txt"
if [ -n "$rest" ]; then
    # 4 reinicio con ruta hacia afuera; 5 etapas
    pid=$(cat "$run/qemu.pid")
    # fuente en línea de Tlania desactivada (aún no publicada); un espejo de Debian solo cuando el invitado no
    # tiene ninguno habilitado (la instalación de la ISO escribe las fuentes de Debian; la etapa setup de la batería
    # instala sus herramientas de compilación desde ellas): lab/guest-online-sources.sh
    "${sshc[@]}" bash -s < "$here/guest-online-sources.sh" > "$run/apt-online.txt"
    sed -n 's/^disabled //p' "$run/apt-online.txt" > "$run/apt-disabled.txt"
    [ ! -s "$run/apt-disabled.txt" ] ||
        echo "test-only guest change: online Tlania apt source disabled (unpublished): $(oneline < "$run/apt-disabled.txt")" >> "$run/stages.txt"
    ! grep -q '^added ' "$run/apt-online.txt" ||
        echo "test-only guest change: Debian mirror source $(sed -n 's/^added //p' "$run/apt-online.txt") (battery build tools)" >> "$run/stages.txt"
    "${sshc[@]}" 'systemctl poweroff' 2>/dev/null || true
    for _ in $(seq 1 60); do kill -0 "$pid" 2>/dev/null || break; sleep 2; done
    ! kill -0 "$pid" 2>/dev/null || die "the guest did not power off for the reboot"
    stamp reboot-start
    boot off "$run/serial-stages.log"
    stamp reboot-ssh-up
    set +e
    "$here/qemu-iso-stages.sh" --run-dir "$run" --ssh-port "$sport" --stages "${rest# }" \
        ${battery_stages:+--battery "$battery_stages"} > "$run/stages-run.log" 2>&1
    src=$?
    set -e
    stamp "stages-end rc=$src"
fi
{
    echo "local qemu firmware $fw cpu $cpu$([ "$cdbus" = scsi ] || echo " cdrom-bus $cdbus")"
    provenance "$run/dpkg-query.txt"
    awk 'NR>1{print $3, $2-p} {p=$2}' "$T" | sed 's/^/seconds since previous step: /'
    echo "late marker: $(cat "$run/late-marker.txt")"
    echo "firmware (guest): $(oneline < "$run/firmware.txt")"
    echo "checks: $(grep -E '^RESUMEN' "$run/checks.txt")"
    grep -E '^FAIL' "$run/checks.txt" || true
    echo "inventory ($(basename "$inv_pkgs") + $(basename "$inv_net")): $(grep -E '^RESUMEN' "$run/inventory.txt" || echo "error rc=$irc")"
    grep -E '^FAIL|^inventory-check' "$run/inventory.txt" || true
    cat "$run/stages.txt"
    echo "packages $(wc -l < "$run/dpkg-query.txt")"
    if [ "$crc" = 0 ] && [ "$irc" = 0 ] && [ "$src" = 0 ]; then echo "result GREEN"; else echo "result RED"; fi
} > "$run/summary.txt"
cat "$run/summary.txt"
[ "$crc" = 0 ] && [ "$irc" = 0 ] && [ "$src" = 0 ]
