#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# Helpers of lab/backup-restore.sh (T19.7), sourced; tested by tests/install/backup_restore_test.sh.
#   br_guest_port RUNDIR       the host port the running QEMU of RUNDIR (qemu.pid) forwards to the
#                              guest's SSH (hostfwd=tcp:127.0.0.1:PORT-:22); exit 1 without one
#   br_restore_missing FILE    the assertion ids of tests/migration/gui_restore_target.sh that a
#                              Tlania-to-Tlania restore needs and FILE does not have as PASS
#                              (upload restore A1 A3 A4 A5 R8 R16), space separated, empty when all;
#                              informational here: A2 (the Issabel baseline's 240 settings rows) and
#                              R7 (the backup's admin password: backupengine keeps the target's
#                              current admin credentials, be_admin_credentials_read/write)
#   br_fx107 STAGES-LINE LOG   0 when the battery's "== stages ...: 02=0 ... 11=N" line has stage 11
#                              as its only failed stage and every FAIL line of LOG is a
#                              "recordings:"/"music:" check (the uploads' HTTP 302 of FX-107)
#   br_install_provenance SUMMARY  the install's "iso sha256" and "tlania packages:" lines
BR_RESTORE_IDS="upload restore A1 A3 A4 A5 R8 R16"

br_guest_port() {
    local pid p
    pid=$(cat "$1/qemu.pid" 2>/dev/null) && [ -n "$pid" ] || return 1
    p=$(tr '\0' '\n' < "/proc/$pid/cmdline" 2>/dev/null | grep -oE 'hostfwd=tcp:127\.0\.0\.1:[0-9]+-:22' | head -n1 |
        sed -E 's/.*:([0-9]+)-:22/\1/')
    [ -n "$p" ] || return 1
    echo "$p"
}

br_restore_missing() {
    local id miss=""
    for id in $BR_RESTORE_IDS; do
        grep -q "^PASS	$id	" "$1" 2>/dev/null || miss="$miss $id"
    done
    echo "${miss# }"
}

br_fx107() {
    local r=$1 f
    [[ $r == *" 11="[1-9]* ]] || return 1
    for f in ${r#*: }; do
        case $f in 11=*|*=0) ;; *) return 1 ;; esac
    done
    # a check's "FAIL:" line, not a client's "FAILURE(not-authorized)" (qemu-iso-stages.sh log_failed)
    grep -aqE '^FAIL([^A-Za-z]|$)' "$2" || return 1
    ! grep -aE '^FAIL([^A-Za-z]|$)' "$2" | grep -qvE '^FAIL: (recordings|music): '
}
# br_install_provenance SUMMARY: the "iso sha256" and "tlania packages:" lines that
# lab/qemu-iso-install.sh wrote in the install's summary.txt (the ISO and the Tlania package
# versions this guest runs), or one line saying they are unknown (T19.8)
br_install_provenance() {
    grep -aE '^(iso sha256|tlania packages:) ' "$1" 2>/dev/null ||
        echo "iso sha256 unknown (no 'iso sha256' line in $1)"
}
