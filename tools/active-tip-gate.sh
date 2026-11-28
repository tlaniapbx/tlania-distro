#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# active-tip-gate.sh - publication gate over the active tip of each repository (T20.5 probe 1).
#
# Usage:
#   tools/active-tip-gate.sh --terms FILE [--allow FILE] [--ref REF] [--classes "C1 C2..."] GITDIR...
#
# Runs `tools/audit-personal-data.sh --rev GITDIR REF` (REF default main) for every GITDIR and
# fails when any finding of a gate class remains outside the reviewed allow file. Gate classes
# (default "LAB-IP LAB-HOST PVE HOME"): the lab categories of the terms file plus the generic
# Proxmox and /home/<user> categories. --terms is required (default $AUDIT_TERMS_FILE): without
# it the lab categories cannot match and the gate would pass vacuously. Keep the terms and allow
# files outside every repository.
#
# Output: the masked finding lines of the gate classes (values never in clear, see
# audit-personal-data.sh), then one line per repository
#   PASS|FAIL <label> LAB-IP=n LAB-HOST=n PVE=n HOME=n
# (label = the repository directory name) and a last line
#   GATE PASS|FAIL repos=N failed=M
# Exit status: 0 all pass, 1 any gate finding, 2 on bad usage, an unreadable terms/allow file, a
# path that is not a git directory or an unknown REF. Read-only.

set -u
here=$(cd "$(dirname "$0")" && pwd)
terms=${AUDIT_TERMS_FILE:-} allow="" ref=main classes="LAB-IP LAB-HOST PVE HOME"
usage() { sed -n '2,21p' "$0" >&2; exit 2; }
dirs=()
while [ $# -gt 0 ]; do
    case "$1" in
        --terms|--allow|--ref|--classes)
            [ $# -ge 2 ] || usage
            case "$1" in --terms) terms=$2 ;; --allow) allow=$2 ;; --ref) ref=$2 ;; --classes) classes=$2 ;; esac
            shift 2 ;;
        -h|--help) sed -n '2,21p' "$0"; exit 0 ;;
        -*) echo "active-tip-gate: unknown option: $1" >&2; exit 2 ;;
        *) dirs+=("$1"); shift ;;
    esac
done
# shellcheck disable=SC2015  # C must run when either test fails
[ ${#dirs[@]} -gt 0 ] && [ -n "$classes" ] || usage
if [ -z "$terms" ]; then echo "active-tip-gate: --terms FILE is required" >&2; exit 2; fi

failed=0
for g in "${dirs[@]}"; do
    if ! git --git-dir="$g" rev-parse -q --verify "$ref^{commit}" >/dev/null 2>&1; then
        echo "active-tip-gate: $g: not a git directory or no ref $ref" >&2; exit 2
    fi
    label=$(basename "$(cd "$g" && pwd)")
    [ "$label" = .git ] && label=$(basename "$(cd "$g/.." && pwd)")
    label=${label%.git}
    args=(--rev "$g" "$ref" --terms "$terms" --label "$label")
    [ -n "$allow" ] && args+=(--allow "$allow")
    out=$(bash "$here/audit-personal-data.sh" "${args[@]}") || { echo "active-tip-gate: audit failed on $g" >&2; exit 2; }
    line="" bad=0
    for c in $classes; do
        n=$(awk -v l="$label" -v c="$c" '$1 == "SUMMARY" && $2 == l && $3 == c { sub(/^findings=/, "", $4); print $4 }' <<<"$out")
        n=${n:-0}
        [ "$n" -gt 0 ] && bad=1
        line="$line $c=$n"
        awk -v l="$label" -v c="$c" '$1 == l && $2 == c' <<<"$out"
    done
    if [ $bad -eq 1 ]; then echo "FAIL $label$line"; failed=$((failed + 1)); else echo "PASS $label$line"; fi
done
if [ $failed -eq 0 ]; then echo "GATE PASS repos=${#dirs[@]} failed=0"; exit 0; fi
echo "GATE FAIL repos=${#dirs[@]} failed=$failed"
exit 1
