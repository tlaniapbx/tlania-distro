# Phase 20 — Documentation, publication, release 0.1.0 alpha
Index: [../tlania-debian13.md](../tlania-debian13.md) · Specs: S4, S11, S14, S16 · Route: inline · Depends on: Phase 19 exit gate

Objective: Tlania 0.1.0 alpha on Debian 13 is public: code, signed APT repository (testing channel), ISO, manual, licenses and credits in order. Replaces Phase 11 of the earlier plan; its drafts are the starting point.

Inherited drafts (tlania-distro `main`): `docs/manual/` 16 pages in Spanish with a "Fuentes" table per page; `LEGAL.md`; `docs/release/notes-0.1.0-alpha.md`, `key-rotation.md`, `repository.md`; `THIRD_PARTY.md`/`NOTICE` in every repo with no unknown license left; `docs/baseline/licenses.md`.

State of the drafts read on 2026-11-21 (what this phase starts from):
- Every manual page, `LEGAL.md`, the release notes and the `NOTICE` of all 22 repos describe the AlmaLinux 10 line (the `NOTICE` files carry the AlmaLinux sentence of the old D1). The "Fuentes" tables point at EL-line evidence (`tlaniaPBX/docs/modernization/install-el10/*`, `docs/installer/prototypes.md`, phase files 7-10).
- Open `<<…>>` markers: page 02 (2), 03 (2), 04 (1), 05 (2), 07 (7), 08 (3), 12 (1), 13 (2), 14 (3), 15 (1), `LEGAL.md` (3), release notes (6). Pages 01, 06, 09, 10, 11 have none but are EL-specific in content.
- Component READMEs still carry the old "Modernización (este fork)" sections (old fork URLs, AlmaLinux 10, PHP 8.5, RPM spec notes) and, in several repos, the upstream ASCII banner.
- tlania-distro tips hold lab addresses in 16 tracked files (`odd/` 10, `docs/` 5 incl. `docs/proxmox-lab.md` and `docs/baseline/vm-2026-11/`, others 1), absolute home paths in about 30 files; tlaniaPBX 6 files, tlania-packetbl 4, tlania-security 1 (counts from `git grep` on the tips; history not yet scanned).
- Refs that exist today and become public with a visibility switch: branches `main`, `debian13`, `tlania`, `issabel-bridge` (15 repos), `bridge-tests` (tlania-distro); tags `el10-final`, `el10-bridge-final`, `pre-rename`, `pre-rename-packaged`; later `main-before-debian13` (T19.1), the rc tags and `v0.1.0-alpha.1`.

## Entry criteria
- [ ] Phase 19 exit gate
- [ ] User answers pending: U7 (go public) at T20.6; disclosure of the pbxapi bypass to IssabelFoundation (asked, not answered)
- [ ] Inputs present: `docs/installer/results.md` rewritten (T17.5, T19.6), `docs/release/repository.md` and `updates.md` for APT (T16.2, T16.4), `docs/migration/state-inventory.md` (T18.1), the rehearsal numbers (T18.5, T19.5), the DAHDI result (T19.4), the final known-limits list (Phase 19 exit gate), the spike results S-KEY, S-MAIL, S-F2B, S-APPARMOR, S-DB (T13.3)

## Parallel units (D39)
Drafting may start alongside Phases 17-19 (index, "Order and parallelism"); boxes are ticked only after the evidence exists. Units launched together, parent owns git and the seam check:

| Unit | Task | Allowed edit surface (tlania-distro unless said) |
|---|---|---|
| W-A install pages | T20.1a | `docs/manual/README.md`, `docs/manual/01-*.md` … `docs/manual/06-*.md` |
| W-B operation pages | T20.1b | `docs/manual/08-*.md`, `docs/manual/09-*.md`, `docs/manual/1[0-5]-*.md` |
| W-C legal and notes | T20.3, T20.4 | `LEGAL.md`, `NOTICE`, `docs/release/notes-0.1.0-alpha.md`, `docs/release/key-rotation.md`, `docs/baseline/licenses.md` |
| W-D READMEs | T20.2 | `README.md` and `NOTICE` at the root of each of the 21 code repos; `README.md`, `CONTRIBUTING.md`, `SECURITY.md` of tlania-distro |

- Page 07 is written by T18.6 (one owner); W-A/W-B only link to it. `docs/manual/README.md` (index) is owned by W-A; W-B reports its title changes to the parent.
- Invariants every writer is told: the D23 sentence verbatim ("Tlania se distribuye con paquetes de Debian 13; Tlania no es Debian ni está respaldada por el proyecto Debian."); product string "Tlania 0.1.0 alpha" and "prueba de concepto, no apta para producción"; ISO name `tlania-0.1.0-alpha.1-amd64.iso`, label `TLANIA-0-1-ALPHA-AMD64`; suites `tlania-13-testing` (enabled) and `tlania-13` (disabled, D21); the key fingerprint is copied from `docs/release/key-rotation.md` only; binary package names of D24; each page keeps its "Fuentes" table (fact or command → `path:line` or task evidence) and ends with "Marcadores pendientes: Ninguno."; no lab address, phone number, e-mail address or home path; Spanish, neutral register; no command that was not executed.
- Seam check (parent, once): link check over `docs/` and the READMEs, `grep -rn '<<' docs/manual LEGAL.md docs/release` = 0, source gate (`rename/gate/no_issabel_test.sh`) green, gitleaks on the diff.
- Independent verifier: T20.5 only (Risk item 2): a second read-only agent re-runs the scans from the commands in the audit report before the U7 presentation, because a miss cannot be undone after T20.6. Docs units are passive content: structural readback, no verifier.

## Tasks

### T20.1 Manual (Spanish) · skill: cognitive-doc-design
Risk: none (passive documentation; wrong commands are caught by the trace box) · repo tlania-distro `docs/manual/`

Page-by-page work list (action; what changes; evidence that fills it):

| Page | Action | Content for the Debian line | Evidence source |
|---|---|---|---|
| `README.md` | rewrite | D23 sentence instead of the AlmaLinux one; quick path and index rows (04 "sobre Debian 13", 05 removed, 07 migration, 10 AppArmor, 14 `apt`); marker convention paragraph removed; credits kept | D23; final file names of this task |
| `01-requisitos.md` | rewrite | CPU: x86-64-v1 or newer (remove the v3/AVX2 and "variante v2" text); RAM/disk/firmware rows from the lab installs; DAHDI wording; ports table kept only after comparison with the loaded ruleset; the IPv6/`gai.conf` note kept only if reproduced, else removed | T19.6 table, T17.5 matrix, T19.2 (`nft list ruleset`), T19.4 |
| `02-descarga-y-verificacion.md` | rewrite | file name/size of the amd64 ISO; public key file and its URL as published by T16.2 (no `RPM-GPG-KEY-*`); fingerprint (existing key or the new one, per S-KEY); `/etc/apt/sources.list.d/tlania.sources` instead of `tlania.repo`; media self-check wording of the d-i menu; `dd` kept only if executed | T17.1 Verify, T16.1, S-KEY, T20.7 (URL, checksum) |
| `03-instalacion-iso.md` | rewrite | boot menu entries of T17.1; d-i questions in the order observed (language, keyboard, network/hostname, root password, clock, partitioning, confirm); unattended install with the `TLANIAANS` answers disk and its risk; what is left installed (`/etc/tlania-release`, Debian `os-release`, `tlania.sources`, offline pool source); times; Secure Boot note (Debian-signed chain). Remove: kickstart, `inst.*`, "Tlania 10.3" header, firewalld, EPEL/CRB, PHP exclusion, SELinux | T17.1, T17.2, T17.5, T19.2 (attended + unattended), S-ISO |
| `04-netinstall.md` | rewrite | clean Debian 13 amd64; steps and options of the ported script (keyring by pinned checksum, `tlania.sources`, `apt-get install tlania`); log file; times and package count; idempotent second run. Remove: EPEL, CRB, Remi, SELinux, firewalld, `--no-repo-gpgcheck` unless the script keeps it | T17.4 test, T20.7 outside-the-lab run |
| `05-instalacion-remota.md` | remove | `inst.rdp` is Anaconda only; no d-i remote install was requested or tested. The serial-console line moves to page 03 if T17.5 used it | T17.5 harness (serial console) |
| `06-primer-arranque.md` | rewrite | same first-boot contract (dialogs, answers file, markers, password rules); MariaDB root handling per S-DB; certificate under `/etc/ssl/tlania/`; unit names of Debian in the check block (`apache2`, the php-fpm unit, `mariadb`, `cyrus-imapd`, …) copied from the guest checks; AppArmor line instead of `getenforce`; firewalld paragraph removed; "Si algo falla" rows F1-F3 kept only if still observed | T17.3 tests, T19.2 guest checks, S-DB |
| `07-actualizacion-desde-issabel.md` | replace | `git mv` to `07-migracion-desde-issabel.md`, written by T18.6: supported sources, `tlania-export` / `tlania-import` (incl. `--dry-run`, `--rollback`), time and space from the rehearsal, "how to go back" = keep the old system; no in-place upgrade; the chan_sip → PJSIP pointer kept | T18.5, T18.6, T19.5 |
| `08-respaldo-restauracion.md` | keep + retrace | backup file name format, SASL database path on Debian, Issabel backup restore; scheduled-backups row filled or removed | T19.7 (backup → restore on a second VM), T18.4, S-MAIL |
| `09-firewall-fail2ban-portknock.md` | partial rewrite | keep nftables table, default rules, white list, port knock, GeoIP; remove "Volver a firewalld" and `PartOf=firewalld`; jail list and backends per the Debian result; interface-name example for Debian; the three check blocks re-executed | T19.2 battery (services, port knock stages), S-F2B |
| `10-selinux.md` | remove → new `10-apparmor.md` | short note (D32): AppArmor as Debian ships it, no Tlania profile enforced in the alpha, how to list denials, what to report | S-APPARMOR, T19.2 stage 10 |
| `11-correo.md` | partial rewrite | menus kept; Roundcube from Debian (`apt`, Recommends of the metapackage), webmail path, relay credentials path, ports; "correo hacia Internet no probado" kept unless tested | T16.1, S-MAIL, T19.2 (`mail_e2e.py`, `webmail_e2e.py`) |
| `12-troncales.md` | keep + retrace | GUI fields and the chan_sip → PJSIP table are platform-independent; CLI checks re-executed against the battery trunk; the gateway procedure itself is labelled as validated on the earlier line (the gateway is out of bounds, D37); "Outbound Routes" menu name confirmed | T19.2 (pages test, stage 05/06), see Notes |
| `13-webrtc.md` | keep + retrace | extension fields copied from battery stage 01; certificate menu and Let's Encrypt requirements stated only if exercised, else marked not tested in page 15 | T19.2 (`tests/real-server/webrtc`) |
| `14-actualizaciones.md` | rewrite | `apt update && apt upgrade`; deb822 source with `Signed-By`; suites table; unattended-upgrades scope and Asterisk restart rule; key renewal through the keyring package; link to `docs/release/updates.md`. Remove: `dnf`, `repo_gpgcheck`, `rpm --import`, the PHP/Remi section | T16.1, T16.3, T16.4, T19.3 (`apt upgrade` on the VM) |
| `15-limites-conocidos.md` | rewrite | list from the Phase 19 exit gate; DAHDI sentence from T19.4; "sin actualización en sitio"; untested areas (Internet SIP provider, outbound mail, Issabel 5 source as best effort); out-of-scope components (D14); kept behaviours re-checked. Remove: F1, installer header, "repositorio no publicado", `dnf` rows | Phase 19 exit gate, T19.4, T18.5 |

#### T20.1a Install pages (README, 01-06)
- [ ] Requirements: x86-64-v1 or newer (the evidence table of T19.6), RAM/disk from the lab installs
- [ ] Download and verification (`SHA256SUMS` + detached signature, key fingerprint)
- [ ] Install from the ISO (d-i screens, attended and with the answers disk), netinstall on Debian 13, first boot and first login
- [ ] `git rm docs/manual/05-instalacion-remota.md`; other file numbers unchanged (assumption: stable links matter more than a gap in the numbering)
- [ ] Verify: `grep -nE 'AlmaLinux|EL10|dnf|rpm|RPM|kickstart|inst\.|firewalld|SELinux|getenforce|EPEL|CRB|Remi|x86_64\.iso|x86-64-v3' docs/manual/README.md docs/manual/0[1-6]-*.md` → no hit
Evidence:

#### T20.1b Operation pages (08-15)
- [ ] Backup/restore, firewall/fail2ban/port knock, AppArmor note, mail, trunks, WebRTC, updates with apt and the testing channel, DAHDI wording from T19.4, known limits
- [ ] `git mv docs/manual/10-selinux.md docs/manual/10-apparmor.md` and rewrite; inbound links updated
- [ ] Verify: the same `grep` as T20.1a over `docs/manual/08-*.md` … `15-*.md` → hits only in sentences that name Issabel 5 sources on EL (page 15), each listed in Evidence
Evidence:

#### T20.1c Migration page (07)
- [ ] Migration from Issabel with `tlania-export` / `tlania-import` (what is supported, times and space from the rehearsal, how to go back); no in-place upgrade
- [ ] The page delivered by T18.6 is integrated: old file name gone, links from `README.md`, pages 08, 12, 15 and the release notes updated, "Fuentes" table present
- [ ] Verify: `ls docs/manual/07-*` shows only `07-migracion-desde-issabel.md`; `grep -rn 'tlania-migrate-from-issabel\|versión puente\|07-actualizacion' docs/ LEGAL.md README.md` → no hit
Evidence:

#### T20.1d Trace and removal of the EL10 line
- [ ] Every page: every command was executed in Phases 17-19 (trace to an evidence line); placeholders `<<…>>` = 0
- [ ] Trace table `docs/manual/TRACE.md` (developer file, not linked from the index): one row per command or checkable fact of the manual → evidence (`path:line` of `docs/installer/results.md`, a battery log name, or a phase task Evidence line). A command with no trace is either executed once on a disposable lab VM (output kept as evidence) or deleted from the page
- [ ] Pages that still describe the EL10 line (kickstart, dnf, SELinux, in-place upgrade) rewritten or removed
- [ ] "Fuentes" rows that cite `install-el10/*`, `docs/installer/prototypes.md`, `docs/research/0[3-6]-*` or phase files 2-10 are replaced by Debian-line evidence, or the fact is deleted
- [ ] Verify: `grep -rn '<<' docs/manual` → no hit; every fenced command of every page has a row in `TRACE.md` (checked by a short script, output attached); link check green; `grep -rn 'install-el10\|prototypes\.md' docs/manual` → only the page 12 label
Evidence:

### T20.2 READMEs and developer docs
Risk: none · repos: all 22 (branch `main` after T19.1), workspace `Tlania/CLAUDE.md`
- [ ] Each repo README (Spanish): what it is, "basada en Issabel", credits and license, the Debian sentence of D23, how to build the `.deb` and run the tests, link to the manual
- [ ] Per README, removed: the "Modernización (este fork)" section with old fork URLs, AlmaLinux/PHP 8.5/RPM spec notes (the technical history stays in git and `docs/el10-archive.md`); build line is `dpkg-buildpackage -us -uc -b` in the `debian:13` image and `.github/ci/deb13.sh` (names as delivered by T13.4/T15); the upstream ASCII banner replaced or removed where the source gate or `rename/keep.txt` does not allow it
- [ ] Known personal data removed here: the personal e-mail address in the tlania-firstboot README (contact goes through the repository issue tracker / `SECURITY.md`)
- [ ] Umbrella README: architecture, repo map, how to build the whole distro from zero (the lab script of T19.1b)
- [ ] `CONTRIBUTING.md` and `SECURITY.md` of tlania-distro: Debian line (build, tests, supported version = the testing suite), private vulnerability reporting route that works on a public repo
- [ ] `Tlania/CLAUDE.md` final for the Debian line (the EL10 gotchas moved to `docs/el10-archive.md`)
- [ ] Verify: link checker without dead links; source gate green
- [ ] Verify: `grep -lE 'AlmaLinux|EL10|dnf|\.spec|este fork' */README.md` in the workspace → only files whose hit is a credit or history sentence, listed in Evidence; link-check tool recorded (none is installed on the dev machine today: lychee in a container or a small script, chosen here)
Evidence:

### T20.3 Legal pages
Risk: item 3 (license and trademark statements others rely on) · repos: tlania-distro, `NOTICE` and `debian/copyright` in all code repos
- [ ] `LEGAL.md`: license summary, lineage (Debian / Issabel / Elastix / FreePBX), trademark notes (Debian is a registered trademark of Software in the Public Interest, Inc.; Asterisk of Sangoma; Issabel and Elastix of their owners; Tlania is not affiliated with any of them), AGPL modules and the §13 source link, removed non-free components, source offer (T16.5)
- [ ] Section by section: English summary and "Qué es Tlania" (base Debian 13); "Linaje" row AlmaLinux → Debian 13 / Software in the Public Interest, `%changelog` → `debian/changelog`; "Licencias" row "Paquetes de Debian"; "Marcas" with the D23 sentence, the usage table rewritten (unmodified Debian packages, `/etc/os-release` untouched, `/etc/dpkg/origins/tlania`, what the installer screens show as recorded in T17.5), the `<<U2>>` marker and every AlmaLinux line removed; section "PHP y Remi" removed; "Oferta de código fuente": `.dsc` + tarballs in the suite, `apt-get source <package>`, ISO root files (`LICENSE`, `NOTICE`, `SOURCES.md`, `packages.tsv`), the written offer text of T16.5 for the Debian binaries carried on the ISO, the final public URL list (after T20.6); "Fuentes" table re-pointed
- [ ] Confirm against the primary sources before writing them as facts: the Debian trademark holder and wording (debian.org trademark policy), the Debian derivatives guidelines points used in D23
- [ ] `NOTICE` in the 22 repos: the AlmaLinux sentence replaced by the D23 sentence in English; lineage lines unchanged
- [ ] `debian/copyright` (DEP-5) of every package consistent with `NOTICE`/`THIRD_PARTY.md`
- [ ] Consistency check per package: the `License:` short names in `debian/copyright` equal the SPDX expression of `docs/baseline/licenses.md` for that repo (table extended with a "debian/copyright" column and the three new packages); the five AGPL modules of tlaniaPBX have their own `Files:` stanzas; every path of `THIRD_PARTY.md` is covered by a stanza; lintian reports no `copyright` tag as error
- [ ] AGPL §13: the "Código fuente / Source code" footer link of the PBX admin pages resolves to a public URL after T20.6 and shows the installed package version
- [ ] Verify: `grep -n 'AlmaLinux\|Remi\|SRPM\|<<' LEGAL.md` → no hit; `grep -L 'Debian 13' */NOTICE` → empty; the consistency script output (0 mismatches) attached
Evidence:

### T20.4 Release notes 0.1.0 alpha
Risk: none · `docs/release/notes-0.1.0-alpha.md`
- [ ] What Tlania is; "prueba de concepto, no apta para producción"; versions (Debian 13.x, Asterisk 24.x, PHP 8.4, MariaDB 11.8)
- [ ] Version table read from the released artifacts, not typed: `packages.tsv` of the published ISO (counts by origin Debian / Tlania), `asterisk -V`, `php -v`, `mariadb --version`, kernel, from the T19.2 VM
- [ ] Differences from Issabel: names, paths, commands, tables, removed cloud features, themes, GeoIP map, base distribution and package manager, migration instead of upgrade
- [ ] Sections "Nombres", "Sesiones", "Integraciones", "Funciones eliminadas", "Interfaz web" kept from the draft after re-check against `rename/map.tsv`; section "Sistema" rewritten (Debian base, `apt`, AppArmor as shipped, php-fpm pool, NetworkManager, hardware reach x86-64-v1/v2 with the T19.6 table); section "Actualizar desde Issabel modernizado" replaced by a pointer to manual page 07
- [ ] Known limits (from T19 exit gate), checksums, key fingerprint
- [ ] Markers filled at T20.7: publication date, download URL, ISO SHA-256, repository URL
- [ ] Verify: `grep -n 'AlmaLinux\|dnf\|SELinux\|Remi\|bridge\|puente\|<<' docs/release/notes-0.1.0-alpha.md` → no hit after T20.7; every number has a "Fuentes" row
Evidence:

### T20.5 Final audits before going public
Risk: item 2 · all 22 repos + `tlania-repo`; report `docs/release/audit-0.1.0-alpha.md` (findings by file and ref, values redacted)

#### T20.5a Secrets in every ref
- [ ] gitleaks on the full history of all repos including the refs that become public (`el10-final`, `el10-bridge-final`, `issabel-bridge`, `pre-rename*`); personal-data scan (lab IPs, phone numbers, names, e-mail addresses — known: tlania-firstboot README carries a personal e-mail address; plan files carry lab addresses) on docs, tests and `odd/`
- [ ] Ref inventory per repo from the remote, not the local clone: `git ls-remote origin` → every branch, tag and `refs/pull/*`; the list is the audit scope and is attached. Remote refs not present locally are fetched first
- [ ] `gitleaks git --log-opts="--all" --config .gitleaks.toml --redact --report-format json` per repo (gitleaks 8.30 on the dev machine; same `.gitleaks.toml` in every repo — its allowlist re-read entry by entry, each still a fixture or example)
- [ ] `gitleaks dir` on each tip working tree (catches files in ignored-but-present state before they are added)
- [ ] Outside git but public after the switch: GitHub Actions logs and artifacts of the private period (deleted or reviewed), issues, pull requests, releases, wiki, repository descriptions, Actions secrets list, deploy keys, webhooks — one row per repo in the report
- [ ] Any true positive: the secret is rotated first (key-rotation procedure for the signing key; token revoked for anything else), then the ref decision of T20.5c applies
- [ ] Verify: per repo, gitleaks exit code 0 over `--all` with the ref list attached; findings count and disposition in the audit report
Evidence:

#### T20.5b Personal and lab data
- [ ] Scan script `tools/audit-personal-data.sh` (new, read-only; reason: the scan must be repeatable by the verifier), run on every tip and on `git log --all -p` of every repo. Patterns: RFC 1918 addresses (three ranges) minus an allowlist (loopback, RFC 5737 documentation ranges, code defaults listed one by one); MAC addresses; phone numbers and DIDs (digit runs of 7-15 with optional `+`, reviewed by hand in dialplan fixtures and baseline captures); e-mail addresses minus an allowlist (upstream copyright headers, `example.*`, GitHub noreply); absolute home paths and the lab directory name; Proxmox node, storage, token-ID and mapping names, VMIDs with host context; hostnames and domain of the lab; SIP/AMI/DB secrets in fixtures; personal names from a list kept outside every repo
- [ ] Commit metadata: `git log --all --format='%an <%ae>%n%cn <%ce>' | sort -u` per repo reviewed (upstream authors are expected; the project's own identity is confirmed as the one meant to be public)
- [ ] Binary and captured content listed over the whole history (`git log --all --diff-filter=A --name-only` filtered by `png|jpg|pcap|sql|tar|gz|db|log|wav`): screenshots checked for visible addresses and metadata, dumps and captures removed from the publishable set
- [ ] File-by-file review of the directories captured from real systems: `docs/baseline/vm-2026-11/`, `docs/baseline/static-analysis/`, `docs/proxmox-lab.md`, `docs/installer/almalinux-question.md`, `docs/research/`, `tlaniaPBX/docs/modernization/` (lab narrative of the EL line), `tlaniaPBX/tests/real-server/` defaults, the hit files of tlania-packetbl and tlania-security
- [ ] Verify: the script prints 0 unreviewed hits per repo for tips and history; every reviewed hit has a disposition row (allowlisted with reason / replaced / ref kept private)
Evidence:

#### T20.5c Decision on `odd/`, lab docs and the old refs
- [ ] Decision recorded on what of `odd/` and the lab docs is published (default: lab addresses and host details replaced by placeholders before publication)
- [ ] Inputs of the decision written down first: hits at the tips vs hits only in history, per repo and ref (placeholders at the tip do not remove a value from history or from the frozen tags)
- [ ] Placeholder set applied at the tips: `<lab-host>`, `<reference-vm>`, `<production-pbx>`, `<gateway>`, `<lab-vm-N>`, `<did>`, `<phone>`, `<home>`; the mapping is kept outside every repo. Files: `odd/tasks/**` (both plans, incl. D37, A5, S15 as quoted, Evidence lines), `docs/proxmox-lab.md`, `docs/baseline/**`, `docs/installer/**`, `rename/**` fixtures, `docker/README.md`, `iso/**` and `netinstall/**` comments, the tlaniaPBX lab docs
- [ ] Per ref, one of: publish as is (scan clean), publish (hits judged harmless, reason written), keep private (ref deleted from the remote before the switch and kept in a private archive clone) — for `tlania`, `issabel-bridge`, `bridge-tests`, `debian13`, `el10-final`, `el10-bridge-final`, `pre-rename`, `pre-rename-packaged`, `main-before-debian13`, the rc tags. History rewriting is not assumed (A4 keeps the history); if the audit shows it is needed, it goes to the user with the measured list
- [ ] Verify: scan re-run on the tips → 0 hits outside the allowlist; `git ls-remote` equals the approved ref list
Evidence:

#### T20.5d Licenses, gates, CI, verifier
- [ ] License report regenerated; three gates green on `main`; CI green everywhere
- [ ] `docs/baseline/licenses.md` regenerated from `main` (headers recount, `debian/copyright` column, no "unknown"); gates = source (`rename/gate/no_issabel_test.sh`), package (the `.deb` port of T15.6), runtime (run on the T19.2 VM); `gh run list --branch main --limit 1` green in the 22 repos
- [ ] Independent verifier re-runs T20.5a/b from the report commands on fresh clones; blockers get one correction batch, then one recheck
- [ ] gentle-ai assess with `--escalate-item 2` on the audit commits (index, S13)
- [ ] Verify: audit report attached to the index log
Evidence:

### T20.6 Make repositories public
Risk: item 2 and item 5 (exposure; CI and hosting change)
Outward-facing, irreversible in practice — needs the user's explicit go (U7)
- [ ] Freeze: no push between the audited commits and the switch; `git ls-remote` of each repo equals the SHAs in the audit report
- [ ] Present the audit result and the repo list; wait for the go
- [ ] The presentation is one blocking prompt (U7) with: the 23 repositories, the refs each will expose, open findings with their disposition, what cannot be undone (clones, forks, caches); no step below runs without the explicit answer. The pbxapi disclosure question is asked separately, not bundled
- [ ] Before the switch, per repo: secret scanning and push protection enabled; branch protection on `main`; Actions permissions `contents: read` by default; old workflow runs handled per T20.5a
- [ ] Switch visibility; remove deploy keys; CI to plain sibling checkouts; enable the repository hosting chosen in T16.2
- [ ] Order of the switch: tlania-framework and tlania-email_admin (siblings other CIs read) → the other 17 components → tlania-asterisk, tlania-release → tlania-distro → `tlania-repo` and the hosting of T16.2; never the repository D19 forbids
- [ ] CI after the switch: deploy keys and the two deploy-key secrets deleted in every repo; the workflow uses its HTTPS sibling path (the EL10 workflow already falls back to it when the key is empty — confirm the Debian workflow of T13.4 kept that branch; the shared file is edited once and synced by the parent, D39)
- [ ] Verify: anonymous clone works; CI green after the switch
- [ ] Verify (exact): for each of the 23 repos, `git -c credential.helper= clone --depth 1 https://github.com/<owner>/<repo>` succeeds with no credentials in the environment; unauthenticated HTTP 200 on the repository and on the published `InRelease`; one re-run of the CI on `main` green in every repo; deploy-key list empty; the old forks in the PBX workspace still private
Evidence:

### T20.7 Release
Risk: item 5
- [ ] Signed tags `v0.1.0-alpha.1` in all repos (same commits as the validated rc, or rc revalidated if anything changed)
- [ ] Same-commit proof: in the 21 code repos `git diff <last rc> main` is empty; in tlania-distro the diff since the rc touches only `docs/`, `odd/`, `README.md`, `LEGAL.md`, `NOTICE` (if `iso/`, `netinstall/`, `lab/` or `docker/` changed: new rc, T17.5 rows and T19 rows re-run)
- [ ] Order: tag the 21 code repos → run the release workflow → publish artifacts → fill the T20.4/T20.1 markers (URL, date, SHA-256) → commit → tag tlania-distro last. Tag signing key: confirm which key signs tags (assumption: the maintainer key, not the archive signing subkey); `git tag -v v0.1.0-alpha.1` good in every repo
- [ ] Release workflow → publish to `tlania-13-testing` (D21: no stable suite content for the alpha); ISO + `SHA256SUMS(.asc)` + SBOM published
- [ ] The published snapshot is the promoted rc snapshot (no rebuild: package checksums equal the ones validated in Phase 19); `tlania-13` exists and is empty; source packages present; ISO, `SHA256SUMS`, `SHA256SUMS.asc`, SBOM, `packages.tsv`, `SOURCES.md`, the netinstall script and the standalone `tlania-export` with its checksum at their documented URLs; ISO host per D36/T16.2 (per-file size limit of the chosen host confirmed against the ISO size)
- [ ] Verify from outside the lab network: netinstall on a clean Debian 13 against the public testing suite; ISO download checksum and signature verify
- [ ] Verify (exact), on a machine with no route to the lab and no lab cache or proxy (assumption: a fresh VM on another network or a cloud instance): clean Debian 13 → published netinstall one-liner from manual page 04 → first boot → guest checks green; `apt-get source tlania-framework` works; downloaded ISO: `sha256sum -c SHA256SUMS` OK and `gpg --verify SHA256SUMS.asc SHA256SUMS` good with the key fetched from a second channel; the downloaded ISO boots in QEMU with no network to the web login; every link of the manual, `LEGAL.md` and the release notes answers 200 unauthenticated
Evidence:

### T20.8 Bookkeeping
Risk: none
- [ ] Index and phase files: all boxes with evidence; final log entry; Engram mirror refreshed (once the project resolves) and memory notes updated
- [ ] `python3 tools/plan-board.py` regenerates the board; totals match `grep -cE '^\s*- \[x\]'` per phase file
- [ ] PBX/ workspace: pointer note; old forks left private as archive
- [ ] Lab: test VMs removed or snapshotted; secrets files checked (never in a repo)
- [ ] Lab detail: VMIDs 200-249 listed with their fate; the throwaway lab signing key of T19.1b destroyed; credential files of the lab directory outside every git worktree and mode 0600; scratch directories reported by workers removed by the parent
- [ ] Verify: `git status --short` clean in the 22 repos; `git ls-files | grep -iE 'token|secret|sshpass|\.env$'` empty in every repo
Evidence:

## Exit gate
- [ ] Public repos, signed testing suite, ISO downloadable and verifiable
- [ ] Manual and release notes published
- [ ] Nothing pending except the backlog

## Rollback
Before T20.6: nothing public. After: fixes go out as a higher version; a leaked secret means rotate + new key (key-rotation procedure).
T20.1-T20.4 are document commits (revert). T20.5c ref deletions are recoverable from the private archive clone. A visibility switch can be reversed in the settings, but anything cloned or cached meanwhile stays public: treat every exposed secret as compromised.

## Notes for the parent
Resolved by the parent on 2026-11-21 as decisions D40-D47 in the index (they win where a note and the outline disagree); notes not covered there stay open for the task they name.
- "Every command executed in Phases 17-19" (T20.1) conflicts with D37 for page 12: the FXO gateway is out of bounds, so its procedure cannot be re-run on the Debian line. Written here as "labelled as validated on the earlier line"; alternative: drop the gateway sections from the alpha manual.
- The default of T20.5 (placeholders) cleans only the tips; lab addresses stay in history and in the frozen tags that A4 says to keep. T20.5c therefore asks for a per-ref disposition; a history rewrite or keeping refs private needs the user.
- T20.5 names a high-risk item, but the index list of independent verifiers does not include it; this file adds one (T20.5d).
- Page 05 (remote install) has no Debian equivalent in the plan; default here is removal. Keeping file numbers with a gap is an assumption.
- T18.6 and T20.1 both write manual page 07; this file gives ownership to T18.6 and leaves integration to T20.1c.
- `NOTICE` in all 22 repos carries the old AlmaLinux sentence; no earlier phase replaces it, so T20.3 does.
- `docs/release/key-rotation.md` is EL-specific (rpmsign, `rpm --import`); T16.3 updates the procedure, T20.3/W-C only re-points references. Confirm T16.3 rewrites the whole file.
- Publishing also exposes Actions logs, issues and pull requests of the private period; added to the T20.5a scope.
