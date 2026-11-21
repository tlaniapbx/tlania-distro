# controlpanel image: issabel/smallmodules + issabel-control-panel (the
# Operator Panel, noarch), built as a real RPM from the working tree of
# ../../panel-issabel5 and resolved by dnf (no --nodeps); the el8 issabel
# repositories are disabled and the build fails if any el8 package is
# present. Only unsatisfied Requires/Recommends are installed (with their
# scriptlets); the package itself is installed without scriptlets because its
# %post merges the menu into menu.db and grants the Operator group in acl.db,
# which only exist after first boot. issabel-controlpanel-init runs its
# %pre/%post as a fresh install on first boot (after
# issabel-smallmodules-init). dnf runs with --refresh because the base image
# metadata can be stale after an AlmaLinux minor release.
# issabel-framework is rebuilt here from ../framework and, when newer than the
# one in the earlier layers, upgraded in place without scriptlets (the panel
# requires issabel-framework >= 5.0.0-8, whose only change is the
# flushpackets block in the unmodified %config /etc/httpd/conf.d/issabel.conf):
# rebuilding the whole chain can fail when the base image dnf metadata is stale.
# Build context: a tar stream of the workspace's panel-issabel5/, framework/
# and docker/controlpanel/ made by "make controlpanel".
ARG BASE_IMAGE=issabel/smallmodules:alma10

# ---------- RPM build stage ----------
FROM ${BASE_IMAGE} AS rpms
RUN dnf -y --refresh --disablerepo='issabel*' install rpm-build \
 && dnf clean all
COPY panel-issabel5 /src/panel-issabel5
WORKDIR /rpmbuild
RUN set -e; mkdir -p SOURCES; \
    spec=$(ls /src/panel-issabel5/*.spec); \
    nv=$(rpmspec -q --srpm --qf '%{name}-%{version}' "$spec"); \
    echo "== panel-issabel5: $nv"; \
    tar -C /src --exclude=.git --exclude=.github --exclude=tests \
        --transform "s,^panel-issabel5,$nv," -czf "SOURCES/$nv.tar.gz" panel-issabel5; \
    rpmbuild -bb --define "_topdir /rpmbuild" "$spec"; \
    find RPMS -name '*.rpm' | sort

# ---------- framework RPM build stage ----------
FROM ${BASE_IMAGE} AS fwrpms
RUN dnf -y --refresh --disablerepo='issabel*' install rpm-build && dnf clean all
COPY framework /src/framework
WORKDIR /rpmbuild
RUN set -e; mkdir -p SOURCES; \
    spec=/src/framework/issabel-framework.spec; \
    ver=$(rpmspec -q --srpm --qf '%{version}' "$spec"); \
    tar -C /src --exclude=.git --exclude=.github --exclude=framework/build \
        --transform "s,^framework,issabel-framework-$ver," \
        -czf "SOURCES/issabel-framework-$ver.tar.gz" framework; \
    rpmbuild -bb --define "_topdir /rpmbuild" "$spec"; \
    ls -1 RPMS/noarch

# ---------- runtime stage ----------
FROM ${BASE_IMAGE}
LABEL org.opencontainers.image.title="issabel-controlpanel" \
      org.opencontainers.image.description="Issabel dev/test image: smallmodules layer + issabel-control-panel (Operator Panel)"
COPY --from=rpms /rpmbuild/RPMS/ /usr/src/issabel-controlpanel/
COPY --from=fwrpms /rpmbuild/RPMS/noarch/ /usr/src/issabel-framework-upgrade/
# dnf upgrades when the built release is newer and does nothing otherwise; the
# build fails if issabel.conf was not replaced (a modified %config(noreplace)
# file would be kept as is, with the new one saved as .rpmnew)
RUN set -e; rpm -q issabel-framework; \
    dnf -y --refresh --disablerepo='issabel*' --setopt=tsflags=noscripts \
        install /usr/src/issabel-framework-upgrade/issabel-framework-5*.noarch.rpm; \
    rpm -q issabel-framework; \
    grep -q 'flushpackets=auto' /etc/httpd/conf.d/issabel.conf; \
    dnf clean all
RUN set -e; rpms=$(find /usr/src/issabel-controlpanel -name '*.rpm' | sort); \
    echo "$rpms"; \
    need=$(for p in $rpms; do rpm -qp --requires "$p"; done | grep -v -e '^rpmlib(' -e '^config(' -e '^issabel-control-panel' \
           | awk '{print $1}' | sort -u \
           | while read -r r; do rpm -q --whatprovides "$r" >/dev/null 2>&1 || echo "$r"; done); \
    weak=$(for p in $rpms; do rpm -qp --recommends "$p"; done | awk '{print $1}' | sort -u \
           | while read -r r; do rpm -q --whatprovides "$r" >/dev/null 2>&1 || echo "$r"; done); \
    echo "unsatisfied Requires: $need"; echo "unsatisfied Recommends: $weak"; \
    if [ -n "$need" ]; then dnf -y --refresh --disablerepo='issabel*' install $need; fi; \
    if [ -n "$weak" ]; then dnf -y --disablerepo='issabel*' --setopt=strict=False install $weak || true; fi; \
    dnf -y --disablerepo='issabel*' --setopt=tsflags=noscripts install $rpms; \
    rpm -q issabel-control-panel issabel-pbx issabel-reports issabelPBX issabel-framework; \
    rpm -qa | grep -E '\.el8|el8_' && { echo "el8 package present" >&2; exit 1; } || true; \
    dnf clean all
COPY docker/controlpanel/issabel-controlpanel-init /usr/local/sbin/issabel-controlpanel-init
COPY docker/controlpanel/issabel-controlpanel-init.service /etc/systemd/system/issabel-controlpanel-init.service
RUN chmod 755 /usr/local/sbin/issabel-controlpanel-init \
 && systemctl enable issabel-controlpanel-init.service
