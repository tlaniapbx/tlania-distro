# reports image: tlania/myextension + tlania-reports, installed as
# a real RPM built from ../../tlania-reports/tlania-reports.spec and
# resolved by dnf (no --nodeps). The package %post needs the framework
# databases (menu.db, acl.db), which only exist after first boot, so the RPM
# is installed without scriptlets here and tlania-reportsmodule-init runs its
# %post as a fresh install on first boot. Its dependencies are installed
# first WITH their scriptlets.
# Build context: a tar stream of the workspace's reports/ and
# docker/reportsmodule/ made by "make reportsmodule".
ARG BASE_IMAGE=tlania/myextension:alma10

# ---------- RPM build stage ----------
FROM ${BASE_IMAGE} AS rpms
RUN dnf -y install rpm-build && dnf clean all
COPY reports /src/reports
WORKDIR /rpmbuild
RUN set -e; mkdir -p SOURCES; \
    spec=/src/reports/tlania-reports.spec; \
    ver=$(rpmspec -q --srpm --qf '%{version}' "$spec"); \
    tar -C /src --exclude=.git --exclude=.github --exclude=reports/build --exclude=reports/tests \
        --transform "s,^reports,tlania-reports-$ver," \
        -czf "SOURCES/tlania-reports-$ver.tar.gz" reports; \
    rpmbuild -bb --define "_topdir /rpmbuild" "$spec"; \
    ls -1 RPMS/noarch

# ---------- runtime stage ----------
FROM ${BASE_IMAGE}
LABEL org.opencontainers.image.title="tlania-reportsmodule" \
      org.opencontainers.image.description="Tlania dev/test image: framework + tlaniaPBX + pbx + system + reports"
COPY --from=rpms /rpmbuild/RPMS/noarch/ /usr/src/tlania-reports/
RUN set -e; rpm=$(ls /usr/src/tlania-reports/tlania-reports-*.noarch.rpm); \
    deps=$( { rpm -qp --requires "$rpm"; rpm -qp --recommends "$rpm"; } \
            | grep -v -e '^rpmlib(' -e '^tlania' -e '^/' | awk '{print $1}' | sort -u); \
    dnf -y --setopt=strict=False install $deps; \
    dnf -y --setopt=tsflags=noscripts install "$rpm"; \
    dnf clean all
COPY docker/reportsmodule/tlania-reportsmodule-init /usr/local/sbin/tlania-reportsmodule-init
COPY docker/reportsmodule/tlania-reportsmodule-init.service /etc/systemd/system/tlania-reportsmodule-init.service
RUN chmod 755 /usr/local/sbin/tlania-reportsmodule-init \
 && systemctl enable tlania-reportsmodule-init.service
