# Phase 9 — Installer: ISO, kickstart, netinstall, automated install test
Index: [../tlania-distro.md](../tlania-distro.md) · Specs: S1, S7, D1, D2 · Route: inline · Depends on: Phase 8 (signed repo), Phase 2 (zero manual steps)

Objective: boot the ISO, answer disk / network / root password, reboot, answer firstboot, log in to the Tlania web GUI. No Internet needed.

## Entry criteria
- [ ] Phase 8 exit gate
- [ ] Dev machine: `qemu-system-x86_64` + KVM + OVMF present (qemu found 2026-11-20; OVMF to check), ~30 GB free

## Prototypes first (unverified items from the research)

### T9.1 Prototype: media repo path and comps group
- [ ] Minimal remaster with `mkksiso -a repo/` and a kickstart using `repo --name=tlania-media --baseurl=file:///run/install/source/tlania`; from the installer shell (Ctrl+Alt+F2) check where the ISO is mounted (`/run/install/source` vs `/run/install/repo`)
- [ ] `%packages @^minimal-environment @tlania` resolves from the media repo with the network cable unplugged
- [ ] Verify: working path recorded here; the other removed from the kickstart
Evidence:

### T9.2 Prototype: installer branding
Specs: D2
- [ ] Try `.buildstamp` `Product=Tlania` via updates image (`mkksiso -u`) and `/etc/anaconda/profile.d/tlania.conf` with `inst.profile=tlania`
- [ ] Record what the installer header shows in text and graphical mode, and whether AlmaLinux logos appear in graphical mode
- [ ] Decision recorded: keep the working method; if none works, text mode default and boot-menu branding only
- [ ] Draft the question to AlmaLinux (U2) with the screenshots
Evidence:

### T9.3 Prototype: Remi PHP stream offline
- [ ] Media repo built with Remi's module metadata (`modules.yaml` via `modifyrepo_c`) or plain packages; confirm which PHP gets installed offline (must be 8.5, not AppStream 8.3)
- [ ] Installed system: `/etc/dnf/modules.d/php.module` enables `remi-8.5` so later online updates follow the stream (written by kickstart `%post` if `dnf module enable` cannot run offline)
- [ ] Verify: offline install has PHP 8.5; first online `dnf upgrade` keeps 8.5 and updates it
Evidence:

## Tasks

### T9.4 ISO build script
Risk: item 5 · `tlania-distro/iso/build-iso.sh` (runs as root in `almalinux:10` privileged container)
- [ ] Input: AlmaLinux 10.3 x86_64 boot ISO (or minimal; chosen by size), checksum verified against the signed AlmaLinux CHECKSUM
- [ ] Dependency closure: fresh `--installroot`, `dnf download --resolve --alldeps` of `@^minimal-environment`, `@tlania`, kernel, bootloader pieces Anaconda needs (`grub2-efi-x64`, `shim-x64`, `efibootmgr`…), plus hardware/firmware packages of the minimal ISO
- [ ] Verify every RPM signature in the closure against its vendor key before adding (AlmaLinux, EPEL, Remi, Tlania)
- [ ] `createrepo_c -g comps` (AlmaLinux comps merged with the `tlania` group)
- [ ] `mkksiso --ks tlania.ks -a repo/ -V TLANIA-1-0-X86_64 -c "inst.text" -R "AlmaLinux 10.3" "Tlania 1.0"` (menu titles; exact strings read from the source `grub.cfg`), `implantisomd5`
- [ ] Outputs: ISO, `SHA256SUMS`, `SHA256SUMS.asc`, package list with origins, `SOURCES.md` (T8.6), LICENSE/NOTICE at the ISO root
- [ ] Verify: size recorded (U6 if > 2 GiB); boots BIOS and UEFI in QEMU; media check passes; Secure Boot on (OVMF with MS keys) boots — shim/grub/kernel untouched
Evidence:

### T9.5 Kickstart
Risk: item 5 · `tlania-distro/iso/tlania.ks` (EL10: no `%anaconda`, no `pwpolicy`, no VNC)
- [ ] Interactive: disk, network + hostname, root password, timezone; defaults: language Spanish (es_MX) with English available, keyboard latam/us choice
- [ ] `selinux --enforcing`, `firewall --enabled`, `%packages @^minimal-environment @tlania`, services enabled = baseline set (renamed)
- [ ] `%post`: only what `install-steps-map.md` assigns to kickstart (Remi stream file, remove media repo definition, firstboot marker); log to `/root/tlania-install.log`; no secrets
- [ ] Second boot entry "Install Tlania 1.0 (graphical)" only if T9.2 allows; "Rescue" kept
- [ ] `ksvalidator` (pykickstart for EL10) clean
- [ ] Verify: one attended install by hand, start to web login, timed
Evidence:

### T9.6 Post-install first boot experience
- [ ] Console: `issue` shows "Tlania 1.0" and the web URL; firstboot asks MariaDB and admin passwords (T2.6), then starts services
- [ ] Web: HTTPS with a generated self-signed certificate (unique per install, not baked in the ISO); login page Tlania
- [ ] No default passwords anywhere (asserted: admin login impossible before firstboot)
- [ ] Verify: checklist run on the T9.5 install
Evidence:

### T9.7 Netinstall script
`tlania-distro/netinstall/tlania-netinstall.sh`
- [ ] Preconditions: AlmaLinux 10.x x86_64, root, clean system warning, SELinux state kept
- [ ] Imports the Tlania key only if the fingerprint equals the pinned one; installs `tlania-release`; enables EPEL, CRB, Remi stream; `dnf install @tlania`; triggers firstboot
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
