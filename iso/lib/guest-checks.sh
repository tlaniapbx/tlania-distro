#!/bin/bash
# guest-checks.sh: checks of an installed Tlania system, run as root on the guest by
# iso/test-install.sh (bash -s over SSH, after the first boot). Prints PASS/FAIL/INFO lines and
# ends with "RESUMEN: PASS=n FAIL=m". The component names come in the environment from
# iso/lists/component-names.conf; the admin password is read from the 0600 file $1.
set -u
pwfile=$1
P=0; F=0
ok() { echo "PASS: $1"; P=$((P+1)); }
ko() { echo "FAIL: $1"; F=$((F+1)); }
check() { local l=$1; shift; if "$@" >/dev/null 2>&1; then ok "$l"; else ko "$l"; fi; }

echo "INFO: os $(. /etc/os-release; echo "$PRETTY_NAME"), kernel $(uname -r), $(rpm -qa | wc -l) RPMs"
echo "INFO: tlania-release $(cat /etc/tlania-release 2>/dev/null)"
check "SELinux enforcing" test "$(getenforce)" = Enforcing
for m in $FIRSTBOOT_MARKERS; do check "first boot done: no $m" test ! -e "$m"; done
check "answers file removed by the first boot" test ! -e "$FIRSTBOOT_ANSWERS"

# services: the running set of the reference VM (baseline units.txt) that a fresh install has
for u in asterisk httpd php-fpm mariadb postfix prosody cyrus-imapd fail2ban sshd chronyd crond \
         NetworkManager rsyslog auditd; do
    check "service $u active" systemctl is-active --quiet "$u"
done
for u in $COMPONENT_UNITS; do check "unit $u enabled" systemctl is-enabled --quiet "$u"; done
failed=$(systemctl --failed --no-legend --plain | awk '{print $1}' | xargs)
if [ -z "$failed" ]; then ok "no failed units"; else ko "failed units: $failed"; fi

# firewall: the product nftables table replaced firewalld (first boot, T2.6)
# shellcheck disable=SC2086  # "family name": two words
check "nft table $FIREWALL_TABLE loaded" nft list table $FIREWALL_TABLE
check "firewalld inactive" bash -c '! systemctl is-active --quiet firewalld'
check "firewall: ssh allowed" bash -c "nft list table $FIREWALL_TABLE | grep -q 'tcp dport 22 accept'"

# PHP: AppStream 8.4, no 8.3, no Remi, the dnf exclude of the kickstart
check "PHP 8.4" bash -c 'php -v | head -1 | grep -q "^PHP 8\.4\."'
check "no PHP 8.3 RPM" bash -c '! rpm -qa "php*" | grep -q -- "-8\.3\."'
check "no Remi RPM" bash -c '! rpm -qa --qf "%{RELEASE}\n" | grep -q remi'
check "dnf excludepkgs=php*-8.3.*" grep -qx 'excludepkgs=php\*-8\.3\.\*' /etc/dnf/dnf.conf
check "Asterisk 24" bash -c 'asterisk -rx "core show version" | grep -q "^Asterisk 24\."'
check "MariaDB 11.8" bash -c 'mariadb --version | grep -q "11\.8\."'
unsigned=$(rpm -qa --qf '%{NAME}-%{VERSION}-%{RELEASE} %{SIGPGP:pgpsig}%{RSAHEADER:pgpsig}\n' | grep -v '^gpg-pubkey-' | awk '$2=="(none)(none)"{print $1}' | xargs)
if [ -z "$unsigned" ]; then ok "every RPM signed"; else ko "unsigned RPMs: $unsigned"; fi

# web: HTTPS with a certificate generated on this machine, Tlania login page, admin login
crt=$(openssl s_client -connect 127.0.0.1:443 </dev/null 2>/dev/null | openssl x509 -noout -fingerprint -sha256 2>/dev/null)
if [ -n "$crt" ]; then ok "HTTPS certificate: $crt"; else ko "no HTTPS certificate"; fi
w=$(mktemp -d); j=$w/jar
code=$(curl -sk -c "$j" -b "$j" -o "$w/login.html" -w '%{http_code}' https://127.0.0.1/)
check "login page answers 200" test "$code" = 200
check "login page says Tlania" grep -qi tlania "$w/login.html"
curl -sk -c "$j" -b "$j" -o /dev/null --data-urlencode input_user=admin --data-urlencode "input_pass@$pwfile" \
    --data-urlencode submit_login= https://127.0.0.1/index.php
curl -sk -b "$j" -o "$w/home.html" https://127.0.0.1/index.php
check "web login as admin (answers file password)" grep -q Logout "$w/home.html"
printf 'wrong-%s' "$RANDOM" > "$w/bad"
j2=$w/jar2
curl -sk -c "$j2" -b "$j2" -o /dev/null https://127.0.0.1/
curl -sk -c "$j2" -b "$j2" -o /dev/null --data-urlencode input_user=admin --data-urlencode "input_pass@$w/bad" \
    --data-urlencode submit_login= https://127.0.0.1/index.php
curl -sk -b "$j2" -o "$w/home2.html" https://127.0.0.1/index.php
check "wrong admin password refused" bash -c "! grep -q Logout '$w/home2.html'"
rm -rf "$w"

avc=$(ausearch -m AVC,USER_AVC -i < /dev/null 2>/dev/null | grep -c 'type=AVC' || true)
if [ "${avc:-0}" = 0 ]; then ok "SELinux: 0 AVC denials since install"; else
    ko "SELinux: $avc AVC denials since install"
    ausearch -m AVC -i < /dev/null 2>/dev/null | grep -oE 'comm=[^ ]+|tcontext=[^ ]+' | sort | uniq -c | sort -rn | head -10 | sed 's/^/INFO: avc /'
fi
echo "RESUMEN: PASS=$P FAIL=$F"
[ $F = 0 ]
