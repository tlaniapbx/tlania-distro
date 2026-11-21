# agenda image: tlania/securitymodule + tlania-agenda, installed as
# a real RPM built from ../../tlania-agenda/tlania-agenda.spec and
# resolved by dnf (no --nodeps); the el8 tlania repositories are disabled. The package %post needs the framework
# databases (menu.db, acl.db), which only exist after first boot, so the RPM
# is installed without scriptlets here and tlania-agendamodule-init runs its
# %post as a fresh install on first boot. Its dependencies are installed
# first WITH their scriptlets.
# Build context: a tar stream of the workspace's agenda/ and
# docker/agendamodule/ made by "make agendamodule".
ARG BASE_IMAGE=tlania/securitymodule:alma10

# ---------- RPM build stage ----------
FROM ${BASE_IMAGE} AS rpms
RUN dnf -y install rpm-build && dnf clean all
COPY agenda /src/agenda
WORKDIR /rpmbuild
RUN set -e; mkdir -p SOURCES; \
    spec=/src/agenda/tlania-agenda.spec; \
    ver=$(rpmspec -q --srpm --qf '%{version}' "$spec"); \
    tar -C /src --exclude=.git --exclude=.github --exclude=agenda/build --exclude=agenda/tests \
        --transform "s,^agenda,tlania-agenda-$ver," \
        -czf "SOURCES/tlania-agenda-$ver.tar.gz" agenda; \
    rpmbuild -bb --define "_topdir /rpmbuild" "$spec"; \
    ls -1 RPMS/noarch

# ---------- runtime stage ----------
FROM ${BASE_IMAGE}
LABEL org.opencontainers.image.title="tlania-agendamodule" \
      org.opencontainers.image.description="Tlania dev/test image: framework + tlaniaPBX + pbx + system + my_extension + reports + security + agenda"
COPY --from=rpms /rpmbuild/RPMS/noarch/ /usr/src/tlania-agenda/
RUN set -e; rpm=$(ls /usr/src/tlania-agenda/tlania-agenda-*.noarch.rpm); \
    need=$(rpm -qp --requires "$rpm" | grep -v -e '^rpmlib(' -e '^config(' | awk '{print $1}' | sort -u \
           | while read -r r; do rpm -q --whatprovides "$r" >/dev/null 2>&1 || echo "$r"; done); \
    weak=$(rpm -qp --recommends "$rpm" | awk '{print $1}' | sort -u \
           | while read -r r; do rpm -q --whatprovides "$r" >/dev/null 2>&1 || echo "$r"; done); \
    echo "unsatisfied Requires: $need"; echo "unsatisfied Recommends: $weak"; \
    if [ -n "$need" ]; then dnf -y --disablerepo='tlania*' install $need; fi; \
    if [ -n "$weak" ]; then dnf -y --disablerepo='tlania*' --setopt=strict=False install $weak || true; fi; \
    dnf -y --disablerepo='tlania*' --setopt=tsflags=noscripts install "$rpm"; \
    rpm -qa | grep -E '\.el8|el8_' && { echo "el8 package present" >&2; exit 1; } || true; \
    dnf clean all
COPY docker/agendamodule/tlania-agendamodule-init /usr/local/sbin/tlania-agendamodule-init
COPY docker/agendamodule/tlania-agendamodule-init.service /etc/systemd/system/tlania-agendamodule-init.service
RUN chmod 755 /usr/local/sbin/tlania-agendamodule-init \
 && systemctl enable tlania-agendamodule-init.service
