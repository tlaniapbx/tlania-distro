# Installer results (T9.4-T9.8), 2026-11-21

Procedures: [README.md](README.md). Product name D20: **Tlania 0.1.0 alpha** (prueba de concepto,
no apta para producción). Lab files: `/home/desarrollo/tlania-lab/iso/` (`out-N/` ISOs,
`test-runs/<run>/` logs and inventories, `attended/` screenshots of the attended install).

## ISO builds (T9.4)

| Build | Inputs | Result |
|---|---|---|
| out-1 | CI artifacts of the morning (`inputs-1`), tlania-asterisk 24.0.0-2 | built; the install stopped on `missing packages: kdump-utils`; MariaDB 10.11 picked by the solver |
| out-3 | same, `kdump-utils`/`makedumpfile` in the installer list, `mariadb11.8-server` pinned | used by runs r3 and the attended install |
| out-4 | newest green artifacts at 14:3x UTC (`inputs-2`: framework 25b4a85, firstboot 7d85b56, tlaniaPBX 54d9cd7, pbx 9f6c634, release 9eeac47…) | `Tlania-1.0-x86_64.iso`, runs f1, f2, d2 |
| out-5 | `inputs-2`, D20 naming | `tlania-0.1.0-alpha.1-x86_64.iso`, volume `TLANIA-0-1-ALPHA-X86_64`, runs f3, d3 (their battery used the renamed tlaniaPBX tests by mistake, see F9) |
| out-6 (final) | newest artifacts at ~17:00 UTC (`inputs-3`: tlania-release 0.1.0-0.1.alpha1 e17104e, firstboot 1898a79, pbx 79ffd71, tlaniaPBX 477a0a6, framework c1987d7…) | `tlania-0.1.0-alpha.1-x86_64.iso`, sha256 `0faeea11…015d47`, runs g1, dg |

out-6 build (`build-iso.sh`, 3m35s-4m with fast mirrors, 13m with a slow one):
- boot ISO sha256 `d842df0d…54f4d` = signed CHECKSUM, `VALIDSIG` by `EE6DB7B98F5BF5EDD9DA0DE5DEE5C11CC2A1E572`;
- 27 Tlania RPMs signed with subkey `F612214267D887A14FCB03FA8FB57350DD0CF4F7`; closure 1024 RPMs
  (1019 MB); signatures: AlmaLinux 938, EPEL 60, Tlania 27, rejected 0; no PHP 8.3, no Remi;
- `ksvalidator -v RHEL10 iso/tlania.ks`: clean (rc 0, pykickstart 3.52.13);
- size 2025193472 bytes (1.89 GiB, under the 2 GiB U6 limit); `checkisomd5`: PASS (every build);
- `SHA256SUMS.asc` verified in the container and on the host (`gpg --verify`: good signature,
  primary `A6D2 4829 … 9BC9 9E1A`, subkey `F612 2142 … DD0C F4F7`);
- boot menus (BIOS and UEFI): "Install Tlania 0.1.0 alpha" (default, `inst.text`), "Install
  Tlania 0.1.0 alpha (graphical)", "Test this media & install Tlania 0.1.0 alpha",
  Troubleshooting → basic graphics, "Rescue a Tlania system".
- Package origins: `out-N/packages.tsv` (also on the ISO); `SOURCES.md` on the ISO.
- Finding: `gcc`, `gcc-c++`, `kernel-headers` and `perl-ExtUtils-*` are still in the closure
  (perl development chain, noted in T9.1); not traced further.

Boots: BIOS (SeaBIOS) and UEFI (OVMF) install in every run below; **Secure Boot** with AlmaLinux's
`OVMF_CODE.secboot.fd` + `OVMF_VARS.secboot.fd` ("SB enabled, MS certs enrolled", edk2-ovmf
20260221-7.el10.alma.1): installer and installed system boot, `mokutil --sb-state` on the guest =
`SecureBoot enabled` (runs r3-uefi-sb, f3-uefi-sb). shim/grub/kernel are the unmodified AlmaLinux
binaries.

## Attended install (T9.5, T9.6), out-3, UEFI, no network

Driven by keystrokes on the VGA console like a person (screenshots `attended/01..24.png`):
GRUB menu → Enter (default text entry) → hub (language es_MX, time zone America/Mexico_City,
source `file:///run/install/repo/tlania`, software "Instalación mínima", kdump on preset) → 5
(destination: whole disk, LVM) → 8 (root password; a password containing "Root" is refused as weak)
→ `b`. Timings: power on → begin 218 s (including typing), install 1235 s, first boot dialogs after
~150 s, first boot steps ~8 min (install_amp + passwords), **web login as admin 1955 s (32.6 min)
after power on**.

T9.6 checklist:
- before the first boot finished, `admin` with empty, `admin`, `palosanto`, `eLaStIx.2oo7`,
  `password`, `tlania`: all refused (no default password);
- first boot asks MariaDB root password (twice), web admin password (twice), PBX language and SIP
  driver (chan_pjsip default), then the console shows `Tlania 1.0 (basada en Issabel) -
  localhost.localdomain` / `Interfaz web: https://10.0.2.15/` (issue from the tlania-release
  artifact used, still 1.0 before D20);
- HTTPS certificate generated on each machine: the automated installs r3 (3) and netinstall show 4 different SHA-256 fingerprints (not baked into the ISO);
- web login with the password typed in the first boot: OK; login page says Tlania.

## Automated install test (T9.8)

Default stages: install offline → first boot from the answers file → `checks` → `pages` → `funca`
→ `funcb` → `battery` (vm.sh `setup 00 01 02 03 04 05 06 11 09 10`, PSTN=0) → inventory.

| Run | ISO | Firmware | install | first boot | checks | pages | func A | func B | battery | result |
|---|---|---|---|---|---|---|---|---|---|---|
| r3-bios | out-3 | BIOS | 1267 s | 433 s | 42/0 | 84/0 | 351/2 (F1, fixture) | 459/0 | cascade F1 (stopped) | RED: F1 |
| r3-uefi | out-3 | UEFI | 1276 s | 335 s | 42/0 | 84/0 | 351/2 (F1, fixture) | 459/0 | cascade F1 (stopped) | RED: F1 |
| r3-uefi-sb | out-3 | UEFI + Secure Boot | 1462 s | 288 s | 42/0 | 84/0 | 351/2 (F1, fixture) | 459/0 | cascade F1 (stopped) | RED: F1 |
| f1-bios | out-4 | BIOS | 1132 s | 486 s | 42/0 | 84/0 | 357/4 (F1 + wrong fixture context) | 459/0 | 01 aborted, 02 1/4, 03 0/3, 05 0/28, 06 6/7, 11 173/13 (F1 cascade) | RED: F1 |
| f2-bios | out-4 | BIOS | 1203 s | 450 s | 42/0 | 84/0 | 360/1 (F1) | 459/0 | stopped (F1 cascade) | RED: F1 |
| f3-bios, f3-uefi-sb | out-5 | BIOS, UEFI + SB (1 firmware retry, F8) | 1361 s, 2126 s | 465 s, 433 s | 42/0 | 84/0 | 360/1 (F1) | 459/0 | invalid (F9) | RED: F1 |
| **g1-bios** (final ISO) | out-6 | BIOS | 1288 s | 308 s | 42/0 | 84/0 | 360/1 (F1) | 459/0 | 01: 7901/7902 left by func A, 7903+ not created (F1); 02 1/4, 03 0/3 → stopped | **RED: F1** |
| **g1-uefi-sb** (final ISO) | out-6 | UEFI + Secure Boot (`SecureBoot enabled`) | 1484 s | 368 s | 42/0 | 84/0 | 360/1 (F1) | 459/0 | same as g1-bios → stopped | **RED: F1** |
| d2-uefi (diagnostic) | out-4 | UEFI | 1308 s | 429 s | 42/0 | 84/0 | 358/3 (wrong fixture context) | 459/0 | 02 5/5, 03 missing scenario (F7), 05 28/0, 06 13/0, 11 185/1 (trunk2), 10: 0 AVC | after F1: env only |
| **dg-uefi** (diagnostic, final ISO) | out-6 | UEFI | 1370 s | 358 s | 42/0 | 84/0 | **361/0** | **459/0** | 02 5/5, 03 1/2 (7902 UAS not online, call to voicemail), 04 2/0, 05 28/0, 06 13/0, 11 178/8 (portknock client not provided: harness, fixed; trunk2), 10: 0 AVC | battery re-run on the same disk with the knock client (`--stages 'noinstall checks battery'`): 02 5/5, 03 1/2 (same 7902 failure), 04 2/0, 05 28/0, 06 13/0, **11 185/1** (only `control_panel: live data shows trunk2`, lab trunk), 10: 0 new AVC; guest checks of the reboot: 41/1 (3 AVC `comm=php` → `unconfined_service_t` left by the first session's GUI suites or the workaround, outside the battery's AVC window) |

Diagnostic runs (d*) add the stage `sso-workaround` (re-runs the PBX module installer after the
first boot, see F1) and show what the batteries give once F1 is out of the way.

## Findings

- **F1 (blocker for T9.8 green, owner tlania-pbx / tlania-firstboot):** on a fresh install the
  web single sign-on file `admin/issabel_issabelpbx_auth.php` is never installed. `issabel-pbx`
  `%post` runs `setup/installer.php` while `/var/www/html/admin` does not exist yet (install_amp
  is deferred to the first boot), logs `NOTICE: /var/www/html/admin not present (issabelPBX not
  installed yet), SSO file not installed` (Anaconda `packaging.log`) and nothing runs it again after
  the first boot's install_amp. Effect: `/admin/config.php` shows tlaniaPBX's own login (func A
  `pbxadmin: no separate login` FAIL) and every battery step that drives the PBX GUI through the
  framework session fails (extensions not created → registration, calls, objects, telephony
  cascade). The reference VM had the file because its modules were installed after install_amp.
  Fix suggestion: run the PBX module installer (or just its SSO step) at the end of the first boot
  after install_amp, or from a `%posttrans`/trigger on tlaniaPBX. With that step re-run (d runs):
  func A only fails on fixtures, battery register 5/5, telephony 28/28, transport 13/13.
- **F2 (owner tlania-firstboot):** the first boot prints `PHP Warning: unlink(/var/spool/issabel-
  mysqldbscripts/roundcubedb_webmail.sh): No such file or directory in /usr/bin/issabel-admin-
  passwords on line 237` on the console (screenshot `attended/19.png`).
- **F3 (owner tlania-firstboot, minor):** keys typed while no dialog is open are echoed on tty1
  (part of a password showed in the corner while the MariaDB step was running).
- **F4 (Phase 8):** the installed `tlania.repo` points at the unpublished Pages repository (404), so
  any online `dnf` fails until Phase 8 publishes it; the test fragment adds
  `skip_if_unavailable=1` to the `tlania` repository (test only).
- **F5 (CI/packaging):** component NVRs did not change between the two artifact sets
  (e.g. `issabel-firstboot-5.0.0-7` from ea11056 and from 7d85b56): a repository update would not
  offer the newer build. Release bumps are needed before Phase 8 publishes.
- **F6 (Phase 6):** first boot dialogs and texts still say Issabel / IssabelPBX (expected before
  the rename).
- **F7 (test harness):** `vm.sh` stage 03 needs `xml/uac_call.xml`, which lives in
  `tlaniaPBX/tests/sipp/` and is not pushed by `vm.sh` (the reference VM had it from older runs);
  `test-install.sh` copies it after `setup`. Stage 11 `control_panel: live data shows trunk2` and
  the PSTN parts need the lab trunk of the reference VM; not present on a fresh install.
- **F9 (test harness, fixed):** the tlaniaPBX working tree moved to the Phase 6 branch `tlania`
  during the day; its battery expects `/root/tlania-install` and tlania names, so the f3/d3
  batteries aborted at stage 01. `test-install.sh` now extracts the battery from tlaniaPBX `main`
  (`--battery-ref`), matching the pre-rename packages on the ISO.
- **F8 (environment):** 3 of 9 UEFI installs never started the installer (OVMF `failed to load
  Boot0002 "UEFI QEMU DVD-ROM QM00005": Not Found`, disk untouched, qemu ended after ~20 min) while
  several VMs and builds ran on the host; the same ISO installed in the other UEFI runs.
  `test-install.sh` retries once and reports it. Not reproduced on demand; open.
- **F10 (open, test or product):** battery stage 03 `CALL 7901->7902`: the SIPp UAS of 7902 never
  becomes `Avail` (`NOT online 7902`, 7903/7907 online), so the call is answered by voicemail
  (CDR `ANSWERED`, no `dstchannel`, CEL without `BRIDGE_ENTER`); 2 of 2 attempts on the final ISO
  with F1 bypassed. Passes on the reference VM; not investigated further (stage 05 telephony with
  the same extensions passes 28/28).
- Text installer header reads "anaconda … for Tlania 10.3" (`.buildstamp` `Version=10.3` is
  required for `$releasever`, T9.2).

## Netinstall (T9.7)

Clean AlmaLinux 10.3 minimal (stock boot ISO, plain kickstart via an `OEMDRV` disk, mirrors):
base install 646 s, 448 RPMs. `tlania-netinstall.sh --yes` against a test repository with the 27
signed Tlania RPMs of the ISO (AlmaLinux and EPEL from the public mirrors): run 1 OK in 796 s
(315 s on a quieter host) → 997 RPMs, PHP 8.4.27, MariaDB 11.8; run 2 OK in 10 s, "already
installed", package list unchanged (idempotent). After reboot: first boot from the answers file
done 347 s after power on, guest checks 42/42 PASS. Package differences with the ISO install:
[../baseline/iso-vs-vm.md](../baseline/iso-vs-vm.md) (only boot/storage/hardware packages the
installer adds by itself; the Tlania, PHP and MariaDB sets are identical).

## Verification summary

| Command | Observed |
|---|---|
| `ksvalidator -v RHEL10 iso/tlania.ks` (pykickstart 3.52.13, every build) | rc 0, no message |
| `iso/build-iso.sh` (out-6) | 10m10s; closure 1024 RPMs; signatures AlmaLinux 938 / EPEL 60 / Tlania 27, 0 rejected; 2025193472 bytes (1.89 GiB) |
| `checkisomd5 --verbose` (in the build) | "The media check is complete, the result is: PASS." |
| `sha256sum -c SHA256SUMS`, `gpg --verify SHA256SUMS.asc` (host, public key only) | "La suma coincide"; good signature, primary A6D2…9E1A, subkey F612…F4F7 (checked on out-4; out-6 verified in the build step) |
| BIOS boot + install (SeaBIOS) | r3, f1, f2, f3, g1: installed (951 RPMs) |
| UEFI boot + install (OVMF) | r3, d2, d3, dg + attended: installed (995 RPMs) |
| Secure Boot (AlmaLinux OVMF secboot, MS keys) | r3, f3, g1: installed and booted, guest `mokutil --sb-state` = SecureBoot enabled; 3 of the UEFI attempts never started the installer (F8) |
| `iso/tests/lists_test.sh` | 3/3 PASS (pinned list = ks = netinstall; no component name outside the list file) |
| ShellCheck (EPEL, in the build image) on every script of iso/ and netinstall/ | rc 0 |
| T9.8 default stages, final ISO (g1-bios, g1-uefi-sb) | RED both, identical: checks 42/0, pages 84/0, func A 360/1 (`pbxadmin: no separate login`, F1), func B 459/0, battery cascade from F1 |
| T9.8 with F1 bypassed (dg-uefi) | see the table above |
| netinstall on clean AlmaLinux 10.3 | run 1 OK (796 s), run 2 idempotent (10 s); guest checks 42/0 |
