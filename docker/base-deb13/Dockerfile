# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# Base de pruebas Tlania Debian 13: debian:13 + systemd como PID 1 + el entorno de ejecución web/BD
# (apache2 como www-data, pool php8.4-fpm "tlania" como asterisk, MariaDB 11.8).
# Toda capa deb13 se construye FROM esta.
# Solo paquetes del archivo propio de Debian, solo drop-ins.
#
# Dos destinos comparten la etapa "runtime":
#   default (última etapa)  tlania/base:deb13        base de desarrollo/prototipos: también lleva copias
#     hechas a mano de los drop-ins de tlania-framework (pool, ini, conf de apache) y default-ssl habilitado.
#     sudo docker build -t tlania/base:deb13 base-deb13
#   --target clean        tlania/base:deb13-clean  la misma pila sin ningún archivo que entregue un
#     paquete de Tlania y con los sitios originales de Debian, para pruebas de ciclo de vida de instalación/actualización/purga de .deb
#     (una copia preexistente de un conffile hace que dpkg se detenga en una pregunta de conffile).
#     sudo docker build --target clean -t tlania/base:deb13-clean base-deb13
FROM docker.io/library/debian:13@sha256:9c6e381421d0f48d1b8133e573f33c185ee16cbf505eda9c4a8a4791b25ea8a6 AS runtime

ENV DEBIAN_FRONTEND=noninteractive LC_ALL=C.UTF-8 container=docker

# Inicio de servicios durante la instalación de paquetes: la imagen oficial de debian ya
# incluye /usr/sbin/policy-rc.d = "exit 101" (denegar todo). Se reemplaza por uno
# que deniega solo mientras no hay un systemd en ejecución, véase files/policy-rc.d.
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

# La cuenta asterisk como usuario de sistema dinámico (sin uid fijo: política de Debian
# 9.2.2); shell bash y home como los crea el %pre de tlania-framework.
RUN groupadd -r asterisk \
 && useradd -r -g asterisk -c "Asterisk PBX" -d /var/lib/asterisk -s /bin/bash asterisk \
 && install -d -o asterisk -g asterisk -m 0755 /var/lib/asterisk /var/www/db \
 && install -d -o root -g asterisk -m 0770 /var/lib/php/session-asterisk \
 && install -d -o asterisk -g adm -m 0750 /var/log/tlania-php

STOPSIGNAL SIGRTMIN+3
CMD ["/sbin/init"]

# Base de pruebas de ciclo de vida: servicios habilitados como en el destino por omisión, nada que entregue Tlania.
FROM runtime AS clean
RUN systemctl enable apache2 php8.4-fpm mariadb cron \
 && systemctl mask apt-daily.timer apt-daily-upgrade.timer dpkg-db-backup.timer \
      getty.target console-getty.service systemd-logind.service \
 && systemctl set-default multi-user.target
EXPOSE 80 443

# Base de desarrollo/prototipos (destino por omisión, contenido sin cambios).
FROM runtime AS dev

# Solo drop-ins; no se edita ningún conffile de apache2, php8.4-fpm ni mariadb-server.
COPY files/pool-tlania.conf            /etc/php/8.4/fpm/pool.d/tlania.conf
COPY files/pool-zz-tlania-www-off.conf /etc/php/8.4/fpm/pool.d/zz-tlania-www-off.conf
COPY files/php-tlania.ini              /etc/php/8.4/mods-available/tlania.ini
COPY files/apache-tlania-php-fpm.conf  /etc/apache2/conf-available/tlania-php-fpm.conf

# mpm_event es el MPM por omisión de Debian cuando mod_php no está instalado.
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
