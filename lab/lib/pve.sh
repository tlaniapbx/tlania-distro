# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# shellcheck shell=bash
# Auxiliares protegidos del laboratorio Proxmox para la ejecución from-zero. Cárguelo con source; nunca lo ejecute.
#
# Reglas estrictas del laboratorio (docs/proxmox-lab.md):
#   - solo se nombran VMID 200-249: todo auxiliar que recibe un VMID llama a lab_vmid_ok
#     PRIMERO, y lab_api solo hace las llamadas de su lista de permitidos (abajo), verificando el VMID o
#     el UPID de la tarea en la ruta, antes de leer el archivo de entorno y antes de cualquier llamada de red;
#   - secretos solo mediante las funciones pve_auth_header (API) y pve_ssh (lab_vm_stop) del archivo de entorno del laboratorio
#     (TLANIA_PVE_ENV, por omisión $TLANIA_LAB/pve.env, cargado en tiempo de ejecución, nunca impreso): el
#     token de la API llega a curl por un descriptor de archivo (-H @<(...)), nunca por argv; xtrace
#     se desactiva dentro de cada auxiliar; el texto de error propio de curl (que nombra el host) no se
#     muestra, solo su código de salida;
#   - no se escribe ninguna dirección ni secreto en este archivo. lab_guest_addr guarda la dirección del invitado
#     en LAB_GUEST_ADDR para que la use quien llama y no imprime nada.
#
# Funciones (todas devuelven distinto de cero ante rechazo o fallo; ninguna llama a exit):
#   lab_vmid_ok VMID                 0 para 200..249 escrito como decimal simple; en otro caso imprime el
#                                    valor rechazado en stderr y devuelve 1
#   lab_api METHOD PATH [upload args]  cuerpo JSON en stdout; falla salvo que el HTTP sea 2xx; rechaza
#                                    cualquier llamada fuera de la lista de permitidos de abajo
#   lab_task_wait UPID [timeout]     consulta /nodes/<node>/tasks/<UPID>/status con el UPID SIN CODIFICAR
#                                    (codificado con porcentajes nunca coincide: docs/proxmox-lab.md)
#   lab_vm_status VMID               estado de energía de un invitado QEMU
#   lab_require_tag VMID             el invitado lleva la etiqueta de propietario (LAB_OWNER_TAG) puesta por los
#                                    scripts del laboratorio al crearlo
#   lab_vm_rollback VMID SNAPSHOT    revierte y espera la tarea
#   lab_vm_start VMID                inicia (cuando no está en ejecución) y espera la tarea
#   lab_vm_stop VMID                 detención forzada mediante pve_ssh "qm stop VMID" (status/stop se mantiene
#                                    fuera de la lista de permitidos de la API); se descarta la salida del host
#   lab_guest_agent_wait VMID [timeout]  hasta que el agente de invitado responde a un ping
#   lab_guest_addr VMID              primera IPv4 global del invitado (agente) -> LAB_GUEST_ADDR
#   lab_ref_ok REF                   0 para un nombre de rama, etiqueta o commit de git utilizable como --tests-ref
#                                    (sin opción, sin "..", sin espacio en blanco ni carácter de shell)
#   lab_iso_upload FILE SHA256 [STORAGE]  sube al almacenamiento de ISO; Proxmox verifica
#                                    el sha256 tras la transferencia (checksum-algorithm=sha256)
# Ajustes: LAB_POLL_INTERVAL (segundos, por omisión 3), LAB_ISO_STORAGE (por omisión: PVE_TEST_STORAGE_ISO
# del archivo de entorno del laboratorio).
#
# lab/lib.sh (auxiliares más antiguos) también define un lab_api, sin la protección de VMID; un script
# carga uno de los dos, nunca ambos.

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

# _lab_upid_ok UPID: id de tarea bien formado; un campo de id numérico es un VMID y pasa por la protección.
_lab_upid_ok() {
    local u=$1 id
    if ! [[ $u =~ ^UPID:[A-Za-z0-9][A-Za-z0-9.-]*:[0-9A-Fa-f]{8}:[0-9A-Fa-f]{8}:[0-9A-Fa-f]{8}:[A-Za-z0-9_-]+:([^:/?%[:space:]]*):[^:/?%[:space:]]+:$ ]]; then
        _lab_err "not a raw task id: '$u'"
        return 1
    fi
    id=${BASH_REMATCH[1]}
    [ -z "$id" ] || [[ ! $id =~ ^[0-9]+$ ]] || lab_vmid_ok "$id"
}

# lab_api acepta SOLO las llamadas que hacen estos auxiliares (lista de permitidos, verificada antes de que
# se lea el archivo de entorno):
#   GET  /nodes/<node>/qemu/<vmid>/config | status/current | agent/network-get-interfaces
#   GET  /nodes/<node>/qemu/<vmid>/snapshot          (lista de snapshots, verificaciones de preparación)
#   GET  /nodes/<node>/storage/<storage>/content[?Q] (lista de volúmenes, verificaciones de preparación); Q contiene como
#        máximo content=iso|images y vmid=<vmid>, cada uno una vez, unidos por &
#   GET  /nodes/<node>/tasks/<raw UPID>/status
#   POST /nodes/<node>/qemu/<vmid>/status/start | agent/ping
#   POST /nodes/<node>/qemu/<vmid>/snapshot/<name>/rollback
#   POST /nodes/<node>/storage/<storage>/upload   con exactamente --form-string content=iso,
#        --form-string checksum-algorithm=sha256, --form-string checksum=<sha256> y
#        -F filename=@<ruta absoluta del .iso>
# Ninguna otra cadena de consulta, ningún otro método, ningún otro argumento de curl (sin -d, -K, -H, URL adicional...).
# <vmid> pasa por lab_vmid_ok, el UPID por _lab_upid_ok; <name> y <storage> no contienen
# dígitos, de modo que ningún número llega al host sin verificar. <node> debe ser igual a PVE_NODE (se verifica tras la carga).
_LAB_RE_NODE='[A-Za-z][A-Za-z0-9.-]{0,62}'
_LAB_RE_NAME='[A-Za-z][A-Za-z_-]{0,39}'

# _lab_route_ok METHOD PATH ARGS...: define _LAB_ROUTE_NODE; distinto de cero (con un mensaje) en otro caso.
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

# _lab_content_query_ok QUERY: vacío, o content=iso|images y vmid=<200-249>, cada uno como máximo una vez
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
    # ningún campo vacío (un & inicial, final o duplicado)
    [[ $q != '&'* && $q != *'&' && $q != *'&&'* ]]
}

# _lab_upload_args_ok ARGS...: exactamente los cuatro campos de una subida de ISO, cada uno una vez.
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
    # cuatro pares y cuatro campos requeridos distintos: cada uno aparece exactamente una vez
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
    # -k: el host del laboratorio usa el certificado autofirmado de Proxmox. -s sin -S: el texto de error
    # de curl nombra el host, así que solo se informa su código de salida.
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

# _lab_upid_of JSON: el .data de una llamada asíncrona.
_lab_upid_of() { jq -r '.data // empty' <<<"$1"; }

# primero se captura la respuesta de la API: un pipe hacia jq ocultaría una llamada fallida (un VMID desconocido
# responde HTTP 500) tras el estado de salida de jq cuando quien llama no tiene pipefail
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

# lab_vm_stop VMID: el único auxiliar que usa pve_ssh (el auxiliar SSH del archivo de entorno del laboratorio; aquí no se
# maneja ninguna credencial). El VMID se verifica primero; qm stop es síncrono; lo que
# imprima el host (puede nombrar al host) se descarta, solo se informa el código de salida.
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
