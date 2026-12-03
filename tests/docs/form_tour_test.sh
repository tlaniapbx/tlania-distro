#!/usr/bin/env bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# tools/manual-shots/form_tour.py: the strip grouping keeps every row, in order, and no strip spans
# more than STRIP_MAX pixels unless a single row is taller than that.
set -u
here=$(cd "$(dirname "$0")/../.." && pwd)
PY=${MANUAL_SHOTS_PY:-python3}
"$PY" -I - "$here/tools/manual-shots" <<'P'
import sys
sys.path.insert(0, sys.argv[1])
try:
    import form_tour
except ImportError as e:  # Pillow or Playwright missing: the tool cannot run here either
    print(f"SKIP: {e}"); sys.exit(0)
fail = 0
def check(name, ok):
    global fail
    print(("ok: " if ok else "FAIL: ") + name); fail += 0 if ok else 1
rows = [{"box": [0, y, 100, 40]} for y in range(100, 3000, 50)]
g = form_tour.strips(rows, 860)
check("every row kept in order", [r for s in g for r in s] == rows)
check("no strip taller than 860", all(s[-1]["box"][1] + 40 - s[0]["box"][1] <= 860 for s in g))
check("more than one strip for a tall form", len(g) > 1)
tall = [{"box": [0, 0, 100, 2000]}, {"box": [0, 2100, 100, 30]}]
check("a row taller than the limit gets its own strip", [len(s) for s in form_tour.strips(tall, 860)] == [1, 1])
check("no rows, no strips", form_tour.strips([], 860) == [])
print("PASS" if not fail else "FAILED"); sys.exit(1 if fail else 0)
P
