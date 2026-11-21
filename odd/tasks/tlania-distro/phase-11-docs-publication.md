# Phase 11 — Documentation, publication, release 1.0
Index: [../tlania-distro.md](../tlania-distro.md) · Specs: S4, S11 · Route: inline · Depends on: Phase 10 exit gate

Objective: Tlania 1.0 is public: code, signed repository, ISO, manual, licenses and credits in order.

## Entry criteria
- [ ] Phase 10 exit gate
- [ ] User answers pending: U1 (domain, optional), U3 (Remi), U6 (ISO hosting if needed)

## Tasks

### T11.1 Manual (Spanish)
`tlania-distro/docs/manual/` · skill: cognitive-doc-design
- [ ] Requirements and hardware; download and checksum/signature verification
- [ ] Install from ISO (screens), netinstall, remote install with `inst.rdp`
- [ ] First boot and first login; passwords; language
- [ ] Upgrade from Issabel (`from-issabel.md` of T7.10) — what is supported: the modernized Issabel on AlmaLinux 10; migration from Issabel 5 on Rocky 8 is "restore a backup on a fresh Tlania" and marked as not lab-tested (T12.5)
- [ ] Backup/restore, firewall/fail2ban/portknock, SELinux notes, mail, trunks (GXW410x guide), WebRTC
- [ ] Updates (`updates.md`), known limits (from `12-pruebas-modulos.md`), no DAHDI in 1.0
- [ ] Verify: every command in the manual was executed during Phases 9-10 (trace to evidence)
Evidence:

### T11.2 READMEs and help
- [ ] Each repo README (Spanish): what it is, "basada en Issabel", Créditos y licencia, AlmaLinux sentence (D1), build/test instructions, link to the manual
- [ ] Umbrella README: architecture, repo map, how to build the whole distro
- [ ] Verify: no dead link (link checker), source gate still green
Evidence:

### T11.3 Legal pages
- [ ] `LEGAL.md`: licenses summary, lineage, trademark notes (AlmaLinux OS is a trademark of the AlmaLinux OS Foundation; Asterisk of Sangoma; Issabel and Elastix belong to their owners; Tlania is not affiliated), source offer (T8.6)
- [ ] Answer from AlmaLinux (U2) applied if received; if not received, the conservative setup of D2 ships
- [ ] Remi decision (U3) applied
Evidence:

### T11.4 Release notes 1.0
- [ ] What Tlania is; versions (AlmaLinux 10.3, Asterisk 24.0.0, PHP 8.5, MariaDB 11.8)
- [ ] Breaking changes vs Issabel: package names, paths, commands, table names, SOAP namespace, removed cloud features (registration, module repo, feeds), phone provisioning URL note
- [ ] Known limitations (operator panel front end, no DAHDI, lab-untested items)
- [ ] Checksums, key fingerprint, upgrade steps
Evidence:

### T11.5 Final audits before going public
Risk: item 2
- [ ] gitleaks on full history of all 23 repos; personal-data scan (lab IPs, phone numbers, names) on docs and tests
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
- [ ] Signed tags `v1.0.0` in all repos (same commit as the validated rc, or rc revalidated if anything changed)
- [ ] Release workflow → promote `testing` → `stable`; ISO + `SHA256SUMS(.asc)` published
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
