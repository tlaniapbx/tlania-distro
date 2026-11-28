# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# Tlania .deb build image: Debian 13 "trixie" + the Debian packaging toolchain.
# Used to build and check the Tlania packages (dpkg-buildpackage, lintian,
# piuparts), the APT repository (aptly) and the ISO remaster (xorriso).
# Nothing here comes from outside Debian's own archive (D23).
# Pinned to the amd64 manifest of debian:13 (13.7 on 2026-11-21); bump the
# digest on purpose, with a rebuild of both deb13 images.
FROM docker.io/library/debian:13@sha256:9c6e381421d0f48d1b8133e573f33c185ee16cbf505eda9c4a8a4791b25ea8a6

ENV DEBIAN_FRONTEND=noninteractive LC_ALL=C.UTF-8

# dh-php exists in trixie (5.10) but is only a helper for PECL extension
# packages; it is installed so a future extension build needs no new image.
# php8.4-cli runs `php -l` and the repos' *_test.php; sqlite3 and shellcheck
# serve the repo tests. debootstrap creates the clean trixie chroot in which
# the ISO package closure is resolved (Phase 17). sudo is for piuparts and
# debootstrap, which must run as root.
RUN apt-get update \
 && apt-get install -y --no-install-recommends \
      build-essential debhelper devscripts dh-php lintian piuparts aptly xorriso \
      fakeroot dpkg-dev equivs ca-certificates gnupg debootstrap \
      php8.4-cli sqlite3 git shellcheck sudo \
 && rm -rf /var/lib/apt/lists/*

# Builds run as a plain user (Rules-Requires-Root: no, D24). uid 1000 matches
# the usual first user of a dev machine, so a bind-mounted tree stays writable;
# override with --build-arg BUILD_UID=$(id -u) when it does not.
ARG BUILD_UID=1000
RUN useradd -m -u "$BUILD_UID" -s /bin/bash build \
 && printf '%s\n' 'build ALL=(root) NOPASSWD: /usr/sbin/piuparts, /usr/sbin/debootstrap, /usr/bin/apt-get' > /etc/sudoers.d/build \
 && chmod 440 /etc/sudoers.d/build \
 && install -d -o build -g build /src /out

USER build
WORKDIR /src
CMD ["/bin/bash"]
