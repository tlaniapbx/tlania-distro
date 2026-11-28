#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# source_unchanged.sh: proof that tlania-export changed nothing on the source (T18.2, R18 of T18.5).
#
#   source_unchanged.sh snapshot OUT.tsv [--exclude DIR]... [--root R]
#       sha256, mode, owner and mtime of every file, directory and link of the local root
#       filesystems of the host (ext2/3/4, xfs, btrfs, and overlay: the root of a container
#       source; each walked with -xdev), or of R only.
#       Paths under an --exclude directory (the output directory of the export, the working
#       directory of the harness) are left out.
#   source_unchanged.sh compare BEFORE.tsv AFTER.tsv
#       PASS when nothing differs except the allowed paths below; otherwise one "- <path>: ..."
#       line per difference and FAIL. Exit 0 PASS, 1 FAIL, 2 usage.
#
# Negative control: two snapshots without an export in between must PASS; a difference there
# is an allowed-list gap, never a reason to widen the list without a written reason.
# Runs as root on the source (bash >= 4.2, GNU find, coreutils); writes only OUT.tsv.
set -u
LC_ALL=C; export LC_ALL
umask 077

# Allowed differences: the only paths that may change while an idle source is exported, one
# reason each (phase 18 T18.2). Nothing else may differ.
ALLOWED=(
    '^/var/lib/mysql/|MariaDB data files: InnoDB writes pages and logs while mariadb-dump reads (--single-transaction)'
    '^/var/log/|logs: services keep logging, the login of the harness is logged (wtmp, lastlog, journal, secure)'
    '^/run/|runtime state (tmpfs; listed only when /run is a disk directory)'
    '^/var/spool/postfix/|mail queue of Postfix'
    '^/var/www/db/samples\.db$|time series of the dashboard sampler (written every minute by cron)'
    # found by the negative control on the live EL10 source of T18.5 (two snapshots, no export);
    # a pattern cannot contain "|" (it separates the pattern from its reason)
    '^/var/www/db$|directory mtime: the sampler creates and removes the samples.db journal every minute'
    '^/var/lib/asterisk$|directory mtime: the astdb journal is created and removed on every write'
    '^/var/lib/asterisk/astdb\.sqlite3[-a-z]*$|astdb: Asterisk writes registrations and runtime keys'
    '^/var/spool/asterisk/outgoing(/.*)?$|call files that the time-condition cron job of tlaniaPBX writes every minute'
    '^/var/spool/asterisk/tmp(/.*)?$|staging directory of those call files'
    '^/var/spool/mail(/.*)?$|local mail delivered to root by cron jobs'
    '^/var/lib/rsyslog(/.*)?$|rsyslog journal cursor (imjournal.state)'
    '^/var/lib/imap/socket(/.*)?$|Cyrus runtime sockets (idle.PID come and go with each IMAP session)'
    # found around the real export of T18.5 (EL10 source): read-only effects of the export itself
    '^/usr/lib/sysimage/rpm/rpmdb\.sqlite-shm$|SQLite shared-memory index of the rpm database: every reader (rpm -qa for the package list) rewrites it; the database file itself must not change'
    '^/var/tmp$|directory mtime only: tlania-export and the harness create their scratch under TMPDIR and remove it'
    '^/root/tlania-install/t45/w/uas_[0-9]+\.msg$|SIPp UAS message logs of the real-server battery (load_source.sh): UAS left running by stages 03/05 keep appending'
)

usage() { sed -n '2,15p' "$0" | sed 's/^# \{0,1\}//' >&2; exit 2; }

snapshot() {
    local out=$1 root="" fs
    local -a excl=()
    shift
    while [ $# -gt 0 ]; do
        case $1 in
            --exclude) excl+=("${2%/}"); shift 2 || usage ;;
            --root) root=${2%/}; shift 2 || usage ;;
            *) usage ;;
        esac
    done
    local -a tops=()
    if [ -n "$root" ]; then
        tops=("$root")
    else
        while read -r _ fs type _; do
            case $type in ext2|ext3|ext4|xfs|btrfs|overlay) tops+=("$fs") ;; esac
        done < /proc/mounts
    fi
    local -a prune=()
    local e
    for e in "${excl[@]}"; do prune+=(-path "$e" -prune -o); done
    {
        for fs in "${tops[@]}"; do
            # path, type, mode, owner:group, size, mtime; regular files get their sha256 below
            find "$fs" -xdev "${prune[@]}" -printf '%p\t%y\t%m\t%u:%g\t%s\t%T@\n'
        done | sort -u | while IFS=$'\t' read -r p y m o s t; do
            for e in "${excl[@]}"; do [ "$p" = "$e" ] && continue 2; done
            h=-
            [ "$y" = f ] && h=$(sha256sum < "$p" 2> /dev/null | cut -c1-64)
            [ "$y" = l ] && h=$(readlink -- "$p")
            p=${p#"$root"}
            printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "${p:-/}" "$y" "$m" "$o" "$s" "$t" "$h"
        done
    } > "$out.partial" && mv -- "$out.partial" "$out"
}

compare() {
    local before=$1 after=$2 pat res
    # shellcheck disable=SC2015  # C must run when either test fails
    [ -r "$before" ] && [ -r "$after" ] || usage
    pat=$(printf '%s\n' "${ALLOWED[@]}" | cut -d'|' -f1 | paste -sd'|' -)
    # the pattern goes through the environment: awk -v would process its backslashes
    res=$(ALLOW=$pat awk -F'\t' '
        BEGIN { allow = ENVIRON["ALLOW"] }
        FNR == NR { b[$1] = $0; next }
        { a[$1] = 1
          if (!($1 in b)) { if ($1 !~ allow) print "- " $1 ": added"; next }
          if (b[$1] != $0 && $1 !~ allow) {
              split(b[$1], o, "\t"); w = ""
              if (o[2] != $2) w = w " type " o[2] "->" $2
              if (o[3] != $3) w = w " mode " o[3] "->" $3
              if (o[4] != $4) w = w " owner " o[4] "->" $4
              if (o[5] != $5) w = w " size " o[5] "->" $5
              if (o[6] != $6) w = w " mtime " o[6] "->" $6
              if (o[7] != $7) w = w " content"
              print "- " $1 ":" w
          } }
        END { for (p in b) if (!(p in a) && p !~ allow) print "- " p ": removed" }' "$before" "$after" | sort; exit "${PIPESTATUS[0]}")
    # fail closed: an awk error (a bad pattern) must never read as "no difference"
    # shellcheck disable=SC2181  # status of the multi-line res=$(...) above
    [ $? -eq 0 ] || { echo "source_unchanged: FAIL (compare error)"; return 1; }
    if [ -z "$res" ]; then
        echo "source_unchanged: PASS ($(wc -l < "$before") entries; allowed: $(printf '%s\n' "${ALLOWED[@]}" | cut -d'|' -f1 | paste -sd' ' -))"
        return 0
    fi
    printf '%s\n' "$res" | head -n 200
    echo "source_unchanged: FAIL ($(printf '%s\n' "$res" | wc -l) difference(s))"
    return 1
}

case ${1:-} in
    snapshot) [ $# -ge 2 ] || usage; shift; snapshot "$@" ;;
    compare) [ $# = 3 ] || usage; compare "$2" "$3" ;;
    *) usage ;;
esac
