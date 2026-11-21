# pbx module image: tlania/tlaniapbx + tlania-pbx, installed as a real RPM
# built from ../../tlania-pbx/tlania-pbx.spec and resolved by dnf (no --nodeps).
# The package scriptlets need MariaDB and the tlaniaPBX database, which only
# exist after first boot (install_amp runs from tlania-docker-init), so the
# RPM is installed without scriptlets here and tlania-pbxmodule-init runs its
# %pre/%post as a fresh install on first boot.
# Build context: a tar stream of the workspace's pbx/ and docker/pbxmodule/
# made by "make pbxmodule" (the workspace .dockerignore only sends the
# earlier layers).
ARG BASE_IMAGE=tlania/tlaniapbx:alma10

# ---------- RPM build stage ----------
FROM ${BASE_IMAGE} AS rpms
RUN dnf -y install rpm-build && dnf clean all
COPY pbx /src/pbx
WORKDIR /rpmbuild
RUN set -e; mkdir -p SOURCES; \
    spec=/src/pbx/tlania-pbx.spec; \
    ver=$(rpmspec -q --srpm --qf '%{version}' "$spec"); \
    tar -C /src --exclude=.git --exclude=.github --exclude=pbx/build --exclude=pbx/tests \
        --transform "s,^pbx,tlania-pbx-$ver," \
        -czf "SOURCES/tlania-pbx-$ver.tar.gz" pbx; \
    rpmbuild -bb --define "_topdir /rpmbuild" "$spec"; \
    ls -1 RPMS/noarch

# ---------- runtime stage ----------
FROM ${BASE_IMAGE}
LABEL org.opencontainers.image.title="tlania-pbxmodule" \
      org.opencontainers.image.description="Tlania dev/test image: framework + tlaniaPBX + tlania-pbx"
COPY --from=rpms /rpmbuild/RPMS/noarch/ /usr/src/tlania-pbx/
# Weak dependencies (Recommends/Suggests: festival, picotts, my_extension,
# system, Perl AGI modules) may be missing on EL10; dnf skips them. noscripts
# also skips the scriptlets of the dependencies pulled in here (test image).
RUN dnf -y --setopt=tsflags=noscripts install /usr/src/tlania-pbx/tlania-pbx-*.noarch.rpm \
 && dnf clean all
COPY docker/pbxmodule/tlania-pbxmodule-init /usr/local/sbin/tlania-pbxmodule-init
COPY docker/pbxmodule/tlania-pbxmodule-init.service /etc/systemd/system/tlania-pbxmodule-init.service
RUN chmod 755 /usr/local/sbin/tlania-pbxmodule-init \
 && systemctl enable tlania-pbxmodule-init.service
