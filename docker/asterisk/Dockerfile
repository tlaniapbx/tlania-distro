# Tlania PBX image: Tlania base + Asterisk built from source.
# Build tlania/base:alma10 first (the Makefile does it); works without buildx.
ARG BASE_IMAGE=tlania/base:alma10

# ---------- build stage ----------
FROM ${BASE_IMAGE} AS build
ARG ASTERISK_VERSION=24.0.0

RUN dnf -y install gcc gcc-c++ make patch bzip2 diffutils file pkgconf-pkg-config python3 \
      libedit-devel jansson-devel libuuid-devel sqlite-devel libxml2-devel openssl-devel \
      ncurses-devel libsrtp-devel speexdsp-devel spandsp-devel libcurl-devel unixODBC-devel \
      uriparser-devel libxslt-devel \
 && dnf clean all

WORKDIR /usr/src
RUN curl -fsSLO https://downloads.asterisk.org/pub/telephony/asterisk/releases/asterisk-${ASTERISK_VERSION}.tar.gz \
 && curl -fsSLO https://downloads.asterisk.org/pub/telephony/asterisk/releases/asterisk-${ASTERISK_VERSION}.sha256 \
 && sha256sum -c asterisk-${ASTERISK_VERSION}.sha256 \
 && tar xzf asterisk-${ASTERISK_VERSION}.tar.gz

WORKDIR /usr/src/asterisk-${ASTERISK_VERSION}
# BUILD_NATIVE off: binaries must not depend on the build host's CPU.
RUN ./configure --libdir=/usr/lib64 --with-pjproject-bundled --with-jansson-bundled=no \
 && make menuselect.makeopts \
 && menuselect/menuselect --disable BUILD_NATIVE \
      --enable app_confbridge --enable app_mixmonitor --enable res_fax --enable res_fax_spandsp \
      --enable cdr_adaptive_odbc --enable res_odbc --enable func_odbc \
      menuselect.makeopts \
 && make -j"$(nproc)" \
 && make install DESTDIR=/stage \
 && mkdir -p /stage/etc/asterisk \
 # /var/run is a symlink to /run on EL10: COPY would replace it with a real
 # directory and break daemons that write /var/run/<name> (kea-dhcp4)
 && if [ -d /stage/var/run ]; then mkdir -p /stage/run && cp -a /stage/var/run/. /stage/run/ && rm -rf /stage/var/run; fi

# ---------- runtime stage ----------
FROM ${BASE_IMAGE}
ARG ASTERISK_VERSION=24.0.0
LABEL org.opencontainers.image.title="tlania-pbx" \
      org.opencontainers.image.description="Tlania dev/test image: AlmaLinux 10 + Asterisk ${ASTERISK_VERSION}"

COPY --from=build /stage/ /
COPY asterisk/config/ /etc/asterisk/
COPY asterisk/asterisk.service /etc/systemd/system/asterisk.service
COPY asterisk/tlania-pbxnet-identify /usr/local/sbin/tlania-pbxnet-identify

RUN ldconfig \
 && mkdir -p /var/lib/asterisk /var/spool/asterisk /var/log/asterisk /var/run/asterisk \
 && chown -R asterisk:asterisk /etc/asterisk /var/lib/asterisk /var/spool/asterisk \
      /var/log/asterisk /var/run/asterisk /usr/lib64/asterisk \
 && systemctl enable asterisk

EXPOSE 5060/udp 10000-10100/udp
