# security image: tlania/myextension + tlania-security, installed as a real
# RPM built from ../../tlania-security/tlania-security.spec. Dependencies come from
# AlmaLinux/EPEL 10 and the earlier local layers; the el8 tlania repositories
# are disabled for the dependency install. tlania-reports is not ported yet:
# when it is not installed the RPM goes in with --nodeps (reported by the
# build). Built FROM tlania/reportsmodule (tlania-reports installed normally)
# and with tlania-portknock built from ../../tlania-portknock; dnf resolves the
# security RPM itself (no --nodeps), weak dependencies best-effort. The %pre/%post scriptlets run on first boot (tlania-securitymodule-init).
# Build context: a tar stream of security/ and docker/securitymodule/ made by
# "make securitymodule".
ARG BASE_IMAGE=tlania/reportsmodule:alma10

# ---------- portknock RPM build stage (libpcap-devel is in CRB) ----------
FROM ${BASE_IMAGE} AS pkrpms
RUN dnf -y --disablerepo='tlania*' --enablerepo=crb install rpm-build gcc make libpcap-devel && dnf clean all
COPY portknock /src/portknock
WORKDIR /rpmbuild
RUN set -e; mkdir -p SOURCES; \
    spec=/src/portknock/tlania-portknock.spec; \
    ver=$(rpmspec -q --srpm --qf '%{version}' "$spec"); \
    tar -C /src --exclude=.git --exclude=.github \
        --transform "s,^portknock,tlania-portknock-$ver," \
        -czf "SOURCES/tlania-portknock-$ver.tar.gz" portknock; \
    rpmbuild -bb --define "_topdir /rpmbuild" "$spec"; \
    ls -1 RPMS/x86_64

# ---------- RPM build stage ----------
FROM ${BASE_IMAGE} AS rpms
RUN dnf -y install rpm-build && dnf clean all
COPY security /src/security
WORKDIR /rpmbuild
RUN set -e; mkdir -p SOURCES; \
    spec=/src/security/tlania-security.spec; \
    ver=$(rpmspec -q --srpm --qf '%{version}' "$spec"); \
    tar -C /src --exclude=.git --exclude=.github --exclude=security/build --exclude=security/tests \
        --transform "s,^security,tlania-security-$ver," \
        -czf "SOURCES/tlania-security-$ver.tar.gz" security; \
    rpmbuild -bb --define "_topdir /rpmbuild" "$spec"; \
    ls -1 RPMS/noarch

# ---------- runtime stage ----------
FROM ${BASE_IMAGE}
LABEL org.opencontainers.image.title="tlania-securitymodule" \
      org.opencontainers.image.description="Tlania dev/test image: framework + tlaniaPBX + pbx + system + my_extension + security"
COPY --from=rpms /rpmbuild/RPMS/noarch/ /usr/src/tlania-security/
COPY --from=pkrpms /rpmbuild/RPMS/x86_64/ /usr/src/tlania-portknock/
RUN set -e; dnf -y --disablerepo='tlania*' install /usr/src/tlania-portknock/tlania-portknock-5*.x86_64.rpm; \
    dnf clean all
RUN set -e; rpm=$(ls /usr/src/tlania-security/tlania-security-*.noarch.rpm); \
    rpm -q tlania-reports tlania-portknock; \
    need=$(rpm -qp --requires "$rpm" | grep -v -e '^rpmlib(' -e '^config(' | awk '{print $1}' | sort -u \
           | while read -r r; do rpm -q --whatprovides "$r" >/dev/null 2>&1 || echo "$r"; done); \
    weak=$(rpm -qp --recommends "$rpm" | awk '{print $1}' | sort -u \
           | while read -r r; do rpm -q --whatprovides "$r" >/dev/null 2>&1 || echo "$r"; done); \
    echo "unsatisfied Requires: $need"; echo "unsatisfied Recommends: $weak"; \
    if [ -n "$need" ]; then dnf -y --disablerepo='tlania*' install $need; fi; \
    if [ -n "$weak" ]; then dnf -y --disablerepo='tlania*' --setopt=strict=False install $weak || true; fi; \
    dnf -y --disablerepo='tlania*' --setopt=tsflags=noscripts install "$rpm"; \
    echo "certbot installed?"; rpm -q certbot python3-certbot-apache || true; \
    dnf clean all
COPY docker/securitymodule/tlania-securitymodule-init /usr/local/sbin/tlania-securitymodule-init
COPY docker/securitymodule/tlania-securitymodule-init.service /etc/systemd/system/tlania-securitymodule-init.service
RUN chmod 755 /usr/local/sbin/tlania-securitymodule-init \
 && systemctl enable tlania-securitymodule-init.service
