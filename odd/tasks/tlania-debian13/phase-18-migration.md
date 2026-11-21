# Phase 18 — Migration from RPM systems: export on the old system, import on Tlania
Index: [../tlania-debian13.md](../tlania-debian13.md) · Specs: S2, S7, S9, S14 · Route: inline, one commit per task, high risk (persisted data) · Depends on: T15.5 seam; independent of Phases 16-17

Objective: an Issabel system (the modernized Issabel on AlmaLinux 10, and Issabel 4/5 on CentOS 7 / Rocky 8 as best effort) moves to a fresh Tlania on Debian 13 with one documented procedure and keeps its data. In-place upgrade is impossible across RPM → DEB (D22): the old system is only read; rollback is "keep using the old system". Replaces Phase 7 (bridge release and in-place migration).

Reused from Phase 7: the scriptlet audit as the list of what state exists (`docs/upgrade/scriptlet-audit.md`), the `--prepare` backup logic of `tlania-migrate-from-issabel` (config tar, SQLite `.backup` + integrity check, MariaDB dumps, SHA256SUMS) as the core of the export tool, the D7/D18 rename statements (tables `issabelpbx_*` → `tlaniapbx_*`, data rows), the Issabel 5 path map of backupengine, the T0.6 backups of the reference VM as test input. Not reused: the `issabel-bridge` packages (tagged `el10-bridge-final`, archived).

Test sources (never the production PBX, never the reference VM, both untouchable): (a) the T0.6 backups of the reference VM already in `/home/desarrollo/tlania-lab/`; (b) a throwaway EL10 guest installed in local QEMU from the EL10 Tlania/Issabel image and loaded with test data; (c) an Issabel 5 (Rocky 8) container/guest built from the `pre-rename` RPMs or the public Issabel ISO, for the best-effort path.

## Entry criteria
- [ ] T15.5 seam install green (there is a Tlania to import into)

## Tasks

### T18.1 Inventory of state to migrate
Risk: item 1 · Output: `docs/migration/state-inventory.md`
- [ ] Table: item, where it lives on EL (Issabel 5 / modernized Issabel), where it lives on Tlania Debian, format change, owner/mode, how it is verified. Items: MariaDB `asterisk`, `asteriskcdrdb`, `meetme`, mail/roundcube DBs; SQLite `/var/www/db/*.db` (menu, ACL, settings, users); `/etc/asterisk/*_custom.conf` and other hand-edited files (never generated ones); astdb as text; voicemail, monitor/recordings, custom sounds, MOH, fax; mail spool (Cyrus → Cyrus 3.10) and sasldb users; TLS certificates; firewall rules, port-knock users, fail2ban whitelist; DHCP/TFTP/endpoint files; network identity (reported, not applied); cron jobs added by the admin (reported)
- [ ] Explicitly not migrated, with the reason (OS users, SELinux state, package list, generated dialplan, firewalld state)
Evidence:

### T18.2 Export tool `tlania-export`
Risk: item 1 (reads production data; must never change the source)
- [ ] One self-contained script (bash + the tools every EL7/8/10 has; no package install on the source), read-only on the source: refuses to run if it would need to stop a service; `mysqldump --single-transaction`; SQLite `.backup`; tar with ACLs/xattrs; writes only under the output directory; free-space check (2× data); `--dry-run` lists what would be exported with sizes
- [ ] Output: one directory/tarball with `manifest.json` (format version, source OS, GUI/Asterisk/MariaDB/PHP versions, package list with versions, per-item sha256, sizes, warnings) + optional encryption with a passphrase (`gpg --symmetric`), since it holds password hashes and secrets
- [ ] Shipped in tlania-framework and downloadable alone (signed, with checksum) so the admin can run it before owning a Tlania machine
- [ ] Tests: fake-root unit tests (ported from the bridge tool's 28 checks); run against test sources (b) and (c): source filesystem checksum before = after (nothing changed outside the output dir)
Evidence:

### T18.3 Import tool `tlania-import`
Risk: item 1
- [ ] On a fresh Tlania only (refuses if the system already has extensions or users: there is no merge mode in v1); refuses unknown manifest versions and checksum mismatches; `--dry-run` with a full report; stages under `/var/tmp`, never `/tmp` (tmpfs on trixie)
- [ ] Order: stop asterisk → restore point of the fresh system (own backup) → load MariaDB dumps (charset/collation handling for 5.5/10.x → 11.8: `utf8` → `utf8mb4` policy decided and tested, strict-mode fixes listed per table) → run the normal schema migrations of every module → D7 table rename + D18 data-row statements → SQLite DBs with the menu/ACL re-merged by the framework trigger (module set may differ) → files with path map and owner by name → sasldb and mail spool → regenerate the dialplan (`install_amp`/reload; generated confs never copied) → firewall rules converted to the nftables model → start services → verification report
- [ ] Idempotent and resumable: a failed step leaves a state file; re-run continues or `--rollback` returns to the restore point
- [ ] Passwords: admin GUI hash and MariaDB credentials handled explicitly (formats listed in T18.1); nothing printed to logs
- [ ] Tests: unit tests per step on a fake root; end-to-end in the Proxmox LXC/VM from each test source
Evidence:

### T18.4 Database migration — own commit, own review
Risk: item 1
- [ ] Every statement of the rename/data migration listed with its source (inventory T5.1), idempotent, wrapped per table, verified by row counts before/after and a checksum of untouched columns
- [ ] Restore of an Issabel 5 GUI backup (`backupengine`) on Tlania Debian uses the same path map and statements; test with a real Issabel 5 backup file from the lab backups
- [ ] gentle-ai review escalated (item 1)
Evidence:

### T18.5 Rehearsal
- [ ] Source (b) loaded with: extensions, trunks, queues, IVR with custom recordings, voicemail messages, CDR rows, a mailbox with mail, firewall rules, a port-knock user → export → fresh Tlania in the Proxmox lab → import
- [ ] Assertions one by one: counts (extensions, CDR, voicemail files, mail messages), GUI login with the old admin password, an internal call between two imported extensions with SIPp/baresip, voicemail playback, mail readable, firewall rules active, 0 failed units
- [ ] Rehearsal from the T0.6 backups of the reference VM (the real data shape) — files only, the VM is not touched
- [ ] Best effort: source (c) Issabel 5; differences documented as known limits
- [ ] Rollback proof: failed import (injected error) → `--rollback` → system equals the restore point
Evidence:

### T18.6 Independent verification
- [ ] Independent verifier with the whole feature document, the baseline commit and the probe commands (Risk item 1); blockers get one correction batch
- [ ] Manual page `docs/manual/07-migracion-desde-issabel.md` rewritten: what is supported, the two commands, time and space estimates from the rehearsal, how to go back
Evidence:

## Exit gate
- [ ] Rehearsal green from sources (a) and (b); (c) documented
- [ ] Source systems provably unchanged by the export
- [ ] Verifier verdict per S#

## Rollback
The old system is never modified: rollback is to keep using it. On the Tlania side `tlania-import --rollback` or reinstall.
