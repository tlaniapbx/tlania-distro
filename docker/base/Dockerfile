# Issabel base image: AlmaLinux 10 + systemd + web/DB runtime.
# Every other Issabel image builds FROM this one.
# Pinned to the plain amd64 (x86-64-v3) manifest: the 10.2 tag also lists an
# amd64/v2 variant first, and Docker would pick it. Our target hardware is v3.
FROM docker.io/almalinux/10-init:10.2@sha256:68b2a0e1700f2a2abbbe3f62ae51c1c891019d9b5b9c03d1b17154ce46490866

# PHP source:
#   remi-8.5  (default) newest stable PHP, Remi's modular repo; same package
#             names as the distro (php-fpm, php-cli...), like Issabel 5 used php:remi-7.4.
#   remi-8.4  previous branch from Remi.
#   appstream AlmaLinux's own PHP 8.3 (Red Hat supported, no third-party repo).
ARG PHP_STREAM=remi-8.5
# MariaDB package prefix: "mariadb11.8" = 11.8 LTS stream, "mariadb" = 10.11 base.
ARG MARIADB_PKG=mariadb11.8

RUN dnf -y install epel-release dnf-plugins-core \
 && dnf config-manager --set-enabled crb \
 && case "$PHP_STREAM" in \
      remi-*)    dnf -y install https://rpms.remirepo.net/enterprise/remi-release-10.rpm \
                 && dnf -y module enable "php:${PHP_STREAM}" ;; \
      appstream) ;; \
      *) echo "unknown PHP_STREAM=$PHP_STREAM" >&2; exit 1 ;; \
    esac \
 && dnf -y upgrade \
 && dnf -y install --allowerasing curl libcurl \
 && dnf -y install \
      httpd mod_ssl \
      php-fpm php-cli php-common php-mysqlnd php-pdo php-gd php-xml php-mbstring \
      php-soap php-intl php-process php-sodium php-opcache php-pear \
      ${MARIADB_PKG}-server ${MARIADB_PKG} sqlite \
      sudo dialog cronie procps-ng iproute less which tar gzip findutils \
      unixODBC mariadb-connector-odbc sox lame mpg123 \
      jansson libedit libuuid libxml2 sqlite-libs openssl libsrtp speexdsp spandsp \
      libcurl uriparser libxslt \
 && dnf clean all

# Issabel runs Apache, PHP-FPM and Asterisk as the "asterisk" user (uid 5000).
# PHP-FPM workers run as asterisk, so the pool error_log in /var/log/php-fpm
# (apache:root 0770 from the package) must be writable by them or PHP fatals
# are lost; the pool logs E_ALL there and displays nothing to clients.
RUN groupadd -r -g 5000 asterisk \
 && useradd -r -u 5000 -g asterisk -d /var/lib/asterisk -s /sbin/nologin asterisk \
 && sed -i -e 's/^User apache/User asterisk/' -e 's/^Group apache/Group asterisk/' /etc/httpd/conf/httpd.conf \
 && sed -i -e 's/^user = apache/user = asterisk/' -e 's/^group = apache/group = asterisk/' \
           -e 's/^listen.acl_users = .*/listen.acl_users = asterisk,apache/' /etc/php-fpm.d/www.conf \
 && mkdir -p /var/lib/php/session /var/www/db \
 && chown -R asterisk:asterisk /var/lib/php/session /var/www/db \
 && chown asterisk:asterisk /var/log/php-fpm \
 && printf '%s\n' 'php_admin_value[error_reporting] = E_ALL' 'php_admin_flag[display_errors] = off' >> /etc/php-fpm.d/www.conf \
 && echo '<?php echo "ok php=", PHP_VERSION, "\n";' > /var/www/html/healthz.php \
 && systemctl enable httpd php-fpm mariadb

EXPOSE 80 443
STOPSIGNAL SIGRTMIN+3
CMD ["/sbin/init"]
