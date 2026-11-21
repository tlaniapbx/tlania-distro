# Phase 9 — Installer: ISO, kickstart, netinstall, automated install test
> **SUPERSEDED 2026-11-21 by D22 (base Debian 13): replaced by phase 17. Kept as the record of the EL10/RPM line (tag `el10-final`); unchecked boxes below are not pending work.**
Index: [../tlania-distro.md](../tlania-distro.md) · Specs: S1, S7, D1, D2 · Route: inline · Depends on: Phase 8 (signed repo), Phase 2 (zero manual steps)

Objective: boot the ISO, answer disk / network / root password, reboot, answer firstboot, log in to the Tlania web GUI. No Internet needed.

## Entry criteria
- [ ] Phase 8 exit gate (T8.1-T8.3 done; ISO uses local signed media repo)
- [ ] Dev machine: `qemu-system-x86_64` + KVM + OVMF present (qemu found 2026-11-20; OVMF to check), ~30 GB free

## Prototypes first (unverified items from the research)

### T9.1 Prototype: media repo path and comps group
- [x] Minimal remaster with `mkksiso -a repo/` and a kickstart using `repo --name=tlania-media --baseurl=file:///run/install/source/tlania`; from the installer shell (Ctrl+Alt+F2) check where the ISO is mounted (`/run/install/source` vs `/run/install/repo`)
- [x] `%packages @^minimal-environment @tlania` resolves from the media repo with the network cable unplugged
- [x] Verify: working path recorded here; the other removed from the kickstart
Evidence: tlania-distro 638f4f8 `docs/installer/prototypes.md`, scripts `iso/prototypes/`: boot ISO sha256 = CHECKSUM (clearsigned, good signature key EE6DB7B98F5BF5EDD9DA0DE5DEE5C11CC2A1E572 — pin it in T9.4); media mounted at **/run/install/repo** (`url --url=file:///run/install/repo/tlania`; /run/install/source does not exist); `@^minimal-environment @tlania` resolves offline (-nic none), 989 RPMs, ~16 min; media repo needs Anaconda's bootloader packages (grub2-tools-extra…); ISO 2.02 GB (< 2 GiB U6 threshold).

### T9.2 Prototype: installer branding
Specs: D2
- [x] Try `.buildstamp` `Product=Tlania` via updates image (`mkksiso -u`) and `/etc/anaconda/profile.d/tlania.conf` with `inst.profile=tlania`
- [x] Record what the installer header shows in text and graphical mode, and whether AlmaLinux logos appear in graphical mode
- [x] Decision recorded: keep the working method; if none works, text mode default and boot-menu branding only
- [x] Draft the question to AlmaLinux (U2) with the screenshots
Evidence: updates image with .buildstamp Product=Tlania (Version must be 10.3, not 1.0: installer dnf uses it as releasever) + profile tlania.conf: headers say "TLANIA 1.0", UEFI entry "Tlania", VG `tlania`; AlmaLinux sidebar logo remains unless pixmaps are replaced in the same updates image (no rebuild, Secure Boot untouched); text mode shows no logos. Screenshots `/home/desarrollo/tlania-lab/iso-proto/shots/`. Decision D2 (parent): default text mode + updates image with replaced artwork (option 3), pending AlmaLinux's answer to U2 (draft `docs/installer/almalinux-question.md`; fallback option 1).

### T9.3 Prototype: PHP 8.4 offline (rewritten 2026-11-21 for D9 revised)
AlmaLinux 10.3 AppStream ships PHP 8.4 as non-modular `php8.4-*` packages that Provide `php-*`, while plain `php`/`php-cli` are 8.3.36: a generic `Requires: php-cli` can resolve to 8.3.
- [x] Media repo + kickstart `%packages` naming the `php8.4-*` packages; confirm the installed PHP offline is 8.4 (no 8.3, no Remi)
- [x] Installed system: a later online `dnf upgrade` keeps 8.4 (does not switch to the 8.3 `php` packages); if it does, pin with an `excludepkgs`/`exclude` in tlania-release or a dnf versionlock-free method, decided here
- [x] Verify: offline install has PHP 8.4; first online `dnf upgrade` keeps 8.4 and updates it
Evidence: offline install → PHP 8.4.27 (16 php8.4-* + php-pear), no 8.3, no Remi, with or without php8.4 named in %packages (keep naming them); `dnf upgrade` keeps 8.4; by-name `dnf install php-bcmath` picks 8.3 and conflicts → pin `excludepkgs=php*-8.3.*` (dnf.conf main) written by the kickstart %post only (not tlania-release, which also reaches the Remi 8.5 VM); tested in QEMU.

## Tasks

### T9.4 ISO build script
Risk: item 5 · `tlania-distro/iso/build-iso.sh` (runs as root in `almalinux:10` privileged container)
- [x] Input: AlmaLinux 10.3 x86_64 boot ISO (or minimal; chosen by size), checksum verified against the signed AlmaLinux CHECKSUM
- [x] Dependency closure: fresh `--installroot`, `dnf download --resolve --alldeps` of `@^minimal-environment`, `@tlania`, kernel, bootloader pieces Anaconda needs (`grub2-efi-x64`, `shim-x64`, `efibootmgr`…), plus hardware/firmware packages of the minimal ISO
- [x] Verify every RPM signature in the closure against its vendor key before adding (AlmaLinux, EPEL, Remi, Tlania)
- [x] `createrepo_c -g comps` (AlmaLinux comps merged with the `tlania` group)
- [x] `mkksiso --ks tlania.ks -a repo/ -V TLANIA-0-1-ALPHA-X86_64 -c "inst.text" -R "AlmaLinux 10.3" "Tlania 0.1.0 alpha"` (menu titles; exact strings read from the source `grub.cfg`), `implantisomd5`
- [x] Outputs: ISO, `SHA256SUMS`, `SHA256SUMS.asc`, package list with origins, `SOURCES.md` (T8.6), LICENSE/NOTICE at the ISO root
- [x] Verify: size recorded (U6 if > 2 GiB); boots BIOS and UEFI in QEMU; media check passes; Secure Boot on (OVMF with MS keys) boots — shim/grub/kernel untouched
Evidence (2026-11-21, writer): `iso/build-iso.sh` (+ fetch-rpms.sh, fetch-ovmf.sh, lists/ — component-names.conf is the only file with pre-rename names), ISO `tlania-0.1.0-alpha.1-x86_64.iso`, volume TLANIA-0-1-ALPHA-X86_64 (D20), boot ISO checked against the signed CHECKSUM with the pinned AlmaLinux key; closure 1024 RPMs all signature-verified (AlmaLinux 938, EPEL 60, Tlania 27 signed with the subkey in a shredded throwaway GNUPGHOME), no PHP 8.3, no Remi, mariadb11.8 pinned; 2025193472 bytes (1.89 GiB < 2 GiB, U6 not needed); checkisomd5 PASS; SHA256SUMS.asc verified with the public key; boots BIOS, UEFI and UEFI Secure Boot (OVMF with MS keys, guest reports SecureBoot enabled). 3 UEFI attempts under heavy host load hit 'DVD-ROM Not Found' (retry added; cause open).

### T9.5 Kickstart
Risk: item 5 · `tlania-distro/iso/tlania.ks` (EL10: no `%anaconda`, no `pwpolicy`, no VNC)
- [x] Interactive: disk, network + hostname, root password, timezone; defaults: language Spanish (es_MX) with English available, keyboard latam/us choice
- [x] `selinux --enforcing`, `firewall --enabled`, `%packages @^minimal-environment @tlania`, services enabled = baseline set (renamed)
- [x] `%post`: only what `install-steps-map.md` assigns to kickstart (Remi stream file, remove media repo definition, firstboot marker); log to `/root/tlania-install.log`; no secrets
- [x] Second boot entry "Install Tlania 0.1.0 alpha (graphical)" only if T9.2 allows; "Rescue" kept
- [x] `ksvalidator` (pykickstart for EL10) clean
- [x] Verify: one attended install by hand, start to web login, timed
Evidence: `iso/tlania.ks` ksvalidator -v RHEL10 clean; menu 'Install Tlania 0.1.0 alpha' / '(graphical)' / Rescue; unattended answers from a disk labelled TLANIAKS (documented as a product feature). Attended install by console, UEFI offline: web login after 32.6 min.

### T9.6 Post-install first boot experience
- [x] Console: `issue` shows "Tlania 0.1.0 alpha" and the web URL; firstboot asks MariaDB and admin passwords (T2.6), then starts services
- [x] Web: HTTPS with a generated self-signed certificate (unique per install, not baked in the ISO); login page Tlania
- [x] No default passwords anywhere (asserted: admin login impossible before firstboot)
- [x] Verify: checklist run on the T9.5 install
Evidence: before first boot empty/common default admin passwords refused; per-install self-signed HTTPS certs (4 installs, all different); console issue/motd from tlania-release (that ISO had the 1.0 package; 0.1.0 alpha since e17104e). Findings F2 (PHP warning, missing roundcubedb_webmail.sh at first boot) and F3 (keys typed between dialogs echoed on tty1) → firstboot follow-ups.

### T9.7 Netinstall script
`tlania-distro/netinstall/tlania-netinstall.sh`
- [x] Preconditions: AlmaLinux 10.x x86_64, root, clean system warning, SELinux state kept
- [x] Imports the Tlania key only if the fingerprint equals the pinned one; installs `tlania-release`; enables EPEL and CRB (no Remi: D9 revised — installs the AppStream `php8.4-*` packages and writes the `excludepkgs=php*-8.3.*` pin); `dnf install @tlania`; triggers firstboot
- [x] Idempotent re-run; `--yes` for automation; ShellCheck clean
- [x] Verify: run on a clean AlmaLinux 10.3 QEMU VM → same result as the ISO (package list diff explained)
Evidence: `netinstall/tlania-netinstall.sh` (+ tests/test-netinstall.sh): clean AlmaLinux 10.3 minimal → 796 s, PHP 8.4.27, MariaDB 11.8; second run 10 s idempotent; guest checks 42/0 after reboot; package diff vs ISO = boot/storage/hardware only (`docs/baseline/iso-vs-vm.md`); ShellCheck rc 0.

### T9.8 Automated install test
`tlania-distro/iso/test-install.sh` (QEMU/KVM; also a CI job on a runner with KVM)
- [x] Boot the ISO with an extra unattended kickstart fragment (disk, root password for the test, network) and a firstboot answers file injected on a second virtual disk
- [x] BIOS and UEFI variants; network disconnected during install
- [ ] After reboot: SSH in, run checks — services active, runtime gate, web login, pages test, func A/B, services tests, SELinux 0 denials (no PSTN, no physical phone)
- [x] Compare installed package list and enabled units with the VM baseline (names mapped); differences explained in `baseline/iso-vs-vm.md`
- [ ] Verify: green locally twice in a row
Evidence: `iso/test-install.sh`: default stages on g1-bios and g1-uefi-sb: guest checks 42/0, pages 84/0, func A 360/1, func B 459/0, battery cascade — all from **F1**: on a fresh install the pbx SSO file admin/issabel_issabelpbx_auth.php is never installed (its %post runs before install_amp, deferred to first boot, creates /var/www/html/admin) → /admin/config.php asks its own login. With F1 bypassed: A 361/0, B 459/0, battery green except stage 03 (7902 endpoint not online, open) and one stage-11 check needing the lab trunk trunk2; 0 new AVC in stage 10 (3 AVC comm=php from the first session). Fix F1 in tlania-pbx + firstboot (after T6B/W7), then two green runs. Battery taken from git refs, not the working tree (rename branch moved mid-day).

F1 fix (2026-11-21, parent-delegated writer): tlaniaPBX 3bdac7da (2.12.0-26: root runner `/usr/libexec/tlaniapbx/post-install-amp` for `/usr/share/tlania/post-install-amp.d/*`, called by %posttrans after install_amp), tlania-pbx 572a0e5 (5.0.0-19: `installer.php --sso-only` + hook `50-pbx-sso`), tlania-firstboot bf4c6af/eac6b2c (5.0.0-9: runner after the deferred install_amp; F2 unlink only if the spool script still exists; F3 `stty -echo` restored by the EXIT trap). RED→GREEN in each repo; suites pbx 11/0, tlaniaPBX 78/0, firstboot 6/0; gates 0; integration in a clean systemd container (one dnf transaction, first boot with answers file): SSO file present, web login PASS, 'pbxadmin: no separate login' PASS. Pushed on `tlania`. Not yet proven: netinstall path (stub tests only), F2 end to end. New finding: tlania-firstboot lacks `Requires: openssl` (generate_self_signed.sh) → empty localhost.key on minimal installs (follow-up). Next: rebuild the ISO from the `tlania` branches and rerun T9.8 twice green.


### T9.9 ISO in the release workflow
- [ ] Job after the repo publish: build ISO, run T9.8, sign checksums, upload as release asset (or U6 host)
- [ ] Verify: workflow run produces the same package list as the local build
Evidence:

## Exit gate
- [ ] ISO installs offline to a working Tlania with zero manual commands (attended once + automated twice)
- [ ] ISO result equals the VM baseline functionally
- [ ] Branding decision recorded with screenshots

## Rollback
ISO is a build artifact: fix and rebuild. Nothing installed on the VM in this phase.
