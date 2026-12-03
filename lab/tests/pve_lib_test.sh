#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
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

UP='UPID:pve:0001A2B3:00C4D5E6:6740ABCD:qmstart:199:tester@test!fake:'
for v in 199 250 100 9000 '' 20x; do
    refused "lab_vm_start '$v'" lab_vm_start "$v"
    refused "lab_vm_rollback '$v' clean" lab_vm_rollback "$v" clean
    refused "lab_guest_addr '$v'" lab_guest_addr "$v"
    refused "lab_guest_agent_wait '$v'" lab_guest_agent_wait "$v" 1
    refused "lab_require_tag '$v'" lab_require_tag "$v"
    refused "lab_vm_status '$v'" lab_vm_status "$v"
done
refused "lab_api path /qemu/101" lab_api GET /nodes/$FAKE_NODE/qemu/101/status/current
refused "lab_api path /lxc/9000" lab_api GET /nodes/$FAKE_NODE/lxc/9000/config
refused "lab_api path /qemu/2x0" lab_api POST /nodes/$FAKE_NODE/qemu/2x0/status/start
refused "lab_api query vmid=105" lab_api GET '/cluster/nextid?vmid=105'
refused "lab_api form vmid=150" lab_api POST /nodes/$FAKE_NODE/qemu --data-urlencode vmid=150
refused "lab_api form newid=9001" lab_api POST /nodes/$FAKE_NODE/qemu/201/clone --data-urlencode newid=9001
refused "lab_api percent-encoded path" lab_api GET "/nodes/$FAKE_NODE/tasks/UPID%3Apve%3A1/status"
refused "lab_api path with .." lab_api GET /nodes/$FAKE_NODE/qemu/201/../../qemu/101/config
refused "lab_api relative path" lab_api GET nodes/$FAKE_NODE/qemu
refused "lab_api unknown method" lab_api PATCH /version
refused "lab_task_wait UPID of VMID 199" lab_task_wait "$UP"
refused "lab_task_wait not a UPID" lab_task_wait 'pve:12:qmstart'
refused "lab_task_wait UPID in a path of VMID 120" lab_api GET "/nodes/$FAKE_NODE/tasks/${UP/:199:/:120:}/status"

# verifier probes (T19.1b correction, B2): VMIDs in bodies, extra curl arguments, host-wide and
# storage/HA/replication/pool endpoints: all outside the allowlist, refused before any call
refused "body -d vmid=150" lab_api POST /nodes/$FAKE_NODE/qemu -d vmid=150
refused "body -d 'name=x&vmid=150'" lab_api POST /nodes/$FAKE_NODE/qemu -d 'name=x&vmid=150'
refused "body -dvmid=150" lab_api POST /nodes/$FAKE_NODE/qemu -dvmid=150
refused "body --data=vmid=150" lab_api POST /nodes/$FAKE_NODE/qemu --data=vmid=150
refused "body JSON {vmid:150}" lab_api POST /nodes/$FAKE_NODE/qemu -H 'Content-Type: application/json' -d '{"vmid":150}'
refused "body on an allowlisted path" lab_api POST /nodes/$FAKE_NODE/qemu/220/status/start -d 'vmid=150'
refused "query ?name=x&vmid=150" lab_api POST "/nodes/$FAKE_NODE/qemu?name=x&vmid=150"
refused "query ?vmid=200&vmid=150" lab_api POST "/nodes/$FAKE_NODE/qemu?vmid=200&vmid=150"
refused "query on an allowlisted path" lab_api GET "/nodes/$FAKE_NODE/qemu/220/config?vmid=150"
refused "POST /nodes/$FAKE_NODE/stopall" lab_api POST /nodes/$FAKE_NODE/stopall
refused "POST /nodes/$FAKE_NODE/status command=reboot" lab_api POST /nodes/$FAKE_NODE/status --form-string command=reboot
refused "DELETE storage content vm-150-disk-0" lab_api DELETE /nodes/$FAKE_NODE/storage/local-lvm/content/vm-150-disk-0
refused "DELETE /cluster/ha/resources/vm:150" lab_api DELETE /cluster/ha/resources/vm:150
refused "DELETE /cluster/replication/150-0" lab_api DELETE /cluster/replication/150-0
refused "PUT /pools/p?vms=150" lab_api PUT '/pools/p?vms=150'
refused "vzdump all=1" lab_api POST /nodes/$FAKE_NODE/vzdump --form-string all=1 --form-string mode=stop
refused "vzdump vmid=200,150" lab_api POST /nodes/$FAKE_NODE/vzdump --form-string vmid=200,150
refused "extra URL argument" lab_api GET /nodes/$FAKE_NODE/qemu/220/config https://pve.invalid:8006/api2/json/nodes/$FAKE_NODE/qemu/150/status/stop
refused "curl -K config" lab_api GET /nodes/$FAKE_NODE/qemu/220/config -K /dev/null
refused "double slash before the VMID" lab_api GET /nodes/$FAKE_NODE/qemu//150
refused "status/stop is not on the allowlist" lab_api POST /nodes/$FAKE_NODE/qemu/200/status/stop
refused "storage name with digits" lab_api POST /nodes/$FAKE_NODE/storage/vm150/upload --form-string content=iso \
    --form-string checksum-algorithm=sha256 --form-string "checksum=$(printf '0%.0s' {1..64})" -F filename=@/x/a.iso
refused "upload with an extra field" lab_api POST /nodes/$FAKE_NODE/storage/isostore/upload --form-string content=iso \
    --form-string checksum-algorithm=sha256 --form-string "checksum=$(printf '0%.0s' {1..64})" -F filename=@/x/a.iso \
    --form-string vmid=150
refused "upload file with ;type=" lab_api POST /nodes/$FAKE_NODE/storage/isostore/upload --form-string content=iso \
    --form-string checksum-algorithm=sha256 --form-string "checksum=$(printf '0%.0s' {1..64})" -F 'filename=@/x/a.iso;type=x'
refused "upload field twice" lab_api POST /nodes/$FAKE_NODE/storage/isostore/upload --form-string content=iso \
    --form-string content=iso --form-string checksum-algorithm=sha256 -F filename=@/x/a.iso

# a node other than PVE_NODE is refused after the environment is read, still before curl
: > "$FAKE_LOG"; unset _LAB_ENV_LOADED
lab_api GET /nodes/other-$FAKE_NODE/qemu/220/config >/dev/null 2>&1 && bad "foreign node refused" ||
    { grep -q '^curl' "$FAKE_LOG" && bad "foreign node refused before curl" || ok "foreign node refused before curl"; }

# every allowlisted call is accepted (one curl call each)
UP220=${UP/:199:/:220:}
SUM0=$(printf '0%.0s' {1..64})
export FAKE_CURL_BODY='{"data":null}'
for c in "GET /nodes/$FAKE_NODE/qemu/220/config" "GET /nodes/$FAKE_NODE/qemu/220/status/current" \
    "GET /nodes/$FAKE_NODE/qemu/220/agent/network-get-interfaces" "GET /nodes/$FAKE_NODE/tasks/$UP220/status" \
    "POST /nodes/$FAKE_NODE/qemu/220/status/start" "POST /nodes/$FAKE_NODE/qemu/220/agent/ping" \
    "POST /nodes/$FAKE_NODE/qemu/220/snapshot/clean/rollback"; do
    reset
    # shellcheck disable=SC2086  # method and path on purpose
    if lab_api $c >/dev/null 2>&1 && [ "$(grep -c '^curl' "$FAKE_LOG")" -eq 1 ]; then ok "allowed: $c"; else bad "allowed: $c"; fi
done
reset
if lab_api POST /nodes/$FAKE_NODE/storage/isostore/upload --form-string content=iso --form-string checksum-algorithm=sha256 \
    --form-string "checksum=$SUM0" -F filename=@/x/a.iso >/dev/null 2>&1; then ok "allowed: ISO upload with its four fields"
else bad "allowed: ISO upload with its four fields"; fi

# curl's own error text (it names the host) is not shown
reset
cat > "$W/bin/curl" <<'EOT'
#!/bin/sh
echo "curl: (6) Could not resolve host: pve.invalid" >&2; exit 6
EOT
chmod +x "$W/bin/curl"
lab_api GET /nodes/$FAKE_NODE/qemu/220/config 2> "$W/e2" >/dev/null
grep -q 'pve.invalid' "$W/e2" && bad "curl error text hidden" || ok "curl error text (host name) hidden"
fake_bin "$W" >/dev/null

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
lab_api GET /nodes/$FAKE_NODE/qemu/220/config >/dev/null 2>&1 && bad "HTTP 500 returns non-zero" || ok "HTTP 500 returns non-zero"
unset FAKE_CURL_CODE

# --- an API error is never an empty success (lab readiness check, 2026-11-27) ---------------
reset
out=$(FAKE_CURL_CODE=500 lab_vm_status 249 2>/dev/null); rc=$?
[ "$rc" != 0 ] && [ -z "$out" ] && ok "lab_vm_status: an API error (missing VMID) returns non-zero, prints nothing" ||
    bad "lab_vm_status on an API error (rc $rc, out '$out')"
reset
out=$( (set +o pipefail; FAKE_CURL_CODE=500 lab_vm_status 249) 2>/dev/null); rc=$?
[ "$rc" != 0 ] && [ -z "$out" ] && ok "lab_vm_status: non-zero also in a caller without pipefail" || bad "lab_vm_status without pipefail (rc $rc, out '$out')"
reset
out=$(FAKE_CURL_CODE=200 FAKE_CURL_BODY='{"data":{"status":"running"}}' lab_vm_status 249 2>/dev/null); rc=$?
[ "$rc" = 0 ] && [ "$out" = running ] && ok "lab_vm_status: the power state on success" || bad "lab_vm_status on success (rc $rc, out '$out')"
reset
err=$( (set +o pipefail; FAKE_CURL_CODE=500 lab_require_tag 249) 2>&1 >/dev/null); rc=$?
[ "$rc" != 0 ] && grep -q 'API error 500' <<<"$err" && ! grep -q 'has no' <<<"$err" &&
    ok "lab_require_tag: an API error is reported as such, not as a missing tag" || bad "lab_require_tag on an API error (rc $rc: $err)"

# --- the read-only readiness GETs: snapshot list and storage content -------------------------
# allowed: curl is reached with GET and the exact path
allowed() { # NAME PATH
    reset
    if lab_api GET "$2" >/dev/null 2>&1 && grep -q "^curl .*-X GET .*/api2/json$2 " <(calls | sed 's/$/ /'); then ok "$1: allowed"
    else bad "$1: allowed ($(calls | tr '\n' ';'))"; fi
}
export FAKE_CURL_BODY='{"data":[]}'
allowed "GET snapshot list of 249" "/nodes/$FAKE_NODE/qemu/249/snapshot"
allowed "GET storage content" "/nodes/$FAKE_NODE/storage/isostore/content"
allowed "GET storage content ?content=iso" "/nodes/$FAKE_NODE/storage/isostore/content?content=iso"
allowed "GET storage content ?vmid=200" "/nodes/$FAKE_NODE/storage/diskstore/content?vmid=200"
allowed "GET storage content ?content=images&vmid=220" "/nodes/$FAKE_NODE/storage/diskstore/content?content=images&vmid=220"
refused "GET snapshot list of 150" lab_api GET /nodes/$FAKE_NODE/qemu/150/snapshot
refused "GET snapshot list of 250" lab_api GET /nodes/$FAKE_NODE/qemu/250/snapshot
refused "POST snapshot (create) is not on the allowlist" lab_api POST /nodes/$FAKE_NODE/qemu/220/snapshot
refused "GET snapshot list with a query" lab_api GET "/nodes/$FAKE_NODE/qemu/220/snapshot?vmid=150"
refused "GET storage content ?vmid=150" lab_api GET "/nodes/$FAKE_NODE/storage/diskstore/content?vmid=150"
refused "GET storage content ?vmid=220&vmid=150" lab_api GET "/nodes/$FAKE_NODE/storage/diskstore/content?vmid=220&vmid=150"
refused "GET storage content ?content=backup" lab_api GET "/nodes/$FAKE_NODE/storage/diskstore/content?content=backup"
refused "GET storage content ?content=iso&content=iso" lab_api GET "/nodes/$FAKE_NODE/storage/isostore/content?content=iso&content=iso"
refused "GET storage content of a volume" lab_api GET "/nodes/$FAKE_NODE/storage/diskstore/content/vm-150-disk-0"
refused "GET storage content, storage name with digits" lab_api GET "/nodes/$FAKE_NODE/storage/vm150/content"
refused "POST storage content" lab_api POST "/nodes/$FAKE_NODE/storage/isostore/content"
refused "GET storage content with a curl argument" lab_api GET "/nodes/$FAKE_NODE/storage/isostore/content" -d vmid=150
refused "GET storage content ?content=*" lab_api GET "/nodes/$FAKE_NODE/storage/isostore/content?content=*"
refused "GET storage content ?refused "GET storage content with a curl argument" lab_api GET "/nodes/$FAKE_NODE/storage/isostore/content" -d vmid=150content=iso" lab_api GET "/nodes/$FAKE_NODE/storage/isostore/content?&content=iso"
unset FAKE_CURL_BODY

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
lab_api GET /nodes/$FAKE_NODE/qemu/220/config > "$W/x.out" 2> "$W/x.err"
set +x
grep -q 'FAKE-SECRET-VALUE' "$W/x.err" && bad "xtrace shows the token" || ok "xtrace never shows the token"

# no address literal in the T19.1b files (the box's grep, on the files this task owns); the test
# files of lab/tests/ may name what is no lab address, the classes lab/tests/address_literals_test.sh
# allows under lab/: loopback, the QEMU user network and the RFC 5737 documentation ranges.
# Offenders are reported as file:line, never the address.
lit='([0-9]{1,3}\.){3}[0-9]{1,3}'
nolab='^(127[.][0-9]+[.][0-9]+|10[.]0[.]2|192[.]0[.]2|198[.]51[.]100|203[.]0[.]113)[.][0-9]+$'
hits=$({
    grep -nE "$lit" "$LAB_TOP"/lab/lib/pve.sh "$LAB_TOP"/lab/lib/from-zero-stages.sh \
        "$LAB_TOP"/lab/egress-allow.txt "$LAB_TOP"/lab/run-from-zero.sh "$LAB_TOP"/lab/from-zero.sh \
        "$LAB_TOP"/lab/compare-rc.sh | cut -d: -f1,2
    grep -noE "$lit" "$LAB_TOP"/lab/tests/*.sh | awk -F: -v ok="$nolab" '$NF !~ ok { print $1 ":" $2 }'
} | sed "s#^$LAB_TOP/##" | sort -u | tr '\n' ' ')
if [ -n "$hits" ]; then
    bad "address literal in a T19.1b file: $hits"
else
    ok "no address literal in the T19.1b files"
fi

summary
