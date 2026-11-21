# Phase 17 — Installer: ISO, first boot, netinstall, automated install test
Index: [../tlania-debian13.md](../tlania-debian13.md) · Specs: S7, S12, S14 · Route: inline + per-action workers for ISO builds and QEMU runs · Depends on: Phase 15 seam (T15.5), Phase 16 T16.1-T16.2

Objective: a signed, offline-installable Tlania ISO built from the official Debian 13 netinst (boot chain untouched, Secure Boot kept), a first boot that needs no network, a netinstall script for an existing Debian 13, and an automated test that installs and checks the result on BIOS, UEFI and Secure Boot — and on x86-64-v1/v2 CPUs, the reason for the rebase. Replaces Phase 9 (kickstart ISO); its test harness is reused.

Reused from Phase 9: `iso/test-install.sh` structure and `iso/lib/guest-checks.sh` (ported), the GUI batteries taken from git refs, OVMF fetch, the answers-disk idea (label `TLANIAKS` → `TLANIAANS`), the ShellCheck gate, `docs/installer/` layout.

## Entry criteria
- [ ] T15.5 seam install green
- [ ] S-ISO spike recorded (T13.3)

## Tasks

### T17.1 ISO build script
Risk: item 5
- [ ] `iso/build-iso.sh` (runs in `tlania/deb-build:13`): downloads the official `debian-13.x.y-amd64-netinst.iso`, verifies `SHA512SUMS` + `SHA512SUMS.sign` with the pinned Debian CD signing key; never modifies shim, GRUB or kernel binaries
- [ ] Dependency closure resolved in a clean trixie chroot from the `tlania` metapackage + `iso/lists/*.list` (installer extras, firmware decision recorded) with `apt-get --print-uris`; every `.deb` verified by apt (Debian archive signature) and recorded in `packages.tsv` (name, version, origin, sha256)
- [ ] On-disc pool as a second signed repository (aptly, Tlania key) holding the Tlania packages and the frozen Debian closure; preseed `apt-setup/local0/repository` with its key; `apt-setup/use_mirror=false` for the offline path
- [ ] Remaster with xorriso replaying the original boot setup; menu entries "Install Tlania 0.1.0 alpha" (text), "(graphical)", "Rescue"; volume label `TLANIA-0-1-ALPHA-AMD64`; `md5sum.txt` regenerated; output `tlania-0.1.0-alpha.1-amd64.iso` + `SHA256SUMS` + detached `SHA256SUMS.asc`
- [ ] Verify: ISO size recorded; checksums and signature verify with the public key only
Evidence:

### T17.2 Preseed
- [ ] `iso/preseed.cfg`: locale es_MX, keyboard latam, time zone asked or from the answers disk, guided partitioning (LVM, whole disk) with the confirm prompts kept for the attended path, root password asked by the installer or taken from the answers disk (same rule as today: no default password anywhere; the GUI and MariaDB passwords are set at first boot and weak ones are refused), `tasksel` standard + ssh server, package list = `tlania`
- [ ] `preseed/late_command` only: enable the first-boot unit, write the offline APT source for the pool copy in `/var/lib/tlania/pool` or keep the cdrom entry per bug #1110957 handling chosen in S-ISO
- [ ] Unattended mode: `preseed/early_command` reads an answers file from a volume labelled `TLANIAANS`; documented as a product feature with its risk (any machine booted with that disk installs unattended)
- [ ] Verify: `debconf-set-selections --checkonly preseed.cfg`; attended and unattended installs in QEMU
Evidence:

### T17.3 First boot on Debian
Risk: item 2 · repo tlania-firstboot
- [ ] Same contract as today (markers, answers file `/etc/tlania-firstboot.answers` 0600, dialogs on tty1 with echo off, refusal of empty/common passwords): MariaDB root (unix socket today on Debian → set per S-DB), admin password, PBX language, SIP driver; deferred `install_amp` + post-install-amp hooks; self-signed certificate per install in `/etc/ssl/tlania/`; nftables table loaded
- [ ] `policy-rc.d`/presets: services that must wait for first boot do not start half-configured during the d-i install
- [ ] Depends on `openssl` (the EL10 finding) and every tool it calls: checked by a test that extracts the commands and maps them to packages in `Depends`
- [ ] Tests: the existing stub harness ported; integration in the docker base
Evidence:

### T17.4 Netinstall
- [ ] `netinstall/tlania-netinstall.sh` for a clean Debian 13 amd64: root + release checks, installs the keyring from a pinned checksum, adds `tlania.sources`, `apt-get install tlania`, idempotent second run, log file; no firewalld logic
- [ ] Test `netinstall/tests/test-netinstall.sh` on the Proxmox LXC/VM snapshot `clean` and in QEMU
Evidence:

### T17.5 Automated install test
- [ ] `iso/test-install.sh` ported: QEMU matrix BIOS, UEFI, UEFI Secure Boot (Debian-signed chain, Microsoft keys enrolled) × CPU `host`, `Nehalem` (v2), `qemu64` (v1); guest checks (packages, services, nftables, no AppArmor denials in the journal, no failed units), pages, func A/B, battery from git refs
- [ ] The same install driven on the Proxmox lab (VM 200-249 through the API recipes, ISO uploaded to `storage_isos`): real x86-64-v2 hardware
- [ ] Twice green in a row on each row of the matrix (carries the T9.8 rule)
- [ ] `docs/installer/results.md` rewritten with the observed numbers; package diff ISO install vs netinstall explained
Evidence:

### T17.6 Documentation of the installer for developers
- [ ] `docs/installer/README.md`: build inputs, how the closure is frozen, how to rebuild for a Debian point release (the closure drifts: one ISO per point release), how to test
Evidence:

## Exit gate
- [ ] ISO installs offline on BIOS/UEFI/Secure Boot and on a v1 and a v2 CPU, twice green
- [ ] Netinstall idempotent
- [ ] Results documented with evidence paths

## Rollback
Nothing published before T20.7.
