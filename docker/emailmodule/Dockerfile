# email image: issabel/agendamodule + issabel-email_admin and issabel-packetbl,
# installed as real RPMs built from ../../email_admin/issabel-email_admin.spec
# and ../../packetbl/issabel-packetbl.spec and resolved by dnf (no --nodeps);
# the el8 issabel repositories are disabled and the build fails if any el8
# package is present. issabel-email_admin %post needs the framework databases
# (menu.db, acl.db), which only exist after first boot, so that RPM is
# installed without scriptlets here and issabel-emailmodule-init runs its
# %pre/%post as a fresh install on first boot. Its dependencies (postfix,
# cyrus-imapd, cyrus-sasl, rsyslog...) and issabel-packetbl are installed WITH
# their scriptlets. issabel-firstboot comes from the earlier layers (rebuild
# them with make if ../firstboot changed). issabel-system is rebuilt here from
# ../system and upgraded in place without scriptlets when it is newer than the
# one in the systemmodule layer (issabel-systemmodule-init then runs the new
# %post on first boot): the email restore lives in its backupengine, and the
# earlier layers cannot always be rebuilt (stale dnf metadata in the base
# image after an AlmaLinux minor release). dnf runs with --refresh for the
# same reason.
# Build context: a tar stream of the workspace's email_admin/, packetbl/,
# system/ and docker/emailmodule/ made by "make emailmodule".
ARG BASE_IMAGE=issabel/agendamodule:alma10

# ---------- email_admin RPM build stage ----------
FROM ${BASE_IMAGE} AS rpms
RUN dnf -y --refresh install rpm-build && dnf clean all
COPY email_admin /src/email_admin
WORKDIR /rpmbuild
RUN set -e; mkdir -p SOURCES; \
    spec=/src/email_admin/issabel-email_admin.spec; \
    ver=$(rpmspec -q --srpm --qf '%{version}' "$spec"); \
    tar -C /src --exclude=.git --exclude=.github --exclude=email_admin/build --exclude=email_admin/tests \
        --transform "s,^email_admin,issabel-email_admin-$ver," \
        -czf "SOURCES/issabel-email_admin-$ver.tar.gz" email_admin; \
    rpmbuild -bb --define "_topdir /rpmbuild" "$spec"; \
    ls -1 RPMS/noarch

# ---------- system RPM build stage ----------
FROM ${BASE_IMAGE} AS sysrpms
RUN dnf -y --refresh install rpm-build && dnf clean all
COPY system /src/system
WORKDIR /rpmbuild
RUN set -e; mkdir -p SOURCES; \
    spec=/src/system/issabel-system.spec; \
    ver=$(rpmspec -q --srpm --qf '%{version}' "$spec"); \
    tar -C /src --exclude=.git --exclude=.github --exclude=system/build --exclude=system/tests \
        --transform "s,^system,issabel-system-$ver," \
        -czf "SOURCES/issabel-system-$ver.tar.gz" system; \
    rpmbuild -bb --define "_topdir /rpmbuild" "$spec"; \
    ls -1 RPMS/noarch

# ---------- packetbl RPM build stage (devel packages from CRB/EPEL) ----------
FROM ${BASE_IMAGE} AS pblrpms
RUN dnf -y --refresh --disablerepo='issabel*' --enablerepo=crb install rpm-build gcc make pkgconfig \
        systemd-rpm-macros dotconf-devel libnetfilter_queue-devel libnfnetlink-devel ldns-devel \
 && dnf clean all
COPY packetbl /src/packetbl
WORKDIR /rpmbuild
RUN set -e; mkdir -p SOURCES; \
    spec=/src/packetbl/issabel-packetbl.spec; \
    ver=$(rpmspec -q --srpm --qf '%{version}' "$spec"); \
    tar -C /src --exclude=.git --exclude=.github --exclude=packetbl/build \
        --transform "s,^packetbl,issabel-packetbl-$ver," \
        -czf "SOURCES/issabel-packetbl-$ver.tar.gz" packetbl; \
    rpmbuild -bb --define "_topdir /rpmbuild" "$spec"; \
    ls -1 RPMS/x86_64

# ---------- runtime stage ----------
FROM ${BASE_IMAGE}
LABEL org.opencontainers.image.title="issabel-emailmodule" \
      org.opencontainers.image.description="Issabel dev/test image: framework + issabelPBX + pbx + system + my_extension + reports + security + agenda + email_admin + packetbl"
COPY --from=rpms /rpmbuild/RPMS/noarch/ /usr/src/issabel-email_admin/
COPY --from=pblrpms /rpmbuild/RPMS/x86_64/ /usr/src/issabel-packetbl/
COPY --from=sysrpms /rpmbuild/RPMS/noarch/ /usr/src/issabel-system-upgrade/
# dnf upgrades when the built release is newer and does nothing otherwise
RUN set -e; rpm -q issabel-system; \
    dnf -y --refresh --disablerepo='issabel*' --setopt=tsflags=noscripts \
        install /usr/src/issabel-system-upgrade/issabel-system-*.noarch.rpm; \
    rpm -q issabel-system; dnf clean all
RUN set -e; rpm=$(ls /usr/src/issabel-email_admin/issabel-email_admin-*.noarch.rpm); \
    need=$(rpm -qp --requires "$rpm" | grep -v -e '^rpmlib(' -e '^config(' | awk '{print $1}' | sort -u \
           | while read -r r; do rpm -q --whatprovides "$r" >/dev/null 2>&1 || echo "$r"; done); \
    weak=$(rpm -qp --recommends "$rpm" | awk '{print $1}' | sort -u \
           | while read -r r; do rpm -q --whatprovides "$r" >/dev/null 2>&1 || echo "$r"; done); \
    echo "unsatisfied Requires: $need"; echo "unsatisfied Recommends: $weak"; \
    if [ -n "$need" ]; then dnf -y --refresh --disablerepo='issabel*' install $need; fi; \
    if [ -n "$weak" ]; then dnf -y --disablerepo='issabel*' --setopt=strict=False install $weak || true; fi; \
    dnf -y --disablerepo='issabel*' --setopt=tsflags=noscripts install "$rpm"; \
    dnf -y --disablerepo='issabel*' install /usr/src/issabel-packetbl/issabel-packetbl-[0-9]*.x86_64.rpm; \
    echo "weak dependencies installed?"; rpm -q spamassassin php-pecl-imap || true; \
    rpm -qa | grep -E '\.el8|el8_' && { echo "el8 package present" >&2; exit 1; } || true; \
    dnf clean all
COPY docker/emailmodule/issabel-emailmodule-init /usr/local/sbin/issabel-emailmodule-init
COPY docker/emailmodule/issabel-emailmodule-init.service /etc/systemd/system/issabel-emailmodule-init.service
COPY docker/emailmodule/postfix-docker-nnp.conf /etc/systemd/system/postfix.service.d/docker-nnp.conf
RUN chmod 755 /usr/local/sbin/issabel-emailmodule-init \
 && systemctl enable issabel-emailmodule-init.service
