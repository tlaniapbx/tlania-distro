# smallmodules image: tlania/endpointconfig + the four small Tlania ports
# tlania-geoip (x86_64: GeoIP country data updater, systemd timer),
# tlania-prosody-auth (noarch: Prosody 13 auth module + shared roster),
# tlania-storage (noarch: USB/SD spool storage) and tlania-extras (noarch:
# Tlania Meet), each built as a real RPM from the working tree of
# ../../tlania-{geoip,prosody-auth,storage,extras} and resolved by dnf (no --nodeps);
# the el8 tlania repositories are disabled and the build fails if any el8
# package is present. Only unsatisfied Requires/Recommends are installed (WITH
# their scriptlets: prosody creates its user here); the four packages
# themselves are installed without scriptlets because storage and extras
# merge menus into the framework databases and prosody-auth reads acl.db,
# which only exist after first boot. tlania-smallmodules-init runs their
# %pre/%post as a fresh install on first boot (after
# tlania-endpointconfig-init). dnf runs with --refresh because the base image
# metadata can be stale after an AlmaLinux minor release.
# Build context: a tar stream of the workspace's geoip/, prosody-auth/,
# storage/, extras/ and docker/smallmodules/ made by "make smallmodules".
ARG BASE_IMAGE=tlania/endpointconfig:alma10

# ---------- RPM build stage ----------
FROM ${BASE_IMAGE} AS rpms
# geoip compiles geoip-csv-to-dat against libGeoIP: gcc-c++ (AppStream) and
# GeoIP-devel (remi-safe).
RUN dnf -y --refresh --disablerepo='tlania*' install rpm-build systemd-rpm-macros gcc-c++ GeoIP-devel \
 && dnf clean all
COPY geoip /src/geoip
COPY prosody-auth /src/prosody-auth
COPY storage /src/storage
COPY extras /src/extras
WORKDIR /rpmbuild
RUN set -e; mkdir -p SOURCES; \
    for repo in geoip prosody-auth storage extras; do \
        spec=$(ls /src/$repo/*.spec); \
        nv=$(rpmspec -q --srpm --qf '%{name}-%{version}' "$spec"); \
        echo "== $repo: $nv"; \
        tar -C /src --exclude=.git --exclude=.github \
            --transform "s,^$repo,$nv," -czf "SOURCES/$nv.tar.gz" "$repo"; \
        rpmbuild -bb --define "_topdir /rpmbuild" "$spec"; \
    done; \
    find RPMS -name '*.rpm' | sort

# ---------- runtime stage ----------
FROM ${BASE_IMAGE}
LABEL org.opencontainers.image.title="tlania-smallmodules" \
      org.opencontainers.image.description="Tlania dev/test image: endpointconfig layer + geoip + prosody-auth + storage + extras"
COPY --from=rpms /rpmbuild/RPMS/ /usr/src/tlania-smallmodules/
RUN set -e; rpms=$(find /usr/src/tlania-smallmodules -name '*.rpm' ! -name '*-debug*' | sort); \
    echo "$rpms"; \
    need=$(for p in $rpms; do rpm -qp --requires "$p"; done | grep -v -e '^rpmlib(' -e '^config(' -e '^tlania-geoip' \
           -e '^tlania-prosody-auth' -e '^tlania-storage' -e '^tlania-extras' | awk '{print $1}' | sort -u \
           | while read -r r; do rpm -q --whatprovides "$r" >/dev/null 2>&1 || echo "$r"; done); \
    weak=$(for p in $rpms; do rpm -qp --recommends "$p"; done | awk '{print $1}' | sort -u \
           | while read -r r; do rpm -q --whatprovides "$r" >/dev/null 2>&1 || echo "$r"; done); \
    echo "unsatisfied Requires: $need"; echo "unsatisfied Recommends: $weak"; \
    if [ -n "$need" ]; then dnf -y --refresh --disablerepo='tlania*' install $need; fi; \
    if [ -n "$weak" ]; then dnf -y --disablerepo='tlania*' --setopt=strict=False install $weak || true; fi; \
    dnf -y --disablerepo='tlania*' --setopt=tsflags=noscripts install $rpms; \
    rpm -q tlania-geoip tlania-prosody-auth tlania-storage tlania-extras prosody lua-dbi GeoIP; \
    rpm -qa | grep -E '\.el8|el8_' && { echo "el8 package present" >&2; exit 1; } || true; \
    dnf clean all
COPY docker/smallmodules/tlania-smallmodules-init /usr/local/sbin/tlania-smallmodules-init
COPY docker/smallmodules/tlania-smallmodules-init.service /etc/systemd/system/tlania-smallmodules-init.service
RUN chmod 755 /usr/local/sbin/tlania-smallmodules-init \
 && systemctl enable tlania-smallmodules-init.service
