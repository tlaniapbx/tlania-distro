# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# Tlania on Debian 13 from its .deb set (T15.5 box 7): ONE apt-get install of every
# package of a local apt repository, as the ISO installs them.
# Build context: docker/ (make deb). The repository comes from `make debs` (docker/deb/repo:
# the .deb files + Packages index), built from each repository's committed HEAD.
ARG BASE_IMAGE=tlania/base:deb13-clean
FROM ${BASE_IMAGE}

ARG TLANIA_MYSQL_PW=TlaniaDev.2026
ARG TLANIA_ADMIN_PW=TlaniaDev.2026

COPY deb/repo/ /opt/tlania-repo/

# No init system during the build: policy-rc.d (base image) denies every service start, so the
# postinsts defer their database work to the first boot (module-sync "deferred", /installamp).
# force-unsafe-io only for this layer (the build host disks are slow); removed afterwards.
RUN echo force-unsafe-io > /etc/dpkg/dpkg.cfg.d/02-tlania-build \
 && echo 'deb [trusted=yes] file:/opt/tlania-repo ./' > /etc/apt/sources.list.d/tlania-local.list \
 && apt-get update \
 && pkgs=$(for f in /opt/tlania-repo/*.deb; do dpkg-deb -f "$f" Package; done | sort -u | grep -vx tlania) \
 && apt-get install -y $pkgs \
 && rm -f /etc/dpkg/dpkg.cfg.d/02-tlania-build \
 && rm -f /etc/apt/sources.list.d/tlania-local.list \
 && rm -rf /opt/tlania-repo /var/lib/apt/lists/*
# The local repository is a build-time source only: the image keeps no apt source for it (a
# later `apt-get update` would fail on it) and not its files.

# Test-only Asterisk config (unauthenticated sipp endpoint, [test] dialplan): only the
# *_custom.conf files, which install_amp keeps when it rewrites /etc/asterisk/*.conf.
COPY asterisk/config/extensions_custom.conf asterisk/config/pjsip_custom.conf \
     asterisk/config/manager_custom.conf asterisk/config/modules_custom.conf /etc/asterisk/
COPY asterisk/tlania-pbxnet-identify /usr/local/sbin/tlania-pbxnet-identify
COPY deb/asterisk-pbxnet.conf /etc/systemd/system/asterisk.service.d/zz-docker-pbxnet.conf
# First boot without a tty1: answers file from /etc/tlania-docker.env, I/O to the journal.
COPY deb/firstboot-docker.conf /etc/systemd/system/tlania-firstboot.service.d/zz-docker.conf
COPY deb/tlania-docker-answers deb/tlania-docker-init /usr/local/sbin/
# FX-13: roundcube-gc/-cleandb fail with 217/USER in docker (seccomp filters need
# CAP_SYS_ADMIN); the drop-in turns those filters off. Docker only, not a product fix.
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
# polkit (pulled in by network-manager) cannot drop to its user inside docker (217/USER,
# "Operation not permitted"); nothing in the test stack needs it. Docker only, not a product fix.

EXPOSE 80 443 5060/udp
