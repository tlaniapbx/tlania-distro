#!/usr/bin/env bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# Crea un contenedor LXC Debian en el laboratorio Proxmox de Tlania, lo inicia y toma
# el snapshot "clean".
#
#   lab/pve-create-ct.sh VMID --pubkey FILE [--hostname NAME] [--template FILE]
#                             [--storage NAME] [--cores N] [--memory MB] [--disk GB]
#                             [--privileged]
#
# El contenedor no es privilegiado y usa nesting=1: Debian 13 incluye systemd 257,
# que sin ello no arranca en un contenedor no privilegiado.
set -euo pipefail
# shellcheck source-path=SCRIPTDIR source=lib.sh
. "$(dirname "$0")/lib.sh"

usage() { sed -n '2,10p' "$0" | sed 's/^# \{0,1\}//'; }

[ $# -ge 1 ] || { usage >&2; exit 2; }
case $1 in -h|--help) usage; exit 0 ;; esac
vmid=$1
shift
hostname="" template="debian-13-standard_13.6-1_amd64.tar.zst" storage="local-lvm"
cores=2 memory=2048 disk=8 pubkey="" unprivileged=1
while [ $# -gt 0 ]; do
    case $1 in
        --hostname) hostname=$2; shift 2 ;;
        --template) template=$2; shift 2 ;;
        --storage) storage=$2; shift 2 ;;
        --cores) cores=$2; shift 2 ;;
        --memory) memory=$2; shift 2 ;;
        --disk) disk=$2; shift 2 ;;
        --pubkey) pubkey=$2; shift 2 ;;
        --privileged) unprivileged=0; shift ;;
        -h|--help) usage; exit 0 ;;
        *) lab_die "unknown option: $1" ;;
    esac
done
[ -r "$pubkey" ] || lab_die "--pubkey FILE is required (public key for root)"
hostname=${hostname:-tlania-ct-$vmid}

lab_init
lab_require_vmid "$vmid"
lab_require_absent "$vmid"
iso_storage=${PVE_TEST_STORAGE_ISO:?PVE_TEST_STORAGE_ISO is not set (lab environment file)}

if ! lab_api_data GET "/nodes/$LAB_NODE/storage/$iso_storage/content?content=vztmpl" |
        jq -e --arg v "$iso_storage:vztmpl/$template" 'any(.[]; .volid == $v)' >/dev/null; then
    lab_log "downloading template $template (Proxmox verifies its checksum)"
    lab_task POST "/nodes/$LAB_NODE/aplinfo" \
        --data-urlencode "storage=$iso_storage" --data-urlencode "template=$template"
fi

lab_log "creating CT $vmid ($hostname) on $storage"
lab_task POST "/nodes/$LAB_NODE/lxc" \
    --data-urlencode "vmid=$vmid" \
    --data-urlencode "ostemplate=$iso_storage:vztmpl/$template" \
    --data-urlencode "hostname=$hostname" \
    --data-urlencode "cores=$cores" \
    --data-urlencode "memory=$memory" \
    --data-urlencode "swap=512" \
    --data-urlencode "rootfs=$storage:$disk" \
    --data-urlencode "net0=name=eth0,bridge=${PVE_TEST_BRIDGE:-vmbr0},ip=dhcp" \
    --data-urlencode "unprivileged=$unprivileged" \
    --data-urlencode "features=nesting=1" \
    --data-urlencode "tags=$LAB_OWNER_TAG" \
    --data-urlencode "ssh-public-keys@$pubkey" \
    --data-urlencode "start=0"
lab_require_snapshot_feature "$vmid" lxc

lab_task POST "/nodes/$LAB_NODE/lxc/$vmid/status/start"
ip=$(lab_wait_ipv4 "$vmid" lxc 120)
lab_log "CT $vmid is up; taking snapshot 'clean'"
lab_task POST "/nodes/$LAB_NODE/lxc/$vmid/snapshot" \
    --data-urlencode "snapname=clean" \
    --data-urlencode "description=Fresh container from $template"
printf 'vmid=%s kind=lxc hostname=%s ipv4=%s snapshot=clean\n' "$vmid" "$hostname" "$ip"
