#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# shellcheck disable=SC2015  # ok/bad always return 0
# qemu_preseed_test.sh: el preseed solo de prueba del destino QEMU de test-netinstall.sh,
# construido a partir de lab/preseed/trixie-minimal.cfg por netinstall/tests/lib/qemu-preseed.sh, sin
# iniciar un invitado.
#
#   bash netinstall/tests/qemu_preseed_test.sh
#
# 1. Con una marca de snapshot, toda descarga de Debian del instalador va a snapshot.debian.org en
#    esa marca: el espejo (trixie, trixie-updates) y el archivo de seguridad (apt-setup local0,
#    porque 91security no tiene ajuste de ruta); no queda ningún deb.debian.org ni security.debian.org.
# 2. test-netinstall.sh usa por omisión el pin de la rc TLANIA_DEBIAN_SNAPSHOT de iso/lib/iso-build.sh y
#    registra la marca en base.method, de modo que una base hecha con otra marca o con el espejo en vivo no
#    se reutiliza.
# 3. "live" conserva el espejo deb.debian.org del preseed de laboratorio y no agrega ninguna anulación de seguridad.
# 4. Ambos: se reemplaza el marcador de contraseña de root, el late command descarga la llave de root y
#    lab-late.sh desde el servidor dado, exactamente un late_command; una marca que no es una
#    marca de tiempo de snapshot.debian.org se rechaza (exit 2, nada impreso en stdout).
set -u
here=$(dirname "$(readlink -f "$0")")
distro=$(dirname "$(dirname "$here")")
lib=$distro/netinstall/tests/lib/qemu-preseed.sh
cfg=$distro/lab/preseed/trixie-minimal.cfg
pass=0 fail=0
ok() { pass=$((pass + 1)); echo "PASS: $*"; }
bad() { fail=$((fail + 1)); echo "FAIL: $*"; }
t=$(mktemp -d)
trap 'rm -rf "$t"' EXIT
pin=$(sed -n 's/^TLANIA_DEBIAN_SNAPSHOT=//p' "$distro/iso/lib/iso-build.sh")
[ -n "$pin" ] && ok "rc pin read: $pin" || bad "no TLANIA_DEBIAN_SNAPSHOT in iso/lib/iso-build.sh"
gen() { # STAMP: preseed en $t/p.cfg, rc en $t/rc
    bash -c '. "$1"; netinst_preseed "$2" "$3" "$4" < "$5"' _ "$lib" 'HASH$6$x' http://10.0.2.2:18174 "$1" "$cfg" \
        > "$t/p.cfg" 2> "$t/err"; echo $? > "$t/rc"
}
[ -r "$lib" ] && ok "netinstall/tests/lib/qemu-preseed.sh present" || bad "netinstall/tests/lib/qemu-preseed.sh missing"

# 1. snapshot
gen "$pin"
[ "$(cat "$t/rc")" = 0 ] && ok "snapshot $pin: exit 0" || bad "snapshot $pin: exit $(cat "$t/rc"): $(head -c 300 "$t/err")"
grep -qx 'd-i mirror/http/hostname string snapshot.debian.org' "$t/p.cfg" && ok "mirror host snapshot.debian.org" \
    || bad "mirror host: $(grep 'mirror/http/hostname' "$t/p.cfg")"
grep -qx "d-i mirror/http/directory string /archive/debian/$pin" "$t/p.cfg" && ok "mirror directory /archive/debian/$pin" \
    || bad "mirror directory: $(grep 'mirror/http/directory' "$t/p.cfg")"
# 91security de apt-setup siempre escribe http://HOST/debian-security (sin ajuste de ruta, apt-setup
# 0.198): con un snapshot se deja fuera de services-select y el archivo de seguridad del snapshot
# entra como local0 (60local lo escribe tal cual; el llavero de archivo de Debian lo firma)
grep -qx 'd-i apt-setup/services-select multiselect updates' "$t/p.cfg" && ok "services-select: updates only (91security off)" \
    || bad "services-select: $(grep 'services-select' "$t/p.cfg" || echo default)"
grep -qx "d-i apt-setup/local0/repository string http://snapshot.debian.org/archive/debian-security/$pin trixie-security main non-free-firmware" "$t/p.cfg" \
    && ok "security archive as local0 at /archive/debian-security/$pin" || bad "no apt-setup/local0 security archive at $pin"
grep -q 'apt-setup/security_' "$t/p.cfg" && bad "apt-setup/security_* used (91security ignores a path)" || ok "no apt-setup/security_* override"
grep -nE 'deb\.debian\.org|security\.debian\.org' "$t/p.cfg" > "$t/live" && bad "live hosts left: $(xargs < "$t/live")" \
    || ok "no deb.debian.org / security.debian.org left"
[ "$(grep -c 'mirror/http/hostname' "$t/p.cfg")" = 1 ] && ok "one mirror/http/hostname line" || bad "mirror/http/hostname lines: $(grep -c 'mirror/http/hostname' "$t/p.cfg")"
cp "$t/p.cfg" "$t/snap.cfg"

# 2. test-netinstall.sh usa la biblioteca, el pin y registra la marca; las fuentes de Debian del invitado
#    se verifican contra la marca después de que arranca la base
tn=$distro/netinstall/tests/test-netinstall.sh
grep -qE '^ *netinst_preseed "\$hash" "\$src" "\$snapshot"' "$tn" && ok "test-netinstall.sh builds the preseed with netinst_preseed" || bad "test-netinstall.sh does not call netinst_preseed"
grep -qE "snapshot=.*TLANIA_DEBIAN_SNAPSHOT=.*iso-?lib|TLANIA_DEBIAN_SNAPSHOT=//p' \"\\\$isolib\"" "$tn" && ok "test-netinstall.sh defaults to TLANIA_DEBIAN_SNAPSHOT" || bad "test-netinstall.sh does not use TLANIA_DEBIAN_SNAPSHOT"
grep -qE '^BASE_METHOD=.*snapshot=\$snapshot' "$tn" && ok "the stamp goes into base.method" || bad "base.method does not record the snapshot"

# 3. live
gen live
[ "$(cat "$t/rc")" = 0 ] && ok "live: exit 0" || bad "live: exit $(cat "$t/rc")"
grep -qx 'd-i mirror/http/hostname string deb.debian.org' "$t/p.cfg" && grep -qx 'd-i mirror/http/directory string /debian' "$t/p.cfg" \
    && ok "live: deb.debian.org /debian kept" || bad "live: mirror changed"
grep -qE 'apt-setup/(security_|services-select|local0)' "$t/p.cfg" && bad "live: apt-setup override added" || ok "live: no apt-setup override"

# 4. común
for f in "$t/snap.cfg" "$t/p.cfg"; do
    n=${f##*/}
    grep -q '@ROOT_PASSWORD_HASH@' "$f" && bad "$n: placeholder left" || ok "$n: root password placeholder replaced"
    grep -qF 'd-i passwd/root-password-crypted password HASH$6$x' "$f" && ok "$n: root hash in place" || bad "$n: root hash missing"
    [ "$(grep -c '^d-i preseed/late_command' "$f")" = 1 ] && ok "$n: one late_command" || bad "$n: late_command count $(grep -c '^d-i preseed/late_command' "$f")"
    grep -q 'wget -q -O /target/root/.ssh/authorized_keys http://10.0.2.2:18174/authorized_keys' "$f" \
        && grep -q 'wget -q -O /target/root/lab-late.sh http://10.0.2.2:18174/lab-late.sh' "$f" \
        && ok "$n: late command fetches the key and lab-late.sh from the server" || bad "$n: late command sources"
    grep -q '/lab-authorized_keys' "$f" && bad "$n: the initrd late command is left" || ok "$n: the initrd late command is replaced"
done
for s in 2026-11-23 20261323T000000Z latest ''; do
    gen "$s"
    [ "$(cat "$t/rc")" = 2 ] && [ ! -s "$t/p.cfg" ] && ok "stamp '$s' refused (exit 2, no output)" || bad "stamp '$s': exit $(cat "$t/rc")"
done
grep -q 'Debian sources of the base at snapshot' "$tn" && ok "test-netinstall.sh checks the guest's Debian sources" || bad "no check of the guest's Debian sources"
echo "tests: pass=$pass fail=$fail"
[ "$fail" = 0 ]
