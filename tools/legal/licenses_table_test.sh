#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# shellcheck disable=SC2015  # ok/ko return 0
# licenses_table_test.sh: per-row comparison of tools/legal/header_count.py with the "Headers
# (files)" column of docs/baseline/licenses.md (T20.5 verifier probe 4).
#   bash tools/legal/licenses_table_test.sh
# Always: the table parses into 22 rows and the comparator reports a planted difference.
# On the real files: when the 22 repositories sit side by side next to this repository (or under
# $LICENSES_WORKSPACE), each one's $LICENSES_REF (default official/main, the ref the table was
# generated from; falls back to main) is exported with git archive into a mktemp directory and
# counted; every row must match. Without them (CI) that part is reported as SKIP; set
# LICENSES_REQUIRE=1 to make a missing repository a failure.
set -u
here=$(cd "$(dirname "$0")" && pwd)
d=$(cd "$here/../.." && pwd)
table=$d/docs/baseline/licenses.md
ws=${LICENSES_WORKSPACE:-$(cd "$d/.." && pwd)}
ref=${LICENSES_REF:-official/main}
t=$(mktemp -d); trap 'rm -rf "$t"' EXIT
fail=0
ok() { echo "PASS: $1"; }
ko() { echo "FAIL: $1"; fail=1; }

# compare TABLE HEADER-OUTPUT: prints "DIFF <repo> table=<...> count=<...>" per mismatch and
# "rows=N compared=M differences=K"; exit 1 on any difference or missing repository line.
# With HEADER-OUTPUT "-" only the table is parsed: one "ROW <repo> <headers>" line per row.
compare() {
    python3 - "$1" "$2" <<'EOF'
import re, sys
table, counts = sys.argv[1], sys.argv[2]
rows = []
for line in open(table, encoding='utf-8'):
    c = [x.strip() for x in line.strip().strip('|').split('|')]
    if len(c) < 4 or c[0] in ('Repo', '') or set(c[0]) <= set('-'):
        continue
    m = re.fullmatch(r'(.*) \(of (\d+) files?\)', c[3])
    if not m:
        continue
    name = c[0].split(' ')[0]
    if name.startswith('issabelPBX'):
        repo = 'tlaniaPBX'
    elif name == 'panel-issabel5':
        repo = 'tlania-control-panel'
    elif name.startswith('tlania-'):
        repo = name
    else:
        repo = 'tlania-' + name
    forms = '-' if m.group(1) == 'none' else m.group(1)
    rows.append((repo, forms, int(m.group(2))))
if counts == '-':
    for r in rows:
        print('ROW %s files=%d %s' % (r[0], r[2], r[1]))
    sys.exit(0)
got = {}
for line in open(counts, encoding='utf-8'):
    m = re.fullmatch(r'(\S+) files=(\d+) (.*) none=(\d+)', line.strip())
    if m and m.group(1) != 'total':
        got[m.group(1)] = (m.group(3), int(m.group(2)))
diff = 0
for repo, forms, n in rows:
    if repo not in got:
        print('DIFF %s table=%s(of %d) count=missing' % (repo, forms, n)); diff += 1
    elif got[repo] != (forms, n):
        print('DIFF %s table=%s(of %d) count=%s(of %d)' % (repo, forms, n, got[repo][0], got[repo][1])); diff += 1
print('rows=%d compared=%d differences=%d' % (len(rows), len(rows), diff))
sys.exit(1 if diff else 0)
EOF
}

rows=$(compare "$table" -); rc=$?
n=$(grep -c '^ROW ' <<<"$rows")
[ $rc -eq 0 ] && [ "$n" = 22 ] && ok "table parses into 22 rows" || ko "table rows: rc=$rc n=$n"
# names only: the counts change every time the table is regenerated (the real-file comparison below checks them)
grep -q '^ROW tlania-firstboot files=[0-9]' <<<"$rows" && grep -q '^ROW tlaniaPBX files=[0-9]' <<<"$rows" \
    && grep -q '^ROW tlania-control-panel files=[0-9]' <<<"$rows" && ok "row names map to repository directories" || ko "mapping: $rows"

# comparator self-check: counts equal to the table pass, one planted difference fails
sed -n 's/^ROW \(\S*\) files=\([0-9]*\) \(.*\)$/\1 files=\2 \3 none=0/p' <<<"$rows" > "$t/same.txt"
compare "$table" "$t/same.txt" >/dev/null && ok "comparator: equal counts pass" || ko "comparator equal"
sed '0,/^tlania-framework /s/GPL-3+: 87/GPL-3+: 86/' "$t/same.txt" > "$t/planted.txt"
out=$(compare "$table" "$t/planted.txt"); rc=$?
[ $rc -eq 1 ] && grep -q '^DIFF tlania-framework ' <<<"$out" && grep -q 'differences=1$' <<<"$out" \
    && ok "comparator: planted difference reported" || ko "planted: rc=$rc $out"
grep -v '^tlania-geoip ' "$t/same.txt" > "$t/missing.txt"
out=$(compare "$table" "$t/missing.txt"); rc=$?
[ $rc -eq 1 ] && grep -q '^DIFF tlania-geoip .*count=missing' <<<"$out" && ok "comparator: missing repository reported" || ko "missing: $out"

# the real files
repos=$(sed -n 's/^ROW \(\S*\) .*/\1/p' <<<"$rows")
mkdir -p "$t/ws"; absent=""
for r in $repos; do
    g=$ws/$r
    if ! git -C "$g" rev-parse -q --verify "$ref^{tree}" >/dev/null 2>&1; then
        if git -C "$g" rev-parse -q --verify "main^{tree}" >/dev/null 2>&1; then use=main; else absent="$absent $r"; continue; fi
    else use=$ref; fi
    mkdir -p "$t/ws/$r" && git -C "$g" archive "$use" | tar -x -C "$t/ws/$r" || ko "archive $r $use"
    echo "INFO: $r at $use $(git -C "$g" rev-parse --short=10 "$use")"
done
if [ -n "$absent" ]; then
    if [ "${LICENSES_REQUIRE:-0}" = 1 ]; then ko "repositories missing under $ws:$absent"
    else echo "SKIP: real-file comparison (repositories missing under $ws:$absent)"; fi
else
    # shellcheck disable=SC2086  # $repos splits into names
    python3 "$here/header_count.py" "$t/ws" $repos > "$t/real.txt" || ko "header_count.py exit $?"
    out=$(compare "$table" "$t/real.txt"); rc=$?
    echo "$out"
    [ $rc -eq 0 ] && ok "real files: every row matches the table" || ko "real files differ from the table"
fi
[ $fail -eq 0 ] && echo "ALL PASS"
exit $fail
