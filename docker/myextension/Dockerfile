# my_extension image: tlania/systemmodule + tlania-my_extension, installed as
# a real RPM built from ../../tlania-my_extension/tlania-my_extension.spec and
# resolved by dnf (no --nodeps). The package %post needs the framework
# databases (menu.db, acl.db), which only exist after first boot, so the RPM
# is installed without scriptlets here and tlania-myextension-init runs its
# %post as a fresh install on first boot. Its dependencies are installed
# first WITH their scriptlets.
# Build context: a tar stream of the workspace's my_extension/ and
# docker/myextension/ made by "make myextension".
ARG BASE_IMAGE=tlania/systemmodule:alma10

# ---------- RPM build stage ----------
FROM ${BASE_IMAGE} AS rpms
RUN dnf -y install rpm-build && dnf clean all
COPY my_extension /src/my_extension
WORKDIR /rpmbuild
RUN set -e; mkdir -p SOURCES; \
    spec=/src/my_extension/tlania-my_extension.spec; \
    ver=$(rpmspec -q --srpm --qf '%{version}' "$spec"); \
    tar -C /src --exclude=.git --exclude=.github --exclude=my_extension/build --exclude=my_extension/tests \
        --transform "s,^my_extension,tlania-my_extension-$ver," \
        -czf "SOURCES/tlania-my_extension-$ver.tar.gz" my_extension; \
    rpmbuild -bb --define "_topdir /rpmbuild" "$spec"; \
    ls -1 RPMS/noarch

# ---------- runtime stage ----------
FROM ${BASE_IMAGE}
LABEL org.opencontainers.image.title="tlania-myextension" \
      org.opencontainers.image.description="Tlania dev/test image: framework + tlaniaPBX + pbx + system + my_extension"
COPY --from=rpms /rpmbuild/RPMS/noarch/ /usr/src/tlania-my_extension/
RUN set -e; rpm=$(ls /usr/src/tlania-my_extension/tlania-my_extension-*.noarch.rpm); \
    deps=$( { rpm -qp --requires "$rpm"; rpm -qp --recommends "$rpm"; } \
            | grep -v -e '^rpmlib(' -e '^tlania' -e '^/' | awk '{print $1}' | sort -u); \
    dnf -y --setopt=strict=False install $deps; \
    dnf -y --setopt=tsflags=noscripts install "$rpm"; \
    dnf clean all
COPY docker/myextension/tlania-myextension-init /usr/local/sbin/tlania-myextension-init
COPY docker/myextension/tlania-myextension-init.service /etc/systemd/system/tlania-myextension-init.service
RUN chmod 755 /usr/local/sbin/tlania-myextension-init \
 && systemctl enable tlania-myextension-init.service
