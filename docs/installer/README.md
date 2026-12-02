# Tlania installer: ISO, preseed, netinstall, install test

Developer guide to the Debian 13 installer of Tlania 0.1.0 alpha. Plan:
`odd/tasks/tlania-debian13/phase-17-installer.md` (T17.1-T17.6). Results of the runs:
[results.md](results.md). The ISO internals (layout, stages, preseed) are also described in
Spanish in [../../iso/README.md](../../iso/README.md).

Large files never go into a repository: the netinst, the ISO, the work cache, VM disks, run
directories and logs live outside every worktree.

## Overview

- **ISO** (`iso/build-iso.sh`): the official `debian-13.x.y-amd64-netinst.iso` replayed with
  `xorriso -boot_image any replay`. Shim, GRUB, the kernel, `efi.img` and the netinst's initrds
  stay byte-identical, so Secure Boot keeps working. Added: `/tlania/` (two signed pools as tar
  files, the Tlania keyring, an extra preseed initrd, preseed stage 2), `LICENSE`, `NOTICE`,
  `SOURCES.md`, `packages.tsv`, `netinst-packages.tsv`. Replaced: `boot/grub/grub.cfg`, `isolinux/isolinux.cfg`,
  `md5sum.txt`. Volume label `TLANIA-0-1-ALPHA-AMD64`. The install needs no network.
- **Install** (`iso/preseed/`, `iso/late/`): debian-installer runs unmodified. The default path is
  attended (es_MX / latam / America/Mexico_City preselected; host name, passwords, disk and every
  partitioning confirmation asked). An answers medium (`TLANIAANS`) makes it unattended.
- **Netinstall** (`netinstall/tlania-netinstall.sh`): turns a clean, running Debian 13 amd64
  into Tlania over the network with the same package set (`apt-get install tlania`).
- **Install test**: `lab/qemu-iso-install.sh` (local QEMU/KVM) and `lab/pve-iso-install.sh`
  (Proxmox lab) install the ISO with an answers medium and run the guest checks and batteries.

## Files

| Path | What |
|---|---|
| `iso/README.md` | the ISO internals (layout, stages, preseed) in Spanish |
| `iso/build-iso.sh` | the ISO build: stages `input`, `closure`, `pool`, `iso`; `--help` prints its usage |
| `iso/lib/iso-build.sh` | functions shared by the build and its tests (pinned fingerprints, netinst verification, closure checks, `packages.tsv` rows, `md5sum.txt`, product version, `netinst-packages.tsv`, the base-system upgrade check) |
| `iso/lib/tlania-archive-keyring.pgp` | public keyring of `tlania-archive-keyring` (pinned release key `A6D2…9E1A`); the reference the `--lab-key` checks compare against (keygrips) |
| `iso/lib/inventory-check.sh` | the inventory rule of an installed system (FX-91, FX-90): every installed name=version in `packages.tsv` or `netinst-packages.tsv`, and at a pool version when the pools carry the package; bash + awk, run on the lab host by `lab/qemu-iso-install.sh` |
| `iso/packages/installer-extras.list` | packages d-i adds by itself beyond the base system, tasksel and `tlania` (kernel, boot loader chain, LVM, locales, guest agents, microcode); resolved into the closure |
| `iso/packages/installer-alternatives.list` | packages that conflict with `installer-extras.list` (e.g. `grub-pc`); each resolved on its own with the base system |
| `iso/packages/dahdi.list` | what the install adds to the product for DAHDI (`tlania-dahdi`): the preseed `pkgsel/include` is `tlania` plus these names, and the build resolves them into the closure so nothing is downloaded at install time |
| `iso/lists/component-names.conf` | first boot contract names (answers file and keys, markers, firewall table, product files); the only place the tests read them from |
| `iso/preseed/preseed.cfg` | the preseed, packed as `/preseed.cfg` into the extra initrd `/tlania/preseed.gz` |
| `iso/preseed/stage2.cfg` | preseed stage 2, loaded from `/cdrom/tlania/stage2.cfg` once the medium is mounted; runs `early.sh cdrom` |
| `iso/preseed/early.sh` | `preseed/early_command`: answers medium lookup, apt-setup generator install, workaround for Debian bug #1110957 |
| `iso/preseed/55tlania-pool` | apt-setup generator: copies the two pools from the medium to `/var/lib/tlania/pool` on the target |
| `iso/preseed/debconf-product.cfg` | package debconf answers; included by the preseed and embedded in the netinstall |
| `iso/preseed/boot/grub.cfg`, `iso/preseed/boot/isolinux.cfg` | UEFI and BIOS boot menus of the ISO |
| `iso/late/late-di.sh` | `preseed/late_command` in the d-i ramdisk: answers medium handover, then `in-target.sh` |
| `iso/late/in-target.sh` | the part of `late_command` that runs inside the installed system; fails the install when a package is still older than the pools (FX-90) |
| `iso/sbom.sh` | SPDX 2.3 JSON SBOM from `packages.tsv` |
| `iso/sources-list.sh` | `SOURCES.md` from `packages.tsv` |
| `iso/fetch-ovmf.sh` | Debian's OVMF for the QEMU tests (with and without Secure Boot, Microsoft keys enrolled) |
| `iso/lib/guest-checks.sh` | checks run as root on an installed guest after the first boot; ends with `RESUMEN: PASS=n FAIL=m` |
| `iso/lib/docker-over-ssh`, `iso/lib/battery-web.sh` | adapters so the GUI batteries and the real-server battery run against a guest |
| `iso/tests/*.sh` | build tests, see [Test](#test) |
| `iso/deb13/` | record of the S-ISO spike (T13.3); not used to build |
| `lab/iso-answers.sh` | run directory and `TLANIAANS` answers medium for one test install |
| `lab/qemu-iso-install.sh` | unattended install in local QEMU/KVM, first boot, checks, optional stages |
| `lab/qemu-iso-stages.sh` | GUI batteries and the real-server battery against an installed guest |
| `lab/guest-online-sources.sh` | test-only APT source changes on the guest before the online stages |
| `lab/qemu-iso-attended.py` | attended install driven at the console (QMP screendump + tesseract) |
| `lab/pve-iso-install.sh` | unattended install on a new Proxmox lab VM (lab row of the matrix) |
| `lab/preseed/trixie-minimal.cfg` | test-only preseed of a plain Debian 13 lab install (whole first disk erased); `netinstall/tests/test-netinstall.sh` serves it over HTTP to the QEMU target with a throwaway root hash and its own `late_command`; `lab/build-preseed-iso.sh` embeds it in a lab netinst |
| `lab/preseed/lab-late.sh` | lab conveniences run `in-target` at the end of that install (host name from the SMBIOS serial, key-only SSH, serial console); nothing Tlania-specific |
| `lab/preseed/grub.cfg` | UEFI boot menu of the lab netinst built by `lab/build-preseed-iso.sh` |
| `lab/build-preseed-iso.sh` | test-only: the official netinst with `lab/preseed/trixie-minimal.cfg`, an SSH key and `lab-late.sh` appended to the initrd (UEFI only; erases the first disk) |
| `tests/install/qemu_harness_test.sh` | the QEMU harness without starting a guest (usage, refusals, screen rules, summary parsing, the inventory check on ISO round 5 fixtures, the guest pool check with an apt-get stub) |
| `tests/install/fixtures/inventory/*` | ISO round 5 `packages.tsv`, `netinst-packages.tsv` and a guest's `dpkg-query -W` output, read by `qemu_harness_test.sh` |
| `tests/install/guest_checks_mode_test.sh` | `iso/lib/guest-checks.sh` refuses an unknown `TLANIA_GUEST_CHECKS` value (rc 2, no `RESUMEN`) |
| `tests/install/guest_checks_container_test.sh` | the container mode of `iso/lib/guest-checks.sh` (T17.5b) with a scratch root and stand-ins |
| `tests/install/battery_web_test.sh` | `iso/lib/battery-web.sh` logs in again after an expired session's empty 302 (FX-107) |
| `tests/install/resilience_battery_log_test.sh` | `lab/resilience.sh` keeps each event's battery log and names the first FAIL lines of a failing battery |
| `tests/install/backup_restore_test.sh`, `tests/install/soak_test.sh` | Phase 19 harnesses (`lab/backup-restore.sh`, `lab/soak.sh`, `lab/resilience.sh`) with stand-ins; they live here, they are not installer files |
| `tests/install/installer_docs_test.sh` | this file's tables against the tree: every path in them exists, every tracked file under `iso/`, `netinstall/` and `tests/install/` has a row |
| `netinstall/tlania-netinstall.sh` | network install on an existing Debian 13 |
| `netinstall/tests/preconditions_test.sh` | the netinstall's refusals and its embedded `debconf-product.cfg` copy, with stubs |
| `netinstall/tests/test-netinstall.sh` | netinstall end to end on a clean Debian 13 (docker, QEMU, SSH or LXC target) |
| `netinstall/tests/lib/qemu-preseed.sh` | builds the test-only preseed of the QEMU target from `lab/preseed/trixie-minimal.cfg` (Debian packages from `--snapshot`) |
| `netinstall/tests/qemu_preseed_test.sh` | that preseed without starting a guest |

A `<file>.license` beside a file of this table (the lists, the preseed files, the boot menus) is
its REUSE sidecar: copyright and SPDX license of a file whose format takes no header. It is not an
installer input and has no row of its own; `tests/install/installer_docs_test.sh` covers it through
the file it stands beside.

The AlmaLinux 10 installer files (its build container, RPM fetcher, answer file, Anaconda
branding, prototypes, package lists and old QEMU test script) were removed from `main` in
Phase 17; they stay at the tag `el10-final` (`docs/el10-archive.md`). `iso/deb13/` is the S-ISO
spike (T13.3), kept as the quick local QEMU check.

## Build inputs

| Input | Option | How it is trusted |
|---|---|---|
| Debian netinst | `--netinst debian-13.x.y-amd64-netinst.iso` with `SHA512SUMS` and `SHA512SUMS.sign` in the same directory | the signature of `SHA512SUMS` is checked first against the pinned Debian CD key `DF9B9C49EAA9298432589D76DA87E80D6294BE9B` (from `--cd-keyring`, or the `debian-keyring` package fetched through apt); the ISO's sha512 is then read only from that signed file |
| Tlania packages | `--repo DIR\|URL`: a directory of `.deb` files (`*-dbgsym_*` skipped), a published aptly tree with `dists/tlania-13-testing`, or its URL | must contain `tlania-archive-keyring`, whose primary key must be `A6D248297AB2E6CEE70A5C5E755FC7779BC99E1A`; a tree is fetched and verified by apt; any package not named `tlania*`/`tlaniapbx*` kills the build |
| Debian archive | `--snapshot YYYYMMDDTHHMMSSZ` (snapshot.debian.org; required for a release build, see [Debian snapshot rule](#debian-snapshot-rule-fx-95)); `--no-snapshot-dev` or a lab build: deb.debian.org now | apt verifies the signed `InRelease` against `debian-archive-keyring` (`Check-Valid-Until: no` on the `trixie-security` snapshot source only); every downloaded file is checked against the sha256 of the signed index |
| Signing key | `--keys DIR` with `tlania-signing-subkey-secret.asc` and `passphrase.txt` | read on the host only, into a throwaway `GNUPGHOME` (SHA-512 preferences) shredded on exit; never mounted into a container, never on a command line; subkey `F612214267D887A14FCB03FA8FB57350DD0CF4F7` |
| Product set | `--install "PKG..."` (default `tlania`) | package names validated; recorded in the `packages.tsv` header |

The product version comes from the `tlania-release` package in `--repo`: `0.1.0~alpha3` gives
`tlania-0.1.0-alpha.3-amd64.iso` and the default `--tag v0.1.0-alpha.3`.

## Build the ISO

```sh
DOCKER="sudo docker" iso/build-iso.sh \
    --repo DIR|URL --out DIR --keys DIR \
    --netinst /path/to/debian-13.x.y-amd64-netinst.iso \
    --snapshot 20261123T160000Z [--snapshot-dev-override] | --no-snapshot-dev \
    [--cd-keyring FILE] [--install "tlania"] \
    [--stage input|closure|pool|iso] [--work DIR] [--tag TAG] [--no-container] \
    [--lab-key KEYRING]
```

The options are those of `iso/build-iso.sh --help` (its synopsis:
`iso/build-iso.sh --repo DIR|URL --out DIR --keys DIR --netinst FILE [options]`).

The steps that need Debian tools run in `tlania/deb-build:13` (no privileges, the caller's uid,
every path mounted at the same place; `IMAGE` overrides the image); signing runs on the host.
`--no-container` runs everything where it is called (tests and CI inside that image).
`--stage input` and `--stage closure` need no `--keys`. `--work` (default `<out>/.work`) is kept
between runs as a download cache.

Outputs in `--out`: `tlania-<version>-amd64.iso`, `SHA256SUMS`, `SHA256SUMS.asc` (detached,
SHA-512, verified with the public key only), `packages.tsv`, `netinst-packages.tsv`, `SOURCES.md`,
`tlania-<version>-amd64.spdx.json`, `tlania-archive-keyring.asc`, `build.log`. A failed run leaves
no ISO and no `SHA256SUMS` in `--out`.

### Debian snapshot rule (FX-95)

A release build (no `--lab-key`) is refused without `--snapshot`, for every `--stage`, before
anything is written: the live mirror changes every day, so an ISO built from it cannot be built
again (rounds 4 and 5 in [results.md](results.md) were). The release passes the stamp pinned in
`iso/lib/iso-build.sh`:

```sh
iso/build-iso.sh ... --snapshot "$(sed -n 's/^TLANIA_DEBIAN_SNAPSHOT=//p' iso/lib/iso-build.sh)"
```

`TLANIA_DEBIAN_SNAPSHOT` is changed by a commit before the rc is tagged, so the rc tag freezes it;
`lab/from-zero.sh` stage 8 reads the same line (`fz_rc_snapshot`) and builds the lab ISO with it.
`--no-snapshot-dev` builds a release-mode ISO from deb.debian.org for development only; it cannot
be combined with `--snapshot`, and no workflow may pass it (`tests/release/snapshot_guard_test.sh`).
A release build also refuses a `--snapshot` other than the pin (the environment cannot change
the pin: `iso/lib/iso-build.sh` assigns it). `--snapshot-dev-override` builds another stamp for
development; it is refused without `--snapshot` or with the pin itself, no workflow may pass it,
and every record then says "differs from the rc pin PIN: development build, not a release
build". A lab build (`--lab-key`) may still omit `--snapshot` or use another stamp.

Picking the stamp:

1. Take a time after the point release of the `--netinst` (and after any security update the ISO
   must carry), in UTC, `YYYYMMDDTHHMMSSZ`. A stamp in the future, or one that is not a real time
   (`20261131T000000Z`), is refused: until that time has passed snapshot.debian.org would still
   serve newer snapshots.
2. Check what it resolves to (snapshot.debian.org serves the newest snapshot at or before the
   stamp):
   `curl -fsS https://snapshot.debian.org/archive/debian/STAMP/dists/trixie/InRelease | grep -E '^(Version|Date):'`
   must show the netinst's point release (`Version: 13.8` for `debian-13.8.0`), and
   `.../archive/debian-security/STAMP/dists/trixie-security/InRelease` the security date wanted.
   A stamp older than the netinst fails the build at the FX-90 upgrade gate.
3. Record both `Date:` lines in the comment above `TLANIA_DEBIAN_SNAPSHOT`, commit, tag the rc.

The stamp is recorded in `build.log` (`build-iso: Debian archive: snapshot.debian.org STAMP`), the
`# debian:` header line of `packages.tsv`, the "Archivo de Debian" section of `SOURCES.md` and the
`creationInfo.comment` of the SPDX SBOM; a `--no-snapshot-dev` build says "no snapshot
(development build, not reproducible)" in the same four places. Snapshots older than a week carry
an expired `Valid-Until` in `trixie-security`: its snapshot source sets `Check-Valid-Until: no`
(the `trixie` Release has no `Valid-Until`, so its source keeps apt's default); the signature is still verified against `debian-archive-keyring`. The `--work` cache is reused only
for files whose sha256 matches the signed index of the snapshot.

### Lab-only ISO (`--lab-key`)

`--lab-key KEYRING` exists only for the from-zero lab run (T19.1b stage 8, see
[../lab/from-zero.md](../lab/from-zero.md)): the repository of that run is signed by a throwaway
key made on the builder, which the pinned release subkey cannot replace. With it, for that build
only:

- KEYRING (the public keyring of the lab key) must hold one key in which no primary key or
  subkey is a pinned release one (`A6D248297AB2E6CEE70A5C5E755FC7779BC99E1A`, subkey
  `F612214267D887A14FCB03FA8FB57350DD0CF4F7`, both pinned in `iso/lib/iso-build.sh`) and no key
  has the keygrip of a key in `iso/lib/tlania-archive-keyring.pgp` (the public keyring of
  `tlania-archive-keyring` 0.1.0~alpha1, checked against both pins; missing or different, every lab
  key is refused): release key material bound into a lab key is refused under any fingerprint, whose every uid says `LAB ONLY` with exactly one
  address `<...>`, in `.invalid` (stage 6 uses `Tlania LAB ONLY from-zero key, never for release
  <lab-only@tlania.invalid>`), that expires within 31 days and has exactly one signing subkey;
  otherwise the build stops before anything is signed or read.
- The pools and `SHA256SUMS` are signed with that subkey (its secret comes from `--keys` as
  usual), and the disc carries KEYRING as `/tlania/tlania-archive-keyring.pgp`; the
  `tlania-archive-keyring` package in `--repo` is shipped but not used for verification.
- The ISO is marked: file `tlania-<version>-lab-only-amd64.iso`, volume `TLANIA-LAB-ONLY-AMD64`,
  `/LAB-ONLY.txt` (also in `--out`, with both fingerprints); the layout gate is run with the same
  `--lab-key`.
- The lab outputs in `--out` never use a release name: `lab-only-SHA256SUMS`,
  `lab-only-SHA256SUMS.asc`, `lab-only-packages.tsv`, `lab-only-netinst-packages.tsv`, `lab-only-SOURCES.md`,
  `lab-only-build.log`, `tlania-lab-keyring.asc`. A lab build refuses an `--out` that holds a
  release artifact (`SHA256SUMS`, `SHA256SUMS.asc`, `packages.tsv`, `netinst-packages.tsv`,
  `SOURCES.md`, `tlania-archive-keyring.asc`, a release ISO); a release build refuses one that holds a lab
  artifact.
- The Debian CD key pin, the closure checks and the layout gate are unchanged.

Only the option switches it on (no environment variable; `--lab-key ''` is an error, not the
release mode), and it is refused when `GITHUB_ACTIONS` is set or `CI=true` (any case): no workflow can build a lab ISO (`tests/release/lab_key_guard_test.sh`).
Without it, the pinned subkey and fingerprint are enforced exactly as before
(`iso/tests/lab_key_test.sh`). A lab ISO is never a release artifact.

## How the closure is frozen

1. **Sources.** An unprivileged apt root with `trixie` and `trixie-security` (`main`,
   `non-free-firmware`) from snapshot.debian.org at `--snapshot` (deb.debian.org only for
   `--no-snapshot-dev` or a lab build without `--snapshot`), plus a local
   index of exactly the Tlania `.deb` files collected by `input`. Any warning from
   `apt-get update` stops the build.
2. **Resolve.** Every package of priority required, important and standard, plus `tasksel`,
   `tasksel-data`, `task-ssh-server` and `iso/packages/installer-extras.list`, with recommends as
   d-i installs them. `--install` plus the names of `iso/packages/dahdi.list` are resolved on
   their own on top of that set (as pkgsel installs them on the installed base); each line of `installer-alternatives.list` is resolved with the base
   set alone.
3. **Download and check.** Every file is downloaded and compared with the sha256 of the signed
   index; any origin other than `debian`, `debian-security` or `tlania` kills the build.
4. **Record.** `packages.tsv`: one row per `.deb` on the disc, tab-separated: name, version,
   origin, sha256, source package, source version. Its header records the netinst file and
   sha512, the snapshot stamp and the `Date:` of both `Release` files, `--repo`, the install set
   and the aptly snapshot names. Every Tlania binary is on the disc, pulled in or not.
5. **Publish.** Two aptly publications: `Origin: Tlania`, suite `tlania-13-testing` (every Tlania
   binary) and `Origin: Tlania-ISO-Debian`, suite `trixie-tlania-iso` (the Debian closure).
   `InRelease` and `Release.gpg` are signed on the host (SHA-512) and verified with the public
   key; the pool must hold exactly as many `.deb` files as `packages.tsv` has rows. They are
   shipped as `/tlania/tlania-pool.tar` and `/tlania/debian-pool.tar` (a signed `dists/` tree on
   the medium breaks `apt-cdrom`).

On the installed system the two pools stay as local, signed APT sources under
`/var/lib/tlania/pool`; the `cdrom` entry is commented out.

### The base system and the pools (FX-90, FX-91)

d-i installs the base system and the kernel from the netinst itself (debootstrap,
base-installer), not from the pools, so those packages arrive at the netinst's versions. When
the pools carry a newer version (a security update published after the point release: in ISO
round 5 krb5 `1.21.3-5+deb13u1` on the netinst, `+deb13u2` in the pool; the kernel 6.12.117 /
6.12.118) the install must end at the pool's:

- `input` writes `netinst-packages.tsv` from the netinst's binary `Packages` indexes (name,
  version, architecture; udebs excluded). It ships next to `packages.tsv`, on the ISO and in
  `--out`.
- The preseed answers `pkgsel/upgrade select safe-upgrade`: pkgsel runs
  `apt-get --no-install-recommends upgrade --with-new-pkgs` against the medium's sources before
  tasksel (no network; a new kernel ABI package is installed next to the netinst's).
- `pool` simulates that upgrade (`upgrade_check`): every netinst package installed, the signed
  pools as the only sources. Every netinst package that `packages.tsv` carries in a newer version
  must be upgraded to it, else the build stops naming it (`name old -> new`). Netinst packages
  that conflict with each other (`grub-pc`, `grub-efi-*`) are simulated one at a time. A
  netinst package that `packages.tsv` carries only in older versions also stops the build,
  naming it (`name netinst-version (pool versions)`): safe-upgrade never downgrades, so the
  installed system would keep the netinst's version and fail the inventory rule below.
- `late/in-target.sh` repeats the upgrade (a no-op after pkgsel; it keeps configuration files
  the install changed) and fails the install when `apt-get -s dist-upgrade` against the pools
  still finds a package.
- On the installed system, `iso/lib/guest-checks.sh` runs the same simulation against the pool
  sources alone (scratch lists and cache) and `lab/qemu-iso-install.sh` checks the inventory with
  `iso/lib/inventory-check.sh`: every installed name=version is a row of `packages.tsv` or of
  `netinst-packages.tsv` (the netinst's old kernel ABI package and `installation-report` are
  the netinst's own), and every package the pools carry is at a pool version. The pools and the
  netinst are amd64 only: a foreign-architecture row (`libc6:i386`) never matches, and a list
  with only comments and blank lines is an error, never a pass.

The closure is a picture of trixie at one moment: the same `--snapshot` resolves the same files on
any later day, a build without it resolves other versions (hence the snapshot rule above). One ISO
is built per Debian point release, from that release's netinst and a snapshot taken after it.

## Rebuild for a Debian point release

1. Download the new `debian-13.x.y-amd64-netinst.iso` with its `SHA512SUMS` and
   `SHA512SUMS.sign` from `https://cdimage.debian.org/debian-cd/13.x.y/amd64/iso-cd/` into one
   directory outside the worktree. Nothing is checked by hand: `input` verifies the signature and
   the sha512.
2. Pick a new `--snapshot` stamp (`YYYYMMDDTHHMMSSZ`) on snapshot.debian.org later than the point
   release, so `trixie` and `trixie-security` include it (steps in
   [Debian snapshot rule](#debian-snapshot-rule-fx-95)), and commit it as `TLANIA_DEBIAN_SNAPSHOT` in
   `iso/lib/iso-build.sh` before the rc tag.
3. Rebuild into a new `--out` with the new `--netinst` and `--snapshot` (the same `--repo`, or the
   Tlania tree of the release being built). `--stage closure` first is a cheap way to see the
   resolved set before signing anything.
4. Review the `packages.tsv` difference against the previous build, e.g.
   `diff <(grep -v '^#' OLD/packages.tsv | cut -f1-3) <(grep -v '^#' NEW/packages.tsv | cut -f1-3)`:
   every added, removed or changed package needs a reason (point release update, security update,
   new kernel ABI, Tlania change). A change nobody can explain stops the release.
5. Run the install matrix (below) and require two GREEN runs in a row on every row before the
   ISO is published; record the numbers in [results.md](results.md).

## Boot menu

Both menus (`iso/preseed/boot/grub.cfg` for UEFI, `iso/preseed/boot/isolinux.cfg` for BIOS) keep
the netinst's kernel arguments. Timeout 10 s; the first entry is the default.

| # | Entry | Kernel / initrd | Arguments added to the netinst's |
|---|---|---|---|
| 1 (default) | Install Tlania 0.1.0 alpha | `/install.amd/vmlinuz`, initrds `/install.amd/initrd.gz` + `/tlania/preseed.gz` | `preseed/file=/cdrom/tlania/stage2.cfg` |
| 2 | Install Tlania 0.1.0 alpha (graphical) | `/install.amd/vmlinuz`, initrds `/install.amd/gtk/initrd.gz` + `/tlania/preseed.gz` | `preseed/file=/cdrom/tlania/stage2.cfg` |
| 3 | Rescue | `/install.amd/vmlinuz`, initrd `/install.amd/initrd.gz` | `rescue/enable=true` (no Tlania preseed) |

GRUB finds the medium by `/.disk/id` (the netinst's `EFI/debian/grub.cfg`), not by the volume
label.

## Answers medium (unattended install)

A volume labelled `TLANIAANS` (ISO 9660 or FAT) attached at boot. `early.sh` looks for it right
after `/preseed.cfg` is read and again once the installation medium is mounted (stage 2), so a
device that appears late is still found.

| File on the volume | Effect |
|---|---|
| `tlania-answers.cfg` (required) | loaded with `debconf-set-selections`; holds what the attended path asks: host name, root and user passwords (crypted), disk, partitioning confirmations, power-off at the end |
| `firstboot.answers` (optional) | installed as `/etc/tlania-firstboot.answers` (root, 0600); keys `TLANIA_MARIADB_PASSWORD`, `TLANIA_ADMIN_PASSWORD` |
| `late.sh` (optional) | run inside the installed system at the end of `late_command` |

Without the volume, without `tlania-answers.cfg` on it, or when the file does not load, nothing
changes and the install stays attended. An answers disc in an optical drive is detached from
the kernel after it is read (apt-setup's `apt-cdrom add` would walk it). `lab/iso-answers.sh`
writes a test medium.

**Risk:** any machine booted from the Tlania ISO with a `TLANIAANS` volume attached is erased and
installed without a question. Keep such media to throwaway test guests or an isolated target.

## Test

The plan's `test-install.sh` is `lab/qemu-iso-install.sh` (local QEMU/KVM) and, for the lab
row, `lab/pve-iso-install.sh`; no file of that name exists. Every command line below is the
synopsis printed by the script's `--help`, except `netinstall/tests/test-netinstall.sh`, whose
usage is its header comment (it answers `--help` with `unknown option`).

### Build and harness tests (no guest)

```sh
sudo docker run --rm -v "$PWD:/w:ro" -w /w tlania/deb-build:13 bash iso/tests/<test>.sh
bash tests/install/qemu_harness_test.sh
bash tests/install/installer_docs_test.sh
bash netinstall/tests/preconditions_test.sh
```

| Test | Checks |
|---|---|
| `iso/tests/build_inputs_test.sh` | signature of `SHA512SUMS` before the sum; tampering, another key, a missing name and a wrong sha512 fail before any package is downloaded |
| `iso/tests/closure_test.sh` | unprivileged apt closure; a missing package, a third origin and a wrong sha256 stop the build naming the package |
| `iso/tests/lab_key_test.sh` | `--lab-key`: the stage 6 key shape accepted, non-lab keyrings (uid, one `.invalid` address, expiry, subkey, two keys, a stand-in release subkey or primary bound into a lab key, the same material bound under a new fingerprint) refused; a release keyring that is missing or not the pinned key refuses every lab key; without the option the pinned subkey is required and no environment variable enables the lab mode; an empty value, `GITHUB_ACTIONS` and `CI=true` are refused; lab and release outputs never share names or an `--out` |
| `iso/tests/snapshot_test.sh` | FX-95: a release build without `--snapshot` is refused for every `--stage` before `--out` is written; `--no-snapshot-dev` passes and is recorded as not reproducible; `--snapshot` with `--no-snapshot-dev` (either order), a future stamp and an impossible date (`20260229T000000Z`, `20261122T235960Z`) are refused; a release `--snapshot` other than the pin is refused, `--snapshot-dev-override` lets it through flagged in `build.log`, `SOURCES.md` and the SBOM; `TLANIA_DEBIAN_SNAPSHOT` in the environment does not move the pin; snapshot URL form, `Check-Valid-Until: no` on `trixie-security` only, Debian archive keyring only; the stamp in `build.log`, `SOURCES.md` and the SBOM; the pinned `TLANIA_DEBIAN_SNAPSHOT` is a valid past stamp |
| `tests/release/snapshot_guard_test.sh` | no workflow passes `--no-snapshot-dev` or `--snapshot-dev-override` or runs `build-iso.sh` without `--snapshot`; the refusal and the single pin exist; from-zero stage 8 passes the pin |
| `tests/release/lab_key_guard_test.sh` | no workflow names the lab mode; `build-iso.sh` sets it only from `--lab-key` and never reassigns the pins |
| `iso/tests/iso_layout_test.sh ISO NETINST [--lab-key KEYRING]` | boot chain identical to the netinst, only menus and `md5sum.txt` changed, titles and preseed in the menus, label, `md5sum -c`, both pool signatures, `/netinst-packages.tsv` equal to the netinst's indexes, nothing secret on the disc (also the build's last gate); release ISO: pinned keyring, no `/LAB-ONLY.txt`; with `--lab-key`: lab volume, marker and keyring |
| `iso/tests/preseed_test.sh` | required and forbidden preseed keys (one `pkgsel/upgrade`, `safe-upgrade`), `debconf-set-selections --checkonly`, `early.sh` with and without an answers medium, the `in-target.sh` steps (pool upgrade check with an apt-get stub) |
| `iso/tests/upgrade_test.sh` | `netinst-packages.tsv` rows from `Packages(.gz)`; `upgrades_due` (krb5, kernel); `upgrade_check` on fixture repositories: passes when the upgrade reaches every pool version, kills the build naming a package the upgrade keeps back (missing dependency, `Breaks`, a version absent from the pool index) and a pool that carries a netinst package only in an older version |
| `iso/tests/lists_test.sh` | names of `iso/packages/*.list` exist in trixie (network), no pre-rename component name in the installer scripts, one copy of the debconf answers |
| `iso/tests/product_version_test.sh` | ISO file name and default tag from the `tlania-release` version |
| `iso/tests/sbom_test.sh` | `iso/sbom.sh` and `iso/sources-list.sh` output |

### Install matrix (QEMU/KVM)

```sh
iso/fetch-ovmf.sh OVMF_DIR                     # once: Debian's OVMF, with and without Secure Boot
lab/iso-answers.sh RUN_DIR [--disk /dev/vda] [--hostname NAME] [--no-cfg]
OVMF_SB_DIR=OVMF_DIR lab/qemu-iso-install.sh --run-dir RUN_DIR --iso tlania-<version>-amd64.iso \
    [--firmware bios|uefi|uefi-sb] [--cpu TYPE] [--memory MB] [--ssh-port N] [--https-port N] \
    [--install-timeout S] [--firstboot-timeout S] \
    [--stages "checks pages funca funcb battery"] [--battery "setup 00 ..."] [--inventory DIR] \
    [--f8-retries N] [--f8-window S] [--cdrom-bus ahci|scsi]
```

One run directory per install. `qemu-iso-install.sh` installs with no NIC at all, boots the
disk with a user-mode NIC restricted to the host (SSH and HTTPS forwarded to `127.0.0.1`), waits
for the first boot, runs `iso/lib/guest-checks.sh` and saves the inventory (`dpkg-query -W`,
enabled units), then checks it with `iso/lib/inventory-check.sh` against the ISO's
`packages.tsv` and `netinst-packages.tsv` (`RUN_DIR/inventory.txt`; read from `--inventory DIR`,
by default the ISO's directory, `lab-only-*` for a lab ISO; without them nothing starts). When `--stages` names `pages`, `funca`, `funcb` or `battery`, the guest is booted
again with an unrestricted NIC and `lab/qemu-iso-stages.sh` runs them. Result:
`RUN_DIR/summary.txt`, one line per suite and `result GREEN` or `result RED`; exit 0 only when
everything passed. The guest is left running; stop it with
`ssh -F none -i RUN_DIR/id_ed25519 -p PORT root@127.0.0.1 poweroff`. Defaults: `--firmware uefi`,
`--cpu host`, `--stages checks`; `--cpu qemu64` is the x86-64-v1 row and `--cpu Nehalem` the v2
row. Run at most two guests at a time.

F8 (FX-97): the firmware sometimes never starts the installer from the AHCI DVD (OVMF/shim on
the serial port: `Unexpected return from initial read: Device Error, buffersize 0`,
`Failed to load image \EFI\BOOT\grubx64.efi: Device Error`, then
`BdsDxe: No bootable option or device was found`). Each install attempt showing that text, or
whose `disk.qcow2` is still unwritten after `--f8-window` seconds (default 300; values below 60
are refused), is stopped at once, its serial log kept as `RUN_DIR/serial-install-f8-N.log`, and retried up to
`--f8-retries` times (default 2). After the last one `summary.txt` reads
`F8: firmware could not read the installer from the DVD`,
`failure class: harness/firmware (F8), not a product failure` and `result RED`, and the exit
code is 3 (1 for every other failure): rerun the row, it says nothing about the ISO. A disk
that was written and then stalls is an install failure, never F8. Ctrl-C (SIGINT), SIGTERM or
SIGHUP during the install stops that attempt's QEMU, keeps `disk.qcow2` and the serial log,
stamps `install-interrupted` in `timings.txt` and exits 128+signal.

`--cdrom-bus scsi` attaches the ISO and the answers disc to one virtio-scsi controller
(`scsi-cd`, the ISO at SCSI id 0 with `bootindex=0` and no `-boot order`, the answers disc at
id 1) (the default since round 7b: AHCI gave 19/100 firmware F8 failures on UEFI, virtio-scsi 0/100 plus 0/18 in round 7b on BIOS, UEFI and UEFI-SB); `--cdrom-bus ahci` keeps the old AHCI ports with `-boot order=dc`; `summary.txt` names a non-default bus. It is
the FX-97 experiment: OVMF reads the DVD through VirtioScsiDxe there instead of the AHCI driver
whose command timeout ends in F8.

The stages by hand against an installed guest:

```sh
lab/qemu-iso-stages.sh --run-dir RUN_DIR --ssh-port N [--stages "pages funca funcb battery"] \
    [--gui-ref REF] [--battery-ref REF] [--battery "setup 00 ..."]
```

Test sources come from git refs, never from the working trees: the GUI batteries from this
repository at `--gui-ref` (default `HEAD`), the real-server battery from tlaniaPBX at
`--battery-ref` (default `debian13`). Test-only changes to the guest are listed in
`RUN_DIR/stages.txt`.

Matrix rows, as run and recorded in [results.md](results.md) (run directories
`runs/<firmware>-<cpu>-<n>/`, `uefisb` for `uefi-sb`; two GREEN runs in a row per row):

| Row | `--firmware` | `--cpu` | CPU level proven in the guest | `--stages` |
|---|---|---|---|---|
| 1 | `bios` | `host` | build host's | `checks pages funca funcb battery` |
| 2 | `bios` | `Nehalem` | x86-64-v2 (`CPU row v2`) | `checks` |
| 3 | `bios` | `qemu64` | x86-64-v1 (`CPU row v1`) | `checks` |
| 4 | `uefi` | `host` | build host's | `checks pages funca funcb battery` |
| 5 | `uefi` | `Nehalem` | x86-64-v2 | `checks` |
| 6 | `uefi` | `qemu64` | x86-64-v1 | `checks` |
| 7 | `uefi-sb` | `host` | build host's; `SecureBoot enabled` | `checks pages funca funcb battery` |
| 8 | `uefi-sb` | `Nehalem` | x86-64-v2; `SecureBoot enabled` | `checks` |
| 9 | `uefi-sb` | `qemu64` | x86-64-v1; `SecureBoot enabled` | `checks` |

The emulated-CPU rows run the install and the guest checks only (decision D-L127 of the plan);
`checks` there counts one more than on `host` (the CPU row check). The tenth row, a Proxmox lab
VM on real x86-64-v2 hardware, has not been run: the Proxmox host is unavailable and QEMU
replaces the lab for the 0.1.0 alpha (D-L144, D-L163), so it is a known limit of the release.
Its command, for when the lab returns:

```sh
lab/pve-iso-install.sh VMID --run-dir RUN_DIR --iso VOLID --answers VOLID \
    [--firmware bios|uefi|uefi-sb] [--cpu TYPE] [--memory MB] \
    [--install-timeout S] [--firstboot-timeout S]
```

Attended install, once per release on a UEFI row (defaults shown, disk and LVM confirmations and
root password asked, time to the web login measured):

```sh
lab/qemu-iso-attended.py --run-dir DIR --iso FILE [--firmware uefi|bios] [--ssh-port N] \
    [--https-port N] [--tessdata DIR] [--max-minutes N]
lab/qemu-iso-attended.py --classify TEXTFILE         # prints the rule a screen text matches
lab/qemu-iso-attended.py --attach --run-dir DIR ...  # drive an install this script started
```

## Netinstall

```sh
bash tlania-netinstall.sh                     # asks before changing anything
bash tlania-netinstall.sh --yes --reboot
bash tlania-netinstall.sh [--yes] [--reboot] [--repo URL] [--keyring-url URL --keyring-sha256 SUM]
```

As root on a clean Debian 13 amd64. It checks the system before writing anything, downloads
`tlania-archive-keyring` and installs it only when its sha256 matches the pinned value, adds the
Tlania source (deb822, `Signed-By` that keyring), installs `tlania-release`, applies the copy of
`iso/preseed/debconf-product.cfg` and runs `apt-get install tlania`. There is no way to skip the
signature check: a test repository is passed with its own keyring package and sum. A second run
changes no package and no file under `/etc/apt`. The first boot runs after the reboot. Log:
`/var/log/tlania-netinstall.log` (0600).

End-to-end test (no `--help`; the usage is the script's header):

```sh
netinstall/tests/test-netinstall.sh --debs DIR [--target docker|qemu|ssh|lxc] \
    [--dir WORK] [--prefix NAME] [--keep] [--netinst ISO] [--snapshot S|live] [--cd-keyring F] \
    [--host ADDR] [--vmid N] [--serve-ip IP] [--port PORT]
```

It builds a test APT tree from `--debs`, signed with a throwaway key (the keyring package is
rebuilt with it, so the real trust path is exercised), runs the netinstall twice on a clean
target (the second run must change nothing), completes the first boot and checks the web GUI;
the `docker` target also runs three failure cases (repository unreachable, wrong keyring sha256,
keyring that did not sign the repository).
