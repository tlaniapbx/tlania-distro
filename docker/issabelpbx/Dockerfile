# issabelPBX image: issabel/framework + issabelPBX, installed as a real RPM
# built from ../../issabelPBX/issabelPBX.spec and resolved by dnf (no --nodeps).
# install_amp needs a running Asterisk and MariaDB, so it runs on first boot
# from issabel-docker-init (see docker/framework/), not at build time.
# Build context: the PBX workspace root (see ../../.dockerignore).
ARG BASE_IMAGE=issabel/framework:alma10

# ---------- RPM build stage ----------
FROM ${BASE_IMAGE} AS rpms
RUN dnf -y install rpm-build && dnf clean all
COPY tlaniaPBX /src/issabelPBX
WORKDIR /rpmbuild
RUN set -e; mkdir -p SOURCES; \
    spec=/src/issabelPBX/issabelPBX.spec; \
    ver=$(rpmspec -q --srpm --qf '%{version}' "$spec"); \
    tar -C /src --exclude=.git --exclude=.github \
        --transform "s,^issabelPBX,issabelPBX-$ver," \
        -czf "SOURCES/issabelPBX-$ver.tar.gz" issabelPBX; \
    rpmbuild -bb --define "_topdir /rpmbuild" "$spec"; \
    ls -1 RPMS/noarch

# ---------- runtime stage ----------
FROM ${BASE_IMAGE}
LABEL org.opencontainers.image.title="issabel-issabelpbx" \
      org.opencontainers.image.description="Issabel dev/test image: framework + issabelPBX"
COPY --from=rpms /rpmbuild/RPMS/noarch/ /tmp/rpms/
# %post finds no running Asterisk at build time, skips install_amp and leaves
# /installamp; issabel-docker-init runs install_amp on first boot.
RUN dnf -y install /tmp/rpms/issabelPBX-*.rpm \
 && dnf clean all \
 && rm -rf /tmp/rpms
