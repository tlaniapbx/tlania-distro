# security image: issabel/myextension + issabel-security, installed as a real
# RPM built from ../../security/issabel-security.spec. Dependencies come from
# AlmaLinux/EPEL 10 and the earlier local layers; the el8 issabel repositories
# are disabled for the dependency install. issabel-reports is not ported yet:
# when it is not installed the RPM goes in with --nodeps (reported by the
# build). Built FROM issabel/reportsmodule (issabel-reports installed normally)
# and with issabel-portknock built from ../../portknock; dnf resolves the
# security RPM itself (no --nodeps), weak dependencies best-effort. The %pre/%post scriptlets run on first boot (issabel-securitymodule-init).
# Build context: a tar stream of security/ and docker/securitymodule/ made by
# "make securitymodule".
ARG BASE_IMAGE=issabel/reportsmodule:alma10

# ---------- portknock RPM build stage (libpcap-devel is in CRB) ----------
FROM ${BASE_IMAGE} AS pkrpms
RUN dnf -y --disablerepo='issabel*' --enablerepo=crb install rpm-build gcc make libpcap-devel && dnf clean all
COPY portknock /src/portknock
WORKDIR /rpmbuild
RUN set -e; mkdir -p SOURCES; \
    spec=/src/portknock/issabel-portknock.spec; \
    ver=$(rpmspec -q --srpm --qf '%{version}' "$spec"); \
    tar -C /src --exclude=.git --exclude=.github \
        --transform "s,^portknock,issabel-portknock-$ver," \
        -czf "SOURCES/issabel-portknock-$ver.tar.gz" portknock; \
    rpmbuild -bb --define "_topdir /rpmbuild" "$spec"; \
    ls -1 RPMS/x86_64

# ---------- RPM build stage ----------
FROM ${BASE_IMAGE} AS rpms
RUN dnf -y install rpm-build && dnf clean all
COPY security /src/security
WORKDIR /rpmbuild
RUN set -e; mkdir -p SOURCES; \
    spec=/src/security/issabel-security.spec; \
    ver=$(rpmspec -q --srpm --qf '%{version}' "$spec"); \
    tar -C /src --exclude=.git --exclude=.github --exclude=security/build --exclude=security/tests \
        --transform "s,^security,issabel-security-$ver," \
        -czf "SOURCES/issabel-security-$ver.tar.gz" security; \
    rpmbuild -bb --define "_topdir /rpmbuild" "$spec"; \
    ls -1 RPMS/noarch

# ---------- runtime stage ----------
FROM ${BASE_IMAGE}
LABEL org.opencontainers.image.title="issabel-securitymodule" \
      org.opencontainers.image.description="Issabel dev/test image: framework + issabelPBX + pbx + system + my_extension + security"
COPY --from=rpms /rpmbuild/RPMS/noarch/ /usr/src/issabel-security/
COPY --from=pkrpms /rpmbuild/RPMS/x86_64/ /usr/src/issabel-portknock/
RUN set -e; dnf -y --disablerepo='issabel*' install /usr/src/issabel-portknock/issabel-portknock-5*.x86_64.rpm; \
    dnf clean all
RUN set -e; rpm=$(ls /usr/src/issabel-security/issabel-security-*.noarch.rpm); \
    rpm -q issabel-reports issabel-portknock; \
    need=$(rpm -qp --requires "$rpm" | grep -v -e '^rpmlib(' -e '^config(' | awk '{print $1}' | sort -u \
           | while read -r r; do rpm -q --whatprovides "$r" >/dev/null 2>&1 || echo "$r"; done); \
    weak=$(rpm -qp --recommends "$rpm" | awk '{print $1}' | sort -u \
           | while read -r r; do rpm -q --whatprovides "$r" >/dev/null 2>&1 || echo "$r"; done); \
    echo "unsatisfied Requires: $need"; echo "unsatisfied Recommends: $weak"; \
    if [ -n "$need" ]; then dnf -y --disablerepo='issabel*' install $need; fi; \
    if [ -n "$weak" ]; then dnf -y --disablerepo='issabel*' --setopt=strict=False install $weak || true; fi; \
    dnf -y --disablerepo='issabel*' --setopt=tsflags=noscripts install "$rpm"; \
    echo "certbot installed?"; rpm -q certbot python3-certbot-apache || true; \
    dnf clean all
COPY docker/securitymodule/issabel-securitymodule-init /usr/local/sbin/issabel-securitymodule-init
COPY docker/securitymodule/issabel-securitymodule-init.service /etc/systemd/system/issabel-securitymodule-init.service
RUN chmod 755 /usr/local/sbin/issabel-securitymodule-init \
 && systemctl enable issabel-securitymodule-init.service
