# Phase 17 — Installer: ISO, first boot, netinstall, automated install test
Index: [../tlania-debian13.md](../tlania-debian13.md) · Specs: S7, S12, S14 · Route: inline + per-action workers for ISO builds and QEMU runs · Depends on: Phase 15 seam (T15.5), Phase 16 T16.1-T16.2

Objective: a signed, offline-installable Tlania ISO built from the official Debian 13 netinst (boot chain untouched, Secure Boot kept), a first boot that needs no network, a netinstall script for an existing Debian 13, and an automated test that installs and checks the result on BIOS, UEFI and Secure Boot — and on x86-64-v1/v2 CPUs, the reason for the rebase. Replaces Phase 9 (kickstart ISO); its test harness is reused.

Reused from Phase 9: `iso/test-install.sh` structure and `iso/lib/guest-checks.sh` (ported), the GUI batteries taken from git refs, OVMF fetch, the answers-disk idea (label `TLANIAKS` → `TLANIAANS`), the ShellCheck gate, `docs/installer/` layout.

## File by file: ported, replaced, dropped (state at tag `el10-final`; tlania-distro on `main`, tlania-firstboot on `debian13`)

| File | Fate | What survives / what takes its place |
|---|---|---|
| `iso/build-iso.sh` (279 lines) | replaced, same skeleton | kept: option parser and `--help` from the header, self re-exec in a container with every path mounted at the same place, `step`/`die`, `mktemp` work dir, throwaway `GNUPGHOME` shredded by the EXIT trap (SHA-512 `gpg.conf`), `key_fpr()` pin check, "signature first, checksum taken only from the signed text" (step 1), "every package from an accepted origin or the build dies" (step 4), `packages.tsv`, `SOURCES.md`, menu extraction and assertions (step 7), `SHA256SUMS` + `.asc` verified with the public key only. Replaced: dnf `--installroot` closure → apt chroot (T17.1b); `rpmsign`/`rpmkeys`/`createrepo_c`/comps merge → aptly; `mkksiso`/updates image/`implantisomd5`/loop nodes/`--privileged` → xorriso replay + `md5sum.txt` |
| `iso/Containerfile` (`tlania/isobuild:alma10`) | dropped | `tlania/deb-build:13` of T13.2 (aptly, xorriso, gnupg); missing tools are added there by its owner, not here |
| `iso/fetch-rpms.sh`, `iso/lists/rpm-sources.list` | dropped | Tlania packages come from the signed aptly tree of T16.2 (`--repo`); the component set is the `tlania` metapackage (T16.1) |
| `iso/tlania.ks` | replaced | `iso/preseed.cfg` (T17.2); `%pre` label probe → `preseed/early_command`; `%post` (dnf exclude, CRB) has no Debian equivalent and is dropped; `selinux`/`firewall`/`services` lines dropped (AppArmor as shipped D32; nftables at first boot; Debian starts and enables services from the packages) |
| `iso/installer/updates/` (`.buildstamp`, Anaconda profile), `--brand-artwork` | dropped | d-i runs unmodified (D23/D34); branding is the boot menu titles only |
| `iso/lists/installer-packages.list` | replaced | `iso/lists/installer-extras.list`: what d-i adds on its own beyond `tasksel` + `tlania` (bootloader, storage tools, firmware, guest agents), read from the S-ISO install log |
| `iso/lists/pinned-packages.list` and its copies | dropped | trixie ships one PHP (8.4) and one MariaDB (11.8): nothing to pin by name |
| `iso/lists/component-names.conf` | ported | same keys, values from the `debian13` sources: `/etc/tlania-firstboot.answers`, `TLANIA_MARIADB_PASSWORD`, `TLANIA_ADMIN_PASSWORD`, `/var/lib/tlania-firstboot/{pending,firewall-pending}`, `/installamp`, `inet tlania`, `/etc/tlania.conf`, `/etc/tlania-docker.env`; stays the single place the harness reads names from |
| `iso/tests/lists_test.sh` | ported | pinned-copy checks dropped; keeps "no pre-rename name in the installer scripts"; adds the list checks of T17.1a |
| `iso/fetch-ovmf.sh` | ported | same idea (code and vars from one build, Microsoft keys enrolled), source = Debian `ovmf` package |
| `iso/test-install.sh` (305 lines) | ported | T17.5a |
| `iso/lib/guest-checks.sh` (42 checks) | ported | T17.5b, check by check |
| `iso/lib/docker-over-ssh`, `iso/lib/battery-web.sh` | reused unchanged | no EL assumption in either |
| `iso/prototypes/` | dropped from `main` | recoverable at `el10-final` (`docs/el10-archive.md`) |
| `netinstall/tlania-netinstall.sh`, `netinstall/tests/test-netinstall.sh` | replaced, same skeleton | T17.4 |
| `docs/installer/README.md`, `results.md` | rewritten | T17.6, T17.5d; `prototypes.md` and `almalinux-question.md` dropped from `main` (EL10 record, at `el10-final`) |
| tlania-firstboot `tlania-firstboot`, `tlania-firstboot.service`, `amportal-reload.service`, `change-passwords`, `compat-dbscripts/` | kept | contract unchanged; firewalld handover already reduced by T14.6 |
| tlania-firstboot `tlania-admin-passwords` (1515 lines) | ported in place | T17.3 (lines 566, 590, 628, 1420, 1441 and the MariaDB root functions) |
| tlania-firstboot `generate_self_signed.sh` | rewritten | T17.3 (paths by T14.5; no edit of the system `openssl.cnf`) |
| tlania-firstboot `tlania-firstboot.spec`, `build/{2.5,4.0,5.0}` | spec replaced by `debian/` in T15.4 W2; legacy trees untouched | this phase adds only the dependency test |

## Parallel units (D39), after the entry criteria

| Unit | Tasks | Writer | Verifier |
|---|---|---|---|
| U-A ISO build + preseed | T17.1a-c, T17.2 | one writer (the preseed, the lists and the remaster are one behaviour) | escalated assess (item 5); its independent proof is the T17.5 matrix run by another worker |
| U-B first boot | T17.3 | one writer, repo tlania-firstboot | **independent verifier** (item 2: passwords, answers file, private key) after the repo suite |
| U-C netinstall | T17.4 | one writer | none (its test is the proof) |
| U-D harness | T17.5a-b | one writer | none |

### Allowed edit surfaces
`iso/build-iso.sh`, `iso/preseed.cfg`, `iso/lists/installer-extras.list`, `iso/lists/debconf-product.cfg`, `iso/tests/**` — U-A (also deletes the files marked dropped under `iso/`)
`tlania-firstboot/**` except `debian/**` — U-B (`debian/control` is W2's; U-B reports the Depends it needs)
`netinstall/**` — U-C
`iso/test-install.sh`, `iso/lib/**`, `iso/fetch-ovmf.sh`, `iso/lists/component-names.conf` — U-D

### Invariants every writer is told
- Names of the first-boot contract are read from `iso/lists/component-names.conf` (owner U-D); no writer re-types a marker path, answers key or table name.
- The answers medium has one definition (T17.2): label `TLANIAANS`, files `tlania-answers.cfg`, optional `firstboot.answers`, optional `late.sh`; U-A implements the reader, U-D the writer.
- Secrets only in the run directory (0700/0600) or a throwaway `GNUPGHOME`; never in argv, logs, the ISO or a repository. No lab address in any file.
- No writer runs a build, a container, QEMU or the lab; the parent owns git, `docs/installer/**`, the ISO builds, the lab and VMIDs; one seam check at the end: `iso/tests/*.sh`, ShellCheck on `iso/` and `netinstall/`, the tlania-firstboot suite.

## Entry criteria
- [ ] T15.5 seam install green
- [ ] S-ISO spike recorded (T13.3)
- [ ] `docs/debian/spikes.md` S-ISO answers the six questions this phase builds on: preseed delivery (file on the CD vs appended to both `initrd.gz`), how a volume is found by label inside d-i, the URL form of `apt-setup/local0/repository` that resolves inside `/target`, the bug #1110957 handling, whether d-i denies service starts in `/target`, the volume-label change — any missing answer goes back to T13.3 before U-A starts
- [ ] S-DB, S-NET, S-KEY recorded (MariaDB root method, NetworkManager handover, key to sign the pool)
- [ ] T16.1 packages (`tlania-archive-keyring`, `tlania-release`, `tlania`) and a T16.2 aptly tree of `tlania-13-testing` available over local HTTP

## Tasks

### T17.1 ISO build script
Risk: item 5 · repo tlania-distro · `iso/build-iso.sh --repo URL|DIR --out DIR --keys DIR [--netinst FILE] [--snapshot STAMP] [--stage input|closure|pool|iso]`, runs in `tlania/deb-build:13` unprivileged

#### T17.1a Inputs and lists
- [ ] RED observed first, `iso/tests/build_inputs_test.sh` driving `--stage input` on small fixtures: `SHA512SUMS` with a tampered line, `SHA512SUMS.sign` made by another key, ISO name absent from the sums, wrong sha512 → each exits non-zero before any package download; the good fixture passes
- [ ] Input: official `debian-13.x.y-amd64-netinst.iso` (13.7.0 on 2026-11-21, research §1) with `SHA512SUMS` + `SHA512SUMS.sign`; the Debian CD signing key is pinned by full fingerprint in the script after confirming it against debian.org/CD/verify (source recorded in a comment); the sum is read only after `VALIDSIG` by that fingerprint (pattern of `build-iso.sh` step 1 at `el10-final`)
- [ ] The Tlania public key is taken from `tlania-archive-keyring` and its fingerprint compared with the pinned one (the S-KEY outcome: the existing key or its replacement)
- [ ] `iso/lists/installer-extras.list` written from the S-ISO log; firmware decision recorded in its header (assumption to confirm in S-ISO: the netinst already carries `non-free-firmware`; microcode and guest agents listed here only if the #1110957 handling removes d-i's own hardware detection step)
- [ ] `iso/tests/lists_test.sh` ported: every name in `iso/lists/*.list` exists in trixie (`apt-cache show` in the build image), no pre-rename name in `iso/`, `netinstall/`; the pinned-copy checks removed with the file
- [ ] Verify: `iso/tests/build_inputs_test.sh` and `iso/tests/lists_test.sh` → all PASS, exit 0
Evidence:

#### T17.1b Dependency closure and on-disc pool
- [ ] RED observed first, `iso/tests/closure_test.sh` on a fixture repository: a package from a third origin, a `.deb` whose sha256 differs from the signed index, a Tlania package missing from the closure → the build dies naming the package
- [ ] Clean trixie chroot (`debootstrap` default variant = what d-i's base install leaves; confirm the variant in S-ISO) with sources `trixie` + `trixie-security` at the `--snapshot` timestamp of snapshot.debian.org and the T16.2 tree — assumption: security suite included so the ISO does not ship the superseded PHP build (research §2); `Signed-By` only, `debian-archive-keyring` and the Tlania keyring as the two trust anchors
- [ ] Closure = `apt-get -y --print-uris install` of `tlania`, the `standard` and `ssh-server` task packages and `iso/lists/installer-extras.list`, with `APT::Install-Recommends` as d-i uses it (confirm in S-ISO); each file fetched and its sha256 compared with the value apt printed (taken from the signed indexes)
- [ ] `packages.tsv` (name, version, origin, sha256) with origin ∈ {`debian`, `debian-security`, `tlania`}; anything else dies; every binary of the T16.2 suite is on the disc even when nothing pulls it in (rule of step 4 at `el10-final`); header records netinst file, snapshot timestamp, aptly snapshot name
- [ ] Pool published with aptly under `<ISO>/tlania/`, signed with the Tlania subkey in the throwaway `GNUPGHOME` (SHA-512); Tlania packages and the frozen Debian closure in two distributions with different `Origin` (assumption: `Tlania` and `Tlania installation media`), so the origin pin of `tlania-release` never ranks a frozen Debian package above a Debian security update
- [ ] Verify: in a `debian:13` container with no network and only the public keyring, `apt-get update` on the extracted pool has no warning and `apt-get -s install tlania` resolves; `packages.tsv` row count = files in the pool
Evidence:

#### T17.1c Remaster and outputs
- [ ] RED observed first, `iso/tests/iso_layout_test.sh ISO NETINST` (xorriso extraction, no root): fails on the plain netinst, passes on the product ISO
- [ ] Remaster with `xorriso -indev <netinst> -outdev <out> -boot_image any replay` (or the netinst's own `/.disk/mkisofs` command line, whichever S-ISO recorded); added: `/tlania/` (pool), `/preseed.cfg` (or the initrd append), `LICENSE`, `NOTICE`, `SOURCES.md`, `packages.tsv`; edited: only the menu files (`boot/grub/grub.cfg`, `isolinux/*.cfg` — names confirmed from the extracted netinst) and `md5sum.txt`
- [ ] Menu, BIOS and UEFI: "Install Tlania 0.1.0 alpha" (text, default), "Install Tlania 0.1.0 alpha (graphical)", "Rescue"; every install entry carries the preseed argument; kernel arguments otherwise as in the source entry
- [ ] Volume label `TLANIA-0-1-ALPHA-AMD64`; `/.disk/info` untouched (assumption: apt-cdrom and the embedded GRUB find the disc by it — confirm in S-ISO)
- [ ] `md5sum.txt` regenerated over the final tree; d-i's "check the integrity of the installation media" passes on it
- [ ] `iso_layout_test.sh` asserts: sha256 of every file under `EFI/`, of `boot/grub/efi.img` and of every `vmlinuz` equal to the netinst's (shim, GRUB, kernel byte-identical — the Secure Boot claim is proven by T17.5, not assumed); the three titles in both menus; default = text; label; `md5sum -c md5sum.txt` clean; `InRelease` of both pool distributions verifies with the public key; no file named `*secret*`, `passphrase*` or a private key block anywhere
- [ ] `SOURCES.md` regenerated: counts per origin from `packages.tsv`, Debian sources at snapshot.debian.org for the recorded timestamp, Tlania sources (T16.5), the D23 sentence; no AlmaLinux/EPEL row
- [ ] Output `tlania-0.1.0-alpha.1-amd64.iso` + `SHA256SUMS` + detached `SHA256SUMS.asc`; `--keys` mounted read-only, key material shredded on exit; failure path: a missing or wrong passphrase leaves no ISO and no `SHA256SUMS` in `--out`
- [ ] Verify: ISO size recorded; checksums and signature verify with the public key only
Evidence:

### T17.2 Preseed
Risk: items 5 and 2 (installer delivery; no default password; a labelled disk wipes the machine unattended) · repo tlania-distro · `iso/preseed.cfg`
- [ ] RED observed first, `iso/tests/preseed_test.sh`: required keys present, forbidden keys absent, `debconf-set-selections --checkonly` clean — fails on an empty file
- [ ] Localisation as changeable defaults (value set, question still shown: the `seen false` form, confirm in S-ISO): `debian-installer/locale` es_MX.UTF-8 with en_US.UTF-8 generated, `keyboard-configuration/xkb-keymap` latam, `time/zone` America/Mexico_City, `clock-setup/utc` true
- [ ] Asked on the attended path, therefore absent from the file (asserted by the test): `netcfg/get_hostname`, `passwd/root-password*`, `passwd/user-password*`, `partman-auto/disk`, `partman/confirm`, `partman/confirm_nooverwrite`, `partman-lvm/confirm`, `partman-lvm/confirm_nooverwrite`, `partman/choose_partition`
- [ ] Partitioning defaults: `partman-auto/method` lvm, `partman-auto-lvm/guided_size` max, `partman-auto/choose_recipe` atomic
- [ ] Packages: `tasksel/first` standard, ssh-server; `pkgsel/include` tlania; `pkgsel/upgrade` none; `popularity-contest/participate` false; `apt-setup/use_mirror` false, `apt-setup/local0/repository` = the on-disc pool in the form S-ISO recorded, `apt-setup/local0/key` = the Tlania public key file on the disc; no `passwd/*-password` key with a value anywhere in the file
- [ ] Package debconf answers the product needs (for example the postfix mailer type), if any, live in `iso/lists/debconf-product.cfg`, included by the preseed and applied by the netinstall; `lists_test.sh` checks both use that one file
- [ ] `preseed/late_command` only: `in-target systemctl enable tlania-firstboot.service amportal-reload.service`; the offline APT source per the S-ISO choice for bug #1110957 (pool copied to `/var/lib/tlania/pool` with its own `.sources` file, or the cdrom entry kept); when the answers medium is present, `firstboot.answers` → `/target/etc/tlania-firstboot.answers` root 0600, then `late.sh` if present; log `/target/root/tlania-install.log`, no secret in it
- [ ] Unattended mode: `preseed/early_command` looks for a volume labelled `TLANIAANS` (ISO9660 or FAT) and loads `tlania-answers.cfg` with `debconf-set-selections`; without it nothing changes; documented as a product feature with its risk (any machine booted with that disk installs unattended)
- [ ] Failure paths (preseed_test + one QEMU run): `TLANIAANS` without `tlania-answers.cfg` → attended install; `firstboot.answers` not 0600 on the target → first boot removes it unused and shows the dialogs (existing rule of `read_answers()`)
- [ ] Verify: `debconf-set-selections --checkonly preseed.cfg`; attended and unattended installs in QEMU
Evidence:

### T17.3 First boot on Debian
Risk: item 2 · repo tlania-firstboot
- [ ] RED observed first on `debian13` in a `debian:13` container: `tests/depends_test.sh`, `tests/self_signed_test.sh` (new) and the ported cases below fail before the change
- [ ] Same contract as today (markers, answers file `/etc/tlania-firstboot.answers` 0600, dialogs on tty1 with echo off, refusal of empty/common passwords): MariaDB root (unix socket today on Debian → set per S-DB), admin password, PBX language, SIP driver; deferred `install_amp` + post-install-amp hooks; self-signed certificate per install in `/etc/ssl/tlania/`; nftables table loaded
- [ ] `tlania-admin-passwords`: `apply_mysql_root_password()` / `set_mysql_root_password()` (L504-562) use the statement S-DB recorded and still write `mysqlrootpwd=` to `/etc/tlania.conf` through `atomic_write_file()`; `set_cyrus_password()` L566/L590 use the sasldb path and group from S-MAIL; `cracklib-check` (L628) still refuses a dictionary password; L1420 and L1441 read the module directory and the certificate through the platform layer (T14.5/T14.7), no `/etc/httpd` or `lib64` literal left
- [ ] `generate_self_signed.sh`: no `sed` on the system `openssl.cnf` (D26; today L3-6 edit `/etc/pki/tls/openssl.cnf`); extended key usage passed with `-addext`; idempotence = key and certificate exist; key 0640 root:ssl-cert (T14.5); web server reload through the layer; installed outside `/usr/local` (path agreed with W2)
- [ ] `tests/self_signed_test.sh`: two runs in two scratch roots give different keys; second run in the same root changes nothing; certificate has serverAuth; no file outside the scratch root is modified
- [ ] `policy-rc.d`/presets: services that must wait for first boot do not start half-configured during the d-i install
- [ ] d-i path proven: with service starts denied in `/target` (confirm in S-ISO that d-i does this), `apt-get install tlania` finishes with every package `ii`, `/var/lib/tlania-firstboot/pending` and `/installamp` present, and the first boot completes the deferred work with no network; netinstall path proven: same packages on a running system, services up, same markers
- [ ] Depends on `openssl` (the EL10 finding) and every tool it calls: checked by a test that extracts the commands and maps them to packages in `Depends`
- [ ] `tests/depends_test.sh`: commands extracted from `tlania-firstboot`, `tlania-admin-passwords`, `generate_self_signed.sh` (`openssl`, `dialog`, `cracklib-check`, `saslpasswd2`, `sqlite3`, `nft`, `mariadb`, `php`, `logger`, `stty`, `tlania-change-language`, `tlania-change-sip`, `amportal`) each resolve with `dpkg -S` to a package that is in `Depends` of the built `.deb` or is Essential; a command with no owner fails the test
- [ ] Tests: the existing stub harness ported; integration in the docker base
- [ ] Ported one by one: `tests/firstboot_run_test.sh` (58 checks, `TLANIA_FIRSTBOOT_*` overrides; the no-firewalld path becomes the default case, the firewalld cases stay only if T14.6 kept that code), `tests/firstboot_unit_test.sh` and `tests/no_patreon_dialog_test.sh` (read the built `.deb` instead of the spec), `tests/admin_passwords_test.php` (37 checks), the two gates unchanged; integration in `tlania/base:deb13`: answers file → `/etc/tlania.conf` has `mysqlrootpwd=`, markers gone, web login with the answers password, a second start of the unit is skipped by `ExecCondition`
- [ ] Verify: repo suite in `debian:13` all PASS; integration run in `tlania/base:deb13` PASS; `gentle-ai review assess … --escalate-item 2`
Evidence:

### T17.4 Netinstall
Risk: items 5 and 2 (runs as root on a customer system; pins the trust anchor) · repo tlania-distro
- [ ] RED observed first: `netinstall/tests/preconditions_test.sh` (stubbed `os-release`, `dpkg`, `id`) fails against the EL10 script
- [ ] `netinstall/tlania-netinstall.sh` for a clean Debian 13 amd64: root + release checks, installs the keyring from a pinned checksum, adds `tlania.sources`, `apt-get install tlania`, idempotent second run, log file; no firewalld logic
- [ ] Kept from `el10-final`: `--yes`, `--reboot`, `--repo URL`, `say`/`die`/`confirm`, log `/var/log/tlania-netinstall.log` 0600, the not-clean warning (now `dpkg-query` for apache2, nginx, mariadb-server, asterisk, any `php*-cli`; `/var/lib/mysql` not empty; `/etc/asterisk`; a third-party PHP source in `/etc/apt/sources.list.d`), "already installed → check every step again"
- [ ] Preconditions: `ID=debian`, `VERSION_ID=13`, `dpkg --print-architecture` = amd64, uid 0; each refusal names what was found; exit 1 without touching the system
- [ ] Trust: `tlania-archive-keyring_<version>_all.deb` downloaded, its sha256 compared with the constant in the script, installed with `dpkg -i`; mismatch → nothing installed, exit 1. `--key-url`/`--no-repo-gpgcheck` replaced by `--keyring-url URL --keyring-sha256 SUM` (test repositories are signed too); no `trusted=yes`, nothing in `trusted.gpg.d`
- [ ] Source: `tlania-release` installed from the repository brings `tlania.sources`; with `--repo` a `tlania-netinstall.sources` (deb822, `Signed-By` the keyring) stays and the official entry is disabled; then `DEBIAN_FRONTEND=noninteractive apt-get -y install tlania` after applying `iso/lists/debconf-product.cfg`
- [ ] Dropped with their checks: EPEL, CRB, the PHP exclude, the pinned package array, `systemctl enable` loop, firewall-cmd ports, SELinux messages
- [ ] Second run: exit 0, `dpkg-query -W` output and `/etc/apt` tree identical before and after
- [ ] Test `netinstall/tests/test-netinstall.sh` on the Proxmox LXC/VM snapshot `clean` and in QEMU
- [ ] QEMU base: stock netinst booted with its kernel and initrd and a test-only preseed served by the host (`url=`), kept as `base.qcow2`; repository = the T16.2 tree over host HTTP; run twice, place the answers file, reboot, then `iso/test-install.sh --stages "noinstall checks"`; lab: the parent-assigned LXC and VM rolled back to `clean` afterwards
- [ ] Verify: run 1 OK, run 2 unchanged, guest checks 0 FAIL in QEMU and on both lab targets; ShellCheck rc 0
Evidence:

### T17.5 Automated install test
Risk: none (test code; it gates items 5 and 2 of T17.1-T17.3) · repo tlania-distro

#### T17.5a Harness port — `iso/test-install.sh --iso F --firmware bios|uefi|uefi-sb --cpu host|Nehalem|qemu64`
- [ ] `iso/test-install.sh` ported: QEMU matrix BIOS, UEFI, UEFI Secure Boot (Debian-signed chain, Microsoft keys enrolled) × CPU `host`, `Nehalem` (v2), `qemu64` (v1); guest checks (packages, services, nftables, no AppArmor denials in the journal, no failed units), pages, func A/B, battery from git refs
- [ ] Answers medium: ISO9660 image labelled `TLANIAANS` made with xorriso (no FAT tools) holding `tlania-answers.cfg` (crypted root password, user `usuario` in group `sudo`, `partman-auto/disk` /dev/vda and the confirm keys, host name, power off at the end, the no-network key S-ISO recorded), `firstboot.answers`, `late.sh` (root SSH key of the run, completion marker with the package count on the serial port)
- [ ] Install with `-nic none`; first boot with `-nic user,restrict=on,hostfwd=…` (SSH reachable, guest has no route out) until the markers are gone, then a restart with the unrestricted NIC for the batteries
- [ ] Kept: run directory 0700 with random passwords and a per-run key, `ssh_config` + `ssh`/`scp` shims, `run_suite`/`result`/`summary.txt`, stages `checks pages funca funcb battery noinstall`, one firmware retry when the disk was never written (F8), sources from git refs (`--battery-ref` default `debian13` until T19.1); removed: `sso-workaround` (F1 fixed), `restorecon`, the wheel group
- [ ] `iso/fetch-ovmf.sh` ported: code + vars with the Microsoft keys from the Debian `ovmf` package of one build (file names confirmed from the package), fetched through apt in the build image
- [ ] Inventory: `dpkg-query -W` and enabled units saved per run; every installed name=version is in `packages.tsv` or on the netinst
- [ ] Test-only changes to the guest listed in the summary (the online Tlania source disabled while unpublished, the GUI env file while the batteries run)
- [ ] Verify: `--help` prints the usage; ShellCheck rc 0; one `uefi`/`host` run reaches `summary.txt` with a result line per suite
Evidence:

#### T17.5b Guest checks port — `iso/lib/guest-checks.sh`, from the 42 checks at `el10-final`
- [ ] Kept as they are: no first-boot marker left, answers file removed, component units enabled, no failed units, `nft list table inet tlania` + SSH rule, PHP 8.4, Asterisk 24, MariaDB 11.8, HTTPS certificate fingerprint, login page 200 and says Tlania, admin login with the answers password, wrong password refused
- [ ] Renamed services: `apache2`, `php8.4-fpm`, `ssh`, `chrony`, `cron`, plus `asterisk mariadb postfix prosody cyrus-imapd fail2ban NetworkManager`; `rsyslog` only if S-F2B keeps it; `auditd` dropped
- [ ] Replaced: SELinux enforcing → AppArmor enabled; AVC count → 0 `apparmor="DENIED"` lines in `journalctl -k -b`; "every RPM signed" → the inventory rule of T17.5a; firewalld inactive → package firewalld not installed; no PHP 8.3 / no Remi / dnf exclude → dropped
- [ ] Added: `/etc/os-release` still `ID=debian` and `/etc/tlania-release` present (D23); `dpkg --audit` empty and no package outside state `ii`; no `/usr/sbin/policy-rc.d` left; `apt-get check` clean; php-fpm pool `tlania` runs as `asterisk` (D28); certificate under `/etc/ssl/tlania/`, key not world-readable; no `invalid opcode` trap in `journalctl -k`
- [ ] CPU row proven from inside the guest: glibc's `ld.so --help` lists x86-64-v2 as supported on `Nehalem` and not v3, and no level above the baseline on `qemu64`; on `uefi-sb` the `SecureBoot` EFI variable reads enabled (FAIL, not INFO, when the row asked for it)
- [ ] Verify: ends with `RESUMEN: PASS=n FAIL=0` on a seam-install container and on one ISO guest; n recorded
Evidence:

#### T17.5c Matrix runs (per-action workers; at most two QEMU guests at a time, F8 appeared under host load)
| Row | Firmware | CPU | Stages |
|---|---|---|---|
| 1-3 | bios | host, Nehalem, qemu64 | checks pages funca funcb battery |
| 4-6 | uefi | host, Nehalem, qemu64 | checks pages funca funcb battery |
| 7-9 | uefi-sb | host, Nehalem, qemu64 | checks pages funca funcb battery |
| 10 | lab VM, firmware uefi | lab host CPU (real x86-64-v2) | checks pages funca funcb |
- [ ] Rows 1-9 run, one `summary.txt` each under the lab directory `iso/test-runs/<stamp>-<firmware>-<cpu>/`
- [ ] The same install driven on the Proxmox lab (VM 200-249 through the API recipes, ISO uploaded to `storage_isos`): real x86-64-v2 hardware
- [ ] Lab row details: ISO and the `TLANIAANS` image uploaded to `storage_isos`, VMID assigned by the parent, CPU type `host`, one agent on the lab at a time, VM destroyed and the cleanup reported
- [ ] Twice green in a row on each row of the matrix (carries the T9.8 rule)
- [ ] Attended install once by console on one UEFI row: defaults shown are es_MX / latam / America/Mexico_City, the disk and LVM confirmations are asked, root password asked, time to web login recorded
- [ ] Verify: 20 summaries end `result GREEN`; a red row is fixed in its owning task and both of its runs repeated
Evidence:

#### T17.5d Results
- [ ] `docs/installer/results.md` rewritten with the observed numbers; package diff ISO install vs netinstall explained
- [ ] Contents: build table (inputs, snapshot, size, sha256), the matrix with install / first boot seconds and suite counts per run, findings numbered from F1 again, the ISO-vs-netinstall package diff from the two inventories with a reason per group
- [ ] Verify: every number in the file has its run directory or command next to it
Evidence:

### T17.6 Documentation of the installer for developers
Risk: none · repo tlania-distro
- [ ] `docs/installer/README.md`: build inputs, how the closure is frozen, how to rebuild for a Debian point release (the closure drifts: one ISO per point release), how to test
- [ ] File table matching the tree after this phase; the exact `build-iso.sh`, `test-install.sh` and `test-netinstall.sh` command lines; the answers medium format and its risk; the boot menu table; the point-release procedure as numbered steps (new netinst + sums, new `--snapshot`, rebuild, `packages.tsv` diff reviewed, matrix twice green)
- [ ] `docker/README.md` and the workspace `CLAUDE.md` installer lines no longer mention kickstart, mkksiso or `tlania/isobuild:alma10`
- [ ] Verify: `grep -rnE 'kickstart|mkksiso|isobuild|TLANIAKS|x86_64\.iso' docs/installer iso netinstall` → no hit; every path in the README exists
Evidence:

## Exit gate
- [ ] ISO installs offline on BIOS/UEFI/Secure Boot and on a v1 and a v2 CPU, twice green
- [ ] Netinstall idempotent
- [ ] Results documented with evidence paths

## Rollback
Nothing published before T20.7.

## Notes for the parent
Resolved by the parent on 2026-11-21 as decisions D40-D47 in the index (they win where a note and the outline disagree); notes not covered there stay open for the task they name.
- `tlaniaPBX/tests/real-server/vm.sh:34` (branch `debian13`) still installs the SIPp build tools with `dnf`; the `battery` stage of T17.5 cannot pass until a Phase 14/15 unit ports it. No task owns it today.
- Risk lines added where the outline had none: T17.2 (5, 2) and T17.4 (5, 2); the index escalation list names only T17.1 and T17.3, and its verifier list does not name T17.3, which this file gives a verifier (item 2).
- T17.1b: if the on-disc pool stays an APT source after the install, a frozen Debian closure published with `Origin: Tlania` would be ranked by the T16.1 origin pin above Debian security updates; the file assumes a second Origin — the pin of T16.1 must match only the first.
- S-ISO as written in T13.3 does not list the six questions of the entry criteria; two change the design (preseed inside the initrd; whether the attended path can keep language and keyboard as changeable defaults).
- T14.5 moves the certificate paths but does not mention the `sed` on the system `openssl.cnf` in `generate_self_signed.sh`; T17.3 covers it, and the script path leaves `/usr/local/sbin` together with W2 of T15.4.
- `tlania/deb-build:13` (T13.2) must contain `debootstrap`, `aptly`, `xorriso`, `gnupg` and `shellcheck` for this phase; the T13.2 list names only part of them.
