#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# shellcheck disable=SC2015,SC2016  # ok/bad siempre devuelven 0; $ literal en los fixtures de preseed y postfix
# preseed_test.sh [PRESEED]: el preseed de la ISO y su hook del medio de respuestas.
#   bash iso/tests/preseed_test.sh            # verifica iso/preseed/preseed.cfg
# 1. check_preseed sobre el archivo real pasa; sobre un archivo vacío, una copia con una clave prohibida y una
#    copia sin una clave requerida falla (se prueba el propio verificador);
# 2. debconf-set-selections --checkonly acepta el preseed, stage2.cfg y debconf-product.cfg;
#    debconf-product.cfg responde las preguntas de paquetes de REQUIRED_PRODUCT;
# 3. early.sh en una raíz temporal con blkid/mount/debconf-set-selections simulados: sin volumen TLANIAANS
#    -> no se carga nada; TLANIAANS sin tlania-answers.cfg -> asistida (no se carga
#    nada, firstboot.answers no se conserva); con él -> se cargan las respuestas, firstboot.answers y
#    late.sh se conservan con 0600; 08hw-detect se elimina y el generador de apt-setup se instala siempre;
# 4. pasos de late/in-target.sh en una raíz temporal (TLANIA_IN_TARGET_STEPS): /etc/hosts resuelve el
#    nombre de host con un dominio (<host>.localdomain cuando no tiene) que postfix y
#    /etc/mailname siguen, y las fuentes deb822 de Debian trixie/trixie-updates/trixie-security
#    se escriben después de cada ejecución de apt de la instalación.
# Necesita bash, debconf-set-selections (debconf), sh. Sin root, sin red.
set -u
d=$(cd "$(dirname "$0")/../.." && pwd)
P=${1:-$d/iso/preseed/preseed.cfg}
pass=0 failed=0
ok()  { pass=$((pass + 1)); echo "ok   - $*"; }
bad() { failed=$((failed + 1)); echo "FAIL - $*"; }

REQUIRED='
d-i debian-installer/locale string es_MX.UTF-8
d-i debian-installer/locale seen false
d-i localechooser/supported-locales multiselect en_US.UTF-8
d-i keyboard-configuration/xkb-keymap select latam
d-i keyboard-configuration/xkb-keymap seen false
d-i time/zone string America/Mexico_City
d-i time/zone seen false
d-i clock-setup/utc boolean true
d-i clock-setup/utc seen false
d-i partman-auto/method string lvm
d-i partman-auto-lvm/guided_size string max
d-i partman-auto/choose_recipe select atomic
tasksel tasksel/first multiselect standard, ssh-server
d-i pkgsel/include string tlania tlania-dahdi tlaniapbx-module-ttsprompts tlania-piper tlania-piper-voices-es-mx
d-i pkgsel/upgrade select safe-upgrade
popularity-contest popularity-contest/participate boolean false
d-i apt-setup/use_mirror boolean false
d-i apt-setup/no_mirror boolean true
d-i apt-setup/local0/repository string file:/var/lib/tlania/pool/tlania tlania-13-testing main
d-i apt-setup/local0/key string file:///cdrom/tlania/tlania-archive-keyring.pgp
d-i apt-setup/local1/repository string file:/var/lib/tlania/pool/debian trixie-tlania-iso main
d-i apt-setup/local1/key string file:///cdrom/tlania/tlania-archive-keyring.pgp
d-i passwd/user-default-groups string audio cdrom dip floppy video plugdev users netdev sudo
d-i preseed/include string debconf-product.cfg
postfix postfix/mailname string ==default==
d-i preseed/early_command string sh /tlania-di/early.sh boot
d-i preseed/late_command string sh /tlania-di/late-di.sh'
# respuestas de paquetes que la instalación sin conexión necesita en /target, donde los servicios no pueden
# arrancar: debconf-product.cfg, compartido con el netinstall
REQUIRED_PRODUCT='
postfix postfix/main_mailer_type select Internet Site
roundcube-core roundcube/dbconfig-install boolean false
cyrus-common cyrus-common/removespools boolean false'
# se preguntan en la ruta asistida, por lo que nunca se responden aquí
FORBIDDEN='netcfg/get_hostname passwd/root-password passwd/root-password-again
passwd/root-password-crypted passwd/user-password passwd/user-password-again
passwd/user-password-crypted partman-auto/disk partman/confirm partman/confirm_nooverwrite
partman-lvm/confirm partman-lvm/confirm_nooverwrite partman/choose_partition'

# check_preseed FILE: 0 cuando cada línea REQUIRED está presente (normalizando espacios) y no
# aparece ninguna clave FORBIDDEN ni ninguna clave passwd/*password*; en otro caso imprime el motivo.
check_preseed() {
    local f=$1 norm line k rc=0
    norm=$(sed -e 's/#.*//' -e 's/[[:space:]]\{1,\}/ /g' -e 's/^ //' -e 's/ $//' "$f" | grep -v '^$')
    while IFS= read -r line; do
        [ -n "$line" ] || continue
        grep -qxF "$line" <<< "$norm" || { echo "  missing: $line"; rc=1; }
    done <<< "$REQUIRED"
    for k in $FORBIDDEN; do
        if awk -v k="$k" '$2 == k' <<< "$norm" | grep -q .; then echo "  forbidden key: $k"; rc=1; fi
    done
    if awk '$2 ~ /^passwd\/.*password/' <<< "$norm" | grep -q .; then echo "  a passwd/*password* key is set"; rc=1; fi
    # una sola respuesta pkgsel/upgrade (un "none" posterior desharía safe-upgrade)
    if [ "$(awk '$2 == "pkgsel/upgrade"' <<< "$norm" | wc -l)" != 1 ]; then echo "  pkgsel/upgrade answered more than once"; rc=1; fi
    [ -n "$norm" ] || { echo "  empty preseed"; rc=1; }
    return $rc
}

W=$(mktemp -d)
trap 'rm -rf "$W"' EXIT

# --- 1. el verificador, luego el archivo real
: > "$W/empty.cfg"
if check_preseed "$W/empty.cfg" >/dev/null; then bad "check_preseed fails on an empty file"; else ok "check_preseed fails on an empty file"; fi
{ cat "$P"; echo 'd-i passwd/root-password-crypted password $6$x$y'; } > "$W/forbidden.cfg"
if check_preseed "$W/forbidden.cfg" >/dev/null; then bad "check_preseed fails with passwd/root-password-crypted"; else ok "check_preseed fails with passwd/root-password-crypted"; fi
{ cat "$P"; echo 'd-i partman-auto/disk string /dev/sda'; } > "$W/disk.cfg"
if check_preseed "$W/disk.cfg" >/dev/null; then bad "check_preseed fails with partman-auto/disk"; else ok "check_preseed fails with partman-auto/disk"; fi
grep -v 'pkgsel/include' "$P" > "$W/noinclude.cfg"
if check_preseed "$W/noinclude.cfg" >/dev/null; then bad "check_preseed fails without pkgsel/include"; else ok "check_preseed fails without pkgsel/include"; fi
# el sistema base de la netinst se actualiza a las versiones del pool (krb5 +deb13u1 se quedó
# instalado con "none" mientras el pool llevaba +deb13u2)
sed 's#^d-i pkgsel/upgrade select .*#d-i pkgsel/upgrade select none#' "$P" > "$W/noupgrade.cfg"
if check_preseed "$W/noupgrade.cfg" >/dev/null; then bad "check_preseed fails with pkgsel/upgrade none"; else ok "check_preseed fails with pkgsel/upgrade none"; fi
{ cat "$P"; echo 'd-i pkgsel/upgrade select none'; } > "$W/twoupgrade.cfg"
if check_preseed "$W/twoupgrade.cfg" >/dev/null; then bad "check_preseed fails with a second pkgsel/upgrade answer"; else ok "check_preseed fails with a second pkgsel/upgrade answer"; fi
if out=$(check_preseed "$P"); then ok "$(basename "$P"): required keys present, forbidden keys absent"
else bad "$(basename "$P"): required/forbidden keys"; echo "$out"; fi

# Lo que la instalación agrega al producto: iso/packages/dahdi.list (DAHDI en el medio, alpha.3+dahdi) y
# iso/packages/voice.list (mensajes de voz sintetizada con Piper, sin red). El preseed pide a pkgsel
# exactamente el producto más esas listas, en ese orden, y el cierre de la compilación las resuelve.
want=tlania
for n in dahdi voice; do
    dl=$d/iso/packages/$n.list
    if [ -f "$dl" ] && [ -f "$dl.license" ]; then ok "iso/packages/$n.list exists with its license sidecar"; else bad "iso/packages/$n.list (and .license) missing"; fi
    want="$want $(sed -e 's/#.*//' "$dl" 2>/dev/null | tr -s ' \n' ' ' | sed -e 's/^ //' -e 's/ $//')"
    if grep -q "packages/$n.list" "$d/iso/build-iso.sh"; then ok "build-iso.sh resolves iso/packages/$n.list in the closure"; else bad "build-iso.sh does not read $n.list"; fi
done
want=${want% }
got=$(sed -n 's/^d-i pkgsel\/include string //p' "$P")
if [ "$got" = "$want" ]; then ok "pkgsel/include is the product plus dahdi.list and voice.list ($got)"; else bad "pkgsel/include '$got' differs from '$want'"; fi
# el módulo de voz se instala con su motor y sus voces: una instalación sin red no puede traerlos después
for n in tlaniapbx-module-ttsprompts tlania-piper tlania-piper-voices-es-mx; do
    if [[ " $got " == *" $n "* ]]; then ok "pkgsel/include installs $n"; else bad "pkgsel/include does not install $n"; fi
done

# --- 2. sintaxis de debconf
for f in "$P" "$d/iso/preseed/stage2.cfg" "$d/iso/preseed/debconf-product.cfg"; do
    if out=$(DEBCONF_SYSTEMRC=/etc/debconf.conf debconf-set-selections --checkonly "$f" 2>&1) && [ -z "$out" ]; then ok "debconf-set-selections --checkonly $(basename "$f")"
    else bad "debconf-set-selections --checkonly $(basename "$f")"; echo "$out"; fi
done
if DEBCONF_SYSTEMRC=/etc/debconf.conf debconf-set-selections --checkonly <<< 'd-i foo' >/dev/null 2>&1; then bad "--checkonly rejects a malformed line"; else ok "--checkonly rejects a malformed line"; fi
# las respuestas de paquetes, cada una presente una vez en debconf-product.cfg
dp=$(sed -e 's/#.*//' -e 's/[[:space:]]\{1,\}/ /g' -e 's/^ //' -e 's/ $//' "$d/iso/preseed/debconf-product.cfg" | grep -v '^$')
while IFS= read -r line; do
    [ -n "$line" ] || continue
    if [ "$(grep -cxF "$line" <<< "$dp")" = 1 ]; then ok "debconf-product.cfg: $line"; else bad "debconf-product.cfg: $line"; fi
done <<< "$REQUIRED_PRODUCT"
# el preseed incluye el único debconf-product.cfg (el netinstall aplica el mismo archivo)
if grep -qE '^d-i preseed/include string debconf-product.cfg$' "$P"; then ok "preseed includes debconf-product.cfg"; else bad "preseed includes debconf-product.cfg"; fi

# --- 3. early.sh en una raíz temporal
stubs=$W/bin
mkdir -p "$stubs"
cat > "$stubs/blkid" <<'EOF'
#!/bin/sh
# blkid -o value -s LABEL DEV: the label is the file's first line
head -n 1 "$5"
EOF
cat > "$stubs/mount" <<'EOF'
#!/bin/sh
# mount -t TYPE -o ro DEV DIR: copy the fixture's files (DEV.d/) into DIR
[ -d "$5.d" ] || exit 32
cp -r "$5.d/." "$6/"
EOF
cat > "$stubs/umount" <<'EOF'
#!/bin/sh
exit 0
EOF
cat > "$stubs/debconf-set-selections" <<'EOF'
#!/bin/sh
cat "$1" >> "$TLANIA_DI_ROOT/loaded.txt"
EOF
printf '#!/bin/sh\nexit 0\n' > "$stubs/logger"
printf '#!/bin/sh\nexit 0\n' > "$stubs/modprobe"
chmod 755 "$stubs"/*

mkroot() { # mkroot NAME: una raíz falsa de d-i con los archivos que early.sh toca
    local r=$W/$1
    mkdir -p "$r/tlania-di" "$r/usr/lib/finish-install.d" "$r/dev" "$r/var/run" "$r/media"
    cp "$d/iso/preseed/55tlania-pool" "$r/tlania-di/"
    cp "$d/iso/preseed/94tlania-quiesce" "$r/tlania-di/" 2>/dev/null
    : > "$r/usr/lib/finish-install.d/08hw-detect"
    echo "$r"
}
run_early() { PATH=$stubs:$PATH TLANIA_DI_ROOT=$1 sh "$d/iso/preseed/early.sh" "$2"; }
common() { # common ROOT CASE
    [ ! -e "$1/usr/lib/finish-install.d/08hw-detect" ] && ok "$2: 08hw-detect removed (#1110957)" || bad "$2: 08hw-detect removed"
    [ -x "$1/usr/lib/apt-setup/generators/55tlania-pool" ] && ok "$2: apt-setup generator installed" || bad "$2: apt-setup generator installed"
    [ -x "$1/usr/lib/finish-install.d/94tlania-quiesce" ] && ok "$2: finish-install quiesce step installed (D8)" || bad "$2: finish-install quiesce step installed (D8)"
}

r=$(mkroot none)
run_early "$r" boot; rc=$?
common "$r" "no answers volume"
[ $rc -eq 0 ] && [ ! -e "$r/loaded.txt" ] && [ ! -e "$r/var/lib/tlania-answers" ] &&
    ok "no answers volume: exit 0, nothing loaded" || bad "no answers volume: exit 0, nothing loaded (rc=$rc)"

r=$(mkroot nocfg)
echo TLANIAANS > "$r/dev/sr1"; mkdir -p "$r/dev/sr1.d" "$r/sys/block/sr1/device"
echo 'TLANIA_ADMIN_PASSWORD=x' > "$r/dev/sr1.d/firstboot.answers"
run_early "$r" cdrom; rc=$?
common "$r" "TLANIAANS without tlania-answers.cfg"
[ $rc -eq 0 ] && [ ! -e "$r/loaded.txt" ] && [ ! -e "$r/var/lib/tlania-answers/firstboot.answers" ] &&
    ok "TLANIAANS without tlania-answers.cfg: attended (nothing loaded, nothing kept)" ||
    bad "TLANIAANS without tlania-answers.cfg: attended (rc=$rc)"
[ "$(cat "$r/sys/block/sr1/device/delete" 2>/dev/null)" = 1 ] &&
    ok "an answers disc in an optical drive is detached after reading (apt-cdrom would fail on it)" ||
    bad "an answers disc in an optical drive is detached after reading"

r=$(mkroot other)
echo OTHERLABEL > "$r/dev/sr1"; mkdir -p "$r/dev/sr1.d"
echo 'd-i netcfg/enable boolean false' > "$r/dev/sr1.d/tlania-answers.cfg"
run_early "$r" boot
[ ! -e "$r/loaded.txt" ] && ok "a volume with another label is ignored" || bad "a volume with another label is ignored"

r=$(mkroot full)
echo TLANIAANS > "$r/dev/vdb"; mkdir -p "$r/dev/vdb.d"
echo 'd-i netcfg/enable boolean false' > "$r/dev/vdb.d/tlania-answers.cfg"
echo 'TLANIA_ADMIN_PASSWORD=x' > "$r/dev/vdb.d/firstboot.answers"
echo 'echo late' > "$r/dev/vdb.d/late.sh"
run_early "$r" boot; rc=$?
common "$r" "TLANIAANS with tlania-answers.cfg"
grep -q 'netcfg/enable' "$r/loaded.txt" 2>/dev/null && ok "answers loaded with debconf-set-selections" || bad "answers loaded with debconf-set-selections"
for f in firstboot.answers late.sh; do
    m=$(stat -c %a "$r/var/lib/tlania-answers/$f" 2>/dev/null)
    [ "$m" = 600 ] && ok "$f kept for late-di.sh, mode 600" || bad "$f kept for late-di.sh, mode 600 (got '$m')"
done
run_early "$r" cdrom
[ "$(grep -c 'netcfg/enable' "$r/loaded.txt")" = 1 ] && ok "second stage does not load the answers again" || bad "second stage does not load the answers again"

# --- 4. pasos de late/in-target.sh en una raíz temporal
IT=$d/iso/late/in-target.sh
itroot() { # itroot NAME HOSTNAME HOSTS-CONTENT
    local r=$W/it-$1
    mkdir -p "$r/etc/apt/sources.list.d" "$r/root" "$r/usr/share/keyrings"
    echo "$2" > "$r/etc/hostname"; printf '%b' "$3" > "$r/etc/hosts"
    : > "$r/usr/share/keyrings/debian-archive-keyring.pgp"
    echo "$r"
}
run_it() { TLANIA_DI_ROOT=$1 TLANIA_IN_TARGET_STEPS=$2 sh "$IT"; }
resolves() { awk -v h="$2" '$1 == "127.0.1.1" { for (i = 2; i <= NF; i++) if ($i == h) f = 1 } END { exit !f }' "$1/etc/hosts"; }

r=$(itroot nonic debian '127.0.0.1\tlocalhost\n127.0.1.1\tdebian\n\n::1     localhost ip6-localhost\n')
run_it "$r" hostname; rc=$?
[ $rc = 0 ] && [ "$(cat "$r/etc/hostname")" = tlania ] && resolves "$r" tlania && ! grep -qw debian "$r/etc/hosts" &&
    ok "no NIC, default name: host name tlania and 127.0.1.1 resolves it (FX-26)" ||
    bad "no NIC, default name: host name tlania and 127.0.1.1 resolves it (rc=$rc: $(tr '\n' '|' < "$r/etc/hosts"))"
grep -q '^127.0.0.1.localhost$' "$r/etc/hosts" && grep -q '^::1 ' "$r/etc/hosts" &&
    ok "the other /etc/hosts lines are kept" || bad "the other /etc/hosts lines are kept"
r=$(itroot domain debian '127.0.0.1\tlocalhost\n127.0.1.1\tdebian.example.org\tdebian\n')
run_it "$r" hostname
grep -qP '^127\.0\.1\.1\ttlania\.example\.org\ttlania$' "$r/etc/hosts" &&
    ok "a domain given to d-i is kept: tlania.example.org tlania" || bad "a domain given to d-i is kept ($(grep 127.0.1.1 "$r/etc/hosts"))"
r=$(itroot typed tlania '127.0.0.1\tlocalhost\n127.0.1.1\tdebian\n')
run_it "$r" hostname
resolves "$r" tlania && [ "$(grep -c '^127\.0\.1\.1' "$r/etc/hosts")" = 1 ] &&
    ok "a typed name not in /etc/hosts replaces the 127.0.1.1 line" || bad "a typed name not in /etc/hosts replaces the 127.0.1.1 line"
r=$(itroot noline pbx '127.0.0.1\tlocalhost\n')
run_it "$r" hostname
resolves "$r" pbx && ok "without a 127.0.1.1 line one is added" || bad "without a 127.0.1.1 line one is added"
r=$(itroot netcfg pbx '127.0.0.1\tlocalhost\n127.0.1.1\tpbx.lan\tpbx\n')
cp "$r/etc/hosts" "$W/hosts.netcfg"; run_it "$r" hostname
cmp -s "$r/etc/hosts" "$W/hosts.netcfg" && [ "$(cat "$r/etc/hostname")" = pbx ] &&
    ok "a name netcfg already wrote to /etc/hosts: nothing changes" || bad "a name netcfg already wrote to /etc/hosts: nothing changes"
# sin red el nombre de host no tiene dominio y el postinst de postfix escribió
# myhostname = <host>.UNKNOWN; el host recibe <host>.localdomain y postfix lo sigue
mkcf() { # mkcf ROOT MYHOSTNAME
    mkdir -p "$1/etc/postfix"
    printf 'smtpd_banner = $myhostname ESMTP\nmyhostname = %s\nalias_maps = hash:/etc/aliases\nmyorigin = $myhostname\nmydestination = $myhostname, %s, localhost.localdomain, , localhost\n' "$2" "$2" > "$1/etc/postfix/main.cf"
}
r=$(itroot offline debian '127.0.0.1\tlocalhost\n127.0.1.1\tdebian\n'); mkcf "$r" debian.UNKNOWN
run_it "$r" hostname; rc=$?
[ $rc = 0 ] && grep -qP '^127\.0\.1\.1\ttlania\.localdomain\ttlania$' "$r/etc/hosts" && [ "$(grep -c '^127\.0\.1\.1' "$r/etc/hosts")" = 1 ] &&
    ok "no domain: 127.0.1.1 tlania.localdomain tlania, so hostname --fqdn has a domain (FX-08)" ||
    bad "no domain: 127.0.1.1 tlania.localdomain tlania (rc=$rc: $(grep 127.0.1.1 "$r/etc/hosts"))"
cf=$r/etc/postfix/main.cf
grep -qx 'myhostname = tlania.localdomain' "$cf" && grep -qx 'mydestination = $myhostname, tlania.localdomain, localhost.localdomain, , localhost' "$cf" &&
    ! grep -q UNKNOWN "$cf" && grep -qx 'alias_maps = hash:/etc/aliases' "$cf" && grep -qx 'myorigin = $myhostname' "$cf" &&
    ok "postfix myhostname and mydestination: tlania.localdomain, no .UNKNOWN, other lines kept (FX-08)" ||
    bad "postfix myhostname tlania.localdomain ($(grep -E '^my(hostname|destination)' "$cf" | tr '\n' '|'))"
[ "$(cat "$r/etc/mailname" 2>/dev/null)" = tlania.localdomain ] &&
    ok "/etc/mailname is tlania.localdomain, as myhostname (FX-08)" || bad "/etc/mailname is tlania.localdomain (got '$(cat "$r/etc/mailname" 2>/dev/null)')"
r=$(itroot bare pbx '127.0.0.1\tlocalhost\n127.0.1.1\tpbx\n'); mkcf "$r" pbx; echo pbx > "$r/etc/mailname"
run_it "$r" hostname
grep -qP '^127\.0\.1\.1\tpbx\.localdomain\tpbx$' "$r/etc/hosts" && grep -qx 'myhostname = pbx.localdomain' "$r/etc/postfix/main.cf" &&
    [ "$(cat "$r/etc/mailname")" = pbx.localdomain ] &&
    ok "a bare myhostname and /etc/mailname without a domain get pbx.localdomain" || bad "a bare myhostname gets pbx.localdomain ($(grep -E '^myhostname' "$r/etc/postfix/main.cf"))"
r=$(itroot realdom pbx '127.0.0.1\tlocalhost\n127.0.1.1\tpbx.example.org\tpbx\n'); mkcf "$r" pbx.example.org
echo pbx.example.org > "$r/etc/mailname"; cp -r "$r/etc" "$W/etc.realdom"; run_it "$r" hostname
diff -r "$W/etc.realdom" "$r/etc" >/dev/null &&
    ok "a real domain: /etc/hosts, main.cf and /etc/mailname unchanged" || bad "a real domain: unchanged ($(diff -r "$W/etc.realdom" "$r/etc" | tr '\n' '|'))"
r=$(itroot nopostfix tlania '127.0.0.1\tlocalhost\n127.0.1.1\ttlania\n'); run_it "$r" hostname; rc=$?
[ $rc = 0 ] && [ ! -e "$r/etc/postfix" ] && [ ! -e "$r/etc/mailname" ] && grep -qP '^127\.0\.1\.1\ttlania\.localdomain\ttlania$' "$r/etc/hosts" &&
    ok "without postfix only /etc/hosts changes" || bad "without postfix only /etc/hosts changes (rc=$rc)"

r=$(itroot src tlania '127.0.1.1\ttlania\n')
run_it "$r" sources; rc=$?
S=$r/etc/apt/sources.list.d/debian.sources
norm=$(grep -v '^#' "$S" 2>/dev/null)
want='Types: deb
URIs: http://deb.debian.org/debian
Suites: trixie trixie-updates
Components: main non-free-firmware
Signed-By: /usr/share/keyrings/debian-archive-keyring.pgp

Types: deb
URIs: http://security.debian.org/debian-security
Suites: trixie-security
Components: main non-free-firmware
Signed-By: /usr/share/keyrings/debian-archive-keyring.pgp'
[ $rc = 0 ] && [ "$norm" = "$want" ] && [ "$(stat -c %a "$S")" = 644 ] &&
    ok "Debian deb822 sources: trixie, trixie-updates, trixie-security, Signed-By the Debian archive keyring (FX-25)" ||
    bad "Debian deb822 sources (rc=$rc): $(tr '\n' '|' <<< "$norm")"
if command -v apt-get >/dev/null 2>&1; then
    mkdir -p "$r/var/lib/apt/lists/partial" "$r/var/cache/apt/archives/partial" "$r/etc/apt/apt.conf.d" "$r/etc/apt/preferences.d"
    : > "$r/etc/apt/sources.list"
    out=$(apt-get -o Dir="$r" -o Dir::State::status=/dev/null -o Debug::NoLocking=1 indextargets --no-release-info 2>&1 |
        sed -n 's/^Description: \(http[^ ]*\) \([a-z-]*\)\/main .* Packages$/\1 \2/p' | sort -u | tr '\n' '|')
    [ "$out" = 'http://deb.debian.org/debian trixie|http://deb.debian.org/debian trixie-updates|http://security.debian.org/debian-security trixie-security|' ] &&
        ok "apt reads the three suites from the deb822 file" || bad "apt reads the three suites from the deb822 file (got '$out')"
fi
# pool_current actualiza contra los pools y luego falla cuando una simulación de apt aún encuentra
# un paquete por actualizar (apt-get simulado: las llamadas van a apt.calls, "-s dist-upgrade" imprime SIM)
mkdir -p "$W/aptstub"
cat > "$W/aptstub/apt-get" <<'EOF'
#!/bin/sh
echo "$*" >> "$TLANIA_DI_ROOT/apt.calls"
case " $* " in
    *" -s dist-upgrade "*) cat "$TLANIA_DI_ROOT/sim" 2>/dev/null ;;
    *" upgrade "*) [ ! -e "$TLANIA_DI_ROOT/upgrade-fails" ] || exit 100 ;;
esac
exit 0
EOF
chmod 755 "$W/aptstub/apt-get"
run_pc() { PATH=$W/aptstub:$PATH TLANIA_DI_ROOT=$1 TLANIA_IN_TARGET_STEPS=pool_current sh "$IT" 2>/dev/null; }
r=$(itroot pc tlania '127.0.1.1\ttlania\n'); : > "$r/sim"
run_pc "$r"; rc=$?
[ $rc = 0 ] && grep -q -- '--no-install-recommends .*upgrade --with-new-pkgs' "$r/apt.calls" &&
    grep -q 'every installed package is at the pool version' "$r/root/tlania-install.log" &&
    ok "pool_current: upgrade --with-new-pkgs, then nothing older than the pool (FX-90)" ||
    bad "pool_current: nothing older than the pool (rc=$rc: $(tr '\n' '|' < "$r/apt.calls"))"
# Hallado en una VM de Proxmox con su NIC activa: tlania-release ya puso su fuente en línea
# (tlania.sources, https://...github.io/tlania-repo) en el sistema destino cuando se ejecuta in-target.sh, y un
# repositorio no publicado o inalcanzable (404, proxy, portal cautivo) hacía que `apt-get update` fallara en toda la
# instalación sin conexión. Toda llamada a apt del script lee solo /etc/apt/sources.list (el pool).
[ -s "$r/apt.calls" ] && [ "$(grep -vc 'Dir::Etc::sourceparts=/nonexistent' "$r/apt.calls")" = 0 ] &&
    ok "pool_current: every apt call reads the pool only (no sources.list.d), so no network is needed" ||
    bad "pool_current: apt calls read the online sources too ($(tr '\n' '|' < "$r/apt.calls"))"
# (primero se eliminan los textos de registro entre comillas: solo cuenta una palabra de comando)
! sed -E 's/"[^"]*"//g' "$IT" | grep -nE '^[^#]*\bapt-get\b' | grep -qv 'apt_pool()' &&
    ok "in-target.sh: every apt-get goes through apt_pool (update, install and the upgrade check)" ||
    bad "in-target.sh: an apt-get call bypasses apt_pool: $(sed -E 's/"[^"]*"//g' "$IT" | grep -nE '^[^#]*\bapt-get\b' | grep -v 'apt_pool()' | head -2 | tr '\n' '|')"
grep -q 'force-confold' "$r/apt.calls" && ! grep -q 'force-confnew' "$r/apt.calls" &&
    ok "pool_current: the upgrade keeps configuration files changed by the install (confold)" ||
    bad "pool_current: confold ($(tr '\n' '|' < "$r/apt.calls"))"
r=$(itroot pcold tlania '127.0.1.1\ttlania\n')
printf 'Inst libkrb5-3 [1.21.3-5+deb13u1] (1.21.3-5+deb13u2 Tlania-ISO-Debian:trixie-tlania-iso [amd64])\nConf libkrb5-3 (1.21.3-5+deb13u2 Tlania-ISO-Debian:trixie-tlania-iso [amd64])\n' > "$r/sim"
if run_pc "$r"; then bad "pool_current: a package still older than the pool fails the install"
elif grep -q 'older than the pool.*libkrb5-3' "$r/root/tlania-install.log"; then
    ok "pool_current: a package still older than the pool fails the install, named in the log"
else bad "pool_current: failure names libkrb5-3 ($(tail -1 "$r/root/tlania-install.log"))"; fi
r=$(itroot pcfail tlania '127.0.1.1\ttlania\n'); : > "$r/sim"; : > "$r/upgrade-fails"
if run_pc "$r"; then bad "pool_current: a failed upgrade fails the install"; else ok "pool_current: a failed upgrade fails the install"; fi
grep -qE '^step_pool_current$' "$IT" && ok "in-target.sh runs step_pool_current" || bad "in-target.sh runs step_pool_current"

r=$W/it-src
echo '# local' > "$S"; run_it "$r" sources
[ "$(cat "$S")" = '# local' ] && ok "an existing debian.sources is kept" || bad "an existing debian.sources is kept"
r=$(itroot nokey tlania '127.0.1.1\ttlania\n'); rm -f "$r/usr/share/keyrings/debian-archive-keyring.pgp"
if run_it "$r" sources 2>/dev/null; then bad "without the Debian archive keyring the step fails"; else ok "without the Debian archive keyring the step fails"; fi
# instalación sin conexión: nada en in-target.sh alcanza los espejos de Debian: las fuentes las
# escribe el último comando, después de cada ejecución de apt; late-di.sh no ejecuta apt después de in-target.sh
last_apt=$(grep -nE '^[^#]*\bapt-get\b' "$IT" | tail -1 | cut -d: -f1)
last_call=$(grep -n '^step_sources$' "$IT" | tail -1 | cut -d: -f1)
[ -n "$last_call" ] && [ "$last_call" -gt "$last_apt" ] && [ "$(grep -vE '^[[:space:]]*(#|$)' "$IT" | tail -1)" = step_sources ] &&
    ok "Debian sources written last, after every apt run of the install (offline)" ||
    bad "Debian sources written last (step_sources at ${last_call:-none}, last apt-get at $last_apt)"
! grep -qE '^[[:space:]]*(in-target[[:space:]]+)?apt(-get)?[[:space:]]' "$d/iso/late/late-di.sh" && ok "late-di.sh runs no apt itself" || bad "late-di.sh runs no apt itself"

# --- 5. primer arranque limpio (falla D8 de la validación beta1)
# 94tlania-quiesce corre entre 94save-logs y 95umount de finish-install
q=94tlania-quiesce
[ "$(printf '%s\n' 94save-logs 95umount "$q" | LC_ALL=C sort | tr '\n' ' ')" = "94save-logs $q 95umount " ] &&
    ok "$q runs after 94save-logs and before 95umount" || bad "$q runs after 94save-logs and before 95umount"
# un proceso que sigue en el chroot de /target impide desmontarlo: el primer arranque recupera el journal de ext4.
# /proc simulado: A y C tienen raíz /target (C ignora TERM), B es un proceso de d-i (raíz /)
QH=$d/iso/preseed/$q
qroot=$W/quiesce; mkdir -p "$qroot/target/root" "$qroot/proc"
sleep 60 & pa=$!
sleep 60 & pb=$!
sh -c 'trap "" TERM; exec sleep 60' & pc=$!
# shellcheck disable=SC2086 # tres palabras por entrada
for x in "a $pa $qroot/target" "b $pb /" "c $pc $qroot/target/srv"; do
    set -- $x; mkdir -p "$qroot/proc/$2"; ln -s "$3" "$qroot/proc/$2/root"; echo "proc$1" > "$qroot/proc/$2/comm"
done
TLANIA_DI_ROOT=$qroot TLANIA_DI_PROC=$qroot/proc TLANIA_DI_GRACE=2 PATH=$stubs:$PATH sh "$QH" 2>/dev/null; rc=$?
sleep 0.2
dead() { ! kill -0 "$1" 2>/dev/null; }
[ $rc = 0 ] && dead "$pa" && dead "$pc" && ! dead "$pb" &&
    ok "quiesce: processes rooted in /target are stopped (TERM, then KILL), d-i processes are not (D8)" ||
    bad "quiesce: target processes stopped, d-i process kept (rc=$rc a=$(dead "$pa" && echo dead) b=$(dead "$pb" && echo dead) c=$(dead "$pc" && echo dead))"
QL=$qroot/target/root/tlania-install.log
grep -q "quiesce: processes still running in /target.* $pa(proca).* $pc(procc)" "$QL" 2>/dev/null &&
    grep -q "killed: $pc$" "$QL" && ! grep -q "procb" "$QL" &&
    ok "quiesce: /root/tlania-install.log names them (PID and name) and the one killed" ||
    bad "quiesce: install log names them ($(tr '\n' '|' < "$QL" 2>/dev/null))"
kill "$pb" 2>/dev/null; kill -9 "$pa" "$pc" 2>/dev/null; wait 2>/dev/null
rm -f "$QL"; rm -rf "$qroot/proc"/*
TLANIA_DI_ROOT=$qroot TLANIA_DI_PROC=$qroot/proc PATH=$stubs:$PATH sh "$QH"; rc=$?
[ $rc = 0 ] && grep -q 'quiesce: no process left in /target' "$QL" 2>/dev/null &&
    ok "quiesce: nothing left in /target, nothing stopped, exit 0" || bad "quiesce: nothing left in /target (rc=$rc)"
TLANIA_DI_ROOT=$W/no-target TLANIA_DI_PROC=$qroot/proc sh "$QH"; rc=$?
[ $rc = 0 ] && [ ! -e "$W/no-target" ] && ok "quiesce: without /target it does nothing" || bad "quiesce: without /target it does nothing (rc=$rc)"
grep -q '"$here/preseed/94tlania-quiesce"' "$d/iso/build-iso.sh" &&
    ok "build-iso.sh puts $q in the preseed initrd" || bad "build-iso.sh puts $q in the preseed initrd"

# systemd-ssh-generator (sshd por AF_VSOCK) falla en una VM sin vsock y ensucia la consola del primer
# arranque: in-target.sh lo enmascara con un enlace a /dev/null en /etc/systemd/system-generators
r=$(itroot sshgen tlania '127.0.1.1\ttlania\n')
run_it "$r" ssh_generator 2>/dev/null; rc=$?
G=$r/etc/systemd/system-generators/systemd-ssh-generator
[ $rc = 0 ] && [ -L "$G" ] && [ "$(readlink "$G")" = /dev/null ] &&
    ok "systemd-ssh-generator masked: /etc/systemd/system-generators/systemd-ssh-generator -> /dev/null (D8)" ||
    bad "systemd-ssh-generator masked (rc=$rc, $(ls -l "$G" 2>&1))"
run_it "$r" ssh_generator 2>/dev/null; rc=$?
[ $rc = 0 ] && [ "$(readlink "$G")" = /dev/null ] && ok "masking the generator twice is harmless" || bad "masking the generator twice is harmless (rc=$rc)"
grep -qE '^step_ssh_generator$' "$IT" && ok "in-target.sh runs step_ssh_generator" || bad "in-target.sh runs step_ssh_generator"

echo "$pass passed, $failed failed"
[ "$failed" -eq 0 ]
