# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# shellcheck shell=bash
# Guarded Proxmox lab helpers for T19.1b (from-zero run). Source it, never run it.
#
# Hard lab rules (odd/tasks/tlania-debian13/phase-19-validation.md, docs/proxmox-lab.md):
#   - only VMIDs 200-249 are ever named: every helper that receives a VMID calls lab_vmid_ok
#     FIRST, and lab_api only makes the calls of its allowlist (below), checking the VMID or
#     task UPID in the path, before the environment file is read and before any network call;
#   - secrets only through the pve_auth_header (API) and pve_ssh (lab_vm_stop) functions of the lab environment file
#     (TLANIA_PVE_ENV, default $TLANIA_LAB/pve.env, sourced at run time, never printed): the
#     API token reaches curl through a file descriptor (-H @<(...)), never through argv; xtrace
#     is switched off inside every helper; curl's own error text (which names the host) is not
#     shown, only its exit code;
#   - no address and no secret is written in this file. lab_guest_addr stores the guest address
#     in LAB_GUEST_ADDR for the caller to use and prints nothing.
#
# Functions (all return non-zero on refusal or failure; none calls exit):
#   lab_vmid_ok VMID                 0 for 200..249 written as a plain decimal; else prints the
#                                    refused value on stderr and returns 1
#   lab_api METHOD PATH [upload args]  JSON body on stdout; fails unless HTTP 2xx; refuses
#                                    any call outside the allowlist below
#   lab_task_wait UPID [timeout]     polls /nodes/<node>/tasks/<UPID>/status with the RAW UPID
#                                    (percent-encoding it never matches: docs/proxmox-lab.md)
#   lab_vm_status VMID               power state of a QEMU guest
#   lab_require_tag VMID             the guest carries the owner tag (LAB_OWNER_TAG) set by the
#                                    lab scripts at creation
#   lab_vm_rollback VMID SNAPSHOT    rollback and wait for the task
#   lab_vm_start VMID                start (when not running) and wait for the task
#   lab_vm_stop VMID                 hard stop through pve_ssh "qm stop VMID" (status/stop stays
#                                    off the API allowlist); the host's output is discarded
#   lab_guest_agent_wait VMID [timeout]  until the guest agent answers a ping
#   lab_guest_addr VMID              first global IPv4 of the guest (agent) -> LAB_GUEST_ADDR
#   lab_ref_ok REF                   0 for a git branch, tag or commit name usable as --tests-ref
#                                    (no option, no "..", no blank or shell character)
#   lab_iso_upload FILE SHA256 [STORAGE]  upload to the ISO storage (recipe 4); Proxmox checks
#                                    the sha256 after the transfer (checksum-algorithm=sha256)
# Tunables: LAB_POLL_INTERVAL (seconds, default 3), LAB_ISO_STORAGE (default: PVE_TEST_STORAGE_ISO
# from the lab environment file).
#
# lab/lib.sh (older T13.2 helpers) also defines an lab_api, without the VMID guard; a script
# sources one of the two, never both.

LAB_VMID_MIN=200
LAB_VMID_MAX=249
LAB_OWNER_TAG=${LAB_OWNER_TAG:-tlania-test}

_lab_err() { printf 'lab: %s\n' "$*" >&2; }

lab_vmid_ok() {
    local v=${1-}
    if [[ $v =~ ^[1-9][0-9]{0,8}$ ]] && [ "$v" -ge "$LAB_VMID_MIN" ] && [ "$v" -le "$LAB_VMID_MAX" ]; then
        return 0
    fi
    _lab_err "refused VMID '$v': only $LAB_VMID_MIN-$LAB_VMID_MAX may be named"
    return 1
}

lab_ref_ok() {
    [[ ${1-} =~ ^[A-Za-z0-9][A-Za-z0-9._/+-]*$ ]] && [[ $1 != *..* ]] && return 0
    _lab_err "refused revision '${1-}': a branch, tag or commit name"
    return 1
}

# _lab_upid_ok UPID: well-formed task id; a numeric id field is a VMID and goes through the guard.
_lab_upid_ok() {
    local u=$1 id
    if ! [[ $u =~ ^UPID:[A-Za-z0-9][A-Za-z0-9.-]*:[0-9A-Fa-f]{8}:[0-9A-Fa-f]{8}:[0-9A-Fa-f]{8}:[A-Za-z0-9_-]+:([^:/?%[:space:]]*):[^:/?%[:space:]]+:$ ]]; then
        _lab_err "not a raw task id: '$u'"
        return 1
    fi
    id=${BASH_REMATCH[1]}
    [ -z "$id" ] || [[ ! $id =~ ^[0-9]+$ ]] || lab_vmid_ok "$id"
}

# lab_api accepts ONLY the calls the T19.1b helpers make (allowlist, checked before the
# environment file is read):
#   GET  /nodes/<node>/qemu/<vmid>/config | status/current | agent/network-get-interfaces
#   GET  /nodes/<node>/qemu/<vmid>/snapshot          (snapshot list, readiness checks)
#   GET  /nodes/<node>/storage/<storage>/content[?Q] (volume list, readiness checks); Q holds at
#        most content=iso|images and vmid=<vmid>, each once, joined by &
#   GET  /nodes/<node>/tasks/<raw UPID>/status
#   POST /nodes/<node>/qemu/<vmid>/status/start | agent/ping
#   POST /nodes/<node>/qemu/<vmid>/snapshot/<name>/rollback
#   POST /nodes/<node>/storage/<storage>/upload   with exactly --form-string content=iso,
#        --form-string checksum-algorithm=sha256, --form-string checksum=<sha256> and
#        -F filename=@<absolute .iso path>
# No other query string, no other method, no other curl argument (no -d, -K, -H, extra URL...).
# <vmid> goes through lab_vmid_ok, the UPID through _lab_upid_ok; <name> and <storage> hold no
# digits, so no number reaches the host unchecked. <node> must equal PVE_NODE (checked after load).
_LAB_RE_NODE='[A-Za-z][A-Za-z0-9.-]{0,62}'
_LAB_RE_NAME='[A-Za-z][A-Za-z_-]{0,39}'

# _lab_route_ok METHOD PATH ARGS...: sets _LAB_ROUTE_NODE; non-zero (with a message) otherwise.
_lab_route_ok() {
    local m=$1 p=$2 n=$_LAB_RE_NODE nm=$_LAB_RE_NAME upload=0
    shift 2
    _LAB_ROUTE_NODE=''
    if [ "$m" = GET ] && [[ $p =~ ^/nodes/($n)/qemu/([^/]+)/(config|status/current|agent/network-get-interfaces|snapshot)$ ]]; then
        _LAB_ROUTE_NODE=${BASH_REMATCH[1]}
        lab_vmid_ok "${BASH_REMATCH[2]}" || return 1
    elif [ "$m" = GET ] && [[ $p =~ ^/nodes/($n)/storage/($nm)/content(\?([^/]*))?$ ]]; then
        _LAB_ROUTE_NODE=${BASH_REMATCH[1]}
        _lab_content_query_ok "${BASH_REMATCH[4]}" || { _lab_err "refused query on $m $p"; return 1; }
    elif [ "$m" = GET ] && [[ $p =~ ^/nodes/($n)/tasks/([^/]+)/status$ ]]; then
        _LAB_ROUTE_NODE=${BASH_REMATCH[1]}
        _lab_upid_ok "${BASH_REMATCH[2]}" || return 1
    elif [ "$m" = POST ] && [[ $p =~ ^/nodes/($n)/qemu/([^/]+)/(status/start|agent/ping)$ ]]; then
        _LAB_ROUTE_NODE=${BASH_REMATCH[1]}
        lab_vmid_ok "${BASH_REMATCH[2]}" || return 1
    elif [ "$m" = POST ] && [[ $p =~ ^/nodes/($n)/qemu/([^/]+)/snapshot/($nm)/rollback$ ]]; then
        _LAB_ROUTE_NODE=${BASH_REMATCH[1]}
        lab_vmid_ok "${BASH_REMATCH[2]}" || return 1
    elif [ "$m" = POST ] && [[ $p =~ ^/nodes/($n)/storage/($nm)/upload$ ]]; then
        _LAB_ROUTE_NODE=${BASH_REMATCH[1]}
        upload=1
    else
        _lab_err "refused API call (not on the T19.1b allowlist): $m $p"
        return 1
    fi
    if [ "$upload" = 0 ]; then
        [ $# -eq 0 ] || { _lab_err "refused extra curl arguments on $m $p"; return 1; }
        return 0
    fi
    _lab_upload_args_ok "$@" || { _lab_err "refused upload arguments on $m $p"; return 1; }
}

# _lab_content_query_ok QUERY: empty, or content=iso|images and vmid=<200-249>, each at most once
_lab_content_query_ok() {
    local q=$1 kv seen=' ' fields
    [ -n "$q" ] || return 0
    IFS='&' read -ra fields <<<"$q"
    for kv in "${fields[@]}"; do
        case $kv in
            content=iso | content=images) [[ $seen != *" content "* ]] || return 1; seen="$seen content " ;;
            vmid=*) [[ $seen != *" vmid "* ]] || return 1; lab_vmid_ok "${kv#vmid=}" || return 1; seen="$seen vmid " ;;
            *) return 1 ;;
        esac
    done
    # no empty field (a leading, trailing or doubled &)
    [[ $q != '&'* && $q != *'&' && $q != *'&&'* ]]
}

# _lab_upload_args_ok ARGS...: exactly the four fields of an ISO upload, each once.
_lab_upload_args_ok() {
    local seen=' '
    [ $# -eq 8 ] || return 1
    while [ $# -gt 0 ]; do
        case "$1 $2" in
            "--form-string content=iso") seen="$seen content" ;;
            "--form-string checksum-algorithm=sha256") seen="$seen algo" ;;
            "--form-string checksum="*)
                [[ $2 =~ ^checksum=[0-9a-f]{64}$ ]] || return 1
                seen="$seen sum" ;;
            "-F filename=@"*)
                [[ $2 =~ ^filename=@/[A-Za-z0-9._/+-]+\.iso$ ]] && [[ $2 != *..* ]] || return 1
                seen="$seen file" ;;
            *) return 1 ;;
        esac
        shift 2
    done
    # four pairs and four distinct required fields: each appears exactly once
    [[ $seen == *" content"* && $seen == *" algo"* && $seen == *" sum"* && $seen == *" file"* ]]
}

_lab_env_load() {
    local -
    set +x
    [ -z "${_LAB_ENV_LOADED:-}" ] || return 0
    local f=${TLANIA_PVE_ENV:-${TLANIA_LAB:?set TLANIA_LAB to the private lab directory}/pve.env}
    [ -r "$f" ] || { _lab_err "lab environment file not readable (TLANIA_PVE_ENV)"; return 1; }
    # shellcheck source=/dev/null
    . "$f" >/dev/null 2>&1
    declare -F pve_auth_header >/dev/null || { _lab_err "pve_auth_header not defined by the lab environment file"; return 1; }
    if [ -z "${PVE_API_HOST:-}" ] || [ -z "${PVE_API_PORT:-}" ] || [ -z "${PVE_NODE:-}" ]; then
        _lab_err "PVE_API_HOST, PVE_API_PORT or PVE_NODE missing in the lab environment file"
        return 1
    fi
    [[ $PVE_NODE =~ ^[A-Za-z0-9][A-Za-z0-9.-]*$ ]] || { _lab_err "malformed PVE_NODE"; return 1; }
    _LAB_ENV_LOADED=1
}

lab_api() {
    local -
    set +x
    [ $# -ge 2 ] || { _lab_err "usage: lab_api METHOD PATH [curl args]"; return 2; }
    local method=$1 path=$2 body code rc
    shift 2
    case $method in GET | POST) ;; *) _lab_err "refused method '$method'"; return 1 ;; esac
    _lab_route_ok "$method" "$path" "$@" || return 1
    _lab_env_load || return 1
    [ "$_LAB_ROUTE_NODE" = "$PVE_NODE" ] || { _lab_err "refused node in $path (not PVE_NODE)"; return 1; }
    # -k: the lab host uses the self-signed Proxmox certificate. -s without -S: curl's error
    # text names the host, so only its exit code is reported.
    body=$(curl -s -k -X "$method" -H @<(pve_auth_header) -w '\n%{http_code}' \
        "https://$PVE_API_HOST:$PVE_API_PORT/api2/json$path" "$@" 2>/dev/null)
    rc=$?
    [ "$rc" -eq 0 ] || { _lab_err "API call failed (curl exit $rc): $method $path"; return 1; }
    code=${body##*$'\n'}
    body=${body%$'\n'*}
    if [[ $code != 2* ]]; then
        _lab_err "API error $code on $method $path"
        printf '%s\n' "$body" | head -c 2000 >&2
        return 1
    fi
    printf '%s\n' "$body"
}

lab_task_wait() {
    local upid=${1-} timeout=${2:-600} waited=0 st status exitstatus
    _lab_upid_ok "$upid" || return 1
    _lab_env_load || return 1
    while :; do
        st=$(lab_api GET "/nodes/$PVE_NODE/tasks/$upid/status") || return 1
        status=$(jq -r '.data.status // empty' <<<"$st")
        if [ "$status" = stopped ]; then
            exitstatus=$(jq -r '.data.exitstatus // empty' <<<"$st")
            [ "$exitstatus" = OK ] && return 0
            _lab_err "task failed: '$exitstatus' ($upid)"
            return 1
        fi
        [ "$waited" -lt "$timeout" ] || { _lab_err "task timed out after ${timeout}s ($upid)"; return 1; }
        sleep "${LAB_POLL_INTERVAL:-3}"
        waited=$((waited + ${LAB_POLL_INTERVAL:-3} + 1))
    done
}

# _lab_upid_of JSON: the .data of an asynchronous call.
_lab_upid_of() { jq -r '.data // empty' <<<"$1"; }

# the API answer is captured first: a pipe into jq would hide a failed call (an unknown VMID
# answers HTTP 500) behind jq's exit status when the caller has no pipefail
lab_vm_status() {
    local out
    lab_vmid_ok "${1-}" || return 1
    _lab_env_load || return 1
    out=$(lab_api GET "/nodes/$PVE_NODE/qemu/$1/status/current") || return 1
    jq -r '.data.status // "unknown"' <<<"$out"
}

lab_require_tag() {
    local tags out
    lab_vmid_ok "${1-}" || return 1
    _lab_env_load || return 1
    out=$(lab_api GET "/nodes/$PVE_NODE/qemu/$1/config") || return 1
    tags=$(jq -r '.data.tags // ""' <<<"$out") || return 1
    case ";${tags//,/;};" in
        *";$LAB_OWNER_TAG;"*) return 0 ;;
        *) _lab_err "VMID $1 has no '$LAB_OWNER_TAG' tag (tags: '$tags'); not created by the lab scripts"; return 1 ;;
    esac
}

lab_vm_rollback() {
    local out
    lab_vmid_ok "${1-}" || return 1
    [[ ${2-} =~ ^[A-Za-z][A-Za-z0-9_-]{0,39}$ ]] || { _lab_err "bad snapshot name '${2-}'"; return 1; }
    _lab_env_load || return 1
    out=$(lab_api POST "/nodes/$PVE_NODE/qemu/$1/snapshot/$2/rollback") || return 1
    lab_task_wait "$(_lab_upid_of "$out")" "${LAB_TASK_TIMEOUT:-900}"
}

lab_vm_start() {
    local out state
    lab_vmid_ok "${1-}" || return 1
    _lab_env_load || return 1
    state=$(lab_vm_status "$1") || return 1
    [ "$state" != running ] || return 0
    out=$(lab_api POST "/nodes/$PVE_NODE/qemu/$1/status/start") || return 1
    lab_task_wait "$(_lab_upid_of "$out")" "${LAB_TASK_TIMEOUT:-300}"
}

# lab_vm_stop VMID: the one helper that uses pve_ssh (the lab environment file's SSH helper; no
# credential handled here). The VMID is checked first; qm stop is synchronous; whatever the
# host prints (it may name the host) is discarded, only the exit code is reported.
lab_vm_stop() {
    local -
    set +x
    lab_vmid_ok "${1-}" || return 1
    _lab_env_load || return 1
    declare -F pve_ssh >/dev/null || { _lab_err "pve_ssh not defined by the lab environment file"; return 1; }
    pve_ssh "qm stop $1" >/dev/null 2>&1 || { _lab_err "qm stop $1 failed"; return 1; }
}

lab_guest_agent_wait() {
    local timeout=${2:-300} waited=0
    lab_vmid_ok "${1-}" || return 1
    _lab_env_load || return 1
    until lab_api POST "/nodes/$PVE_NODE/qemu/$1/agent/ping" >/dev/null 2>&1; do
        [ "$waited" -lt "$timeout" ] || { _lab_err "no guest agent on VMID $1 after ${timeout}s"; return 1; }
        sleep "${LAB_POLL_INTERVAL:-3}"
        waited=$((waited + ${LAB_POLL_INTERVAL:-3} + 1))
    done
}

lab_guest_addr() {
    local out
    LAB_GUEST_ADDR=''
    lab_vmid_ok "${1-}" || return 1
    _lab_env_load || return 1
    out=$(lab_api GET "/nodes/$PVE_NODE/qemu/$1/agent/network-get-interfaces") || return 1
    LAB_GUEST_ADDR=$(jq -r '[.data.result[]? | select(.name != "lo") | ."ip-addresses"[]?
        | select(."ip-address-type" == "ipv4") | ."ip-address"
        | select(startswith("127.") or startswith("169.254.") | not)] | first // empty' <<<"$out")
    [ -n "$LAB_GUEST_ADDR" ] || { _lab_err "guest agent of VMID $1 reports no IPv4 address"; return 1; }
}

lab_iso_upload() {
    local file=${1-} sum=${2-} storage=${3:-${LAB_ISO_STORAGE:-}} out
    file=$(readlink -f -- "$file") || file=''
    [ -r "$file" ] || { _lab_err "ISO not readable: $file"; return 1; }
    [[ $sum =~ ^[0-9a-f]{64}$ ]] || { _lab_err "not a sha256: '$sum'"; return 1; }
    [ -z "$storage" ] || [[ $storage =~ ^[A-Za-z][A-Za-z_-]*$ ]] || { _lab_err "bad storage name '$storage'"; return 1; }
    [[ $(basename "$file") =~ ^[A-Za-z0-9][A-Za-z0-9._+-]*\.iso$ ]] || { _lab_err "bad ISO file name"; return 1; }
    _lab_env_load || return 1
    storage=${storage:-${PVE_TEST_STORAGE_ISO:-}}
    [[ $storage =~ ^[A-Za-z][A-Za-z_-]*$ ]] || { _lab_err "no valid ISO storage (STORAGE, LAB_ISO_STORAGE or PVE_TEST_STORAGE_ISO in the lab environment file)"; return 1; }
    out=$(lab_api POST "/nodes/$PVE_NODE/storage/$storage/upload" \
        --form-string content=iso --form-string checksum-algorithm=sha256 \
        --form-string "checksum=$sum" -F "filename=@$file") || return 1
    lab_task_wait "$(_lab_upid_of "$out")" "${LAB_TASK_TIMEOUT:-1800}"
}
