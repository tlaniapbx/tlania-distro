# Phase 0 — Freeze the reference VM
Index: [../tlania-distro.md](../tlania-distro.md) · Specs: S2, S7 · Route: inline (VM read-only except T0.6) · Depends on: plan approval

Objective: record exactly what the installed VM <retired reference VM> is today, so every later phase can prove "same state, new name", and have restore points before anything changes.

## Entry criteria
- [x] Plan approved by the user
- [x] `SSHPASS` available from `/home/desarrollo/tlania-lab/.sshpass` (0600; never in argv, never in this repo)

## Tasks

### T0.1 Capture the package and service baseline
Specs: S7 · Risk: none · Output: `tlania-distro/docs/baseline/vm-2026-11/` (until Phase 1 exists: `PBX/docs/baseline/`)
- [x] `rpm -qa --qf '%{NEVRA}|%{VENDOR}|%{SIGPGP:pgpsig}\n'` → `packages.txt` (expected 1228: 1110 AlmaLinux, 67 EPEL, 28 Remi, 20 unsigned Issabel + remi-release)
- [x] `dnf repolist -v`, `dnf module list --enabled` → `repos.txt`
- [x] `systemctl list-unit-files --state=enabled`, `systemctl list-units --type=service --state=running` → `units.txt`
- [x] `semodule -lfull`, `semanage fcontext -l -C`, `semanage boolean -l -C`, `semanage port -l -C` → `selinux.txt`
- [x] `firewall-cmd --list-all-zones`, `nft list ruleset` (names only, no ban IPs) → `firewall.txt`
- [x] `asterisk -rx 'module show'` (318), `core show version`, `core show settings` → `asterisk.txt`
- [x] `php -v`, `php -m`, `php-fpm -tt` pool user → `php.txt`
- [x] MariaDB: version, `sql_mode`, charset/collation, database list, every table whose name contains `issabel` → `mariadb.txt`
- [x] SQLite: for each `/var/www/db/*.db` the schema and the count of rows containing `issabel` (case-insensitive) per table/column → `sqlite-issabel-rows.txt` (input for T5.1: data rows, not only schema)
- [x] `getent passwd asterisk` (uid/gid 990, group `apache`), ownership of `/etc`, `/var/lib/asterisk`, `/var/www`
- [x] Verify: gitleaks on the baseline folder = 0 findings
Evidence: (2026-11-20 23:50) `PBX/docs/baseline/vm-2026-11/` (12 files). packages.txt 1228 = 1110 AlmaLinux, 67 Fedora/EPEL, 28 Remi (20 tagged `#NoAI`), 20 Issabel component RPMs (17 vendor `(none)`, 3 `Issabel Foundation`: framework, framework-themes-extra, prosody-auth) + 3 gpg-pubkey. Asterisk 24.0.0, **332 modules loaded** (plan said 318: that was the count of module files; T2.2 compares both). PHP 8.5.13. MariaDB 11.8.8, sql_mode STRICT_TRANS_TABLES,ERROR_FOR_DIVISION_BY_ZERO,NO_AUTO_CREATE_USER,NO_ENGINE_SUBSTITUTION, utf8mb4_uca1400_ai_ci; issabel tables: only `asterisk.issabelpbx_log` (0 rows) and `asterisk.issabelpbx_settings` (240) — no `issabelpbx_users*` (D7 list corrected by T5.1); **`root@%` exists** (finding for T0.8/Phase 4). firewalld NOT running: the firewall is the nft table `inet issabel` (sets f2b_v4/v6, whitelist_v4/v6, chains issabel_*, geoip). SQLite rows with "issabel": acl_resource.description 1, meet emailconfig.subject/content 1+1, menu.Name 1, settings.key 2. asterisk uid/gid 990 + group apache; /etc root:root 755; /var/www/db asterisk 0777 (finding for T0.8). Failed unit: logrotate.service (T0.5). gitleaks 8.30.1 (`~/.local/bin`, sha256 checked) `dir vm-2026-11`: no leaks found. MariaDB root password read from /etc/issabel.conf into a 0600 temp file on the VM, removed after use; VM /tmp cleaned.

### T0.2 Classify every hand-made change
Specs: S7 · Risk: none · Output: `baseline/handmade.md`
Already found (2026-11-20): `file_contexts.local`, `chrony.conf`, `odbc.ini`, `httpd.conf`, `conf.d/php.conf`, `php-fpm.d/www.conf`, `postfix/main.cf`, `postfix/master.cf`, `sasl2/smtpd.conf`, `cyrus.conf`, `imapd.conf` (+ `*.issabel-orig`), `fail2ban/jail.d/issabel.conf`, `gai.conf`.
- [x] For each file: `rpm -qf`, diff against the pristine package copy (`rpm2cpio` of the original RPM), and which Issabel scriptlet/helper edits it (grep the specs and `privileged/` helpers)
- [x] Classify: (a) edited by a package scriptlet — fine; (b) hand edit that must move into a package (T2.x); (c) installer/firstboot setting; (d) lab-only (gai.conf, trunk gw160, trunk2, phone 7904, GUITEST data); (e) defect
- [x] List files under `/etc`, `/usr/local`, `/usr/lib/systemd/system` owned by no package (`rpm -qf` fails), same classification
- [x] Leftovers to delete at T10: `/var/www/db/settings.db.bak-*` (7), `settings_2026Nov18_210350`, `settings.db.bak-dedupe`
- [x] Verify: no row unclassified; every (b) row has a task id in Phase 2
Evidence: (2026-11-20 23:58) `PBX/docs/baseline/vm-2026-11/handmade.md` + raw `handmade-raw/`. 13 config files changed vs packages (`rpm -Va`): 11 written by Issabel scriptlets/helpers (a), `chrony.conf` by Anaconda (c), `gai.conf` lab (d); fail2ban `ignoreip` = lab whitelist via GUI (d). `file_contexts.local`: every rule from scriptlets (framework.spec:327-339, endpointconfig2.spec:160; first read wrongly said `bin_t` was manual, corrected). 411 unowned files: (b) /etc/asterisk/* (233), `/etc/systemd/system/asterisk.service`, `/etc/logrotate.d/asterisk`, firstboot units + SysV links written by `%post`, `/etc/sudoers.d/issabel`, `/etc/cron.d/vacations`, `/etc/php.d/timezone.ini`; rest OS state or scriptlet output. Every (b) row has a Phase 2 task (T2.1, T2.3, T2.4, T2.5, T2.6; T2.3/T2.4 updated with the findings). Leftovers listed. Findings for Phase 4: MariaDB `root@%`, `/var/www/db` 0777. gitleaks: no leaks.

### T0.3 Map the manual install procedure to future owners
Specs: S7 · Output: `baseline/install-steps-map.md`
- [x] One row per command block of `issabelPBX/docs/modernization/install-el10/00..12` and `selinux.md`
- [x] Owner column: package scriptlet / `tlania-release` / kickstart `%post` / firstboot / docs-only (lab network)
- [x] Verify: zero rows without owner; each "package scriptlet" row has a Phase 2 task
Evidence: `PBX/docs/baseline/vm-2026-11/install-steps-map.md`: 39 rows (00..12 + selinux.md), 0 without owner; package-scriptlet rows map to T2.1/T2.3/T2.5/T2.6 (selinux row already packaged). Two gaps added to Phase 2: PHP 8.4 stream enable → kickstart (T2.5 wording), product firewall activation → firstboot (T2.6 new box).

### T0.4 Origin of local SELinux modules
Specs: S7 · Risk: item 2 (read-only here)
- [x] `semodule -E extra_binsbin extra_varrun` → CIL; compare with `selinux.md` and `framework/additionals/usr/share/issabel/selinux/issabel.cil`
- [x] Decide per rule: fold into the package policy (T2.4) or drop with evidence (no AVC without it)
- [x] Verify: decision table complete
Evidence: `selinux-cil/` (semodule -E). `issabel` = repo `issabel.cil` (identical without comments) → stays in the package policy, renamed in Phase 6/T7.5. `extra_binsbin` (/usr/bin/smartd) and `extra_varrun` (/run/pasta.pid, /run/smartd.pid) are created/removed by the `%posttrans` of AlmaLinux `selinux-policy-targeted` (`rpm -q --scripts`): not ours, left to the OS. T2.4 corrected (it said to fold them).

### T0.5 Diagnose the daily logrotate failure
Specs: S7 · Risk: item 6 until a test exists (fix itself is T2.3)
Known from the journal: `/etc/logrotate.d/asterisk` unreadable ("Permiso denegado"), and `issabelpbx.log` skipped: parent dir group-writable, needs `su`.
- [x] `ls -lZ /etc/logrotate.d/`, `ls -ldZ /var/log/asterisk`, `ausearch -m avc -c logrotate`
- [x] `logrotate -d /etc/logrotate.conf` output saved
- [x] Verify: root cause written (mode vs SELinux label) with the exact fix for T2.3
Evidence: `baseline/vm-2026-11/logrotate.txt` + handmade.md §T0.5. Root cause: (1) `/etc/logrotate.d/asterisk` 0644 but SELinux label `asterisk_etc_t` (matchpathcon: `etc_t`; no allow rule, dontaudit, so no AVC) — a label problem, not mode; (2) /var/log/asterisk 0775 without `su` → all skipped; (3) issabelpbx.log listed twice (duplicate entry); (4) `full`/`messages`/`security` never rotated (no .log suffix). Exact fix written into T2.3.

### T0.6 Restore points (the only writes of this phase)
Specs: S2 · Risk: item 1
- [x] Full Issabel backup (all components) with backupengine → copy to `~/tlania-lab/backups/issabel5-vm-<date>.tar` on the dev machine, `sha256sum` recorded here
- [x] `tar -tf` listing checked (no silent errors; never grep errors away)
- [x] Copy of `/root/issabel-install/rpmbuild/RPMS` (current RPMs) → `~/tlania-lab/rpms-issabel-final/`
- [x] `mysqldump --all-databases` + copy of `/var/www/db/*.db` + `/etc/asterisk` as a second, independent restore set
- [x] Hypervisor snapshot requested from the user (U4) and confirmed — waived by the user (L8: "sigue sin snapshot, bastan los respaldos")
- [x] Verify: checksums match after copy; rule recorded: nothing here is deleted before T10.9 passes
Evidence: (2026-11-20 23:51) set in `/home/desarrollo/tlania-lab/backups/t0-2026-11-20/` (0700, files 0600; second copy kept on the VM in `/var/tmp/t06/`, 0700). backupengine `--components as_db,as_config_files,as_monitor,as_voicemail,as_sounds,as_mohmp3,as_dahdi,email,fax,endpoint,otros,otros_new` rc=0 (WARN only for absent optional parts: /etc/dahdi, fax.db, call_center, qstats, FOP2), `tar -tf` rc=0, 26 entries (`backup-listing.txt`). Note: backupengine has no `asteriskcdrdb` component; the CDR database is in the independent set. sha256 (checked after copy with `sha256sum -c SHA256SUMS`, all OK):
`issabelbackup-20261120235100-t0.tar` 43 MB, `mysqldump-all.sql.gz` (mariadb-dump --all-databases --single-transaction --routines --events --triggers, rc=0), `sqlite-db.tgz` (/var/www/db), `etc-asterisk.tgz`, `rpms-issabel-final.tar` (624 MB, 115 RPMs unpacked in `/home/desarrollo/tlania-lab/rpms-issabel-final/`). Hashes in `SHA256SUMS` of that folder. Rule: nothing in this set is deleted before T10.9 passes.

### T0.7 Battery on the untouched VM
Specs: S7 · Route: per-action worker (long run)
- [x] `vm.sh setup` then stages 00-11 with `PSTN=0`; pages, func A/B, SELinux audit
- [x] Results → `baseline/battery-before.md` (expected: pages 83/83, A 360/0, B 457/0, telephony 5+3+26, transport 13/13, services 171/0, 0 new denials)
- [x] Verify: phone 7904 still registered afterwards (harness must not touch `PHONE_EXT`)
Evidence: (2026-11-20 23:53 - 2026-11-21 00:12) `docs/baseline/vm-2026-11/battery-before.md`. 0 failures in every suite: pages 84/0, func A 354/0 (2 skip), B 459/0, telephony 5+3+2+28, transport 13/13, services 186/0 (rerun in the right order: stage 09 must run after 11), 0 new AVC. Phone 7904 still configured (Unavailable = normal 3600 s refresh). Only failed unit: logrotate (T0.5). These numbers replace L9 as the S7 baseline (growth of the suites, no regression).

### T0.8 Reconcile the backlogs
Specs: S1 · Output: release-blocker list consumed by Phase 4
- [x] Re-verify against code each open item of `security-backlog.md`, `functional-backlog.md`, `minor-backlog.md` and every `## Deferred fixes`
- [x] Mark stale ones as fixed with commit (known: portknock replay, portknock LICENSE, callback SQL injection, GeoIP map CSRF, "/etc owned by asterisk" = framework 2da1e27)
- [x] Verify: Phase 4 file updated with any blocker not listed there
Evidence: (2026-11-21, read-only explorer + parent spot checks of `issabel-admin-passwords:482`, `framework.spec:131`, sudoers/generic-cloexec) security S2.1-S2.11, functional F1-F13, minor M1-M12 all DONE/NOT NEEDED. Known stale items confirmed: portknock replay (security 057ab75), portknock LICENSE (portknock 3a67f44), callback SQLi (issabelPBX db2f66b8), GeoIP CSRF (security e979067), /etc owner (framework 2da1e27). Phase 4: T4.1-T4.4 and T4.6 were already fixed (marked with commits); added T4.12 (`root@'%'` from firstboot `issabel-admin-passwords:482`), T4.13 (`/var/www/db` 0777 from framework.spec:131), T4.14 (pbxapi DEBUG 255, from T1.1). Deferred fixes left open (minor / out of 1.0): ~73 items across 13 files (endpointconfig2 9, email_admin 8, reports 11, pbx 8, agenda 8, issabelpbx ~8, my_extension 6, security 4, panel 3, packetbl 3, portknock 2, system 2, small-repos 1) → Phase 12 backlog.

## Exit gate
- [x] All baseline files written and secret-free (gitleaks: no leaks)
- [x] Restore points verified (T0.6); snapshot waived by the user (L8)
- [x] Battery numbers recorded (T0.7)

## Rollback
Nothing to roll back: the phase only reads, plus backups.
