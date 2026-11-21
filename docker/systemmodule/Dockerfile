# system module image: tlania/pbxmodule + tlania-system, installed as a real
# RPM built from ../../tlania-system/tlania-system.spec and resolved by dnf (no
# --nodeps). The package %post needs MariaDB and the framework databases,
# which only exist after first boot, so tlania-system is installed without
# scriptlets here and tlania-systemmodule-init runs its %pre/%post as a fresh
# install on first boot. Its dependencies (kea, NetworkManager, chrony, ...)
# are installed first WITH their scriptlets (users, sysusers, units), as on a
# real system.
# Build context: a tar stream of the workspace's system/ and
# docker/systemmodule/ made by "make systemmodule" (the workspace
# .dockerignore only sends the earlier layers).
ARG BASE_IMAGE=tlania/pbxmodule:alma10

# ---------- RPM build stage ----------
FROM ${BASE_IMAGE} AS rpms
RUN dnf -y install rpm-build && dnf clean all
COPY system /src/system
# SPEC_SED: optional sed expression applied to a copy of the spec, only to try
# a packaging fix before it lands in the repo (empty = build the repo as is).
ARG SPEC_SED=
WORKDIR /rpmbuild
RUN set -e; mkdir -p SOURCES; \
    spec=/src/system/tlania-system.spec; \
    if [ -n "$SPEC_SED" ]; then sed -i "$SPEC_SED" "$spec"; echo "spec patched: $SPEC_SED"; fi; \
    ver=$(rpmspec -q --srpm --qf '%{version}' "$spec"); \
    tar -C /src --exclude=.git --exclude=.github --exclude=system/build --exclude=system/tests \
        --transform "s,^system,tlania-system-$ver," \
        -czf "SOURCES/tlania-system-$ver.tar.gz" system; \
    rpmbuild -bb --define "_topdir /rpmbuild" "$spec"; \
    ls -1 RPMS/noarch

# ---------- runtime stage ----------
FROM ${BASE_IMAGE}
LABEL org.opencontainers.image.title="tlania-systemmodule" \
      org.opencontainers.image.description="Tlania dev/test image: framework + tlaniaPBX + tlania-pbx + tlania-system"
COPY --from=rpms /rpmbuild/RPMS/noarch/ /usr/src/tlania-system/
# 1) the package's hard and weak dependencies, with their scriptlets
#    (strict=False skips Recommends missing on EL10; dnf4); 2) tlania-system itself
#    without scriptlets (run on first boot by tlania-systemmodule-init).
RUN set -e; rpm=$(ls /usr/src/tlania-system/tlania-system-*.noarch.rpm); \
    deps=$( { rpm -qp --requires "$rpm"; rpm -qp --recommends "$rpm"; } \
            | grep -v -e '^rpmlib(' -e '^tlania-' -e '^/' | awk '{print $1}' | sort -u); \
    dnf -y --setopt=strict=False install $deps; \
    dnf -y --setopt=tsflags=noscripts install "$rpm"; \
    dnf clean all
COPY docker/systemmodule/tlania-systemmodule-init /usr/local/sbin/tlania-systemmodule-init
COPY docker/systemmodule/tlania-systemmodule-init.service /etc/systemd/system/tlania-systemmodule-init.service
RUN chmod 755 /usr/local/sbin/tlania-systemmodule-init \
 && systemctl enable tlania-systemmodule-init.service
