#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# shellcheck disable=SC2015  # ok/bad always return 0
# Las etapas 6 (repo) y 7 (seam) de lab/lib/from-zero-stages.sh se ejecutan de nuevo sobre el árbol de trabajo de un
# intento anterior (from-zero.sh --from-stage repo|seam tras un fallo): el árbol publicado, la
# base de datos de aptly y los chroots de ese intento se reemplazan, nunca se construye sobre ellos. Se encontró en el
# ensayo local de las etapas 6-8: publish.sh rechazó TLANIA_FIRST_RELEASE=true sobre el árbol antiguo y
# debootstrap falló ("tar failed") sobre el chroot antiguo. debootstrap, chroot, mount, umount y
# los scripts de repo/ son falsos aquí; sin red, sin root.
set -u
# shellcheck source=lab/tests/lib.sh
. "$(dirname "$0")/lib.sh"
# shellcheck source=lab/lib/from-zero-stages.sh
. "$LAB_TOP/lab/lib/from-zero-stages.sh"

W=$(mktemp -d)
trap 'rm -rf "$W"' EXIT
export FZ_WORK=$W/work FZ_SRC=$W/work/src FZ_RUN=$W/work/run FZ_DISTRO=$W/distro FZ_TAG=t1
mkdir -p "$FZ_SRC/tlania-x/ci-out" "$FZ_RUN" "$FZ_DISTRO/lab" "$FZ_DISTRO/repo" "$FZ_DISTRO/iso/lib" "$FZ_DISTRO/iso/preseed" "$W/bin"
# los chroots leen el pin del snapshot rc y debian_sources de la biblioteca real
cp "$LAB_TOP/iso/lib/iso-build.sh" "$FZ_DISTRO/iso/lib/iso-build.sh"
cp "$LAB_TOP/iso/preseed/debconf-product.cfg" "$FZ_DISTRO/iso/preseed/debconf-product.cfg"
printf 'tlania-x\tt1\t%s\n' "$(printf 'a%.0s' {1..40})" > "$FZ_DISTRO/lab/rc-commits.tsv"
echo tlania-x > "$FZ_DISTRO/repo/components.list"
# los falsos conservan los dos rechazos que tienen las herramientas reales sobre un árbol de trabajo usado
cat > "$FZ_DISTRO/repo/collect.sh" <<'EOF'
[ ! -e "$1" ] || [ -z "$(ls -A "$1")" ] || { echo "collect.sh: output directory is not empty" >&2; exit 1; }
mkdir -p "$1" && touch "$1/tlania-x_1_all.deb"
EOF
cat > "$FZ_DISTRO/repo/publish.sh" <<'EOF'
[ -z "$(ls -A "$TLANIA_PUBLISH_ROOT")" ] || { echo "publish.sh: TLANIA_FIRST_RELEASE=true but $TLANIA_PUBLISH_ROOT already holds a published tree" >&2; exit 1; }
[ ! -e "$TLANIA_APTLY_ROOT" ] || { echo "publish.sh: old aptly database" >&2; exit 1; }
mkdir -p "$TLANIA_PUBLISH_ROOT/debian/dists" "$TLANIA_APTLY_ROOT" && touch "$TLANIA_PUBLISH_ROOT/release-manifest.txt"
EOF
cat > "$W/bin/debootstrap" <<'EOF'
#!/bin/sh
t=$3
[ ! -e "$t" ] || [ -z "$(ls -A "$t")" ] || { echo "E: Tried to extract package, but tar failed. Exit..."; exit 1; }
mkdir -p "$t/etc/apt/sources.list.d" "$t/usr/sbin" "$t/proc" && touch "$t/etc/apt/sources.list"
EOF
# la instalación deja la pasada de módulos de un chroot: SQL de FZ_SEAM_QUEUED en cola para el primer arranque
cat > "$W/bin/chroot" <<'EOF'
#!/bin/sh
c=$1
case "$*" in
    *"apt-get install"*)
        mkdir -p "$c/var/lib/tlania/modules" "$c/usr/lib/systemd/system/mariadb.service.d"
        touch "$c/var/lib/tlania/modules/tlania-endpointconfig2.queued" "$c/var/lib/tlania/modules/tlania-pbx.queued" \
            "$c/usr/lib/systemd/system/tlania-module-sync.service"
        echo Wants=tlania-module-sync.service > "$c/usr/lib/systemd/system/mariadb.service.d/tlania-module-sync.conf" ;;
    *dpkg-query*) printf 'ii \ttlania\t0.1\n' ;;
    *"tlania-module-sync --check"*)
        printf 'pending: tlania-endpointconfig2 (queued SQL)\npending: tlania-pbx (queued SQL)\n'; exit 1 ;;
esac
exit 0
EOF
printf '#!/bin/sh\nexit 0\n' > "$W/bin/mount"
cp "$W/bin/mount" "$W/bin/umount"
chmod +x "$W/bin"/*
PATH=$W/bin:$PATH
fz_lab_key() { # la real crea una llave RSA con gpg; las etapas solo leen estos archivos
    export GNUPGHOME=$W/gnupg
    mkdir -p "$GNUPGHOME"
    printf 'B%.0s' {1..40} > "$GNUPGHOME/subkey.fpr"
    echo pass > "$GNUPGHOME/passphrase.txt"
    echo key > "$FZ_RUN/lab-keyring.pgp"
}

# como from-zero.sh ejecuta una etapa: errexit solo rige cuando el subshell no se prueba con && o ||
run_stage() { (set -e; "fz_stage_$1") > "$W/$1.$2.log" 2>&1; }
for stage in repo seam; do
    run_stage "$stage" 1; rc=$?
    [ "$rc" -eq 0 ] && ok "stage $stage: first attempt" || bad "stage $stage: first attempt: $(tail -3 "$W/$stage.1.log")"
done
touch "$FZ_WORK/publish/stale-from-attempt-1" "$FZ_WORK/chroot-seam/stale-from-attempt-1"
for stage in repo seam; do
    run_stage "$stage" 2; rc=$?
    [ "$rc" -eq 0 ] && ok "stage $stage: runs again on the work tree of an earlier attempt" ||
        bad "stage $stage: second attempt: $(tail -3 "$W/$stage.2.log")"
done
[ ! -e "$FZ_WORK/publish/stale-from-attempt-1" ] && [ ! -e "$FZ_WORK/chroot-seam/stale-from-attempt-1" ] &&
    ok "the second attempt starts from a new published tree and a new chroot" ||
    bad "files of the earlier attempt survived"

# el reinicio nunca deja el árbol de trabajo
mkdir -p "$W/outside"
out=$(fz_fresh_dir "$W/outside" 2>&1); rc=$?
[ "$rc" -ne 0 ] && [ -d "$W/outside" ] && [[ $out == *refusing* ]] && ok "fz_fresh_dir refuses a path outside FZ_WORK" ||
    bad "fz_fresh_dir outside FZ_WORK: $out"
out=$(fz_fresh_dir "$FZ_WORK" 2>&1); rc=$?
[ "$rc" -ne 0 ] && [ -d "$FZ_WORK/src" ] && [[ $out == *refusing* ]] && ok "fz_fresh_dir refuses FZ_WORK itself" ||
    bad "fz_fresh_dir FZ_WORK: $out"
summary
