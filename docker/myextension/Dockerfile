# my_extension image: issabel/systemmodule + issabel-my_extension, installed as
# a real RPM built from ../../my_extension/issabel-my_extension.spec and
# resolved by dnf (no --nodeps). The package %post needs the framework
# databases (menu.db, acl.db), which only exist after first boot, so the RPM
# is installed without scriptlets here and issabel-myextension-init runs its
# %post as a fresh install on first boot. Its dependencies are installed
# first WITH their scriptlets.
# Build context: a tar stream of the workspace's my_extension/ and
# docker/myextension/ made by "make myextension".
ARG BASE_IMAGE=issabel/systemmodule:alma10

# ---------- RPM build stage ----------
FROM ${BASE_IMAGE} AS rpms
RUN dnf -y install rpm-build && dnf clean all
COPY my_extension /src/my_extension
WORKDIR /rpmbuild
RUN set -e; mkdir -p SOURCES; \
    spec=/src/my_extension/issabel-my_extension.spec; \
    ver=$(rpmspec -q --srpm --qf '%{version}' "$spec"); \
    tar -C /src --exclude=.git --exclude=.github --exclude=my_extension/build --exclude=my_extension/tests \
        --transform "s,^my_extension,issabel-my_extension-$ver," \
        -czf "SOURCES/issabel-my_extension-$ver.tar.gz" my_extension; \
    rpmbuild -bb --define "_topdir /rpmbuild" "$spec"; \
    ls -1 RPMS/noarch

# ---------- runtime stage ----------
FROM ${BASE_IMAGE}
LABEL org.opencontainers.image.title="issabel-myextension" \
      org.opencontainers.image.description="Issabel dev/test image: framework + issabelPBX + pbx + system + my_extension"
COPY --from=rpms /rpmbuild/RPMS/noarch/ /usr/src/issabel-my_extension/
RUN set -e; rpm=$(ls /usr/src/issabel-my_extension/issabel-my_extension-*.noarch.rpm); \
    deps=$( { rpm -qp --requires "$rpm"; rpm -qp --recommends "$rpm"; } \
            | grep -v -e '^rpmlib(' -e '^issabel' -e '^/' | awk '{print $1}' | sort -u); \
    dnf -y --setopt=strict=False install $deps; \
    dnf -y --setopt=tsflags=noscripts install "$rpm"; \
    dnf clean all
COPY docker/myextension/issabel-myextension-init /usr/local/sbin/issabel-myextension-init
COPY docker/myextension/issabel-myextension-init.service /etc/systemd/system/issabel-myextension-init.service
RUN chmod 755 /usr/local/sbin/issabel-myextension-init \
 && systemctl enable issabel-myextension-init.service
