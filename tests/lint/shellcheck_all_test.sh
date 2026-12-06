#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# Guarda de lint: ShellCheck en su nivel por omisión (con estilo incluido) sobre cada script de shell
# de lab/ tools/ iso/ repo/ tests/ .github/ci/: todo *.sh y todo otro archivo cuya
# primera línea sea un shebang de sh, bash o dash. Falla ante cualquier hallazgo; una excepción deliberada es un
# narrow "# shellcheck disable=SCxxxx  # reason" next to the code, never a change here.
#   bash tests/lint/shellcheck_all_test.sh
# Runs from the repository root (so "# shellcheck source=<repo path>" resolves).
# When the shellcheck command is missing it skips with exit 0; the CI image (tlania/ci-deb13) installs it.
set -uo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/../.." || exit 1

if ! command -v shellcheck >/dev/null; then
    echo "SKIP - shellcheck not installed here; the CI image (tlania/ci-deb13) runs it"
    exit 0
fi

mapfile -t files < <(find lab tools iso repo tests .github/ci -type f 2>/dev/null | sort |
    while IFS= read -r f; do
        case $f in
            *.sh) echo "$f" ;;
            *) head -n 1 "$f" 2>/dev/null | grep -qE '^#!.*(/|env )(ba|da)?sh( |$)' && echo "$f" ;;
        esac
    done)
[ "${#files[@]}" -gt 0 ] || { echo "FAIL - no shell scripts found"; exit 1; }

out=$(shellcheck -x -f gcc "${files[@]}" 2>&1)
rc=$?
if [ "$rc" = 0 ] && [ -z "$out" ]; then
    echo "ok   - shellcheck $(shellcheck --version | sed -n 's/^version: //p'): ${#files[@]} files, no findings"
    exit 0
fi
printf '%s\n' "$out"
echo "findings by code:"
grep -oE 'SC[0-9]+' <<< "$out" | sort | uniq -c | sort -rn
echo "FAIL - shellcheck: $(grep -c 'SC[0-9]' <<< "$out") findings in ${#files[@]} files (exit $rc)"
exit 1
