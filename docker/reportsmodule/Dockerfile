# reports image: issabel/myextension + issabel-reports, installed as
# a real RPM built from ../../reports/issabel-reports.spec and
# resolved by dnf (no --nodeps). The package %post needs the framework
# databases (menu.db, acl.db), which only exist after first boot, so the RPM
# is installed without scriptlets here and issabel-reportsmodule-init runs its
# %post as a fresh install on first boot. Its dependencies are installed
# first WITH their scriptlets.
# Build context: a tar stream of the workspace's reports/ and
# docker/reportsmodule/ made by "make reportsmodule".
ARG BASE_IMAGE=issabel/myextension:alma10

# ---------- RPM build stage ----------
FROM ${BASE_IMAGE} AS rpms
RUN dnf -y install rpm-build && dnf clean all
COPY reports /src/reports
WORKDIR /rpmbuild
RUN set -e; mkdir -p SOURCES; \
    spec=/src/reports/issabel-reports.spec; \
    ver=$(rpmspec -q --srpm --qf '%{version}' "$spec"); \
    tar -C /src --exclude=.git --exclude=.github --exclude=reports/build --exclude=reports/tests \
        --transform "s,^reports,issabel-reports-$ver," \
        -czf "SOURCES/issabel-reports-$ver.tar.gz" reports; \
    rpmbuild -bb --define "_topdir /rpmbuild" "$spec"; \
    ls -1 RPMS/noarch

# ---------- runtime stage ----------
FROM ${BASE_IMAGE}
LABEL org.opencontainers.image.title="issabel-reportsmodule" \
      org.opencontainers.image.description="Issabel dev/test image: framework + issabelPBX + pbx + system + reports"
COPY --from=rpms /rpmbuild/RPMS/noarch/ /usr/src/issabel-reports/
RUN set -e; rpm=$(ls /usr/src/issabel-reports/issabel-reports-*.noarch.rpm); \
    deps=$( { rpm -qp --requires "$rpm"; rpm -qp --recommends "$rpm"; } \
            | grep -v -e '^rpmlib(' -e '^issabel' -e '^/' | awk '{print $1}' | sort -u); \
    dnf -y --setopt=strict=False install $deps; \
    dnf -y --setopt=tsflags=noscripts install "$rpm"; \
    dnf clean all
COPY docker/reportsmodule/issabel-reportsmodule-init /usr/local/sbin/issabel-reportsmodule-init
COPY docker/reportsmodule/issabel-reportsmodule-init.service /etc/systemd/system/issabel-reportsmodule-init.service
RUN chmod 755 /usr/local/sbin/issabel-reportsmodule-init \
 && systemctl enable issabel-reportsmodule-init.service
