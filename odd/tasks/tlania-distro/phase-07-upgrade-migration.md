# Phase 7 — Upgrade and data migration from Issabel to Tlania
> **SUPERSEDED 2026-11-21 by D22 (base Debian 13): replaced by phase 18. Kept as the record of the EL10/RPM line (tag `el10-final`); unchecked boxes below are not pending work.**
Index: [../tlania-distro.md](../tlania-distro.md) · Specs: S2, S7, S8, D5, D6, D7 · Route: inline, one commit per task, all high risk · Depends on: Phase 6

Objective: an installed Issabel (the VM) becomes Tlania with one documented procedure and keeps all its data. This is the riskiest phase: persisted data (item 1), security policy (item 2), contracts (item 3).

## Verified hazard that shapes this phase
When `tlania-X` obsoletes `issabel-X`, rpm runs the OLD package's `%preun`/`%postun` with `$1 = 0` (uninstall). Checked 2026-11-20 in the specs — on uninstall they run:
- `issabel-menuremove <module>` (agenda, email_admin, endpointconfig2, extras, my_extension, control-panel, pbx, reports, security, storage, system): deletes menu and ACL rows
- `issabel-dbprocess "delete" …/setup/db` (framework, agenda, email_admin, endpointconfig2, pbx, reports, security, system): deletes the module databases
- `semodule -r issabel` and php-fpm `www.conf` revert (framework)
- `systemctl disable` of `issabel-firewall`, `issabel-portknock`, `festival` (security, pbx); `%systemd_preun` of geoip, packetbl, storage units
Those scriptlets live in the rpmdb of installed systems and cannot be changed by the new packages. Hence the bridge release (T7.2).

## Entry criteria
- [ ] Phase 6 exit gate
- [ ] Restore points of T0.6 intact

## Tasks

### T7.1 Scriptlet audit (complete, per package)
Risk: item 1 · Output: `tlania-distro/docs/upgrade/scriptlet-audit.md`
- [x] For each of the 20 packages: every action of `%pre`, `%post`, `%preun`, `%postun`, `%posttrans`, triggers, with the `$1` cases, classified: safe on obsoletion / destructive on obsoletion
- [x] Order of scriptlets in an obsoleting transaction written out (new `%pretrans` → new `%pre` → install → new `%post` → old `%preun` → erase → old `%postun` → `%posttrans`) and what state each sees
- [x] Verify: reproduced in a container: install Issabel RPMs, upgrade to renamed RPMs WITHOUT the bridge → damage observed and recorded (this is the RED of the phase)
Evidence: tlania-distro 047cb3c `docs/upgrade/scriptlet-audit.md` (every scriptlet of 21 packages with spec:line, $1 cases, class; bridge guard list), `tests/upgrade/scriptlet_order_probe.sh` (observed order on rpm 4.19: new %pretrans → new %pre/%post (framework first) → old triggers → old %preun/erase/%postun with $1=0 (modules first, framework last) → new %posttrans), `tests/upgrade/obsoletion_red.sh` (exit 1 = RED; CONTROL=1 negative control 15/15 PASS). RED with the VM's exact NEVRAs + renamed stubs: menu.db 84→13 rows, acl 216→42, MariaDB `meetme` dropped, 4 units disabled, `table inet issabel` deleted, httpd/php-fpm reverted to apache. Extra findings: two framework %preun reverts without $1 check (also on normal upgrades), firstboot %preun at pre-rename, units that keep their names, menuremove never deletes the last top menu, queued meetme_delete.sql when MariaDB is down, renamed issabelPBX %posttrans must wait for the T7.8 table migration; SELinux not observable in a container (T7.10). Image `tlania-red:installed` kept for T7.2.

### T7.2 Bridge release of the `issabel-*` packages
Risk: item 1 · Built from tag `pre-rename` (old names), branch `issabel-bridge`
- [x] Final `issabel-X` release whose `%preun`/`%postun` do nothing destructive when `/var/lib/tlania/migrating` exists (single shared guard function, same text in every spec)
- [x] Bridge `issabel-framework` ships `/usr/bin/tlania-migrate-from-issabel --prepare` (creates the marker, snapshots configs and DBs to `/var/lib/tlania/migration-backup/<date>/`)
- [ ] Tests: container — bridge installed, marker present, `rpm -e --test` then real obsoletion → menus, ACL, DBs, SELinux module state, enabled units all intact (asserted one by one)
- [x] Test without marker: plain `dnf remove issabel-agenda` still cleans up as before (previous behaviour pinned)
- [x] Verify: the T7.1 RED scenario turns GREEN with bridge + marker
Evidence (2026-11-21, delegated writer): branch `issabel-bridge` from `pre-rename` in 15 repos (worktrees /home/desarrollo/tlania-lab/bridge/<repo>, pushed): framework f94be42 (27.1), firstboot 0b54a94 (7.1), pbx 5118b60 (16.1), system 17decda (26.1), reports 2d50918 (11.1), agenda bce6160 (12.1), security 68a886e (18.1), email_admin 4b98b31 (16.1), endpointconfig2 5ef1ab0 (17.1, %preun+%postun), control-panel 7c0e601 (6.1), extras 6050fa9 (5.1), my_extension 0aa10f4 (5.1), storage 840e0b9 (6.1), geoip a8cf552 (7.1), packetbl 39c21f4 (7.1.el10); harness tlania-distro `bridge-tests` f7aadb0 (not merged). Guard, identical in every spec, first command of each guarded scriptlet: `[ -e /var/lib/tlania/migrating ] && exit 0`. Release `<R>.1` (above the VM/pre-rename R, below every tlania-* `Obsoletes: issabel-X < R+1`). Framework php.conf/httpd.conf reverts now only on `$1 -eq 0`, new %posttrans re-applies them. `/usr/bin/tlania-migrate-from-issabel --prepare|--status` (refuses on unguarded installed issabel* %preun, queued *_delete.sql, no MariaDB, free space < 2× data; backup `/var/lib/tlania/migration-backup/<UTC>/` 0700 built as .partial: etc.tar with ACL/xattr/labels, sqlite .backup + integrity_check, MariaDB dumps, package/unit/nft/semodule lists, SHA256SUMS; marker written last; idempotent). Results: RED `REUSE=1 obsoletion_red.sh` exit 1 (84→13 menus, 216→42 ACL, meetme dropped, 4 units, nft table, config reverts); GREEN `BRIDGE_RPMS=… REUSE=1 obsoletion_red.sh` exit 0, 15 categories unchanged, 16 one-by-one checks PASS; `bridge_plain_erase.sh` exit 0 (plain `dnf remove issabel-agenda issabel-storage` removes the same 5 menu rows, 12 ACL rows, 2 units as the VM packages); tool fake-root test 28/28; `bridge_scriptlets_test.sh` 6 FAIL old / all PASS bridge; el10 CI green in all 15 repos. RPMs /home/desarrollo/tlania-lab/bridge/rpms/ (16). Open: the box 'Tests: container … rpm -e --test' (rpm -e --test not run; SELinux module state only observable on the VM/QEMU, T7.10); independent verifier due (Risk item 1) — not run, project stopped by the user. Not bridged (no destructive scriptlets): config_helpers, issabelPBX, portknock, prosody-auth. Inputs for T7.3-T7.8: keep every tlania-X above issabel-X <R>.1; `--check`/`--finish` in tlania-framework (finish removes leftover *_delete.sql and the marker, log to /var/log/tlania/migration.log); renamed %posttrans install_amp waits for T7.8 while the marker exists; shared unit names (storage, packetbl, festival) need guarded or $1-correct %preun in the tlania packages; T7.5-T7.7 carry unit/SELinux/nft state; T7.8 restores from the tool's dumps.

### T7.3 Migration tool
Risk: item 1 · Output: `tlania-migrate-from-issabel` (in tlania-framework; allowlisted for the old names it must read)
- [ ] Subcommands: `--check` (preconditions: bridge versions installed, free space, services state, backup present), `--prepare`, `--finish`, `--status`; idempotent; log `/var/log/tlania/migration.log`
- [ ] `--finish` (run from `%posttrans` of tlania-framework and by hand): moves leftover state, removes the marker last
- [ ] Refuses to run when preconditions fail, with the exact missing item
- [ ] Tests on a fake root for every step below
Evidence:

### T7.4 Config and path migration
Risk: item 1
- [ ] `%pretrans -p <lua>` of the owner package copies (never moves) old → new if new does not exist: `/etc/issabel.conf`, `/etc/issabelpbx.conf`, `/etc/issabel.key`, httpd confs, `fail2ban/jail.d/issabel.conf`, cron and logrotate files with local edits
- [ ] State dirs moved in `--finish`: `/var/lib/issabel` → `/var/lib/tlania`, `/var/lib/issabel-geoip`, `/var/log/issabel`, `/var/spool/issabel-mysqldbscripts`, `/usr/share/issabel` local additions (custom themes, uploaded files) — list from the inventory
- [ ] Mode, owner and SELinux context preserved (`restorecon` after move); `/etc` stays `root:root` (asserted — the paloConfig incident)
- [ ] `.rpmsave`/`.rpmnew` left by the old packages reported in the log, none silently lost
- [ ] D6: no compatibility symlinks created; old empty dirs removed
- [ ] Verify: tree diff before/after on the rehearsal = only the rename map
Evidence:

### T7.5 SELinux migration
Risk: item 2
- [ ] `%post` of tlania-framework: `semodule -i tlania.cil` first; the old `issabel` module removed in `--finish` only after the new one is loaded and files relabeled
- [ ] `file_contexts` for new paths; `restorecon -R` on all moved paths; booleans/ports from the baseline kept
- [ ] Verify: no moment with enforcing + no policy (AVC count during the transaction = 0 new); `semodule -l` shows `tlania` only
Evidence:

### T7.6 sudoers, systemd, cron, httpd
Risk: item 2
- [ ] `/etc/sudoers.d/tlania` installed and validated (`visudo -cf`) before the old file disappears; web actions never left without sudo rights mid-transaction
- [ ] Units: enabled/active state of each old unit carried to its new name in `--finish` (`tlania-firewall`, `tlania-portknock`, `tlania-geoip-update.timer`); firewall never left down: new unit started before the old is stopped, rules identical
- [ ] `tlania-firstboot` marker NOT set on upgrade (firstboot must not run again)
- [ ] httpd reload once at the end; php-fpm pool user stays `asterisk`
- [ ] Verify: `systemctl is-enabled`/`is-active` table equals baseline with names mapped; SSH and web stay reachable during the upgrade
Evidence:

### T7.7 fail2ban and nftables
Risk: item 2
- [ ] Jails/actions/filters renamed; nft tables/sets renamed; current bans exported from old sets and imported into the new ones
- [ ] Whitelist (lab phone 172.16.20.180) preserved
- [ ] Verify: `fail2ban-client status` lists `tlania*` jails with the same banned IPs; stage 10/11 tests
Evidence:

### T7.8 Database migration — own commit, own review
Risk: item 1 · Specs: D7
- [ ] MariaDB: `RENAME TABLE issabelpbx_* TO tlaniapbx_*` guarded by `information_schema` (idempotent); views/triggers/foreign keys checked; row values containing old paths or names updated by explicit per-table statements (list from T5.1), never a blind global replace
- [ ] SQLite: per database explicit `UPDATE`s for menu ids/names, ACL resources, settings keys, theme, paths; inside one transaction per file; backup copy to the migration-backup dir first
- [ ] Asterisk: AstDB families and dialplan artifacts renamed by regenerating the dialplan (`retrieve_conf`) after the table migration; `*_custom.conf` of the admin scanned and only reported (never edited): list shown at the end
- [ ] AMI user/secret references and `manager.conf` kept working
- [ ] Tests: migration on a dump of the VM DBs (from T0.6) → schema and row assertions; second run = no-op; half-migrated state (interrupted) resumes
- [ ] Verify: `mariadb-check`, SQLite `PRAGMA integrity_check` on the 20 DBs; gentle-ai review with `--escalate-item 1`
Evidence:

### T7.9 Backup and restore compatibility
Risk: item 1
- [ ] Tlania backups use new names; backup format version bumped
- [ ] Restore of an Issabel 5 backup: explicit path map + runs the T7.8 migration after `as_db` and after `as_config_files` in the right order (gotcha: `as_db` postrestore runs before `/etc/asterisk` is restored)
- [ ] Fixture: sanitized small Issabel 5 backup in `tests/fixtures/issabel5/`
- [ ] Verify: round trips — Issabel backup → Tlania restore; Tlania backup → Tlania restore
Evidence:

### T7.10 Rehearsal in a disposable environment
Route: per-action worker
- [ ] Docker stack (or a local QEMU VM) installed with `~/tlania-lab/rpms-issabel-final/` + a restore of the T0.6 backup = copy of the VM state
- [ ] Run the documented procedure end to end: bridge upgrade → `--prepare` → Tlania repo → `dnf upgrade` → `--finish`
- [ ] Repeat with an interruption in the middle of the dnf transaction (kill) → recover with `dnf history redo` / `--finish`; documented
- [ ] Runtime gate GREEN; battery parts that run in the rehearsal environment green
- [ ] Verify: procedure written as `tlania-distro/docs/upgrade/from-issabel.md` exactly as executed
Evidence:

### T7.11 Independent verification of the phase
Specs: S13 · Verification trigger: items 1, 2 named
- [ ] One independent verifier: whole feature document, baseline `pre-rename`, probe commands; verdict per task; probes added as regression tests
- [ ] One correction batch, one recheck
Evidence:

### T7.12 Atomic switch of `main`
- [ ] All 19 repos: `tlania` fast-forwarded into `main` in one session, CI green on every `main`
- [ ] Tag `tlania-0.1.0-alpha.1-rc1`
- [ ] Branch `issabel-bridge` kept (source of the bridge RPMs)
Evidence:

## Exit gate
- [ ] Rehearsal upgrade fully green, including the interrupted case
- [ ] Verifier verdict clean or blockers resolved
- [ ] `main` = Tlania in all repos, tagged rc1

## Rollback
Before T7.12: drop the commits on `tlania`. After T7.12 (no public release yet): reset `main` to `pre-rename` in all repos (needs explicit user approval: force-push on protected branches).
