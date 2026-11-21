# tlaniaPBX image: tlania/framework + tlaniaPBX, installed as a real RPM
# built from ../../tlaniaPBX/tlaniaPBX.spec and resolved by dnf (no --nodeps).
# install_amp needs a running Asterisk and MariaDB, so it runs on first boot
# from tlania-docker-init (see docker/framework/), not at build time.
# Build context: the Tlania workspace root (see Dockerfile.dockerignore next to this file).
ARG BASE_IMAGE=tlania/framework:alma10

# ---------- RPM build stage ----------
FROM ${BASE_IMAGE} AS rpms
RUN dnf -y install rpm-build && dnf clean all
COPY tlaniaPBX /src/tlaniaPBX
WORKDIR /rpmbuild
RUN set -e; mkdir -p SOURCES; \
    spec=/src/tlaniaPBX/tlaniaPBX.spec; \
    ver=$(rpmspec -q --srpm --qf '%{version}' "$spec"); \
    tar -C /src --exclude=.git --exclude=.github \
        --transform "s,^tlaniaPBX,tlaniaPBX-$ver," \
        -czf "SOURCES/tlaniaPBX-$ver.tar.gz" tlaniaPBX; \
    rpmbuild -bb --define "_topdir /rpmbuild" "$spec"; \
    ls -1 RPMS/noarch

# ---------- runtime stage ----------
FROM ${BASE_IMAGE}
LABEL org.opencontainers.image.title="tlania-tlaniapbx" \
      org.opencontainers.image.description="Tlania dev/test image: framework + tlaniaPBX"
COPY --from=rpms /rpmbuild/RPMS/noarch/ /tmp/rpms/
# %post finds no running Asterisk at build time, skips install_amp and leaves
# /installamp; tlania-docker-init runs install_amp on first boot.
RUN dnf -y install /tmp/rpms/tlaniaPBX-*.rpm \
 && dnf clean all \
 && rm -rf /tmp/rpms
