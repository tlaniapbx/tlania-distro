# Dependency closure of the packaged system (T2.7)

Run 2026-11-21 (scratch `/home/desarrollo/tlania-lab/build-phase2/closure/`): fresh `almalinux:10` upgraded to 10.3 (`almalinux-release-10.3-15`), `epel-release-10-9.el10_3`, CRB enabled, **no Remi**. One `dnf --installroot --releasever=10.3 --setopt=install_weak_deps=True install` of: every component RPM built from the Phase 2 commits (19 packages + `issabel-framework-themes-extra`), `tlania-asterisk` 24.0.0-1 with `-moh`, `-sounds-core-en`, `-sounds-core-es`, plus `selinux-policy-targeted` (present on any real install), `mariadb11.8-server` and the `php8.4-*` names (as the kickstart will). Result: **resolves, 785 packages** (`closure.txt`, `NEVRA|repo`): appstream 438, baseos 266, epel 56, crb 2, local 23. (The `--installroot` unpack later failed on `filesystem` `/lib64` — an artefact of `tsflags=noscripts` in an empty root, not a dependency problem; the same set installed and ran in a systemd container, see Phase 2 T2.5 evidence.)

## Blocker found: GeoIP needs Remi

`issabel-geoip` does not resolve without Remi: `nothing provides GeoIP` / `libGeoIP.so.1()(64bit)`. On the VM GeoIP comes from Remi (`GeoIP-1.6.12-15.el10.remi`, vendor tag `#StandWithUkraine`, no `#NoAI`). AlmaLinux 10 and EPEL 10 ship neither `GeoIP` nor `GeoIP-GeoLite-data`. Options for the parent / Phase 8: rebuild GeoIP (legacy libGeoIP 1.6.12, LGPL-2.1) from its Fedora/Remi SRPM into `tlania-repo`, or drop `issabel-geoip` from the ISO set (issabel-security only `Recommends: GeoIP`). Not decided here.

## Packages asked about in T2.7

| Package | EL10.3 + EPEL + CRB | Notes |
|---|---|---|
| kea | kea-3.0.3-1.el10_2 (baseos) | |
| libtiff-tools | 4.6.0-11.el10 (crb) | weak dep of issabelPBX, pulled |
| mariadb-server / 11.8 | mariadb-server 10.11.18 and mariadb11.8-server 11.8.8 (appstream) | components accept either; name 11.8 explicitly (else 10.11) |
| prosody >= 13.0 | 13.0.7-1.el10_4 (epel) | |
| lua-dbi | 0.7.5-1.el10_2 (epel) | |
| fail2ban-server >= 1.1, fail2ban-sendmail | 1.1.0-6.el10_0 (epel) | `fail2ban-selinux` pulled with selinux-policy |
| python3-daemon, -tempita, -paramiko, -mysqlclient | 3.1.0 / 0.6.0 / 3.5.1 / 2.2.4 (epel) | |
| flite | 2.2-10.el10_0 (epel) | weak, pulled |
| spamassassin | 4.0.1-5.el10_0 (epel) | weak, pulled |
| roundcubemail | 1.6.21-1.el10_3 (epel) | weak, pulled |
| certbot | 5.5.0-1.el10_3 (epel) | weak, pulled (with python3-certbot-apache) |
| dotconf | 1.3-37.el10 (appstream) | |
| GeoIP | **not available** | blocker above |
| php-pecl-imap | **not available** (no `php8.4-pecl-imap` either) | weak dep (email_admin, system): absent, documented |
| php-pecl-geoip | **not available** | weak dep (security): absent; VM has Remi `php-rlerdorf-geoip` |

Weak dependencies absent on EL10 stay weak and are simply skipped (no resolve error): `php-simplepie` (endpointconfig2, system), `festival` and `picotts` (issabel-pbx), plus `php-pecl-imap` and `php-pecl-geoip` above.

PHP: the generic names resolve to **PHP 8.3** (`dnf install php-fpm php-cli` picks `php-fpm-8.3.36` by exact name), so installs must name `php8.4-*` (they Provide `php-*`; with them installed every component `Requires: php-*` is satisfied by 8.4 and no 8.3 package enters the closure). `php8.4-sodium` comes from EPEL (8.4.21), the rest from AppStream (8.4.27). `php-pear` 1.10.14 (appstream) works with php8.4-cli. issabelPBX has no `Requires: asterisk` (install_amp checks the running Asterisk), so the `Provides: asterisk` of tlania-asterisk is not exercised by the resolve.

## Comparison with the VM (`packages.txt`, 1225 packages)

Same name in both: 761 (643 identical NEVRA). Differences, every one explained by class:

- **Version only (118):** 19 component packages are the newer Phase 2/3/4 releases (e.g. framework 5.0.0-26 → 27, firstboot 6 → 7, issabelPBX 22 → 23, email_admin 15 → 16, security 17 → 18); 91 `perl-*` lines differ only in how the epoch is printed (`0:` on the VM); 8 are AlmaLinux/EPEL updates published after the VM install (curl/libcurl 8.12.1-9, expat 2.7.3-2.el10_3.8, krb5-libs 1.21.3-11.el10_3.2, kernel-headers 264.17.1, nginx-filesystem, composer 2.11.2, roundcubemail 1.6.21).
- **Only in the closure (24):** `php8.4-*` (17) + `php8.4-pecl-zip`, `gd`, `libzip` (AppStream PHP 8.4 instead of Remi 8.5, D9); `tlania-asterisk` and its 3 noarch subpackages (Asterisk from RPM instead of `make install`, T2.1); `glibc-minimal-langpack` (container base instead of the installer's langpacks).
- **Only on the VM (464):**
  - Remi (28): the PHP 8.5 stack (`php-*-8.5.13`, `php-pecl-zip`, `php-pecl-imap`, `php-rlerdorf-geoip`, `oniguruma5php`, `gd3php`, `libicu78`, `icu-tzdata`, `remi-libzip`, `libc-client`, `remi-release`) — replaced by AppStream 8.4 on fresh installs (the upgraded VM keeps Remi, D9); GeoIP stack (`GeoIP`, `GeoIP-GeoLite-data`, `GeoIP-devel`) — blocker above.
  - EPEL (12): `gsl`, `gsl-devel`, `spandsp-devel`, `uriparser-devel` (build dependencies of the source-built Asterisk); `libaom`, `libavif`, `libdav1d`, `libimagequant`, `libvmaf`, `svt-av1-libs`, `cpuinfo` (image codecs pulled by Remi's `gd3php`; AppStream `gd` does not need them); `epel-release` (on the ISO it comes from `tlania-release`, T8.1).
  - Not packaged by Issabel (1): `issabel-geoip-1.6.12-6` (left out of the resolve, see blocker).
  - AlmaLinux (423): the OS install, not pulled by any component: kernel, firmware, grub2, dracut, NetworkManager-tui, openssh-server, sssd, cockpit, podman/buildah/containers, tuned, firewalld (disabled by first boot anyway), `iptables-nft`/`ipset`, langpacks/hunspell-es, man pages, editors; and 43 `-devel` packages plus autoconf, automake, bison, flex, cmake, libtool, rpm-build, `speexdsp`, `libmaxminddb` (source builds of Asterisk and the components on the VM). The kickstart package list (T9.4) decides the OS part; the build tools must not be on the ISO.

No component dependency is missing from the closure other than GeoIP.
