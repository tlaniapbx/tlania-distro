#!/bin/bash
# T7.2 pin: without the migration marker, a plain erase of a bridge issabel-* package still
# cleans up exactly as the package it replaced did. Runs obsoletion_red.sh twice in ERASE mode
# from the same installed system (tlania-red:installed): once with the installed (VM) packages,
# once after the upgrade to the bridge packages without --prepare. What each erase removed
# (menu rows, ACL rows, MariaDB databases and rows, enabled and active units, nftables) must be
# the same set, and not empty.
#
# Usage: tests/upgrade/bridge_plain_erase.sh RPM_DIR BRIDGE_DIR OUT_DIR
# Env: ERASE (default "issabel-agenda issabel-storage"), DOCKER, IMAGE as obsoletion_red.sh.
# Exit: 0 same cleanup, 1 different or nothing removed, 2 setup failure.
set -u
RPMS=${1:?RPM_DIR}; BRIDGE=${2:?BRIDGE_DIR}; OUT=$(realpath -m "${3:?OUT_DIR}")
HERE=$(cd "$(dirname "$0")" && pwd)
export ERASE=${ERASE:-issabel-agenda issabel-storage} REUSE=1
mkdir -p "$OUT"
# obsoletion_red.sh exits 1 here (the erase removes state on purpose); anything else but 0 is a setup failure
REUSE=1 bash "$HERE/obsoletion_red.sh" "$RPMS" "$OUT/installed" > "$OUT/installed.log" 2>&1
case $? in 0|1) ;; *) echo "erase on the installed packages: setup failure"; tail -5 "$OUT/installed.log"; exit 2 ;; esac
BRIDGE_RPMS=$BRIDGE PREPARE=0 bash "$HERE/obsoletion_red.sh" "$RPMS" "$OUT/bridge" > "$OUT/bridge.log" 2>&1
case $? in 0|1) ;; *) echo "erase on the bridge packages: setup failure"; tail -5 "$OUT/bridge.log"; exit 2 ;; esac
[ -s "$OUT/installed/snap/after/menu-rows.txt" ] && [ -s "$OUT/bridge/snap/after/menu-rows.txt" ] || { echo "snapshots missing"; exit 2; }

fail=0
removed() { comm -23 <(sort "$1/snap/before/$2") <(sort "$1/snap/after/$2"); }
for f in menu-rows acl-rows mariadb-databases mariadb-rowcounts units-enabled units-active nft-tables; do
    a=$(removed "$OUT/installed" "$f.txt"); b=$(removed "$OUT/bridge" "$f.txt")
    if [ "$a" = "$b" ]; then echo "PASS $f: same cleanup ($(printf '%s' "$a" | grep -c .) lines removed)"
    else echo "FAIL $f: installed removed $(printf '%s' "$a" | grep -c .), bridge removed $(printf '%s' "$b" | grep -c .)"
         diff <(echo "$a") <(echo "$b") | head -10; fail=1; fi
done
for f in menu-rows acl-rows units-enabled; do
    n=$(removed "$OUT/bridge" "$f.txt" | grep -c .)
    if [ "$n" -gt 0 ]; then echo "PASS $f: the erase still removes ($n lines)"; else echo "FAIL $f: nothing removed"; fail=1; fi
done
grep -q 'bridge guard' "$OUT/bridge/status.log" 2> /dev/null && { echo "FAIL --prepare ran"; fail=1; }
echo "erased: $ERASE; bridge packages: $(grep -cE -- '-[0-9]+\.1(\.el10)?$' "$OUT/bridge/installed-bridge.txt")"
exit $fail
