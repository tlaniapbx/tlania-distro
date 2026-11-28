#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# shellcheck disable=SC2015,SC2016  # ok/bad always return 0; fake scripts expand at run time
# The chroots of from-zero stages 6 (repo) and 7 (seam) of lab/lib/from-zero-stages.sh.
# Found by the stage 6-7 rehearsal: apt in the seam chroot printed "E: Can not write log (Is
# /dev/pts mounted?)" and stage 7 passed anyway, and the tlania-module-sync output of the chroot
# install ("deferred", "reported problems") was never checked. Here:
#   - both chroots get /proc, /sys, /dev/pts and /run before apt runs, and lose every mount
#     below them on success and on failure;
#   - stage 7 fails on an apt "E:" line and on a failing apt-get (tee no longer hides it);
#   - stage 7 passes only when the module pass left exactly FZ_SEAM_QUEUED pending, as queued
#     SQL, with their <pkg>.queued records and the first-boot unit that applies them.
# Found by the next rehearsal: stage 7 installed without the package answers the ISO gives
# (iso/preseed/debconf-product.cfg, preseed/include), so dbconfig-common tried roundcube's
# database ("ERROR 2002", "noninteractive fail") where the ISO install never does. Here:
#   - stage 7 loads that very file with debconf-set-selections in the chroot before
#     apt-get install, and fails when the file is missing or debconf-set-selections fails;
#   - stage 7 fails on a dbconfig-common "noninteractive fail" or an "ERROR 2002" in the log.
# debootstrap, chroot, mount and umount are fakes (the mount table is a file, FZ_PROC_MOUNTS);
# no network, no root.
set -u
# shellcheck source=lab/tests/lib.sh
. "$(dirname "$0")/lib.sh"
# shellcheck source=lab/lib/from-zero-stages.sh
. "$LAB_TOP/lab/lib/from-zero-stages.sh"

W=$(mktemp -d)
trap 'rm -rf "$W"' EXIT
export FZ_WORK=$W/work FZ_SRC=$W/work/src FZ_RUN=$W/work/run FZ_DISTRO=$W/distro FZ_TAG=t1
export FZ_PROC_MOUNTS=$W/mounts W
mkdir -p "$FZ_SRC/tlania-x/ci-out" "$FZ_RUN" "$FZ_DISTRO/lab" "$FZ_DISTRO/repo" "$FZ_DISTRO/iso/lib" \
    "$FZ_DISTRO/iso/preseed" "$W/bin"
: > "$FZ_PROC_MOUNTS"
cp "$LAB_TOP/iso/preseed/debconf-product.cfg" "$FZ_DISTRO/iso/preseed/debconf-product.cfg"
cp "$LAB_TOP/iso/lib/iso-build.sh" "$FZ_DISTRO/iso/lib/iso-build.sh"
printf 'tlania-x\tt1\t%s\n' "$(printf 'a%.0s' {1..40})" > "$FZ_DISTRO/lab/rc-commits.tsv"
echo tlania-x > "$FZ_DISTRO/repo/components.list"
printf 'mkdir -p "$1" && touch "$1/tlania-x_1_all.deb"\n' > "$FZ_DISTRO/repo/collect.sh"
printf 'mkdir -p "$TLANIA_PUBLISH_ROOT/debian/dists" "$TLANIA_APTLY_ROOT"\n' > "$FZ_DISTRO/repo/publish.sh"
cat > "$W/bin/debootstrap" <<'EOF'
#!/bin/sh
t=$3
mkdir -p "$t/etc/apt/sources.list.d" "$t/usr/sbin" "$t/proc" "$t/sys" "$t/dev" "$t/run" && touch "$t/etc/apt/sources.list"
EOF
# mount [-t TYPE] [-o OPTS] [--bind] SRC TARGET: one /proc/mounts line (a remount adds none)
cat > "$W/bin/mount" <<'EOF'
#!/bin/bash
type=none opts=rw bind=0
while [ $# -gt 2 ]; do
    case $1 in -t) type=$2; shift 2 ;; -o) opts=$2; shift 2 ;; --bind) bind=1; shift ;; *) shift ;; esac
done
case $opts in remount*) exit 0 ;; esac
[ "$bind" = 1 ] && type=bind
[ -d "$2" ] || { echo "mount: $2: mount point does not exist" >&2; exit 32; }
printf '%s %s %s %s 0 0\n' "$1" "$2" "$type" "$opts" >> "$FZ_PROC_MOUNTS"
EOF
cat > "$W/bin/umount" <<'EOF'
#!/bin/sh
[ "$1" = -l ] && shift
awk -v t="$1" '$2 != t' "$FZ_PROC_MOUNTS" > "$FZ_PROC_MOUNTS.new" && mv "$FZ_PROC_MOUNTS.new" "$FZ_PROC_MOUNTS"
EOF
# chroot DIR CMD...: records the mounts below DIR when apt runs; the module pass of the install
# leaves the <pkg>.queued records of FAKE_QUEUED and the first-boot unit (unless FAKE_NO_UNIT);
# debconf-set-selections keeps its stdin in W/debconf.in (exit FAKE_DSS_RC); W/order.log
# lists the debconf-set-selections and apt-get install calls in order
cat > "$W/bin/chroot" <<'EOF'
#!/bin/bash
c=$1; shift
case "$*" in
    debconf-set-selections*)
        echo debconf-set-selections >> "$W/order.log"
        cat > "$W/debconf.in"
        exit "${FAKE_DSS_RC:-0}" ;;
    *"apt-get install"*) echo apt-get-install >> "$W/order.log" ;;
esac
case "$*" in
    *apt-get*)
        printf '%s|%s\n' "$*" "$(awk -v d="$c/" 'index($2, d) == 1 {printf "%s:%s ", substr($2, length(d)), $3}' "$FZ_PROC_MOUNTS")" >> "$W/apt-mounts.log" ;;
esac
case "$*" in
    *"apt-get install"*)
        s=$c/var/lib/tlania/modules
        mkdir -p "$s"
        for p in ${FAKE_QUEUED-tlania-endpointconfig2 tlania-pbx}; do touch "$s/$p.queued"; done
        if [ -z "${FAKE_NO_UNIT:-}" ]; then
            mkdir -p "$c/usr/lib/systemd/system/mariadb.service.d"
            printf '[Unit]\nWants=tlania-module-sync.service\n' > "$c/usr/lib/systemd/system/mariadb.service.d/tlania-module-sync.conf"
            printf '[Unit]\nConditionPathExistsGlob=/var/lib/tlania/modules/*.queued\n' > "$c/usr/lib/systemd/system/tlania-module-sync.service"
        fi
        printf 'Setting up tlania (0.1) ...\n%s' "${FAKE_INSTALL_OUT:-}"
        exit "${FAKE_INSTALL_RC:-0}" ;;
    *dpkg-query*) printf 'ii \ttlania\t0.1\n' ;;
    *"tlania-module-sync --check"*)
        printf '%s' "${FAKE_CHECK_OUT-pending: tlania-endpointconfig2 (queued SQL)
pending: tlania-pbx (queued SQL)
}"
        exit "${FAKE_CHECK_RC:-1}" ;;
esac
exit 0
EOF
chmod +x "$W/bin"/*
PATH=$W/bin:$PATH
fz_lab_key() {
    export GNUPGHOME=$W/gnupg
    mkdir -p "$GNUPGHOME"
    printf 'B%.0s' {1..40} > "$GNUPGHOME/subkey.fpr"
    echo pass > "$GNUPGHOME/passphrase.txt"
    echo key > "$FZ_RUN/lab-keyring.pgp"
}

n=0
run_stage() {
    n=$((n + 1)); : > "$W/apt-mounts.log"; : > "$W/order.log"; rm -f "$W/debconf.in"
    (set -e; "fz_stage_$1") > "$W/$1.$n.log" 2>&1
}
left() { awk -v d="$FZ_WORK/" 'index($2, d) == 1' "$FZ_PROC_MOUNTS"; }
# the API file systems apt and the maintainer scripts expect, on every apt-get call of the stage
api_ok() {
    local m want
    [ -s "$W/apt-mounts.log" ] || return 1
    while IFS='|' read -r _ m; do
        for want in /proc:proc /sys:sysfs /dev/pts:devpts /run:tmpfs; do
            [[ " $m " == *" $want "* ]] || return 1
        done
    done < "$W/apt-mounts.log"
}

for stage in repo seam; do
    run_stage "$stage"; rc=$?
    [ "$rc" -eq 0 ] && ok "stage $stage passes" || bad "stage $stage: $(tail -3 "$W/$stage.$n.log")"
    api_ok && ok "stage $stage: apt runs with /proc, /sys, /dev/pts and /run mounted in the chroot" ||
        bad "stage $stage: mounts when apt ran: $(tr '\n' ';' < "$W/apt-mounts.log")"
    [ -z "$(left)" ] && ok "stage $stage: nothing stays mounted below the work tree" || bad "stage $stage left: $(left | tr '\n' ';')"
done

# stage 7: the ISO's package answers, loaded before the install, from the one file
[ "$(tr '\n' ' ' < "$W/order.log")" = "debconf-set-selections apt-get-install " ] &&
    ok "stage seam runs debconf-set-selections in the chroot before apt-get install" ||
    bad "seam calls: $(tr '\n' ' ' < "$W/order.log")"
cmp -s "$W/debconf.in" "$LAB_TOP/iso/preseed/debconf-product.cfg" &&
    ok "stage seam loads exactly iso/preseed/debconf-product.cfg (the file the ISO preseed includes)" ||
    bad "debconf-set-selections input differs from iso/preseed/debconf-product.cfg"
FAKE_DSS_RC=1 run_stage seam; rc=$?
[ "$rc" -ne 0 ] && grep -q 'debconf-set-selections' "$W/seam.$n.log" && ! grep -q apt-get-install "$W/order.log" &&
    ok "stage seam fails, before installing, when debconf-set-selections fails" ||
    bad "seam with debconf-set-selections rc 1: rc=$rc $(tail -3 "$W/seam.$n.log")"
mv "$FZ_DISTRO/iso/preseed/debconf-product.cfg" "$W/dp.cfg"
run_stage seam; rc=$?
mv "$W/dp.cfg" "$FZ_DISTRO/iso/preseed/debconf-product.cfg"
[ "$rc" -ne 0 ] && grep -q 'debconf-product.cfg' "$W/seam.$n.log" && ! grep -q apt-get-install "$W/order.log" &&
    ok "stage seam fails, before installing, without iso/preseed/debconf-product.cfg" ||
    bad "seam without debconf-product.cfg: rc=$rc $(tail -3 "$W/seam.$n.log")"
[ -z "$(left)" ] && ok "a failed debconf seeding leaves nothing mounted" || bad "failed seeding left: $(left | tr '\n' ';')"
# dbconfig-common trying a database the ISO install never makes
FAKE_INSTALL_OUT='ERROR 2002 (HY000): Can'"'"'t connect to local server through socket '"'"'/run/mysqld/mysqld.sock'"'"' (2)
' run_stage seam; rc=$?
[ "$rc" -ne 0 ] && grep -q 'dbconfig' "$W/seam.$n.log" &&
    ok "stage seam fails on an ERROR 2002 in the install log" || bad "seam with ERROR 2002: rc=$rc $(tail -3 "$W/seam.$n.log")"
FAKE_INSTALL_OUT='dbconfig-common: roundcube configure: noninteractive fail.
' run_stage seam; rc=$?
[ "$rc" -ne 0 ] && grep -q 'noninteractive fail' "$W/seam.$n.log" &&
    ok "stage seam fails on a dbconfig-common noninteractive fail" || bad "seam with noninteractive fail: rc=$rc $(tail -3 "$W/seam.$n.log")"

# stage 7: an apt E: line fails the stage even when apt-get exits 0, and the mounts go
FAKE_INSTALL_OUT='E: Can not write log (Is /dev/pts mounted?) - posix_openpt (19: No such device)
' run_stage seam; rc=$?
[ "$rc" -ne 0 ] && grep -q 'E: Can not write log' "$W/seam.$n.log" && grep -q 'apt reported errors' "$W/seam.$n.log" &&
    ok "stage seam fails on an apt E: line, naming it" || bad "seam with an E: line: rc=$rc $(tail -3 "$W/seam.$n.log")"
[ -z "$(left)" ] && ok "a failed stage seam leaves nothing mounted" || bad "failed seam left: $(left | tr '\n' ';')"

FAKE_INSTALL_RC=100 run_stage seam; rc=$?
[ "$rc" -ne 0 ] && grep -q 'apt-get install tlania failed' "$W/seam.$n.log" &&
    ok "stage seam fails when apt-get install fails (tee no longer hides its status)" ||
    bad "seam with apt-get rc 100: rc=$rc $(tail -3 "$W/seam.$n.log")"
[ -z "$(left)" ] && ok "a failed apt-get leaves nothing mounted" || bad "failed apt-get left: $(left | tr '\n' ';')"

# stage 7: the module pass of the chroot install
FAKE_CHECK_OUT='pending: tlania-endpointconfig2 (queued SQL)
pending: tlania-pbx (queued SQL)
pending: tlania-agenda (install, package not configured)
' run_stage seam; rc=$?
[ "$rc" -ne 0 ] && grep -q 'tlania-agenda' "$W/seam.$n.log" &&
    ok "stage seam fails on a module still deferred after the install" || bad "extra pending module: rc=$rc $(tail -3 "$W/seam.$n.log")"
FAKE_CHECK_OUT='pending: tlania-pbx (queued SQL)
' FAKE_QUEUED=tlania-pbx run_stage seam; rc=$?
[ "$rc" -ne 0 ] && grep -q 'tlania-endpointconfig2' "$W/seam.$n.log" &&
    ok "stage seam fails when an expected module is not queued for the first boot" ||
    bad "missing queued module: rc=$rc $(tail -3 "$W/seam.$n.log")"
FAKE_QUEUED=tlania-pbx run_stage seam; rc=$?
[ "$rc" -ne 0 ] && grep -q 'queued' "$W/seam.$n.log" &&
    ok "stage seam fails when a pending module has no <pkg>.queued record" || bad "missing .queued: rc=$rc $(tail -3 "$W/seam.$n.log")"
FAKE_CHECK_OUT='pending: tlania-endpointconfig2 (install)
pending: tlania-pbx (queued SQL)
' run_stage seam; rc=$?
[ "$rc" -ne 0 ] && ok "stage seam fails when an expected module is pending for another reason than queued SQL" ||
    bad "pending install accepted: $(tail -3 "$W/seam.$n.log")"
FAKE_CHECK_RC=75 run_stage seam; rc=$?
[ "$rc" -ne 0 ] && ok "stage seam fails when tlania-module-sync --check cannot run (exit 75)" || bad "check rc 75 accepted"
FAKE_NO_UNIT=1 run_stage seam; rc=$?
[ "$rc" -ne 0 ] && grep -q 'tlania-module-sync.service' "$W/seam.$n.log" &&
    ok "stage seam fails when no first-boot unit applies the queued SQL" || bad "no unit: rc=$rc $(tail -3 "$W/seam.$n.log")"
[ -z "$(left)" ] && ok "the failed module checks leave nothing mounted" || bad "module checks left: $(left | tr '\n' ';')"

# the mount helper itself
c=$FZ_WORK/chroot-api
mkdir -p "$c/proc" "$c/sys" "$c/dev" "$c/run"
fz_chroot_api_mount "$c" > "$W/api.log" 2>&1 && ok "fz_chroot_api_mount mounts" || bad "fz_chroot_api_mount: $(cat "$W/api.log")"
grep -q " $c/dev/pts devpts [^ ]*newinstance" "$FZ_PROC_MOUNTS" && grep -q " $c/sys sysfs [^ ]*ro" "$FZ_PROC_MOUNTS" &&
    ok "a private devpts instance (newinstance) and a read-only /sys" || bad "mount options: $(left | tr '\n' ';')"
[ -d "$c/run/lock" ] && ok "/run/lock exists in the chroot's new /run (/var/lock points there)" || bad "no /run/lock"
fz_chroot_umount "$c"
[ -z "$(left)" ] && ok "fz_chroot_umount takes them all down" || bad "left: $(left | tr '\n' ';')"
summary
