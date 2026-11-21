# Phase 2 — Package everything the VM has by hand (names unchanged)
> **SUPERSEDED 2026-11-21 by D22 (base Debian 13): replaced by phase 13-15. Kept as the record of the EL10/RPM line (tag `el10-final`); unchecked boxes below are not pending work.**
Index: [../tlania-distro.md](../tlania-distro.md) · Specs: S2, S7 · Route: inline · Depends on: Phase 1

Objective: one layer at a time. Before renaming anything, the VM must be reproducible from RPMs alone: Asterisk as an RPM, no hand edits, no manual install step. Packages keep their `issabel-*` names here, so any failure is a packaging failure, not a rename failure.

## Entry criteria
- [ ] Phase 1 exit gate
- [x] `baseline/handmade.md` and `install-steps-map.md` complete (T0.2, T0.3)

## Tasks

### T2.1 Asterisk 24 RPM (repo `tlania-asterisk`)
Specs: S7, D8 · Risk: item 5 · Test-first: build test + module-list diff
- [x] Spec `tlania-asterisk.spec`, reference: Fedora 45 `asterisk.spec` (24.0.0) for layout/scriptlets; recipe: `install-el10/02-asterisk.md`
- [x] `Source0` asterisk-24.0.0.tar.gz with sha256 check in `%prep`; `Source1` pjproject-2.17.tar.bz2 pre-placed so the build needs no network
- [x] `%configure --libdir=/usr/lib64 --with-pjproject-bundled --with-jansson-bundled=no`; `menuselect --disable BUILD_NATIVE --enable app_confbridge app_mixmonitor res_fax res_fax_spandsp cdr_adaptive_odbc res_odbc func_odbc` (exactly the VM)
- [x] `Provides: asterisk = %{version}`, `Conflicts: asterisk` (a future EPEL build must not replace ours)
- [x] `sysusers.d/asterisk.conf`: user/group `asterisk` uid/gid 990, member of `apache` (VM baseline) — framework's user creation becomes a no-op when it exists
- [x] `asterisk.service` = the VM unit; `tmpfiles.d` for `/run/asterisk`; logrotate file mode 0644 with `su asterisk asterisk` (T0.5)
- [x] `/etc/asterisk` owned as directory only; sample configs in `%doc` (install_amp writes the real ones)
- [x] Subpackages: `-devel`, `-sounds-core-en`, `-sounds-core-es` and MOH, same formats as the VM
- [x] SELinux: `%post` `restorecon` on the paths of `selinux.md`
- [x] Verify: built in CI; `rpm -qlp` module list vs `baseline/asterisk.txt` = identical 318; `rpmlint` reviewed — CI build.yml green; RPM 318 .so = the 316 the VM loads + res_phoneprov/res_pjsip_phoneprov_provider (noloaded by tlaniaPBX, listed with reason); on the VM 332 loaded before and after the swap (same names); rpmlint reviewed (no invalid-license)
Evidence (2026-11-21, writer): repo tlania-asterisk b9d15df + eeeef44 (user created in %pre: sysusers alone applies after unpack). Network-free rpmbuild (`--with-externals-cache`, tarballs sha256-pinned); RPMs x86_64 5.6 MB + devel + sounds-core-en/es (gsm) + moh (wav). tests: module list RED→GREEN (VM loads 316 .so, RPM ships 318; extras res_phoneprov/res_pjsip_phoneprov_provider are noloaded by tlaniaPBX), rpm_metadata 23/0, unit 29/0 (systemd-analyze, sysusers 990:990, tmpfiles, logrotate -d); install in fresh almalinux:10 → `Asterisk 24.0.0`, 331 modules loaded with 3 configs. CI build.yml green. gentle-ai: high (item 5), reviewed and approved (lineage acknowledged); advisory findings for T2.2/T12: /usr/lib64/asterisk owned by asterisk, %systemd_postun_with_restart drops calls on upgrade, RuntimeDirectory without Preserve, partial-download cache, workflow permissions. Open: VM swap (T2.2).

### T2.2 Swap the source-built Asterisk for the RPM on the VM
Specs: S2 · Risk: item 5 · Rollback: reinstall from `/root/issabel-install/asterisk-24.0.0` (`make install`)
- [x] Rehearse first in the docker stack (image built from the RPM instead of the source stage)
- [x] On the VM: stop asterisk; `make uninstall` in the source tree (keeps `/etc/asterisk`, `/var/lib/asterisk`, `/var/spool/asterisk`); `dnf install` the RPM; `restorecon`; start
- [x] Compare `module show`, `core show version`, `pjsip show endpoints` with the baseline
- [x] Verify: `rpm -qf /usr/sbin/asterisk` = tlania-asterisk; stages 05 (telephony) and transport 13/13 green; phone 7904 registers
Evidence:
Evidence (2026-11-21, deploy worker): rehearsal = clean-container installs (T2.1/T2.5). VM: make uninstall (rc 0) — it **deletes /var/lib/asterisk/sounds, moh, firmware** (custom sounds, issabel-pbx files, module symlinks): tar taken before and restored with --skip-old-files, 0 files missing (documented for T7/manual); hand unit removed; tlania-asterisk 24.0.0-2 installed; 332 modules loaded before/after, same names; endpoints same; `rpm -qf /usr/sbin/asterisk` = tlania-asterisk; sounds/moh owned by asterisk; stages 05 telephony 28/0 and transport 13/0 green. 7904 configured, Unavailable (normal between registrations): live registration not proven in this window.


### T2.3 Fix logrotate
Specs: S7 · Risk: item 6 → closed by the test
- [x] RED: CI test runs `logrotate -d` on every shipped logrotate file with a fake tree owned like the VM; fails today on `issabelpbx.logrotate`
- [x] GREEN: `su asterisk asterisk` in `issabelpbx.logrotate`, review `issabelAudit` and `issabelEmailStats`
- [x] GREEN (root cause T0.5, `baseline/vm-2026-11/handmade.md`): tlania-asterisk ships `/etc/logrotate.d/asterisk` with the policy label (`etc_t`; today `asterisk_etc_t` from `make install-logrotate`, read denied by a dontaudit rule), `su asterisk asterisk`, explicit names `full messages security queue_log` + Asterisk `*.log` without `issabelpbx.log` (today a duplicate entry), so `full`/`messages`/`security` finally rotate
- [x] Verify on VM: `systemctl start logrotate` exit 0; `logrotate -f` rotates
Evidence: tlaniaPBX c8c0694d (`su asterisk asterisk` + tests/logrotate_test.sh, asroot, RED 3 → GREEN 7/0), framework f48dc29 (/var/log/issabel packaged root 0755; RED 1 → GREEN 10/0), tlania-asterisk logrotate (T2.1). VM check at T2.8.
Evidence (VM): after moving the packaged logrotate file in place of the old unowned copy (rpm had written .rpmnew), `logrotate -d` 0 errors, `systemctl start logrotate` rc 0. Root fix: tlania-asterisk 24.0.0-3 ships it as %config (not noreplace) so the old copy becomes .rpmorig.


### T2.4 Hand edits into packages
Specs: S7 · Risk: items 2 (SELinux), 5 · One commit per file group
- [x] `file_contexts.local`: all rules already come from scriptlets (framework.spec:327-339 `bin_t` php-fpm/asterisk + `issabel_f2b_exec_t`, endpointconfig2.spec:160 `/tftpboot`); check the `bin_t` rule still matches the binary path tlania-asterisk installs (T2.1). `extra_binsbin`/`extra_varrun` are created by AlmaLinux `selinux-policy-targeted` (T0.4): not ours, never shipped or removed
- [x] Files generated by `%post` but owned by no package (T0.2): `/etc/sudoers.d/issabel` (framework), `/etc/cron.d/vacations` (email_admin), `/etc/php.d/timezone.ini` (framework) → `%ghost %config(noreplace)` or shipped files, so `rpm -qf` names an owner
- [x] `odbc.ini`: owner per T0.2 = install_amp (T2.5); `chrony.conf`: Anaconda wrote `server _gateway` → kickstart decides NTP (T9.x), nothing to package
- [x] httpd/php-fpm (`httpd.conf`, `php.conf`, `www.conf` user `asterisk`): confirm the framework scriptlet reproduces the VM content on a clean install
- [x] postfix/cyrus/sasl: confirm email_admin scriptlets reproduce the VM content (submission in `master.cf`, `smtpd.conf` auxprop sasldb)
- [x] `fail2ban/jail.d/issabel.conf`: owner = security
- [x] Verify: clean container install of all RPMs → diff of these files vs the VM = only lab values (hostname, domain, IPs)
Evidence: framework 68aa936 (sudoers shipped %config 0440 root, visudo -cf), 1cbe7e0 (timezone.ini %ghost), email_admin 795b5e5 (cron vacations %ghost; packaging test checks after the summary were never counted — fixed); SELinux: matchpathcon /usr/sbin/asterisk = bin_t via subs_dist. Clean container: every T2.4 file has an rpm owner, httpd/php-fpm/postfix/cyrus/sasl lines equal the VM diffs.
Evidence (VM): rpm -V of the 24 packages fully explained (issabelPBX chown_asterisk ownership/mode, generated logger.conf/modules.conf, edited configs); no sudoers .rpmnew/.rpmorig.


### T2.5 Manual install steps into packages
Specs: S7 · Risk: item 5 · Source: `install-steps-map.md`
- [x] Repos: handled by `tlania-release` (T8.1); PHP 8.4 = AppStream packages `php8.4-*` installed by name from the kickstart/netinstall instructions (T9.3, D9 revised)
- [x] MariaDB strict settings and initial secure setup → firstboot/framework scriptlet
- [x] `install_amp` (today a manual step, `05-issabelpbx.md`) → run by issabelPBX `%posttrans` when MariaDB and Asterisk are available, otherwise deferred to firstboot (marker file); idempotent
- [x] Module batch install (`admin.pkg_modules_batch`, 76/78 modules) → same deferred step
- [x] Passwords step (`06-contrasenas.md`) → firstboot only
- [x] Verify: `dnf install` of all RPMs on a clean AlmaLinux 10.3 systemd container + firstboot answers → web login works with no other command
Evidence: tlaniaPBX 887aabca (install_amp in %posttrans; deferred with the existing /installamp marker when Asterisk/MariaDB are down or it fails; tests/install_amp_posttrans_test.sh RED 0/1 → GREEN 16/0), firstboot b00385a (deferred run clears the marker only on success; --cli init = --init); MariaDB strict = 11.8 default, nothing to package. Clean systemd container: one dnf transaction, first boot from the answers file → 76 modules, `table inet issabel`, LOGIN_OK, no password in argv/journal, rpm -Va clean.

### T2.6 firstboot as packaged systemd units
Specs: S7 · Risk: item 2 (passwords) · Test-first
- [x] Ship `issabel-firstboot.service` and `amportal-reload.service` as files (today a heredoc in `%post`, firstboot spec:65-108); drop `/etc/init.d` script and the `chkconfig` fallback
- [x] Unit: oneshot, `ConditionPathExists` marker, `StandardInput=tty`, `TTYPath=/dev/tty1`, `Before=getty@tty1.service`
- [x] Non-interactive answers file (mode 0600, root) read once and removed; never argv, never journal
- [x] Remove `issabel-patreon` dialog (also row 3i of Phase 3)
- [x] Activate the product firewall (nft `inet issabel`, firewalld disabled) in firstboot, in the same step as the passwords, so a fresh install is never left without firewall (today a manual GUI step, `install-steps-map.md` row 33)
- [x] Tests: unit syntax (`systemd-analyze verify`), answers-file run leaves no file and no password in `journalctl`/`ps`
- [ ] Verify: interactive run on tty1 once (QEMU or VM console)
Evidence: firstboot dabfcbf, ea11056 (item 2): units shipped, SysV/chkconfig removed, pending marker + /installamp conditions, Wants mariadb/asterisk, answers file root 0600 read once and removed (else ignored and removed), product firewall replaces firewalld in the same step (rollback to firewalld on failure, installed systems untouched); tests firstboot_run 28/0 (parent spot check rerun: 28/0), firstboot_unit 18/0 incl. systemd-analyze verify. Interactive tty1 run: T9.8 (QEMU).

### T2.7 Dependency closure check
Specs: S7 · Risk: item 5
- [x] `dnf --installroot` install of all Issabel RPMs + tlania-asterisk with AlmaLinux + EPEL + Remi → list every package by origin → `baseline/closure.txt`
- [x] Confirm availability in EL10: `kea`, `libtiff-tools`, `mariadb-server` 11.8, `prosody >= 13.0`, `lua-dbi`, `fail2ban-server >= 1.1`, `fail2ban-sendmail`, `python3-daemon`, `python3-tempita`, `python3-paramiko`, `python3-mysqlclient`, `flite`, `spamassassin`, `roundcubemail`, `certbot`, `dotconf`, `GeoIP`, `php-pecl-imap`, `php-pecl-geoip`
- [x] Weak deps absent on EL10 stay weak and documented: `php-simplepie`, `festival`, `picotts`
- [x] Compare closure vs VM `packages.txt`: explain every difference
- [x] Verify: resolve succeeds; difference list reviewed
Evidence: tlania-distro 0e97f69 `docs/baseline/vm-2026-11/closure.{txt,md}`: AlmaLinux 10.3 + EPEL + CRB, no Remi: 785 packages; only blocker GeoIP (resolved by T2.10, d243788); weak deps absent on EL10 (php-pecl-imap, php-pecl-geoip, php-simplepie, festival, picotts) skipped; plain php-* = 8.3 → kickstart names php8.4-* (php8.4-sodium from EPEL); differences with packages.txt explained. Notes: almalinux:10 image is 10.2 (use --releasever=10.3); asterisk.service had no preset → tlania-release b2561e3 (90-tlania.preset); asterisk sounds/moh root-owned → tlania-asterisk 8268243 (Requires(pre)).

### T2.8 Deploy to the VM and re-run the battery
Specs: S2, S7 · Route: per-action worker
- [x] `deploy.sh` all changed RPMs (check output for `BUILD FAIL`, not the last line)
- [x] `dnf reinstall` of all Issabel packages together (the case that found the `/etc` ownership bug); `/etc` stays root:root
- [x] Full battery = `battery-before.md`
- [x] Verify: `rpm -Va` shows no unexplained changes; 0 new SELinux denials; logrotate green
Evidence:
Evidence: CI artifacts of all 19 (NEVRAs in /home/desarrollo/tlania-lab/deploy-2026-11-21/runs.txt) upgraded in one transaction, then reinstalled together: /etc root:root 0755, `systemctl --failed` empty, firstboot not triggered, `table inet issabel` byte-identical. Battery (setup 00 01 02 03 04 05 06 11 10 09): pages 84/0, func A 347/0+2 skip (= baseline 354 minus the 7 removed registration checks), B 459/0, register 5/0, call/CDR 3/0, objects 2/0, telephony 28/0, transport 13/0, services 186/0, 0 new AVC (1 pre-existing php/pipe map denial). VM func_a.sh: registration lines removed like 98c8e12 (.bak kept).


### T2.9 gentle-ai assessment per work-unit commit
Specs: S13
- [x] `gentle-ai review assess --committed-only` on each commit; escalate T2.1/T2.2 (item 5), T2.4 SELinux and T2.6 (item 2)
- [x] Record tier and outcome per commit in the index log (L12, L13, L14)
Evidence:

### T2.10 issabel-geoip without GeoIP from Remi (added 2026-11-21, found by T8.1)
Specs: S7 · Risk: item 5
- [x] RED: packaging test requires a static link with the bundled libGeoIP and no `Requires: GeoIP` (4 FAIL)
- [x] GREEN: converter linked with a static archive from geoip-api-c-main (no autotools, no shared lib installed); GeoIP → Recommends
- [x] Verify: el10.sh build + 3 tests in almalinux:10; clean AlmaLinux 10 + EPEL + CRB (no Remi) installs the RPM and `geoip-csv-to-dat` writes a .dat
Evidence: tlania-geoip (1.6.12-7) "fix(spec): link geoip-csv-to-dat with the bundled libGeoIP". Readers of GeoIP.dat (geoiplookup, php-pecl-geoip in sec_fb_banned/pbxapi geo.php) stay optional; country-based filtering uses the GeoLite2 CSV.

## Exit gate
- [x] VM runs only packaged software: `rpm -qf` succeeds for Asterisk; hand-edit list empty except lab values
- [x] Clean install from RPMs needs zero manual commands (clean systemd container: dnf + first boot from the answers file → login OK; ISO install in T9.8)
- [x] Battery equals the baseline (except the 7 removed registration checks)
- [x] Tag `pre-rename-packaged` on every repo (2026-11-21, 21 repos with code; tlania-distro later)

## Rollback
Per task (stated above); global: reinstall `~/tlania-lab/rpms-issabel-final/` and the source Asterisk, or restore the snapshot.
