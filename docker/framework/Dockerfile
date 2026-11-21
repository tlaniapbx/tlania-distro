# Tlania framework image: tlania/pbx + tlania-config_helpers + tlania-firstboot
# + tlania-framework, installed as real RPMs built from the repos' own spec
# files and resolved by dnf (no --nodeps).
# Build context: the Tlania workspace root (see Dockerfile.dockerignore next to this file).
ARG BASE_IMAGE=tlania/pbx:alma10-ast24.0.0

# ---------- RPM build stage ----------
FROM ${BASE_IMAGE} AS rpms
RUN dnf -y install rpm-build && dnf clean all
COPY tlania-config_helpers /src/config_helpers
COPY tlania-firstboot /src/firstboot
COPY tlania-framework /src/framework
WORKDIR /rpmbuild
RUN set -e; mkdir -p SOURCES; \
    for repo in config_helpers firstboot framework; do \
      spec=/src/$repo/tlania-$repo.spec; \
      ver=$(rpmspec -q --srpm --qf '%{version}' "$spec"); \
      tar -C /src --exclude=.git --exclude="$repo/build" \
          --transform "s,^$repo,tlania-$repo-$ver," \
          -czf "SOURCES/tlania-$repo-$ver.tar.gz" "$repo"; \
      rpmbuild -bb --define "_topdir /rpmbuild" "$spec"; \
    done; \
    ls -1 RPMS/noarch

# ---------- runtime stage ----------
FROM ${BASE_IMAGE}
# Dev/test-only credentials, applied on first boot by tlania-docker-init.
ARG TLANIA_MYSQL_PW=TlaniaDev.2026
ARG TLANIA_ADMIN_PW=TlaniaDev.2026

COPY --from=rpms /rpmbuild/RPMS/noarch/ /tmp/rpms/
RUN dnf -y install /tmp/rpms/tlania-config_helpers-*.rpm /tmp/rpms/tlania-firstboot-*.rpm \
      /tmp/rpms/tlania-framework-5*.rpm \
 && dnf clean all \
 && rm -rf /tmp/rpms \
 && systemctl disable tlania-firstboot.service amportal-reload.service

# Non-interactive replacement for the tty2 firstboot dialog.
COPY tlania-distro/docker/framework/tlania-docker-init /usr/local/sbin/tlania-docker-init
COPY tlania-distro/docker/framework/tlania-docker-init.service /etc/systemd/system/tlania-docker-init.service
RUN chmod 755 /usr/local/sbin/tlania-docker-init \
 && printf 'TLANIA_MYSQL_PW=%s\nTLANIA_ADMIN_PW=%s\n' "$TLANIA_MYSQL_PW" "$TLANIA_ADMIN_PW" > /etc/tlania-docker.env \
 && chmod 600 /etc/tlania-docker.env \
 && systemctl enable tlania-docker-init.service \
 && systemctl mask dnf-makecache.timer
