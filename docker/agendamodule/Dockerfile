# agenda image: issabel/securitymodule + issabel-agenda, installed as
# a real RPM built from ../../agenda/issabel-agenda.spec and
# resolved by dnf (no --nodeps); the el8 issabel repositories are disabled. The package %post needs the framework
# databases (menu.db, acl.db), which only exist after first boot, so the RPM
# is installed without scriptlets here and issabel-agendamodule-init runs its
# %post as a fresh install on first boot. Its dependencies are installed
# first WITH their scriptlets.
# Build context: a tar stream of the workspace's agenda/ and
# docker/agendamodule/ made by "make agendamodule".
ARG BASE_IMAGE=issabel/securitymodule:alma10

# ---------- RPM build stage ----------
FROM ${BASE_IMAGE} AS rpms
RUN dnf -y install rpm-build && dnf clean all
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
LABEL org.opencontainers.image.title="issabel-agendamodule" \
      org.opencontainers.image.description="Issabel dev/test image: framework + issabelPBX + pbx + system + my_extension + reports + security + agenda"
COPY --from=rpms /rpmbuild/RPMS/noarch/ /usr/src/issabel-agenda/
RUN set -e; rpm=$(ls /usr/src/issabel-agenda/issabel-agenda-*.noarch.rpm); \
    need=$(rpm -qp --requires "$rpm" | grep -v -e '^rpmlib(' -e '^config(' | awk '{print $1}' | sort -u \
           | while read -r r; do rpm -q --whatprovides "$r" >/dev/null 2>&1 || echo "$r"; done); \
    weak=$(rpm -qp --recommends "$rpm" | awk '{print $1}' | sort -u \
           | while read -r r; do rpm -q --whatprovides "$r" >/dev/null 2>&1 || echo "$r"; done); \
    echo "unsatisfied Requires: $need"; echo "unsatisfied Recommends: $weak"; \
    if [ -n "$need" ]; then dnf -y --disablerepo='issabel*' install $need; fi; \
    if [ -n "$weak" ]; then dnf -y --disablerepo='issabel*' --setopt=strict=False install $weak || true; fi; \
    dnf -y --disablerepo='issabel*' --setopt=tsflags=noscripts install "$rpm"; \
    rpm -qa | grep -E '\.el8|el8_' && { echo "el8 package present" >&2; exit 1; } || true; \
    dnf clean all
COPY docker/agendamodule/issabel-agendamodule-init /usr/local/sbin/issabel-agendamodule-init
COPY docker/agendamodule/issabel-agendamodule-init.service /etc/systemd/system/issabel-agendamodule-init.service
RUN chmod 755 /usr/local/sbin/issabel-agendamodule-init \
 && systemctl enable issabel-agendamodule-init.service
