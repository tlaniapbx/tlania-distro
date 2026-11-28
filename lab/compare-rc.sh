#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# compare-rc.sh: reproducibility check of a from-zero build against the CI-built rc (T19.1b).
#
#   lab/compare-rc.sh FROM_ZERO_DIR RC_DIR [EXPLAINED_MD]
#
# FROM_ZERO_DIR and RC_DIR are trees holding .deb files (searched recursively; e.g. the
# from-zero artifacts or published pool, and the pool of the rc staging snapshot). Each .deb is
# identified by Package + Architecture from its control file (dpkg-deb -f).
# Prints one TSV row per package (header first):
#   package  arch  version_from_zero  version_rc  result
# result: same (equal sha256) | differs | explained (differs, listed in EXPLAINED_MD) |
#         version (versions differ) | only-from-zero | only-rc
# EXPLAINED_MD (docs/release/from-zero-rc1.md) explains byte differences: a package counts as
# explained when a line starts with "- `<package>`" or "| `<package>`" (Markdown list or table).
# Exit: 0 when both sides hold the same package names, architectures and versions and every
# sha256 difference is explained; 1 otherwise (the rows say which); 2 usage or unreadable input.
set -euo pipefail

usage() { sed -n '2,/^set -euo/p' "$0" | sed '$d; s/^# \{0,1\}//'; }
die2() { printf 'compare-rc: %s\n' "$*" >&2; exit 2; }
case ${1:-} in -h | --help) usage; exit 0 ;; esac
if [ $# -lt 2 ] || [ $# -gt 3 ]; then usage >&2; exit 2; fi
fz=$1 rc=$2 explained=${3:-}
for d in "$fz" "$rc"; do [ -d "$d" ] || die2 "not a directory: $d"; done
[ -z "$explained" ] || [ -r "$explained" ] || die2 "not readable: $explained"
command -v dpkg-deb >/dev/null || die2 "needs dpkg-deb (Debian, or the tlania/ci-deb13 image)"

# index DIR: "package<TAB>arch<TAB>version<TAB>sha256", sorted; a package/arch twice is an error
index() {
    local f p a v
    find "$1" -type f -name '*.deb' -print0 | while IFS= read -r -d '' f; do
        if ! { p=$(dpkg-deb -f "$f" Package) && a=$(dpkg-deb -f "$f" Architecture) && v=$(dpkg-deb -f "$f" Version); }; then
            printf 'compare-rc: not a .deb: %s\n' "$f" >&2
            exit 2
        fi
        printf '%s\t%s\t%s\t%s\n' "$p" "$a" "$v" "$(sha256sum < "$f" | cut -d' ' -f1)"
    done | LC_ALL=C sort
}
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
index "$fz" > "$tmp/fz" || exit 2
index "$rc" > "$tmp/rc" || exit 2
for s in fz rc; do
    dup=$(cut -f1,2 "$tmp/$s" | uniq -d | head -1)
    [ -z "$dup" ] || die2 "package listed twice in the $s side: $dup"
done
[ -s "$tmp/fz" ] || die2 "no .deb under $fz"
[ -s "$tmp/rc" ] || die2 "no .deb under $rc"
: > "$tmp/ok"
# shellcheck disable=SC2016  # literal backticks of the Markdown
[ -z "$explained" ] || grep -oE '^(- |\| )`[a-z0-9][a-z0-9+.-]+`' "$explained" | sed -E 's/^(- |\| )`([^`]+)`$/\2/' | LC_ALL=C sort -u > "$tmp/ok" || true

printf 'package\tarch\tversion_from_zero\tversion_rc\tresult\n'
LC_ALL=C join -t $'\t' -a 1 -a 2 -e '-' -o '0,1.2,1.3,1.4,2.2,2.3,2.4' \
    <(awk -F '\t' '{print $1 "|" $2 "\t" $2 "\t" $3 "\t" $4}' "$tmp/fz" | LC_ALL=C sort) \
    <(awk -F '\t' '{print $1 "|" $2 "\t" $2 "\t" $3 "\t" $4}' "$tmp/rc" | LC_ALL=C sort) |
    awk -F '\t' -v okf="$tmp/ok" '
        BEGIN { while ((getline l < okf) > 0) ok[l] = 1; bad = 0 }
        {
            split($1, k, "|"); pkg = k[1]; arch = k[2]
            if ($3 == "-") r = "only-rc"
            else if ($6 == "-") r = "only-from-zero"
            else if ($3 != $6) r = "version"
            else if ($4 == $7) r = "same"
            else if (pkg in ok) r = "explained"
            else r = "differs"
            if (r != "same" && r != "explained") bad = 1
            print pkg "\t" arch "\t" $3 "\t" $6 "\t" r
        }
        END { exit bad }'
