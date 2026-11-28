#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# from-zero.sh: the whole Tlania release built from zero on the disposable builder VM
# (T19.1b, S15, A5: clean Debian -> packages from git -> signed repository -> ISO).
#
#   lab/from-zero.sh [--dry-run] [--from-stage N|NAME] [--work DIR] [--tag TAG]
#
# Runs as root inside the builder (VMID 220 reverted to its snapshot "clean"), from a clone of
# tlania-distro at the rc tag made by lab/run-from-zero.sh, which is the only input besides the
# Debian mirrors, GitHub and the pinned upstream hosts (lab/egress-allow.txt). Stages, in
# order (lab/lib/from-zero-stages.sh):
#   1 preflight  Debian 13, empty work tree, free disk, NTP clock, CPU levels, DNS capture
#   2 bootstrap  build tools from Debian only (TOOLCHAIN of lab/bootstrap-builder.sh); build-env.txt
#   3 clone      the other repositories of lab/rc-commits.tsv at the rc tag; sources.tsv must
#                equal lab/rc-commits.tsv
#   4 fetch      upstream tarballs (sources/get-orig.sh, pinned SHA-256) and the Debian netinst
#                (SHA512SUMS signed by the pinned Debian CD key)
#   5 build      .github/ci/deb13.sh of every repository in dependency order (tlania-asterisk,
#                tlania-release, tlania-framework, then repo/components.list); lintian errors stop
#   6 repo       lab-only signing key (RAM, 14 days); repo/collect.sh + repo/publish.sh ->
#                tlania-13-testing; apt-get update in a clean trixie chroot trusting only it
#   7 seam       apt-get install tlania from that repository in a clean chroot
#   8 iso        iso/build-iso.sh --lab-key (the stage 6 lab keyring) against the stage 6 tree:
#                LAB ONLY ISO, SHA256SUMS, packages.tsv, LAB-ONLY.txt
#   9 report     DNS names queried; any name outside lab/egress-allow.txt fails the run
#
#   --dry-run          print the stages that would run, in order, and exit 0; runs nothing
#   --from-stage N     start at stage N (number or name), for debugging: the run is marked
#                      "partial" in run.status and is not evidence
#   --work DIR         work tree (default $TLANIA_FZ_WORK or /srv/tlania-from-zero); the
#                      tlania-distro clone is DIR/src/tlania-distro, results go to DIR/run
#   --tag TAG          rc tag (default: the tag of the tlania-distro clone's HEAD)
#
# Results (DIR/run, kept on failure): from-zero.log, timings.tsv ("stage<TAB>seconds" after a
# header line), run.status (complete | partial | failed <N> <name>), sources.tsv,
# build-env.txt, cpu-levels.txt, build/, iso/, dns-names.txt.
# Exit: 0 every stage passed; 1 a stage failed (the message names it); 2 usage.
set -uo pipefail
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
STAGES=(preflight bootstrap clone fetch build repo seam iso report)

usage() { sed -n '2,/^set -uo/p' "$0" | sed '$d; s/^# \{0,1\}//'; }
uerr() { printf 'from-zero: %s\n' "$*" >&2; usage >&2; exit 2; }

# stage_num N|NAME -> 1..9
stage_num() {
    local i
    if [[ $1 =~ ^[1-9]$ ]]; then printf '%s\n' "$1"; return 0; fi
    for i in "${!STAGES[@]}"; do
        [ "${STAGES[$i]}" = "$1" ] && { printf '%s\n' $((i + 1)); return 0; }
    done
    return 1
}

dry=0 start=1 work=${TLANIA_FZ_WORK:-/srv/tlania-from-zero} tag=''
while [ $# -gt 0 ]; do
    case $1 in
        --dry-run) dry=1 ;;
        --from-stage) [ $# -ge 2 ] || uerr "--from-stage needs a value"
            start=$(stage_num "$2") || uerr "unknown stage '$2' (1-9 or ${STAGES[*]})"; shift ;;
        --stage) uerr "unknown option --stage (use --from-stage)" ;;
        --work) [ $# -ge 2 ] || uerr "--work needs a value"; work=$2; shift ;;
        --tag) [ $# -ge 2 ] || uerr "--tag needs a value"; tag=$2; shift ;;
        -h | --help) usage; exit 0 ;;
        *) uerr "unknown argument '$1'" ;;
    esac
    shift
done
run_state=complete
[ "$start" -eq 1 ] || run_state=partial

if [ "$dry" = 1 ]; then
    echo "from-zero: dry run, nothing is executed"
    for ((i = start; i <= ${#STAGES[@]}; i++)); do printf '%d %s\n' "$i" "${STAGES[$((i - 1))]}"; done
    [ "$run_state" = complete ] || echo "run status: partial (--from-stage $start: debugging, not evidence)"
    exit 0
fi

FZ_WORK=$(readlink -f "$work")
FZ_SRC=$FZ_WORK/src
FZ_RUN=$FZ_WORK/run
FZ_DISTRO=$(cd "$here/.." && pwd)
FZ_GIT_BASE=${TLANIA_FZ_GIT_BASE:-https://github.com/tlaniapbx}
if [ -z "$tag" ]; then
    tag=$(git -C "$FZ_DISTRO" describe --tags --exact-match HEAD 2>/dev/null) ||
        uerr "the tlania-distro clone is not at a tag; pass --tag"
fi
[[ $tag =~ ^[A-Za-z0-9][A-Za-z0-9._+-]*$ ]] || uerr "malformed tag '$tag'"
FZ_TAG=$tag
export FZ_WORK FZ_SRC FZ_RUN FZ_DISTRO FZ_GIT_BASE FZ_TAG

# Test seam: lab/tests point this at fake stages; the real run uses lab/lib/from-zero-stages.sh.
# shellcheck source=lab/lib/from-zero-stages.sh
. "${TLANIA_FZ_STAGES:-$here/lib/from-zero-stages.sh}"

mkdir -p "$FZ_SRC" "$FZ_RUN"
log=$FZ_RUN/from-zero.log
timings=$FZ_RUN/timings.tsv
exec > >(tee -a "$log") 2>&1
tee_pid=$!
# finish RC: let tee write the last lines before the exit
finish() { exec 1>&- 2>&-; wait "$tee_pid" 2>/dev/null; exit "$1"; }
[ -s "$timings" ] || printf 'stage\tseconds\n' > "$timings"
echo "running" > "$FZ_RUN/run.status"
echo "from-zero: $FZ_TAG, stages $start-${#STAGES[@]}, work $FZ_WORK, $(date -u +%FT%TZ)"
[ "$run_state" = complete ] || echo "from-zero: run status partial (--from-stage $start): debugging, not evidence"

# A failed run keeps its logs; the DNS capture is stopped so its file is complete.
stop_capture() {
    if [ -s "$FZ_RUN/tcpdump.pid" ]; then
        kill "$(cat "$FZ_RUN/tcpdump.pid")" 2>/dev/null || true
        rm -f "$FZ_RUN/tcpdump.pid"
    fi
}

for ((i = start; i <= ${#STAGES[@]}; i++)); do
    name=${STAGES[$((i - 1))]}
    echo "== stage $i $name ($(date -u +%H:%M:%S))"
    t0=$(date +%s)
    (set -e; "fz_stage_$name")
    rc=$?
    printf '%s\t%s\n' "$name" $(($(date +%s) - t0)) >> "$timings"
    if [ "$rc" -ne 0 ]; then
        stop_capture
        echo "failed $i $name" > "$FZ_RUN/run.status"
        echo "from-zero: FAILED at stage $i $name (rc=$rc); logs kept in $FZ_RUN"
        finish 1
    fi
done
echo "$run_state" > "$FZ_RUN/run.status"
echo "from-zero: all stages $start-${#STAGES[@]} passed ($run_state); results in $FZ_RUN"
finish 0
