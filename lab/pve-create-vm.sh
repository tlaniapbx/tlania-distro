#!/usr/bin/env bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# Crea una VM Debian 13 en el laboratorio Proxmox de Tlania a partir de la ISO de instalación
# desatendida (lab/build-preseed-iso.sh), espera la instalación y toma el snapshot "clean".
#
#   lab/pve-create-vm.sh VMID --name NAME [--cores N] [--memory MB] [--disk GB]
#                             [--iso VOLID] [--storage NAME] [--cpu TYPE]
#                             [--secure-boot] [--install-timeout SECONDS]
#
# Hardware: q35, OVMF (Secure Boot apagado salvo con --secure-boot), disco virtio-scsi
# en qcow2 (los snapshots en un almacenamiento de directorio lo necesitan), red virtio en el
# puente del laboratorio, consola serial, agente de invitado. El disco va primero en el orden
# de arranque: vacío, el firmware pasa a la ISO; ya instalado, la ISO
# nunca vuelve a arrancar (borra el disco sin preguntar).
set -euo pipefail
# shellcheck source-path=SCRIPTDIR source=lib.sh
. "$(dirname "$0")/lib.sh"

usage() { sed -n '2,14p' "$0" | sed 's/^# \{0,1\}//'; }

[ $# -ge 1 ] || { usage >&2; exit 2; }
case $1 in -h|--help) usage; exit 0 ;; esac
vmid=$1
shift
name="" cores=2 memory=4096 disk=20 iso="" storage="" cpu=host enrolled=0 install_timeout=3600
while [ $# -gt 0 ]; do
    case $1 in
        --name) name=$2; shift 2 ;;
        --cores) cores=$2; shift 2 ;;
        --memory) memory=$2; shift 2 ;;
        --disk) disk=$2; shift 2 ;;
        --iso) iso=$2; shift 2 ;;
        --storage) storage=$2; shift 2 ;;
        --cpu) cpu=$2; shift 2 ;;
        --secure-boot) enrolled=1; shift ;;
        --install-timeout) install_timeout=$2; shift 2 ;;
        -h|--help) usage; exit 0 ;;
        *) lab_die "unknown option: $1" ;;
    esac
done
[[ $name =~ ^[a-z][a-z0-9-]{1,62}$ ]] || lab_die "--name NAME is required (lower case letters, digits, hyphens)"

lab_init
lab_require_vmid "$vmid"
lab_require_absent "$vmid"
storage=${storage:-${PVE_TEST_STORAGE_DISK:?PVE_TEST_STORAGE_DISK is not set (lab environment file)}}
iso_storage=${PVE_TEST_STORAGE_ISO:?PVE_TEST_STORAGE_ISO is not set (lab environment file)}
if [ -z "$iso" ]; then
    iso=$(lab_api_data GET "/nodes/$LAB_NODE/storage/$iso_storage/content?content=iso" |
        jq -r '[.[].volid | select(test("tlania-lab-debian-13[0-9.]*-amd64-netinst-preseed\\.iso$"))] | sort | last // empty')
    [ -n "$iso" ] || lab_die "no preseed ISO on $iso_storage; build and upload one or pass --iso"
fi

lab_log "creating VM $vmid ($name): $cores vCPU, $memory MB, $disk GB, ISO $iso"
# Síncrono para una VM de disco vacío en algunas versiones, una tarea en otras.
created=$(lab_api_data POST "/nodes/$LAB_NODE/qemu" \
    --data-urlencode "vmid=$vmid" \
    --data-urlencode "name=$name" \
    --data-urlencode "machine=q35" \
    --data-urlencode "cpu=$cpu" \
    --data-urlencode "cores=$cores" \
    --data-urlencode "memory=$memory" \
    --data-urlencode "bios=ovmf" \
    --data-urlencode "efidisk0=$storage:1,format=qcow2,efitype=4m,pre-enrolled-keys=$enrolled" \
    --data-urlencode "scsi0=$storage:$disk,format=qcow2,iothread=1,discard=on" \
    --data-urlencode "scsihw=virtio-scsi-single" \
    --data-urlencode "net0=virtio,bridge=${PVE_TEST_BRIDGE:-vmbr0},firewall=0" \
    --data-urlencode "ide2=$iso,media=cdrom" \
    --data-urlencode "boot=order=scsi0;ide2" \
    --data-urlencode "serial0=socket" \
    --data-urlencode "smbios1=base64=1,serial=$(printf '%s' "$name" | base64 -w0)" \
    --data-urlencode "ostype=l26" \
    --data-urlencode "agent=1" \
    --data-urlencode "tags=$LAB_OWNER_TAG" | jq -r '. // empty')
[[ $created != UPID:* ]] || lab_wait_task "$created"
lab_require_snapshot_feature "$vmid" qemu

lab_task POST "/nodes/$LAB_NODE/qemu/$vmid/status/start"
lab_log "unattended install running (timeout ${install_timeout}s); the guest agent answers once the installed system has booted"
waited=0
until lab_api GET "/nodes/$LAB_NODE/qemu/$vmid/agent/info" | jq -e '.data.result.version' >/dev/null 2>&1; do
    [ "$waited" -lt "$install_timeout" ] || lab_die "install of VM $vmid did not finish in ${install_timeout}s (check the console)"
    sleep 20
    waited=$((waited + 20))
done
lab_log "installed system is up after ~${waited}s"

# Se toma el snapshot con el invitado apagado y la ISO de instalación desconectada.
lab_task POST "/nodes/$LAB_NODE/qemu/$vmid/status/shutdown" --data-urlencode "timeout=120"
lab_wait_status "$vmid" qemu stopped 180
lab_api_data PUT "/nodes/$LAB_NODE/qemu/$vmid/config" \
    --data-urlencode "ide2=none,media=cdrom" --data-urlencode "boot=order=scsi0" >/dev/null
lab_task POST "/nodes/$LAB_NODE/qemu/$vmid/snapshot" \
    --data-urlencode "snapname=clean" \
    --data-urlencode "description=Debian 13 minimal install from ${iso##*/}, powered off"
lab_task POST "/nodes/$LAB_NODE/qemu/$vmid/status/start"
ip=$(lab_wait_ipv4 "$vmid" qemu 300)
printf 'vmid=%s kind=qemu name=%s ipv4=%s snapshot=clean\n' "$vmid" "$name" "$ip"
