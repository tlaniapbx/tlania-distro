# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# Tlania Debian 13 test base: debian:13 + systemd as PID 1 + the web/DB runtime
# (apache2 as www-data, php8.4-fpm pool "tlania" as asterisk, MariaDB 11.8).
# Every deb13 layer builds FROM this one.
# Only packages from Debian's own archive (D23), only drop-ins (D26).
#
# Two targets share the "runtime" stage:
#   default (last stage)  tlania/base:deb13        dev/spike base: also carries hand-made
#     copies of the tlania-framework drop-ins (pool, ini, apache conf) and default-ssl enabled.
#     sudo docker build -t tlania/base:deb13 base-deb13
#   --target clean        tlania/base:deb13-clean  the same stack with no file any Tlania
#     package ships and Debian's stock sites, for .deb install/upgrade/purge lifecycle tests
#     (a pre-existing copy of a conffile makes dpkg stop at a conffile prompt).
#     sudo docker build --target clean -t tlania/base:deb13-clean base-deb13
FROM docker.io/library/debian:13@sha256:9c6e381421d0f48d1b8133e573f33c185ee16cbf505eda9c4a8a4791b25ea8a6 AS runtime

ENV DEBIAN_FRONTEND=noninteractive LC_ALL=C.UTF-8 container=docker

# Service starts during package installation: the official debian image already
# ships /usr/sbin/policy-rc.d = "exit 101" (deny all). It is replaced by one
# that denies only while there is no running systemd, see files/policy-rc.d.
COPY files/policy-rc.d /usr/sbin/policy-rc.d

RUN chmod 755 /usr/sbin/policy-rc.d \
 && apt-get update \
 && apt-get install -y --no-install-recommends \
      systemd systemd-sysv dbus \
      apache2 ssl-cert \
      php8.4-fpm php8.4-cli php8.4-mysql php8.4-sqlite3 php8.4-xml php8.4-mbstring \
      php8.4-gd php8.4-curl php8.4-intl php8.4-soap php8.4-zip php8.4-bcmath php-pear \
      mariadb-server mariadb-client sqlite3 \
      unixodbc odbc-mariadb \
      sudo cron logrotate procps iproute2 less curl ca-certificates \
 && rm -rf /var/lib/apt/lists/*

# The asterisk account as a dynamic system user (no fixed uid: Debian policy
# 9.2.2); bash shell and home as tlania-framework's %pre creates it.
RUN groupadd -r asterisk \
 && useradd -r -g asterisk -c "Asterisk PBX" -d /var/lib/asterisk -s /bin/bash asterisk \
 && install -d -o asterisk -g asterisk -m 0755 /var/lib/asterisk /var/www/db \
 && install -d -o root -g asterisk -m 0770 /var/lib/php/session-asterisk \
 && install -d -o asterisk -g adm -m 0750 /var/log/tlania-php

STOPSIGNAL SIGRTMIN+3
CMD ["/sbin/init"]

# Lifecycle-test base: services enabled as in the default target, nothing Tlania ships.
FROM runtime AS clean
RUN systemctl enable apache2 php8.4-fpm mariadb cron \
 && systemctl mask apt-daily.timer apt-daily-upgrade.timer dpkg-db-backup.timer \
      getty.target console-getty.service systemd-logind.service \
 && systemctl set-default multi-user.target
EXPOSE 80 443

# Dev/spike base (default target, unchanged contents).
FROM runtime AS dev

# Drop-ins only; no conffile of apache2, php8.4-fpm or mariadb-server is edited.
COPY files/pool-tlania.conf            /etc/php/8.4/fpm/pool.d/tlania.conf
COPY files/pool-zz-tlania-www-off.conf /etc/php/8.4/fpm/pool.d/zz-tlania-www-off.conf
COPY files/php-tlania.ini              /etc/php/8.4/mods-available/tlania.ini
COPY files/apache-tlania-php-fpm.conf  /etc/apache2/conf-available/tlania-php-fpm.conf

# mpm_event is Debian's default MPM when mod_php is not installed.
RUN phpenmod -v 8.4 tlania \
 && a2enmod -q proxy_fcgi setenvif rewrite ssl headers \
 && a2enconf -q tlania-php-fpm \
 && a2ensite -q default-ssl \
 && php-fpm8.4 -t \
 && apache2ctl -t \
 && echo '<?php echo "ok php=", PHP_VERSION, " user=", posix_getpwuid(posix_geteuid())["name"], "\n";' > /var/www/html/healthz.php \
 && systemctl enable apache2 php8.4-fpm mariadb cron \
 && systemctl mask apt-daily.timer apt-daily-upgrade.timer dpkg-db-backup.timer \
      getty.target console-getty.service systemd-logind.service \
 && systemctl set-default multi-user.target

EXPOSE 80 443
STOPSIGNAL SIGRTMIN+3
CMD ["/sbin/init"]
