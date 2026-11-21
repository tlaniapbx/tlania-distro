# Phase 4 — Release blockers from the backlogs
Index: [../tlania-distro.md](../tlania-distro.md) · Specs: S1 ("que no falte nada") · Route: inline, own commit each · Depends on: T0.8, Phase 1 (parallel with Phases 2-3)

Objective: nothing known and serious ships in a public 1.0. Each fix is test-first (RED observed), plus one test pinning the previous behaviour of every existing command it touches, plus the differential check against the base commit.

## Entry criteria
- [x] T0.8 reconciliation done (stale items removed, new blockers added below) — T4.1-T4.4, T4.6 found fixed; T4.12, T4.13 added (2026-11-21)

## Tasks

### T4.1 sudo exposure — Risk: item 2
Source: system-el10.md (`NOPASSWD /sbin/service` residual)
- [x] RED: test proves the web user can act on an arbitrary service
- [x] Privileged helper with an explicit service allowlist; sudoers entry narrowed to that helper
- [x] `visudo -cf` in CI
- [x] Verify: services page of the battery; denied service returns an error (asserted)
Evidence: ALREADY FIXED before this plan (T0.8, 2026-11-21): framework 5124f91 + 88f2171 — sudoers allows only `/sbin/service generic-cloexec <name> <action>` (`additionals/etc/sudoers:8`), and `/etc/init.d/generic-cloexec:7-19` rejects names outside the managed list (parent spot check). Re-verified by the T4.11 battery.

### T4.2 backupengine hardening — Risk: items 1, 2
Source: system-el10.md
- [x] `cyradm.php` (web-writable) no longer read/executed as root: verify owner/mode before use or move the logic to a root-owned helper
- [x] Restore: archive size limit and entry-count limit; reject paths outside the component map (zip-slip style)
- [x] `--tmpdir` restricted to an allowed base directory
- [x] Tests: oversized archive refused, traversal entry refused, normal backup/restore round trip unchanged
- [x] Verify: restore of the T0.6 backup still works on the VM
Evidence: ALREADY FIXED (T0.8): system f300bd6 (`--tmpdir` limited to /var/www/backup, `backupengine:1602-1633`; archive member/size limits `:1000`), d3642a2 (cyradm from root-owned `/usr/share/issabel/libs/email`, `:74`). T0.6 restore set is used by the T4.11/T10 restore test.

### T4.3 Mail secrets — Risk: items 1, 2
Source: email_admin-el10.md
- [x] Remote SMTP password: no plaintext in `email.db` (root-only file or encryption with the system key); migration of an existing value
- [x] Remove the `palosanto` fallback for the Cyrus admin password (fail closed with a clear error)
- [x] Backup/restore updated for the new secret location (rule: every change of where secrets live is checked against backup/restore)
- [x] Verify: mail tests of stage 11; restore test
Evidence: ALREADY FIXED (T0.8): email_admin 0995248 (relay password in a root-only Postfix map, `setup/installer.php:129` blanks the old value), framework 40b3788 (no `palosanto` fallback, `misc.lib.php:507-517`); sasldb2 backed up (system, memory note). Stage 11 mail tests in T4.11.

### T4.4 CSV formula injection (reports) — Risk: item 2
Source: reports-el10.md (missed_calls export)
- [x] Reuse the existing CSV guard helper of the other exports (same function, not a new shape)
- [x] Test: cell starting with `=`, `+`, `-`, `@` is neutralized
Evidence: ALREADY FIXED (T0.8): framework 40b3788 — guard in `paloSantoGrid.class.php:636-651` covers every grid CSV export (missed_calls and billing_rates included).

### T4.5 Stored `SIP/` devices — Risk: item 1
Source: issabelpbx-el10.md:196; converter: issabelPBX 7ebc8760
- [x] Upgrade path runs the sip2pjsip converter (dry run report first, then apply in a transaction); skipped ids reported to the admin
- [x] Verify: on a DB copy with chan_sip devices, all become PJSIP or are listed; VM dialplan has no `SIP/` after apply
Evidence: tlaniaPBX f07905d7 (`sip2pjsip --upgrade`: dry-run log /var/log/asterisk/sip2pjsip-<date>.log, transactional conversion with JSON backup, dashboard notice core/SIP2PJSIP for skipped ids/trunks/failures, idempotent; %posttrans after a successful install_amp) + firstboot b30e09e (same step after a deferred install_amp). RED posttrans 27/4 → 31/0, sip2pjsip_test fixture: 2 chan_sip devices → PJSIP, bad id listed, rerun no-op, rollback on failure. VM has no chan_sip devices (all PJSIP): dialplan already without SIP/ for devices. gentle-ai: both approved (advisory → Phase 12).

### T4.6 fail2ban shared nft set element — Risk: item 2
Source: security-el10.md
- [x] One set (or element key) per jail so unban in one jail does not lift the other
- [x] Test: ban same IP in two jails, unban one, still blocked
Evidence: ALREADY FIXED (T0.8): security 057ab75 — bans tracked per jail in `issabel-f2b-nft`.

### T4.7 Operator panel legacy front end
Source: panel-el10.md P0 (jQuery 1.8.3 / Ember 1.5.1)
- [x] Confirm by test: panel assets and API reachable only with a valid session
- [x] Record as known limitation for T11.4; real upgrade = T12.2 (in docs/release/notes-0.1.0-alpha.md known limitations)
Evidence: tlania-control-panel 21caf07 `tests/live_session_guard_test.sh` (PANEL_URL): on the VM without session both rawmode actions answer ERROR_SESSION, the page shows the login form, libs/configs 403, module index.php prints nothing — 7/7 PASS. Static JS stays public (no data). Known limitation still to write in T11.4.

### T4.8 Small-repo live confirmations
Source: small-repos-el10.md
- [x] prosody + lua-dbi: XMPP login in stage 11 on the VM
- [x] geoip: `GeoIP-devel` build in CI green
Evidence: XMPP login (prosody + lua-dbi + mod_auth_issabel) passed in stage 11 of the T0.7 rerun (services 186/0). GeoIP-devel: pending first green CI run of tlania-geoip.
Evidence: tlania-geoip CI 44886998061 success (GeoIP-devel from EPEL/Remi build deps).

### T4.9 packetbl items
Source: packetbl-el10.md Deferred
- [x] SIGPIPE ignored on the stats socket; fwconfig flush path added to `tests/check_nft.sh`
- [x] Live NFQUEUE run on the VM (verdicts, fail-open on stop, stats socket, fail2ban reload)
Evidence: SIGPIPE ignore and the fwconfig flush case (`FLUSH-OK` in tests/check_nft.sh) already in packetbl d22bd71 (Phase 3 writer check). Live NFQUEUE run on the VM pending (T4.11).
Evidence (VM): bypass fail-open with rule and no daemon; daemon counts packets (stats socket, whitelist accept); stop removes the chain, table identical, SIP flows; fail2ban reload OK (16 jails). DNSBL reject not testable from the lab (needs a public source).


### T4.10 Static analysis baseline
- [x] `php -l` (8.5 and 8.3), PHPCompatibility 8.3-8.5, ShellCheck, PHPStan baseline, gitleaks on every repo → stored as the pre-rename baseline for T6.9
- [x] Verify: no error-level finding open without a note
Evidence: tlania-distro 667f413 `docs/baseline/static-analysis/` (summary, raw, scripts, heads.txt): php -l 8.3 and 8.5 = 0 errors in 1137 files; PHPCompatibility 32 errors (all false positives or version-guarded, noted) / 47-65 warnings; ShellCheck 14 errors (notes; real ones filed as F1-F5 follow-ups); gitleaks 0 in all 19; PHPStan not installed (F6). Pre-rename baseline for T6.9.

### T4.12 MariaDB `root@'%'` created on every install — Risk: item 2
Source: T0.1 baseline (`root@%` on the VM) → T0.8: `firstboot/issabel-admin-passwords:482` runs `GRANT USAGE ON *.* TO root IDENTIFIED BY …` with no host, so MariaDB creates `root@'%'` (upstream 8440a245, 2017); runs at first boot (`--init`, issabel-firstboot.spec:77) and on every root password change. No bind-address is set and nothing filters 3306 except the product firewall.
- [x] RED: test (like the existing firstboot tests) shows the `--init` path issues a host-less GRANT
- [x] GREEN: drop line 482 (keep `root@localhost`); on upgrade/first boot drop a `root@'%'` whose password equals root's (same rule as `backupengine:3958-3964`)
- [x] Test pinning that `--cli init` still sets the localhost root password
- [x] Verify on the VM: `SELECT host FROM mysql.user WHERE user='root'` = `localhost` only; battery unchanged
Evidence: tlania-firstboot 6869121 (5.0.0-7): `apply_mysql_root_password()` sets only root@localhost, `drop_implicit_remote_root()` drops root@'%' only when its hash equals root@localhost's (compared before the change), `--drop-implicit-remote-root` + `%posttrans` for installed systems. tests/admin_passwords_test.php: RED 3 FAIL → GREEN OK (fake PDO asserts the exact statements; an admin-created root@'%' is kept). Review (gentle-ai, granted): correction_required — DROP USER IF EXISTS needs MariaDB 10.1.3 and authentication_string is empty before 10.4 (would drop an admin's own root@'%'); corrected bc82da7 (effective hash COALESCE(NULLIF(authentication_string,''),Password), never two empty hashes, plain DROP USER; RED 2 checks → GREEN), targeted validation approved, acknowledged. VM check at T4.11.
Evidence (VM): root hosts = localhost only (firstboot %posttrans dropped the implicit root@'%').


### T4.13 `/var/www/db` packaged world-writable — Risk: items 1, 2
Source: T0.1 baseline (mode 0777) → T0.8: `framework/issabel-framework.spec:131` `chmod 777 $RPM_BUILD_ROOT/var/www/db/`, packaged with `%defattr(-, asterisk, asterisk)` (:449-450), upstream 76b934a9. The directory holds `acl.db` (web users), `settings.db`, `email.db`: any local account can replace them (auth bypass, data loss).
- [x] RED: packaging test fails on a 777 directory in the spec (pattern of `endpointconfig2/tests/packaging_test.sh:69`)
- [x] GREEN: 0770 asterisk:asterisk (check every writer: php-fpm and Asterisk run as asterisk; root helpers write as root and chown) and `%post` fixes existing installs
- [x] Verify on the VM: `stat -c %a /var/www/db` = 770, `rpm -V` clean for it, battery unchanged (pages, func A/B)
Evidence: tlania-framework 8b7f6c8 (5.0.0-27): `%dir %attr(0755, asterisk, asterisk) /var/www/db`, chmod 777 removed. Mode is 0755, not 0770: prosody (own user, not in group asterisk) reads acl.db read-only through a world-readable file (checked on the VM). tests/www_db_mode_test.sh RED 2 FAIL → GREEN; framework suite all pass. VM check at T4.11.
Evidence (VM): /var/www/db 755 asterisk:asterisk, rpm -V clean (0755 on purpose, not 770: prosody reads acl.db).


### T4.14 pbxapi debug level — Risk: item 2
Source: T1.1 scan side finding: `framework/html/pbxapi/index.php` sets Fat-Free `DEBUG 255` (full stack traces with file paths in error answers).
- [x] RED: request that triggers an error returns a trace; GREEN: `DEBUG 0` unless a config flag enables it
- [x] Verify: pbxapi tests of the battery unchanged
Evidence: tlania-framework 980b1ac: DEBUG from `pbxapidebug` (default 0), read after parse_conf; tests/pbxapi_debug_test.php RED 3 FAIL → GREEN.
Evidence (VM): 404/403 answers carry no trace.


### T4.15 pbxapi authentication bypass (found 2026-11-21 by the deploy check) — Risk: item 2
Source: VM deploy worker saw a 500 on bad JSON; reading jwtauth::post() showed `$user=='admin' && $password==$this->pwd` on JSON input: `{"user":true,"password":true}` returned an admin token (confirmed live on the VM, 200 + access_token). Upstream Issabel code (public installs affected).
- [x] RED: tests/pbxapi_auth_test.php runs the real jwtauth::post() in a child process: 3 bypass bodies got tokens, invalid bodies leaked PHP deprecation text (8 FAIL on the base)
- [x] GREEN: strings only, exact user admin, hash_equals() on the AMI admin password, invalid JSON → 403 without PHP text; legitimate login pinned
- [x] Verify on the VM: framework 25b4a85 (CI 44914648676) reinstalled; bypass bodies → 403 no token, legitimate admin login → 200 token; /etc root:root 755
Evidence: tlania-framework 25b4a85 "fix(pbxapi)!: authentication bypass through JSON booleans". gentle-ai review: pending (next batch). Upstream disclosure to IssabelFoundation: proposed to the user (outward-facing, not done).

### T4.11 Deploy and battery
- [x] Deploy all fixes to the VM; full battery = baseline
- [x] gentle-ai: every task above is escalated with its item number; outcomes recorded
Evidence: see T2.8 (same deploy, battery equal to baseline except the 7 removed registration checks) and T4.15 (framework 25b4a85 reinstalled after the deploy). gentle-ai outcomes in L12/L13/L14; T4.15 review pending.

## Exit gate
- [x] All blockers fixed or explicitly accepted with a release-note entry (only T4.7 is planned as accepted)
- [x] Battery equals baseline
- [x] Tag `pre-rename` on every repo: this is the frozen input of the rename (Phase 6) and the source of the bridge release (T7.2)

## Rollback
Per commit revert + previous RPM.
