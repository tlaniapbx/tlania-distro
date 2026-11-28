# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# shellcheck shell=bash
# lab/lib/migrate.sh: helpers of lab/qemu-migrate.sh (T19.5, the Phase 18 rehearsal repeated
# against a fresh install of the ISO, from the recorded T18.5 export). Source it, do not run it.
# Every function works on local files only (no guest, no network) so tests/migration can pin it.

# t195_export_identity DIR: prints the export identity of a format-1 export directory, the
# sha256 of its SHA256SUMS, after proving that SHA256SUMS lists exactly the regular files of the
# directory (no file missing, none extra) and that every listed file matches (sha256sum -c).
# The identity therefore pins every byte of the export without depending on mtimes or on a tar
# layout. Returns 1 (reason on stderr) on any mismatch, 2 when DIR is not an export.
t195_export_identity() {
    local d=$1 listed present
    # shellcheck disable=SC2015  # the || branch is meant for either test failing
    [ -d "$d" ] && [ -r "$d/SHA256SUMS" ] || { echo "not an export directory (no SHA256SUMS): $d" >&2; return 2; }
    listed=$(sed -E 's/^[0-9a-f]{64} [ *]//; s#^\./##' "$d/SHA256SUMS" | LC_ALL=C sort)
    present=$(cd "$d" && find . -type f ! -path ./SHA256SUMS | sed 's#^\./##' | LC_ALL=C sort)
    if [ "$listed" != "$present" ]; then
        echo "SHA256SUMS does not list exactly the files of $d:" >&2
        diff <(printf '%s\n' "$listed") <(printf '%s\n' "$present") | sed -n 's/^[<>] /  /p' >&2
        return 1
    fi
    (cd "$d" && sha256sum -c --quiet --strict SHA256SUMS) >&2 || { echo "sha256sum -c failed in $d" >&2; return 1; }
    sha256sum < "$d/SHA256SUMS" | cut -d' ' -f1
}

# t195_check_identity DIR EXPECTED: PASS/FAIL line for the export identity against EXPECTED
t195_check_identity() {
    local got
    if ! got=$(t195_export_identity "$1"); then echo "FAIL export-identity: $1 is not intact"; return 1; fi
    if [ "$got" = "$2" ]; then echo "PASS export-identity: sha256(SHA256SUMS)=$got, every file verified"; return 0; fi
    echo "FAIL export-identity: sha256(SHA256SUMS)=$got, expected $2"; return 1
}

# t195_ext_secrets EXPORT: "EXT=SECRET" lines of the battery extensions (79xx) from the export's
# asterisk dump (table sip, keyword secret): the source's secrets, as t45/secrets of the source
# held them, without contacting the source
t195_ext_secrets() {
    grep -o "('79[0-9]*','secret','[^']*'" "$1/mariadb/asterisk.sql" | sed -E "s/^\('([0-9]+)','secret','(.*)'$/\1=\2/"
}

# t195_vm_pin EXPORT BOX: the source's voicemail PIN of mailbox BOX (voicemail.conf in the
# export's asterisk-etc-custom.tar)
t195_vm_pin() {
    tar -xOf "$1/files/asterisk-etc-custom.tar" voicemail.conf 2> /dev/null |
        sed -n "s/^$2 *=> *\([0-9]*\),.*/\1/p" | head -n1
}

# t195_answers_admin ANSWERS PASSWORD: ANSWERS (firstboot.answers) with TLANIA_ADMIN_PASSWORD set
# to PASSWORD (read from the environment of awk, never argv of a child): after the import the GUI
# admin password is the source's, the MariaDB root password stays the target's
t195_answers_admin() {
    A=$2 awk '/^TLANIA_ADMIN_PASSWORD=/ { print "TLANIA_ADMIN_PASSWORD=" ENVIRON["A"]; next } { print }' "$1"
}

# t195_stage_line STAGES_TXT NAME: the line of one suite in a qemu-iso-stages.sh stages.txt
t195_stage_line() { grep -E "^$2( \(|:)" "$1" 2> /dev/null | tail -n1; }

# t195_pages_verdict STAGES_TXT WANT_PASS: PASS only for "pages: PASS (RESUMEN: PASS=N FAIL=0)"
# with N = WANT_PASS
t195_pages_verdict() {
    local l p f
    l=$(t195_stage_line "$1" pages)
    p=$(printf '%s' "$l" | sed -n 's/.*RESUMEN: PASS=\([0-9]*\) FAIL=\([0-9]*\).*/\1/p')
    f=$(printf '%s' "$l" | sed -n 's/.*RESUMEN: PASS=\([0-9]*\) FAIL=\([0-9]*\).*/\2/p')
    if [ "${l#pages: PASS}" != "$l" ] && [ "$p" = "$2" ] && [ "$f" = 0 ]; then echo "PASS pages: $p/0"; return 0; fi
    echo "FAIL pages: ${p:-?}/${f:-?} (expected $2/0): ${l:-no pages line}"; return 1
}

# t195_guard_verdict OUTPUT_FILE RC: PASS only when the guard exited 0 and counted 0 collisions;
# rc 1 is the guard's own "collisions found", any other rc means it did not finish
t195_guard_verdict() {
    local n
    n=$(sed -n 's/^guitest-guard: \([0-9]*\)$/\1/p' "$1" 2> /dev/null | tail -n1)
    if [ "${2-}" != 0 ] && [ "${2-}" != 1 ]; then
        echo "FAIL guitest-guard: the guard did not finish cleanly (rc ${2:-unknown}): $(grep -E '^(error|guitest-guard)' "$1" 2> /dev/null | tr '\n' ' ')"; return 1
    fi
    if [ "$n" = 0 ]; then echo "PASS guitest-guard: no GUITEST name belongs to imported data"; return 0; fi
    echo "FAIL guitest-guard: ${n:-not run} collision(s): $(grep '^foreign:' "$1" 2> /dev/null | tr '\n' ' ')"; return 1
}

# t195_battery_runs: the R9-R16 battery of the rehearsal, one "NAME STAGE T05 T11" line per run
# ("-" for an empty filter): the runs of tests/migration/rehearse.sh st_battery
t195_battery_runs() {
    local run name stage t05 t11
    # fixed fields STAGE:T05:T11 (a pattern match on the colons cannot tell "05:ivr:" from "11::mail")
    for run in 02=02 03=03 05:ivr=05:ivr mail=11::mail portknock=11::xmpp_pk 11=11; do
        name=${run%%=*}
        IFS=: read -r stage t05 t11 <<< "${run#*=}"
        echo "$name $stage ${t05:--} ${t11:--}"
    done
}

# Remote command (root, bash -c) that stops every SIPp of the battery, as sipp_stop_all of
# tlaniaPBX tests/real-server/lib.sh does (UAC and the uas_start UAS, which keep their ports for
# -timeout 1200s), and waits up to 15 s until none is left. Exit 0 when none is left.
# T195_SIPP_DIR (default /root/tlania-install/t45) is where vm.sh builds SIPp.
# shellcheck disable=SC2016,SC2034  # expanded by the remote shell; used by lab/qemu-migrate.sh
T195_SIPP_STOP='d=${T195_SIPP_DIR:-/root/tlania-install/t45}; pkill -f -- "$d/sipp-"; for i in $(seq 1 15); do pgrep -f -- "$d/sipp-" > /dev/null || exit 0; sleep 1; done; exit 1'

# t195_install_provenance SUMMARY: the "iso sha256" and "tlania packages:" lines that
# lab/qemu-iso-install.sh wrote in the install's summary.txt (the ISO and the Tlania package
# versions this guest runs), or one line saying they are unknown (T19.8)
t195_install_provenance() {
    grep -aE '^(iso sha256|tlania packages:) ' "$1" 2>/dev/null ||
        echo "iso sha256 unknown (no 'iso sha256' line in $1)"
}
