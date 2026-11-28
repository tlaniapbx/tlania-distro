#!/usr/bin/env bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# Lifecycle actions on a lab guest created by these scripts.
#
#   lab/pve-guest.sh VMID --force-owned ACTION [ARG]
#
#   status              power state, tags, snapshots, IPv4 (read-only)
#   start | shutdown | stop
#   snapshot NAME       create a snapshot
#   rollback NAME       return to a snapshot (the guest keeps the snapshot's
#                       power state: "clean" of a VM is powered off)
#   exec -- CMD...      run a command through the guest agent (VM only);
#                       the recovery path when the network of the guest is down
#   destroy             stop and delete the guest with its disks
#
# Every action needs --force-owned and the tag "tlania-test" on the guest,
# so a guest these scripts did not create is never touched.
set -euo pipefail
# shellcheck source-path=SCRIPTDIR source=lib.sh
. "$(dirname "$0")/lib.sh"

usage() { sed -n '2,16p' "$0" | sed 's/^# \{0,1\}//'; }

[ $# -ge 1 ] || { usage >&2; exit 2; }
case $1 in -h|--help) usage; exit 0 ;; esac
vmid=$1
shift
force=0
if [ "${1:-}" = --force-owned ]; then force=1; shift; fi
action=${1:-}
[ -n "$action" ] || { usage >&2; exit 2; }
shift

lab_init
kind=$(lab_require_owned "$vmid" "$force")
base="/nodes/$LAB_NODE/$kind/$vmid"

need_name() { [[ ${1:-} =~ ^[A-Za-z][A-Za-z0-9_-]{0,39}$ ]] || lab_die "snapshot name required"; }

case $action in
    status)
        lab_api_data GET "$base/status/current" | jq -r '"status=\(.status)"'
        lab_api_data GET "$base/config" | jq -r '"tags=\(.tags // "")"'
        lab_api_data GET "$base/snapshot" | jq -r '"snapshots=" + ([.[].name | select(. != "current")] | join(","))'
        printf 'ipv4=%s\n' "$(lab_guest_ipv4 "$vmid" "$kind" 2>/dev/null || true)"
        ;;
    start)
        lab_task POST "$base/status/start"
        ;;
    shutdown)
        lab_task POST "$base/status/shutdown" --data-urlencode "timeout=120"
        ;;
    stop)
        lab_task POST "$base/status/stop"
        ;;
    snapshot)
        need_name "${1:-}"
        lab_require_snapshot_feature "$vmid" "$kind"
        lab_task POST "$base/snapshot" --data-urlencode "snapname=$1"
        ;;
    rollback)
        need_name "${1:-}"
        lab_task POST "$base/snapshot/$1/rollback"
        ;;
    exec)
        [ "$kind" = qemu ] || lab_die "exec works on VMs only (guest agent)"
        [ "${1:-}" = -- ] && shift
        [ $# -ge 1 ] || lab_die "exec needs a command"
        args=()
        for word in "$@"; do args+=(--data-urlencode "command=$word"); done
        pid=$(lab_api_data POST "$base/agent/exec" "${args[@]}" | jq -r '.pid')
        while :; do
            result=$(lab_api_data GET "$base/agent/exec-status?pid=$pid")
            [ "$(jq -r '.exited' <<<"$result")" = 1 ] && break
            sleep 1
        done
        jq -r '."out-data" // empty' <<<"$result"
        jq -r '."err-data" // empty' <<<"$result" >&2
        exit "$(jq -r '.exitcode // 1' <<<"$result")"
        ;;
    destroy)
        if [ "$(lab_guest_status "$vmid" "$kind")" != stopped ]; then
            lab_task POST "$base/status/stop"
        fi
        lab_task DELETE "$base?purge=1"
        lab_log "guest $vmid deleted"
        ;;
    *)
        lab_die "unknown action: $action"
        ;;
esac
