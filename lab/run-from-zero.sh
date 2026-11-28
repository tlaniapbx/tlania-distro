#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# run-from-zero.sh: drive one from-zero build in the Proxmox lab from the dev machine (T19.1b).
# Orchestration only: nothing built here and nothing copied to the builder.
#
#   lab/run-from-zero.sh --tag TAG [--vmid 220] [--out DIR] [--token-stdin] [--upload-iso]
#                        [--from-stage N] [--dry-run]
#
#   1 guard     lab_vmid_ok VMID (200-249) before anything else; the guest must carry the
#               owner tag of the lab scripts
#   2 rollback  VMID back to its snapshot "clean" (recipe 5), then start it
#   3 agent     wait for the guest agent; its IPv4 address is kept in a variable, never printed
#   4 guest     over SSH (lab key of lab-guests.env, as lab/bootstrap-builder.sh): git from the
#               Debian mirror when the clean image lacks it, `git clone --branch TAG` of
#               tlania-distro and `lab/from-zero.sh --tag TAG`; nothing else reaches the guest
#   5 results   DIR/run.tar of the guest's results directory (without the ISO), unpacked in DIR
#   6 upload    with --upload-iso: the ISO copied to DIR, checked against SHA256SUMS, uploaded
#               to the lab ISO storage with Proxmox verifying the sha256 after the transfer
#
#   --tag TAG        rc tag to build (tlania-0.1.0-alpha.3-rc1)
#   --vmid N         builder VM (default 220; refused outside 200-249)
#   --out DIR        results on this machine (default $TLANIA_LAB/from-zero/<UTC stamp>-TAG)
#   --token-stdin    read ONE line from stdin: a read-only GitHub token for the private
#                    repositories. It travels only over the SSH stdin channel and lives in the
#                    environment of the guest processes until it is unset at the end; never in
#                    argv or a log. On the guest, tlania-sounds-es-mx's sources/get-orig.sh writes
#                    it briefly into a 0600 mktemp header file that it deletes (unneeded once the
#                    repositories are public, T20.6). xtrace is switched off for the whole script,
#                    so `bash -x` shows neither the token nor the guest address.
#   --from-stage N   passed to from-zero.sh (debugging; the run is "partial", not evidence)
#   --dry-run        print the plan and exit 0: no environment file, no network call
#
# Access: TLANIA_PVE_ENV (default $TLANIA_LAB/pve.env: pve_auth_header) through lab/lib/pve.sh;
# TLANIA_LAB_GUESTS_ENV (default $TLANIA_LAB/d13/lab-guests.env: LAB_SSH_KEY, LAB_KNOWN_HOSTS).
# Output: DIR/run-timings.tsv ("step<TAB>seconds"), DIR/run-from-zero.log, the guest results
# (from-zero.log, timings.tsv, run.status, sources.tsv, ...). Exit 0 when every step passed,
# 1 when a step failed (named on stderr), 2 usage.
# shellcheck disable=SC2317  # the step_* functions are called through "step_$s"
set +x
set -uo pipefail
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
# shellcheck source=lab/lib/pve.sh
. "$here/lib/pve.sh"

usage() { sed -n '2,/^set -uo/p' "$0" | sed '$d; /^# shellcheck/d; s/^# \{0,1\}//'; }
uerr() { printf 'run-from-zero: %s\n' "$*" >&2; usage >&2; exit 2; }

vmid=220 tag='' out='' token_stdin=0 upload=0 from='' dry=0
while [ $# -gt 0 ]; do
    case $1 in
        --tag) [ $# -ge 2 ] || uerr "--tag needs a value"; tag=$2; shift ;;
        --vmid) [ $# -ge 2 ] || uerr "--vmid needs a value"; vmid=$2; shift ;;
        --out) [ $# -ge 2 ] || uerr "--out needs a value"; out=$2; shift ;;
        --token-stdin) token_stdin=1 ;;
        --upload-iso) upload=1 ;;
        --from-stage) [ $# -ge 2 ] || uerr "--from-stage needs a value"; from=$2; shift ;;
        --dry-run) dry=1 ;;
        -h | --help) usage; exit 0 ;;
        *) uerr "unknown argument '$1'" ;;
    esac
    shift
done
# the guard comes first: nothing below runs for a VMID outside the lab range
lab_vmid_ok "$vmid" || exit 1
[[ $tag =~ ^[A-Za-z0-9][A-Za-z0-9._+-]*$ ]] || uerr "--tag is required (e.g. tlania-0.1.0-alpha.3-rc1)"
[ -z "$from" ] || [[ $from =~ ^[1-9a-z]+$ ]] || uerr "malformed --from-stage '$from'"

GIT_URL=${TLANIA_FZ_GIT_BASE:-https://github.com/tlaniapbx}/tlania-distro.git
[[ $GIT_URL =~ ^https://[A-Za-z0-9./_-]+$ ]] || uerr "malformed TLANIA_FZ_GIT_BASE"
GW=/srv/tlania-from-zero
steps=(guard rollback agent guest results)
[ "$upload" = 0 ] || steps+=(upload)

if [ "$dry" = 1 ]; then
    echo "run-from-zero: dry run (no environment file, no network call)"
    i=1
    for s in "${steps[@]}"; do printf '%d %s\n' "$i" "$s"; i=$((i + 1)); done
    echo "builder VMID $vmid, tag $tag, guest command: git clone --branch $tag $GIT_URL; lab/from-zero.sh --tag $tag${from:+ --from-stage $from}"
    exit 0
fi

out=${out:-${TLANIA_LAB:?set TLANIA_LAB to the private lab directory}/from-zero/$(date -u +%Y%m%dT%H%M%SZ)-$tag}
mkdir -p "$out"
[ -z "$(find "$out" -mindepth 1 -maxdepth 1 | head -1)" ] || uerr "output directory $out is not empty"
exec > >(tee -a "$out/run-from-zero.log") 2>&1
tee_pid=$!
finish() { exec 1>&- 2>&-; wait "$tee_pid" 2>/dev/null; exit "$1"; }
printf 'step\tseconds\n' > "$out/run-timings.tsv"

tok=''
if [ "$token_stdin" = 1 ]; then
    [ ! -t 0 ] || uerr "--token-stdin needs the token on stdin, not a terminal"
    IFS= read -r tok || true
    [ -n "$tok" ] || uerr "--token-stdin: no token on stdin"
fi

guests_env=${TLANIA_LAB_GUESTS_ENV:-${TLANIA_LAB:?set TLANIA_LAB to the private lab directory}/d13/lab-guests.env}
# guest_ssh ARGS...: ssh to the builder; its error text has the address replaced by "<guest>",
# so the address never reaches the terminal or run-from-zero.log.
guest_ssh() {
    local -
    set +x
    ssh -i "$LAB_SSH_KEY" -o UserKnownHostsFile="$LAB_KNOWN_HOSTS" -o StrictHostKeyChecking=accept-new \
        -o BatchMode=yes -o ConnectTimeout=15 -o ServerAliveInterval=60 -o LogLevel=ERROR \
        "root@$LAB_GUEST_ADDR" "$@" 2> >(sed "s/${LAB_GUEST_ADDR//./\\.}/<guest>/g" >&2)
}

step_guard() {
    lab_require_tag "$vmid" || return 1
    [ -r "$guests_env" ] || { _lab_err "guest environment file not readable (TLANIA_LAB_GUESTS_ENV)"; return 1; }
    # shellcheck source=/dev/null
    . "$guests_env"
    [ -r "${LAB_SSH_KEY:-}" ] || { _lab_err "LAB_SSH_KEY not set or not readable"; return 1; }
    LAB_KNOWN_HOSTS=${LAB_KNOWN_HOSTS:-${TLANIA_LAB:?set TLANIA_LAB to the private lab directory}/d13/known_hosts}
    touch "$LAB_KNOWN_HOSTS" || return 1
}
step_rollback() { lab_vm_rollback "$vmid" clean && lab_vm_start "$vmid"; }
step_agent() { lab_guest_agent_wait "$vmid" 600 && lab_guest_addr "$vmid"; }

# The guest program (not secret) travels base64-encoded in the ssh argument; the token, when
# there is one, is the first line of the ssh stdin.
step_guest() {
    local payload
    payload=$(base64 -w0 <<'GUEST'
set -u
IFS= read -r GHTOK || GHTOK=''
export GHTOK
tag=$1 url=$2 w=$3 from=$4
if [ -e "$w" ]; then echo "guest: $w exists: the builder is not clean" >&2; exit 1; fi
if ! command -v git >/dev/null; then
    DEBIAN_FRONTEND=noninteractive apt-get -qq update &&
        DEBIAN_FRONTEND=noninteractive apt-get -y -qq install --no-install-recommends git ca-certificates || exit 1
fi
mkdir -p "$w/src"
if [ -n "$GHTOK" ]; then
    git -c credential.helper= -c 'credential.helper=!f(){ printf "username=x-access-token\npassword=%s\n" "$GHTOK"; }; f' \
        clone -q --depth 1 --branch "$tag" "$url" "$w/src/tlania-distro" || exit 1
else
    git clone -q --depth 1 --branch "$tag" "$url" "$w/src/tlania-distro" || exit 1
fi
set -- --tag "$tag" --work "$w"
[ -z "$from" ] || set -- "$@" --from-stage "$from"
bash "$w/src/tlania-distro/lab/from-zero.sh" "$@"
rc=$?
unset GHTOK
exit $rc
GUEST
)
    printf '%s\n' "$tok" | guest_ssh "printf %s $payload | base64 -d > /dev/shm/tlania-run-from-zero.sh && bash /dev/shm/tlania-run-from-zero.sh '$tag' '$GIT_URL' '$GW' '$from'; rc=\$?; rm -f /dev/shm/tlania-run-from-zero.sh; exit \$rc"
}

step_results() {
    guest_ssh "tar -C '$GW/run' --exclude='./iso/*.iso' -cf - ." > "$out/run.tar" &&
        tar -C "$out" -xf "$out/run.tar"
}

step_upload() {
    local iso sum
    # the from-zero ISO is a LAB ONLY build (iso/build-iso.sh --lab-key): its own names only
    iso=$(guest_ssh "cd '$GW/run/iso' && ls tlania-*-lab-only-amd64.iso" | head -1)
    [[ $iso =~ ^tlania-[A-Za-z0-9.+~-]+-lab-only-amd64\.iso$ ]] || { _lab_err "no lab-only ISO in the guest results"; return 1; }
    guest_ssh "cat '$GW/run/iso/$iso'" > "$out/$iso" || return 1
    sum=$(awk -v n="$iso" '$2 == n || $2 == "*" n {print $1}' "$out/iso/lab-only-SHA256SUMS")
    if [[ ! $sum =~ ^[0-9a-f]{64}$ ]] || [ "$(sha256sum < "$out/$iso" | cut -d' ' -f1)" != "$sum" ]; then
        _lab_err "$iso: sha256 after the copy differs from lab-only-SHA256SUMS"; return 1
    fi
    lab_iso_upload "$out/$iso" "$sum" || return 1
    echo "run-from-zero: $iso uploaded, sha256 $sum verified by Proxmox after the transfer"
}

rc=0
for s in "${steps[@]}"; do
    echo "== $s ($(date -u +%H:%M:%S))"
    t0=$(date +%s)
    "step_$s"
    rc=$?
    printf '%s\t%s\n' "$s" $(($(date +%s) - t0)) >> "$out/run-timings.tsv"
    if [ "$rc" -ne 0 ]; then
        echo "run-from-zero: FAILED at step $s (rc=$rc); logs kept in $out"
        # what the guest produced up to the failure is still worth keeping
        [ "$s" != guest ] || step_results || true
        break
    fi
done
tok=''
unset tok
[ "$rc" -eq 0 ] && echo "run-from-zero: done; results in $out"
[ "$rc" -eq 0 ] && finish 0
finish 1
