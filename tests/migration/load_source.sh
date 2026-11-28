#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# load_source.sh: load the test source (b) of T18.5 with data and write expected.env, the values
# assert_import.sh checks on the Tlania target after the import.
#
#   load_source.sh --out DIR [--dry-run]
#
# The data is created through the GUI/API paths the real-server battery already uses
# (tlaniaPBX/tests/real-server: 01_extensions.sh extensions, 04_objects.sh ring group, queue,
# IVR, announcement, inbound route..., 03_call_cdr_recording.sh a call with CDR and recording,
# 05_telephony.sh "vm cf dnd" a voicemail message and call-forward/DND astdb entries).
# What the battery does not create (a mailbox with messages, a custom firewall rule and a
# whitelist entry, a port-knock user, a second GUI user with restricted menus, an IVR custom
# recording, a fail2ban ignoreip entry) comes from LOAD_EXTRA, a local script the lab operator
# writes for the guest (run as root on the source; it is not part of the repository because it
# holds lab choices). The battery's 09_cleanup.sh is never run here.
#
# Environment: SRC, SRCUSER, SRC_SSHPASS_FILE (or SSHPASS_FILE) as rehearse.sh; BATTERY (vm.sh;
# default the tlaniaPBX clone next to this repository); LOAD_STAGES (default "setup 00 01 04 03 05");
# T05 (default "vm cf dnd ivr"); LOAD_EXTRA (optional local script); SOURCE_TZ (optional IANA
# timezone set on the source before loading, normally the target's: CDR rows keep local time).
# Parameters copied into expected.env (non-secret; the probe uses them): FW_RULE_PORT,
# FW_WHITELIST_IP, F2B_IGNOREIP, GUI_USER2, GUI_USER2_ALLOWED_MENU, GUI_USER2_FORBIDDEN_MENU,
# IVR_SOUND (file name of the IVR recording, for R10).
# Secrets (GUI_ADMIN_PASSWORD, GUI_USER2_PASSWORD) go in DIR/secrets.env (0600), written by the
# operator; this script only checks its mode. IMAP accounts for the snapshots: IMAP_ACCOUNTS.
set -u
LC_ALL=C; export LC_ALL
# shellcheck source=tests/migration/lib.sh
. "$(dirname "$0")/lib.sh"
umask 077
OUT=""
while [ $# -gt 0 ]; do
    case $1 in
        --out) OUT=${2:-}; shift 2 || exit 2 ;;
        --dry-run) DRY_RUN=1; shift ;;
        *) sed -n '2,25p' "$0" | sed 's/^# \{0,1\}//' >&2; exit 2 ;;
    esac
done
[ -n "$OUT" ] || mig_die "--out DIR is required"
mig_host_init source
mig_check_vmids
BATTERY=${BATTERY:-$MIG_WS/tlaniaPBX/tests/real-server/vm.sh}
[ -x "$BATTERY" ] || [ "$DRY_RUN" = 1 ] || mig_die "battery not found: $BATTERY (set BATTERY)"
[ "$DRY_RUN" = 1 ] || mkdir -p "$OUT/log" || mig_die "cannot create $OUT"

if [ -n "${SOURCE_TZ:-}" ]; then
    printf '%s' "$SOURCE_TZ" | grep -Eqx '[A-Za-z0-9_+-]+(/[A-Za-z0-9_+-]+)*' || mig_die "invalid SOURCE_TZ: $SOURCE_TZ"
    # Asterisk reads the zone at start: restart it so the CDR rows of the load use the new zone
    mig_root source "set the source timezone (SOURCE_TZ)" "timedatectl set-timezone $SOURCE_TZ && systemctl try-restart asterisk" ||
        mig_die "cannot set the source timezone to $SOURCE_TZ"
fi
for s in ${LOAD_STAGES:-setup 00 01 04 03 05}; do
    case $s in 09) mig_die "stage 09 (cleanup) would delete the loaded data" ;; esac
    if [ "$DRY_RUN" = 1 ]; then echo "DRY [local] battery stage $s on the source${T05:+ (T05=$T05)}"; continue; fi
    # the password reaches vm.sh in the environment only; SSHPASS_FILE cleared (it may name the target's)
    VM=$MIG_S_HOST VMUSER=$MIG_S_USER SSHPASS=$MIG_S_PASS SSHPASS_FILE='' VMPORT=$MIG_S_PORT VMSSHOPTS=$MIG_S_OPTS T05=${T05:-vm cf dnd ivr} \
        "$BATTERY" "$s" > "$OUT/log/load-$s.log" 2>&1 || mig_die "battery stage $s failed on the source (log: $OUT/log/load-$s.log)"
done

if [ -n "${LOAD_EXTRA:-}" ]; then
    [ -r "$LOAD_EXTRA" ] || mig_die "LOAD_EXTRA not readable: $LOAD_EXTRA"
    mig_local "stage LOAD_EXTRA" mkdir -p "$OUT/.extra"
    mig_local "stage LOAD_EXTRA" cp "$LOAD_EXTRA" "$OUT/.extra/load-extra.sh"
    mig_put source "$OUT/.extra" "$RWORK/extra"
    mig_root source "lab seeds of LOAD_EXTRA" "bash $RWORK/extra/load-extra.sh; rc=\$?; rm -rf $RWORK/extra; exit \$rc" || mig_die "LOAD_EXTRA failed on the source"
    mig_local "clean" rm -rf "$OUT/.extra"
else
    echo "note: LOAD_EXTRA not set: mailbox, firewall rule, port-knock user, second GUI user and IVR recording are not seeded (R7, R10, R13, R14 will fail)"
fi

# parameters first, then the facts of the source
params=$OUT/.params.env
if [ "$DRY_RUN" = 1 ]; then
    echo "DRY [local] write the parameters (FW_RULE_PORT ... IVR_SOUND) to $OUT/expected.env"
else
    : > "$params"
    for k in FW_RULE_PORT FW_WHITELIST_IP F2B_IGNOREIP GUI_USER2 GUI_USER2_ALLOWED_MENU GUI_USER2_FORBIDDEN_MENU IVR_SOUND; do
        printf '%s=%s\n' "$k" "${!k:-}" >> "$params"
    done
fi
mig_local "stage probe" mkdir -p "$OUT/.probe"
mig_local "stage probe" cp "$MIG_HERE/probe.sh" "$OUT/.probe/"
[ "$DRY_RUN" = 1 ] || cp "$params" "$OUT/.probe/params.env"
mig_put source "$OUT/.probe" "$RWORK/probe"
if [ "$DRY_RUN" = 1 ]; then
    mig_root source "probe.sh facts of the loaded source" "bash $RWORK/probe/probe.sh --out $RWORK/probe/facts.env --params $RWORK/probe/params.env; cat $RWORK/probe/facts.env; rm -rf $RWORK/probe"
    echo "DRY [local] append the facts to $OUT/expected.env"
else
    mig_root source "probe.sh facts of the loaded source" "bash $RWORK/probe/probe.sh --out $RWORK/probe/facts.env --params $RWORK/probe/params.env > /dev/null && cat $RWORK/probe/facts.env; rc=\$?; rm -rf $RWORK/probe; exit \$rc" > "$OUT/.facts.env" ||
        mig_die "probe failed on the source"
    cat "$params" "$OUT/.facts.env" > "$OUT/expected.env"
    rm -f "$params" "$OUT/.facts.env"
fi
mig_local "clean" rm -rf "$OUT/.probe"
if [ -f "$OUT/secrets.env" ]; then
    [ "$(stat -c %a "$OUT/secrets.env")" = 600 ] || mig_die "$OUT/secrets.env must be mode 0600"
else
    echo "note: $OUT/secrets.env not found (GUI_ADMIN_PASSWORD, GUI_USER2_PASSWORD): R7 cannot pass without it"
fi
echo "load_source: expected values in $OUT/expected.env"
