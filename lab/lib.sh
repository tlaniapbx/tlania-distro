#!/usr/bin/env bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# Shared helpers for the Tlania Proxmox lab scripts. Source it, do not run it.
#
# Access data comes from an environment file outside every repository
# (default $TLANIA_LAB/pve.env) that defines PVE_API_HOST, PVE_API_PORT,
# PVE_NODE and the function pve_auth_header. No secret is stored here and
# the API token never reaches a process argument list: curl reads the
# header from a file descriptor.

LAB_VMID_MIN=200
LAB_VMID_MAX=249
LAB_OWNER_TAG=tlania-test
# resolved by lab_init, not at source time: the read-only helpers (lab_require_vmid, used by
# tests/migration) need no lab directory
LAB_ENV_FILE="${TLANIA_PVE_ENV:-${TLANIA_LAB:+$TLANIA_LAB/pve.env}}"

lab_die() { printf 'ERROR: %s\n' "$*" >&2; exit 1; }
lab_log() { printf '[%s] %s\n' "$(date +%H:%M:%S)" "$*" >&2; }

lab_init() {
    local tool
    for tool in curl jq; do
        command -v "$tool" >/dev/null || lab_die "missing tool: $tool"
    done
    [ -n "$LAB_ENV_FILE" ] || lab_die "set TLANIA_LAB to the private lab directory (or TLANIA_PVE_ENV)"
    [ -r "$LAB_ENV_FILE" ] || lab_die "lab environment file not readable: $LAB_ENV_FILE"
    # shellcheck source=/dev/null
    . "$LAB_ENV_FILE"
    declare -F pve_auth_header >/dev/null || lab_die "pve_auth_header is not defined by $LAB_ENV_FILE"
    LAB_API="https://$PVE_API_HOST:$PVE_API_PORT/api2/json"
    LAB_NODE="$PVE_NODE"
}

# lab_api METHOD PATH [curl options...]  -> JSON body on stdout.
# -k: the lab host uses the self-signed Proxmox certificate.
lab_api() {
    local method=$1 path=$2
    shift 2
    curl -sS -k -X "$method" -H @<(pve_auth_header) "$LAB_API$path" "$@"
}

# lab_api_data METHOD PATH [curl options...] -> .data; fails unless HTTP 2xx.
lab_api_data() {
    local body code
    body=$(lab_api "$@" -w '\n%{http_code}') || lab_die "API call failed: $1 $2"
    code=${body##*$'\n'}
    body=${body%$'\n'*}
    [[ $code == 2* ]] || lab_die "API error $code on $1 $2: $body"
    jq '.data' <<<"$body"
}

# lab_wait_task UPID [timeout seconds]. The UPID goes raw in the URL.
lab_wait_task() {
    local upid=$1 timeout=${2:-600} waited=0 status
    [[ $upid == UPID:* ]] || lab_die "not a task id: $upid"
    while :; do
        status=$(lab_api GET "/nodes/$LAB_NODE/tasks/$upid/status")
        if [ "$(jq -r '.data.status' <<<"$status")" = stopped ]; then
            [ "$(jq -r '.data.exitstatus' <<<"$status")" = OK ] && return 0
            lab_die "task failed: $(jq -r '.data.exitstatus' <<<"$status") ($upid)"
        fi
        [ "$waited" -lt "$timeout" ] || lab_die "task timed out after ${timeout}s: $upid"
        sleep 3
        waited=$((waited + 3))
    done
}

# lab_task METHOD PATH [curl options...]: run an asynchronous call and wait.
lab_task() {
    local upid
    upid=$(lab_api_data "$@" | jq -r '.') || exit 1
    lab_wait_task "$upid" "${LAB_TASK_TIMEOUT:-600}"
}

lab_require_vmid() {
    local vmid=$1
    [[ $vmid =~ ^[0-9]+$ ]] || lab_die "VMID must be a number: '$vmid'"
    if [ "$vmid" -lt "$LAB_VMID_MIN" ] || [ "$vmid" -gt "$LAB_VMID_MAX" ]; then
        lab_die "VMID $vmid is outside the lab range $LAB_VMID_MIN-$LAB_VMID_MAX"
    fi
}

# Prints "qemu", "lxc" or nothing when the VMID does not exist.
lab_guest_type() {
    lab_api_data GET "/cluster/resources?type=vm" |
        jq -r --argjson id "$1" '.[] | select(.vmid == $id) | .type'
}

lab_require_absent() {
    local kind
    kind=$(lab_guest_type "$1") || exit 1
    [ -z "$kind" ] || lab_die "VMID $1 already exists ($kind); these scripts never reuse a guest"
}

# lab_require_owned VMID FORCE(0|1): an existing guest is touched only with
# --force-owned and only when it carries the owner tag set at creation.
lab_require_owned() {
    local vmid=$1 force=$2 kind tags
    lab_require_vmid "$vmid"
    kind=$(lab_guest_type "$vmid") || exit 1
    [ -n "$kind" ] || lab_die "VMID $vmid does not exist"
    [ "$force" = 1 ] || lab_die "VMID $vmid exists; pass --force-owned to act on a guest created earlier"
    tags=$(lab_api_data GET "/nodes/$LAB_NODE/$kind/$vmid/config" | jq -r '.tags // ""')
    case ";${tags//,/;};" in
        *";$LAB_OWNER_TAG;"*) ;;
        *) lab_die "VMID $vmid has no '$LAB_OWNER_TAG' tag (tags: '${tags}'); not created by these scripts" ;;
    esac
    printf '%s\n' "$kind"
}

# First global IPv4 address reported by the guest (agent for VMs).
lab_guest_ipv4() {
    local vmid=$1 kind=$2
    if [ "$kind" = qemu ]; then
        lab_api GET "/nodes/$LAB_NODE/qemu/$vmid/agent/network-get-interfaces" |
            jq -r '[.data.result[]? | select(.name != "lo") | ."ip-addresses"[]?
                    | select(."ip-address-type" == "ipv4") | ."ip-address"] | first // empty'
    else
        lab_api GET "/nodes/$LAB_NODE/lxc/$vmid/interfaces" |
            jq -r '[.data[]? | select(.name != "lo") | (.inet // empty) | split("/")[0]] | first // empty'
    fi
}

# lab_wait_ipv4 VMID KIND [timeout] -> address on stdout.
lab_wait_ipv4() {
    local vmid=$1 kind=$2 timeout=${3:-300} waited=0 ip
    while :; do
        ip=$(lab_guest_ipv4 "$vmid" "$kind" 2>/dev/null || true)
        [ -n "$ip" ] && { printf '%s\n' "$ip"; return 0; }
        [ "$waited" -lt "$timeout" ] || lab_die "no IPv4 address on guest $vmid after ${timeout}s"
        sleep 5
        waited=$((waited + 5))
    done
}

lab_guest_status() {
    lab_api GET "/nodes/$LAB_NODE/$2/$1/status/current" | jq -r '.data.status // "unknown"'
}

lab_wait_status() {
    local vmid=$1 kind=$2 want=$3 timeout=${4:-300} waited=0
    while [ "$(lab_guest_status "$vmid" "$kind")" != "$want" ]; do
        [ "$waited" -lt "$timeout" ] || lab_die "guest $vmid did not reach '$want' in ${timeout}s"
        sleep 5
        waited=$((waited + 5))
    done
}

# Snapshots need a storage that supports them (qcow2 on a directory storage
# for VMs; a thin-provisioned or copy-on-write storage for containers).
lab_require_snapshot_feature() {
    local vmid=$1 kind=$2
    [ "$(lab_api GET "/nodes/$LAB_NODE/$kind/$vmid/feature?feature=snapshot" | jq -r '.data.hasFeature')" = 1 ] ||
        lab_die "guest $vmid cannot be snapshotted on its storage"
}
