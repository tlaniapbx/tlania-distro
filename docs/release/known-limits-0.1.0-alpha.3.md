# Known limits of Tlania 0.1.0-alpha.3 (input for the release notes)

Final list of known limits for the exit gate of Phase 19 ("Lista final de límites conocidos (entrada
de las notas de la versión)", `odd/tasks/tlania-debian13/phase-19-validation.md`). The Spanish
release notes (`docs/release/notes-0.1.0-alpha.md`, "Límites conocidos") and the manual page
`docs/manual/15-limites-conocidos.md` are written from this list; the migration-specific limits stay
in `docs/migration/known-limits.md` and are only referenced here.

State: 2026-11-24, plan Log up to L180; fixes up to FX-110. Every item cites its source: an `FX-` ID of
`odd/tasks/tlania-debian13/fixes.md`, a decision (`D..`, `D-L..`) or a Log entry (`L..`) of
`odd/tasks/tlania-debian13.md`, or a file of this repository. An item whose source changes is
updated here before the notes are.

## 1. Not tested in this alpha

| # | Limit | Source |
|---|---|---|
| K1 | **No DAHDI in 0.1.0 alpha.** No telephony card has been tested with real ports: the lab TDM410 cannot be passed through to a VM (RMRR failure of the Proxmox host BIOS) and the Proxmox host itself is down. `chan_dahdi` is built (`tlania-asterisk-dahdi`) but no DAHDI kernel driver package ships and DAHDI is not in the `tlania` metapackage. The notes use the wording "sin DAHDI en 0.1.0 alpha" unless T19.4 passes before the release. Alternative: SIP gateways. `/etc/dahdi` and `/etc/wanpipe` are root's (FX-109), so the DAHDI page cannot regenerate `system.conf` or the module files (K25). | D33; T19.4 last box and the 2026-11-21 note in `phase-19-validation.md`; FX-16; FX-109; L163 |
| K2 | **No real x86-64-v2 or x86-64-v1 hardware row.** The v1 and v2 rows of the install matrix ran on emulated CPUs (QEMU `qemu64` and `Nehalem`, `CPU row v1/v2` checks in the guest); the tenth row, a Proxmox VM on the lab's real x86-64-v2 host, was never run. QEMU replaces the lab for the alpha; anything that needs real hardware is a known limit. | D-L144, D-L163 (L163); FX-16, FX-17; `docs/installer/results.md` (round 6, "Not yet measured") |
| K3 | The emulated-CPU rows run the install and the guest checks only; the GUI batteries and the real-server battery ran on the `host` CPU rows. | D-L127 (L127) |
| K4 | No install from a USB stick on a physical machine: every install test was a virtual machine. | `docs/manual/15-limites-conocidos.md` ("Sin probar"); `docs/installer/results.md` |
| K5 | Not tested: an Internet SIP provider, outgoing mail to the Internet (no outbound relay), a Let's Encrypt certificate requested from the web GUI. | `docs/manual/15-limites-conocidos.md` ("Sin probar") |
| K6 | No call to the public telephone network was made (no PSTN test without the user's number and OK). | index "Needs the user" (T19.4) |
| K7 | Migration from Issabel 4 (CentOS 7) and Issabel 5 (Rocky 8) is best effort: `tlania-export` was tested in containers, a full import from such a system was not rehearsed. Candidate differences C1-C9 are documented. | `docs/migration/known-limits.md` L9, C1-C9; L156 (in `phase-18-migration.md`) |
| K8 | The attended (console) install was measured once, on a local QEMU UEFI guest (round-6 ISO), not on hardware. | L145 |
| K9 | The source admin password of the T0.6 reference backups is not available, so the admin login check after importing them (R7) was not run. | L144, L149 |

## 2. Known behaviours (by design or by decision)

| # | Behaviour | Source |
|---|---|---|
| K10 | A Tlania-to-Tlania restore of a GUI backup keeps the **target's** admin GUI password (backupengine design); the restored Cyrus admin entry is set again to the target's password. `tlania-import` (migration from an Issabel/EL10 source) instead sets the source's admin password unless `--keep-admin-password` is given. | D-L175 (L175); FX-108 (fixed, tlania-system 5.0.0.38); `tlania-import --help`; `docs/migration/known-limits.md` L13 |
| K11 | `tlania-import --rollback` saves and restores only the nftables table it owns, `table inet tlania`. Tables of other owners (docker networks, iptables-nft rules, an administrator's own nft tables) are neither saved in the restore point nor put back by the rollback. A restore point whose saved table is missing or empty is refused and nftables are left as they are (5.0.0.48). | FX-106 (fixed, tlania-framework 5.0.0.47, follow-up 5.0.0.48); L154, L167, L178 |
| K12 | The admin web session expires after 24 minutes idle (Debian's `session.gc_maxlifetime` 1440 and `phpsessionclean`); the 30-day `ini_set` in `config.php` has no effect on Debian. | D-L172 (L172); FX-107 (battery bug, not product) |
| K13 | Asterisk is never restarted by a package upgrade or by needrestart; the upgrade leaves a "restart pending" flag, the administrator restarts it by hand. | D46 |
| K14 | Removing a module package takes it out of the GUI and keeps its data; only `purge` deletes data. A full purge keeps, on purpose, the databases, passwords, certificate and Asterisk/mail data created at first boot. | D40; `docs/manual/15-limites-conocidos.md` ("Lo que queda después de purgar Tlania") |
| K15 | Only the `tlania-13-testing` channel exists in the alpha. Until the repository is published (T20.7), `apt-get update` on an installed system reports the missing `Release` of `tlania-13-testing`; Debian packages update normally. | D21, D35; FX-66 (documented decision); `docs/migration/known-limits.md` L10 |
| K16 | Migration does not carry the time zone (CDR times are local without zone): set the source's zone on the new Tlania before importing. The source's firewall state travels with the data: rules imported from an inactive firewall are not loaded until it is activated. | `docs/migration/known-limits.md` L12, L8 |
| K17 | No in-place upgrade from Issabel: data moves by export and import to a new Tlania; between alpha builds only `apt full-upgrade` is promised and an alpha may require a reinstall. | `docs/manual/15-limites-conocidos.md` ("Problemas conocidos"); D21 |
| K18 | An offline install leaves the host as `<host>.localdomain` (Postfix `myhostname`, `/etc/mailname`): set the full name before sending mail to the Internet. | `docs/manual/15-limites-conocidos.md`; `docs/release/notes-0.1.0-alpha.md` |
| K19 | An interrupted `install_amp` during the first boot fails once (`Unknown Setting`) on the next attempt; the first boot retries by itself. | `docs/manual/15-limites-conocidos.md` |
| K20 | AppArmor stays as Debian ships it; Tlania ships no profile of its own in the alpha. | D32; `docs/manual/10-apparmor.md` |
| K21 | Country filtering (GeoIP) needs MaxMind GeoLite2 data (free key); without it the country rules are skipped with a warning. | `docs/manual/15-limites-conocidos.md` ("Comportamientos conocidos") |
| K22 | Out of this release: `callcenter`, `ai_assistant`, `addons`, `ledcontrol`; the original project's online services (registration, online module repository, news) are removed. | D14, D12 |

## 3. Open defects

| # | Defect | Source |
|---|---|---|
| K23 | **UEFI firmware sometimes does not start the installer from the optical drive** ("Device Error" reading `\EFI\BOOT\grubx64.efi`); booting again fixes it. Seen with OVMF on an emulated AHCI DVD (19 of 100 UEFI boots); with virtio-scsi 0 of 118, which is now the test harness default (`--cdrom-bus scsi`). Not known on real hardware (none tested, K2). | FX-07 (open); FX-97 (harness fixed); L150, L164; `docs/installer/README.md` (F8) |
| K24 | A component's purge test failed once in CI (`deb_lifecycle_test.sh: purge exits 0`, 40/1) and was not reproduced in 7 runs; the test now prints the purge's rc and log. | FX-05 |
| K25 | **The DAHDI page cannot write the DAHDI configuration.** Since `/etc/dahdi` and `/etc/wanpipe` are root's (FX-109, tlaniapbx 2.12.0.36; only `/etc/dahdi/system.conf` stays writable by the web user), `dahdi_genconf` from the page cannot regenerate `system.conf` (it renames inside `/etc/dahdi`) and its "run amportal chown" hint for the module and modprobe files no longer applies; the files are edited as root. The fix goes through the privileged helper of tlania-system. DAHDI is untested in the alpha (K1). | FX-110 (open); FX-109 |

## 4. Release-process items still open (not product limits)

These are not user-facing limits; they must be closed, or restated as limits, before the notes are
final.

| # | Item | Source |
|---|---|---|
| P1 | The netinstall's pinned keyring version and sha256 are set together before the rc tag (the keyring is now 0.1.0~alpha3 after the UID change). | FX-52; FX-44 (L166, L169) |
| P2 | The rc ISO is rebuilt after the history rewrite and the key UID change; round 7b predates both. | L164, L176 |
| P3 | The 24 h soak has not run: only a 30-minute soak (PASS) on the round-7b ISO. | L170; T19.7 in `phase-19-validation.md` |
| P4 | The independent verifier of the release candidate (T19.8) has not run. | `phase-19-validation.md` T19.8 |
| P5 | The lifecycle tests (`tests/deb_lifecycle_test.sh` of each component) run with `docker/lifecycle/run-lifecycle.sh`, but no CI runs them automatically. | FX-104; L148, L152 |
| P6 | The Actions logs and artifacts of the private period are archived but not yet deleted; deletion runs right before the repositories go public (T20.6). | FX-82; L161, L167 |
| P7 | The Proxmox lab host has disk I/O errors; when it is repaired, the idle lab VMs and CTs listed in FX-17 are destroyed and the lab rows can run. | FX-16, FX-17 |
| P8 | Tooling residuals: `lab/switch-main.sh` has a small window between the tag re-read and the leased push (the lease guards `main`, not the tag); `lab/go-public.sh` accepts a truncated archived run log whose `MANIFEST.tsv` row matches. | L155, L173 |
| P9 | Test environment only: `tlania-docker-init` of `tlania/controlpanel:alma10` exceeds its 15-minute timeout on the HDD host. | FX-36 |

## 5. Deferred after the alpha

| # | Item | Source |
|---|---|---|
| B1 | About 73 minor items left open in the `## Deferred fixes` sections of the EL10 modernization plans (endpointconfig2, email_admin, reports, pbx, agenda, issabelpbx, my_extension, security, panel, packetbl, portknock, system, small repos) were re-verified and moved out of the release, to the Phase 12 backlog; the backlog file does not list them one by one. | T0.8 evidence in `odd/tasks/tlania-distro/phase-00-baseline.md` |
| B2 | Post-release backlog: operator panel front end, Asterisk maintenance, Debian 14 rebase before 2028-08, ifupdown network module, AppArmor profiles, Dovecot. | index board row "backlog" (`phase-12-post-release.md`); risk register |

## 6. Corrections the existing notes and manual need

Found while drafting this list. Applied to `notes-0.1.0-alpha.md` on 2026-11-24 (T20.4); the manual
page `15-limites-conocidos.md` is not changed here.

- The voice of Tania: the paid plan allows redistribution and FX-14 is closed (L162, L169). Done in
  the notes and in `15-limites-conocidos.md`.
- Purge: since FX-105 (tlania-endpointconfig2 5.0.0.22) the purge drops the `endpointconfig`
  MariaDB database (L152). The notes do not list it; `15-limites-conocidos.md` already says so.
- DAHDI wording: "sin DAHDI en 0.1.0 alpha" while no card has been tested (K1), plus K25. Done in
  the notes; `15-limites-conocidos.md` still says "opcional y experimental".
- Lab validation: "Validación pendiente en el laboratorio" predates D-L163; after it, what does not
  need real hardware runs on QEMU and what needs it is a known limit (K1, K2). Done in the notes
  ("Cómo se probó", "Solo máquinas virtuales"); `15-limites-conocidos.md` still has the old section.
