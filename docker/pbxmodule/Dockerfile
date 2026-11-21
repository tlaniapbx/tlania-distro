# pbx module image: issabel/issabelpbx + issabel-pbx, installed as a real RPM
# built from ../../pbx/issabel-pbx.spec and resolved by dnf (no --nodeps).
# The package scriptlets need MariaDB and the issabelPBX database, which only
# exist after first boot (install_amp runs from issabel-docker-init), so the
# RPM is installed without scriptlets here and issabel-pbxmodule-init runs its
# %pre/%post as a fresh install on first boot.
# Build context: a tar stream of the workspace's pbx/ and docker/pbxmodule/
# made by "make pbxmodule" (the workspace .dockerignore only sends the
# earlier layers).
ARG BASE_IMAGE=issabel/issabelpbx:alma10

# ---------- RPM build stage ----------
FROM ${BASE_IMAGE} AS rpms
RUN dnf -y install rpm-build && dnf clean all
COPY pbx /src/pbx
WORKDIR /rpmbuild
RUN set -e; mkdir -p SOURCES; \
    spec=/src/pbx/issabel-pbx.spec; \
    ver=$(rpmspec -q --srpm --qf '%{version}' "$spec"); \
    tar -C /src --exclude=.git --exclude=.github --exclude=pbx/build --exclude=pbx/tests \
        --transform "s,^pbx,issabel-pbx-$ver," \
        -czf "SOURCES/issabel-pbx-$ver.tar.gz" pbx; \
    rpmbuild -bb --define "_topdir /rpmbuild" "$spec"; \
    ls -1 RPMS/noarch

# ---------- runtime stage ----------
FROM ${BASE_IMAGE}
LABEL org.opencontainers.image.title="issabel-pbxmodule" \
      org.opencontainers.image.description="Issabel dev/test image: framework + issabelPBX + issabel-pbx"
COPY --from=rpms /rpmbuild/RPMS/noarch/ /usr/src/issabel-pbx/
# Weak dependencies (Recommends/Suggests: festival, picotts, my_extension,
# system, Perl AGI modules) may be missing on EL10; dnf skips them. noscripts
# also skips the scriptlets of the dependencies pulled in here (test image).
RUN dnf -y --setopt=tsflags=noscripts install /usr/src/issabel-pbx/issabel-pbx-*.noarch.rpm \
 && dnf clean all
COPY docker/pbxmodule/issabel-pbxmodule-init /usr/local/sbin/issabel-pbxmodule-init
COPY docker/pbxmodule/issabel-pbxmodule-init.service /etc/systemd/system/issabel-pbxmodule-init.service
RUN chmod 755 /usr/local/sbin/issabel-pbxmodule-init \
 && systemctl enable issabel-pbxmodule-init.service
