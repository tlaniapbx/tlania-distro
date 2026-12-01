# Known limits of Tlania 0.1.0-alpha.3 (input for the release notes)

Final list of known limits for the exit gate of Phase 19 ("Lista final de límites conocidos (entrada
de las notas de la versión)", `odd/tasks/tlania-debian13/phase-19-validation.md`). This file is the
master: the Spanish release notes (`docs/release/notes-0.1.0-alpha.md`, "Límites conocidos") and the
manual page `docs/manual/15-limites-conocidos.md` are user-facing summaries written from it (section
7 maps every item to them); the migration-specific limits stay in `docs/migration/known-limits.md`
and are only referenced here.

State: 2026-11-30, plan Log up to L204; fixes up to FX-134. The list applies to the release as it
will ship, validated on release candidate rc2 (`tlania-0.1.0-alpha.3-rc2`, tlania-distro a43b0f7),
which replaces rc1. The rc2 24 h soak ended 2026-11-30T17:03Z and passed (K30, P3). Every item cites
its source: an `FX-` ID of `odd/tasks/tlania-debian13/fixes.md`, a decision (`D..`, `D-L..`) or a
Log entry (`L..`) of `odd/tasks/tlania-debian13.md`, or a file of this repository. An item whose
source changes is updated here before the notes are.

Columns: **What** the limit is, its **impact** for the user, the **workaround** or how to recover,
and its **source**.

## 1. Not tested in this alpha

| # | What | Impact | Workaround / recovery | Source |
|---|---|---|---|---|
| K1 | **No DAHDI in 0.1.0 alpha.** No telephony card has been tested with real ports: the lab TDM410 cannot be passed through to a VM (RMRR failure of the Proxmox host BIOS), so T19.4 did not run and does not gate (D33). `chan_dahdi` is built (`tlania-asterisk-dahdi`), but no DAHDI kernel driver package ships and DAHDI is not in the `tlania` metapackage. Debian 13's `dahdi-dkms` 3.1.0 builds on kernel 6.12 and `wctdm24xxp` loads, which does not replace a card test. | Analog (FXO/FXS) and digital (E1/T1) cards are unsupported in practice. | SIP gateways. With Secure Boot, locally signed DKMS modules need an enrolled MOK key. | D33; T19.4 (open, non-gating) in `phase-19-validation.md`; L184; `docs/debian/spikes/S-DAHDI.md`; `docs/release/verify-rc-handoff.md` section 5a, D4 |
| K25 | **The DAHDI page goes through the root helper, untested with a card.** `/etc/dahdi` (except `system.conf`), `/etc/modprobe.d/dahdi.conf` and `/etc/wanpipe` are root's (FX-109). Since tlaniapbx 2.12.0.37 with tlania-system 5.0.0.39 the page writes them through `tlania-helper dahdiconfig`, which validates every value, and since 2.12.0.41 with 5.0.0.42 it runs `dahdi_cfg` through the helper (`--cfg`, fixed arguments); a refusal or failure shows a notification (Spanish since 2.12.0.42). | The GUI path that configures a card has only been exercised without hardware. | Check the notification and `dahdi_cfg -vv` by hand after a change on a system with a card. | FX-109, FX-110 (fixed); L183, L184, L186; `tlaniaPBX/debian/changelog` (2.12.0.37-2.12.0.42); `tlania-system/debian/changelog` (5.0.0.39-5.0.0.42) |
| K2 | **No real x86-64-v1 hardware.** On rc2 the CPU rows are green on the lab's real x86-64-v2 host (Xeon E5-2643 v1, no AVX2; VMs 206 UEFI and 202 BIOS with CPU type `host`), on emulated `Nehalem` (v2) and `qemu64` (v1) lab rows and on one local QEMU row (T19.6: "4 lab row(s), 1 QEMU row(s), all GREEN, no copied row"). The v1 level was only tested on an emulated CPU. | A real pre-2009 (v1-only) machine has not been tried. | Use x86-64-v2 or newer hardware; report a v1 result. | D-L181 (L181); L192; T19.6 in `phase-19-validation.md`; `docs/installer/results.md` ("rc rows (T19.6)") |
| K3 | The emulated-CPU rows run the install and the guest checks (plus pages and battery in the lab rows); the full real-server battery ran on the `host` CPU rows. | Little: the code paths are the same. | — | D-L127 (L127); `docs/installer/results.md` |
| K4 | No install from a USB stick on a physical machine: every install test was a virtual machine. | Writing the ISO to a USB stick and booting real firmware is unverified. | Use the ISO in a VM, or report the result on hardware. | `docs/installer/results.md` |
| K5 | Not tested: an Internet SIP provider, outgoing mail to the Internet (no outbound relay), a Let's Encrypt certificate requested from the web GUI. | These work in principle but have no recorded run. | Test them before relying on them. | `docs/manual/15-limites-conocidos.md` ("Sin probar") |
| K6 | No call to the public telephone network was made (no PSTN test without the user's number and OK). | PSTN calls are unverified (they also need DAHDI or a SIP provider, K1, K5). | — | index "Needs the user" (T19.4) |
| K7 | Migration from Issabel 4 (CentOS 7) and Issabel 5 (Rocky 8) is best effort: `tlania-export` was tested in containers, a full import from such a system was not rehearsed (the rc2 migration row used the EL10 source and the T0.6 backups). Candidate differences C1-C9 are documented. | An import from those systems may need manual fixes. | `tlania-import --dry-run` first; `tlania-import --rollback` restores the target. | `docs/migration/known-limits.md` L9, C1-C9; L156; T19.5 (L192) |
| K8 | **The attended (console) install was not run on rc2.** Every rc2 install (VMs 202, 209, 203, 204, 206-208 and the QEMU rows) used the answers disc; the attended path was measured once, on a local QEMU UEFI guest with the round-6 ISO. The T19.2 box stays open for that clause. | The interactive installer dialogs of the shipped ISO have no recorded run. | If a dialog fails, install with the answers disc (`docs/installer/README.md`) or report it. | L145, L193; T19.2 first box in `phase-19-validation.md` |
| K9 | The source admin password of the T0.6 reference backups is not available, so the admin login check after importing them (R7) was not run (informational in the rc2 backup-restore and migration rows). | The "old admin password works after import" step has no lab proof. | `sudo change-passwords` sets the web admin password. | L144, L149, D-L175; L192 |
| K30 | **The 24 h soak of the 0.1.0-alpha.3 validation runs its SIPp call generator on the system under test.** T19.7 asks for the generator in its own VM or container; after a host reboot killed the first rc1 soak, the restarted soak, and the rc2 soak after it, run SIPp on the target guest itself (one short call to the echo test every 10 s, 8640 calls in 24 h). Result of the rc2 soak (24 h, 2026-11-29T17:03Z to 2026-11-30T17:03Z, one installed system restored from snapshot `installed`): `SOAK: PASS (289 samples over 86398 s)`, 8640 of 8640 calls ok, 0 failed, 0 failed units, 0 AppArmor denials, 0 PHP fatals, nftables hash unchanged, logrotate ran; the mean RSS of the last 6 h against hours 2-8 (limit +10 %) was asterisk +0.3 %, mariadbd +6.2 %, php-fpm 0 %, apache2 +3.9 %. | The generator's memory and CPU count in the guest's samples and the calls never cross a network between two machines, so the soak says less about network-facing load. | — (validation scope; a soak with a separate generator is for a later release). | D-L191 (a) (L191); L192; L204; `docs/release/verify-rc-handoff.md` section 5a, D5; T19.7 in `phase-19-validation.md` |
| K32 | **CI/CD runs on the project's Gitea, not on GitHub Actions (D50).** The CI conclusion at the rc2 SHAs (T19.1) and the `compare-rc.sh` reference pool (T19.1b) come from a Gitea with act_runner on lab VM 230 (D49, confirmed as the design by D50). GitHub Actions could not start jobs for the release in November (account payments failed or spending limit; 22 of 22 `main` runs `failure`) and works again since 2026-12-01, but its runs are not a gate. Two Gitea jobs failed once and passed on rerun of the same commit (`tlania-asterisk` pjproject `make -j8` race, `tlania-distro` `go_public_test.sh` 600 s cap). | Nobody outside the project sees a CI badge or run history on GitHub; the packages are proved by the project's own CI and the lab runs. No aptly staging snapshot of the rc packages exists yet (P11). | The release notes name where the CI runs; the publication steps run on the Gitea or locally. | D49; L197, L198, L199; `docs/release/verify-rc-handoff.md` section 5a, D1 |

## 2. Known behaviours (by design or by decision)

| # | What | Impact | Workaround / recovery | Source |
|---|---|---|---|---|
| K10 | A Tlania-to-Tlania restore of a GUI backup keeps the **target's** admin GUI password (backupengine design); the restored Cyrus admin entry is set again to the target's password. `tlania-import` (migration from an Issabel/EL10 source) instead sets the source's admin password unless `--keep-admin-password` is given. | After a restore, log in with the target's password. | `sudo change-passwords` to change it. | D-L175 (L175); FX-108 (fixed, tlania-system 5.0.0.38); `tlania-import --help`; `docs/migration/known-limits.md` L13 |
| K11 | `tlania-import --rollback` saves and restores only the nftables table it owns, `table inet tlania`; tables of other owners are neither saved nor put back. A restore point whose saved table is missing or empty is refused and nftables are left as they are (5.0.0.48). | Rules of docker, iptables-nft or an administrator's own tables changed between import and rollback stay changed. | Save those tables yourself before importing. | FX-106 (fixed, tlania-framework 5.0.0.47, 5.0.0.48); L154, L167, L178 |
| K12 | The admin web session expires after 24 minutes idle (Debian's `session.gc_maxlifetime` 1440 and `phpsessionclean`); the 30-day `ini_set` in `config.php` has no effect on Debian. | The administrator logs in again after 24 idle minutes. | — | D-L172 (L172); FX-107 (battery bug, not product) |
| K13 | Asterisk is never restarted by a package upgrade or by needrestart; the upgrade leaves a "restart pending" flag. | Fixes in Asterisk take effect only after a restart. | Restart Asterisk by hand at a quiet time. | D46 |
| K14 | Removing a module package takes it out of the GUI and keeps its data; only `purge` deletes data. A full purge keeps, on purpose, the databases, passwords, certificate and Asterisk/mail data created at first boot. | Data survives a purge. | The manual lists what remains and how to delete it. | D40; `docs/manual/15-limites-conocidos.md` ("Lo que queda después de purgar Tlania") |
| K15 | Only the `tlania-13-testing` channel exists in the alpha. Until the repository is published (T20.7), `apt-get update` on an installed system reports the missing `Release` of `tlania-13-testing`. | `apt-get update` exits with an error; Debian packages update normally; no Tlania packages online. | Set the `tlania-13-testing` stanza to `Enabled: no` until publication. | D21, D35; FX-66 (documented decision); `docs/migration/known-limits.md` L10 |
| K16 | Migration does not carry the time zone (CDR times are local without zone). The source's firewall state travels with the data: rules imported from an inactive firewall are not loaded until it is activated. | Wrong CDR times or an inactive firewall after import. | Set the source's zone before importing; activate the firewall. | `docs/migration/known-limits.md` L12, L8 |
| K17 | No in-place upgrade from Issabel: data moves by export and import to a new Tlania; between alpha builds only `apt full-upgrade` is promised and an alpha may require a reinstall. | A new machine (or reinstall) is needed. | Export/import (manual chapter 7). | `docs/manual/15-limites-conocidos.md` ("Problemas conocidos"); D21 |
| K18 | An offline install leaves the host as `<host>.localdomain` (Postfix `myhostname`, `/etc/mailname`). | Mail to the Internet may be refused. | `sudo postconf -e myhostname=<fqdn>` and `sudo systemctl reload postfix`. | FX-08; `docs/manual/15-limites-conocidos.md` |
| K19 | An interrupted `install_amp` during the first boot fails once (`Unknown Setting`) on the next attempt; the next retry succeeds. | One failed attempt in the log. | None needed: the first boot retries by itself (up to 3 attempts, K28). | L48; `docs/manual/15-limites-conocidos.md` |
| K20 | AppArmor stays as Debian ships it; Tlania ships no profile of its own in the alpha. | No extra confinement of the PBX services. | — | D32; `docs/manual/10-apparmor.md` |
| K21 | Country filtering (GeoIP) needs MaxMind GeoLite2 data (free key); without it the country rules are skipped with a warning. | No country filtering out of the box. | Install the GeoLite2 data. | `docs/manual/15-limites-conocidos.md` ("Comportamientos conocidos") |
| K22 | Out of this release: `callcenter`, `ai_assistant`, `addons`, `ledcontrol`; the original project's online services (registration, online module repository, news) are removed. | Those features are absent. | Modules install and update with `apt`. | D14, D12 |
| K26 | After a boot with no network, Prosody (XMPP) resolves names through libunbound's root hints until it is restarted (it reads its DNS configuration once at start). | Server-to-server XMPP lookups ignore the resolvers that appear later. | `sudo systemctl restart prosody` once the network is up. | FX-111 (fixed, tlania-prosody-auth 1.0.12); L184 |
| K27 | **SpamAssassin network tests are off by default.** `/etc/spamassassin/tlania-network-tests.cf` (a conffile of tlania-email-admin since 5.0.0.32) sets `dns_available no` and `skip_rbl_checks 1` and keeps Razor/Pyzor off, so spamd sends no message data (sender, relays, links) to third-party DNS blocklists, URI lists, SPF/DKIM lookups or Razor/Pyzor. The rc2 egress row saw 0 third-party queries with it. | Local rules, Bayes and the auto-whitelist still score, but spam detection is weaker by default. | Turn the network tests on (`dns_available yes`, `skip_rbl_checks 0`, `spamassassin --lint`, `systemctl restart spamd`); package upgrades keep the change. Some lists (Spamhaus) refuse queries from public resolvers and restrict commercial use. | FX-112 (fixed); L187, L192; `docs/baseline/deb13/egress-lab-rc2.md`; `docs/manual/11-correo.md` ("Filtro antispam (SpamAssassin)") |
| K28 | **The first boot retries a failing step on every boot, with no attempt limit.** `tlania-firstboot.service` runs at every boot while a marker of `/var/lib/tlania-firstboot/` remains (`pending`, `firewall-pending`, `spool-pending`); only the deferred `install_amp` stops after 3 attempts (`installamp-attempts`). A failing Cyrus admin password or web admin password step (`init-steps`, tlania-firstboot 5.0.0.17-5.0.0.18) and a failing queued database script of `/var/spool/tlania-mysqldbscripts` (5.0.0.15) are retried at each boot until they succeed. The self-signed certificate runs again only when the run stopped before it: a failure of its own is a warning and not retried. rc2 ships tlania-firstboot 5.0.0.19. | While the password step keeps failing, no Tlania packet filter is loaded (`firewall-pending` is created only once the passwords are set) and, on an unattended install, `/etc/tlania-firstboot.answers` (root, 0600, MariaDB root and web admin passwords in plain text) stays on disk; without an answers file the password dialogs come back on tty1 at every boot. | `journalctl -u tlania-firstboot` (summary) and tty1 (`ERROR:` lines); fix the cause and reboot, the next boot completes only the missing steps; `sudo tlania-admin-passwords --apply-spool` retries failed database scripts. Only when `/var/lib/tlania-firstboot/` is empty use `sudo change-passwords`. The answers file is removed when the first boot completes (and by purge since 5.0.0.18). | FX-116, FX-118; `tlania-firstboot/tlania-firstboot`, `tlania-firstboot/tlania-admin-passwords` (`run_first_boot_init`, `run_generate_self_signed`, `--apply-spool`), `tlania-firstboot/tlania-firstboot.service`; `tlania-firstboot/debian/changelog` (5.0.0.15-5.0.0.19); `lab/rc-commits.tsv` (a43b0f7) |
| K29 | **A first boot that half-failed under tlania-firstboot 5.0.0.16 or earlier left the web admin password unset** (and, up to 5.0.0.17, a failed `saslpasswd2` left the Cyrus admin unset): those versions printed "Password configuration already present." (exit 0) on the next boot and removed `pending`. Only systems installed with an earlier build (alpha.2 or older) can be affected; the rc2 ISO ships 5.0.0.19. | Upgrading the package does not resume it (no `pending`, no `init-steps`): the web admin (or Cyrus admin) account has no password set. | `sudo change-passwords` sets the MariaDB root, Cyrus admin and web admin passwords. | FX-118 (fixed, tlania-firstboot 5.0.0.17); `tlania-firstboot/debian/changelog` (5.0.0.17, 5.0.0.18); `tlania-firstboot/debian/change-passwords.8` |
| K34 | **The `tlania-asterisk` packages are not bit-for-bit reproducible, and the optional DAHDI build is not hermetic.** Two from-zero rc2 builds give the same names, architectures and versions for the 38 packages, and 5 packages differ in bytes, all `tlania-asterisk` 24.0.0-11. Build-order artefacts (no change in code or data): the `.gnu_debugaltlink`/`.gnu_debuglink` CRC of every ELF (dwz multifile) and the module order in `core-en_US.xml`. A real content difference (T19.8 finding F1/F2, verified file by file): the from-zero builder had `libss7-dev`, `libopenr2-dev`, `libnewt-dev`, `libopus-dev` and `libresample-dev` installed, which `debian/control` neither requires nor disables, so `tlania-asterisk-dev` has five more `HAVE_*` macros in `autoconfig.h` and `tlania-asterisk-dahdi` has a larger `chan_dahdi.so` and two extra `Depends` (`libss7-2.0`, `libopenr2-3`) that the ISO package table does not contain. | A rebuild gives different checksums for those 5 packages; the optional `tlania-asterisk-dahdi` package built by the ISO builder differs from the one in the apt repository and cannot be installed offline from the disc. The `tlania` metapackage does not pull it. | Compare with `lab/compare-rc.sh` plus `docs/release/from-zero-rc2.md`, which states the cause of each difference. Fix after 0.1.0 alpha (it changes `tlania-asterisk`, hence a new release candidate): list those libraries as Build-Depends and add the runtime libraries to the ISO, or disable the features in `debian/rules`; for bit-for-bit builds also `dwz` without a shared multifile. | L198; `docs/release/from-zero-rc2.md` ("Follow-up") |
| K31 | **A Roundcube update on a system installed before tlania-email-admin 5.0.0.37 could leave dpkg half-configured.** dbconfig-common kept an empty database type in `/etc/dbconfig-common/roundcube.conf`; the next `roundcube-core` update failed ("Unsupported database driver") and every later `apt-get` exited 100 (found by T19.3 on rc1). Fixed in 5.0.0.37 and 5.0.0.38, which rc2 ships; the rc2 upgrade row is `UPGRADE: PASS`. Only systems installed from alpha.2 or rc1 can be affected. | `roundcube-core`, `roundcube-plugins` and `roundcube` stay unconfigured; apt keeps failing. | Install tlania-email-admin 5.0.0.38 or later, then `sudo dpkg --configure -a`. | FX-133 (fixed, tlania-email_admin 5.0.0.37, 5.0.0.38); L191, L192; `tlania-email_admin/debian/changelog` |

## 3. Open defects

| # | What | Impact | Workaround / recovery | Source |
|---|---|---|---|---|
| K23 | **UEFI firmware sometimes does not start the installer from the optical drive** ("Device Error" reading `\EFI\BOOT\grubx64.efi`). Seen with OVMF on an emulated AHCI DVD (19 of 100 UEFI boots); with virtio-scsi 0 of 118, now the test harness default. Not seen on the rc2 lab UEFI rows; no real-hardware UEFI row (K2, K4). | The installer does not appear on the first boot. | Boot again; in a VM prefer a SCSI (virtio-scsi) CD-ROM. | FX-07 (open); FX-97 (harness fixed); L150, L164; `docs/installer/README.md` (F8) |
| K33 | **Two licensing points are open review items.** (1) PEAR DB 1.12.3 and PEAR XML_Unserializer / XML_Parser (PHP License 3.0, which the FSF lists as GPL-incompatible) are linked into the GPL tlaniaPBX; the Debian override `license-problem-php-license` only records that the text is shipped on purpose. (2) The CodeIgniter helpers of tlaniaPBX (`helpers/{Email,Table,form_helper,html_helper}.php`, EllisLab) have no license text in the repository; their REUSE entry is `LicenseRef-CodeIgniter-helpers-unstated` and asserts no license, and their redistribution terms are unverified. | A legal opinion or a replacement may be needed before the sources are public; the packages are not blocked by it. | None for the user; the maintainers decide in T20.5d. | `docs/legal/THIRD-PARTY.md` (items 1, 4); L200, L202 |
| K24 | A component's purge test failed once in CI (`deb_lifecycle_test.sh: purge exits 0`, 40/1) and was not reproduced in 7 runs; the test now prints the purge's rc and log. | Possibly none (test flake); a purge that exits non-zero would be visible. | Run the purge again and keep its log. | FX-05 |

## 4. Validation and release-process items (not product limits)

These describe what the rc2 evidence does not prove or what must happen before publication. They are
not user-facing limits; the notes and the manual mention only P3 (soak result) and, in one line, that
P11 leaves some validation items unproved.

| # | Item | State | Source |
|---|---|---|---|
| P1 | **Netinstall keyring pin.** `netinstall/tlania-netinstall.sh` still pins `KEYRING_VERSION=0.1.0~alpha1` and its sha256; the pair is rewritten by `tools/release/pin-keyring.sh` from the keyring `.deb` of the publication dry run, which needs Actions (P11). A change of `netinstall/` after the rc forces a new rc (T20.7 same-commit rule). | open; release blocker for the netinstall | FX-52; FX-113; `docs/release/repository.md` ("Constantes fijadas del netinstall (FX-52)"); L186, L189 |
| P3 | **24 h soak on rc2.** Done: 2026-11-29T17:03Z to 2026-11-30T17:03Z on one installed system (snapshot `installed`), 289 samples (86398 s), generator on the guest (K30): `SOAK: PASS`, 8640 of 8640 calls ok, 0 failed, 0 failed units, 0 AppArmor denials, 0 PHP fatals, nftables hash unchanged, logrotate ran. Mean RSS of the last 6 h against hours 2-8 (limit +10 %): asterisk +0.3 %, mariadbd +6.2 %, php-fpm 0 %, apache2 +3.9 %. The mariadbd growth is InnoDB buffer pool pages filled by new cdr/cel rows (about 4 kB per call, flat without calls, bounded by the 128 MiB pool), not a leak and not a product defect (L196). A first rc2 soak cut at sample 135 by a lab host outage (2026-11-28T19:09Z) does not count and is kept as `-interrupted`; the rc1 soaks do not count either. Resilience (3 reboots + 1 reset) and backup-restore passed on rc2. | closed (PASS) | L196, L199, L204; T19.7 in `phase-19-validation.md`; `docs/release/verify-rc-handoff.md` (section 5a, D5) |
| P4 | **Independent verifier (T19.8).** Interim verdict (L195, before the soak ended): rc2 is fit for 0.1.0-alpha.3 except the soak, the Actions items (P11), the attended-install box (K8, P13) and the RED-first box (P15). Since then the soak passed (P3, L204) and the RED-first box is ticked (L199). Final independent verdict not recorded yet. | open | L195, L199, L204; `docs/release/verify-rc-handoff.md` |
| P5 | The lifecycle tests (`tests/deb_lifecycle_test.sh` of each component) run with `docker/lifecycle/run-lifecycle.sh`, but no CI runs them automatically. | open | FX-104; L148, L152 |
| P6 | The Actions logs and artifacts of the private period are archived; 303 superseded artifacts were deleted (FX-82); the rest is deleted right before the repositories go public (T20.6). | open (T20.6) | FX-82; L161, L167, L189 |
| P7 | Lab state: the rc2 rows ran on the Proxmox lab and on local QEMU; the read-only FX-16 check found SMART PASSED on the disks in use (the old degraded disk holds no lab storage; watch item). The exit box "Laboratorio limpio" is still open. | open (cleanup report) | FX-16; D-L181, D-L190; L183, L191 |
| P8 | Tooling residuals: `lab/switch-main.sh` has a small window between the tag re-read and the leased push (the lease guards `main`, not the tag); `lab/go-public.sh` accepts a truncated archived run log whose `MANIFEST.tsv` row matches. | open (tooling) | L155, L173 |
| P9 | Test environment only: `tlania-docker-init` of `tlania/controlpanel:alma10` exceeds its 15-minute timeout on the HDD host. | open (test only) | FX-36 |
| P11 | **The CI/CD of the project runs on Gitea, not on GitHub Actions** (K32, D50); GitHub Actions was blocked by the account billing problem in November. The rc packages in an aptly staging snapshot of `tlania-13-testing` by the T16.3 workflow (T19.1) cannot be proved, and the GitHub CI conclusion on `main` is `failure` on 22 of 22 (jobs do not start). The two CI-dependent checks passed through the lab Gitea (D49): the T19.1 Verify line (22 repositories at the rc2 SHAs, CI success from `rc2/gitea-ci/results.tsv`) and `lab/compare-rc.sh` against the Gitea-built pool (exit 0 twice, T19.1b). The GitHub query is no longer to be repeated (D50). Also found: tlania-distro has no repository secrets or environments, so `release.yml` cannot sign or publish even with Actions back; the artifacts of the 7 green runs expire 2026-12-08. | open: the aptly staging snapshot of the rc packages (publication workflow on the Gitea or `repo/publish.sh` locally) | L189, L191, L192; `docs/release/verify-rc-handoff.md` (section 5a, D1) |
| P12 | rc1 is superseded by rc2 (FX-127, FX-131, FX-132, FX-133). On rc2: T19.1b twice complete, T19.2a, T19.2, T19.2d, T19.3, T19.5 and T19.6 PASS in `tools/release/rc-evidence.sh --tag tlania-0.1.0-alpha.3-rc2`; T19.7 soak as in P3 (PASS); T19.1 PASS and compare-rc 0 twice through the Gitea route (K32, P11); `rc-evidence.sh` gives RC-EVIDENCE: PASS; T19.4 not run (K1). | rows done except the GitHub-side items of P11 | L192, L193, L194; `lab/rc-commits.tsv` (a43b0f7) |
| P13 | **T19.2 attended install.** The T19.2 install box stays open only for its attended (console) clause (K8). | open | L193 |
| P14 | **Queue test flake on VM 202 (test side).** One rc2 battery attempt went red on "QUEUE 7920 (GUI, static member 7903) → ENTERQUEUE+CONNECT in queue_log" (27/1; queue_log ENTERQUEUE, RINGCANCELED 3488 ms, ABANDON): the caller hung up 4 s after the 200 OK while a ~2.5 s PBX-side ring delay used up a test with no margin; not a queue logic defect (the stall's own cause is unproven: the next rollback lost the guest log). The red attempt is kept and not counted; the test now holds the caller 12 s (tlaniaPBX e208761c, after rc2). No user impact: omitted from the notes and the manual. | closed (test fixed after rc2) | L192, L193; `docs/baseline/deb13/battery-lab-rc2.md` |
| P15 | **T19.1b RED-first box.** `lab/tests/vmid_guard_test.sh` and `from_zero_test.sh` were added in the same commit as the scripts (3087f40), so the history cannot show RED first. A retroactive RED was reproduced on 3087f40~1 (both tests exit 1; on 3087f40 17/0 and 9/0, ShellCheck clean) and the box is ticked. | closed (retroactive RED) | L192, L195, L199 |
| P16 | **Post-rc2 commits vs. the phase-20 same-commit rule.** Test/tool-only commits exist after rc2 (tlaniaPBX e208761c; tlania-distro 342e529, 3c44ec3 and later), so `git diff <last rc> main` is not empty as phase 20 requires; the decision (release tags on the rc2 commits, or accept test/tool-only commits after the rc) is open for phase 20. | open decision (phase 20) | L195 |

Closed since the previous sync: P2 (the rc ISO is rebuilt from zero after the history rewrite and the
key UID change: rc1 and rc2 from-zero runs, L191, L192) and P10 (the T19.3 egress row on rc2, with
FX-112 and FX-113 in the packages, saw 31 queries, 0 to `issabel.*`, 0 outside the allow list:
`docs/baseline/deb13/egress-lab-rc2.md`, L192).

## 5. Fixed by rc2 (no longer limits)

Found during phase 19 and fixed in the packages rc2 ships (`lab/rc-commits.tsv` at a43b0f7); none
leaves a limit except K31 (systems installed before the fix).

| FX | Fixed in | What it was |
|---|---|---|
| FX-123, FX-124 | tlania-system 5.0.0.45, race follow-up 5.0.0.46 | Backup engine: root file read through a symlinked backup component; root code execution through a restored DAHDI `init.conf` |
| FX-125 | tlania-framework 5.0.0.52, 5.0.0.53 | The sampler cron ran as root and could leave 0-byte root-owned databases during the first install |
| FX-126 | tlania-email_admin 5.0.0.34, 5.0.0.35 | Root jobs could create an empty `email.db` |
| FX-127 | tlania-framework 5.0.0.55 | `tlania-dbprocess`, `tlania-menumerge`, `tlania-menuremove` could create empty root-owned databases |
| FX-128 | tlania-security 5.0.0.27, tlania-firstboot 5.0.0.19 | fwconfig and first-boot SQLite access could create empty databases |
| FX-129 | tlania-framework 5.0.0.54 | Dead web first-boot form and its root password helper retired |
| FX-130 | tlania-email_admin 5.0.0.36 | Build-time DNS leak (CI/build only; no installed-system effect) |
| FX-131 | tlaniaPBX 2.12.0.47, 2.12.0.48 | PHP warnings/TypeError on a fresh install with no devices or users (restart, daynight, accountcodepreserve on every reload) |
| FX-132 | tlania-pbx 5.0.0.26 | SOAP voicemail: PHP 8 fatal, every call HTTP 500 |
| FX-133 | tlania-email_admin 5.0.0.37, 5.0.0.38 | Roundcube update left dpkg half-configured (recovery: K31) |
| FX-134 | tlania-distro (lab tooling) | Lab check defects; no product effect |

`odd/tasks/tlania-debian13/fixes.md` still lists FX-127 as `en curso` and FX-133 as `abierto, en
curso`; both are in rc2 (L192) and their rows there should move to fixed.

## 6. Deferred after the alpha

| # | Item | Source |
|---|---|---|
| B1 | About 73 minor items left open in the `## Deferred fixes` sections of the EL10 modernization plans (endpointconfig2, email_admin, reports, pbx, agenda, issabelpbx, my_extension, security, panel, packetbl, portknock, system, small repos) were re-verified and moved out of the release, to the Phase 12 backlog; the backlog file does not list them one by one. | T0.8 evidence in `odd/tasks/tlania-distro/phase-00-baseline.md` |
| B2 | Post-release backlog: operator panel front end, Asterisk maintenance, Debian 14 rebase before 2028-08, ifupdown network module, AppArmor profiles, Dovecot, a soak with the generator in its own VM (K30). | index board row "backlog" (`phase-12-post-release.md`); risk register; D-L191 (a) |

## 7. Where each item appears in the user-facing documents

N = `notes-0.1.0-alpha.md` "Límites conocidos" (or the section named); M =
`15-limites-conocidos.md` (section named). P items are not user-facing, except P3 and P11 as noted.

| Item | Notes | Manual chapter 15 |
|---|---|---|
| K1, K25, K6 | N "Sin DAHDI en 0.1.0 alpha", "Hardware" (K6) | "Sin DAHDI en 0.1.0 alpha", "Sin probar" (K6) |
| K2, K4, K5 | N "Sin probar", "Hardware" | "Sin probar" |
| K3 | — (test scope) | — |
| K7, K16, K17 | N (migration bullets, "Sin actualización en sitio") | "Sin probar" (K7), "Problemas conocidos" (K17); K16 in chapter 7 |
| K8 | N "Instalación atendida" | "Sin probar", "Validación de esta versión" |
| K9 | — (migration detail; `docs/migration/known-limits.md`) | — |
| K32, K33, K34 | `docs/release/notes-0.1.0-alpha.md` section "Límites conocidos" (2026-11-30); not yet in the manual page 15 | notes only |
| K30, P3 | N "Prueba de 24 horas"; "Cómo se probó" | "Validación de esta versión" |
| P11 | N "Validación pendiente" | "Validación de esta versión" |
| K10, K11 | N (restore, rollback bullets) | — (chapters 7, 8 and 9) |
| K12 | N "Sistema" ("Sesión de la interfaz web") | "Comportamientos conocidos" |
| K13, K14, K20, K21, K22 | N ("Sistema" for K13) | "Comportamientos conocidos", "Componentes fuera", "Lo que queda después de purgar" |
| K15 | N "Repositorio en línea" | "Problemas conocidos" |
| K18, K19, K23, K26 | N | "Problemas conocidos" |
| K27 | N "Filtro antispam" | "Comportamientos conocidos" |
| K28, K29 | N "Primer arranque" | "Problemas conocidos" |
| K31 | N "Correcciones de última hora"; "Actualizar desde alpha.2 o rc1" | "Problemas conocidos" |
| K24 | — (test) | — |

## 8. Corrections log

- 2026-11-24 (T20.4): voice of Tania (FX-14 closed), purge of `endpointconfig` (FX-105).
- 2026-11-26: DAHDI wording "sin DAHDI en 0.1.0 alpha" (K1, K25) and lab validation (D-L181, K2)
  in the notes, the manual and `01-requisitos.md`.
- 2026-11-27 (L184-L187, FX-110 to FX-113): K25 moved to "Not tested"; SpamAssassin trade-off (K27);
  FX-113 and other last-minute fixes in the notes; lab dress rehearsals and egress (P10).
- 2026-11-28 sync for rc2 (L188-L191, FX-127, FX-131 to FX-133): K31; the rc1 result and the rc2
  rows in "Cómo se probó"; K30 in the notes.
- 2026-11-28 final-for-rc2 list (L192-L195): impact and workaround columns; K2 (real v2 green on
  rc2, only v1 hardware missing), K8 (attended install not run on rc2), K28/K29 (tlania-firstboot
  5.0.0.19 in rc2), K31 (rc2 upgrade row PASS) updated; P1, P3, P4, P7, P11, P12 updated; P2 and P10
  closed; P13-P16 added; section 5 (fixed by rc2) and section 7 (mapping) added; the notes and
  chapter 15 brought in line (K12, K28, K29, K31 added to chapter 15; K8, K28, K29, P11 added to
  the notes; soak result marker, now filled).
- 2026-11-30 (T19.8 final list, L199-L204): the rc2 soak result filled in K30 and P3 (PASS, 289 samples, mariadbd +6.2 %); K32 (CI evidence from the lab Gitea, D49), K33 (PHP-3.0 and CodeIgniter licensing review items) and K34 (`tlania-asterisk` not bit-for-bit reproducible) added; P4, P11, P12 and P15 updated; K1, K2, K8 and K28-K31 checked against the rc2 evidence and left as they were.
