# Phase 20 — Documentation, publication, release 0.1.0 alpha
Index: [../tlania-debian13.md](../tlania-debian13.md) · Specs: S4, S11, S14, S16 · Route: inline · Depends on: Phase 19 exit gate

Objective: Tlania 0.1.0 alpha on Debian 13 is public: code, signed APT repository (testing channel), ISO, manual, licenses and credits in order. Replaces Phase 11 of the earlier plan; its drafts are the starting point.

Inherited drafts (tlania-distro `main`): `docs/manual/` 16 pages in Spanish with a "Fuentes" table per page; `LEGAL.md`; `docs/release/notes-0.1.0-alpha.md`, `key-rotation.md`, `repository.md`; `THIRD_PARTY.md`/`NOTICE` in every repo with no unknown license left; `docs/baseline/licenses.md`.

## Entry criteria
- [ ] Phase 19 exit gate
- [ ] User answers pending: U7 (go public) at T20.6; disclosure of the pbxapi bypass to IssabelFoundation (asked, not answered)

## Tasks

### T20.1 Manual (Spanish) · skill: cognitive-doc-design
- [ ] Requirements: x86-64-v1 or newer (the evidence table of T19.6), RAM/disk from the lab installs
- [ ] Download and verification (`SHA256SUMS` + detached signature, key fingerprint)
- [ ] Install from the ISO (d-i screens, attended and with the answers disk), netinstall on Debian 13, first boot and first login
- [ ] Migration from Issabel with `tlania-export` / `tlania-import` (what is supported, times and space from the rehearsal, how to go back); no in-place upgrade
- [ ] Backup/restore, firewall/fail2ban/port knock, AppArmor note, mail, trunks, WebRTC, updates with apt and the testing channel, DAHDI wording from T19.4, known limits
- [ ] Every page: every command was executed in Phases 17-19 (trace to an evidence line); placeholders `<<…>>` = 0
- [ ] Pages that still describe the EL10 line (kickstart, dnf, SELinux, in-place upgrade) rewritten or removed
Evidence:

### T20.2 READMEs and developer docs
- [ ] Each repo README (Spanish): what it is, "basada en Issabel", credits and license, the Debian sentence of D23, how to build the `.deb` and run the tests, link to the manual
- [ ] Umbrella README: architecture, repo map, how to build the whole distro from zero (the lab script of T19.1b)
- [ ] `Tlania/CLAUDE.md` final for the Debian line (the EL10 gotchas moved to `docs/el10-archive.md`)
- [ ] Verify: link checker without dead links; source gate green
Evidence:

### T20.3 Legal pages
- [ ] `LEGAL.md`: license summary, lineage (Debian / Issabel / Elastix / FreePBX), trademark notes (Debian is a registered trademark of Software in the Public Interest, Inc.; Asterisk of Sangoma; Issabel and Elastix of their owners; Tlania is not affiliated with any of them), AGPL modules and the §13 source link, removed non-free components, source offer (T16.5)
- [ ] `debian/copyright` (DEP-5) of every package consistent with `NOTICE`/`THIRD_PARTY.md`
Evidence:

### T20.4 Release notes 0.1.0 alpha
- [ ] What Tlania is; "prueba de concepto, no apta para producción"; versions (Debian 13.x, Asterisk 24.x, PHP 8.4, MariaDB 11.8)
- [ ] Differences from Issabel: names, paths, commands, tables, removed cloud features, themes, GeoIP map, base distribution and package manager, migration instead of upgrade
- [ ] Known limits (from T19 exit gate), checksums, key fingerprint
Evidence:

### T20.5 Final audits before going public
Risk: item 2
- [ ] gitleaks on the full history of all repos including the refs that become public (`el10-final`, `el10-bridge-final`, `issabel-bridge`, `pre-rename*`); personal-data scan (lab IPs, phone numbers, names, e-mail addresses — known: tlania-firstboot README carries a personal e-mail address; plan files carry lab addresses) on docs, tests and `odd/`
- [ ] Decision recorded on what of `odd/` and the lab docs is published (default: lab addresses and host details replaced by placeholders before publication)
- [ ] License report regenerated; three gates green on `main`; CI green everywhere
- [ ] Verify: audit report attached to the index log
Evidence:

### T20.6 Make repositories public
Outward-facing, irreversible in practice — needs the user's explicit go (U7)
- [ ] Present the audit result and the repo list; wait for the go
- [ ] Switch visibility; remove deploy keys; CI to plain sibling checkouts; enable the repository hosting chosen in T16.2
- [ ] Verify: anonymous clone works; CI green after the switch
Evidence:

### T20.7 Release
- [ ] Signed tags `v0.1.0-alpha.1` in all repos (same commits as the validated rc, or rc revalidated if anything changed)
- [ ] Release workflow → publish to `tlania-13-testing` (D21: no stable suite content for the alpha); ISO + `SHA256SUMS(.asc)` + SBOM published
- [ ] Verify from outside the lab network: netinstall on a clean Debian 13 against the public testing suite; ISO download checksum and signature verify
Evidence:

### T20.8 Bookkeeping
- [ ] Index and phase files: all boxes with evidence; final log entry; Engram mirror refreshed (once the project resolves) and memory notes updated
- [ ] PBX/ workspace: pointer note; old forks left private as archive
- [ ] Lab: test VMs removed or snapshotted; secrets files checked (never in a repo)
Evidence:

## Exit gate
- [ ] Public repos, signed testing suite, ISO downloadable and verifiable
- [ ] Manual and release notes published
- [ ] Nothing pending except the backlog

## Rollback
Before T20.6: nothing public. After: fixes go out as a higher version; a leaked secret means rotate + new key (key-rotation procedure).
