# SIPp call generator for tests (not in EPEL 10, built from source).
FROM docker.io/almalinux:10 AS build
ARG SIPP_VERSION=v3.8.0
RUN dnf -y install epel-release dnf-plugins-core && dnf config-manager --set-enabled crb \
 && dnf -y install gcc-c++ make cmake git ncurses-devel openssl-devel libpcap-devel \
 && dnf clean all
RUN git clone --depth 1 --recurse-submodules --shallow-submodules --branch ${SIPP_VERSION} https://github.com/SIPp/sipp.git /usr/src/sipp
WORKDIR /usr/src/sipp
RUN cmake . -DUSE_SSL=1 -DUSE_PCAP=1 && make -j"$(nproc)"

FROM docker.io/almalinux:10
RUN dnf -y install ncurses-libs openssl-libs libpcap && dnf clean all
COPY --from=build /usr/src/sipp/sipp /usr/local/bin/sipp
COPY --from=build /usr/src/sipp/pcap /usr/share/sipp/pcap
# uac_pcap plays pcap/g711a.pcap relative to the working directory.
WORKDIR /usr/share/sipp
ENTRYPOINT ["sipp"]
