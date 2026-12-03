# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# Generador de llamadas SIPp para pruebas. Debian 13 no incluye un paquete sipp, así que se compila
# a partir de la etiqueta de release upstream.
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
# uac_pcap reproduce pcap/g711a.pcap relativo al directorio de trabajo.
WORKDIR /usr/share/sipp
# Hace fallar la compilación cuando falta una biblioteca compartida en la etapa de ejecución.
RUN ! ldd /usr/local/bin/sipp | grep -q 'not found' && sipp -v 2>&1 | grep -q 'SIPp v'
ENTRYPOINT ["sipp"]
