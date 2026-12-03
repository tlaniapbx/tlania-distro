#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# shellcheck disable=SC2015,SC2016  # ok/bad always return 0; fake scripts expand at run time
# Los chroots de las etapas 6 (repo) y 7 (seam) de from-zero en lab/lib/from-zero-stages.sh.
# Se encontró al ensayar las etapas 6-7: apt en el chroot seam imprimía "E: Can not write log (Is
# /dev/pts mounted?)" y la etapa 7 pasaba de todos modos, y nunca se verificaba la salida de tlania-module-sync
# de la instalación en el chroot ("deferred", "reported problems"). Aquí:
#   - ambos chroots reciben /proc, /sys, /dev/pts y /run antes de que apt se ejecute, y pierden todo montaje
#     bajo ellos tanto al éxito como al fallo;
#   - la etapa 7 falla ante una línea "E:" de apt y ante un apt-get fallido (tee ya no lo oculta);
#   - la etapa 7 pasa solo cuando la pasada de módulos dejó exactamente FZ_SEAM_QUEUED pendientes, como
#     SQL en cola, con sus registros <pkg>.queued y la unidad de primer arranque que los aplica.
# Se encontró en el ensayo siguiente: la etapa 7 instalaba sin las respuestas de paquetes que da la ISO
# (iso/preseed/debconf-product.cfg, preseed/include), así que dbconfig-common intentaba la base
# de datos de roundcube ("ERROR 2002", "noninteractive fail") donde la instalación de la ISO nunca lo hace. Aquí:
#   - la etapa 7 carga ese mismo archivo con debconf-set-selections en el chroot antes de
#     apt-get install, y falla cuando falta el archivo o debconf-set-selections falla;
#   - la etapa 7 falla ante un "noninteractive fail" de dbconfig-common o un "ERROR 2002" en el registro.
# debootstrap, chroot, mount y umount son falsos (la tabla de montajes es un archivo, FZ_PROC_MOUNTS);
# sin red, sin root.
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
# mount [-t TYPE] [-o OPTS] [--bind] SRC TARGET: una línea de /proc/mounts (un remontaje no agrega ninguna)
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
# chroot DIR CMD...: registra los montajes bajo DIR cuando se ejecuta apt; la pasada de módulos de la instalación
# deja los registros <pkg>.queued de FAKE_QUEUED y la unidad de primer arranque (salvo FAKE_NO_UNIT);
# debconf-set-selections conserva su stdin en W/debconf.in (exit FAKE_DSS_RC); W/order.log
# lista en orden las llamadas a debconf-set-selections y apt-get install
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
# los sistemas de archivos de API que esperan apt y los scripts de mantenedor, en cada llamada a apt-get de la etapa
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

# etapa 7: las respuestas de paquetes de la ISO, cargadas antes de la instalación, desde el único archivo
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
# dbconfig-common intentando una base de datos que la instalación de la ISO nunca crea
FAKE_INSTALL_OUT='ERROR 2002 (HY000): Can'"'"'t connect to local server through socket '"'"'/run/mysqld/mysqld.sock'"'"' (2)
' run_stage seam; rc=$?
[ "$rc" -ne 0 ] && grep -q 'dbconfig' "$W/seam.$n.log" &&
    ok "stage seam fails on an ERROR 2002 in the install log" || bad "seam with ERROR 2002: rc=$rc $(tail -3 "$W/seam.$n.log")"
FAKE_INSTALL_OUT='dbconfig-common: roundcube configure: noninteractive fail.
' run_stage seam; rc=$?
[ "$rc" -ne 0 ] && grep -q 'noninteractive fail' "$W/seam.$n.log" &&
    ok "stage seam fails on a dbconfig-common noninteractive fail" || bad "seam with noninteractive fail: rc=$rc $(tail -3 "$W/seam.$n.log")"

# etapa 7: una línea E: de apt hace fallar la etapa incluso cuando apt-get sale con 0, y los montajes se van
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

# etapa 7: la pasada de módulos de la instalación en el chroot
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

# el propio auxiliar de montaje
c=$FZ_WORK/chroot-api
mkdir -p "$c/proc" "$c/sys" "$c/dev" "$c/run"
fz_chroot_api_mount "$c" > "$W/api.log" 2>&1 && ok "fz_chroot_api_mount mounts" || bad "fz_chroot_api_mount: $(cat "$W/api.log")"
grep -q " $c/dev/pts devpts [^ ]*newinstance" "$FZ_PROC_MOUNTS" && grep -q " $c/sys sysfs [^ ]*ro" "$FZ_PROC_MOUNTS" &&
    ok "a private devpts instance (newinstance) and a read-only /sys" || bad "mount options: $(left | tr '\n' ';')"
[ -d "$c/run/lock" ] && ok "/run/lock exists in the chroot's new /run (/var/lock points there)" || bad "no /run/lock"
fz_chroot_umount "$c"
[ -z "$(left)" ] && ok "fz_chroot_umount takes them all down" || bad "left: $(left | tr '\n' ';')"
summary
