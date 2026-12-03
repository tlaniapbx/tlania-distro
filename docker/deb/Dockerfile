# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# Tlania en Debian 13 a partir de su conjunto de .deb: UN solo apt-get install de cada
# paquete de un repositorio apt local, como los instala la ISO.
# Contexto de compilación: docker/ (make deb). El repositorio proviene de `make debs` (docker/deb/repo:
# los archivos .deb + el índice Packages), compilado a partir del HEAD versionado de cada repositorio.
ARG BASE_IMAGE=tlania/base:deb13-clean
FROM ${BASE_IMAGE}

ARG TLANIA_MYSQL_PW=TlaniaDev.2026
ARG TLANIA_ADMIN_PW=TlaniaDev.2026

COPY deb/repo/ /opt/tlania-repo/

# Sin sistema init durante la compilación: policy-rc.d (imagen base) deniega todo inicio de servicio, así que los
# postinst difieren su trabajo de base de datos al primer arranque (module-sync "deferred", /installamp).
# force-unsafe-io solo para esta capa (los discos del host de compilación son lentos); se elimina después.
RUN echo force-unsafe-io > /etc/dpkg/dpkg.cfg.d/02-tlania-build \
 && echo 'deb [trusted=yes] file:/opt/tlania-repo ./' > /etc/apt/sources.list.d/tlania-local.list \
 && apt-get update \
 && pkgs=$(for f in /opt/tlania-repo/*.deb; do dpkg-deb -f "$f" Package; done | sort -u | grep -vx tlania) \
 && apt-get install -y $pkgs \
 && rm -f /etc/dpkg/dpkg.cfg.d/02-tlania-build \
 && rm -f /etc/apt/sources.list.d/tlania-local.list \
 && rm -rf /opt/tlania-repo /var/lib/apt/lists/*
# El repositorio local es una fuente solo de compilación: la imagen no conserva ninguna fuente apt para él (un
# `apt-get update` posterior fallaría con ella) ni sus archivos.

# Configuración de Asterisk solo de prueba (endpoint sipp sin autenticación, dialplan [test]): solo los
# archivos *_custom.conf, que install_amp conserva cuando reescribe /etc/asterisk/*.conf.
COPY asterisk/config/extensions_custom.conf asterisk/config/pjsip_custom.conf \
     asterisk/config/manager_custom.conf asterisk/config/modules_custom.conf /etc/asterisk/
COPY asterisk/tlania-pbxnet-identify /usr/local/sbin/tlania-pbxnet-identify
COPY deb/asterisk-pbxnet.conf /etc/systemd/system/asterisk.service.d/zz-docker-pbxnet.conf
# Primer arranque sin tty1: archivo de respuestas desde /etc/tlania-docker.env, E/S al journal.
COPY deb/firstboot-docker.conf /etc/systemd/system/tlania-firstboot.service.d/zz-docker.conf
COPY deb/tlania-docker-answers deb/tlania-docker-init /usr/local/sbin/
# roundcube-gc/-cleandb fallan con 217/USER en docker (los filtros seccomp necesitan
# CAP_SYS_ADMIN); el drop-in desactiva esos filtros. Solo docker, no es una corrección del producto.
COPY deb/roundcube-docker.conf /etc/systemd/system/roundcube-gc.service.d/zz-docker.conf
COPY deb/roundcube-docker.conf /etc/systemd/system/roundcube-cleandb.service.d/zz-docker.conf
COPY deb/tlania-docker-init.service /etc/systemd/system/

RUN chown asterisk:asterisk /etc/asterisk/*_custom.conf \
 && chmod 755 /usr/local/sbin/tlania-pbxnet-identify /usr/local/sbin/tlania-docker-answers /usr/local/sbin/tlania-docker-init \
 && printf 'TLANIA_MYSQL_PW=%s\nTLANIA_ADMIN_PW=%s\n' "$TLANIA_MYSQL_PW" "$TLANIA_ADMIN_PW" > /etc/tlania-docker.env \
 && chmod 600 /etc/tlania-docker.env \
 && echo '<?php echo "ok php=", PHP_VERSION, " user=", posix_getpwuid(posix_geteuid())["name"], "\n";' > /var/www/html/healthz.php \
 && systemctl enable tlania-docker-init.service tlania-firstboot.service asterisk.service \
 && systemctl mask polkit.service
# polkit (traído por network-manager) no puede cambiar a su usuario dentro de docker (217/USER,
# "Operation not permitted"); nada en la pila de pruebas lo necesita. Solo docker, no es una corrección del producto.

EXPOSE 80 443 5060/udp
