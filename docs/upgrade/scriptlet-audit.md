# Scriptlet audit: obsoleting `issabel-*` with `tlania-*` (T7.1)

Spec: `odd/tasks/tlania-distro/phase-07-upgrade-migration.md` T7.1 (S7, S9, D5, D6, D16, D17).
Input: the specs at tag `pre-rename` (= `main` HEAD of each repo on 2026-11-21) and the scriptlets
of the RPMs the reference VM runs (`docs/baseline/vm-2026-11/packages.txt`, dumped with
`rpm -qp --scripts --triggers --filetriggers`). Where they differ it is said below.

Result: **15 of the 21 component packages destroy state when they are obsoleted** (14 with the
scriptlets in the VM's rpmdb; firstboot gained its `%preun` after the VM build) (old `%preun`/`%postun` run with `$1 = 0`). Reproduced in a container: menus
84 → 13, ACL rows 216 → 42, MariaDB `meetme` dropped, the nftables ruleset gone, 4 units
disabled, the PHP-FPM pool switched back to `apache`. This is the RED that the bridge release
(D16, T7.2) has to turn GREEN.

## 1. Transaction order (observed, rpm 4.19.1.1 / dnf 4 on AlmaLinux 10)

Probe: `tests/upgrade/scriptlet_order_probe.sh` (echo-only packages `probe-oldfw`,
`probe-oldmod` Requires oldfw, `probe-newfw`/`probe-newmod` with `Obsoletes` + `Provides`, plus
triggers and file triggers). Observed order of one `dnf install probe-newfw probe-newmod`:

| # | Scriptlet | `$1` | What it sees |
|---|---|---|---|
| 1 | new `%pretrans` (every new package, before anything) | 1 | old files and old rpmdb entries only; new files absent |
| 2 | new `%pre` → unpack → new `%post`, per new package in dependency order (framework first, then modules) | 1 | new files of the packages installed so far, all old files still there |
| 3 | new `%triggerin` on packages already installed | — | — |
| 4 | old `%filetriggerun`, old `%triggerun` | — | — |
| 5 | **old `%preun`**, erase of its files, **old `%postun`**, per old package in reverse dependency order (modules first, framework last) | **0** | all new files installed; the framework (helpers such as `issabel-menuremove`) still on disk while the modules are erased |
| 6 | new `%posttrans` | 1 | every old package gone |
| 7 | `%transfiletriggerpostun`, `%transfiletriggerin` | — | — |

Consequences:
- Every old `%preun`/`%postun` runs with `$1 = 0` (the package name disappears), i.e. it takes
  its *uninstall* branch, and it runs **after** the new `%post`: whatever the new package wrote
  under a shared name (menu id, unit name, config line) is undone by the old one.
- `%pretrans` of the new package is the only point that sees the untouched old state (copy, never
  move: D6 / T7.4); `%posttrans` is the first point where no old scriptlet can run any more
  (`--finish`, T7.3).
- The old scriptlets live in the rpmdb of the installed system: only a newer `issabel-*` build
  (the bridge, installed by a normal upgrade first) can replace them.

## 2. Per package (spec:line at `pre-rename`; VM = the scriptlet in the VM's RPM)

Legend: **S** safe on obsoletion · **D** destructive on obsoletion · **U** acts on upgrade (`$1=1/2`) as well.

### issabel-framework (`tlania-framework/issabel-framework.spec`)
| Scriptlet | Action | `$1` | Class |
|---|---|---|---|
| `%pre` :205-226 | `preversion_framework.info` in `/usr/share/issabel/module_installer`; `groupadd`/`useradd asterisk` if missing | any | S |
| `%post` :235-408 | enable mariadb/httpd; comment `User/Group apache` in httpd.conf :258-259 and `php_value session.save_path` in php.conf :262; pbxapi key :271; `issabel-dbprocess install/update` :273-298; `chown -R asterisk /var/www/html` :300; `amportal restart` :303-307; `issabel_version_release` in settings.db :311-316; `rm templates_c` :319; `issabel.ini` path :322; SELinux `semodule -i issabel.cil` + `bin_t` + `issabel_f2b_exec_t` fcontexts :330-340; `timezone.ini` :345-354; www.conf `user/group asterisk` + session path :359-366; httpd restart :367-397; `issabel-menumerge` :400; logrotate chmod :403-404; `--ensure-jwt-secret` :406-408 | 1/2 | S (for the old package it never runs again) |
| `%preun` :411-420 | `semanage fcontext -d` php-fpm/asterisk/issabel-f2b-nft, **`semodule -r issabel`**, restorecon | 0 | **D** (SELinux: GUI and Asterisk confined again; not observable in the container, see §3) |
| `%preun` :422 | revert php.conf `#php_value session.save_path` | **any** | **D** and **U**: runs on every upgrade too, after the new `%post` re-patched it |
| `%preun` :423-427 | www.conf back to `user/group = apache`, session path `/var/lib/php/session` | 0 | **D** (observed) |
| `%preun` :430-431 | revert httpd.conf `User/Group apache` | **any** | **D** and **U** (observed; harmless only while conf.d/issabel.conf still sets `User asterisk` later) |
| `%preun` :433-436 | `issabel-dbprocess delete` (acl, menu, samples, settings: no `delete/` SQL) | 0 | S (no-op) |
| `%transfiletriggerin -- /var/www/html` :441-442 | `try-reload-or-restart php-fpm` | — | S |

### issabel-framework-themes-extra — no scriptlets (S).

### issabel-firstboot (`tlania-firstboot/issabel-firstboot.spec`)
| `%post` :73-130 | enable `issabel-firstboot`/`amportal-reload` (`$1=1`), SysV links (`$1=2`), `pending` marker if no `mysqlrootpwd` :84-86, compat SQL spool :91-93, `/etc/issabel.conf` + `cyrususerpwd` :97-130 | 1/2 | S |
|---|---|---|---|
| `%preun` :132-135 | `systemctl disable issabel-firstboot amportal-reload` | 0 | **D** (`amportal-reload.service` is enabled on the VM) — **not in the VM's RPM** (5.0.0-6 has no `%preun`/`%postun`), added after; the bridge build will carry it, so it must be guarded |
| `%postun` :137-138 | daemon-reload | any | S |
| `%posttrans` :140-145 | `--drop-implicit-remote-root` | — | S (new only) |

### issabel-config_helpers — `%post` :36 empty (S).

### issabelPBX (`tlaniaPBX/issabelPBX.spec`)
| `%pretrans -p <lua>` :83-101 | remove the el8 `/etc/cron.hourly/issabelPBX` written by retrieve_conf | — | S |
|---|---|---|---|
| `%post` :103-104 | chmod logrotate | 1/2 | S |
| `%posttrans` :106-147 | `install_amp` or `/installamp` marker | — | S, but **U**: on the renamed package it must not re-run `install_amp --installdb` against the migrated DB before T7.8 ran (order to fix in T7.3) |
No `%preun`/`%postun`: S. Its erase removes `/usr/src/issabelPBX` and the web files whose paths get renamed (payload, T7.4).

### issabel-pbx (`tlania-pbx/issabel-pbx.spec`)
| `%pre` :114-119, `%post` :121-156 | preversion; menumerge; dbprocess; installer.php; dialplan reload; vsftpd; `menuremove endpoints_batch`; daemon-reload | 1/2 | S |
|---|---|---|---|
| `%preun` :160 | `disable --now festival.service` (same unit name after the rename) | 0 | **D** |
| `%preun` :164 | `issabel-menuremove pbxconfig` | 0 | **D** |
| `%preun` :167 | `issabel-dbprocess delete` → `setup/db/delete/meetme/1_meetme.sql` = **`DROP DATABASE meetme`** | 0 | **D** (observed); if MariaDB is down the SQL is queued in `/var/spool/issabel-mysqldbscripts/meetme_delete.sql` and runs at the next first boot (delayed destruction) |
| `%postun` :170-171 | daemon-reload | any | S |

### issabel-system (`tlania-system/issabel-system.spec`)
| `%pre` :126-131, `%post` :133-162 | preversion; menumerge; dbprocess; dahdi genconf; automatic_backup cron rewrite :159-162 | 1/2 | S |
|---|---|---|---|
| `%preun` :171 | `issabel-menuremove system` | 0 | **D** |
| `%preun` :174 | dbprocess delete (no SQL) | 0 | S |

### issabel-security (`tlania-security/issabel-security.spec`)
| `%pre` :133-138, `%post` :140-210 | menumerge; dbprocess; installer.php; jail.d ownership/quarantine :166-183; anonymoussip; asterisk cert; enable `issabel-firewall`, `issabel-portknock`, fail2ban :195-198; `$1=2`: `fwconfig --load`, `fb_client migrate`, fail2ban restart :200-210 | 1/2 | S (**U**: the jail.d audit quarantines any non-root jail.d entry on every run) |
|---|---|---|---|
| `%preun` :214 | `disable --now issabel-portknock.service` | 0 | **D** (observed) |
| `%preun` :215 | `disable issabel-firewall.service` | 0 | **D** (observed) |
| `%preun` :217 | **`nft delete table inet issabel`** (rules and bans) | 0 | **D** (observed: box without firewall; `issabel-firewall.service` still reports `active`) |
| `%preun` :221, :224 | `menuremove security`; dbprocess delete (no SQL) | 0 | **D** / S |
| `%postun` :227-228 | daemon-reload | any | S |

### issabel-email_admin (`tlania-email_admin/issabel-email_admin.spec`)
| `%pre` :129-134, `%post` :136-175 | sysusers; menumerge; dbprocess; installer.php; `issabel-email-config install/upgrade` (in-place main.cf/imapd/cyrus edits); enable cyrus/postfix/rsyslog; webmail config | 1/2 | S |
|---|---|---|---|
| `%triggerin -- roundcubemail` :177-179 | webmail config | — | S |
| `%preun` :185, :188 | `menuremove email_admin`; dbprocess delete (no SQL) | 0 | **D** / S |
| `%preun` :192 | `rm -f /etc/cron.d/vacations /etc/cron.d/checkSpamFolder.cron` (crons written at run time by the GUI) | 0 | **D** (not observed: no vacation/antispam configured in the container) |

### issabel-reports :57-81 S · `%preun` :87 `menuremove reports` **D**, :90 dbprocess delete S.
### issabel-agenda :62-82 S · `%preun` :91 `menuremove agenda` **D**, :94 dbprocess delete S.
### issabel-control-panel :47-60 S (installer only on `$1=1`) · `%preun` :68 `menuremove control_panel` **D**.
### issabel-extras :42-46 S · `%preun` :54 `menuremove extras` **D**.
### issabel-my_extension :49-63 S (`menuremove myextension` of an old id) · `%preun` :71 `menuremove my_extension` **D**.

### issabel-endpointconfig2 (`tlania-endpointconfig2/issabel-endpointconfig2.spec`)
| `%pre` :123-128, `%post` :130-175 | menumerge; old id removed; dbprocess; pjsip_notify.conf; SELinux fcontext `/tftpboot` `tftpdir_rw_t` :159-163; enable tftp.socket, httpd reload | 1/2 | S |
|---|---|---|---|
| `%preun` :184, :187 | `menuremove endpoint_configurator`; dbprocess delete (no SQL) | 0 | **D** / S |
| `%postun` :191-200 | `semanage fcontext -d '/tftpboot(/.*)?'`; try-restart tftp, httpd reload | 0 | **D** (removes the rule the new `%post` just added; not observable without SELinux) |

### issabel-storage (`tlania-storage/issabel-storage.spec`)
| `%post` :63-73 | menumerge; `%systemd_post storage.path storage.service`; start storage.path | 1/2 | S |
|---|---|---|---|
| `%preun` :78 | `menuremove storage` | 0 | **D** |
| `%preun` :80 | `%systemd_preun storage.path storage.service` = `systemctl --no-reload disable --now` (systemd-update-helper `remove-system-units`) — **unit names have no "issabel": the renamed package ships the same units** | 0 | **D** (observed) |
| `%postun` :82-83 | `%systemd_postun` | any | S |

### issabel-geoip (`tlania-geoip/issabel-geoip.spec`)
| `%post` :81-91 | `%systemd_post` + start timer | 1/2 | S |
|---|---|---|---|
| `%preun` :93-94 | `%systemd_preun issabel-geoip-update.timer/.service` → disable --now | 0 | **D** (observed; the enabled state is not carried to the renamed unit) |
| `%postun` :96-98 | mark restart on upgrade | ≥1 | S |

### issabel-packetbl (`tlania-packetbl/issabel-packetbl.spec`)
| `%post` :53-82 | `%systemd_post packetbl.service`; jail.local block; RBL off; sysconfig; fail2ban reload | 1/2 | S |
|---|---|---|---|
| `%preun` :84-85 | `%systemd_preun packetbl.service` → disable --now; same unit name after the rename | 0 | **D** (packetbl is not enabled on the VM, so no observable loss there) |
| `%postun` :87-91 | restart on upgrade; fail2ban reload on erase | any | S |

### issabel-prosody-auth `%post` :50-92 S (cert, roster, enable prosody on `$1=1`) · `%postun` :94-95 try-restart prosody S.
### issabel-portknock — no scriptlets (S); its unit `issabel-portknock.service` is enabled/disabled by issabel-security.
### tlania-asterisk (`tlania-asterisk/tlania-asterisk.spec`) — not renamed, never obsoleted. `%pre` :208-212 sysusers, `%post` :214-224, `%triggerin -- httpd-filesystem` :226-227 S; `%preun` :229-230 `%systemd_preun asterisk.service` (only on a real erase), `%postun` :232-233 restart on upgrade (**U**: Asterisk restarts on every tlania-asterisk upgrade).

`issabel-dbprocess delete` (`tlania-framework/additionals/usr/bin/issabel-dbprocess:186-200`) only runs `setup/db/delete/<db>/*.sql`; the only one at `pre-rename` is pbx `meetme`. `issabel-menuremove` (`additionals/usr/bin/issabel-menuremove`) deletes the menu subtree and its ACL resources and permissions (`paloSantoMenu.class.php` `deleteMenu`); quirk observed: it climbs to the parent while the node is an only child, so the **last remaining top-level menu cannot be removed** (that is why the PBX tree, erased last, survived).

## 3. RED reproduction (observed 2026-11-21)

`tests/upgrade/obsoletion_red.sh RPM_DIR OUT_DIR` in `tlania-sysd:el10` (AlmaLinux 10 +
systemd, privileged), EPEL + CRB + Remi `php:remi-8.5`, the 20 component RPMs with the VM's exact
NEVRAs (issabelPBX 2.12.0-22 and system 5.0.0-25 rebuilt from the frozen PBX workspace HEAD,
the rest from `tlania-lab/rpms-issabel-final`) + tlania-asterisk 24.0.0-2, installed as the VM
was (install-el10/04 → 05 install_amp in `%posttrans` → 06 `--cli init` → 07 modules → 10
firewall active). Stubs (`make_stub_specs.py`): `tlania-<x>` V-(R+1), `Obsoletes: <old> <
V-(R+1)`, `Provides: <old> = V-(R+1)`, no scriptlets, every old path as `%ghost` (old files stay,
so only scriptlet effects show). One `dnf install` of the 20 stubs: rc 0, 33-39 s.

| Category | Before | After | Cause (spec:line) |
|---|---|---|---|
| menu.db `menu` rows | 84 | 13 (71 lost) | `menuremove` of 11 modules |
| acl.db rows (all permission tables) | 216 | 42 | same; `acl_resource` 76 → 12, `acl_group_permission` 106 → 18, `acl_module_privileges` 16 → 6, `acl_module_group_permissions` 18 → 6 |
| MariaDB databases | 9 | 8 (`meetme` dropped, 5 tables) | pbx :167 |
| enabled units | 41 | 37: `issabel-firewall`, `issabel-portknock`, `issabel-geoip-update.timer`, `storage.path` | security :214-215, geoip :94, storage :80 |
| active units | — | `issabel-portknock`, `storage.path`, `issabel-geoip-update.timer` stopped | same |
| nftables | `table inet issabel`, 78 ruleset lines | no table, 0 lines | security :217 |
| config lines | httpd.conf `#User/#Group apache`, php.conf `#php_value session.save_path`, www.conf `user/group = asterisk`, session-asterisk | all reverted to apache | framework :422-431 |
| files (md5, 8279 paths) | — | 4 changed: php.conf, www.conf, acl.db, menu.db | same |
| SQLite files, cron.d, first-boot spool, .rpmsave | — | unchanged | — |
| SELinux | — | not observable (host without SELinux, `selinuxenabled` false) | framework :411-420, endpointconfig2 :193 — verify on the VM/QEMU rehearsal (T7.10) |

Negative control (`CONTROL=1`, two snapshots without transaction): 15/15 categories PASS, so
the assertions only fail on real damage. `samples.db` is excluded (the dashboard sampler writes it).

## 4. What the bridge release must guard (T7.2)

One shared function, same text in every spec, first line of each guarded scriptlet body:
`[ -e /var/lib/tlania/migrating ] && exit 0` (exit only skips the old uninstall branch; rpm
still erases the files). Guard these scriptlets in the bridge `issabel-*` builds:

| Package | Guard | Lines at `pre-rename` |
|---|---|---|
| framework | whole `%preun` (also the `$1`-independent reverts) | :410-436 |
| firstboot | `%preun` | :132-135 |
| pbx | `%preun` | :158-168 |
| system, reports, agenda | `%preun` | system :167-175, reports :83-91, agenda :87-95 |
| security | `%preun` | :212-225 |
| email_admin | `%preun` | :181-193 |
| endpointconfig2 | `%preun` and `%postun` | :180-188, :190-200 |
| control-panel, extras, my_extension | `%preun` | :65-69, :51-55, :68-72 |
| storage | `%preun` (menuremove + `%systemd_preun`) | :75-80 |
| geoip, packetbl | `%preun` (`%systemd_preun`) | geoip :93-94, packetbl :84-85 |
| not needed | themes-extra, config_helpers, issabelPBX, portknock, prosody-auth; all `%postun` daemon-reload/try-restart | — |

To keep in mind for the rename and the bridge itself:
- The bridge is installed by a normal **upgrade**: the old framework `%preun` runs with `$1=1`
  after the bridge `%post`, and its `$1`-independent reverts (:422, :430-431) undo php.conf and
  httpd.conf again (today's behaviour on every framework upgrade). The bridge cannot change the
  scriptlet it replaces; it should move those reverts under `$1 -eq 0` so the next transaction
  (the obsoletion) does not repeat it, and T7.2 must assert the two files after the bridge upgrade.
- The renamed packages must not reuse the old `%preun` text unguarded either: a plain
  `dnf remove tlania-x` must keep today's cleanup (pinned by T7.2's "without marker" test).
- Units without "issabel" in the name (`storage.path/.service`, `packetbl.service`,
  `festival.service`, `amportal-reload.service`) are shared by old and new package: without
  the guard the old `%systemd_preun` disables the new package's unit.
- `install_amp` in the renamed `%posttrans` runs while the marker exists: it must wait for the
  T7.8 table migration or run after `--finish`.
- If MariaDB is down during the transaction, `meetme_delete.sql` is queued for the next first boot:
  `--prepare` must check the spool, `--finish` must remove any `*_delete.sql` left there.

## 5. Bridge release (T7.2, built 2026-11-21)

Branch `issabel-bridge` from tag `pre-rename` in the 15 component repos whose old scriptlets are
**D** above (framework, firstboot, pbx, system, reports, agenda, security, email_admin,
endpointconfig2, control-panel, extras, my_extension, storage, geoip, packetbl). Not bridged
(no destructive scriptlet): config_helpers, issabelPBX, portknock, prosody-auth, themes-extra
(built with framework anyway).

- **Release = `<pre-rename release>.1`** (framework 5.0.0-27.1, packetbl 1.0-7.1.el10...): newer
  than the VM and than `pre-rename`, older than every `tlania-*` package of branch `tlania`,
  whose `Obsoletes: issabel-X < <pre-rename release + 1>` bounds therefore still cover it. Any
  later change to those bounds must keep `tlania-X` > `issabel-X <R>.1`.
- **Guard**, identical in every bridge spec, first lines of each guarded scriptlet (`%preun`;
  also `%postun` of endpointconfig2):
  ```
  # Tlania bridge (T7.2): skip the uninstall actions while tlania-migrate-from-issabel --prepare
  # marks the move to the tlania-* package that obsoletes this one (it keeps this state)
  [ -e /var/lib/tlania/migrating ] && exit 0
  ```
  `exit 0` only ends the scriptlet; rpm still erases the files. Without the marker the scriptlet
  runs unchanged (plain `dnf remove` keeps today's cleanup).
- **framework**: the php.conf and httpd.conf reverts of `%preun` moved under `$1 -eq 0`, and a
  new `%posttrans` re-applies both patches (anchored, idempotent) after the `%preun` of the
  framework being upgraded, which still reverts them on the bridge upgrade itself.
- **`/usr/bin/tlania-migrate-from-issabel`** (bridge framework, bash):
  `--prepare` refuses (exit 1, naming the item) when an installed `issabel*` package has a
  `%preun` without the guard (or endpointconfig2 a `%postun`), when a `*_delete.sql` is queued in
  `/var/spool/issabel-mysqldbscripts`, when MariaDB does not answer, or when the free space of
  `/var/lib/tlania` is below 2x the data; otherwise writes
  `/var/lib/tlania/migration-backup/<YYYYmmddTHHMMSSZ>/` (0700 root, built as `.partial` and
  renamed when complete): `etc.tar` (configuration paths of `handmade.md`, with ACLs/xattrs/
  SELinux labels), `sqlite/*.db` (`.backup` + `integrity_check`), `mariadb/<db>.sql` (every
  non-system database, `--single-transaction --routines --triggers --events`),
  `packages.txt`, `units-enabled.txt`, `nftables.txt`, `selinux-modules.txt`, `SHA256SUMS`;
  then the marker (`prepared=`, `backup=` lines, 0644). With the marker present it changes
  nothing (exit 0). `--status` prints marker, backup and guard state. Tests:
  `tlania-framework/tests/tlania_migrate_from_issabel_test.sh` (fake root, 28 checks).

Results (`tlania-red:installed`, VM NEVRAs + tlania-asterisk 24.0.0-2):

| Run | Command | Result |
|---|---|---|
| RED, no bridge | `REUSE=1 tests/upgrade/obsoletion_red.sh RPM_DIR OUT` | exit 1: menu 84→13, ACL 216→42, meetme dropped, 4 units, nftables, config lines (as §3) |
| GREEN, bridge + `--prepare` | `BRIDGE_RPMS=dir REUSE=1 tests/upgrade/obsoletion_red.sh RPM_DIR OUT` | exit 0: 15/15 categories same, plus 16 one-by-one checks against the system as installed before the bridge (menu 84, ACL 216, meetme, issabel-firewall/portknock/geoip-update.timer/storage.path/amportal-reload enabled, `table inet issabel`, httpd/php/www.conf lines, also right after the bridge upgrade) |
| Plain erase pin | `tests/upgrade/bridge_plain_erase.sh RPM_DIR BRIDGE_DIR OUT` | exit 0: `dnf remove issabel-agenda issabel-storage` without the marker removes the same set with the installed (VM) and with the bridge packages: 5 menu rows, 12 ACL rows, 2 enabled units (storage.path; tftp.socket, its package removed by dnf with the dependent endpointconfig2), 2 stopped |

Not covered by the container (no SELinux on the host): `semodule -r issabel` and the
`/tftpboot` fcontext are guarded by the same line but only observable on the VM / QEMU
rehearsal (T7.10).

## Reproduce
```
tests/upgrade/scriptlet_order_probe.sh OUT          # ~75 s, PASS = order of §1
tests/upgrade/obsoletion_red.sh RPM_DIR OUT         # ~35 min first run (commits tlania-red:installed), exit 1 = RED
REUSE=1 tests/upgrade/obsoletion_red.sh RPM_DIR OUT # ~2 min from the committed image
CONTROL=1 REUSE=1 tests/upgrade/obsoletion_red.sh RPM_DIR OUT   # negative control, exit 0
BRIDGE_RPMS=dir REUSE=1 tests/upgrade/obsoletion_red.sh RPM_DIR OUT   # T7.2: bridge + --prepare, must exit 0
tests/upgrade/bridge_plain_erase.sh RPM_DIR BRIDGE_DIR OUT        # T7.2: plain erase unchanged, must exit 0
```
Needs `sudo docker`, network for the repositories; scratch outside every repo.
