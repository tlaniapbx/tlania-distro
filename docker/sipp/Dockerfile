# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# SIPp call generator for tests. Debian 13 does not ship a sipp package, so it is built
# from the upstream release tag.
FROM docker.io/debian:13 AS build
ARG SIPP_VERSION=v3.8.0
RUN apt-get update \
 && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
      ca-certificates g++ make cmake git libncurses-dev libssl-dev libpcap-dev \
 && rm -rf /var/lib/apt/lists/*
RUN git clone --depth 1 --recurse-submodules --shallow-submodules --branch ${SIPP_VERSION} https://github.com/SIPp/sipp.git /usr/src/sipp
WORKDIR /usr/src/sipp
RUN cmake . -DUSE_SSL=1 -DUSE_PCAP=1 && make -j"$(nproc)"

FROM docker.io/debian:13
RUN apt-get update \
 && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
      libncursesw6 libtinfo6 libssl3t64 libpcap0.8t64 \
 && rm -rf /var/lib/apt/lists/*
COPY --from=build /usr/src/sipp/sipp /usr/local/bin/sipp
COPY --from=build /usr/src/sipp/pcap /usr/share/sipp/pcap
# uac_pcap plays pcap/g711a.pcap relative to the working directory.
WORKDIR /usr/share/sipp
# Fails the build when a shared library is missing from the runtime stage.
RUN ! ldd /usr/local/bin/sipp | grep -q 'not found' && sipp -v 2>&1 | grep -q 'SIPp v'
ENTRYPOINT ["sipp"]
