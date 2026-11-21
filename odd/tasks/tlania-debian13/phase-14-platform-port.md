# Phase 14 — Platform port of the code (runtime, not packaging)
Index: [../tlania-debian13.md](../tlania-debian13.md) · Specs: S7, S8, S14 · Route: inline + parallel writers per repo group (disjoint repos) · Depends on: Phase 13 exit gate

Objective: the code that runs on an installed system stops assuming EL. Every service name, path, user, package query and log source that differs on Debian 13 goes through one small platform layer with tests; behaviour on the product is unchanged. Packaging is Phase 15: here only files executed at runtime and their tests change.

Source of work: `docs/debian/el-assumptions-inventory.md` §1-§5, §7-§9 (counts and path:line per repo). Rule: test-first per rule changed; the tests run without root and without Debian-only tools (they inject the platform map).

## Entry criteria
- [ ] Phase 13 exit gate (spikes decide the values used below)

## Tasks

### T14.1 Platform layer (tlania-framework)
Risk: item 3 (shared helper consumed by every module)
- [ ] `libs/TlaniaPlatform.class.php` + shell twin `/usr/share/tlania/platform.sh`: service unit names (apache2, php8.4-fpm, mariadb, cron, ssh, kea-dhcp4-server, tftpd-hpa, cyrus-imapd, postfix, fail2ban, chrony, prosody, vsftpd, NetworkManager), config directories (apache conf-available, php conf.d and pool.d, mariadb conf.d), log files, TLS certificate and key paths, sasldb path, Cyrus spool/config dirs, TFTP root, Asterisk module dir, web group; values in one data file `/usr/share/tlania/platform.d/debian13.conf`, overridable for tests
- [ ] No OS sniffing at call sites: `misc.lib.php:312-321` (redhat-release theme pick) and `tlaniautils.lib.php:31` read `/etc/os-release` and `/etc/tlania-release` through the layer
- [ ] Tests: every key resolved; unknown key fails loudly; the data file has no EL value left
- [ ] Verify: framework suite green; source gate green
Evidence:

### T14.2 Package and version queries
Risk: item 3
- [ ] `rpm -q`/`rpm -qa` callers → `dpkg-query -W -f` through the layer: About/versions panel (`tlaniautils.lib.php:55-67`), backup manifest (`backup_restore/index.php:800`), `hardware_detector:155`
- [ ] Privileged helpers `ryum`, `repoconfig`, `betachannel` (dnf) → apt equivalents: `tlania-apt` (update check, list, install, upgrade; noninteractive, `DEBIAN_FRONTEND`, lock handling) and channel switch on the deb822 `tlania.sources` (`Enabled:` field); input validated as untrusted (same threat model as today)
- [ ] `.rpmsave` recovery (`misc.lib.php:659`) → `.dpkg-old`/`.dpkg-dist`; UI texts "modules are updated with dnf" → apt
- [ ] Tests: each helper with a stub `apt-get`/`dpkg-query`; refusal cases kept
Evidence:

### T14.3 Services, sudo and init leftovers
- [ ] `rchkconfig:39-49` map, `dhcpconfig:47`, `generate_self_signed.sh:30`, firstboot/asterisk unit ordering, `fwconfig:1140-1152` (firewalld checks) use the layer
- [ ] `/sbin/service generic-cloexec|tlaniadialer` and `/etc/init.d/*` references in sudoers and code replaced by `systemctl` units or removed when dead (inventory §2); sudoers rules stay as narrow as today
- [ ] Tests: sudoers file parses with `visudo -cf`; no rule widened (diff of the command list reviewed)
Evidence:

### T14.4 Web stack and PHP configuration
Risk: item 2 (who the web code runs as)
- [ ] Config shipped as drop-ins for the layout confirmed in S-WEB: `/etc/apache2/conf-available/tlania*.conf` (framework, pbx wstunnel, webmail, endpointconfig), `/etc/php/8.4/{fpm,cli}/conf.d/90-tlania.ini`, pool `/etc/php/8.4/fpm/pool.d/tlania.conf` (user asterisk, sessions in `/var/lib/php/sessions-tlania`), no sed on files of other packages
- [ ] `apache` group → web group from the layer (`www-data`): `tlania-webmail-config:96,149,179`, `tlaniapbx_conf.class.php:62-63`, asterisk user membership
- [ ] `timezone.ini` writer (`dateconfig:51`) and log readers (`tlaniapbx_engine:859`) use the layer
- [ ] php-imap (not in Debian): dashboard Emails/System applets (`tlania-system/modules/dashboard/applets/{Emails,System}/index.php`) use a socket IMAP client or degrade with a clear message; test without the extension loaded
- [ ] Verify: docker `tlania/base:deb13` + framework files copied in → login, module page, upload, SSE
Evidence:

### T14.5 TLS, mail, SASL, TFTP, FTP paths
- [ ] TLS: `/etc/pki/tls/*` → `/etc/ssl/tlania/` (own directory, key 0640 root:ssl-cert) in `generate_self_signed.sh`, `ssl_certbot`, `sec_letsencrypt`, prosody config; certbot apache plugin target file from the layer
- [ ] Mail: sasldb path, Cyrus dirs, `postfix_stats.php:54` log source (D31), `tlania-email-config` edits written as drop-ins or own generated files where Debian allows, else documented `ucf` handling in Phase 15
- [ ] TFTP root `/srv/tftp` and tftpd-hpa defaults file; vsftpd `/etc/vsftpd.conf`
- [ ] backupengine path map updated (it must still read EL paths from old backups: that reader is migration code, S9)
- [ ] Tests per helper with a fake root
Evidence:

### T14.6 SELinux calls and security helpers
Risk: item 2
- [ ] Runtime `restorecon`/`semanage`/`getenforce` calls (`netconfig:492`, `storage:180,235,266`, `tlania-webmail-config:99`, `install_amp:1621`) guarded by `command -v` + `selinuxenabled`: silent no-op on Debian, unchanged on a system that has SELinux
- [ ] The CIL policy and its loader stay in the tree only on tag `el10-final`; removed from `debian13`
- [ ] Firewall: nftables code unchanged; firstboot's firewalld handover reduced to "if firewalld is active, stop it" (kept for safety)
- [ ] Tests: helpers run on a host without SELinux tools
Evidence:

### T14.7 Asterisk-side paths and DAHDI helpers
- [ ] `/usr/lib64/asterisk/modules` hard-codes (`tlania-admin-passwords:1420`, `backupengine:2804`, `anonymoussip:48`, `libtlaniapbx.install.php:1476,1484`) → layer (value from S-AST/D27)
- [ ] DAHDI helpers (`dahdiconfig`, `hardware_detector`, `/etc/init.d/dahdi`) → systemd unit `dahdi.service` and `dpkg-query`; unchanged behaviour when DAHDI is absent
- [ ] Verify: tlaniaPBX suite green; `install_amp` dry run in the docker base
Evidence:

### T14.8 Differential and regression
- [ ] Per repo: full suite green on PHP 8.4; `php -l`; PHPCompatibility 8.4; source and endpoint gates green after commit
- [ ] Differential check of every CLI helper touched: same stdout/stderr/exit code as `el10-final` when the platform data file is the EL one (kept as a test fixture `platform.d/test-el10.conf`)
- [ ] gentle-ai assess per work-unit commit; T14.1, T14.2, T14.4, T14.6 escalated (items 3/2)
Evidence:

## Exit gate
- [ ] `grep` of the inventory patterns (§1-§5, §7, §9) over runtime files = only the platform data, migration readers and tests
- [ ] All suites green on `debian13`
- [ ] Docker base runs the framework GUI from copied files

## Rollback
`debian13` branches only; `tlania`/`el10-final` untouched.
