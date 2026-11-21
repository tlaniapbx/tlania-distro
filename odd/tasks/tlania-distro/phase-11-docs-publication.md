# Phase 11 — Documentation, publication, release 1.0
> **SUPERSEDED 2026-11-21 by `tlania-debian13/phase-20-publication.md` (D38). Its drafts are the starting point of Phase 20; unchecked boxes below are not pending work.**
> **Adapted 2026-11-21 by D22 (base Debian 13).** Depends on the Phase 19 exit gate (was Phase 10). Read every "AlmaLinux", "dnf", "RPM", "kickstart", "SELinux", "upgrade from Issabel" below as its plan v3 equivalent: Debian 13, apt, `.deb`, preseed, AppArmor as shipped, "migration from Issabel (export/import, Phase 18)". Extra boxes for v3:
> - [ ] T11.1+ Manual rewritten for Debian: pages 01-07, 09-11, 14, 15 (requirements now say x86-64-v1 or newer; download/verify; ISO install screens of d-i; netinstall on Debian 13; first boot; migration with `tlania-export`/`tlania-import`; firewall/fail2ban; AppArmor note instead of SELinux; mail; updates with apt and the testing channel; known limits)
> - [ ] T11.3+ LEGAL.md: Debian wording of D23 and trademark note (Debian is a trademark of Software in the Public Interest; Tlania is not affiliated), source offer per T16.5; the AlmaLinux lines and U2 removed
> - [ ] T11.4+ Release notes: base Debian 13 + Asterisk 24 LTS, hardware reach, no in-place upgrade, DAHDI wording from T19.4
> - [ ] T11.5+ Audits run on the `.deb` artifacts and the 22 repos' `main`; `el10-final`/`issabel-bridge` refs reviewed before going public (they become public history)
Index: [../tlania-distro.md](../tlania-distro.md) · Specs: S4, S11 · Route: inline · Depends on: Phase 10 exit gate

Objective: Tlania 0.1.0 alpha is public: code, signed repository, ISO, manual, licenses and credits in order.

## Entry criteria
- [ ] Phase 10 exit gate
- [ ] User answers pending: U1 (domain, optional), U3 (Remi), U6 (ISO hosting if needed)

## Tasks

### T11.1 Manual (Spanish)
`tlania-distro/docs/manual/` · skill: cognitive-doc-design
- [x] Requirements and hardware; download and checksum/signature verification
- [x] Install from ISO (screens), netinstall, remote install with `inst.rdp`
- [x] First boot and first login; passwords; language
- [x] Upgrade from Issabel (`from-issabel.md` of T7.10) — what is supported: the modernized Issabel on AlmaLinux 10; migration from Issabel 5 on Rocky 8 is "restore a backup on a fresh Tlania" and marked as not lab-tested (T12.5)
- [x] Backup/restore, firewall/fail2ban/portknock, SELinux notes, mail, trunks (GXW410x guide), WebRTC
- [x] Updates (`updates.md`), known limits (from `12-pruebas-modulos.md`), no DAHDI in 1.0
- [ ] Verify: every command in the manual was executed during Phases 9-10 (trace to evidence)
Evidence (draft, 2026-11-21): tlania-distro 74635a5 `docs/manual/` 16 pages (es), each with a Fuentes table command → source path:line; placeholders `<<T9.x>>`, `<<T7.10>>`, `<<T10.x>>`, `<<T8.x>>`, `<<T11.x>>`, `<<U2>>` listed per page; gitleaks clean, no lab IP/phone/e-mail. Verify box open until Phases 9-10 have run every command.

### T11.2 READMEs and help
- [ ] Each repo README (Spanish): what it is, "basada en Issabel", Créditos y licencia, AlmaLinux sentence (D1), build/test instructions, link to the manual
- [ ] Umbrella README: architecture, repo map, how to build the whole distro
- [ ] Verify: no dead link (link checker), source gate still green
Evidence:

### T11.3 Legal pages
- [ ] `LEGAL.md`: licenses summary, lineage, trademark notes (AlmaLinux OS is a trademark of the AlmaLinux OS Foundation; Asterisk of Sangoma; Issabel and Elastix belong to their owners; Tlania is not affiliated), source offer (T8.6)
- [ ] Answer from AlmaLinux (U2) applied if received; if not received, the conservative setup of D2 ships
- [ ] Remi decision (U3) applied
Evidence (draft): `LEGAL.md` (es + English summary), D1 trademark sentence, lineage, source offer; U2 pending (D2 conservative setup), U3 applied.

### T11.4 Release notes 1.0
- [ ] What Tlania is; versions (AlmaLinux 10.3, Asterisk 24.0.0, PHP 8.4 AppStream on new installs — Remi 8.5 kept on upgraded systems, D9 —, MariaDB 11.8)
- [ ] Breaking changes vs Issabel: package names, paths, commands, table names, SOAP namespace, removed cloud features (registration, module repo, feeds), phone provisioning URL note
- [ ] Known limitations (operator panel front end, no DAHDI, lab-untested items)
- [ ] Checksums, key fingerprint, upgrade steps
Evidence (draft): `docs/release/notes-0.1.0-alpha.md` (es) with breaking changes (Phase 3 list, rename, cookie re-login, SOAP namespace), known limits, fingerprint; checksums/date placeholders for T11.7.

### T11.5 Final audits before going public
Risk: item 2
- [ ] gitleaks on full history of all 23 repos; personal-data scan (lab IPs, phone numbers, names, e-mail addresses — known: tlania-firstboot README carries a personal e-mail address) on docs and tests
- [ ] License report (T1.2) regenerated; `NOTICE`/`THIRD_PARTY` current
- [ ] All three gates green on `main`; CI green everywhere
- [ ] Verify: audit report attached to the index log
Evidence:

### T11.6 Make repositories public
Outward-facing, irreversible in practice — needs the user's explicit go (U7)
- [ ] Present the audit result and the repo list; wait for the go
- [ ] Switch visibility; remove deploy keys; CI to plain sibling checkouts; enable Pages on `tlania-repo`
- [ ] Verify: anonymous clone works; CI green after the switch
Evidence:

### T11.7 Release
- [ ] Signed tags `v0.1.0-alpha.1` in all repos (same commit as the validated rc, or rc revalidated if anything changed)
- [ ] Release workflow → publish to `testing` (D21: no stable for the alpha); ISO + `SHA256SUMS(.asc)` published
- [ ] Verify from outside the lab network: netinstall on a clean AlmaLinux 10.3 works against `stable`; ISO download checksum and signature verify
Evidence:

### T11.8 Bookkeeping
- [ ] Index and phase files: all boxes with evidence; final log entry
- [ ] Engram mirror refreshed (once the project resolves) and memory notes updated; `Tlania/CLAUDE.md` final
- [ ] PBX/ workspace: pointer note, forks left private as archive
- [ ] Scratchpad secrets removed (SSH password file)
Evidence:

## Exit gate
- [ ] Public repos, signed stable repo, ISO downloadable and verifiable
- [ ] Manual and release notes published
- [ ] Nothing pending except Phase 12 items

## Rollback
Before T11.6: nothing public. After: a release cannot be unpublished reliably — fixes go out as 1.0.1; a leaked secret means rotate + new key (T8.2 rotation procedure).
