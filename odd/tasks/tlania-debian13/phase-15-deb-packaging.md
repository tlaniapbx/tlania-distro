# Phase 15 — DEB packaging of the 22 packages
Index: [../tlania-debian13.md](../tlania-debian13.md) · Specs: S7, S8, S9, S11, S14 · Route: inline pilot, then parallel writers (disjoint repos) · Depends on: Phase 14 exit gate (T15.1 may start after T13.3 S-AST)

Objective: every component builds as a policy-clean Debian package in `debian:13`, installs, upgrades, removes and purges cleanly, and the whole set installs together into a working system. The RPM spec and EL CI leave the `debian13` branch repo by repo as its `.deb` job goes green.

Conventions (D24-D26): source format `3.0 (native)` in each repo (`debian/` lives with the code), `debhelper-compat (= 13)`, `Rules-Requires-Root: no`; versions continue the component numbering as native versions (`5.0.0.<n>`, monotonic above the RPM release) — the product version stays only in `tlania-release`; package names unchanged (`tlania-*`) except that Debian requires lower-case names: the package of repo `tlaniaPBX` is `tlaniapbx`, and `tlania-email_admin`, `tlania-my_extension`, `tlania-config_helpers` become `tlania-email-admin`, `tlania-my-extension`, `tlania-config-helpers` (underscore is not allowed in package names; repo names stay); no `Obsoletes`-style relations to `issabel-*` (no in-place upgrade path, S9 amended).

Scriptlet mapping (inventory §6): `%pre` preversion files → `postinst configure "$2"`; `%post` → `postinst configure` idempotent; `%preun`/`%postun` → `prerm remove` / `postrm remove|purge` (data dropped only on purge, and only what the package created); `%posttrans` and cross-package order → dpkg file triggers.

## Entry criteria
- [ ] Phase 14 exit gate
- [ ] T13.4 CI skeleton green on the pilot

## Tasks

### T15.1 `tlania-asterisk` (compiled)
Risk: item 5 · repo tlania-asterisk
- [ ] `debian/` with explicit Build-Depends (research §3), bundled pjproject, the D8 module list, no native CPU flags, hardening flags; binary packages `tlania-asterisk`, `-dev`, `-dahdi` (chan_dahdi, optional), `-odbc`, `-sounds-core-{en,es}`, `-moh`; `Provides/Conflicts/Replaces: asterisk`; `sysusers.d` (user asterisk), `tmpfiles.d`, native systemd unit, logrotate with `su asterisk asterisk`
- [ ] Tests: metadata test (ported `rpm_metadata_test.sh`), unit start in the docker base, `core show version`, module list equals the EL10 build list minus the documented differences
- [ ] Verify: lintian without errors; binary runs on the `qemu64` guest
Evidence:

### T15.2 Framework package and the trigger mechanism
Risk: items 1, 3 · repo tlania-framework
- [ ] Declarative fragments: each module ships `/usr/share/tlania/module_installer/<pkg>/` (menu.xml, db schema, installer hook) as today; tlania-framework declares `interest-noawait /usr/share/tlania/module_installer` and its `postinst triggered` runs one idempotent pass: `tlania-menumerge`, `tlania-dbprocess install|update` (decided by a per-module applied-version record in `/var/lib/tlania/modules/<pkg>.version`), module `installer.php` as asterisk
- [ ] `postinst configure`: user/group, drop-ins enabled (`a2enconf`, pool), random pbxapi key, JWT secret, DB bootstrap, apache/php-fpm reload through `deb-systemd-invoke`; nothing edits another package's conffile
- [ ] `prerm`/`postrm`: remove → disable drop-ins; purge → remove `/var/www/db`, `/var/lib/tlania`, generated config (asked nothing; documented)
- [ ] Module removal: `postrm remove` of a module activates a framework trigger that runs `tlania-menuremove` and `dbprocess delete` for modules whose installer dir disappeared (no destructive action on upgrade: the EL obsoletion hazard of D16 cannot recur)
- [ ] Tests: trigger pass idempotent (run twice = no diff); install, upgrade from the previous version, remove, purge, reinstall in the docker base with assertions on menu rows, ACL rows, DBs (ported from `obsoletion_red.sh` logic)
- [ ] Verify: piuparts clean (install/upgrade/purge leaves no file)
Evidence:

### T15.3 Pilot review and writer brief
- [ ] After T15.1-T15.2: write `docs/debian/packaging-guide.md` (templates of control/rules/maintscripts/triggers, the mapping table, lintian overrides policy, how tests assert packaging without parsing a spec)
- [ ] Independent verifier on T15.2 (Risk item 1: maintainer scripts touching persisted data)
Evidence:

### T15.4 Remaining components in parallel
Writers launched together, disjoint repos, each with `## Allowed edit surfaces`, the guide of T15.3 and the invariants (reuse the framework trigger; never run menumerge/dbprocess directly from a module postinst; drop-ins only; data removed only on purge):
- [ ] W1 tlaniaPBX (`install_amp` deferred when Asterisk/MariaDB are not running — marker `/installamp` kept; post-install-amp hooks; `sip2pjsip --upgrade`) — Risk item 1, own verifier
- [ ] W2 tlania-firstboot, tlania-config_helpers, tlania-release pieces that touch first boot
- [ ] W3 tlania-pbx, tlania-my_extension, tlania-extras, tlania-control-panel
- [ ] W4 tlania-system, tlania-storage, tlania-reports, tlania-agenda
- [ ] W5 tlania-security, tlania-portknock (compiled), tlania-packetbl (compiled), tlania-geoip (compiled, bundled libGeoIP)
- [ ] W6 tlania-email_admin, tlania-prosody-auth, tlania-endpointconfig2
- [ ] Per repo: packaging tests rewritten to assert on the built `.deb` (`dpkg-deb -I/-c`, maintainer script behaviour in a container) instead of spec text; Release pins replaced by a changelog-version check; `debian/copyright` in DEP-5 from `NOTICE`/`THIRD_PARTY.md`; RPM spec and `el10.*` CI removed from `debian13`
- [ ] Each diff checked against its surface; CI `deb13` green per repo
Evidence:

### T15.5 Seam install (once)
- [ ] All `.deb` from `debian13` installed together in a clean `debian:13` systemd container and in the Proxmox LXC: one `apt install tlania` (metapackage from Phase 16 draft or an explicit list); first boot; every menu page 200; func A/B green; `/admin/config.php` without separate login
- [ ] Remove/purge of the whole set leaves the base system clean (file list diff)
- [ ] Docker test stack rebuilt on `tlania/base:deb13` (layers build `.deb` instead of RPM); smoke green
Evidence:

### T15.6 Static analysis and gates
- [ ] lintian: no errors; overrides file with a reason per tag; ShellCheck on every maintainer script; `php -l`, PHPCompatibility
- [ ] Source gate, endpoint gate green; package gate ported to `.deb` (`no_issabel_deb.sh`: names, paths, maintainer scripts, control fields)
- [ ] gentle-ai assess per work unit; T15.1, T15.2, W1 escalated
Evidence:

## Exit gate
- [ ] 22 packages build in CI from `debian13`
- [ ] Seam install green in container and LXC
- [ ] No `.spec` left on `debian13`; `el10-final` tags intact

## Rollback
`debian13` branches only.
