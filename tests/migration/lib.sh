# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# shellcheck shell=bash
# lib.sh: helpers shared by the controller-side scripts of the T18.5 rehearsal harness
# (rehearse.sh, load_source.sh). Source it, do not run it.
#
# Two remote hosts, both reached over SSH with a password that comes from the environment only
# (never argv, never the repository), as tlaniaPBX/tests/real-server/vm.sh does:
#   target: VM, VMUSER, SSHPASS_FILE (or SSHPASS), VMPORT, VMSSHOPTS
#   source: SRC, SRCUSER, SRC_SSHPASS_FILE (default: SSHPASS_FILE), SRCPORT, SRCSSHOPTS
# Root commands run through sudo -S; the password reaches sudo on stdin. With DRY_RUN=1 every
# remote or local action is printed ("DRY ...") and nothing runs; no network is used.

MIG_HERE=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
MIG_REPO=$(cd "$MIG_HERE/../.." && pwd)
# shellcheck disable=SC2034  # used by the scripts that source this file
MIG_WS=$(dirname "$MIG_REPO")
DRY_RUN=${DRY_RUN:-0}
# remote working directory on both hosts (root, 0700); source_unchanged.sh excludes it
RWORK=${RWORK:-/var/tmp/tlania-rehearsal}

mig_die() { printf 'ERROR: %s\n' "$*" >&2; exit 2; }
mig_log() { printf '[%s] %s\n' "$(date +%H:%M:%S)" "$*" >&2; }
mig_q() { printf '%q' "$1"; }

# mig_host_init SIDE: reads and checks the environment of one side (target|source).
mig_host_init() {
    local side=$1 pwf
    case $side in
    target)
        MIG_T_HOST=${VM:-}; MIG_T_USER=${VMUSER:-}; MIG_T_PORT=${VMPORT:-}; MIG_T_OPTS=${VMSSHOPTS:-}
        pwf=${SSHPASS_FILE:-}; MIG_T_PASS=${SSHPASS:-}
        [ -n "$MIG_T_HOST" ] || mig_die "set VM to the address of the Tlania target"
        [ -n "$MIG_T_USER" ] || mig_die "set VMUSER to a sudo-capable user on the target"
        if [ -n "$pwf" ]; then
            [ -r "$pwf" ] || mig_die "SSHPASS_FILE is not readable"
            MIG_T_PASS=$(head -n1 "$pwf")
        fi
        [ -n "$MIG_T_PASS" ] || mig_die "set SSHPASS_FILE (or export SSHPASS) for the target"
        ;;
    source)
        MIG_S_HOST=${SRC:-}; MIG_S_USER=${SRCUSER:-}; MIG_S_PORT=${SRCPORT:-}; MIG_S_OPTS=${SRCSSHOPTS:-}
        pwf=${SRC_SSHPASS_FILE:-${SSHPASS_FILE:-}}; MIG_S_PASS=${SRC_SSHPASS:-${SSHPASS:-}}
        [ -n "$MIG_S_HOST" ] || mig_die "set SRC to the address of the source system"
        [ -n "$MIG_S_USER" ] || mig_die "set SRCUSER to a sudo-capable user on the source"
        if [ -n "$pwf" ]; then
            [ -r "$pwf" ] || mig_die "SRC_SSHPASS_FILE is not readable"
            MIG_S_PASS=$(head -n1 "$pwf")
        fi
        [ -n "$MIG_S_PASS" ] || mig_die "set SRC_SSHPASS_FILE (or SSHPASS_FILE) for the source"
        ;;
    *) mig_die "unknown side: $side" ;;
    esac
}

# optional guest ids assigned by the orchestrator: checked against the lab range with the
# read-only helper of lab/lib.sh (no API call)
mig_check_vmids() {
    local v
    for v in ${VMID:+"$VMID"} ${SRC_VMID:+"$SRC_VMID"}; do
        ( # shellcheck source=lab/lib.sh
          . "$MIG_REPO/lab/lib.sh"; lab_require_vmid "$v" ) || exit 2
    done
}

# mig_ssh SIDE REMOTE_COMMAND: run as the login user; stdin is passed through.
mig_ssh() {
    local side=$1 cmd=$2 host user port opts pass
    if [ "$side" = target ]; then host=$MIG_T_HOST user=$MIG_T_USER port=$MIG_T_PORT opts=$MIG_T_OPTS pass=$MIG_T_PASS
    else host=$MIG_S_HOST user=$MIG_S_USER port=$MIG_S_PORT opts=$MIG_S_OPTS pass=$MIG_S_PASS; fi
    local -a o=(-o PubkeyAuthentication=no -o BatchMode=no)
    # shellcheck disable=SC2206  # the options variable is a list of ssh options on purpose
    [ -z "$opts" ] || o+=($opts)
    [ -z "$port" ] || o+=(-o "Port=$port")
    SSHPASS=$pass sshpass -e ssh "${o[@]}" "$user@$host" "$cmd"
}

mig_pass() { if [ "$1" = target ]; then printf '%s\n' "$MIG_T_PASS"; else printf '%s\n' "$MIG_S_PASS"; fi; }

# mig_root SIDE DESCRIPTION COMMAND: COMMAND runs as root (bash -c) on SIDE; stdin is not used.
mig_root() {
    local side=$1 what=$2 cmd=$3
    if [ "$DRY_RUN" = 1 ]; then printf 'DRY [%s as root] %s: %s\n' "$side" "$what" "$cmd"; return 0; fi
    mig_pass "$side" | mig_ssh "$side" "sudo -S -p '' bash -c $(mig_q "$cmd")"
}

# mig_put SIDE LOCAL_DIR REMOTE_DIR: copies the content of LOCAL_DIR into REMOTE_DIR (root, 0700)
mig_put() {
    local side=$1 src=$2 dst=$3
    if [ "$DRY_RUN" = 1 ]; then printf 'DRY [%s as root] copy %s/ -> %s/ (tar over ssh, root 0700)\n' "$side" "$src" "$dst"; return 0; fi
    { mig_pass "$side"; tar -C "$src" -cf - .; } |
        mig_ssh "$side" "sudo -S -p '' sh -c $(mig_q "umask 077; mkdir -p $(mig_q "$dst") && tar --no-same-owner -C $(mig_q "$dst") -xf - && chown -R root:root $(mig_q "$dst")")"
}

# mig_get SIDE REMOTE_DIR LOCAL_DIR: copies the content of REMOTE_DIR into LOCAL_DIR
mig_get() {
    local side=$1 src=$2 dst=$3
    if [ "$DRY_RUN" = 1 ]; then printf 'DRY [%s as root] copy %s/ -> local %s/ (tar over ssh)\n' "$side" "$src" "$dst"; return 0; fi
    mkdir -p "$dst" || return 1
    mig_pass "$side" | mig_ssh "$side" "sudo -S -p '' tar -C $(mig_q "$src") -cf - ." | tar -C "$dst" -xf -
}

# mig_local DESCRIPTION CMD...: a local action, printed in dry-run mode
mig_local() {
    local what=$1; shift
    if [ "$DRY_RUN" = 1 ]; then printf 'DRY [local] %s: %s\n' "$what" "$*"; return 0; fi
    "$@"
}

# value of KEY in a KEY=VALUE file, without sourcing it
mig_get_kv() { sed -n "s/^$1=//p" "$2" 2> /dev/null | tail -n1; }

# shell command printing the host's timezone (IANA name), for mig_root. It reads /etc/localtime
# (or /etc/timezone) and never calls timedatectl: that starts systemd-timedated over D-Bus, whose
# PrivateTmp directories (/tmp and /var/tmp/systemd-private-*-systemd-timedated.service-*) vanish
# when it exits idle about 30 s later, inside the export window of R18 (source_unchanged.sh FAIL
# seen in the 2026-11-23 rehearsal).
# shellcheck disable=SC2034,SC2016  # used by rehearse.sh, which sources this file; run by the remote shell
MIG_TZ_CMD='tz=$(readlink -f /etc/localtime 2>/dev/null | sed -n "s#.*/zoneinfo/##p"); [ -n "$tz" ] || tz=$(head -n1 /etc/timezone 2>/dev/null); echo "$tz"'

# mig_tz_check SOURCE_TZ TARGET_TZ: CDR rows keep the source's local time in calldate (text, no
# zone) and nothing migrates the timezone, so with different zones the imported rows sort around
# the target's new calls and the battery call check (03, R9) reads a source row (T18.5 FX-33).
# Prints the reason and returns 1 when the zones differ or one is unknown.
mig_tz_check() {
    if [ -z "$1" ] || [ -z "$2" ]; then echo "timezone unknown (source '${1:-?}', target '${2:-?}')"; return 1; fi
    [ "$1" = "$2" ] && return 0
    echo "source timezone $1 differs from the target's $2: imported CDR rows keep the source's local time and the battery call check (R9) would read one; load the source with SOURCE_TZ=$2 (load_source.sh) or set ALLOW_TZ_MISMATCH=1"
    return 1
}
