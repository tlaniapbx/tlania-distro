#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# freeze-check.sh - P3 freeze check before the go-public switch (T20.5 probe 3, T20.6).
#
# Usage:
#   tools/freeze-check.sh [--base URL] TABLE [REPO...]
#   tools/freeze-check.sh --list TABLE
#
# TABLE is a Markdown page with the digest table of docs/release/u7-go-public.md ("Repositories
# and refs"): rows `| # | Repository | Ref set | Refs | main | Digest | ... |`, where Digest is the
# first 12 (or more) hex digits of `git ls-remote <url> | sort | sha256sum`. For every row (or
# only the named REPOs) this recomputes that digest for <url> = BASE/<repository> (BASE default
# https://github.com/tlaniapbx; credentials come from the caller's git configuration, prompts are
# disabled) and compares it with the table, using as many digits as the table gives.
# --list only prints "<repository> <digest>" per parsed row (no network).
#
# Output: one line per repository
#   SAME <repo> <digest> | CHANGED <repo> want=<table> got=<now> | UNREACHABLE <repo> <url>
# and a last line "FREEZE OK|FAIL repos=N changed=M" (UNREACHABLE counts as changed).
# Exit status: 0 every digest repeats, 1 any change or unreachable remote, 2 on bad usage, a
# table without digest rows or a named REPO that is not in the table. Read-only.

set -u
base=https://github.com/tlaniapbx list=0
usage() { sed -n '2,20p' "$0" >&2; exit 2; }
while [ $# -gt 0 ]; do
    case "$1" in
        --base) [ $# -ge 2 ] || usage; base=${2%/}; shift 2 ;;
        --list) list=1; shift ;;
        -h|--help) sed -n '2,20p' "$0"; exit 0 ;;
        -*) echo "freeze-check: unknown option: $1" >&2; exit 2 ;;
        *) break ;;
    esac
done
[ $# -ge 1 ] || usage
table=$1; shift
[ -r "$table" ] || { echo "freeze-check: cannot read $table" >&2; exit 2; }

# rows: "<repo> <digest>" from | n | repo | set | refs | main | digest | ... |
rows=$(awk -F'|' 'NF >= 8 {
    for (i = 2; i <= 7; i++) gsub(/^[ \t`]+|[ \t`]+$/, "", $i)
    if ($2 ~ /^[0-9]+$/ && $3 ~ /^[A-Za-z0-9._-]+$/ && $7 ~ /^[0-9a-f]{12,64}$/) print $3, $7
}' "$table")
[ -n "$rows" ] || { echo "freeze-check: no digest rows in $table" >&2; exit 2; }
if [ $list -eq 1 ]; then echo "$rows"; exit 0; fi
for r in "$@"; do
    awk -v r="$r" '$1 == r { f = 1 } END { exit !f }' <<<"$rows" || { echo "freeze-check: $r is not in $table" >&2; exit 2; }
done

export GIT_TERMINAL_PROMPT=0 GIT_ASKPASS=/bin/false SSH_ASKPASS=/bin/false
n=0 changed=0
while read -r repo want; do
    if [ $# -gt 0 ]; then
        hit=0; for r in "$@"; do [ "$r" = "$repo" ] && hit=1; done
        [ $hit -eq 1 ] || continue
    fi
    n=$((n + 1)); url=$base/$repo
    if ! refs=$(git ls-remote "$url" 2>/dev/null </dev/null); then
        echo "UNREACHABLE $repo $url"; changed=$((changed + 1)); continue
    fi
    # same bytes as `git ls-remote <url> | sort | sha256sum` (the caller's locale, as in the table)
    got=$({ [ -z "$refs" ] || printf '%s\n' "$refs"; } | sort | sha256sum | cut -c1-${#want})
    if [ "$got" = "$want" ]; then echo "SAME $repo $got"; else echo "CHANGED $repo want=$want got=$got"; changed=$((changed + 1)); fi
done <<<"$rows"
if [ $changed -eq 0 ]; then echo "FREEZE OK repos=$n changed=0"; exit 0; fi
echo "FREEZE FAIL repos=$n changed=$changed"
exit 1
