# controlpanel image: tlania/smallmodules + tlania-control-panel (the
# Operator Panel, noarch), built as a real RPM from the working tree of
# ../../tlania-control-panel and resolved by dnf (no --nodeps); the el8 tlania
# repositories are disabled and the build fails if any el8 package is
# present. Only unsatisfied Requires/Recommends are installed (with their
# scriptlets); the package itself is installed without scriptlets because its
# %post merges the menu into menu.db and grants the Operator group in acl.db,
# which only exist after first boot. tlania-controlpanel-init runs its
# %pre/%post as a fresh install on first boot (after
# tlania-smallmodules-init). dnf runs with --refresh because the base image
# metadata can be stale after an AlmaLinux minor release.
# tlania-framework is rebuilt here from ../../tlania-framework and, when newer than the
# one in the earlier layers, upgraded in place without scriptlets (the panel
# requires tlania-framework >= 5.0.0-8, whose only change is the
# flushpackets block in the unmodified %config /etc/httpd/conf.d/tlania.conf):
# rebuilding the whole chain can fail when the base image dnf metadata is stale.
# Build context: a tar stream of the workspace's tlania-control-panel/ (as control-panel/), tlania-framework/ (as framework/)
# and docker/controlpanel/ made by "make controlpanel".
ARG BASE_IMAGE=tlania/smallmodules:alma10

# ---------- RPM build stage ----------
FROM ${BASE_IMAGE} AS rpms
RUN dnf -y --refresh --disablerepo='tlania*' install rpm-build \
 && dnf clean all
COPY control-panel /src/control-panel
WORKDIR /rpmbuild
RUN set -e; mkdir -p SOURCES; \
    spec=$(ls /src/control-panel/*.spec); \
    nv=$(rpmspec -q --srpm --qf '%{name}-%{version}' "$spec"); \
    echo "== control-panel: $nv"; \
    tar -C /src --exclude=.git --exclude=.github --exclude=tests \
        --transform "s,^control-panel,$nv," -czf "SOURCES/$nv.tar.gz" control-panel; \
    rpmbuild -bb --define "_topdir /rpmbuild" "$spec"; \
    find RPMS -name '*.rpm' | sort

# ---------- framework RPM build stage ----------
FROM ${BASE_IMAGE} AS fwrpms
RUN dnf -y --refresh --disablerepo='tlania*' install rpm-build && dnf clean all
COPY framework /src/framework
WORKDIR /rpmbuild
RUN set -e; mkdir -p SOURCES; \
    spec=/src/framework/tlania-framework.spec; \
    ver=$(rpmspec -q --srpm --qf '%{version}' "$spec"); \
    tar -C /src --exclude=.git --exclude=.github --exclude=framework/build \
        --transform "s,^framework,tlania-framework-$ver," \
        -czf "SOURCES/tlania-framework-$ver.tar.gz" framework; \
    rpmbuild -bb --define "_topdir /rpmbuild" "$spec"; \
    ls -1 RPMS/noarch

# ---------- runtime stage ----------
FROM ${BASE_IMAGE}
LABEL org.opencontainers.image.title="tlania-controlpanel" \
      org.opencontainers.image.description="Tlania dev/test image: smallmodules layer + tlania-control-panel (Operator Panel)"
COPY --from=rpms /rpmbuild/RPMS/ /usr/src/tlania-controlpanel/
COPY --from=fwrpms /rpmbuild/RPMS/noarch/ /usr/src/tlania-framework-upgrade/
# dnf upgrades when the built release is newer and does nothing otherwise; the
# build fails if tlania.conf was not replaced (a modified %config(noreplace)
# file would be kept as is, with the new one saved as .rpmnew)
RUN set -e; rpm -q tlania-framework; \
    dnf -y --refresh --disablerepo='tlania*' --setopt=tsflags=noscripts \
        install /usr/src/tlania-framework-upgrade/tlania-framework-5*.noarch.rpm; \
    rpm -q tlania-framework; \
    grep -q 'flushpackets=auto' /etc/httpd/conf.d/tlania.conf; \
    dnf clean all
RUN set -e; rpms=$(find /usr/src/tlania-controlpanel -name '*.rpm' | sort); \
    echo "$rpms"; \
    need=$(for p in $rpms; do rpm -qp --requires "$p"; done | grep -v -e '^rpmlib(' -e '^config(' -e '^tlania-control-panel' \
           | awk '{print $1}' | sort -u \
           | while read -r r; do rpm -q --whatprovides "$r" >/dev/null 2>&1 || echo "$r"; done); \
    weak=$(for p in $rpms; do rpm -qp --recommends "$p"; done | awk '{print $1}' | sort -u \
           | while read -r r; do rpm -q --whatprovides "$r" >/dev/null 2>&1 || echo "$r"; done); \
    echo "unsatisfied Requires: $need"; echo "unsatisfied Recommends: $weak"; \
    if [ -n "$need" ]; then dnf -y --refresh --disablerepo='tlania*' install $need; fi; \
    if [ -n "$weak" ]; then dnf -y --disablerepo='tlania*' --setopt=strict=False install $weak || true; fi; \
    dnf -y --disablerepo='tlania*' --setopt=tsflags=noscripts install $rpms; \
    rpm -q tlania-control-panel tlania-pbx tlania-reports tlaniaPBX tlania-framework; \
    rpm -qa | grep -E '\.el8|el8_' && { echo "el8 package present" >&2; exit 1; } || true; \
    dnf clean all
COPY docker/controlpanel/tlania-controlpanel-init /usr/local/sbin/tlania-controlpanel-init
COPY docker/controlpanel/tlania-controlpanel-init.service /etc/systemd/system/tlania-controlpanel-init.service
RUN chmod 755 /usr/local/sbin/tlania-controlpanel-init \
 && systemctl enable tlania-controlpanel-init.service
