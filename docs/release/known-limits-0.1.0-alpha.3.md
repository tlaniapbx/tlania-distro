# Known limits of Tlania 0.1.0-alpha.3 (input for the release notes)

Final list of known limits for the exit gate of Phase 19 ("Lista final de límites conocidos (entrada
de las notas de la versión)", `odd/tasks/tlania-debian13/phase-19-validation.md`). The Spanish
release notes (`docs/release/notes-0.1.0-alpha.md`, "Límites conocidos") and the manual page
`docs/manual/15-limites-conocidos.md` are written from this list; the migration-specific limits stay
in `docs/migration/known-limits.md` and are only referenced here.

State: 2026-11-27, plan Log up to L187; fixes up to FX-113. Every item cites its source: an `FX-` ID of
`odd/tasks/tlania-debian13/fixes.md`, a decision (`D..`, `D-L..`) or a Log entry (`L..`) of
`odd/tasks/tlania-debian13.md`, or a file of this repository. An item whose source changes is
updated here before the notes are.

## 1. Not tested in this alpha

| # | Limit | Source |
|---|---|---|
| K1 | **No DAHDI in 0.1.0 alpha.** No telephony card has been tested with real ports: the lab TDM410 cannot be passed through to a VM (RMRR failure of the Proxmox host BIOS). `chan_dahdi` is built (`tlania-asterisk-dahdi`) but no DAHDI kernel driver package ships and DAHDI is not in the `tlania` metapackage. The notes use the wording "sin DAHDI en 0.1.0 alpha" unless T19.4 passes before the release. Alternative: SIP gateways. `/etc/dahdi` (except `system.conf`), `/etc/modprobe.d/dahdi.conf` and `/etc/wanpipe` are root's (FX-109); the DAHDI page writes them through the tlania-system root helper (K25), a path also untested with a card. T19.4 is recorded as "sin DAHDI en 0.1.0 alpha" (L184). | D33; L184; T19.4 last box and the 2026-11-21 note in `phase-19-validation.md`; FX-109; FX-110 |
| K2 | **Real x86-64-v2 hardware row: in progress in the lab (D-L181).** The v1 and v2 rows of the install matrix with recorded results ran on emulated CPUs (QEMU `qemu64` and `Nehalem`, `CPU row v1/v2` checks in the guest). D-L181 supersedes D-L163: the phase-19 rows run on the Proxmox lab again, in parallel with local QEMU, including the row on the lab's real x86-64-v2 host (Xeon E5-2643 v1, no AVX2). One rehearsal with the alpha.2 ISO (VM 202, CPU type `host`: guest checks 45/0 with `CPU row v2: x86-64-v2 supported, v3 not`, pages 84/0) is not rc evidence. Pre-rc dress rehearsals on a lab-only ISO built from current mains (sha256 721c5f50…) are not rc evidence either: VM 204 UEFI with CPU type `host` (guest checks 44/0, pages 84/0), VM 203 offline install, T19.7 backup → restore and resilience, T19.5 migration, T19.3 egress (L184, L185, L187). `docs/installer/results.md` holds no lab row yet. No real x86-64-v1 hardware is available. Final wording at T20.7. | D-L181 (L181), L183, L184, L185, L187; D-L144; FX-16; `docs/installer/results.md` ("Not yet measured") |
| K3 | The emulated-CPU rows run the install and the guest checks only; the GUI batteries and the real-server battery ran on the `host` CPU rows. | D-L127 (L127) |
| K4 | No install from a USB stick on a physical machine: every install test was a virtual machine. | `docs/manual/15-limites-conocidos.md` ("Sin probar"); `docs/installer/results.md` |
| K5 | Not tested: an Internet SIP provider, outgoing mail to the Internet (no outbound relay), a Let's Encrypt certificate requested from the web GUI. | `docs/manual/15-limites-conocidos.md` ("Sin probar") |
| K6 | No call to the public telephone network was made (no PSTN test without the user's number and OK). | index "Needs the user" (T19.4) |
| K7 | Migration from Issabel 4 (CentOS 7) and Issabel 5 (Rocky 8) is best effort: `tlania-export` was tested in containers, a full import from such a system was not rehearsed. Candidate differences C1-C9 are documented. | `docs/migration/known-limits.md` L9, C1-C9; L156 (in `phase-18-migration.md`) |
| K8 | The attended (console) install was measured once, on a local QEMU UEFI guest (round-6 ISO), not on hardware. | L145 |
| K9 | The source admin password of the T0.6 reference backups is not available, so the admin login check after importing them (R7) was not run. | L144, L149 |
| K25 | **The DAHDI page goes through the root helper, untested with a card.** `/etc/dahdi` (except `system.conf`), `/etc/modprobe.d/dahdi.conf` and `/etc/wanpipe` are root's (FX-109, tlaniapbx 2.12.0.35/.36). FX-110 is fixed: since tlaniapbx 2.12.0.37 with tlania-system 5.0.0.39 the page runs `dahdi_genconf` and writes `/etc/dahdi/modules`, the modprobe options and `/etc/wanpipe/global.conf` through `tlania-helper dahdiconfig`, which validates every value; since tlaniapbx 2.12.0.41 with tlania-system 5.0.0.42 it also runs `dahdi_cfg` through the helper (`--cfg`, fixed arguments) instead of as the web user, where it failed silently. The review defect of 5.0.0.39 (`--write-modules` could drop a module) is fixed in 5.0.0.40, the verifier follow-ups in 5.0.0.41 and tlaniapbx 2.12.0.38/.39; a refusal or failure shows a notification (Spanish since 2.12.0.42). Moved from "Open defects": what remains is that DAHDI is untested on real cards (K1). | FX-110 (fixed); FX-109; L183, L184, L186; `tlaniaPBX/debian/changelog` (2.12.0.37-2.12.0.42); `tlania-system/debian/changelog` (5.0.0.39-5.0.0.42) |
| K30 | **The 24 h soak of the 0.1.0-alpha.3 validation runs its SIPp call generator on the system under test.** T19.7 asks for the generator in its own VM or container; after a host reboot killed the first rc1 soak, the restarted soak (one short call to the echo test every 10 s, 8640 calls in 24 h) runs SIPp on the target guest itself. The generator's own memory and CPU therefore count in the guest's samples, and the calls never cross a network between two machines. | D-L191 (a) (L191); `odd/tasks/tlania-debian13/phase-19-validation.md` T19.7 |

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
| K26 | After a boot with no network, Prosody (XMPP) resolves names through libunbound's root hints until it is restarted: without `/etc/resolv.conf` (NetworkManager does not write it until it has DNS) libunbound failed and Prosody restarted every 3 s, so the configuration now detects the unreadable file and uses root hints (tlania-prosody-auth 1.0.12); libunbound reads its configuration once at start, so the resolvers that appear later are not used until `systemctl restart prosody`. The impact is limited to server-to-server lookups. | FX-111 (fixed, tlania-prosody-auth 1.0.12); L184; `tlania-prosody-auth/debian/changelog` (1.0.12) |
| K27 | **SpamAssassin network tests are off by default.** `/etc/spamassassin/tlania-network-tests.cf` (a conffile of tlania-email-admin 5.0.0.32) sets `dns_available no` and `skip_rbl_checks 1` and keeps Razor/Pyzor off, so spamd sends no message data (sender, relays, links) to third-party DNS blocklists, URI lists, SPF/DKIM lookups or Razor/Pyzor. Trade-off: local rules, Bayes and the auto-whitelist still score, but spam detection is weaker by default. The administrator can turn the network tests on (`dns_available yes`, `skip_rbl_checks 0`, `spamassassin --lint`, `systemctl restart spamd`); package upgrades keep the change. Some lists (Spamhaus) refuse queries from public resolvers and restrict commercial use. | FX-112 (fixed); L187 (T19.3 egress rehearsal, `fresh.fmb.la`); `tlania-email_admin/debian/changelog` (5.0.0.32); `docs/manual/11-correo.md` ("Filtro antispam (SpamAssassin)") |
| K28 | **The first boot retries a failing step on every boot, with no attempt limit.** `tlania-firstboot.service` runs at every boot while a marker of `/var/lib/tlania-firstboot/` remains (`pending`, `firewall-pending`, `spool-pending`); only the deferred `install_amp` stops after 3 attempts (`installamp-attempts`). A failing Cyrus admin password or web admin password step (recorded in `init-steps` since tlania-firstboot 5.0.0.17; Cyrus is a step of its own since 5.0.0.18) and a failing queued database script of `/var/spool/tlania-mysqldbscripts` (since 5.0.0.15) are retried at each boot until they succeed. The self-signed certificate runs again only when the run stopped before it: a failure of its own is reported as a warning and not retried. While the password step keeps failing, the firewall step stays pending (`firewall-pending` is created only once the passwords are set, so no Tlania packet filter is loaded) and, on an unattended install, `/etc/tlania-firstboot.answers` (root, 0600, MariaDB root and web admin passwords in plain text) stays on disk; it is removed when the first boot completes (and by purge since 5.0.0.18). Without an answers file the password dialogs come back on tty1 at every boot. Recovery: `journalctl -u tlania-firstboot` shows the summary lines (the detailed `ERROR:` lines of `tlania-admin-passwords` go to the console, tty1); fix the cause and reboot, the next boot completes only the missing steps; failed database scripts can be retried with `sudo tlania-admin-passwords --apply-spool`. An empty `/var/lib/tlania-firstboot/` means the first boot is complete; only then use `sudo change-passwords` (MariaDB root, Cyrus admin and web admin passwords): while `pending` remains, the next boot sets the missing step again from the answers file or the dialogs. | FX-116, FX-118; `tlania-firstboot/tlania-firstboot` (steps 1-3 of the header, `first_boot_done`), `tlania-firstboot/tlania-admin-passwords` (`run_first_boot_init`, `run_generate_self_signed`, `--apply-spool`, `action_changePasswords`), `tlania-firstboot/tlania-firstboot.service`; `tlania-firstboot/debian/changelog` (5.0.0.15-5.0.0.18; 5.0.0.18 is local commit c4caadd, not yet on the official main) |
| K29 | **A first boot that half-failed under tlania-firstboot 5.0.0.16 or earlier left the web admin password unset.** Those versions saved the MariaDB root password first; when a later step failed, the next boot printed "Password configuration already present." (exit 0) and removed `pending`, so the web admin password was never set; up to 5.0.0.17 a failed `saslpasswd2` likewise left the Cyrus admin account unset. Upgrading the package does not resume it (no `pending`, no `init-steps`): set the passwords with `sudo change-passwords`, which sets the MariaDB root, Cyrus admin and web admin passwords. | FX-118 (fixed, tlania-firstboot 5.0.0.17); `tlania-firstboot/debian/changelog` (5.0.0.17, 5.0.0.18); `tlania-firstboot/tlania-admin-passwords` (`run_first_boot_init`, `tlania_cli_mysql_passwd`); `tlania-firstboot/debian/change-passwords.8` |

## 3. Open defects

| # | Defect | Source |
|---|---|---|
| K23 | **UEFI firmware sometimes does not start the installer from the optical drive** ("Device Error" reading `\EFI\BOOT\grubx64.efi`); booting again fixes it. Seen with OVMF on an emulated AHCI DVD (19 of 100 UEFI boots); with virtio-scsi 0 of 118, which is now the test harness default (`--cdrom-bus scsi`). Not known on real hardware (no recorded real-hardware row yet, K2). | FX-07 (open); FX-97 (harness fixed); L150, L164; `docs/installer/README.md` (F8) |
| K24 | A component's purge test failed once in CI (`deb_lifecycle_test.sh: purge exits 0`, 40/1) and was not reproduced in 7 runs; the test now prints the purge's rc and log. | FX-05 |

## 4. Release-process items still open (not product limits)

These are not user-facing limits; they must be closed, or restated as limits, before the notes are
final.

| # | Item | Source |
|---|---|---|
| P1 | The netinstall's pinned keyring version and sha256 are set together before the rc tag (the keyring is now 0.1.0~alpha3 after the UID change; FX-113 was folded into the unreleased 0.1.0~alpha3, so the name stays alpha.3). `pin-keyring.sh` was hardened after a verifier found control-area and payload gaps; that correction was in progress at L186. | FX-52; FX-44 (L166, L169); FX-113; L186, L187 |
| P2 | The rc ISO is rebuilt after the history rewrite and the key UID change; round 7b predates both. | L164, L176 |
| P3 | No 24 h soak on an rc ISO yet: a 30-minute soak (PASS) ran on the round-7b ISO, and a 24 h soak on the lab-only dress-rehearsal ISO was running until about 2026-11-27 23:30 CST (not rc evidence). | L170, L185; T19.7 in `phase-19-validation.md` |
| P4 | The independent verifier of the release candidate (T19.8) has not run. | `phase-19-validation.md` T19.8 |
| P5 | The lifecycle tests (`tests/deb_lifecycle_test.sh` of each component) run with `docker/lifecycle/run-lifecycle.sh`, but no CI runs them automatically. | FX-104; L148, L152 |
| P6 | The Actions logs and artifacts of the private period are archived but not yet deleted; deletion runs right before the repositories go public (T20.6). | FX-82; L161, L167 |
| P7 | The Proxmox lab is in use again (D-L181). The read-only FX-16 check of L183 found SMART PASSED on the disks in use and 0 I/O errors since boot; the old degraded 3 TB disk is not mounted and holds no lab storage (watch item). The lab rows of phase 19 (K2) are in progress; dress rehearsals on a lab-only ISO ran on 2026-11-26/27 (L184, L185, L187). | FX-16; D-L181 (L181), L183, L184, L185, L187 |
| P8 | Tooling residuals: `lab/switch-main.sh` has a small window between the tag re-read and the leased push (the lease guards `main`, not the tag); `lab/go-public.sh` accepts a truncated archived run log whose `MANIFEST.tsv` row matches. | L155, L173 |
| P9 | Test environment only: `tlania-docker-init` of `tlania/controlpanel:alma10` exceeds its 15-minute timeout on the HDD host. | FX-36 |
| P10 | The T19.3 egress rehearsal (VM 204, battery fully green) saw 0 `issabel.*` queries and two third-party names, both fixed in packages: FX-112 (SpamAssassin, tlania-email-admin 5.0.0.32) and FX-113 (apt-listchanges, tlania-release 0.1.0~alpha3). A rerun with the fixed packages, showing 0 third-party queries, has not been recorded. | L187; FX-112; FX-113; `docs/manual/TRACE.md` (SpamAssassin row, "pendiente: repetición de T19.3") |

## 5. Deferred after the alpha

| # | Item | Source |
|---|---|---|
| B1 | About 73 minor items left open in the `## Deferred fixes` sections of the EL10 modernization plans (endpointconfig2, email_admin, reports, pbx, agenda, issabelpbx, my_extension, security, panel, packetbl, portknock, system, small repos) were re-verified and moved out of the release, to the Phase 12 backlog; the backlog file does not list them one by one. | T0.8 evidence in `odd/tasks/tlania-distro/phase-00-baseline.md` |
| B2 | Post-release backlog: operator panel front end, Asterisk maintenance, Debian 14 rebase before 2028-08, ifupdown network module, AppArmor profiles, Dovecot. | index board row "backlog" (`phase-12-post-release.md`); risk register |

## 6. Corrections the existing notes and manual need

Found while drafting this list. Applied to `notes-0.1.0-alpha.md` on 2026-11-24 (T20.4), for
the DAHDI and lab items to the notes and the manual on 2026-11-26, and for the last item on
2026-11-27.

- The voice of Tania: the paid plan allows redistribution and FX-14 is closed (L162, L169). Done in
  the notes and in `15-limites-conocidos.md`.
- Purge: since FX-105 (tlania-endpointconfig2 5.0.0.22) the purge drops the `endpointconfig`
  MariaDB database (L152). The notes do not list it; `15-limites-conocidos.md` already says so.
- DAHDI wording: "sin DAHDI en 0.1.0 alpha" while no card has been tested (K1), plus K25 (root
  helper since FX-110). Done in the notes and, on 2026-11-26, in `15-limites-conocidos.md`
  ("Sin DAHDI en 0.1.0 alpha") and `01-requisitos.md`.
- Lab validation: D-L181 supersedes D-L163; the lab rows, including the real x86-64-v2 row, are
  in progress in parallel with QEMU (K2). Done on 2026-11-26 in the notes ("Cómo se probó",
  "En curso en el laboratorio"), in `15-limites-conocidos.md` ("Validación en curso en el
  laboratorio") and in `01-requisitos.md` ("CPU"). Final wording at T20.7, from
  `docs/installer/results.md`.
- 2026-11-27 sync (L184-L187, FX-110 to FX-113): FX-110 complete (K25 moved from "Open defects"
  to "Not tested"); SpamAssassin trade-off (K27) in the notes ("Correcciones de última hora",
  "Límites conocidos") and in `15-limites-conocidos.md` ("Comportamientos conocidos"); FX-113,
  the phone menus in the system language, the tlania-framework 5.0.0.49 module-install fix and
  the wider Spanish translation in the notes' "Correcciones de última hora"; the lab dress
  rehearsals (not rc evidence) and the egress result (P10) in "Cómo se probó".
