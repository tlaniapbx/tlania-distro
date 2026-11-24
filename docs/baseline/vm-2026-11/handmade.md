# Hand-made changes on the reference VM (T0.2, T0.4, T0.5)

Captured 2026-11-20 on <retired reference VM> (read-only). Raw data: `handmade-raw/` (`owners.txt`, `rpmVa-*.txt`, `unowned.txt`, `diffs/` against the pristine file extracted from the installed package), `selinux-cil/`, `logrotate.txt`.

Classes: (a) written by a package scriptlet or helper (fine, keeps working after the rename if the scriptlet is renamed with it); (b) hand edit that must move into a package (Phase 2 task); (c) installer / firstboot setting; (d) lab-only; (e) defect.

## Config files changed against their package (`rpm -Va`, digest)

| File | Owner package | Change | Written by | Class | Task |
|---|---|---|---|---|---|
| `/etc/httpd/conf/httpd.conf` | httpd-core | `#User apache` / `#Group apache` | framework.spec:258 (`%post` sed) | a | — (rename only) |
| `/etc/httpd/conf.d/php.conf` | php-fpm (Remi) | `#php_value session.save_path` | framework.spec:262 | a | — |
| `/etc/php-fpm.d/www.conf` | php-fpm (Remi) | user/group asterisk, `listen.acl_users = asterisk,apache`, session path `session-asterisk` | framework.spec:359-363 | a | — (check with AppStream php-fpm 8.4: same file name, D9) |
| `/etc/odbc.ini` | unixODBC | DSNs `asterisk`, `MySQL-asteriskcdrdb` | issabelPBX install_amp (issabelPBX.spec:27) | a | T2.5 (install_amp into packages) |
| `/etc/postfix/main.cf` | postfix | inet_interfaces all, lmtp virtual transport, restrictions, `smtp_tls_CAfile =` empty | email_admin `postfix-main.settings` / issabel-email-config | a | — ; `virtual_mailbox_domains = guitest.invalid` is test data (d, removed at T10) |
| `/etc/postfix/master.cf` | postfix | spamfilter pipe, `submission` service | email_admin issabel-email-config / spamconfig | a | — |
| `/etc/sasl2/smtpd.conf` | postfix | auxprop sasldb | issabel-email-config:179-180 | a | — |
| `/etc/imapd.conf` | cyrus-imapd | virtdomains, auxprop, altnamespace, autocreate | email_admin `imapd.settings` | a | — ; `servername/defaultdomain: example.com` = default of the GUI (c: set by the admin) |
| `/etc/cyrus.conf` | cyrus-imapd | `#issabel-disabled:` http/https | email_admin issabel-email-config | a | rename the marker `#issabel-disabled:` (S8, T5.2 map; migration keeps reading the old marker) |
| `/etc/fail2ban/jail.d/issabel.conf` | issabel-security | `ignoreip += <production-pbx> <lab-vm-3>` | security GUI (`fb_client`) | d (lab whitelist set through the GUI) | — |
| `/etc/selinux/targeted/contexts/files/file_contexts.local` | selinux-policy-targeted (libsemanage output) | `/tftpboot(/.*)?` tftpdir_rw_t | endpointconfig2.spec:160 | a | — |
|  |  | `/usr/libexec/issabel-f2b-nft` issabel_f2b_exec_t | framework.spec:337 | a | — |
|  |  | `/usr/bin/php-fpm` bin_t, `/usr/bin/asterisk` bin_t | framework.spec:327-333 `%post` loop (selinux.md:27-31 documents that `%post`) | a | — (tlania-asterisk must keep `/usr/bin/asterisk` at the same path or the rule follows it, T2.1) |
| `/etc/chrony.conf` | chrony | `server _gateway iburst` instead of the pool | Anaconda ("These servers were defined in the installation") | c | kickstart decides NTP (T9.x); nothing to package |
| `/etc/gai.conf` | glibc | IPv4 preference | hand, lab network | d | — |

Non-config file changed: `/var/log/issabel/audit.log` (a log, expected).

## Files owned by no package (411; relevant ones)

| Path | Created by | Class | Task |
|---|---|---|---|
| `/etc/asterisk/*` (219 files, plus `backup/` 14) | Asterisk `make samples` + issabelPBX `install_amp` + generated configs | b | T2.1 (`%config(noreplace)` in tlania-asterisk) and T2.5 |
| `/etc/systemd/system/asterisk.service` | **manual** `install-el10/02-asterisk.md` | b | T2.1 (unit in `/usr/lib/systemd/system`, from the RPM) |
| `/etc/logrotate.d/asterisk` | Asterisk `make install-logrotate`, wrong label | b + e | T2.1 / T2.3 |
| `/usr/lib/systemd/system/issabel-firstboot.service`, `amportal-reload.service` | written by `%post` of firstboot (issabel-firstboot.spec:65-108) instead of shipped | b | T2.6 |
| `/etc/rc.d/rc[2-5].d/S66issabel-firstboot` | firstboot `%post` (chkconfig) | b | T2.6 (drop SysV links) |
| `/etc/sudoers.d/issabel` | framework.spec `%post` (generated, not `%files`) | b | T2.4 (ship as `%config` 0440 or `%ghost`) |
| `/etc/cron.d/vacations` | email_admin `%post` | b | T2.4 |
| `/etc/php.d/timezone.ini` | framework `%post` | b | T2.4 (`%ghost %config(noreplace)`) |
| `/etc/postfix/network_table`, `virtual.lmdb`, `main.cf.issabel-orig` | email_admin `%post` / postmap | a (`.issabel-orig` renamed by S8 map) | T5.2 |
| `/etc/pki/tls/certs/localhost.crt`, `private/localhost.key` | firstboot `generate_self_signed.sh` | c | — |
| `/etc/pki/tls/certs/postfix.pem`, `private/postfix.key` | email_admin config (cert for submission) | a | — |
| `/etc/pki/prosody/issabel.{key,crt}` | prosody-auth `%post` | a | T5.2 (rename to tlania.*, migration moves them) |
| `/etc/sasl2/sasldb2` | email_admin (cyrus-sasl DB) | a | — |
| `/etc/systemd/system/{mysql,mysqld}.service`, `default.target`, `dbus*.service`, `ctrl-alt-del.target`, `*.wants/*` | systemd enable/alias symlinks | a (OS) | — |
| ssh host keys, NetworkManager connections, `/etc/sysconfig/{network,kernel,anaconda}`, `/etc/pki/prosody`… OS state | OS install | c | — |

## Leftovers to delete at T10 (unchanged here)
`/var/www/db/settings.db.bak-*`, `settings_2026Nov18_210350`, `settings.db.bak-dedupe`; test data `virtual_mailbox_domains = guitest.invalid`.

## Findings for Phase 4 (T0.8)
- MariaDB account `root@%` exists (root accepted from any host).
- `/var/www/db` is mode 0777.

## T0.4 SELinux local modules

| Module (priority 400) | Content | Origin | Decision |
|---|---|---|---|
| `issabel` | 20 lines: type `issabel_f2b_exec_t`, fail2ban → unconfined_service_t transition | framework `additionals/usr/share/issabel/selinux/issabel.cil` — identical to the repo (diff without comments: empty) | fold: stays in the package policy; renamed to `tlania` in Phase 6 with migration (T7.5) |
| `extra_binsbin` | filecon `/usr/bin/smartd` fsdaemon_exec_t | **AlmaLinux `selinux-policy-targeted` scriptlet** (its `%posttrans` creates and later removes `active/modules/400/extra_*`) | not ours: leave to the OS, never ship or remove |
| `extra_varrun` | filecon `/run/pasta.pid`, `/run/smartd.pid` | same, `selinux-policy-targeted` | not ours |

The `bin_t` rules for `/usr/bin/php-fpm` and `/usr/bin/asterisk` are already set by framework `%post` (spec:327-333); nothing manual remains in SELinux.

## T0.5 logrotate root cause
1. `/etc/logrotate.d/asterisk` mode 0644 but label `asterisk_etc_t` (expected `etc_t`, `matchpathcon`); policy has no `allow logrotate_t asterisk_etc_t:file read` (sesearch empty) and the denial is dontaudit, so `ausearch` shows nothing. Cause: installed by Asterisk `make install-logrotate` (copied file keeps its source label). → "failed to open config file asterisk: Permiso denegado".
2. `/var/log/asterisk` is 0775 asterisk:asterisk and neither config has `su` → every file in it is skipped ("parent directory has insecure permissions").
3. `issabelpbx.log` is matched twice (`asterisk` glob `*.log` and `issabelpbx.logrotate`) → "duplicate log entry", the second file is skipped.
4. Asterisk's own logs `full`, `messages`, `security` (logger_logfiles_additional.conf) have no `.log` suffix and are never rotated (`full` 29 MB, `messages` 16 MB after 2 days).

Fix for T2.3: tlania-asterisk ships `/etc/logrotate.d/asterisk` (label from policy, `restorecon` in `%post`) with `su asterisk asterisk`, `create 0640 asterisk asterisk`, covering `full messages security queue_log *.log` but excluding `issabelpbx.log` (use explicit names, not `*.log`); `issabelpbx.logrotate` gets `su asterisk asterisk`. Test: `logrotate -d` prints no `error:` and `systemctl start logrotate` exits 0.
