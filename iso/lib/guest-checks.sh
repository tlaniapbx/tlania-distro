#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# shellcheck disable=SC2016  # the bash -c bodies below expand on the guest, in the child shell
# guest-checks.sh: checks of an installed Tlania system (Debian 13), run as root on the guest
# after the first boot (bash -s over SSH, from lab/qemu-iso-install.sh or by hand: T17.5b). Prints
# PASS/FAIL/INFO lines and ends with "RESUMEN: PASS=n FAIL=m".
#
#   guest-checks.sh PWFILE [CPU_ROW] [FIRMWARE_ROW]
#
#   PWFILE        0600 file with the admin password of the answers medium (web login check)
#   CPU_ROW       host | Nehalem | qemu64 | v1 | v2 (default host): the x86-64 level the row
#                 demands, proved from inside the guest with ld.so --help
#   FIRMWARE_ROW  bios | uefi | uefi-sb (default: not checked): uefi-sb makes SecureBoot=1 a
#                 FAIL condition instead of an INFO line
# TLANIA_CHECKS_CONTAINER=1: the system is the seam install container of T17.5b (systemd
# container from tlania/base:deb13-clean, `apt-get install tlania`, first boot run by hand). The
# rows a container cannot show become INFO lines with the reason: the host kernel's AppArmor and
# kernel log, the image's own policy-rc.d, ssh when openssh-server is absent (the installer's
# tasksel task brings it), chrony when its CAP_SYS_TIME condition is unmet, and failed units
# that exited 217/USER (sandboxing without CAP_SYS_ADMIN); every other check is unchanged. It is honoured
# only where `systemd-detect-virt --container` names a container: elsewhere it is a FAIL, so a
# real guest is never checked this way.
# TLANIA_GUEST_CHECKS=pool|container (tests only, tests/install/qemu_harness_test.sh and
# tests/install/guest_checks_container_test.sh) runs only the pool check or only the
# container-sensitive rows (policy-rc.d, ssh, chrony, failed units, AppArmor, kernel log), with
# the files they read under the scratch root TLANIA_GUEST_ROOT.
set -u
pwfile=$1 cpu_row=${2:-host} fw_row=${3:-}
P=0; F=0
ok() { echo "PASS: $1"; P=$((P+1)); }
ko() { echo "FAIL: $1"; F=$((F+1)); }
check() { local l=$1; shift; if "$@" >/dev/null 2>&1; then ok "$l"; else ko "$l"; fi; }
export PAGER=cat SYSTEMD_PAGER=cat LC_ALL=C

# FX-90: nothing installed is older than the medium's pools (the netinst's base packages are
# upgraded to the pool versions by the install). The equivalent of `apt list --upgradable`
# against the pool sources alone (the deb file:/var/lib/tlania/pool/... lines the install
# wrote): own sources, lists and cache in a scratch directory, so the guest's APT state and its
# online sources (unreachable offline) are not involved; apt-get -s is its stable interface.
pool_check() {
    local etc=${TLANIA_GUEST_ROOT:-}/etc/apt t sim up ao
    t=$(mktemp -d)
    grep -hE '^deb[[:space:]].*file:/var/lib/tlania/pool/' "$etc/sources.list" "$etc"/sources.list.d/*.list \
        2>/dev/null > "$t/sources.list"
    local what="the medium's pools" parts=$t/parts
    if [ ! -s "$t/sources.list" ]; then
        # netinstall (T17.4): no medium, the system's own enabled sources (the Tlania repository
        # of tlania-netinstall.sources or tlania.sources, and Debian's) take the pools' place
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

# container mode (see the header): ctr is the container type, empty on a real guest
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

# no leftover policy-rc.d of d-i (a container image brings its own and d-i never ran there)
policy_row() {
    if [ -n "$ctr" ]; then
        na "no /usr/sbin/policy-rc.d left (d-i never ran; the image's own policy-rc.d is $(test -e "$R/usr/sbin/policy-rc.d" && echo present || echo absent))"
    else
        check "no /usr/sbin/policy-rc.d left" test ! -e "$R/usr/sbin/policy-rc.d"
    fi
}

# AppArmor instead of SELinux, and the kernel log: the host's kernel in a container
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

# a service of the product: two have container-inherent reasons not to run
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

# no failed unit; in a container a unit that failed at step USER (exit 217) is one whose
# sandboxing (Protect*/Private*) needs CAP_SYS_ADMIN, which the container does not grant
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

# D23: still Debian underneath, with the Tlania release file
check "os-release ID=debian" bash -c '. /etc/os-release; [ "$ID" = debian ] && [ "$VERSION_ID" = 13 ]'
check "/etc/tlania-release present" test -s /etc/tlania-release

# first boot finished: every marker gone, answers file removed
for m in /var/lib/tlania-firstboot/pending /var/lib/tlania-firstboot/firewall-pending /installamp; do
    check "first boot done: no $m" test ! -e "$m"
done
check "answers file removed by the first boot" test ! -e /etc/tlania-firstboot.answers

# packages: dpkg healthy, everything in ii, no leftover policy-rc.d of d-i
check "dpkg --audit empty" bash -c '[ -z "$(dpkg --audit 2>&1)" ]'
notii=$(dpkg-query -W -f='${db:Status-Abbrev} ${Package}\n' | grep -v '^ii ' | awk '{print $2}' | xargs)
if [ -z "$notii" ]; then ok "every package in state ii"; else ko "packages not ii: $notii"; fi
policy_row
check "apt-get check clean" apt-get check -qq
check "firewalld not installed" bash -c '! dpkg-query -W -f="\${db:Status-Abbrev}" firewalld 2>/dev/null | grep -q "^ii"'
pool_check

# services
for u in apache2 php8.4-fpm ssh chrony cron asterisk mariadb postfix prosody cyrus-imapd fail2ban \
         NetworkManager; do
    svc_row "$u"
done
for u in tlania-firstboot amportal-reload; do check "unit $u enabled" systemctl is-enabled --quiet "$u"; done
failed_row

# firewall: the product nftables table (first boot)
check "nft table inet tlania loaded" nft list table inet tlania
check "firewall: ssh allowed" bash -c "nft list table inet tlania | grep -qE 'tcp dport (22|ssh) .*accept|tcp dport \\{[^}]*(22|ssh)[^}]*\\} .*accept'"

# versions
check "PHP 8.4" bash -c 'php -v | head -1 | grep -q "^PHP 8\.4\."'
check "Asterisk 24" bash -c 'asterisk -rx "core show version" | grep -q "^Asterisk 24\."'
check "MariaDB 11.8" bash -c 'mariadb --version | grep -q "11\.8\."'
check "php-fpm pool tlania runs as asterisk (D28)" bash -c 'ps -o user= -C php-fpm8.4 | grep -qx asterisk'

kernel_rows

# certificate under /etc/ssl/tlania, key not world readable
crtfile=$(find /etc/ssl/tlania -maxdepth 1 \( -name '*.crt' -o -name '*.pem' \) 2>/dev/null | head -1)
keyfile=$(find /etc/ssl/tlania -maxdepth 1 -name '*.key' 2>/dev/null | head -1)
check "certificate under /etc/ssl/tlania" test -n "$crtfile"
check "certificate key not world readable" bash -c "[ -n '$keyfile' ] && [ \$(( \$(stat -c %a '$keyfile') % 10 )) = 0 ]"

# web: HTTPS, Tlania login page, admin login with the answers password, wrong password refused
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

# CPU row, proved from inside the guest (glibc's own view of the x86-64 levels)
lv=$(/lib64/ld-linux-x86-64.so.2 --help 2>/dev/null | grep -E 'x86-64-v[234] \(supported')
echo "INFO: ld.so levels: $(echo "$lv" | awk '{print $1}' | xargs)"
case $cpu_row in
Nehalem|v2) check "CPU row v2: x86-64-v2 supported, v3 not" bash -c "echo '$lv' | grep -q 'x86-64-v2 ' && ! echo '$lv' | grep -q 'x86-64-v3 '" ;;
qemu64|v1)  check "CPU row v1: no level above the baseline" test -z "$lv" ;;
*) : ;;
esac

# firmware row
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
