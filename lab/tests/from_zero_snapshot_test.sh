#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# shellcheck disable=SC2015  # ok/bad always return 0
# Los chroots de las etapas 6 (repo) y 7 (punto de sustitución) de from-zero se resuelven contra el cierre de Debian que
# incluye la ISO: debootstrap y las fuentes apt del chroot leen snapshot.debian.org en el
# TLANIA_DEBIAN_SNAPSHOT de la rc (iso/lib/iso-build.sh, la fuente única de la marca), trixie y
# trixie-security exactamente como los escribe debian_sources para build-iso.sh, nunca el
# deb.debian.org en vivo. debootstrap es un falso que registra sus argumentos; sin red, sin root.
set -u
# shellcheck source=lab/tests/lib.sh
. "$(dirname "$0")/lib.sh"
# shellcheck source=lab/lib/from-zero-stages.sh
. "$LAB_TOP/lab/lib/from-zero-stages.sh"

W=$(mktemp -d)
trap 'rm -rf "$W"' EXIT
export FZ_WORK=$W/work FZ_DISTRO=$W/distro
mkdir -p "$FZ_WORK" "$FZ_DISTRO/iso/lib" "$W/bin"
# la biblioteca real: su marca y su debian_sources son lo que el chroot debe llevar
cp "$LAB_TOP/iso/lib/iso-build.sh" "$FZ_DISTRO/iso/lib/iso-build.sh"
stamp=$(sed -n 's/^TLANIA_DEBIAN_SNAPSHOT=//p' "$LAB_TOP/iso/lib/iso-build.sh")
# lo que deja debootstrap: un sources.list que nombra el espejo que se le dio
cat > "$W/bin/debootstrap" <<EOF
#!/bin/sh
printf '%s\n' "\$*" > "$W/debootstrap.args"
t=\$3
mkdir -p "\$t/etc/apt/sources.list.d"
printf 'deb %s trixie main\n' "\$4" > "\$t/etc/apt/sources.list"
EOF
chmod +x "$W/bin/debootstrap"
PATH=$W/bin:$PATH

chr=$FZ_WORK/chroot-x
fz_chroot_new "$chr" > "$W/new.log" 2>&1 && ok "fz_chroot_new builds a chroot" || bad "fz_chroot_new: $(tail -3 "$W/new.log")"
args=$(cat "$W/debootstrap.args" 2>/dev/null)
[ "$args" = "--variant=minbase trixie $chr https://snapshot.debian.org/archive/debian/$stamp" ] &&
    ok "debootstrap reads trixie from snapshot.debian.org at the rc stamp ($stamp)" ||
    bad "debootstrap mirror: '$args'"
want=$(. "$FZ_DISTRO/iso/lib/iso-build.sh" && debian_sources "$stamp")
[ "$(cat "$chr/etc/apt/sources.list.d/debian.sources" 2>/dev/null)" = "$want" ] &&
    ok "the chroot's apt sources are debian_sources of iso-build.sh at the rc stamp (as build-iso.sh)" ||
    bad "chroot debian.sources: $(tr '\n' '|' 2>/dev/null < "$chr/etc/apt/sources.list.d/debian.sources")"
srcs=$(cat "$chr/etc/apt/sources.list" "$chr"/etc/apt/sources.list.d/* 2>/dev/null)
printf '%s\n' "$srcs" | grep -qx "URIs: https://snapshot.debian.org/archive/debian-security/$stamp" &&
    printf '%s\n' "$srcs" | grep -qx 'Suites: trixie-security' &&
    ok "trixie-security comes from the snapshot security archive" || bad "no snapshot trixie-security source"
! printf '%s\n' "$srcs" | grep -q 'deb\.debian\.org\|security\.debian\.org' &&
    ok "no live deb.debian.org or security.debian.org source in the chroot" ||
    bad "live mirror in the chroot: $(printf '%s' "$srcs" | grep 'debian\.org' | grep -v snapshot | tr '\n' '|')"

# un pin roto detiene la etapa antes de debootstrap
sed -i 's/^TLANIA_DEBIAN_SNAPSHOT=.*/TLANIA_DEBIAN_SNAPSHOT=latest/' "$FZ_DISTRO/iso/lib/iso-build.sh"
rm -f "$W/debootstrap.args"
fz_chroot_new "$FZ_WORK/chroot-y" > "$W/bad.log" 2>&1 && bad "fz_chroot_new refuses a bad snapshot pin" ||
    { [ ! -e "$W/debootstrap.args" ] && grep -q TLANIA_DEBIAN_SNAPSHOT "$W/bad.log" &&
        ok "a bad snapshot pin fails before debootstrap, naming TLANIA_DEBIAN_SNAPSHOT" || bad "bad pin: $(cat "$W/bad.log")"; }
summary
