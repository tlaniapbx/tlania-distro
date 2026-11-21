# tlania-debian13: Tlania 0.1.0 alpha on Debian 13 + Asterisk 24 LTS
Objective: publish Tlania, the PBX distribution derived from the modernized Issabel code, on Debian 13 "trixie" amd64 with Asterisk 24 LTS: `.deb` packages for the existing 22 repositories, a signed APT repository, an offline ISO, a migration path from Issabel systems, validated from zero in the Proxmox lab on x86-64-v1/v2 hardware. This plan continues the work of `tlania-distro.md` (AlmaLinux 10 line): it starts from the repositories as they are today and reuses everything listed under "Inherited work".
Branch: `debian13` in the 19 component repos, tlania-asterisk and tlania-release (created at tag `el10-final`); tlania-distro works on `main`. `main` of the code repos holds the renamed code since D48 and receives `debian13` at each checkpoint; the release candidate is cut from `main` at T19.1. Delivery strategy: `ask-on-risk`. Test runner: each repo's `tests/` through `.github/ci/deb13.sh` in a `debian:13` container (PHP 8.4), `php -l`, PHPCompatibility, lintian, piuparts, the real-server battery `tlaniaPBX/tests/real-server/vm.sh` against lab VMs, the QEMU/Proxmox install test.
Layout: this file is the index (specs, inherited work, decisions, board, log); tasks live one file per phase under `odd/tasks/tlania-debian13/`. The earlier plan `tlania-distro.md` and `tlania-distro/phase-00…12` are the historical record (specs S1-S13 in full, decisions D1-D21 in full, log L1-L26) and are not edited further.

Status: PLAN WRITTEN 2026-11-21; phases being detailed by parallel planners at the user's request (L6). Executed so far: T13.1 (tags and branches, reversible).

## Specs

User requests, verbatim (Spanish, as written). S1-S13 are quoted in full in `tlania-distro.md`; they stay in force as summarised here:
- S1-S6 (2026-11-20): new distro named Tlania from the modernized Issabel code; everything renamed from issabel to tlania; licenses kept and code published; new repositories when needed; a detailed plan with checklists, presented before execution, run with ODD and gentle-ai.
- S8 No `issabel` in any name a user or admin sees or types, enforced by gates (source, package, web, runtime). S10 The rename is tool-driven (done). S13 Every work-unit commit is assessed with gentle-ai; named high-risk units are escalated.
- S14 (2026-11-21): "es para la compativilidad con mas harware cosa que con alma 10 no se logra"; "rehas el proyecto y reocupa los repos y lo que se pueda reutilizar si necesitas investiga quiero un plan robusto paea tlania"; answer to "¿Confirmás Debian 13 + Asterisk 24 LTS como la nueva base de Tlania?": "si confirmo".
- S15 (2026-11-21): "si la 172.16.19 ya no se usa por eso se creo wl la" / "laboratorio de proxmox"; "en el laboraratorio ha que pasar por todo el proceso de creacion desde cero".
- S16 (2026-11-21): "has un nuevo plan vasado el anterior ayudndose con los avances y tomando como base los repositorios y el tabajo echo".
- S17 (2026-11-21): "haslo por faces y super detallado con el mismo estilo y usa la matoria de sub agentes que se pueda para avanzar rapido".

Acceptance criteria (derived; assumptions marked):
- A1 (S14) Base: unmodified Debian 13 amd64 packages + Tlania packages; Asterisk 24 LTS built by Tlania; PHP 8.4 and MariaDB 11.8 from Debian.
- A2 (S14) Hardware: the ISO installs and the battery passes on x86-64-v1 and x86-64-v2 CPUs (QEMU `qemu64`, `Nehalem`; the Proxmox host, a real v2 machine) — T17.5, T19.6.
- A3 (S14 "robusto") No phase builds on an unverified assumption: each risky decision has a spike with commands and observed output (T13.3) before dependent work starts; every high-risk unit (persisted data, security, contracts, packaging) has tests first and an independent verifier where named.
- A4 (S14, S16 "reocupa los repos … el tabajo echo") The 22 existing repositories and their history are kept; work listed under "Inherited work" is reused, not redone; the frozen EL10 line stays recoverable (tags).
- A5 (S15) The whole creation process runs from zero in the Proxmox lab: clean Debian → build every package from git → signed repository → ISO → install on a clean VM → battery, with no artifact from the dev machine (assumption on the scope of "desde cero", told to the user 2026-11-21) — T13.2, T19.1b, T19.2. The retired reference VM is not used at all; every test target is new infrastructure created in the lab (D48).
- A6 (S2 as amended) Functional baseline: a fresh Tlania equals the recorded baseline of the reference VM in function (pages, func A/B, telephony, transport, services batteries in `docs/baseline/`), with 0 failed units and 0 AppArmor denials caused by Tlania.
- A7 (S4, S11) Publication: public repos, no secret in any published ref, LICENSE/NOTICE/`debian/copyright` in every repo, Debian source packages in the repository, source list for the ISO; going public only with the user's explicit go (U7).
- A8 (S3) Migration: an Issabel system keeps its data through export on the old system (read-only there) and import on a fresh Tlania; in-place upgrade across RPM → DEB is not offered.
- A9 (S17) The plan is organised by phases with the same structure as the earlier plan (objective, entry criteria, tasks with Risk line, checkboxes, Verify, Evidence, exit gate, rollback); independent units are executed by parallel subagents with disjoint edit surfaces, the parent owning git, the board and the seam checks.

## Inherited work (what this plan stands on; evidence in the earlier plan's phase files)

| Earlier phase | State on 2026-11-21 | Used here as |
|---|---|---|
| 0 Baseline of the reference VM (42/42) | done: baseline, hand edits, backups (T0.6), battery numbers | functional reference (A6); backups are migration test input (T18.5) |
| 1 Governance, repos, CI (38/40) | done: 22 private repos `tlaniapbx/tlania-*`, workspace `Tlania/`, gitleaks config, licenses inventory | repositories, conventions, credential/push method |
| 3 External endpoints (29/34) | code done: no phone-home, endpoint gate in every repo; 5 boxes were verifications on the VM | kept; the open verifications run in T19.2-T19.3 |
| 4 Release blockers (45/45) | done: pbxapi auth bypass fixed, root@'%' drop, `/var/www/db` mode, debug off, JWT secret | kept (code); packaging parts re-expressed in Phase 15 |
| 5 Rename tooling (36/41) | done: renamer, map, keep list, gates (48 tests) | gates reused; package gate ported to `.deb` (T15.6) |
| 6 Rename (20/47) | code renamed on `tlania` in 19 repos, CI green on all heads; T6.6 artwork and T6.11 licensing clean-up done; open: seam install, i18n/CLI/static sweeps | base of branch `debian13`; open sweeps re-homed to T14.8, T15.5, T15.6 |
| 2 Packaging RPM (56/58) | done for EL10 | frozen at `el10-final`; the hand edits and manual steps it packaged are the checklist for Phase 15 |
| 7 Upgrade/migration (7/54) | scriptlet audit + bridge release built | frozen at `el10-bridge-final`; audit = state inventory input (T18.1); `--prepare` backup logic = core of `tlania-export` (T18.2) |
| 8 Repo and signing (14/33) | `tlania-release`, signing key, dnf layout | key and key-rotation doc reused if S-KEY passes; branding content reused (T16.1) |
| 9 Installer (34/43) | kickstart ISO built and installed in QEMU; netinstall; F1-F3 fixed afterwards | QEMU install-test harness, guest checks, first-boot contract and fixes reused (Phase 17) |
| 10 VM validation (0/34) | not started | replaced by Phase 19 in the lab |
| 11 Docs (6/36) | drafts: manual 16 pages, LEGAL, notes | starting point of Phase 20 |
| Lab | Proxmox 192.168.100.200 with API token, test VM 200, LXC template, TDM410 passthrough (`docs/proxmox-lab.md`) | build and validation environment (A5) |
| Research | `docs/debian/research-2026-11-21.md`, `docs/debian/el-assumptions-inventory.md` | facts and work list of Phases 13-15 |

Repository map: unchanged from `tlania-distro.md` ("Repository and folder map"): 19 components, `tlania-asterisk`, `tlania-release`, `tlania-distro` (umbrella), `tlania-repo` (published tree). Debian binary package names differ from repo names only where policy requires (D24).

## Decisions

Carried from the earlier plan (full text there): D3 (new repos with full history), D4 (workspace `Tlania/`), D7 (table rename `issabelpbx_*` → `tlaniapbx_*`, now applied by the import), D12 (no phone-home), D14 (out of scope: callcenter, ai_assistant, addons, ledcontrol), D15 (own artwork), D17 (one layer at a time), D18 (data rows renamed by explicit statements), D19 (umbrella repo is `tlania-distro`; never push to `tlaniapbx/tlania`), D20 (product "Tlania 0.1.0 alpha", proof of concept), D21 (alpha only in the testing channel). Superseded by D22: D1, D2, D5 (Obsoletes/Provides), D6 (scriptlets), D8-D11, D13, D16.

| ID | Decision | Why / evidence | Alternative rejected |
|---|---|---|---|
| D22 | (2026-11-21, user, L23) Base = **Debian 13 "trixie" amd64 + Asterisk 24 LTS**. Supersedes D1, D2, D5 (Obsoletes part), D6 (scriptlet part), D8, D9, D10, D11 (rpm part), D13, D16; D3, D4, D7, D12, D14, D15, D17 (layer rule), D18-D21 stand. Asterisk 24 instead of the proposed 23. | Hardware reach: Debian amd64 baseline is x86-64-v1 (`isa-support`), AlmaLinux 10 default needs v3; Asterisk 23 is a standard release, security-fix-only since 2026-10-15 and EOL 2027-10-15, 24 is LTS until 2031-10-15 (docs.asterisk.org); Debian 13: full support to 2028-08, LTS to 2030-06 (`docs/debian/research-2026-11-21.md` §1, §3). | A: stay on AlmaLinux 10 v3 only. C: AlmaLinux 10 x86_64_v2 variant (official, EPEL rebuilt; nothing discarded) — presented and not chosen by the user. Asterisk 23: under one year of life left. |
| D23 | The OS stays unmodified Debian 13 packages from Debian mirrors; Tlania adds its own packages from its own repository. `/etc/os-release` untouched; `/etc/tlania-release`, issue/motd, `/etc/dpkg/origins/tlania` (`Parent: Debian`). Wording: "Tlania se distribuye con paquetes de Debian 13; Tlania no es Debian ni está respaldada por el proyecto Debian." | Debian derivatives guidelines (wiki.debian.org/Derivatives/Guidelines): no "Debian" in the name, own repo with only own packages, own keyring package, own bug tracker. | Rebuilding or mirroring Debian packages. |
| D24 | Packaging: `debian/` in each repo, source format `3.0 (native)`, debhelper compat 13, `Rules-Requires-Root: no`. Versions continue the component numbering as `5.0.0.<n>` (monotonic). Binary names lower-case with hyphens (`tlaniapbx`, `tlania-email-admin`, `tlania-my-extension`, `tlania-config-helpers`); repo names unchanged. | Debian policy on names; one tree per component keeps the rename and the tests in place. | Separate packaging repos; upstream tarball + quilt (no upstream to track). |
| D25 | Cross-package install logic (menu merge, DB schema, module installer) runs once per transaction through a dpkg file trigger owned by tlania-framework; module removal goes through the same trigger; data is deleted only on `purge`. | Equivalent of RPM `%posttrans`; removes the class of hazard that forced D16 (old scriptlets deleting data on package replacement). | Each module calling menumerge/dbprocess from its own postinst (ordering bugs, repeated work). |
| D26 | Never edit a conffile owned by another package: drop-ins only (`apache2/conf-available` + `a2enconf`, php-fpm `pool.d`, PHP `conf.d`, `mariadb.conf.d`, systemd drop-ins, `jail.d`, `sudoers.d`). Generated config of our own is not a conffile. | Debian Policy 10.7.4; survives Debian security updates without prompts. | sed on system files as the RPM %post does. |
| D27 | `tlania-asterisk` built from the latest 24.x at build time, bundled pjproject, the D8 module list, no native CPU flags, `Provides/Conflicts/Replaces: asterisk`; module directory `/usr/lib/asterisk/modules` unless S-AST shows a reason for the multiarch path. | No `asterisk` in trixie; sid package removed from testing 2026-11-18; must run on v1 CPUs. | Debian sid package backport (22.x, RC bugs). |
| D28 | Web stack: Apache stays `www-data`; PHP runs in a dedicated php-fpm pool `tlania` as user `asterisk` behind `proxy_fcgi`; the default `www` pool disabled by drop-in. Confirmed or changed by spike S-WEB. | No conffile edits; the product needs PHP (not Apache) to be `asterisk`. | `APACHE_RUN_USER=asterisk` in `envvars` (conffile edit); mpm_itk (forces prefork). |
| D29 | Network configuration through NetworkManager (Depends), as the GUI already drives `nmcli`; the d-i ifupdown entry of the primary interface is handed over at first boot. Confirmed or changed by S-NET. | Smallest change to tested code (`paloSantoNetwork.class.php`, netconfig helper). | Rewriting the network module for ifupdown now (candidate for a later release). |
| D30 | Mail stays Cyrus IMAP (3.10 in trixie) + Postfix + sasl2-bin for the alpha; DHCP stays Kea; TFTP is tftpd-hpa; time is chrony. The PHP IMAP extension (not in Debian) is no longer used. | The code and its tests are built on Cyrus and Kea; Dovecot 2.4 would be a second migration. | Switch to Dovecot now. |
| D31 | Logs: fail2ban with Debian defaults (journal backend for sshd/postfix), Tlania jails on their files; `rsyslog` is a dependency only while the mail statistics read `mail.log` (S-F2B decides). | Debian has no rsyslog by default since bookworm. | Requiring rsyslog for everything. |
| D32 | AppArmor stays enabled as Debian ships it; Tlania ships no enforcing profile in the alpha (optional complain-mode profile for Asterisk as data for later); systemd hardening options where the helpers allow. SELinux policy work ends with `el10-final`. | Stock profiles do not confine apache2/php-fpm/asterisk; FreePBX 17 does the same. | Porting the CIL policy to AppArmor before the alpha. |
| D33 | DAHDI: optional and experimental in the alpha (`tlania-dahdi-dkms` from a pinned upstream snapshot + `tlania-asterisk-dahdi`), non-gating; tested with the lab TDM410 (T19.4). Supersedes D13. | A card now exists in the lab (L21); trixie ships 3.1.0 with a patch for 6.11 only. | Blocking the alpha on DAHDI; ignoring the card. |
| D34 | ISO = xorriso remaster of the official Debian netinst (signed shim/GRUB/kernel untouched) + on-disc signed pool with the frozen closure + preseed; first boot fully offline; one ISO per Debian point release. Name `tlania-0.1.0-alpha.1-amd64.iso`, label `TLANIA-0-1-ALPHA-AMD64`. | Keeps Secure Boot; the approach Sangoma uses (sngfd12), without its network-dependent first boot. | simple-cdd (low activity), live-build (different install model). |
| D35 | APT repository built with aptly snapshots, suites `tlania-13-testing` (enabled) and `tlania-13` (disabled until the first non-alpha, D21), keyring package + deb822 `Signed-By`; the existing RSA-4096 key is reused if S-KEY passes apt 3.0/sqv, else a new key by the T8.2 procedure. | apt 3.0 policy (sqv) since 2026-02-01; atomic promotion and rollback. | `trusted.gpg.d`; reprepro (no snapshots). |
| D36 | Hosting: GitHub Pages of `tlania-repo` if the measured tree stays under its 1 GB limit with margin; otherwise the repository tree goes where the ISO goes (SourceForge, the user's earlier choice for large files). Measured in T16.2. | Pages limits (docs.github.com); Asterisk + sounds + sources may exceed them. | Deciding without measuring. |
| D40 | (2026-11-21, from the Phase 15 planner) Package `remove` takes the module out of the GUI (menu and ACL rows, re-created on reinstall) and keeps its databases and files; only `purge` deletes data. No maintainer script runs `dbprocess delete` on `remove` or `upgrade`. | D25; `tlania-dbprocess install` renames an existing database instead of skipping it, so data must survive remove/reinstall cycles and a lost version record must never trigger a second install. | Deleting module data on `remove` as the RPM `%preun` did. |
| D41 | `tlania-asterisk` uses source format `3.0 (quilt)` with the upstream tarballs (asterisk, pjproject, sounds) as orig tarballs verified by checksum; the 20 component packages and tlania-release stay `3.0 (native)` (amends D24). | Native format would bury upstream tarballs inside the Tlania source; quilt keeps upstream pristine and patches reviewable. | Native for everything. |
| D42 | The platform layer (T14.1) ships in `tlania-config_helpers` (binary `tlania-config-helpers`), root-owned under `/usr/share/tlania/libs/` and `/usr/share/tlania/platform.d/`; tlania-framework, tlaniaPBX, tlania-firstboot and every module depend on it. The web root only gets a stub that loads it. Confirmed in T14.1 against the real dependency graph. | `/var/www/html` is owned by `asterisk`: root helpers must not load code that user can modify; tlaniaPBX and tlania-firstboot do not depend on tlania-framework today. | Layer inside tlania-framework's web root. |
| D43 | The ISO pool has two repositories with different Origins: `Tlania` (Tlania packages, pinned as in T16.1) and `Tlania-ISO-Debian` (the frozen Debian closure, default priority, disabled after the first boot when a network mirror is configured). | A pin above 500 on one shared Origin would make apt prefer frozen Debian packages over Debian security updates. | One on-disc repository with one Origin. |
| D44 | Porting the real-server battery (`tlaniaPBX/tests/real-server/`, still `dnf`, audit log, `getenforce`, EL log paths) to Debian is its own task T14.9, done before T17.5 and T19.2. | Both the Phase 17 and Phase 19 planners found it had no owner. | Leaving it implicit in T19.2. |
| D45 | Import order (T18.3): the D7 table rename and D18 data-row statements run before the module schema migrations and before `install_amp`. A test pins that no second `tlaniapbx_settings` table appears. | `install_amp` creates `tlaniapbx_settings` when it is missing. | Schema migrations first (the first outline). |
| D46 | Asterisk is never restarted automatically by a package upgrade or by needrestart; the upgrade leaves a "restart pending" flag shown in the GUI and in `tlania-apt`. The kernel exclusion for unattended upgrades is a drop-in shipped by `tlania-dahdi-dkms`, not by `tlania-release`. | Calls must not drop because of an upgrade; a static file cannot be conditional on DAHDI being installed. | Restart on upgrade; exclusion in the release package. |
| D47 | Independent verifiers are added for the packaging of tlania-security, tlania-email_admin and tlania-system (items 2/1), for Phase 14 (T14.8), T16.1/T16.3, T17.3 and T20.5; batches may share one verifier run when they land together. Lab VMIDs 100-199 stay forbidden (stricter than the lab docs' 100-109). | Their Risk lines name high-risk items; the planners found the index list incomplete. | Verifying only T15.2 and tlaniaPBX. |
| D48 | (2026-11-21, user: "descongela todo ahora todos ls tags deven apuntar al laboratorio", "busca la mejor solucioa ahora tlania se basara en deian 13", "ya nada deve apuntar a 172.16.19.105 se genrara nueva infra en el laboratorio para pruevas") Nothing stays frozen as a blocker: `main` of the 19 component repos was fast-forwarded to the renamed code (old head kept as tag `main-before-rename`) and receives `debian13` at each checkpoint instead of only at T19.1; `el10-final`/`el10-bridge-final` remain as archive labels. The former reference VM is retired: its address was removed from every tracked file of the 22 repos (harness defaults, guides, tests, history docs) and from `Tlania/CLAUDE.md`; all test targets are new lab infrastructure. | The hold on `main` existed for an in-place RPM migration that no longer exists; a dead target in defaults invites accidents. Checked: 19/19 fast-forwards, `fw_nft_test.php` 117/0 after the fixture change, 0 files with the address in the 22 repos. | Deleting the `el10-final` tags (loses the recoverable RPM line required by A4); leaving `main` on the Issabel names until the rc. |
| D37 | (2026-11-21) Validation and the from-zero build run in the Proxmox lab and local QEMU; the retired reference VM (no test, script or guide points at it any more: D48), the production PBX 172.16.20.1 and the gateway 172.16.20.160 are never touched; lab VMIDs 200-249 only. | S15; lab rules in `docs/proxmox-lab.md`. | Using the reference VM as before. |
| D38 | (2026-11-21, S16) This document is a new feature document; `tlania-distro.md` is closed as history. Phase numbers continue (13-20) so references across both documents stay unambiguous. | One clean, resumable plan; no renumbering of evidence already written. | Patching the old index in place (done first as "plan v3", replaced by this document). |
| D39 | (2026-11-21, S17) Execution uses parallel subagents wherever units are independent: planners per phase, spike workers per question (T13.3), writers per repo group (T14, T15.4), build/install workers. Limits that parallelism must respect: disjoint edit surfaces declared in every prompt; the parent owns git pushes, the board and the lab (one agent at a time creates or destroys lab VMs, VMIDs assigned by the parent); shared files (CI skeleton, packaging guide, platform layer) have one owner and are synced by the parent; one seam check after each parallel batch. | S17; the earlier plan's W1-W8 batch worked with these rules and failed only where a shared file had no owner (endpoint gate). | Sequential execution; unbounded fan-out without surfaces. |

## Tasks (one file per phase; this table is the progress board)

Rule: tick a box only after its check was observed, write the evidence line under the task, update Done here, and append a Log line. Count: `grep -cE '^\s*- \[x\]' odd/tasks/tlania-debian13/phase-NN-*.md`.

| Phase | File | What | Tasks | Boxes | Done | Status | Route |
|---|---|---|---|---|---|---|---|
| 13 | [phase-13-debian-foundation.md](tlania-debian13/phase-13-debian-foundation.md) | Freeze the EL10 line, Debian build/test environments (docker, Proxmox, QEMU v1/v2), ten spikes, CI skeleton | 4 | 29 | 6 | in progress: T13.1 done | inline + spike workers |
| 14 | [phase-14-platform-port.md](tlania-debian13/phase-14-platform-port.md) | Runtime code stops assuming EL: platform layer, apt helpers, web/mail/TLS/log paths | 9 | 80 | 0 | pending | inline + parallel writers |
| 15 | [phase-15-deb-packaging.md](tlania-debian13/phase-15-deb-packaging.md) | `.deb` for the 22 packages, dpkg trigger instead of scriptlets, seam install | 6 | 124 | 0 | pending | inline pilot + 6 writers + verifier |
| 16 | [phase-16-apt-repo-release.md](tlania-debian13/phase-16-apt-repo-release.md) | Keyring and release packages, aptly repository, signing workflow, update policy, sources | 5 | 84 | 0 | pending | inline + writer |
| 17 | [phase-17-installer.md](tlania-debian13/phase-17-installer.md) | ISO from the official netinst + preseed, first boot, netinstall, install test matrix | 6 | 89 | 0 | pending | inline + workers |
| 18 | [phase-18-migration.md](tlania-debian13/phase-18-migration.md) | `tlania-export` on the RPM system, `tlania-import` on Tlania, rehearsal | 6 | 113 | 0 | pending | inline + verifier |
| 19 | [phase-19-validation.md](tlania-debian13/phase-19-validation.md) | Switch `main`, rc, whole process from zero in the lab, battery, hardware, soak, verifier | 10 | 87 | 0 | pending | inline + workers + verifier |
| 20 | [phase-20-publication.md](tlania-debian13/phase-20-publication.md) | Manual, legal, audits, go public, release | 8 | 89 | 0 | pending | inline + doc writers |
| backlog | [phase-12-post-release.md](tlania-distro/phase-12-post-release.md) | After the alpha: operator panel, maintenance, Debian 14 rebase before 2028-08, ifupdown network module, AppArmor profiles, Dovecot | — | — | — | backlog | — |

Totals: 54 tasks, 695 checkboxes, 6 done.

### Order and parallelism
```
13 foundation + spikes ─ 14 platform port ─ 15 .deb packaging ─┬─ 17 installer ─┐
        └─ 16.1-16.3 keyring/repo (after 13) ──────────────────┤                ├─ 19 validation in the lab ─ 20 publication
                                                               └─ 18 migration ─┘
```
One layer at a time: spikes (13), runtime port (14), packaging (15), distribution (16-17), migration (18). The docker stack is a rehearsal; the lab VM installed from the ISO built from zero is the evidence (A5).

Parallel batches (D39): T13.2 environments ∥ T13.3 spikes (one worker per spike; lab spikes serialised by the parent) ∥ T13.4; Phase 14 writers by repo group after T14.1 lands (the layer is the shared contract); T15.1 ∥ T15.2 pilot, then six packaging writers; Phase 16 ∥ Phase 17 ∥ Phase 18 after the seam install; Phase 20 drafts alongside Phases 17-19.

### Checkpoints (tags on every repo)
| Tag | After | Meaning |
|---|---|---|
| `el10-final`, `el10-bridge-final` | T13.1 (done) | frozen AlmaLinux 10 / RPM line |
| `deb13-ported` | Phase 14 | runtime code platform-neutral, suites green |
| `deb13-packaged` | Phase 15 | 22 packages build and install together |
| `tlania-0.1.0-alpha.1-rc1` | T19.1 | `main` switched everywhere, ISO twice green |
| `v0.1.0-alpha.1` | T20.7 | validated in the lab from zero |

### gentle-ai and verification (S13)
- After every work-unit commit: `gentle-ai review assess --cwd <repo> --agent claude-code --base-ref <last reviewed boundary> --committed-only --json`; outcome in the Log. The first boundary on `debian13` is `el10-final`.
- Escalated with `--escalate-item`: T13.4 (5), T14.1/T14.2 (3), T14.4/T14.6 (2), T15.1 (5), T15.2 and the tlaniaPBX packaging (1), T16.1/T16.3 (5/2), T17.1/T17.3 (5/2), all of Phase 18 (1), T19.1 (3), T19.1b (5), T20.5 (2).
- Independent verifiers: T15.3 (framework maintainer scripts), tlaniaPBX in T15.4, T18.6, T19.8, plus the additions of D47.

## Needs the user (blocking points, asked one at a time when reached)
- U7 at T20.6: explicit go to make the repositories public.
- Disclosure of the pbxapi authentication bypass to IssabelFoundation: proposed, awaiting the user's OK (outward-facing).
- T19.4: any PSTN test needs the user's number and OK; default is no PSTN call.
- T20.5: which refs become public (branch tips with lab addresses replaced by placeholders do not clean git history nor the frozen `el10-final`/`issabel-bridge` refs): proposal presented with the audit, the user decides per ref.
- T16.2/D36: only if the measured repository tree exceeds the free hosting limit and SourceForge is not wanted.
Everything else is decided, logged and applied under the autonomy rule.

## Risk register
| Risk | Level | Handling |
|---|---|---|
| Maintainer scripts lose or corrupt data on upgrade/remove | high | D25 trigger design, purge-only deletion, piuparts, tests ported from the obsoletion harness, verifier (T15.2-T15.3) |
| Asterisk 24.0.x too young / build issues on trixie | medium | S-AST first; latest 24.x at build time; 22 LTS kept buildable as fallback (same packaging) |
| Web stack as `www-data` + fpm pool `asterisk` breaks helpers, uploads or SSE | medium | S-WEB before Phase 14; fallback options listed in D28 |
| DAHDI on kernel 6.12 / Secure Boot | medium | optional, non-gating (D33); spike with the real card |
| d-i/preseed pitfalls (bug #1110957), closure drift per point release | medium | S-ISO; one ISO per point release; closure recorded in `packages.tsv` |
| apt 3.0/sqv rejects the existing key | low | S-KEY; new key by the rotation procedure |
| Migration data shape (MariaDB 5.5/10.x → 11.8, charset, Cyrus spool) | high | Phase 18 with three sources, dry-run, restore point, rollback proof, verifier |
| Parallel writers collide on shared files or the lab | medium | D39 rules: surfaces, single owner of shared files, parent-assigned VMIDs, seam checks |
| Lab accident on VMs outside 200-249 | high | recipes only, VMID checked in every script, rules in `docs/proxmox-lab.md` |
| Secrets or lab data published | high | T20.5 audit over every ref that becomes public |
| Debian 13 support ends 2028-08 (LTS 2030-06) | low now | backlog: rebase to Debian 14 planned before 2028 |

## Log
- L1 (2026-11-21) Origin. Earlier plan `tlania-distro.md` (log L1-L26) reached: rename done and green in CI, EL10 packaging/ISO/bridge built. The user changed the base (L23 there): "es para la compativilidad con mas harware cosa que con alma 10 no se logra"; "rehas el proyecto y reocupa los repos y lo que se pueda reutilizar si necesitas investiga quiero un plan robusto paea tlania"; "si confirmo" (Debian 13 + Asterisk 24 LTS). Research presented before the decision: Asterisk 23 is a standard release (security-fix-only since 2026-10-15, EOL 2027-10-15), Asterisk 24 LTS until 2031-10-15; Debian 13 ships PHP 8.4 and MariaDB 11.8.9 and no `asterisk`; AlmaLinux 10 also has an official x86_64_v2 variant (option not chosen).
- L2 (2026-11-21) Two read-only investigations saved: `docs/debian/research-2026-11-21.md`, `docs/debian/el-assumptions-inventory.md`. First written as "plan v3" inside the old index (tlania-distro a2d6410).
- L3 (2026-11-21) User: "si la 172.16.19 ya no se usa por eso se creo wl la" / "laboratorio de proxmox"; "en el laboraratorio ha que pasar por todo el proceso de creacion desde cero" → S15/A5, D37, T13.2 builder VM, T19.1b.
- L4 (2026-11-21) T13.1 done: tags `el10-final` (22 repos) and `el10-bridge-final` (16), branches `debian13` (21 repos) pushed and verified (22/22 remotes); `docs/el10-archive.md`.
- L5 (2026-11-21) User: "has un nuevo plan vasado el anterior ayudndose con los avances y tomando como base los repositorios y el tabajo echo" → S16, D38: this document replaces "plan v3"; phase files moved to `odd/tasks/tlania-debian13/`; Phase 20 written new from Phase 11.
- L6 (2026-11-21) User: "haslo por faces y super detallado con el mismo estilo y usa la matoria de sub agentes que se pueda para avanzar rapido" → S17/A9, D39. Phase files 14-20 handed to parallel planners for the detailed pass (same structure as the earlier plan's phase files); Phase 13 detailed and executed by the parent with spike workers.
- L7 (2026-11-21) Detailed pass done by seven parallel planners (phases 14-20: 35→74, 30→124, 23→84, 25→89, 25→113, 29→87, 34→89 boxes; every original box kept). Their cross-phase notes resolved as D40-D47 (purge-only data deletion, quilt format for Asterisk, platform layer in tlania-config_helpers, two Origins on the ISO pool, battery port as T14.9, rename-before-migrations on import, no automatic Asterisk restart, more verifiers). Each phase file keeps its `## Notes for the parent`; where a note conflicts with the outline, D40-D47 win. Phase 13 workers running: docker environments + S-WEB/S-DB, S-AST, lab VMs + lab spikes.
- L8 (2026-11-21) User: "descongela todo ahora todos ls tags deven apuntar al laboratorio"; asked what it meant: "busca la mejor solucioa ahora tlania se basara en deian 13"; then "ya nada deve apuntar a 172.16.19.105 se genrara nueva infra en el laboratorio para pruevas" → D48 applied: `main` fast-forwarded in 19 repos (tag `main-before-rename`), old VM address removed from all tracked files and from CLAUDE.md, new `tlania-debian13/START-HERE.md`.
- L9 (2026-11-21) User, on the time estimate: "si acabala y no continues" → finish Phase 13 and stop; Phase 14 is not started without a new instruction. Remaining Phase 13 pieces launched in parallel: S-ISO + S-KEY + QEMU v1/v2 recipe, and T13.4 CI skeleton (pilot tlania-config_helpers).

## Resume point
- Next: T13.2 (environments: `tlania/deb-build:13`, `tlania/base:deb13`, lab template VM 201, LXC 211, builder VM 220), T13.3 spikes (S-AST and S-WEB first), T13.4 CI skeleton — in parallel where D39 allows.
- Resume guide and access: `tlania-debian13/START-HERE.md` (paths, branches, credentials method, lab rules). Workspace rules: `Tlania/CLAUDE.md`.
