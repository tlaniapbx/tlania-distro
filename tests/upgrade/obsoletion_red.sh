#!/bin/bash
# T7.1 RED / T7.2 GREEN: an installed Issabel (the VM's exact component NEVRAs) obsoleted by
# renamed tlania-* packages. Asserts that the obsoleting transaction destroys nothing: menus,
# ACL rows, SQLite and MariaDB data, enabled/active units, the nftables table, the config lines
# the framework patches. Without the bridge release (D16) the old %preun/%postun scriptlets run
# with $1=0 and these assertions FAIL: that is the RED this test records for T7.1. With
# BRIDGE_RPMS (bridge issabel-* packages, T7.2) they are upgraded first and
# tlania-migrate-from-issabel --prepare creates the backup and the migration marker before the
# obsoletion: every assertion must pass, plus the one-by-one checks of the bridge (menus, ACL,
# MariaDB meetme, units, nftables table, httpd/php-fpm patches as on the installed system).
#
# Usage: tests/upgrade/obsoletion_red.sh RPM_DIR OUT_DIR
#   RPM_DIR   the VM baseline component RPMs (issabel-*, issabelPBX) + tlania-asterisk*
#   OUT_DIR   results: snap/before, snap/after, dnf logs, report.txt (scratch, outside any repo)
# Env: IMAGE (systemd AlmaLinux 10 image, default tlania-sysd:el10), DOCKER (default
#   "sudo docker"), REUSE=1 reuses the committed image tlania-red:installed (skips install),
#   BRIDGE_RPMS=dir, PREPARE=0 (with BRIDGE_RPMS: skip --prepare, no marker), ERASE="pkg ..."
#   (instead of the obsoletion: dnf remove these packages; the plain-erase pin of
#   bridge_plain_erase.sh), CONTROL=1 (negative control: no transaction between the
#   snapshots, must exit 0).
# Exit: 0 no damage (GREEN), 1 damage found (RED), 2 setup failure.
set -u
RPMS=$(realpath "${1:?RPM_DIR}"); OUT=$(realpath -m "${2:?OUT_DIR}")
IMAGE=${IMAGE:-tlania-sysd:el10}; DOCKER=${DOCKER:-sudo docker}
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
    sleep 5
    ex snapshot installed  # the Issabel system as installed, before the bridge
    $DOCKER exec "$NAME" bash -c "dnf -y upgrade /bridge/*.rpm > /out/dnf-bridge.log 2>&1" \
        || { echo "bridge upgrade failed"; exit 2; }
    $DOCKER exec "$NAME" rpm -qa --qf '%{NAME}-%{VERSION}-%{RELEASE}\n' 'issabel*' issabelPBX | sort > "$OUT/installed-bridge.txt"
    if [ "${PREPARE:-1}" = 1 ]; then
        $DOCKER exec "$NAME" tlania-migrate-from-issabel --prepare > "$OUT/prepare.log" 2>&1 \
            || { echo "tlania-migrate-from-issabel --prepare failed:"; cat "$OUT/prepare.log"; exit 2; }
        $DOCKER exec "$NAME" tlania-migrate-from-issabel --status > "$OUT/status.log" 2>&1
    fi
fi
sleep 5
ex snapshot before
if [ "${CONTROL:-0}" = 1 ]; then
    rc=0  # negative control: no transaction, both snapshots must compare equal
elif [ -n "${ERASE:-}" ]; then
    t1=$(date +%s)
    ex erase "$ERASE"; rc=$?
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
# one by one, the state D16 protects (T7.2): I = installed system before the bridge
is() { if eval "$2"; then echo "PASS $1"; else echo "FAIL $1"; fi; }
bridge_checks() {
    local I=$OUT/snap/installed u
    echo "-- bridge (T7.2): installed $(wc -l < "$OUT/installed-bridge.txt") packages, $(grep -cE -- '-[0-9]+\.1(\.el10)?$' "$OUT/installed-bridge.txt") bridge releases"
    is "marker and backup created by --prepare" "grep -q 'marker: present' '$OUT/status.log' && grep -q 'bridge guard: every installed issabel package' '$OUT/status.log'"
    is "menu rows: $(wc -l < "$I/menu-rows.txt") installed, $(wc -l < "$A/menu-rows.txt") after" "cmp -s '$I/menu-rows.txt' '$A/menu-rows.txt'"
    is "ACL rows: $(wc -l < "$I/acl-rows.txt") installed, $(wc -l < "$A/acl-rows.txt") after" "cmp -s '$I/acl-rows.txt' '$A/acl-rows.txt'"
    is "MariaDB database meetme kept (and its tables)" "grep -qx meetme '$A/mariadb-databases.txt' && [ \"\$(grep -c '^meetme' '$A/mariadb-rowcounts.txt')\" = \"\$(grep -c '^meetme' '$I/mariadb-rowcounts.txt')\" ]"
    is "MariaDB databases as installed" "cmp -s '$I/mariadb-databases.txt' '$A/mariadb-databases.txt'"
    for u in issabel-firewall.service issabel-portknock.service issabel-geoip-update.timer storage.path amportal-reload.service; do
        is "unit $u enabled as installed ($(grep -cx "$u" "$I/units-enabled.txt") before, $(grep -cx "$u" "$A/units-enabled.txt") after)" \
            "[ \"\$(grep -cx '$u' '$I/units-enabled.txt')\" = \"\$(grep -cx '$u' '$A/units-enabled.txt')\" ]"
    done
    is "enabled units as installed" "cmp -s '$I/units-enabled.txt' '$A/units-enabled.txt'"
    is "active units as installed" "cmp -s '$I/units-active.txt' '$A/units-active.txt'"
    is "nftables table inet issabel kept" "grep -qx 'table inet issabel' '$A/nft-tables.txt' && cmp -s '$I/nft-tables.txt' '$A/nft-tables.txt'"
    is "httpd.conf #User/#Group apache, php.conf #php_value, www.conf pool asterisk (as installed)" "cmp -s '$I/config-lines.txt' '$A/config-lines.txt' && grep -q '^[0-9]*:user = asterisk' '$A/config-lines.txt'"
    is "bridge upgrade itself: httpd/php/www.conf lines as installed" "cmp -s '$I/config-lines.txt' '$B/config-lines.txt'"
    is "SELinux module/fcontext as installed" "cmp -s '$I/selinux.txt' '$A/selinux.txt'"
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
    if [ -n "${BRIDGE_RPMS:-}" ] && [ "${PREPARE:-1}" = 1 ] && [ -z "${ERASE:-}" ] && [ "${CONTROL:-0}" != 1 ]; then
        bridge_checks
    fi
} > "$R"
cat "$R"; grep -q '^FAIL' "$R" && fail=1
for f in menu-rows acl-rows sqlite-files sqlite-rowcounts mariadb-databases mariadb-rowcounts units-enabled units-active \
         nft-tables selinux config-lines cron.d files firstboot-spool rpmsave; do
    diff "$B/$f.txt" "$A/$f.txt" > "$OUT/diff-$f.txt" 2>&1
done
echo "total ${SECONDS}s; diffs in $OUT/diff-*.txt"
[ "$rc" = 0 ] || exit 2
exit $fail
