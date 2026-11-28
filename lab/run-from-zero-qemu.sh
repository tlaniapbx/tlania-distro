#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# run-from-zero-qemu.sh: one from-zero build (T19.1b) on the local QEMU builder of
# lab/qemu-builder.sh (L163: QEMU substitutes the Proxmox lab in phase 19). The Proxmox path,
# with its VMID guard, stays lab/run-from-zero.sh.
#
#   lab/run-from-zero-qemu.sh --tag TAG [--repo URL|DIR] [--out DIR] [--token-stdin]
#                             [--from-stage N] [--to-stage N] [--fetch-iso] [--keep] [--dry-run]
#
#   1 clone     on this machine: git clone --depth 1 --branch TAG of tlania-distro (--repo,
#               default ${TLANIA_FZ_GIT_BASE:-https://github.com/tlaniapbx}/tlania-distro.git);
#               the clone must be exactly at the tag
#   2 rollback  lab/qemu-builder.sh revert (snapshot "clean") + start (per-run SSH key)
#   3 guest     over SSH: that clone (a tar stream) unpacked as /srv/tlania-from-zero/src/
#               tlania-distro, then its own lab/from-zero.sh --tag TAG; nothing else reaches
#               the builder (no git there: the clone travels from here)
#   4 results   DIR/run.tar of the guest's results directory (without the ISO), unpacked in DIR
#   5 iso       with --fetch-iso: the lab-only ISO copied to DIR and checked against
#               lab-only-SHA256SUMS
#   6 stop      lab/qemu-builder.sh stop (also after a failed step; --keep leaves it running)
#
#   --tag TAG        rc tag to build (tlania-0.1.0-alpha.3-rc1)
#   --repo URL|DIR   where the tag is cloned from (a local repository is accepted for dry runs)
#   --out DIR        results (default $TLANIA_LAB/from-zero-qemu/<UTC stamp>-TAG)
#   --token-stdin    read ONE line from stdin: a read-only GitHub token for the private
#                    repositories, used for the clone here and handed to the guest as the first
#                    line of the SSH stdin (as lab/run-from-zero.sh); never in argv or a log
#   --from-stage N   passed to from-zero.sh (the run is "partial", not evidence)
#   --to-stage N     stop after stage N (1-8): the guest stages after N are replaced, through
#                    from-zero.sh's TLANIA_FZ_STAGES seam, by a stop that runs nothing; the guest
#                    then records run.status "partial (to-stage N)" and drops the stop's timing
#                    row. For proving the path (e.g. --to-stage 2: preflight + bootstrap); not
#                    evidence
#   --dry-run        print the plan and exit 0: no clone, no QEMU, no SSH
#
# Output: DIR/run-timings.tsv ("step<TAB>seconds"), DIR/run-from-zero.log, the guest results
# (from-zero.log, timings.tsv, run.status, ...). Exit 0 every step passed, 1 a step failed
# (named), 2 usage. TLANIA_FZ_QEMU_BUILDER replaces lab/qemu-builder.sh (test seam).
set +x
set -uo pipefail
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)

usage() { sed -n '2,/^set -uo/p' "$0" | sed '$d; /^set +x/d; s/^# \{0,1\}//'; }
uerr() { printf 'run-from-zero-qemu: %s\n' "$*" >&2; usage >&2; exit 2; }
# shellcheck disable=SC2317  # only called from the step_* functions, run indirectly
err() { printf 'run-from-zero-qemu: %s\n' "$*" >&2; }

tag='' repo='' out='' token_stdin=0 from='' to='' fetch=0 keep=0 dry=0
while [ $# -gt 0 ]; do
    case $1 in
        --tag) [ $# -ge 2 ] || uerr "--tag needs a value"; tag=$2; shift ;;
        --repo) [ $# -ge 2 ] || uerr "--repo needs a value"; repo=$2; shift ;;
        --out) [ $# -ge 2 ] || uerr "--out needs a value"; out=$2; shift ;;
        --token-stdin) token_stdin=1 ;;
        --from-stage) [ $# -ge 2 ] || uerr "--from-stage needs a value"; from=$2; shift ;;
        --to-stage) [ $# -ge 2 ] || uerr "--to-stage needs a value"; to=$2; shift ;;
        --fetch-iso) fetch=1 ;;
        --keep) keep=1 ;;
        --dry-run) dry=1 ;;
        -h | --help) usage; exit 0 ;;
        *) uerr "unknown argument '$1'" ;;
    esac
    shift
done
[[ $tag =~ ^[A-Za-z0-9][A-Za-z0-9._+-]*$ ]] || uerr "--tag is required (e.g. tlania-0.1.0-alpha.3-rc1)"
[ -z "$from" ] || [[ $from =~ ^[1-9a-z]+$ ]] || uerr "malformed --from-stage '$from'"
[ -z "$to" ] || [[ $to =~ ^[1-8]$ ]] || uerr "--to-stage must be 1-8"
[ -z "$to" ] || [ -z "$from" ] || ! [[ $from =~ ^[0-9]+$ ]] || [ "$from" -le "$to" ] || uerr "--from-stage after --to-stage"
if [ -z "$repo" ]; then
    repo=${TLANIA_FZ_GIT_BASE:-https://github.com/tlaniapbx}/tlania-distro.git
    [[ $repo =~ ^https://[A-Za-z0-9./_-]+$ ]] || uerr "malformed TLANIA_FZ_GIT_BASE"
fi
[ ! -d "$repo" ] || repo=$(cd "$repo" && pwd)
BUILDER=${TLANIA_FZ_QEMU_BUILDER:-$here/qemu-builder.sh}
GW=/srv/tlania-from-zero
steps=(clone rollback guest results)
[ "$fetch" = 0 ] || steps+=(iso)
steps+=(stop)

if [ "$dry" = 1 ]; then
    echo "run-from-zero-qemu: dry run (no clone, no QEMU, no SSH)"
    i=1
    for s in "${steps[@]}"; do printf '%d %s\n' "$i" "$s"; i=$((i + 1)); done
    echo "builder: $BUILDER (revert clean, start), tag $tag from $repo, guest command: lab/from-zero.sh --tag $tag${from:+ --from-stage $from}${to:+ (stop after stage $to)}"
    exit 0
fi

out=${out:-${TLANIA_LAB:?set TLANIA_LAB to the private lab directory}/from-zero-qemu/$(date -u +%Y%m%dT%H%M%SZ)-$tag}
mkdir -p "$out"
[ -z "$(find "$out" -mindepth 1 -maxdepth 1 | head -1)" ] || uerr "output directory $out is not empty"
out=$(cd "$out" && pwd)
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
clone=$out/src/tlania-distro

# shellcheck disable=SC2317  # called indirectly: "step_$s" in the step loop
step_clone() {
    local head want
    mkdir -p "$out/src"
    # shellcheck disable=SC2016  # expanded by git's shell, from the environment
    GHTOK=$tok GIT_TERMINAL_PROMPT=0 git -c credential.helper= -c 'credential.helper=!f(){ [ -n "$GHTOK" ] && printf "username=x-access-token\npassword=%s\n" "$GHTOK"; }; f' \
        -c advice.detachedHead=false clone -q --depth 1 --branch "$tag" "${repo/#\//file:///}" "$clone" || return 1
    head=$(git -C "$clone" rev-parse HEAD)
    want=$(git -C "$clone" rev-parse "refs/tags/$tag^{commit}" 2>/dev/null) || { err "$tag is not a tag of $repo"; return 1; }
    [ "$head" = "$want" ] || { err "clone HEAD $head is not tag $tag ($want)"; return 1; }
    [ -f "$clone/lab/from-zero.sh" ] || { err "$tag has no lab/from-zero.sh"; return 1; }
    echo "run-from-zero-qemu: $tag = $head"
}
# shellcheck disable=SC2317  # called indirectly: "step_$s" in the step loop
step_rollback() { bash "$BUILDER" revert && bash "$BUILDER" start; }

# The guest program (not secret) travels base64-encoded in the ssh argument; the ssh stdin is
# the token line (empty without --token-stdin) followed by the tar stream of the clone.
# shellcheck disable=SC2317  # called indirectly: "step_$s" in the step loop
step_guest() {
    local payload
    payload=$(base64 -w0 <<'GUEST'
set -u
IFS= read -r GHTOK || GHTOK=''
export GHTOK
tag=$1 w=$2 from=$3 to=$4
if [ -e "$w" ]; then echo "guest: $w exists: the builder is not clean" >&2; exit 1; fi
# this guest was just reverted to its clean snapshot: tests that only run on throwaway
# systems (tlania-release apt_integration, update_policy) accept this marker
: > /run/tlania-throwaway-builder 2> /dev/null || echo "guest: cannot write /run/tlania-throwaway-builder (not root?)" >&2
mkdir -p "$w/src/tlania-distro" && tar -C "$w/src/tlania-distro" -xf - || exit 1
d=$w/src/tlania-distro
set -- --tag "$tag" --work "$w"
[ -z "$from" ] || set -- "$@" --from-stage "$from"
if [ -n "$to" ]; then
    # stop after stage $to: the later stages are replaced by a stop that runs nothing
    mapfile -t names < <(sed -n 's/^STAGES=(\(.*\))$/\1/p' "$d/lab/from-zero.sh" | tr ' ' '\n')
    [ "${#names[@]}" -gt "$to" ] || { echo "guest: no stage after $to in from-zero.sh" >&2; exit 1; }
    shim=/dev/shm/tlania-fz-to-stage.sh
    printf '. "$FZ_DISTRO/lab/lib/from-zero-stages.sh"\n' > "$shim"
    for ((i = to; i < ${#names[@]}; i++)); do
        printf 'fz_stage_%s() { echo "from-zero: stage %s not run (--to-stage %s)"; return 3; }\n' "${names[$i]}" "${names[$i]}" "$to" >> "$shim"
    done
    export TLANIA_FZ_STAGES=$shim
fi
bash "$d/lab/from-zero.sh" "$@" < /dev/null
rc=$?
unset GHTOK
if [ -n "$to" ]; then
    rm -f "$shim"
    stop=${names[$to]}
    if [ "$rc" -eq 1 ] && [ "$(cat "$w/run/run.status")" = "failed $((to + 1)) $stop" ]; then
        sed -i "\$ { /^$stop\t/d }" "$w/run/timings.tsv"
        echo "partial (to-stage $to)" > "$w/run/run.status"
        echo "run-from-zero-qemu: stopped after stage $to as asked (--to-stage); run status partial, not evidence" >> "$w/run/from-zero.log"
        echo "guest: stages up to $to passed; stopped before stage $((to + 1)) $stop (--to-stage)"
        exit 0
    fi
fi
exit $rc
GUEST
)
    { printf '%s\n' "$tok"; tar -C "$clone" -cf - .; } |
        bash "$BUILDER" ssh "printf %s $payload | base64 -d > /dev/shm/tlania-run-from-zero.sh && bash /dev/shm/tlania-run-from-zero.sh '$tag' '$GW' '$from' '$to'; rc=\$?; rm -f /dev/shm/tlania-run-from-zero.sh; exit \$rc"
}

step_results() {
    bash "$BUILDER" ssh "tar -C '$GW/run' --exclude='./iso/*.iso' -cf - ." > "$out/run.tar" &&
        tar -C "$out" -xf "$out/run.tar"
}

# shellcheck disable=SC2317  # called indirectly: "step_$s" in the step loop
step_iso() {
    local iso sum
    iso=$(bash "$BUILDER" ssh "cd '$GW/run/iso' && ls tlania-*-lab-only-amd64.iso" | head -1)
    [[ $iso =~ ^tlania-[A-Za-z0-9.+~-]+-lab-only-amd64\.iso$ ]] || { err "no lab-only ISO in the guest results"; return 1; }
    bash "$BUILDER" ssh "cat '$GW/run/iso/$iso'" > "$out/$iso" || return 1
    sum=$(awk -v n="$iso" '$2 == n || $2 == "*" n {print $1}' "$out/iso/lab-only-SHA256SUMS")
    if [[ ! $sum =~ ^[0-9a-f]{64}$ ]] || [ "$(sha256sum < "$out/$iso" | cut -d' ' -f1)" != "$sum" ]; then
        err "$iso: sha256 after the copy differs from lab-only-SHA256SUMS"; return 1
    fi
    echo "run-from-zero-qemu: $iso copied, sha256 $sum verified"
}

step_stop() {
    [ "$keep" = 0 ] || { echo "run-from-zero-qemu: --keep: builder left running"; return 0; }
    bash "$BUILDER" stop
}

rc=0 started=0
for s in "${steps[@]}"; do
    [ "$s" != rollback ] || started=1
    echo "== $s ($(date -u +%H:%M:%S))"
    t0=$(date +%s)
    "step_$s"
    rc=$?
    printf '%s\t%s\n' "$s" $(($(date +%s) - t0)) >> "$out/run-timings.tsv"
    if [ "$rc" -ne 0 ]; then
        echo "run-from-zero-qemu: FAILED at step $s (rc=$rc); logs kept in $out"
        # what the guest produced up to the failure is still worth keeping
        [ "$s" != guest ] || step_results || true
        [ "$started" = 0 ] || [ "$s" = stop ] || step_stop || true
        break
    fi
done
tok=''
unset tok
[ "$rc" -eq 0 ] && echo "run-from-zero-qemu: done; results in $out"
[ "$rc" -eq 0 ] && finish 0
finish 1
