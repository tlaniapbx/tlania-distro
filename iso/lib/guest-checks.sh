#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# shellcheck disable=SC2016  # los cuerpos de bash -c de abajo se expanden en el invitado, en el shell hijo
# guest-checks.sh: verificaciones de un sistema Tlania instalado (Debian 13), ejecutadas como root en el invitado
# después del primer arranque (bash -s por SSH, desde lab/qemu-iso-install.sh o a mano). Imprime
# líneas PASS/FAIL/INFO y termina con "RESUMEN: PASS=n FAIL=m".
#
#   guest-checks.sh PWFILE [CPU_ROW] [FIRMWARE_ROW]
#
#   PWFILE        archivo 0600 con la contraseña de administrador del medio de respuestas (verificación de acceso web)
#   CPU_ROW       host | Nehalem | qemu64 | v1 | v2 (por omisión host): el nivel x86-64 que exige
#                 la fila, comprobado desde dentro del invitado con ld.so --help
#   FIRMWARE_ROW  bios | uefi | uefi-sb (por omisión: no se verifica): uefi-sb hace que SecureBoot=1 sea una
#                 condición de FAIL en lugar de una línea INFO
# TLANIA_CHECKS_CONTAINER=1: el sistema es el contenedor de instalación de pruebas de integración (contenedor systemd
# de tlania/base:deb13-clean, `apt-get install tlania`, primer arranque ejecutado a mano). Las
# filas que un contenedor no puede mostrar pasan a líneas INFO con el motivo: el AppArmor y el
# registro del kernel del host, el policy-rc.d propio de la imagen, ssh cuando falta openssh-server (la
# tarea tasksel del instalador lo trae), chrony cuando no se cumple su condición CAP_SYS_TIME, y las unidades fallidas
# que salieron con 217/USER (sandboxing sin CAP_SYS_ADMIN); toda otra verificación no cambia. Solo se
# acepta donde `systemd-detect-virt --container` nombra un contenedor: en otro lugar es un FAIL, de modo que un
# invitado real nunca se verifica de esta forma.
# TLANIA_GUEST_CHECKS=pool|container (solo pruebas, tests/install/qemu_harness_test.sh y
# tests/install/guest_checks_container_test.sh) ejecuta solo la verificación del pool o solo las
# filas sensibles al contenedor (policy-rc.d, ssh, chrony, unidades fallidas, AppArmor, registro del kernel), con
# los archivos que leen bajo la raíz temporal TLANIA_GUEST_ROOT.
set -u
pwfile=$1 cpu_row=${2:-host} fw_row=${3:-}
P=0; F=0
ok() { echo "PASS: $1"; P=$((P+1)); }
ko() { echo "FAIL: $1"; F=$((F+1)); }
check() { local l=$1; shift; if "$@" >/dev/null 2>&1; then ok "$l"; else ko "$l"; fi; }
export PAGER=cat SYSTEMD_PAGER=cat LC_ALL=C

# nada instalado es más antiguo que los pools del medio (los paquetes base de la netinst se
# actualizan a las versiones del pool durante la instalación). El equivalente de `apt list --upgradable`
# solo contra las fuentes del pool (las líneas deb file:/var/lib/tlania/pool/... que la instalación
# escribió): fuentes, listas y caché propias en un directorio temporal, de modo que el estado APT del invitado y sus
# fuentes en línea (inalcanzables sin conexión) no intervienen; apt-get -s es su interfaz estable.
pool_check() {
    local etc=${TLANIA_GUEST_ROOT:-}/etc/apt t sim up ao
    t=$(mktemp -d)
    grep -hE '^deb[[:space:]].*file:/var/lib/tlania/pool/' "$etc/sources.list" "$etc"/sources.list.d/*.list \
        2>/dev/null > "$t/sources.list"
    local what="the medium's pools" parts=$t/parts
    if [ ! -s "$t/sources.list" ]; then
        # netinstall: sin medio, las fuentes habilitadas del propio sistema (el repositorio de Tlania
        # de tlania-netinstall.sources o tlania.sources, y el de Debian) ocupan el lugar de los pools
        if [ -e "$etc/sources.list.d/tlania-netinstall.sources" ] || [ -e "$etc/sources.list.d/tlania.sources" ]; then
            what="the enabled APT sources (netinstall, no medium)"; parts=$etc/sources.list.d
            cp "$etc/sources.list" "$t/sources.list" 2>/dev/null || : > "$t/sources.list"
        else
            ko "pool check: no deb file:/var/lib/tlania/pool/ source (the medium's pools) and no Tlania netinstall source"; rm -rf "$t"; return
        fi
    fi
    mkdir -p "$t/parts" "$t/lists/partial" "$t/cache/archives/partial"
    ao=(-o "Dir::Etc::SourceList=$t/sources.list" -o "Dir::Etc::SourceParts=$parts"
        -o "Dir::State::Lists=$t/lists" -o "Dir::Cache=$t/cache")
    if ! apt-get "${ao[@]}" -qq update >/dev/null 2>&1; then ko "pool check: apt-get update against $what"
    elif ! sim=$(apt-get "${ao[@]}" -s dist-upgrade 2>/dev/null); then ko "pool check: apt-get -s dist-upgrade against $what"
    else
        up=$(awk '$1 == "Inst" {printf "%s ", $2}' <<< "$sim")
        if [ -z "$up" ]; then ok "nothing installed is older than $what (apt: nothing to upgrade from them)"
        else ko "older than $what (upgradable from them): ${up% }"; fi
    fi
    rm -rf "$t"
}

# modo contenedor (véase el encabezado): ctr es el tipo de contenedor, vacío en un invitado real
R=${TLANIA_GUEST_ROOT:-}
ctr=
if [ "${TLANIA_CHECKS_CONTAINER:-}" = 1 ]; then
    if ctr=$(systemd-detect-virt --container 2>/dev/null) && [ -n "$ctr" ] && [ "$ctr" != none ]; then
        echo "INFO: container mode (TLANIA_CHECKS_CONTAINER=1, systemd-detect-virt: $ctr)"
    else
        ctr=; ko "TLANIA_CHECKS_CONTAINER=1 outside a container (systemd-detect-virt --container: none)"
    fi
fi
na() { echo "INFO: not checked in a container ($ctr): $1"; }

# sin policy-rc.d sobrante de d-i (una imagen de contenedor trae el suyo y d-i nunca se ejecutó allí)
policy_row() {
    if [ -n "$ctr" ]; then
        na "no /usr/sbin/policy-rc.d left (d-i never ran; the image's own policy-rc.d is $(test -e "$R/usr/sbin/policy-rc.d" && echo present || echo absent))"
    else
        check "no /usr/sbin/policy-rc.d left" test ! -e "$R/usr/sbin/policy-rc.d"
    fi
}

# AppArmor en lugar de SELinux, y el registro del kernel: el del host en un contenedor
kernel_rows() {
    local aa den inv
    aa=$(cat "$R/sys/module/apparmor/parameters/enabled" 2>/dev/null)
    if [ -n "$ctr" ]; then
        na "AppArmor enabled (the host kernel's AppArmor: enabled=${aa:-n/a})"
        na "AppArmor DENIED and 'invalid opcode' in the kernel log (the host kernel's log, not in the container's journal)"
        return
    fi
    check "AppArmor enabled" test "$aa" = Y
    den=$(journalctl -k -b --no-pager 2>/dev/null | grep -c 'apparmor="DENIED"')
    if [ "${den:-0}" = 0 ]; then ok "AppArmor: 0 DENIED in this boot"; else
        ko "AppArmor: $den DENIED in this boot"
        journalctl -k -b --no-pager | grep 'apparmor="DENIED"' | grep -oE 'profile="[^"]+"|comm="[^"]+"' | sort | uniq -c | sort -rn | head -8 | sed 's/^/INFO: /'
    fi
    inv=$(journalctl -k --no-pager 2>/dev/null | grep -c 'invalid opcode')
    check "no 'invalid opcode' trap in the kernel log" test "${inv:-0}" = 0
}

# un servicio del producto: dos tienen motivos propios del contenedor para no ejecutarse
svc_row() {
    local u=$1
    if [ -n "$ctr" ]; then
        case $u in
        ssh) if ! dpkg-query -W -f='${db:Status-Abbrev}' openssh-server 2>/dev/null | grep -q '^ii'; then
                 na "service ssh active (openssh-server comes from the installer's tasksel ssh-server task, not from the tlania metapackage, and is not installed)"; return
             fi ;;
        chrony) if [ "$(systemctl show -p ConditionResult --value chrony 2>/dev/null)" = no ]; then
                 na "service chrony active (its start condition ConditionCapability=CAP_SYS_TIME is unmet: the container has no CAP_SYS_TIME)"; return
             fi ;;
        esac
    fi
    check "service $u active" systemctl is-active --quiet "$u"
}

# sin unidades fallidas; en un contenedor una unidad que falló en el paso USER (salida 217) es una cuyo
# sandboxing (Protect*/Private*) necesita CAP_SYS_ADMIN, que el contenedor no concede
failed_row() {
    local failed keep='' u
    failed=$(systemctl --failed --no-legend --plain | awk '{print $1}' | xargs)
    if [ -n "$ctr" ]; then
        for u in $failed; do
            if [ "$(systemctl show -p ExecMainStatus --value "$u" 2>/dev/null)" = 217 ]; then
                na "failed unit $u (exit 217/USER: its sandboxing needs CAP_SYS_ADMIN, which the container does not grant)"
            else keep="$keep $u"; fi
        done
        failed=${keep# }
    fi
    if [ -z "$failed" ]; then ok "no failed units"; else ko "failed units: $failed"; fi
}

case ${TLANIA_GUEST_CHECKS:-} in
pool)      pool_check ;;
container) policy_row; svc_row ssh; svc_row chrony; failed_row; kernel_rows ;;
'')        ;;
*)         echo "guest-checks: unknown TLANIA_GUEST_CHECKS='${TLANIA_GUEST_CHECKS}' (pool, container)" >&2; exit 2 ;;
esac
if [ -n "${TLANIA_GUEST_CHECKS:-}" ]; then
    echo "RESUMEN: PASS=$P FAIL=$F"
    [ $F = 0 ]; exit
fi

echo "INFO: os $(. /etc/os-release; echo "$PRETTY_NAME"), kernel $(uname -r), $(dpkg-query -W | wc -l) packages"
echo "INFO: tlania-release $(cat /etc/tlania-release 2>/dev/null)"

# sigue siendo Debian por debajo, con el archivo de versión de Tlania
check "os-release ID=debian" bash -c '. /etc/os-release; [ "$ID" = debian ] && [ "$VERSION_ID" = 13 ]'
check "/etc/tlania-release present" test -s /etc/tlania-release

# primer arranque terminado: todas las marcas eliminadas, archivo de respuestas eliminado
for m in /var/lib/tlania-firstboot/pending /var/lib/tlania-firstboot/firewall-pending /installamp; do
    check "first boot done: no $m" test ! -e "$m"
done
check "answers file removed by the first boot" test ! -e /etc/tlania-firstboot.answers

# paquetes: dpkg sano, todo en ii, sin policy-rc.d sobrante de d-i
check "dpkg --audit empty" bash -c '[ -z "$(dpkg --audit 2>&1)" ]'
notii=$(dpkg-query -W -f='${db:Status-Abbrev} ${Package}\n' | grep -v '^ii ' | awk '{print $2}' | xargs)
if [ -z "$notii" ]; then ok "every package in state ii"; else ko "packages not ii: $notii"; fi
policy_row
check "apt-get check clean" apt-get check -qq
check "firewalld not installed" bash -c '! dpkg-query -W -f="\${db:Status-Abbrev}" firewalld 2>/dev/null | grep -q "^ii"'
pool_check

# servicios
for u in apache2 php8.4-fpm ssh chrony cron asterisk mariadb postfix prosody cyrus-imapd fail2ban \
         NetworkManager; do
    svc_row "$u"
done
for u in tlania-firstboot amportal-reload; do check "unit $u enabled" systemctl is-enabled --quiet "$u"; done
failed_row

# cortafuegos: la tabla nftables del producto (primer arranque)
check "nft table inet tlania loaded" nft list table inet tlania
check "firewall: ssh allowed" bash -c "nft list table inet tlania | grep -qE 'tcp dport (22|ssh) .*accept|tcp dport \\{[^}]*(22|ssh)[^}]*\\} .*accept'"

# versiones
check "PHP 8.4" bash -c 'php -v | head -1 | grep -q "^PHP 8\.4\."'
check "Asterisk 24" bash -c 'asterisk -rx "core show version" | grep -q "^Asterisk 24\."'
check "MariaDB 11.8" bash -c 'mariadb --version | grep -q "11\.8\."'
check "php-fpm pool tlania runs as asterisk (D28)" bash -c 'ps -o user= -C php-fpm8.4 | grep -qx asterisk'

kernel_rows

# certificado bajo /etc/ssl/tlania, llave no legible por todos
crtfile=$(find /etc/ssl/tlania -maxdepth 1 \( -name '*.crt' -o -name '*.pem' \) 2>/dev/null | head -1)
keyfile=$(find /etc/ssl/tlania -maxdepth 1 -name '*.key' 2>/dev/null | head -1)
check "certificate under /etc/ssl/tlania" test -n "$crtfile"
check "certificate key not world readable" bash -c "[ -n '$keyfile' ] && [ \$(( \$(stat -c %a '$keyfile') % 10 )) = 0 ]"

# web: HTTPS, página de acceso de Tlania, acceso de administrador con la contraseña de respuestas, contraseña incorrecta rechazada
crt=$(openssl s_client -connect 127.0.0.1:443 </dev/null 2>/dev/null | openssl x509 -noout -fingerprint -sha256 2>/dev/null)
if [ -n "$crt" ]; then ok "HTTPS certificate: $crt"; else ko "no HTTPS certificate"; fi
w=$(mktemp -d); j=$w/jar
code=$(curl -sk -c "$j" -b "$j" -o "$w/login.html" -w '%{http_code}' https://127.0.0.1/)
check "login page answers 200" test "$code" = 200
check "login page says Tlania" grep -qi tlania "$w/login.html"
curl -sk -c "$j" -b "$j" -o /dev/null --data-urlencode input_user=admin --data-urlencode "input_pass@$pwfile" \
    --data-urlencode submit_login= https://127.0.0.1/index.php
curl -sk -b "$j" -o "$w/home.html" https://127.0.0.1/index.php
check "web login as admin (answers file password)" grep -q "logout=yes" "$w/home.html"
printf 'wrong-%s' "$RANDOM" > "$w/bad"
j2=$w/jar2
curl -sk -c "$j2" -b "$j2" -o /dev/null https://127.0.0.1/
curl -sk -c "$j2" -b "$j2" -o /dev/null --data-urlencode input_user=admin --data-urlencode "input_pass@$w/bad" \
    --data-urlencode submit_login= https://127.0.0.1/index.php
curl -sk -b "$j2" -o "$w/home2.html" https://127.0.0.1/index.php
check "wrong admin password refused" bash -c "! grep -q logout=yes '$w/home2.html'"
rm -rf "$w"

# fila de CPU, comprobada desde dentro del invitado (la vista propia de glibc de los niveles x86-64)
lv=$(/lib64/ld-linux-x86-64.so.2 --help 2>/dev/null | grep -E 'x86-64-v[234] \(supported')
echo "INFO: ld.so levels: $(echo "$lv" | awk '{print $1}' | xargs)"
case $cpu_row in
Nehalem|v2) check "CPU row v2: x86-64-v2 supported, v3 not" bash -c "echo '$lv' | grep -q 'x86-64-v2 ' && ! echo '$lv' | grep -q 'x86-64-v3 '" ;;
qemu64|v1)  check "CPU row v1: no level above the baseline" test -z "$lv" ;;
*) : ;;
esac

# fila de firmware
if [ -d /sys/firmware/efi ]; then mode=UEFI; else mode=BIOS; fi
sb=$(for v in /sys/firmware/efi/efivars/SecureBoot-*; do [ -e "$v" ] && od -An -tu1 "$v" | awk '{print $NF}'; done)
echo "INFO: boot mode $mode, SecureBoot=${sb:-n/a}"
case $fw_row in
bios)    check "firmware row bios: BIOS boot" test "$mode" = BIOS ;;
uefi)    check "firmware row uefi: UEFI boot" test "$mode" = UEFI ;;
uefi-sb) check "firmware row uefi-sb: SecureBoot enabled" test "${sb:-0}" = 1 ;;
esac

echo "RESUMEN: PASS=$P FAIL=$F"
[ $F = 0 ]
