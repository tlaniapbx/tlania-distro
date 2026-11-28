#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# Spike S-WEB (D28): lay the tlania-framework tree out by hand, the way
# tlania-framework.spec %install/%post does on EL, inside a running
# tlania/base:deb13 container. Throwaway: Phase 15 replaces this with the .deb.
#   /src/framework  copy of tlania-framework (branch debian13)
#   /src/firstboot  copy of tlania-firstboot (tlania-admin-passwords)
# Usage (as root in the container): s-web-install.sh <mariadb-root-pw> <admin-pw>
set -euo pipefail
MYSQL_PW=${1:?mariadb root password}; ADMIN_PW=${2:?admin password}
F=/src/framework; A=$F/additionals

cp -a $F/framework/html/. /var/www/html/
install -d -m 0755 /usr/share/tlania/privileged /usr/local/tlania /var/www/backup /var/log/tlania
install -m 0755 $F/framework/setup/usr/share/tlania/privileged/* /usr/share/tlania/privileged/
MI=/usr/share/tlania/module_installer/tlania-framework-spike
install -d "$MI"; cp -a $F/framework/setup "$MI/"; cp $F/framework/menu.xml "$MI/"
rm -rf "$MI/setup/usr"
for b in tlania-menumerge tlania-menuremove tlania-dbprocess compareVersion search_ami_admin_pwd \
         tlania-notification tlania-helper; do install -m 0755 $A/usr/bin/$b /usr/bin/$b; done
install -m 0755 $A/usr/sbin/tlania-helper $A/usr/sbin/close-on-exec.pl /usr/sbin/
install -m 0755 $A/etc/init.d/generic-cloexec /etc/init.d/generic-cloexec
install -m 0755 /src/firstboot/tlania-admin-passwords /usr/bin/tlania-admin-passwords
install -m 0440 $A/etc/sudoers /etc/sudoers.d/tlania
visudo -cf /etc/sudoers.d/tlania

# Apache drop-ins: the EL files minus "User asterisk / Group asterisk" (D28).
sed -e '/^User asterisk/d' -e '/^Group asterisk/d' $A/etc/httpd/conf.d/tlania.conf \
    > /etc/apache2/conf-available/tlania.conf
install -m 0644 $A/etc/httpd/conf.d/tlania-htaccess.conf /etc/apache2/conf-available/tlania-htaccess.conf
a2enconf -q tlania tlania-htaccess

# SQLite databases and menu, as %post does.
tlania-dbprocess install "$MI/setup/db"
chown -R asterisk:asterisk /var/www/html /var/www/db /var/www/backup
touch /var/log/tlania/audit.log; chown asterisk:asterisk /var/log/tlania/audit.log
tlania-menumerge "$MI/menu.xml"

# Passwords, as docker/framework/tlania-docker-init does without tlaniaPBX.
/usr/bin/tlania-admin-passwords --cli init "$MYSQL_PW" "$ADMIN_PW" || echo "tlania-admin-passwords rc=$? (expected without tlaniaPBX)"
md5=$(printf '%s' "$ADMIN_PW" | md5sum | cut -d' ' -f1)
if [[ -z "$(sqlite3 /var/www/db/acl.db "SELECT password_hash FROM acl_user WHERE name='admin'" 2>/dev/null)" ]]; then
    sqlite3 /var/www/db/acl.db "UPDATE acl_user SET md5_password='${md5}' WHERE name='admin';"
fi
/usr/bin/tlania-admin-passwords --ensure-jwt-secret || true
chown asterisk:asterisk /var/www/db/*.db

apache2ctl -t
systemctl restart php8.4-fpm apache2
echo "s-web-install: done"
