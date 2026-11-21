# Phase 9 — Installer: ISO, kickstart, netinstall, automated install test
Index: [../tlania-distro.md](../tlania-distro.md) · Specs: S1, S7, D1, D2 · Route: inline · Depends on: Phase 8 (signed repo), Phase 2 (zero manual steps)

Objective: boot the ISO, answer disk / network / root password, reboot, answer firstboot, log in to the Tlania web GUI. No Internet needed.

## Entry criteria
- [ ] Phase 8 exit gate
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
- [ ] Input: AlmaLinux 10.3 x86_64 boot ISO (or minimal; chosen by size), checksum verified against the signed AlmaLinux CHECKSUM
- [ ] Dependency closure: fresh `--installroot`, `dnf download --resolve --alldeps` of `@^minimal-environment`, `@tlania`, kernel, bootloader pieces Anaconda needs (`grub2-efi-x64`, `shim-x64`, `efibootmgr`…), plus hardware/firmware packages of the minimal ISO
- [ ] Verify every RPM signature in the closure against its vendor key before adding (AlmaLinux, EPEL, Remi, Tlania)
- [ ] `createrepo_c -g comps` (AlmaLinux comps merged with the `tlania` group)
- [ ] `mkksiso --ks tlania.ks -a repo/ -V TLANIA-0-1-ALPHA-X86_64 -c "inst.text" -R "AlmaLinux 10.3" "Tlania 0.1.0 alpha"` (menu titles; exact strings read from the source `grub.cfg`), `implantisomd5`
- [ ] Outputs: ISO, `SHA256SUMS`, `SHA256SUMS.asc`, package list with origins, `SOURCES.md` (T8.6), LICENSE/NOTICE at the ISO root
- [ ] Verify: size recorded (U6 if > 2 GiB); boots BIOS and UEFI in QEMU; media check passes; Secure Boot on (OVMF with MS keys) boots — shim/grub/kernel untouched
Evidence:

### T9.5 Kickstart
Risk: item 5 · `tlania-distro/iso/tlania.ks` (EL10: no `%anaconda`, no `pwpolicy`, no VNC)
- [ ] Interactive: disk, network + hostname, root password, timezone; defaults: language Spanish (es_MX) with English available, keyboard latam/us choice
- [ ] `selinux --enforcing`, `firewall --enabled`, `%packages @^minimal-environment @tlania`, services enabled = baseline set (renamed)
- [ ] `%post`: only what `install-steps-map.md` assigns to kickstart (Remi stream file, remove media repo definition, firstboot marker); log to `/root/tlania-install.log`; no secrets
- [ ] Second boot entry "Install Tlania 0.1.0 alpha (graphical)" only if T9.2 allows; "Rescue" kept
- [ ] `ksvalidator` (pykickstart for EL10) clean
- [ ] Verify: one attended install by hand, start to web login, timed
Evidence:

### T9.6 Post-install first boot experience
- [ ] Console: `issue` shows "Tlania 0.1.0 alpha" and the web URL; firstboot asks MariaDB and admin passwords (T2.6), then starts services
- [ ] Web: HTTPS with a generated self-signed certificate (unique per install, not baked in the ISO); login page Tlania
- [ ] No default passwords anywhere (asserted: admin login impossible before firstboot)
- [ ] Verify: checklist run on the T9.5 install
Evidence:

### T9.7 Netinstall script
`tlania-distro/netinstall/tlania-netinstall.sh`
- [ ] Preconditions: AlmaLinux 10.x x86_64, root, clean system warning, SELinux state kept
- [ ] Imports the Tlania key only if the fingerprint equals the pinned one; installs `tlania-release`; enables EPEL and CRB (no Remi: D9 revised — installs the AppStream `php8.4-*` packages and writes the `excludepkgs=php*-8.3.*` pin); `dnf install @tlania`; triggers firstboot
- [ ] Idempotent re-run; `--yes` for automation; ShellCheck clean
- [ ] Verify: run on a clean AlmaLinux 10.3 QEMU VM → same result as the ISO (package list diff explained)
Evidence:

### T9.8 Automated install test
`tlania-distro/iso/test-install.sh` (QEMU/KVM; also a CI job on a runner with KVM)
- [ ] Boot the ISO with an extra unattended kickstart fragment (disk, root password for the test, network) and a firstboot answers file injected on a second virtual disk
- [ ] BIOS and UEFI variants; network disconnected during install
- [ ] After reboot: SSH in, run checks — services active, runtime gate, web login, pages test, func A/B, services tests, SELinux 0 denials (no PSTN, no physical phone)
- [ ] Compare installed package list and enabled units with the VM baseline (names mapped); differences explained in `baseline/iso-vs-vm.md`
- [ ] Verify: green locally twice in a row
Evidence:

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
