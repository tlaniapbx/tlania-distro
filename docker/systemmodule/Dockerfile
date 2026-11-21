# system module image: issabel/pbxmodule + issabel-system, installed as a real
# RPM built from ../../system/issabel-system.spec and resolved by dnf (no
# --nodeps). The package %post needs MariaDB and the framework databases,
# which only exist after first boot, so issabel-system is installed without
# scriptlets here and issabel-systemmodule-init runs its %pre/%post as a fresh
# install on first boot. Its dependencies (kea, NetworkManager, chrony, ...)
# are installed first WITH their scriptlets (users, sysusers, units), as on a
# real system.
# Build context: a tar stream of the workspace's system/ and
# docker/systemmodule/ made by "make systemmodule" (the workspace
# .dockerignore only sends the earlier layers).
ARG BASE_IMAGE=issabel/pbxmodule:alma10

# ---------- RPM build stage ----------
FROM ${BASE_IMAGE} AS rpms
RUN dnf -y install rpm-build && dnf clean all
COPY system /src/system
# SPEC_SED: optional sed expression applied to a copy of the spec, only to try
# a packaging fix before it lands in the repo (empty = build the repo as is).
ARG SPEC_SED=
WORKDIR /rpmbuild
RUN set -e; mkdir -p SOURCES; \
    spec=/src/system/issabel-system.spec; \
    if [ -n "$SPEC_SED" ]; then sed -i "$SPEC_SED" "$spec"; echo "spec patched: $SPEC_SED"; fi; \
    ver=$(rpmspec -q --srpm --qf '%{version}' "$spec"); \
    tar -C /src --exclude=.git --exclude=.github --exclude=system/build --exclude=system/tests \
        --transform "s,^system,issabel-system-$ver," \
        -czf "SOURCES/issabel-system-$ver.tar.gz" system; \
    rpmbuild -bb --define "_topdir /rpmbuild" "$spec"; \
    ls -1 RPMS/noarch

# ---------- runtime stage ----------
FROM ${BASE_IMAGE}
LABEL org.opencontainers.image.title="issabel-systemmodule" \
      org.opencontainers.image.description="Issabel dev/test image: framework + issabelPBX + issabel-pbx + issabel-system"
COPY --from=rpms /rpmbuild/RPMS/noarch/ /usr/src/issabel-system/
# 1) the package's hard and weak dependencies, with their scriptlets
#    (strict=False skips Recommends missing on EL10; dnf4); 2) issabel-system itself
#    without scriptlets (run on first boot by issabel-systemmodule-init).
RUN set -e; rpm=$(ls /usr/src/issabel-system/issabel-system-*.noarch.rpm); \
    deps=$( { rpm -qp --requires "$rpm"; rpm -qp --recommends "$rpm"; } \
            | grep -v -e '^rpmlib(' -e '^issabel-' -e '^/' | awk '{print $1}' | sort -u); \
    dnf -y --setopt=strict=False install $deps; \
    dnf -y --setopt=tsflags=noscripts install "$rpm"; \
    dnf clean all
COPY docker/systemmodule/issabel-systemmodule-init /usr/local/sbin/issabel-systemmodule-init
COPY docker/systemmodule/issabel-systemmodule-init.service /etc/systemd/system/issabel-systemmodule-init.service
RUN chmod 755 /usr/local/sbin/issabel-systemmodule-init \
 && systemctl enable issabel-systemmodule-init.service
