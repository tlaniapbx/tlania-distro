# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# Imagen de compilación de .deb de Tlania: Debian 13 "trixie" + la cadena de herramientas de empaquetado de Debian.
# Se usa para compilar y verificar los paquetes de Tlania (dpkg-buildpackage, lintian,
# piuparts), el repositorio APT (aptly) y el remaster de la ISO (xorriso).
# Nada aquí proviene de fuera del archivo propio de Debian.
# Fijada al manifiesto amd64 de debian:13 (13.7); actualice el
# digest a propósito, con una reconstrucción de ambas imágenes deb13.
FROM docker.io/library/debian:13@sha256:9c6e381421d0f48d1b8133e573f33c185ee16cbf505eda9c4a8a4791b25ea8a6

ENV DEBIAN_FRONTEND=noninteractive LC_ALL=C.UTF-8

# dh-php existe en trixie (5.10) pero es solo un auxiliar para paquetes de
# extensiones PECL; se instala para que una futura compilación de extensión no necesite una imagen nueva.
# php8.4-cli ejecuta `php -l` y los *_test.php de los repositorios; sqlite3 y shellcheck
# sirven a las pruebas de los repositorios. debootstrap crea el chroot trixie limpio en el que
# se resuelve la clausura de paquetes de la ISO. sudo es para piuparts y
# debootstrap, que deben ejecutarse como root.
RUN apt-get update \
 && apt-get install -y --no-install-recommends \
      build-essential debhelper devscripts dh-php lintian piuparts aptly xorriso \
      fakeroot dpkg-dev equivs ca-certificates gnupg debootstrap \
      php8.4-cli sqlite3 git shellcheck sudo \
 && rm -rf /var/lib/apt/lists/*

# Las compilaciones se ejecutan como usuario normal (Rules-Requires-Root: no). El uid 1000 coincide con
# el primer usuario habitual de una máquina de desarrollo, de modo que un árbol montado por bind sigue siendo escribible;
# sobrescríbalo con --build-arg BUILD_UID=$(id -u) cuando no sea así.
ARG BUILD_UID=1000
RUN useradd -m -u "$BUILD_UID" -s /bin/bash build \
 && printf '%s\n' 'build ALL=(root) NOPASSWD: /usr/sbin/piuparts, /usr/sbin/debootstrap, /usr/bin/apt-get' > /etc/sudoers.d/build \
 && chmod 440 /etc/sudoers.d/build \
 && install -d -o build -g build /src /out

USER build
WORKDIR /src
CMD ["/bin/bash"]
