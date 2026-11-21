# Issabel framework image: issabel/pbx + issabel-config_helpers + issabel-firstboot
# + issabel-framework, installed as real RPMs built from the repos' own spec
# files and resolved by dnf (no --nodeps).
# Build context: the PBX workspace root (see ../../.dockerignore).
ARG BASE_IMAGE=issabel/pbx:alma10-ast24.0.0

# ---------- RPM build stage ----------
FROM ${BASE_IMAGE} AS rpms
RUN dnf -y install rpm-build && dnf clean all
COPY tlania-config_helpers /src/config_helpers
COPY tlania-firstboot /src/firstboot
COPY tlania-framework /src/framework
WORKDIR /rpmbuild
RUN set -e; mkdir -p SOURCES; \
    for repo in config_helpers firstboot framework; do \
      spec=/src/$repo/issabel-$repo.spec; \
      ver=$(rpmspec -q --srpm --qf '%{version}' "$spec"); \
      tar -C /src --exclude=.git --exclude="$repo/build" \
          --transform "s,^$repo,issabel-$repo-$ver," \
          -czf "SOURCES/issabel-$repo-$ver.tar.gz" "$repo"; \
      rpmbuild -bb --define "_topdir /rpmbuild" "$spec"; \
    done; \
    ls -1 RPMS/noarch

# ---------- runtime stage ----------
FROM ${BASE_IMAGE}
# Dev/test-only credentials, applied on first boot by issabel-docker-init.
ARG ISSABEL_MYSQL_PW=IssabelDev.2026
ARG ISSABEL_ADMIN_PW=IssabelDev.2026

COPY --from=rpms /rpmbuild/RPMS/noarch/ /tmp/rpms/
RUN dnf -y install /tmp/rpms/issabel-config_helpers-*.rpm /tmp/rpms/issabel-firstboot-*.rpm \
      /tmp/rpms/issabel-framework-5*.rpm \
 && dnf clean all \
 && rm -rf /tmp/rpms \
 && systemctl disable issabel-firstboot.service amportal-reload.service

# Non-interactive replacement for the tty2 firstboot dialog.
COPY tlania-distro/docker/framework/issabel-docker-init /usr/local/sbin/issabel-docker-init
COPY tlania-distro/docker/framework/issabel-docker-init.service /etc/systemd/system/issabel-docker-init.service
RUN chmod 755 /usr/local/sbin/issabel-docker-init \
 && printf 'ISSABEL_MYSQL_PW=%s\nISSABEL_ADMIN_PW=%s\n' "$ISSABEL_MYSQL_PW" "$ISSABEL_ADMIN_PW" > /etc/issabel-docker.env \
 && chmod 600 /etc/issabel-docker.env \
 && systemctl enable issabel-docker-init.service \
 && systemctl mask dnf-makecache.timer
