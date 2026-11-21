# endpointconfig image: issabel/emailmodule + issabel-endpointconfig2 (Endpoint
# Configurator: phone provisioning through TFTP, network scan with nmap,
# Python 3 configuration engine), installed as a real RPM built from
# ../../endpointconfig2/issabel-endpointconfig2.spec and resolved by dnf (no
# --nodeps); the el8 issabel repositories are disabled and the build fails if
# any el8 package is present. Its %post needs the framework databases
# (menu.db, acl.db) and MariaDB, which only exist after first boot, so the RPM
# is installed without scriptlets here and issabel-endpointconfig-init runs its
# %pre/%post as a fresh install on first boot (that %post also creates the
# endpointconfig MariaDB schema and enables tftp.socket). Its dependencies
# (nmap, tftp-server, python3-daemon/-mysqlclient/-paramiko/-tempita from
# EPEL) are installed WITH their scriptlets. issabel-agenda (phonesrv uses its
# address book libraries; Requires issabel-agenda >= 5.0.0-5) is rebuilt here
# from ../agenda and upgraded in place without scriptlets when it is newer than
# the one in the agendamodule layer (issabel-agendamodule-init then runs the
# installed %post on first boot), so the agenda and email layers need no
# rebuild. dnf runs with --refresh because the base image metadata can be stale
# after an AlmaLinux minor release.
# Build context: a tar stream of the workspace's endpointconfig2/, agenda/ and
# docker/endpointconfig/ made by "make endpointconfig".
ARG BASE_IMAGE=issabel/emailmodule:alma10

# ---------- endpointconfig2 RPM build stage ----------
FROM ${BASE_IMAGE} AS rpms
RUN dnf -y --refresh --disablerepo='issabel*' install rpm-build unzip systemd-rpm-macros && dnf clean all
COPY endpointconfig2 /src/endpointconfig2
WORKDIR /rpmbuild
RUN set -e; mkdir -p SOURCES; \
    spec=/src/endpointconfig2/issabel-endpointconfig2.spec; \
    ver=$(rpmspec -q --srpm --qf '%{version}' "$spec"); \
    tar -C /src --exclude=.git --exclude=.github --exclude=endpointconfig2/build --exclude=endpointconfig2/tests \
        --transform "s,^endpointconfig2,issabel-endpointconfig2-$ver," \
        -czf "SOURCES/issabel-endpointconfig2-$ver.tar.gz" endpointconfig2; \
    rpmbuild -bb --define "_topdir /rpmbuild" "$spec"; \
    ls -1 RPMS/noarch

# ---------- agenda RPM build stage ----------
FROM ${BASE_IMAGE} AS agendarpms
RUN dnf -y --refresh --disablerepo='issabel*' install rpm-build && dnf clean all
COPY agenda /src/agenda
WORKDIR /rpmbuild
RUN set -e; mkdir -p SOURCES; \
    spec=/src/agenda/issabel-agenda.spec; \
    ver=$(rpmspec -q --srpm --qf '%{version}' "$spec"); \
    tar -C /src --exclude=.git --exclude=.github --exclude=agenda/build --exclude=agenda/tests \
        --transform "s,^agenda,issabel-agenda-$ver," \
        -czf "SOURCES/issabel-agenda-$ver.tar.gz" agenda; \
    rpmbuild -bb --define "_topdir /rpmbuild" "$spec"; \
    ls -1 RPMS/noarch

# ---------- runtime stage ----------
FROM ${BASE_IMAGE}
LABEL org.opencontainers.image.title="issabel-endpointconfig" \
      org.opencontainers.image.description="Issabel dev/test image: framework + issabelPBX + pbx + system + my_extension + reports + security + agenda + email_admin + packetbl + endpointconfig2"
COPY --from=rpms /rpmbuild/RPMS/noarch/ /usr/src/issabel-endpointconfig2/
COPY --from=agendarpms /rpmbuild/RPMS/noarch/ /usr/src/issabel-agenda-upgrade/
# dnf upgrades when the built release is newer and does nothing otherwise
RUN set -e; rpm -q issabel-agenda; \
    dnf -y --refresh --disablerepo='issabel*' --setopt=tsflags=noscripts \
        install /usr/src/issabel-agenda-upgrade/issabel-agenda-*.noarch.rpm; \
    rpm -q issabel-agenda; dnf clean all
RUN set -e; rpm=$(ls /usr/src/issabel-endpointconfig2/issabel-endpointconfig2-*.noarch.rpm); \
    need=$(rpm -qp --requires "$rpm" | grep -v -e '^rpmlib(' -e '^config(' | awk '{print $1}' | sort -u \
           | while read -r r; do rpm -q --whatprovides "$r" >/dev/null 2>&1 || echo "$r"; done); \
    weak=$(rpm -qp --recommends "$rpm" | awk '{print $1}' | sort -u \
           | while read -r r; do rpm -q --whatprovides "$r" >/dev/null 2>&1 || echo "$r"; done); \
    echo "unsatisfied Requires: $need"; echo "unsatisfied Recommends: $weak"; \
    if [ -n "$need" ]; then dnf -y --refresh --disablerepo='issabel*' install $need; fi; \
    if [ -n "$weak" ]; then dnf -y --disablerepo='issabel*' --setopt=strict=False install $weak || true; fi; \
    dnf -y --disablerepo='issabel*' --setopt=tsflags=noscripts install "$rpm"; \
    echo "weak dependencies installed?"; rpm -q php-simplepie policycoreutils-python-utils || true; \
    rpm -q python3-eventlet py-Asterisk xinetd && { echo "obsolete dependency present" >&2; exit 1; } || true; \
    rpm -qa | grep -E '\.el8|el8_' && { echo "el8 package present" >&2; exit 1; } || true; \
    dnf clean all
COPY docker/endpointconfig/issabel-endpointconfig-init /usr/local/sbin/issabel-endpointconfig-init
COPY docker/endpointconfig/issabel-endpointconfig-init.service /etc/systemd/system/issabel-endpointconfig-init.service
RUN chmod 755 /usr/local/sbin/issabel-endpointconfig-init \
 && systemctl enable issabel-endpointconfig-init.service
