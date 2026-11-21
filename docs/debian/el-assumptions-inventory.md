# Inventory of EL/RPM assumptions in the Tlania repos (2026-11-21)

Source: read-only explorer over the 22 repos on branch `tlania` (input of plan v3, D22). Paths are relative to the workspace root.

Exclusions: `.git`, the legacy `build/2.5|4.0|5.0|6.0` trees, pear, Smarty, `*/vendor/`, jquery, `.lang/.po` files and `%changelog`.

Kinds used below: **pkg** = spec scriptlet or header, **run** = runs on the installed system, **test**, **doc**, **ci**, **iso/docker** = installer or test stack.

**Overall:** the PHP GUI and AGI code is mostly portable. Most of the EL assumptions sit in the spec scriptlets, about a dozen root helpers and config drop-ins, the installer, CI, and the ~25 tests that check packaging. Debian 13 helps in three places: it ships PHP 8.4, MariaDB 11.8 and sox/mpg123/flite in main, so the AppStream/EPEL/Remi juggling goes away.

---

## 1. Package manager at runtime

| repo | hits (kind) |
|---|---|
| tlania-system | 86 (run 21, pkg 6, test 44) |
| tlania-framework | 50 (run 6, pkg 9, test 21) |
| tlaniaPBX | 162 (run 6, mostly doc/test) |
| tlania-release | 38 (pkg 10, run 3) |
| tlania-distro | 840 (iso 88, docker 170, doc 484) |
| other 15 components | 19–26 each: the same `rpm -q` line in `%pre` (one in most specs) plus CI and the shared `no_issabel` test |

Key places:
- `tlania-system/setup/usr/share/tlania/privileged/ryum:38` runs `/usr/bin/dnf` for check-update, list, install and update.
- `.../privileged/betachannel:34` runs `dnf config-manager --set-enabled|--set-disabled`. The GUI calls it from `tlania-system/modules/betachannel/libs/TlaniaBetaChannel.class.php:37-47`.
- `.../privileged/repoconfig:27` edits `/etc/yum.repos.d/`. Neither ryum nor repoconfig has a GUI caller; only tests use them.
- `tlania-system/modules/backup_restore/index.php:800` uses `rpm -q --queryformat` to record package versions in backups. `.../privileged/hardware_detector:155` runs `rpm -q mISDN`.
- `tlania-framework/framework/html/modules/_tlaniautils/libs/tlaniautils.lib.php:67` runs `rpm -qa` for the "About / versions" panel (package classes at :55-65).
- `tlania-framework/framework/html/libs/misc.lib.php:659` handles `.rpmsave` database recovery.
- `tlania-framework/tlania-framework.spec`:
  - `:180,255-259` install `tlania-add-yum-exclude`, delete `elastix.repo` and edit `CentOS-Base.repo`.
  - `:280` `rpm -q tlania` decides install vs. update for dbprocess.
- Every module spec's `%pre` writes `rpm -q --queryformat … > preversion_<mod>.info`, for example `tlania-pbx.spec:127` and `tlania-system.spec:133`.
- `tlaniaPBX/framework/amp_conf/htdocs/admin/page.modules.php:15,1235` and `libtlaniapbx.install.php:1387` show the text "modules are updated with dnf".
- `tlania-release/src/tlania.repo:8-29` uses `$releasever`, an `el10` baseurl and an `/etc/pki/rpm-gpg` key.

## 2. Service and unit names

| repo | run | pkg | test |
|---|---|---|---|
| tlania-system | 52 | 7 | 58 |
| tlania-firstboot | 34 | 3 | 52 |
| tlaniaPBX | 30 | 7 | 38 |
| tlania-framework | 27 | 42 | 13 |
| tlania-security | 24 | – | 61 |
| tlania-pbx | 11 | 8 | 1 |
| tlania-email_admin | 9 | 9 | 35 |
| tlania-endpointconfig2 | 7 | 5 | 8 |

Key places:
- `tlania-system/.../privileged/rchkconfig:39-49` hard-codes a map that includes `'httpd' => 'httpd.service'` and `'mysqld' => 'mariadb.service'`.
- `tlania-framework/additionals/etc/sudoers` allows `/sbin/service generic-cloexec …` and `/sbin/service tlaniadialer …`. This needs `initscripts-service`, which the framework spec pulls in (`tlania-framework.spec:15`).
- `tlania-system/.../privileged/dhcpconfig:47` uses `kea-dhcp4.service`. Debian's unit is `kea-dhcp4-server.service`.
- `tlania-system/setup/paloSantoNetwork.class.php:33` and the netconfig helper use `nmcli`, and the spec requires NetworkManager (`tlania-system.spec:58-59`). A Debian netinst server uses ifupdown by default.
- `tlania-firstboot/generate_self_signed.sh:30` runs `systemctl restart httpd`. `tlania-firstboot/tlania-firstboot.service:13-14` and `tlania-asterisk/sources/asterisk.service:3` order after `mariadb.service`.
- `tlania-endpointconfig2.spec`: `tftp.socket`/`tftp.service` and a drop-in `setup/etc/systemd/tftp.service.d/`. Debian uses tftpd-hpa with `/etc/default/tftpd-hpa`.
- `tlania-pbx.spec:30,156-159` requires vsftpd and edits `/etc/vsftpd/vsftpd.conf` (Debian: `/etc/vsftpd.conf`). `tlania-pbx/setup/etc/systemd/system/festival.service` is its own unit.
- `tlania-security/.../privileged/fwconfig:1140-1152` checks for and disables `firewalld.service`.
- `tlania-framework.spec:250-251,370-371` enables mariadb, httpd and php-fpm.

## 3. Paths that differ on Debian

| repo | run | pkg | test |
|---|---|---|---|
| tlania-framework | 11 | 39 | 15 |
| tlaniaPBX | 27 | 4 | 44 |
| tlania-system | 19 | – | 9 |
| tlania-endpointconfig2 | 8 | 18 | 7 |
| tlania-firstboot | 14 | 2 | 6 |
| tlania-security | 13 | 1 | 17 |
| tlania-email_admin | 4 | 2 | 9 |
| tlania-prosody-auth | 4 | – | 4 |
| tlania-packetbl | 3 | 2 | 2 |
| tlania-geoip | 2 | 2 | 6 |
| tlania-storage | 1 | 1 | 4 |

Key places:
- **httpd config:** files installed to `/etc/httpd/conf.d/` by framework (`tlania.conf`, `tlania-htaccess.conf`), pbx (`wstunnel-asterisk.conf`), email_admin (`zz-tlania-webmail.conf`) and endpointconfig2. Debian needs `/etc/apache2/conf-available` plus `a2enconf`.
- **PHP config:** `/etc/php.d/tlania.ini` and `timezone.ini` (`tlania-framework.spec:142,154,327,355`; `tlania-system/.../privileged/dateconfig:51`). The php-fpm pool `/etc/php-fpm.d/www.conf` is edited with sed (`tlania-framework.spec:364-368,428-431`). Debian: `/etc/php/8.4/{fpm,cli}/conf.d`, `/etc/php/8.4/fpm/pool.d/www.conf`.
- **TLS:**
  - `/etc/pki/tls/{certs,private}/localhost.*` in `tlania-firstboot/generate_self_signed.sh:6-17` and `tlania-security/.../privileged/ssl_certbot:48-54`. ssl_certbot also targets `/etc/httpd/conf.d/ssl.conf`, and `sec_letsencrypt/index.php:39` reads that same file.
  - `/etc/pki/prosody/tlania.*` in `tlania-prosody-auth/setup/etc/prosody/conf.d/tlania.cfg.lua:16-17`.
  - `/etc/pki/rpm-gpg` in tlania-release.
- **`/usr/libexec`:** tlaniapbx (`tlaniaPBX/framework/install_amp:24`), `tlania-firstboot.service:20-21`, `tlania-f2b-nft`, the portknock launcher, geoip and storage. Debian policy prefers `/usr/lib/<pkg>`, but the path works as is.
- **`/usr/lib64/asterisk/modules`:** `tlania-system/.../backupengine:2804`, `tlania-firstboot/tlania-admin-passwords:1420`, `tlania-security/.../anonymoussip:48`, `tlania-asterisk.spec:4,154`. Several of these fall back to `/usr/lib`. `libtlaniapbx.install.php:1476,1484` looks for `libmaodbc.so` and the MariaDB socket path.
- **SASL and Cyrus:** `/etc/sasl2/sasldb2` in `tlania-email_admin/.../privileged/email_account:215`, `imapd.settings:22` and `backupengine:270,2984`. Debian's default is `/etc/sasldb2`. Cyrus data in `/var/spool/imap` and `/var/lib/imap` (`backupengine:297`) is `/var/spool/cyrus` and `/var/lib/cyrus` on Debian.
- **Others:**
  - `/etc/sysconfig/packetbl` (`packetbl.service:9`; spec :80) and `/etc/sysconfig/clock` (`backupengine:1575`).
  - `/tftpboot` (endpointconfig2 spec :111-165; Debian uses `/srv/tftp`).
  - `/var/lib/php/session-asterisk` (`tlania-framework.spec:109`).
  - `/var/log/httpd/error_log` (`tlaniaPBX/framework/amp_conf/bin/tlaniapbx_engine:859`).
  - `/etc/init.d/generic-cloexec` and `/etc/init.d/dahdi` (`tlaniaPBX/dahdiconfig/install.php:182`).
- No hits for `/etc/locale.conf` or `/etc/vconsole.conf`. Time is handled through `timedatectl` (11 hits in tlania-system) and `/etc/localtime`, which also exist on Debian.

## 4. Users and groups

- The web stack runs as `asterisk`. The framework spec sed-patches `User/Group apache` out of `httpd.conf` (`tlania-framework.spec:263-264`) and sets the php-fpm pool `user/group = asterisk` with `listen.acl_users = asterisk,apache` (`:365-366`). `additionals/etc/httpd/conf.d/tlania.conf` sets `User asterisk / Group asterisk`.
- **`apache` group** (Debian: `www-data`):
  - `tlania-asterisk.spec:201-205` and `%triggerin -- httpd-filesystem` (:226) add asterisk to the apache group.
  - `tlania-email_admin/setup/usr/lib/tlania-email/tlania-webmail-config:96,149,179` runs `chown root:apache` and `usermod -a -G apache`.
  - `tlaniaPBX/.../tlaniapbx_conf.class.php:62-63` defaults `AMPDEVUSER/GROUP` to apache.
- **`mail` group:** `tlania-firstboot/tlania-admin-passwords:590` runs `chgrp sasldb mail`; the email sysusers file adds postfix to mail. Cyrus runs as `cyrus:mail` (backupengine:297).
- **asterisk user:** created with `useradd` in `tlania-framework.spec:%pre` (L210-230). `tlania-asterisk/sources/asterisk.sysusers:5` has a fixed uid 990.
- **wheel:** only in the test kickstart (`tlania-distro/iso/test-install.sh:91`).
- The fail2ban jail group names `'apache'` and `'cyrus'` (`tlania-security/setup/installer.php:118`, `TlaniaF2Bservice.class.php:25`) are labels, not users.

## 5. SELinux (replace with AppArmor, or drop)

| repo | pkg | run | test |
|---|---|---|---|
| tlania-framework | 18 | 1 | 10 |
| tlania-endpointconfig2 | 8 | – | 5 |
| tlania-storage | – | 5 | 8 |
| tlania-system | 1 | 4 | 2 |
| tlania-asterisk | 4 | – | 1 |
| tlaniaPBX | – | 2 | 11 |
| tlania-email_admin | – | 1 | – |

What each piece protects:
- **`tlania-framework/additionals/usr/share/tlania/selinux/tlania.cil`**, loaded by `tlania-framework.spec:335-345` and removed at :415-425:
  - lets `httpd_t` connect to php-fpm running as `unconfined_service_t`;
  - lets prosody read `httpd_sys_content_t`;
  - defines a `tlania_f2b_exec_t` type so fail2ban can run `/usr/libexec/tlania-f2b-nft` unconfined;
  - relabels `/usr/bin/php-fpm` and `/usr/bin/asterisk` to `bin_t`, so both run unconfined.
- `tlania-endpointconfig2.spec:161-165,195-196` sets `/tftpboot` to `tftpdir_rw_t`.
- `tlania-asterisk.spec:218-221` runs `restorecon` on the Asterisk directories.
- Runtime `restorecon` calls after rewriting files: `tlania-system/.../netconfig:492`, `tlania-storage/.../storage:180,235,266`, `tlania-webmail-config:99`.
- `tlaniaPBX/framework/install_amp:1621` checks `getenforce`.
- `tlania-distro/iso/lib/guest-checks.sh:15,65` asserts Enforcing and zero AVCs.

On Debian the stock AppArmor profiles don't confine apache2, php-fpm or asterisk, so most of this becomes no-ops guarded by `command -v`. fail2ban and prosody have no default enforced profile either.

## 6. Spec scriptlets → maintainer scripts

| spec | scriptlets | actions |
|---|---|---|
| framework | pre L210, post L240 (112 lines), preun L415 | pre: `rpm -q` preversion, `groupadd`/`useradd asterisk`. post: enable mariadb/httpd, yum repo cleanup, sed on `httpd.conf`, `php.conf`, `www.conf` and `tlania.ini`, random pbxapi key, `tlania-dbprocess` install/update, `sqlite3` version row, SELinux load, PHP timezone ini via timedatectl, httpd restart, session relocation, `tlania-menumerge`, `tlania-admin-passwords --ensure-jwt-secret`. preun: reverts the seds, removes SELinux, dbprocess delete |
| tlaniaPBX | pretrans (Lua) L92, post, posttrans L115 | Lua deletes old `/etc/cron.hourly` file; posttrans runs `install_amp` if Asterisk and MariaDB are running, else touches `/installamp`; then `sip2pjsip --upgrade` and post-install hooks |
| firstboot | post L75, preun, postun, posttrans | enable `tlania-firstboot` and `amportal-reload`, `pending` marker, compat SQL drop into spool by inspecting `/var/lib/mysql`, `cyrususerpwd` in `/etc/tlania.conf`; posttrans drops remote root |
| security | pre, post L143, preun, postun | menumerge, dbprocess, `installer.php` as asterisk, chown/quarantine of `jail.d`, jail.local cleanup, anonymoussip, ssl_certbot asterisk cert, enable tlania-firewall, portknock, fail2ban, fwconfig reload, `fb_client migrate` |
| email_admin | pre, post L139, triggerin roundcubemail, preun | `systemd-sysusers`, menumerge, dbprocess, `installer.php`, `tlania-email-config install/upgrade` (edits `main.cf`, `imapd.conf`, `cyrus.conf`; lmdb maps; sasldb), enable cyrus-imapd, postfix, rsyslog, `tlania-webmail-config` |
| pbx | pre, post L130, preun, postun | menumerge, dbprocess, installer.php, dialplan reload, vsftpd sed, `tlania-menuremove`, festival disable |
| endpointconfig2 | pre, post L133, preun, postun | menumerge, dbprocess, semanage `/tftpboot`, enable `tftp.socket`, reload httpd |
| system, reports, agenda | pre, post, preun | `rpm -q` preversion, menumerge, dbprocess (system also seeds `/etc/dahdi/genconf_parameters` at L151) |
| control-panel, my_extension, extras, storage | post, preun | menumerge, plus installer.php or systemctl |
| prosody-auth | post L53, postun | `Include conf.d` into `prosody.cfg.lua`, self-signed cert in `/etc/pki/prosody`, roster, enable prosody |
| packetbl | post, preun, postun (`%systemd_*`) | jail.local cleanup, RBL off, sed on `/etc/sysconfig/packetbl`, fail2ban reload |
| geoip | post, preun, postun | systemctl (timer) |
| asterisk | pre, post, triggerin httpd-filesystem, preun, postun | sysusers, tmpfiles, restorecon, add to apache group |
| release | `tlania` pre/posttrans | first-install marker in `/var/lib/rpm-state`, then `systemctl preset asterisk` |
| portknock, config_helpers | none / empty | – |

A pattern to plan around: `$1 -eq 1/2` checks plus `preversion.info` correspond to Debian's `configure` with `$2` = old version, so `preinst` doesn't need to store the version.

Distinct Requires that need Debian names (* = Recommends only):

| RPM name | Debian name (verify) |
|---|---|
| httpd, mod_ssl | apache2 (mod_ssl is part of it) |
| php, php-fpm, php-cli, php-pdo, php-mysqlnd, php-xml, php-gd, php-mbstring, php-soap, php-process, php-curl* | php8.4-* names; `php-process` has no package, it is built into php8.4-cli/fpm |
| php-pear | php-pear |
| php-pecl-imap* | php8.4-imap (left core in PHP 8.4; check it exists) |
| php-pecl-geoip* | none |
| php-simplepie* | php-simplepie |
| mariadb-server(-any), mariadb-any, `/usr/bin/mysql` | mariadb-server, mariadb-client |
| mariadb-connector-odbc, unixODBC | odbc-mariadb, unixodbc |
| cronie | cron |
| chrony, at, kea, NetworkManager | same; kea-dhcp4-server for DHCP |
| nftables | nftables |
| fail2ban-server, fail2ban-sendmail | fail2ban |
| cyrus-imapd, cyrus-imapd-utils | cyrus-imapd, cyrus-admin |
| cyrus-sasl, cyrus-sasl-plain, `/usr/sbin/saslpasswd2` | sasl2-bin, libsasl2-modules |
| postfix, postfix-lmdb, rsyslog, roundcubemail*, spamassassin* | postfix, postfix-lmdb, rsyslog, roundcube, spamassassin |
| prosody, lua-dbi | prosody, lua-dbi-mysql |
| vsftpd, tftp-server | vsftpd, tftpd-hpa |
| sox, mpg123, flite*, festival*, picotts*, ghostscript*, libtiff-tools* | sox, mpg123, flite, festival, libttspico-utils, ghostscript, libtiff-tools |
| certbot*, python3-certbot-apache* | certbot, python3-certbot-apache |
| python3-daemon, python3-mysqlclient, python3-paramiko, python3-tempita | python3-daemon, python3-mysqldb, python3-paramiko, python3-tempita |
| perl-libwww-perl, perl-LWP-Protocol-https, perl-URI, perl-Digest-MD5, perl(…)* | libwww-perl, liblwp-protocol-https-perl, liburi-perl, perl, matching lib*-perl |
| sudo, dialog, sqlite, cracklib, kbd, hdparm, lshw, parted, dosfstools, e2fsprogs, rsync, nmap, GeoIP* | similar names (sqlite → sqlite3, cracklib → cracklib-runtime) |
| procps-ng, iproute, iputils, shadow-utils, util-linux, coreutils, device-mapper, systemd-udev, liberation-sans-fonts | procps, iproute2, iputils-ping, passwd, util-linux, coreutils, dmsetup, udev, fonts-liberation |
| policycoreutils(-python-utils) | drop |
| chkconfig, initscripts-service, rpm, dnf, dnf-plugins-core, epel-release | drop or replace with apt / init-system-helpers |

BuildRequires (asterisk, packetbl, portknock, geoip): the matching `*-dev` packages. Note `libnetfilter-queue-dev`, `libldns-dev`, `libdotconf-dev`, `libspandsp-dev`, `liburiparser-dev`, `libsrtp2-dev`, and `systemd-rpm-macros` → `dh-sequence`/debhelper.

## 7. Firewall, network and logs

- **nftables only**, no iptables at runtime (tlania-security run 92, pkg 10, test 128): table `inet tlania` built by `.../privileged/fwconfig`, `tlania-firewall.service`, the fail2ban action `setup/etc/fail2ban/action.d/nftables-tlania.conf` → `/usr/libexec/tlania-f2b-nft`. packetbl adds an nfqueue chain (`packetbl.service:13-17`, `modprobe nfnetlink_queue`). The `iptables.db` SQLite name is a legacy label.
- **firewalld handover:** `tlania-firstboot/tlania-firstboot:17-22,113-139` installs a guard table, loads the rules, then disables firewalld. The kickstart enables firewalld (`tlania.ks:23`) and netinstall uses `firewall-cmd` (`tlania-netinstall.sh:173-175`). Debian 13 has no firewalld by default, so most of this logic can go.
- **Port knock:** `tlania-portknock/udp-portknock.c` (libpcap, logs to `/var/log/udp-portknock.log`), started by `tlania-security/setup/usr/libexec/tlania-portknock-launcher` from `iptables.db`.
- **fail2ban** `setup/etc/fail2ban/jail.d/tlania.conf`: the Tlania jails (asterisk, asterisk-ami, tlania-gui) use `/var/log/asterisk/messages` and `/var/log/tlania/audit.log`. The `sshd`, `postfix`, `postfix-sasl` and `apache-*` jails set no `logpath` and rely on fail2ban's distro paths file (`paths-fedora.conf` here vs `paths-debian.conf` there, where sshd is read from journald). The Debian default should work, but the sshd and postfix jails need retesting.
- **Mail stats** read `/var/log/maillog` (`tlania-email_admin/setup/usr/share/tlania/email/postfix_stats.php:54`; spec :49). Debian 13 has no rsyslog by default and uses `mail.log` when rsyslog is installed. `/var/log/secure` and `/var/log/messages` have no runtime hits.

## 8. DAHDI and telephony hardware

tlaniaPBX has 222 runtime hits (`dahdiconfig/` module: `/etc/dahdi/system.conf`, `/etc/modprobe.d/dahdi.conf`, `/etc/init.d/dahdi` at `install.php:182-230`) and carries `tlaniaPBX/patches/dahdi-3.4.0-modern-kernels/` (kernel patches including one for EL10). tlania-system has 102: `.../privileged/dahdiconfig:39`, `hardware_detector` (`rpm -q mISDN`), `/usr/sbin/switch_wanpipe_media`, backupengine, and the dashboard TelephonyHardware applet. `tlania-framework.spec:44-50` conflicts with `kernel-module-dahdi/wanpipe`. On EL10 DAHDI is optional and unpackaged (`tlania-system.spec:89,148-153`). Debian ships DAHDI as DKMS packages (`dahdi-dkms`, `dahdi`), so this could become supported, but it needs checking.

## 9. OS detection and release strings

- `tlania-framework/framework/html/libs/misc.lib.php:312-321` reads `/etc/centos-release` or `/etc/redhat-release` to choose the theme. On Debian neither exists, so `$output` is undefined (PHP warning).
- `_tlaniautils/libs/tlaniautils.lib.php:31` parses redhat-release; `tlaniaPBX/dashboard/phpsysinfo/distros.ini` is generic.
- Spec conditionals: `%if 0%{?rhel}` in `tlania-framework.spec:13` and `tlania-firstboot.spec:3`.
- `tlania-release.spec:3-4` deliberately leaves `/etc/os-release` alone and writes `/etc/tlania-release` and `/etc/dnf/vars/tlaniarelease`.
- x86_64 assumptions: `tlania-admin-passwords:1420`, the ISO names, `.el10.` globs in `iso/fetch-rpms.sh:54-57`. No `lsb_release` and no runtime os-release parsing.

## 10. Installer and first boot

- **tlania-firstboot:** a systemd unit on tty1 with `ExecCondition --needed` and three markers (`pending`, `firewall-pending`, `/installamp`).
  1. `tlania-admin-passwords` runs the deferred `install_amp` and sets the MariaDB root and admin passwords, either with dialogs or from `/etc/tlania-firstboot.answers` (0600).
  2. It swaps firewalld for the nftables table.
  3. `generate_self_signed.sh` writes the `/etc/pki/tls` localhost certificate and restarts httpd.
  4. `amportal-reload.service`.
- **ISO (`tlania-distro/iso`):** `build-iso.sh` runs in an AlmaLinux container. It verifies the boot ISO, signs the Tlania RPMs, resolves the closure with `dnf --installroot` (@minimal-environment + group tlania + `lists/installer-packages.list` + `pinned-packages.list` with php8.4 and mariadb11.8), checks vendor signatures (AlmaLinux, EPEL, Tlania), runs `createrepo_c` with comps, and builds with `mkksiso` plus an updates.img for branding. `tlania.ks` sets the locale (es_MX, latam keyboard), `selinux --enforcing`, the firewalld ports, enabled services (L24), and in `%post` pins `excludepkgs=php*-8.3.*` and enables CRB. `test-install.sh` and `lib/guest-checks.sh` do QEMU installs and SSH checks. Debian equivalents: simple-cdd/debian-cd with preseed, `reprepro`/`aptly`, apt pinning.
- **netinstall/tlania-netinstall.sh:** checks for AlmaLinux 10, x86_64 and root; imports the pinned key; enables EPEL and CRB; installs tlania-release, group tlania and php8.4; pins PHP; enables services; opens firewalld ports.
- **tlania-release:** `tlania.repo`, `RPM-GPG-KEY-Tlania`, issue/motd, branding, `90-tlania.preset` (`enable asterisk.service`), and the meta package `tlania` that requires the full component set and `epel-release`. Debian: a `sources.list.d` file with `signed-by` and a keyring package, a metapackage, and `deb-systemd-helper` instead of presets.

## 11. CI

- **`.github/workflows/el10.yml`:** `almalinux:10` privileged container, PHP matrix `appstream-8.4` and `remi-8.5`, checks out sibling repos with deploy keys.
- **`.github/ci/el10.sh`:** installs EPEL, CRB and Remi; `dnf builddep`; packs the tree into a tarball; `rpmbuild -bb`; runs `*_test.php|sh`, `check-*.sh`, `test_*.py` and `*_test.lua` as the `ci` user, except entries in `asroot`.
- **Per-repo files:**
  - deps: control-panel `nodejs`, endpointconfig2 `python3-tempita`, framework and tlaniaPBX `logrotate`, prosody-auth `lua`, system `php-pear`.
  - skip: tlaniaPBX only (`tests/real-server/`, `tests/sipp/`).
  - asroot: framework `tests/logrotate_test.sh`, tlaniaPBX `framework/tests/dahdiconfig_hook_test.sh`.
  - asterisk and release use `build.sh` instead.

Tests that check RPM/EL details (test files with hits / total test files):

| repo | count | main files |
|---|---|---|
| tlaniaPBX | 14/82 | `tests/upgrade/rpm_upgrade_test.sh`, `install_amp_posttrans_test.sh` |
| framework | 11/30 | `selinux_policy_test.sh`, `etc_files_owned_test.sh`, `php_timezone_test.sh`, `no_el8_repos_test.sh` |
| system | 5/16 | `packaging_test.sh`, `time_maint_test.php` (repoconfig) |
| reports, pbx, security, firstboot | 4 each | `*packaging_test.sh` |
| email_admin, agenda, control-panel, storage | 3 each | `*packaging_test.sh` |
| asterisk | 2 | `rpm_metadata_test.sh` |
| release | 1 | `rpm_test.sh` |
| packetbl, portknock | 2 each | `check_spec.sh`, `check-packaging.sh` |

The rest of the components have 2 each (packaging test plus `no_external_endpoints`). Most of these read the `.spec` text directly: Release pins, Requires, `%post` content.

## 12. Docker test stack

`tlania-distro/docker/base/Dockerfile`:
- builds `FROM almalinux/10-init` (systemd as PID 1, `CMD /sbin/init`) and installs EPEL, CRB and optionally Remi PHP plus `mariadb11.8`;
- creates the `asterisk` user (uid/gid 5000);
- sed-patches `httpd.conf` and `/etc/php-fpm.d/www.conf`;
- enables httpd, php-fpm and mariadb.

Every layer (framework, tlaniapbx, pbxmodule, …) has an `rpmbuild` stage, then `dnf install` of the noarch RPMs (pbxmodule uses `tsflags=noscripts`), plus `tlania-*-init.service` first-boot units, and masks `dnf-makecache.timer`. The asterisk image builds with `--libdir=/usr/lib64`.

## Compiled code vs noarch

- **Compiled (no BuildArch: noarch):**
  - `tlania-asterisk` (main package; sounds and moh are noarch);
  - `tlania-packetbl` (`packetbl.c`, `pbl_core.c`, autotools; needs libnetfilter_queue and ldns);
  - `tlania-portknock` (`udp-portknock.c`, libpcap);
  - `tlania-geoip` (bundled `geoip-api-c-main` libGeoIP because EL10 has none; `gcc-c++`).
- **Pure noarch:** the other 17 specs.

## Third-party RPMs from EPEL

`iso/lists/` names no EPEL packages directly; they arrive through Requires. Taken from `tlania-distro/docs/baseline/vm-2026-11/closure.txt` (56 EPEL packages), the ones to check on Debian:
- **Exists, different name:** `python3-mysqlclient` (→ python3-mysqldb), `roundcubemail` (→ roundcube), `fail2ban-server`/`fail2ban-sendmail`/`fail2ban-selinux` (→ fail2ban), `lua-dbi` (→ lua-dbi-mysql), `php8.4-sodium` (built into PHP on Debian), `spandsp` (→ libspandsp2), `libdb`, `pie`.
- **Same name, available:** prosody, certbot and python3-certbot-apache, flite, sox, spamassassin, python3-daemon/paramiko/tempita, composer, uriparser.
- **Not in EL10 at all (Remi today), may be missing on Debian:** GeoIP / libGeoIP 1.6 (the closure notes say EL10 ships none) and `php-pecl-geoip`.

---

## Top 15 port risks (highest effort/risk first)

1. **Re-expressing every spec scriptlet as maintainer scripts** (framework %post alone is 112 lines; dbprocess/menumerge/installer.php in 12 specs; Lua pretrans and posttrans install_amp). Evidence: `tlania-framework.spec:240-414`, `tlaniaPBX.spec:92-175`.
2. **Web stack layout:** apache2 conf-available/a2enconf, php8.4-fpm pool sed, `/etc/php/8.4` ini, `www-data` vs `apache` group. Evidence: `tlania-framework.spec:263-267,364-368`; `tlania-webmail-config:96,179`; `tlania-asterisk.spec:201-226`.
3. **Installer rewrite** (mkksiso/kickstart/comps/dnf closure → simple-cdd/preseed and an apt repo). Evidence: `tlania-distro/iso/build-iso.sh:22-37`, `tlania.ks:20-77`.
4. **CI and Docker stack rebuilt around Debian images and dpkg-buildpackage.** Evidence: `.github/ci/el10.sh:32-60`, `docker/base/Dockerfile:1-40`.
5. **About 25 packaging tests that parse `.spec`.** Evidence: `tlania-system/tests/packaging_test.sh`, `tlaniaPBX/tests/upgrade/rpm_upgrade_test.sh`.
6. **Package and update GUI plus helpers built on dnf/rpm** (ryum, betachannel, repoconfig, `rpm -qa` panel, backup manifest). Evidence: `privileged/betachannel:34`, `tlaniautils.lib.php:67`, `backup_restore/index.php:800`.
7. **Cyrus, SASL and Postfix paths and users** (sasldb2 location, `/var/spool/imap` → `/var/spool/cyrus`, imapd/cyrus.conf edits, lmdb maps). Evidence: `email_account:215`, `backupengine:270,297`, `tlania-email-config:4`.
8. **Network config via nmcli** vs Debian ifupdown default (pull NetworkManager in, or rewrite netconfig). Evidence: `paloSantoNetwork.class.php:33`, `tlania-system.spec:58`.
9. **Unit-name map and sudo `/sbin/service`, `/etc/init.d/generic-cloexec`, kea unit name.** Evidence: `rchkconfig:39-49`, `additionals/etc/sudoers`, `dhcpconfig:47`.
10. **TLS paths `/etc/pki/tls` and certbot apache plugin on `/etc/httpd/conf.d/ssl.conf`.** Evidence: `generate_self_signed.sh:6-17`, `ssl_certbot:48-54`, `sec_letsencrypt/index.php:39`.
11. **SELinux removal or AppArmor decision** (CIL module, fcontexts, restorecon calls, guest checks). Evidence: `tlania-framework.spec:329-345`, `tlania.cil`, `guest-checks.sh:15`.
12. **The four compiled packages** need Debian builds; GeoIP is bundled. Evidence: `tlania-geoip.spec:28-53,125`, `tlania-packetbl.spec:21-51`.
13. **Asterisk libdir `/usr/lib64` hard-coded in several places.** Evidence: `tlania-admin-passwords:1420`, `backupengine:2804`, `anonymoussip:48`, `tlania-asterisk.spec:154`.
14. **Log sources** (maillog, httpd error_log, fail2ban default paths with journald). Evidence: `postfix_stats.php:54`, `tlaniapbx_engine:859`, `jail.d/tlania.conf:83-99`.
15. **OS detection and release metadata** (redhat-release theme selection, `/etc/dnf/vars`, preset file, firewalld handover in firstboot). Evidence: `misc.lib.php:312-321`, `tlania-release.spec:100-131`, `tlania-firstboot:17-22`.
