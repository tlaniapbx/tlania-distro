#!/bin/bash
# T7.1 RED / T7.2 GREEN: an installed Issabel (the VM's exact component NEVRAs) obsoleted by
# renamed tlania-* packages. Asserts that the obsoleting transaction destroys nothing: menus,
# ACL rows, SQLite and MariaDB data, enabled/active units, the nftables table, the config lines
# the framework patches. Without the bridge release (D16) the old %preun/%postun scriptlets run
# with $1=0 and these assertions FAIL: that is the RED this test records for T7.1. With
# BRIDGE_RPMS (bridge issabel-* packages, T7.2) they are installed and the migration marker
# is created before the obsoletion, and every assertion must pass.
#
# Usage: tests/upgrade/obsoletion_red.sh RPM_DIR OUT_DIR
#   RPM_DIR   the VM baseline component RPMs (issabel-*, issabelPBX) + tlania-asterisk*
#   OUT_DIR   results: snap/before, snap/after, dnf logs, report.txt (scratch, outside any repo)
# Env: IMAGE (systemd AlmaLinux 10 image, default tlania-sysd:el10), DOCKER (default
#   "sudo docker"), REUSE=1 reuses the committed image tlania-red:installed (skips install),
#   BRIDGE_RPMS=dir, MARKER=/var/lib/tlania/migrating, CONTROL=1 (negative control: no
#   transaction between the snapshots, must exit 0).
# Exit: 0 no damage (GREEN), 1 damage found (RED), 2 setup failure.
set -u
RPMS=$(realpath "${1:?RPM_DIR}"); OUT=$(realpath -m "${2:?OUT_DIR}")
IMAGE=${IMAGE:-tlania-sysd:el10}; DOCKER=${DOCKER:-sudo docker}
MARKER=${MARKER:-/var/lib/tlania/migrating}
HERE=$(cd "$(dirname "$0")" && pwd)
NAME=tlania-red-$$
mkdir -p "$OUT"
cleanup() { $DOCKER rm -f "$NAME" > /dev/null 2>&1 || :; }
trap cleanup EXIT
ex() { $DOCKER exec "$NAME" bash /t/obsoletion_red_inside.sh "$@"; }
start() {
    $DOCKER run -d --privileged --name "$NAME" --hostname issabel-red --cgroupns=host \
        -v /sys/fs/cgroup:/sys/fs/cgroup:rw -v "$RPMS":/rpms:ro -v "$HERE":/t:ro -v "$OUT":/out \
        ${BRIDGE_RPMS:+-v "$(realpath "$BRIDGE_RPMS")":/bridge:ro} "$1" /usr/sbin/init > /dev/null || exit 2
    for _ in $(seq 60); do
        $DOCKER exec "$NAME" systemctl is-system-running 2>/dev/null | grep -qE 'running|degraded' && return 0
        sleep 1
    done
}

t0=$(date +%s)
if [ "${REUSE:-0}" = 1 ] && $DOCKER image inspect tlania-red:installed > /dev/null 2>&1; then
    start tlania-red:installed
    $DOCKER exec "$NAME" systemctl start mariadb asterisk php-fpm httpd issabel-firewall fail2ban > /dev/null 2>&1
else
    start "$IMAGE"
    ex install || { echo "install phase failed"; exit 2; }
    $DOCKER commit "$NAME" tlania-red:installed > /dev/null
fi
echo "install ready in $(( $(date +%s) - t0 ))s"
if [ -n "${BRIDGE_RPMS:-}" ]; then
    $DOCKER exec "$NAME" bash -c "dnf -y upgrade /bridge/*.rpm > /out/dnf-bridge.log 2>&1 && mkdir -p $(dirname "$MARKER") && touch $MARKER" \
        || { echo "bridge upgrade failed"; exit 2; }
fi
sleep 5
ex snapshot before
if [ "${CONTROL:-0}" = 1 ]; then
    rc=0  # negative control: no transaction, both snapshots must compare equal
else
    ex stubs || exit 2
    t1=$(date +%s)
    ex obsolete; rc=$?
fi
echo "obsoleting transaction: rc=$rc, $(( $(date +%s) - ${t1:-$(date +%s)} ))s"
sleep 5
ex snapshot after

# --- assertions: one line per category, "same" or the counts of what disappeared/changed
B=$OUT/snap/before; A=$OUT/snap/after; R=$OUT/report.txt; fail=0
gone() { comm -23 <(sort "$B/$1") <(sort "$A/$1") | wc -l; }
added() { comm -13 <(sort "$B/$1") <(sort "$A/$1") | wc -l; }
check() { # name file
    local g a; g=$(gone "$2"); a=$(added "$2")
    if [ "$g" = 0 ] && [ "$a" = 0 ]; then echo "PASS $1: same ($(wc -l < "$B/$2") lines)"
    else echo "FAIL $1: $g lost, $a new/changed (before $(wc -l < "$B/$2"), after $(wc -l < "$A/$2"))"; fail=1; fi
}
{
    echo "obsoleting transaction rc=$rc"
    check "menu rows (menu.db)" menu-rows.txt
    check "ACL rows (acl.db)" acl-rows.txt
    check "SQLite files" sqlite-files.txt
    check "SQLite per-table row counts" sqlite-rowcounts.txt
    check "MariaDB databases" mariadb-databases.txt
    check "MariaDB per-table row counts" mariadb-rowcounts.txt
    check "enabled units" units-enabled.txt
    check "active units" units-active.txt
    check "nftables tables" nft-tables.txt
    check "SELinux module/fcontext" selinux.txt
    check "patched config lines" config-lines.txt
    check "cron.d" cron.d.txt
    check "files (path md5)" files.txt
    check "first-boot SQL spool" firstboot-spool.txt
    check ".rpmsave/.rpmnew files" rpmsave.txt
} > "$R"
cat "$R"; grep -q '^FAIL' "$R" && fail=1
for f in menu-rows acl-rows sqlite-files sqlite-rowcounts mariadb-databases mariadb-rowcounts units-enabled units-active \
         nft-tables selinux config-lines cron.d files firstboot-spool rpmsave; do
    diff "$B/$f.txt" "$A/$f.txt" > "$OUT/diff-$f.txt" 2>&1
done
echo "total ${SECONDS}s; diffs in $OUT/diff-*.txt"
[ "$rc" = 0 ] || exit 2
exit $fail
