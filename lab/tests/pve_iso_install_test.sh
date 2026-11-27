#!/bin/bash
# shellcheck disable=SC2015,SC2016  # ok/bad always return 0; literal $run in the sed pattern
# lab/pve-iso-install.sh step 4 summary (found on the lab row of 2026-11-26): the script runs
# under `set -euo pipefail`, so a summary block whose `grep '^FAIL'` finds nothing (a green
# run) must not abort the script before "packages N" and "result GREEN" are written. The block
# is cut out of the script and run with fixture files; a red run still lists its FAIL lines.
# Runs no network tool.
set -u
# shellcheck source=lab/tests/lib.sh
. "$(dirname "$0")/lib.sh"

script=$LAB_TOP/lab/pve-iso-install.sh
W=$(mktemp -d)
trap 'rm -rf "$W"' EXIT

# the summary block: from the line that opens the group to "} > "$run/summary.txt""
sed -n '/stamp "checks-end/,/} > "\$run\/summary.txt"/p' "$script" | sed 1d > "$W/block.sh"
if grep -q 'summary.txt' "$W/block.sh"; then ok "summary block found in pve-iso-install.sh"; else bad "summary block found in pve-iso-install.sh"; fi

# run_block CRC CHECKS_TEXT: runs the block in a strict shell; prints its exit code
run_block() {
    local run=$W/run-$1
    rm -rf "$run"; mkdir -p "$run"
    printf '%s\n' "$2" > "$run/checks.txt"
    printf 'pkg-a\t1\npkg-b\t2\npkg-c\t3\n' > "$run/dpkg-query.txt"
    printf '2026-01-01T00:00:00Z 100 install-start\n2026-01-01T00:10:00Z 700 install-end\n' > "$run/timings.txt"
    (
        set -euo pipefail
        # shellcheck disable=SC2034  # used by the block
        vmid=202 fw=bios cpu=host crc=$1 T=$run/timings.txt
        # shellcheck source=/dev/null
        . "$W/block.sh"
    ) >/dev/null 2>&1
    echo $?
}

rc=$(run_block 0 "$(printf 'PASS: a\nPASS: b\nRESUMEN: PASS=2 FAIL=0')")
[ "$rc" = 0 ] && ok "green run: summary block exits 0 (rc $rc)" || bad "green run: summary block exits 0 (rc $rc)"
s=$W/run-0/summary.txt
grep -qx 'result GREEN' "$s" && ok "green run: summary says result GREEN" || bad "green run: summary says result GREEN"
grep -qx 'packages 3' "$s" && ok "green run: summary counts the packages" || bad "green run: summary counts the packages"
grep -qx 'RESUMEN: PASS=2 FAIL=0' "$s" && ok "green run: summary keeps the RESUMEN line" || bad "green run: summary keeps the RESUMEN line"

rc=$(run_block 1 "$(printf 'PASS: a\nFAIL: b broke\nRESUMEN: PASS=1 FAIL=1')")
s=$W/run-1/summary.txt
[ "$rc" = 0 ] && ok "red run: summary block completes (rc $rc)" || bad "red run: summary block completes (rc $rc)"
grep -qx 'FAIL: b broke' "$s" && ok "red run: summary lists the FAIL line" || bad "red run: summary lists the FAIL line"
grep -qx 'result RED' "$s" && ok "red run: summary says result RED" || bad "red run: summary says result RED"

summary
