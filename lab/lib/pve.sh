# shellcheck shell=bash
# Guarded Proxmox lab helpers for T19.1b (from-zero run). Source it, never run it.
#
# Hard lab rules (odd/tasks/tlania-debian13/phase-19-validation.md, docs/proxmox-lab.md):
#   - only VMIDs 200-249 are ever named: every helper that receives a VMID (an argument, a
#     /qemu/<id> or /lxc/<id> path segment, a vmid=/newid= parameter or the id field of a task
#     UPID) calls lab_vmid_ok FIRST and refuses before the environment file is read and before
#     any network call;
#   - secrets only through the pve_auth_header function of the lab environment file
#     (TLANIA_PVE_ENV, default ~/tlania-lab/pve.env, sourced at run time, never printed): the
#     API token reaches curl through a file descriptor (-H @<(...)), never through argv; xtrace
#     is switched off inside every helper; curl's own error text (which names the host) is not
#     shown, only its exit code;
#   - no address and no secret is written in this file. lab_guest_addr stores the guest address
#     in LAB_GUEST_ADDR for the caller to use and prints nothing.
#
# Functions (all return non-zero on refusal or failure; none calls exit):
#   lab_vmid_ok VMID                 0 for 200..249 written as a plain decimal; else prints the
#                                    refused value on stderr and returns 1
#   lab_api METHOD PATH [curl args]  JSON body on stdout; fails unless HTTP 2xx
#   lab_task_wait UPID [timeout]     polls /nodes/<node>/tasks/<UPID>/status with the RAW UPID
#                                    (percent-encoding it never matches: docs/proxmox-lab.md)
#   lab_vm_status VMID               power state of a QEMU guest
#   lab_require_tag VMID             the guest carries the owner tag (LAB_OWNER_TAG) set by the
#                                    lab scripts at creation
#   lab_vm_rollback VMID SNAPSHOT    rollback and wait for the task
#   lab_vm_start VMID                start (when not running) and wait for the task
#   lab_guest_agent_wait VMID [timeout]  until the guest agent answers a ping
#   lab_guest_addr VMID              first global IPv4 of the guest (agent) -> LAB_GUEST_ADDR
#   lab_iso_upload FILE SHA256 [STORAGE]  upload to the ISO storage (recipe 4); Proxmox checks
#                                    the sha256 after the transfer (checksum-algorithm=sha256)
# Tunables: LAB_POLL_INTERVAL (seconds, default 3), LAB_ISO_STORAGE (default storage_isos).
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

# _lab_guard_path PATH: every VMID or UPID named in the path is checked.
_lab_guard_path() {
    local p=$1 prev='' seg q kv
    case $p in
        /*) ;;
        *) _lab_err "API path must start with /: '$p'"; return 1 ;;
    esac
    if [[ $p =~ [[:space:]%] ]] || [[ $p == *..* ]]; then
        _lab_err "refused API path (space, percent-encoding or ..): '$p'"
        return 1
    fi
    local -a segs kvs
    IFS=/ read -r -a segs <<<"${p%%\?*}"
    for seg in "${segs[@]}"; do
        case $prev in qemu | lxc) lab_vmid_ok "$seg" || return 1 ;; esac
        case $seg in UPID:*) _lab_upid_ok "$seg" || return 1 ;; esac
        prev=$seg
    done
    if [[ $p == *\?* ]]; then
        q=${p#*\?}
        IFS='&' read -r -a kvs <<<"$q"
        for kv in "${kvs[@]}"; do
            case $kv in vmid=* | newid=* | target-vmid=*) lab_vmid_ok "${kv#*=}" || return 1 ;; esac
        done
    fi
    return 0
}

# _lab_guard_args CURL-ARGS...: vmid=/newid= form fields are VMIDs too.
_lab_guard_args() {
    local a
    for a in "$@"; do
        case $a in vmid=* | newid=* | target-vmid=*) lab_vmid_ok "${a#*=}" || return 1 ;; esac
    done
    return 0
}

_lab_env_load() {
    local -
    set +x
    [ -z "${_LAB_ENV_LOADED:-}" ] || return 0
    local f=${TLANIA_PVE_ENV:-$HOME/tlania-lab/pve.env}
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
    case $method in GET | POST | PUT | DELETE) ;; *) _lab_err "unknown method '$method'"; return 2 ;; esac
    _lab_guard_path "$path" || return 1
    _lab_guard_args "$@" || return 1
    _lab_env_load || return 1
    # -k: the lab host uses the self-signed Proxmox certificate. -s without -S: curl's error
    # text names the host, so only its exit code is reported.
    body=$(curl -s -k -X "$method" -H @<(pve_auth_header) -w '\n%{http_code}' \
        "https://$PVE_API_HOST:$PVE_API_PORT/api2/json$path" "$@")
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

lab_vm_status() {
    lab_vmid_ok "${1-}" || return 1
    _lab_env_load || return 1
    lab_api GET "/nodes/$PVE_NODE/qemu/$1/status/current" | jq -r '.data.status // "unknown"'
}

lab_require_tag() {
    local tags
    lab_vmid_ok "${1-}" || return 1
    _lab_env_load || return 1
    tags=$(lab_api GET "/nodes/$PVE_NODE/qemu/$1/config" | jq -r '.data.tags // ""') || return 1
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
    local file=${1-} sum=${2-} storage=${3:-${LAB_ISO_STORAGE:-storage_isos}} out
    [ -r "$file" ] || { _lab_err "ISO not readable: $file"; return 1; }
    [[ $sum =~ ^[0-9a-f]{64}$ ]] || { _lab_err "not a sha256: '$sum'"; return 1; }
    [[ $storage =~ ^[A-Za-z][A-Za-z0-9_-]*$ ]] || { _lab_err "bad storage name '$storage'"; return 1; }
    [[ $(basename "$file") =~ ^[A-Za-z0-9][A-Za-z0-9._+-]*\.iso$ ]] || { _lab_err "bad ISO file name"; return 1; }
    _lab_env_load || return 1
    out=$(lab_api POST "/nodes/$PVE_NODE/storage/$storage/upload" \
        --form-string content=iso --form-string checksum-algorithm=sha256 \
        --form-string "checksum=$sum" -F "filename=@$file") || return 1
    lab_task_wait "$(_lab_upid_of "$out")" "${LAB_TASK_TIMEOUT:-1800}"
}
