# Installer prototypes T9.1-T9.3 (evidence)

Date: 2026-11-21. Plan: `odd/tasks/tlania-distro/phase-09-installer.md` T9.1-T9.3 (S1, S7, D1, D2, D9).
These are prototypes: the scripts in `iso/prototypes/` are throwaway helpers, not the product
build (T9.4 `iso/build-iso.sh`, T9.5 `iso/tlania.ks`). The prototype kickstart has a fixed test
root password, wipes the disk and installs unsigned Tlania RPMs: never ship it.

Large files live outside the repositories, in `/home/desarrollo/tlania-lab/iso-proto/`
(`src/` boot ISO, `rpms/` inputs, `media/tlania/` repo, `out/` ISOs, `vm-*/` disks and serial
logs, `shots/` screenshots).

## Inputs

| Input | Value |
|---|---|
| Boot ISO | `AlmaLinux-10.3-x86_64-boot.iso` (953014272 bytes) from https://repo.almalinux.org/almalinux/10.3/isos/x86_64/ |
| Checksum | `sha256sum`: `d842df0dca98a3bf79c84cfcce49505ba7a7f56f03dcb02639b8377410154f4d` = the value in `CHECKSUM` |
| Signature | `CHECKSUM` is clearsigned (there is no `CHECKSUM.asc`). `gpg --verify CHECKSUM` with `RPM-GPG-KEY-AlmaLinux-10` downloaded from repo.almalinux.org: "Firma correcta de AlmaLinux OS 10 <packager@almalinux.org>", key `EE6D B7B9 8F5B F5ED D9DA 0DE5 DEE5 C11C C2A1 E572`. The key was fetched over HTTPS from the same host (no independent trust path); T9.4 should pin this fingerprint. |
| Tlania RPMs | Latest green `el10.yml` artifacts of the 19 components (geoip = run 44891753728, commit d243788, `issabel-geoip-1.6.12-7`), `tlania-release`/`tlania`/`tlania-branding` 1.0-1 from `tlania-release/ci-out`, `tlania-asterisk` 24.0.0-1 (+moh, sounds en/es) from `tlania-lab/build-asterisk/out`. Unsigned. |
| Tools | `almalinux:10` privileged container (updated to 10.3): lorax 40.5.19 (`mkksiso`), xorriso 1.5.6, createrepo_c 1.1.2, pykickstart 3.52.13, dnf 4.20.0. Host: QEMU 11.1.3 + KVM, OVMF `OVMF_CODE.4m.fd` + a per-VM copy of `OVMF_VARS.4m.fd`. |

## Scripts (`iso/prototypes/`)

| Script | What it does |
|---|---|
| `make-media-repo.sh RPMDIR OUT` | Container. Merges the closures of `@minimal-environment tlania` + Anaconda's own packages (+ the php8.4 names for set `php84`) resolved by `dnf install --downloadonly` into a fresh `--installroot`; checks every vendor RPM signature; `createrepo_c -g` with AlmaLinux BaseOS comps + `comps/comps-tlania.xml`. |
| `gen-ks.sh php84\|meta OUT` | Writes the prototype kickstart from `proto.ks.in` (with / without the `php8.4-*` names). |
| `make-updates-img.sh OUT [EXTRA]` | Packs `updates/` (`.buildstamp`, `etc/anaconda/profile.d/tlania.conf`) + optional extra tree into an Anaconda updates image (gzip newc cpio). |
| `build-proto-iso.sh ISO REPO KS OUT [UPDATES] [mkksiso args]` | Container. `mkksiso --ks KS -a REPO [-u UPDATES] -c "console=tty0 console=ttyS0,115200 inst.text $CMDLINE_EXTRA" -r quiet`. |
| `run-qemu.sh install\|boot VMDIR ...` | UEFI q35, 2 vCPU, 4 GB, 20 GB virtio disk; install with `-nic none`; boot optionally with a user-mode NIC. |
| `shoot-installer.sh ISO OUTDIR` | Boots an ISO headless (VNC + std VGA) and saves monitor `screendump` PNGs. |
| `guest-cmd.py SOCK PASS cmd...` | Runs commands on the installed VM through the serial console. |

Remaster gotchas found:
- dnf 4 resolves the environment as `@minimal-environment`; `@^minimal-environment` is kickstart-only syntax ("Module or Group '^minimal-environment' is not available").
- `mkefiboot` (inside `mkksiso`) needs `/dev/loopN` nodes; a privileged container only sees the nodes present at its start, so the script creates `loop0-7` with `mknod`.
- `mkksiso` keeps only the last `-c`; extra boot arguments must be joined into one `-c`.
- The stock grub default is entry 1 (media test). The prototypes use `-R 'set default="1"' 'set default="0"' -R 'set timeout=60' 'set timeout=5'`.
- With the full closure the ISO is 2018705408 bytes (1.88 GiB, below the 2 GiB U6 threshold but close).

## T9.1 Media repo path and comps group

Result: **the ISO is mounted at `/run/install/repo`** inside Anaconda. A directory added with
`mkksiso -a <dir>` appears at `/run/install/repo/<basename>`. `/run/install/source` does not exist
when `%pre` runs.

Evidence (serial log `vm-php84/serial-install.log`, `%pre` of `proto.ks.in`):
```
TLANIA-PROTO: ls /run/install/repo: EFI boot images php84.ks tlania
TLANIA-PROTO: media repo found at /run/install/repo/tlania
```
Working installation source (base repo, the only one):
```
url --url=file:///run/install/repo/tlania
```
The prototype writes this line from `%pre` (`%include /tmp/source.ks`); T9.5 can use it
statically. Drop `/run/install/source/tlania` from the plan.

Offline resolution, network unplugged (`-nic none`): `%packages @^minimal-environment @tlania`
resolved fully from the media repo once Anaconda's own packages were in it. The first run stopped at
"missing packages: grub2-tools-extra" (Anaconda's EFI bootloader list, `efi.py`: `efibootmgr
grub2-tools grub2-tools-extra grubby` + `grub2-efi-x64 shim-x64`, not in `@core`). The repo now also
carries the blivet storage tools (lvm2, xfsprogs, dosfstools, cryptsetup, mdadm, nvme-cli,
device-mapper-multipath, iscsi-initiator-utils, dracut-network, btrfs-progs, integritysetup),
chrony, firewalld, realmd and language packs.

| Check | Result |
|---|---|
| `make-media-repo.sh` | 1003 RPMs, 1021 MB; "all vendor signatures OK (977 RPMs)" (AlmaLinux 10 + EPEL 10 keys); 26 Tlania RPMs unsigned |
| Install php84 (`out/proto-php84.iso`) | qemu exit after poweroff, ~16 min (10:18-10:34), kernel "reboot: Power down" at 925 s; 989 RPMs installed |
| Install meta + branding (`out/proto-meta-brand.iso`) | same, ~16 min, 989 RPMs |
| First boot (offline) | console banner "Tlania 1.0 (basada en Issabel)", "Interfaz web: https://10.0.2.15/"; php-fpm, httpd, sshd, postfix started |
| Repo files after install | no media repo definition left (`url` is not persisted); `tlania.repo`, `epel.repo`, AlmaLinux repos present |

Finding for T9.4: `gcc`, `gcc-c++`, `glibc-devel`, `kernel-headers` are in the closure
(`rpm -q --whatrequires gcc` → `perl-ExtUtils-CBuilder`, `gcc-c++`, annobin; pulled through the perl
development chain). Worth tracing which Tlania package pulls `perl-ExtUtils-*` before freezing the
ISO package list.

## T9.2 Installer branding

Method tested: updates image (`mkksiso -u`) with `/.buildstamp` (`Product=Tlania`, `Version=1.0`)
and `/etc/anaconda/profile.d/tlania.conf` (`base_profile = almalinux`, `efi_dir = almalinux`) +
boot option `inst.profile=tlania`. The installer image `install.img` is unchanged (Anaconda
40.22.3.57-1.el10.alma.2, GTK UI; there is no Web UI on the 10.3 boot ISO).

| Mode | Stock | With the updates image |
|---|---|---|
| Graphical header | "ALMALINUX 10.3 INSTALLATION", "WELCOME TO ALMALINUX 10.3." | "TLANIA 1.0 INSTALLATION", "WELCOME TO TLANIA 1.0." |
| Graphical logo | AlmaLinux logo + artwork in the sidebar | **still the AlmaLinux logo** (artwork is `/usr/share/anaconda/pixmaps/sidebar-logo.png`, `sidebar-bg.png`, `topbar-bg.png`) |
| Graphical, updates image + replaced pixmaps | — | placeholder "Tlania" wordmark and Tlania colours; no AlmaLinux artwork visible |
| Text mode | no logos; header "Installation"; line "anaconda 40.22.3.57-1.el10.alma.2 for AlmaLinux 10.3 started." | no logos; "anaconda ... for Tlania 1.0 started." |

Screenshots (`/home/desarrollo/tlania-lab/iso-proto/shots/`): `stock-gui/01-welcome.png`,
`brand-gui/01-welcome.png`, `brand-art-gui/01-welcome.png`, `stock-text/03-next.png`,
`brand-text/03-next.png` (the `sendkey ret` steps did not leave the welcome screen; 02/03 of the GUI
runs repeat 01).

Effects of `Product=Tlania` on the installed system (branded meta install, checked after boot):
- Anaconda log: "Load the 'tlania' profile configuration", config loaded from `rhel.conf`,
  `almalinux.conf`, `tlania.conf`: the profile works.
- UEFI boot entry is named **"Tlania"** (`Boot0005* Tlania ... \EFI\almalinux\shimx64.efi`); stock
  install: "AlmaLinux". The ESP directory stays `EFI/almalinux` (shim/grub untouched, D1).
- LVM volume group is **`tlania`** (`root=/dev/mapper/tlania-root`); stock: `almalinux`.
- The installer's dnf used `releasever = 1.0` (`packaging.log` substitutions). Harmless with the
  `file://` media repo, but any `$releasever` mirror repo in the installer would break: use
  `Version=10.3` in `.buildstamp` or keep the install offline-only. The installed system uses
  releasever 10 (from `almalinux-release`); `/etc/dnf/vars/tlaniarelease` = 1.0.
- `/etc/os-release` stays "AlmaLinux 10.3 (Mauve Lion)" as decided in D1.

Decision options (D2), for the parent / user:
1. Text mode default (`inst.text`) + boot-menu titles only, stock install image: no AlmaLinux logo
   on screen; product line says "AlmaLinux 10.3". Zero risk, current D2.
2. Option 1 + updates image (`.buildstamp` + profile): text and graphical headers say Tlania; the
   graphical sidebar still shows the AlmaLinux logo (the gray zone of D1). Side effects above
   (EFI entry/VG named tlania) are desirable.
3. Option 2 + replaced installer pixmaps in the same updates image: no AlmaLinux artwork at all,
   graphical entry can be offered. Works cleanly (no rebuild of `install.img`, Secure Boot chain
   untouched); needs the D15 artwork at 2000x386 / 200x1200 / 1920x132.

Recommendation: option 3 if AlmaLinux (U2) has no objection, else option 1. Draft question:
`docs/installer/almalinux-question.md` (not sent).

## T9.3 PHP 8.4 offline (D9 revised)

| Case | Kickstart `%packages` | Installed PHP (offline) |
|---|---|---|
| php84 | `@^minimal-environment @tlania` + `php8.4 php8.4-cli php8.4-common php8.4-fpm php8.4-gd php8.4-mbstring php8.4-mysqlnd php8.4-pdo php8.4-process php8.4-soap php8.4-xml php8.4-opcache` | `PHP 8.4.27 (cli)`; 16 `php8.4-*` (8.4.27-2.el10_3.1.alma.1, + pecl-zip 1.22.7) + `php-pear-1.10.14`; 0 Remi RPMs; no 8.3 |
| meta | `@^minimal-environment @tlania` only | identical: `PHP 8.4.27`, same package set |

Solver behaviour (container, full online repos that contain both 8.3 and 8.4):
`dnf install php-cli` alone picks **php-cli 8.3.36**; `dnf install @minimal-environment tlania`
picks the **php8.4-*** set. The meta case working is a solver outcome, not a guarantee: keep naming
the `php8.4-*` packages in the kickstart (D9) and put only those in the ISO repo.

Online later (user-mode NIC, official repos, `--disablerepo='tlania*'` because the Tlania Pages
repo is not published yet):
- `dnf -y upgrade`: "Nada por hacer" (media closure = current 10.3 state); PHP stays 8.4.27.
- Update path proven: after `dnf downgrade php8.4*` to 8.4.27-2.el10_3.1, `dnf -y upgrade` moved
  every package back to 8.4.27-2.el10_3.1.alma.1 (php8.4-*), never to 8.3. Reason: `php8.4-common`
  `Conflicts: php-common < 8.4`, `php8.4-cli` `Conflicts: php-cli < 8.4`, and nothing obsoletes
  `php8.4-*`.
- Risk found: by-name installs of an extension resolve to the 8.3 package. `dnf install php-bcmath`
  → conflict error; with `--allowerasing` dnf proposes to **replace the whole PHP 8.4 stack with 8.3**
  (removes php8.4, php8.4-cli, php8.4-common, php8.4-fpm ...).

Pin, tested on the installed VM:
```
dnf config-manager --save --setopt='excludepkgs=php*-8.3.*'   # [main] excludepkgs in /etc/dnf/dnf.conf
```
After it: `dnf install php-bcmath` → installs `php8.4-bcmath`; `dnf install php-pgsql` →
`php8.4-pgsql`; `dnf --allowerasing install php-cli` → "php8.4-cli ya está instalado, Nada por
hacer"; `dnf upgrade` clean. The glob matches only the 8.3 builds (`php-common-8.3.36-...`), not
`php8.4-*`, not `php-pear` (1.10.14), not Remi 8.5. Tested forms: `excludepkgs=php-common-8.3*`
and `php*-8.3.*` work; the comma list `php-*8.3*,php-8.3*` did not exclude.
Repo-scoped `--setopt=appstream.excludepkgs='php*-8.3.*'` also works.

Proposal for T9.5 / tlania-release: set the exclude only on ISO installs (kickstart `%post`, the
step `install-steps-map.md` assigns to the kickstart), not in a tlania-release scriptlet, because the
upgraded VM runs Remi 8.5 (D9) and dnf 4 has no drop-in directory for `[main]` options. Side effect:
`rpm -V dnf-data` reports `/etc/dnf/dnf.conf` as modified (config file, expected). No versionlock.

## Verification summary

| Command | Observed |
|---|---|
| `sha256sum AlmaLinux-10.3-x86_64-boot.iso` vs `CHECKSUM` | equal (`d842df0d...54f4d`) |
| `gpg --verify CHECKSUM` | good signature, key EE6DB7B98F5BF5EDD9DA0DE5DEE5C11CC2A1E572 |
| `ksvalidator -v RHEL10` (php84.ks, meta.ks) | clean (rc 0) |
| install 1 (php84, before the Anaconda package fix) | stopped: "missing packages: grub2-tools-extra" |
| install 2 (php84), install 3 (meta + branding) | completed offline, ~16 min each, power down |
| media mount | `/run/install/repo` (`/run/install/source` absent) |
| PHP before online upgrade | 8.4.27 both cases, no Remi, no 8.3 |
| PHP after `dnf upgrade` / downgrade+upgrade | 8.4.27 (updated within php8.4-*) |
