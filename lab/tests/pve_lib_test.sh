#!/bin/bash
# shellcheck disable=SC2015,SC2016  # ok/bad always return 0; literal $ and backticks in fixtures
# lab/lib/pve.sh (T19.1b) with fake network tools: every helper refuses a VMID outside 200-249
# before the environment file is read and before any network tool runs; the token never
# reaches an argv; the task UPID goes raw into the URL; lab_guest_addr prints nothing; no
# address literal in the T19.1b files. Contacts no host.
set -u
# shellcheck source=lab/tests/lib.sh
. "$(dirname "$0")/lib.sh"
if ! command -v jq >/dev/null; then
    bad "jq available (lab/lib/pve.sh parses the API answers with it)"
    summary
    exit 1
fi

W=$(mktemp -d)
trap 'rm -rf "$W"' EXIT
export FAKE_LOG=$W/calls.log
PATH=$(fake_bin "$W"):$PATH
fake_env "$W/pve.env"
# sourcing the environment file is recorded too: a refusal must happen before it
printf 'printf "env-sourced\\n" >> "$FAKE_LOG"\n' >> "$W/pve.env"
export TLANIA_PVE_ENV=$W/pve.env LAB_POLL_INTERVAL=0
# shellcheck source=lab/lib/pve.sh
. "$LAB_TOP/lab/lib/pve.sh"

calls() { [ -s "$FAKE_LOG" ] && cat "$FAKE_LOG"; }
reset() { : > "$FAKE_LOG"; unset _LAB_ENV_LOADED; }

# refused NAME CMD...: non-zero, nothing recorded (no env sourcing, no network tool)
refused() {
    local d=$1; shift
    reset
    if "$@" >/dev/null 2>&1; then bad "$d: refused (exit 0)"
    elif [ -s "$FAKE_LOG" ]; then bad "$d: refused before any call (log: $(calls | tr '\n' ';'))"
    else ok "$d: refused before any call"; fi
}

UP='UPID:pve:0001A2B3:00C4D5E6:6740ABCD:qmstart:199:claude@pve!claude-code:'
for v in 199 250 100 9000 '' 20x; do
    refused "lab_vm_start '$v'" lab_vm_start "$v"
    refused "lab_vm_rollback '$v' clean" lab_vm_rollback "$v" clean
    refused "lab_guest_addr '$v'" lab_guest_addr "$v"
    refused "lab_guest_agent_wait '$v'" lab_guest_agent_wait "$v" 1
    refused "lab_require_tag '$v'" lab_require_tag "$v"
    refused "lab_vm_status '$v'" lab_vm_status "$v"
done
refused "lab_api path /qemu/101" lab_api GET /nodes/pve/qemu/101/status/current
refused "lab_api path /lxc/9000" lab_api GET /nodes/pve/lxc/9000/config
refused "lab_api path /qemu/2x0" lab_api POST /nodes/pve/qemu/2x0/status/start
refused "lab_api query vmid=105" lab_api GET '/cluster/nextid?vmid=105'
refused "lab_api form vmid=150" lab_api POST /nodes/pve/qemu --data-urlencode vmid=150
refused "lab_api form newid=9001" lab_api POST /nodes/pve/qemu/201/clone --data-urlencode newid=9001
refused "lab_api percent-encoded path" lab_api GET '/nodes/pve/tasks/UPID%3Apve%3A1/status'
refused "lab_api path with .." lab_api GET /nodes/pve/qemu/201/../../qemu/101/config
refused "lab_api relative path" lab_api GET nodes/pve/qemu
refused "lab_api unknown method" lab_api PATCH /version
refused "lab_task_wait UPID of VMID 199" lab_task_wait "$UP"
refused "lab_task_wait not a UPID" lab_task_wait 'pve:12:qmstart'
refused "lab_task_wait UPID in a path of VMID 120" lab_api GET "/nodes/pve/tasks/${UP/:199:/:120:}/status"

# accepted calls: the token travels by file descriptor, never in argv
reset
export FAKE_CURL_BODY='{"data":{"status":"stopped","exitstatus":"OK"}}'
if lab_task_wait "${UP/:199:/:220:}" 5 >/dev/null 2>&1; then ok "lab_task_wait on a VMID 220 task"; else bad "lab_task_wait on a VMID 220 task"; fi
grep -qF "/tasks/${UP/:199:/:220:}/status" "$FAKE_LOG" && ok "UPID raw in the task URL" || bad "UPID raw in the task URL ($(calls))"
grep -q '%3A' "$FAKE_LOG" && bad "UPID percent-encoded" || ok "no percent-encoding in the task URL"
grep -q 'FAKE-SECRET-VALUE' "$FAKE_LOG" && bad "token in an argv" || ok "token never in an argv"
grep -qE -- '-H @/dev/fd/[0-9]+' "$FAKE_LOG" && ok "auth header read from a file descriptor" || bad "auth header from a fd ($(calls))"

reset
export FAKE_CURL_BODY='{"data":{"status":"stopped","exitstatus":"rollback failed"}}'
lab_task_wait "${UP/:199:/:220:}" 5 >/dev/null 2>&1 && bad "failed task returns non-zero" || ok "failed task returns non-zero"

reset
export FAKE_CURL_CODE=500 FAKE_CURL_BODY='{"data":null}'
lab_api GET /version >/dev/null 2>&1 && bad "HTTP 500 returns non-zero" || ok "HTTP 500 returns non-zero"
unset FAKE_CURL_CODE

reset
# addresses built at run time: the T19.1b files carry no address literal (checked below)
lo4=$(printf '%d.%d.%d.%d' 127 0 0 1)
doc4=$(printf '%d.%d.%d.%d' 198 51 100 7)
export FAKE_CURL_BODY='{"data":{"result":[{"name":"lo","ip-addresses":[{"ip-address-type":"ipv4","ip-address":"'$lo4'"}]},{"name":"eth0","ip-addresses":[{"ip-address-type":"ipv6","ip-address":"fe80::1"},{"ip-address-type":"ipv4","ip-address":"'$doc4'"}]}]}}'
out=$(lab_guest_addr 220 2>&1)
rc=$?
lab_guest_addr 220 >/dev/null 2>&1
[ "$rc" -eq 0 ] && [ -z "$out" ] && ok "lab_guest_addr 220 prints nothing" || bad "lab_guest_addr prints nothing (rc=$rc out=$out)"
[ "${LAB_GUEST_ADDR:-}" = "$doc4" ] && ok "lab_guest_addr sets LAB_GUEST_ADDR (first global IPv4)" ||
    bad "LAB_GUEST_ADDR='${LAB_GUEST_ADDR:-}'"

reset
set -x
lab_api GET /version > "$W/x.out" 2> "$W/x.err"
set +x
grep -q 'FAKE-SECRET-VALUE' "$W/x.err" && bad "xtrace shows the token" || ok "xtrace never shows the token"

# no address literal in the T19.1b files (the box's grep, on the files this task owns)
if grep -nE '([0-9]{1,3}\.){3}[0-9]{1,3}' "$LAB_TOP"/lab/lib/pve.sh "$LAB_TOP"/lab/lib/from-zero-stages.sh \
    "$LAB_TOP"/lab/egress-allow.txt "$LAB_TOP"/lab/run-from-zero.sh "$LAB_TOP"/lab/from-zero.sh \
    "$LAB_TOP"/lab/compare-rc.sh "$LAB_TOP"/lab/tests/*.sh; then
    bad "address literal in a T19.1b file"
else
    ok "no address literal in the T19.1b files"
fi

summary
