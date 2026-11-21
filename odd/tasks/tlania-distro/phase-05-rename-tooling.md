# Phase 5 — Rename tooling: inventory, map, renamer, gate
Index: [../tlania-distro.md](../tlania-distro.md) · Specs: S3, S8, S9, S10, S13 · Route: T5.1 delegated explorer (mapping trigger), rest inline · Depends on: Phase 1 (can be built while Phases 2-4 run; final dry run needs tag `pre-rename`)

Objective: make the issabel → tlania rename a deterministic, reviewable, repeatable operation. The tool, the map and the allowlist are small and get the real review; the huge output is then mechanical.

## Entry criteria
- [ ] Phase 1 exit gate

## Tasks

### T5.1 Inventory of every occurrence class
Route: delegated (one read-only explorer; ~8.4k lines in 19 repos) · Output: `tlania-distro/rename/inventory.md` (≤ 2k-token summary + per-class files)
- [ ] File and directory names containing `issabel` (any case)
- [ ] Packages and spec fields: Name, Summary, Requires, `%files` paths, scriptlet calls
- [ ] Filesystem paths (VM list in the index log L5): `/etc/issabel.conf` (142 refs), `/etc/issabelpbx.conf` (100), `/etc/issabel.key` (23), `/usr/share/issabel` (99 files), `/usr/libexec/issabel*`, `/usr/sbin/issabel*`, 14 `/usr/bin/issabel-*`, `/var/lib/issabel*`, `/var/log/issabel`, `/var/spool/issabel-mysqldbscripts`, `/run/issabel-*`, httpd/cron/logrotate/sudoers file names
- [ ] systemd units; SELinux module and type names; fail2ban jails/actions/filters; nft table/set names
- [ ] MariaDB: table names (`issabelpbx_settings`, `issabelpbx_log`, `issabelpbx_users`, `issabelpbx_users_settings`, others), column names, **row values** (settings keys, paths stored in tables, cron entries, menu ids)
- [ ] SQLite: schema and **row values** per database (from `baseline/sqlite-issabel-rows.txt`): menu ids/names, ACL resources, theme names, settings
- [ ] Asterisk: AstDB families, dialplan contexts/macros, AMI users, `*_custom.conf` includes, AGI script names, config comments used as markers
- [ ] PHP: classes (`IssabelSmarty`…), functions, constants, globals, session keys, cookie names; JS globals; CSS classes/ids; Smarty variables and plugin names
- [ ] i18n: keys and values (5,637 lang lines), `.po` msgids vs msgstr
- [ ] Wire/API names: REST paths (`pbxapi`), SOAP, AMI event names, HTTP headers, provisioning URLs phones already use (`/issabel-endpointconfig`?)
- [ ] Things external systems hold: paths inside existing backups, phone provisioning URLs, cron of users, the lab phone config
- [ ] Verify: parent spot check of one class; classes marked "persisted" or "external contract" are flagged for Phase 7
Evidence:

### T5.2 Rename map
Risk: item 3 · Output: `tlania-distro/rename/map.tsv`
- [ ] Ordered rules, longest first, case-preserving: `IssabelPBX→TlaniaPBX`, `issabelPBX→tlaniaPBX`, `issabelpbx→tlaniapbx`, `ISSABELPBX→TLANIAPBX`, `Issabel→Tlania`, `issabel→tlania`, `ISSABEL→TLANIA`
- [ ] Explicit entries where the generic rule is wrong or ambiguous: `panel-issabel5→tlania-control-panel`, `Issabel5→Tlania1`? (decide per occurrence), version strings, `issabel_logo_*` → new asset names
- [ ] Exceptions that must NOT follow the generic rule listed with reason (wire names kept for compatibility are decided here, e.g. phone provisioning URL: keep old URL as an alias route in httpd → recorded as allowlisted)
- [ ] Verify: every inventory class resolves to exactly one rule or one exception
Evidence:

### T5.3 Allowlist (what keeps the word Issabel)
Risk: item 3 · Output: `tlania-distro/rename/keep.txt` (path globs + line regexes)
- [ ] License/copyright header lines in the leading comment block (`Copyright`, `©`, `(C)`, `Issabel Foundation`, `PaloSanto`, `www.issabel.org` in headers)
- [ ] `LICENSE*`, `NOTICE`, `THIRD_PARTY.md`, credits sentence "basada en Issabel" (README, About page, spec `%description`)
- [ ] `%changelog` entries dated before the rename
- [ ] Spec lines `Obsoletes|Provides|Conflicts` for `issabel-*`/`elastix-*`
- [ ] Migration code: `tlania-migrate-from-issabel` (T7.3), `issabel_migration*.sh` content that reads old systems, backup restore path map (T7.9), `tests/fixtures/issabel5/**`
- [ ] Vendored third-party directories (T1.3), `build/**` legacy trees, binary files
- [ ] Verify: each entry has a one-line reason; no entry is a bare directory wider than needed
Evidence:

### T5.4 The renamer
Test-first · Output: `tlania-distro/rename/tlania-rename` (Python 3 stdlib) + `tests/test_rename.py`
- [ ] RED tests: case preservation; longest match; header allowlist; changelog cutoff; Obsoletes lines; binary skip; file/dir rename (deepest first); spec `%files` path consistency; idempotency (second run = 0 changes); refuses dirty tree; symlink targets; file mode preserved
- [ ] `--dry-run`: report per repo — renames, hits per class, allowlisted hits, **unclassified hits** (must be 0 to apply)
- [ ] `--apply`: `git mv` then content replace; writes `rename-report.json` (tool version, map hash, counts)
- [ ] i18n safety: never changes a `.po` msgid without changing the caller key; `.mo` regenerated, not edited
- [ ] GREEN: tests pass
- [ ] Verify: dry run on a copy of `tlania-framework` at tag `pre-rename` reviewed by hand (sample 50 hits across classes)
Evidence:

### T5.5 Gate tests (RED now, GREEN after Phase 6)
Output: `tests/no_issabel_test.sh` (identical in every repo, synced like el10.sh) + web check in the VM battery
- [ ] Source gate: fails on any `issabel` (case-insensitive) in names or contents outside `keep.txt`
- [ ] Package gate (CI): `rpm -qlp` + scriptlets of every built RPM contain no `issabel` outside allowlisted Obsoletes/Provides/migration tool
- [ ] Web gate (battery): crawl all pages + issabelPBX module pages, HTML has no `issabel` except the credits page
- [ ] Runtime gate (VM): no `issabel` in `systemctl list-units`, `semodule -l`, `fail2ban-client status`, `nft list tables`, MariaDB table names, `ls` of the path list
- [ ] RED observed and counts recorded
Evidence:

### T5.6 Review of the tool, map and allowlist
Specs: S13 · Risk: item 3
- [ ] gentle-ai assess with `--escalate-item 3`; follow the returned transitions if `review_due`
- [ ] Independent verifier on tool + map + allowlist (named high-risk item 3)
- [ ] Corrections bounded: one batch, one recheck
Evidence:

## Exit gate
- [ ] Renamer tests green; dry run on all 19 repos at `pre-rename` reports 0 unclassified hits
- [ ] Map and allowlist reviewed
- [ ] Gates exist and are RED for the right reason

## Rollback
None needed: nothing is renamed in this phase.
