#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# manual_trace_test.sh: every command in a code block of the user manual has a row in
# docs/manual/TRACE.md (T20.1d).
#   bash tests/docs/manual_trace_test.sh [MANUAL_DIR]
# MANUAL_DIR defaults to docs/manual. For every page *.md except TRACE.md:
# 1. the commands are the lines of the fenced blocks tagged sh, bash, console or untagged
#    (text and ini blocks are file contents, not commands). A line that is indented below the
#    fence, or follows a line ending in "\", continues the previous command; blank lines and
#    "#" comment lines are skipped; a trailing " # comment" is dropped; runs of blanks count
#    as one. The first line of each command is its key.
# 2. TRACE.md has a "## <page file name>" section whose table has a row with that key as a
#    `...` span in its first cell ("\|" inside a span reads as "|").
# Exit 0 when every command is traced, 1 otherwise, 2 on a usage error.
d=$(cd "$(dirname "$0")/../.." && pwd)
dir=${1:-$d/docs/manual}
trace=$dir/TRACE.md
[ -r "$trace" ] || { echo "manual_trace_test: cannot read $trace" >&2; exit 2; }

# page<TAB>span for every `...` span in the first cell of a table row of TRACE.md
trace_spans() {
    awk '
        /^## / { split(substr($0, 4), w, " "); page = w[1]; next }
        page != "" && /^\|/ && !/^\|[-| ]*$/ {
            row = $0; gsub(/\\\|/, "\001", row)
            split(row, cell, "|"); c = cell[2]
            while (match(c, /`[^`]+`/)) {
                s = substr(c, RSTART + 1, RLENGTH - 2); c = substr(c, RSTART + RLENGTH)
                gsub(/\001/, "|", s); gsub(/[ \t]+/, " ", s); sub(/^ /, "", s); sub(/ $/, "", s)
                print page "\t" s
            }
        }' "$trace"
}

# page<TAB>first line of each command in the sh/bash/console/untagged blocks of one page
page_commands() { # FILE
    awk -v page="$(basename "$1")" '
        function key(l) {
            sub(/[ \t]+#[ \t].*$/, "", l); sub(/[ \t]*\\$/, "", l)
            gsub(/[ \t]+/, " ", l); sub(/^ /, "", l); sub(/ $/, "", l)
            return l
        }
        !inb && /^[ \t]*```/ {
            inb = 1; ind = $0; sub(/```.*/, "", ind); tag = $0; sub(/^[ \t]*```/, "", tag)
            gsub(/[ \t]/, "", tag); cmd = (tag == "" || tag == "sh" || tag == "bash" || tag == "console")
            cont = 0; next
        }
        inb && /^[ \t]*```[ \t]*$/ { inb = 0; next }
        inb && cmd {
            l = $0; if (substr(l, 1, length(ind)) == ind) l = substr(l, length(ind) + 1)
            if (l ~ /^[ \t]*$/) { cont = 0; next }
            if (cont || l ~ /^[ \t]/) { cont = (l ~ /\\[ \t]*$/); next }
            cont = (l ~ /\\[ \t]*$/)
            if (l ~ /^#/) next
            sub(/^\$ /, "", l)
            print page "\t" key(l)
        }' "$1"
}

spans=$(trace_spans)
P=0 F=0
for f in "$dir"/*.md; do
    [ "$(basename "$f")" = TRACE.md ] && continue
    while IFS=$'\t' read -r page c; do
        [ -n "$c" ] || continue
        if grep -qxF -- "$page"$'\t'"$c" <<< "$spans"; then
            echo "ok   - $page: $c"; P=$((P + 1))
        else
            echo "FAIL - $page: no TRACE.md row for: $c"; F=$((F + 1))
        fi
    done < <(page_commands "$f")
done
echo "manual_trace_test: commands $((P + F)), traced $P, untraced $F"
[ "$P" -gt 0 ] || { echo "FAIL - no command found under $dir"; exit 1; }
[ "$F" -eq 0 ]
