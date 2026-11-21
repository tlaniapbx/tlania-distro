# Tlania installer: ISO, kickstart, netinstall, install test

Plan: `odd/tasks/tlania-distro/phase-09-installer.md` (T9.4-T9.8). Prototype evidence:
[prototypes.md](prototypes.md). Results of the runs: [results.md](results.md).

Large files never go into a repository: inputs, ISOs, VM disks and logs live under
`/home/desarrollo/tlania-lab/iso/`.

## Files

| Path | What |
|---|---|
| `iso/Containerfile` | build image `tlania/isobuild:alma10` (AlmaLinux 10 + EPEL/CRB, lorax, xorriso, isomd5sum, createrepo_c, pykickstart, rpm-sign, ShellCheck, dosfstools/mtools) |
| `iso/fetch-rpms.sh OUTDIR` | Tlania RPM inputs: newest green CI artifact `rpms-<repo>-<sha>` of each repository in `iso/lists/rpm-sources.list` (+ `tlania-asterisk` 24.0.0-2 from the lab build), `OUTDIR/inputs.tsv` with run and commit |
| `iso/build-iso.sh` | the ISO build (T9.4), see below |
| `iso/tlania.ks` | product kickstart (T9.5) |
| `iso/installer/updates/` | Anaconda updates image: `.buildstamp` (`Product=Tlania`, `Version=10.3`), profile `tlania` |
| `iso/lists/pinned-packages.list` | AppStream PHP 8.4 package names (single source; copies in `tlania.ks` and the netinstall, checked by `iso/tests/lists_test.sh`) |
| `iso/lists/installer-packages.list` | packages Anaconda adds by itself (bootloader, storage tools, firmware, guest agents) |
| `iso/lists/component-names.conf` | the only place with pre-rename component names (answers file, firewall table, units); Phase 6 edits only this file |
| `iso/test-install.sh` | automated install test in QEMU/KVM (T9.8) |
| `iso/lib/guest-checks.sh` | checks run as root on the installed guest |
| `iso/lib/docker-over-ssh`, `iso/lib/battery-web.sh` | adapters so the existing batteries run against a guest (see T9.8) |
| `iso/fetch-ovmf.sh` | Secure Boot firmware for QEMU (AlmaLinux edk2-ovmf, Microsoft keys enrolled) |
| `netinstall/tlania-netinstall.sh` | network install on an existing AlmaLinux 10 (T9.7) |
| `netinstall/tests/test-netinstall.sh` | netinstall test on a clean AlmaLinux 10.3 QEMU guest |

## Build the ISO (T9.4)

```sh
cd tlania-distro
GH_TOKEN="$GITHUB_API_KEY" iso/fetch-rpms.sh /home/desarrollo/tlania-lab/iso/inputs
DOCKER="sudo docker" iso/build-iso.sh --rpms /home/desarrollo/tlania-lab/iso/inputs/rpms \
    --inputs /home/desarrollo/tlania-lab/iso/inputs/inputs.tsv \
    --out /home/desarrollo/tlania-lab/iso/out --keys /home/desarrollo/tlania-lab/keys/signing
```

Steps (all in the privileged build container, as root):

1. **Boot ISO.** AlmaLinux 10.3 x86_64 *boot* ISO (953 MB; the minimal ISO alone is ~2 GB and
   would push the result well over the 2 GiB U6 limit). `CHECKSUM` is clearsigned: the script
   requires a `VALIDSIG` by the pinned key `EE6DB7B98F5BF5EDD9DA0DE5DEE5C11CC2A1E572` and takes the
   SHA-256 only from the signed text (`gpg --decrypt`), then compares it with the ISO.
2. **Tlania RPMs signed** with the subkey `F612214267D887A14FCB03FA8FB57350DD0CF4F7`
   (`rpmsign --define "_gpg_name <fpr>!"`, SHA-512, loopback passphrase file) in a throwaway
   `GNUPGHOME` under `mktemp` inside the container, shredded on exit. The keys directory is
   mounted read-only; nothing secret reaches the ISO or a repository.
3. **Closure**: `dnf install --downloadonly` into an empty `--installroot` of
   `@minimal-environment`, `tlania`, `installer-packages.list` and `pinned-packages.list`, with
   `excludepkgs=php*-8.3.*`; the result must contain `almalinux-release-10.3`.
4. **Signatures**: every RPM is checked with `rpmkeys --checksig` against one vendor key at a
   time (separate rpm databases: AlmaLinux, EPEL 10, Tlania) and must print
   `digests signatures OK` (an unsigned RPM prints `digests OK` and exits 0, so the exit code alone
   is not enough). Anything else is rejected; no PHP 8.3 build and no Remi RPM may appear. The
   origin of each package goes to `packages.tsv`.
5. `createrepo_c -g` with the AlmaLinux BaseOS comps plus `comps/comps-tlania.xml` (group `tlania`).
6. **mkksiso**: kickstart, media repository at `<ISO>/tlania`, `LICENSE`, `NOTICE`, `SOURCES.md`,
   `packages.tsv` at the ISO root, updates image, volume `TLANIA-0-1-ALPHA-X86_64`, `inst.profile=tlania`,
   boot menu rewritten with `-R` (mkksiso replaces per line, in order); `implantisomd5`.
7. Boot menus extracted and checked (no AlmaLinux title, `inst.ks` on every entry, default entry
   text mode), `checkisomd5`, `SHA256SUMS` + detached `SHA256SUMS.asc` verified with the public key.

`--brand-artwork DIR` (off by default, D2, until AlmaLinux answers U2) merges `DIR` into the
updates image, e.g. `usr/share/anaconda/pixmaps/{sidebar-logo,sidebar-bg,topbar-bg}.png`.

Boot menu (BIOS and UEFI):

| # | Entry | Kernel arguments added |
|---|---|---|
| 1 (default) | Install Tlania 0.1.0 alpha | `inst.text` |
| 2 | Install Tlania 0.1.0 alpha (graphical) | `inst.graphical` |
| 3 | Test this media & install Tlania 0.1.0 alpha | `rd.live.check inst.text` (was the FIPS entry: FIPS mode is of no use on a PBX whose SIP digest authentication is MD5) |
| Troubleshooting | Install Tlania 0.1.0 alpha in basic graphics mode; Rescue a Tlania system | `nomodeset`; `inst.rescue inst.text` |

Every entry also gets `inst.profile=tlania`, `inst.ks=hd:LABEL=TLANIA-0-1-ALPHA-X86_64:/tlania.ks` and
`inst.updates=...`.

## Kickstart (T9.5)

`iso/tlania.ks` is a partial kickstart: the installer asks for the disk, network and host name and
the root password (or an administrator user); language `es_MX.UTF-8` (+ `en_US`), keyboard
`latam` (+ `us`) and time zone `America/Mexico_City` are preset and can be changed in the hub.
SELinux enforcing; firewalld enabled with SSH, HTTP/HTTPS, SIP/SIPS, IAX2 4569/udp and RTP
10000-20000/udp until the first boot loads the Tlania firewall; services of the baseline enabled;
source `file:///run/install/repo/tlania` (T9.1). `%post` (log `/root/tlania-install.log`, no
secrets): `excludepkgs=php*-8.3.*` in `/etc/dnf/dnf.conf [main]` and CRB enabled
(install-steps-map rows 3 and 15); the media repository is not persisted by Anaconda, the first boot
marker comes from its package.

**Unattended installs**: a disk or USB stick with the file system label `TLANIAKS` holding
`tlania-extra.ks` is included by the kickstart (`%pre` copies it to `/tmp/tlania-extra.ks`;
`/run/tlania-ks` keeps the stick mounted for its `%post --nochroot`). Without it the include is
empty. The automated test uses this; it needs physical access, like any boot medium.

Validate: `docker run --rm -v "$PWD:/d:ro" tlania/isobuild:alma10 ksvalidator -v RHEL10 /d/iso/tlania.ks`.

## Automated install test (T9.8)

```sh
DOCKER="sudo docker" iso/test-install.sh --iso /home/desarrollo/tlania-lab/iso/out/tlania-0.1.0-alpha.1-x86_64.iso \
    --firmware uefi|bios|uefi-sb
```

- Install with no network; the `TLANIAKS` disk carries the fragment (whole first disk, LVM, random
  root password, user `usuario` in `wheel`, a per-run root SSH key, `poweroff`) and the first boot
  answers file with random passwords. Secrets only in the run directory (0700/0600).
- Boot with QEMU user networking (SSH on `127.0.0.1:<port>`); the first boot reads the answers,
  sets the passwords and replaces firewalld with the product firewall.
- Suites: `checks` (`iso/lib/guest-checks.sh`), `pages`, `funca`, `funcb` (the docker batteries
  `docker/tests/gui_modules_test.sh`, `gui_functional_{a,b}.sh`, with `DOCKER=docker-over-ssh`,
  which turns `docker exec [-i] C cmd` into `ssh root@guest cmd`), `battery`
  (`tlaniaPBX/tests/real-server/vm.sh setup 00 01 02 03 04 05 06 11 09 10`, `PSTN=0`, with `ssh`/`scp`
  shims in `PATH` that add `-F <run>/ssh_config`, so `VM=tlania-guest` resolves to the guest; the
  battery's `web.sh`, `credentials.txt`, `test.env` and `ipbxweb/formpost.py` are provisioned in
  its working directory, as the manual install procedure left them on the reference VM).
- Test sources come from git refs, not the working tree: the real-server battery and the
  port knocking sample client from `main` of tlaniaPBX / tlania-security (`--battery-ref`,
  `TLANIAPBX_REPO`, `TLANIA_SECURITY_REPO`), the GUI batteries from `HEAD` of this repository
  (`GUI_REF`, `TLANIA_DISTRO_REPO`), so the Phase 6 rename work never runs against pre-rename
  packages. A `[test]` dialplan context (as in the docker stack) is added as fixture.
- `--stages` also accepts `noinstall` (re-use the disk of the run directory) and `sso-workaround`
  (diagnostic only, finding F1 of results.md).
- Test-only changes to the guest: `skip_if_unavailable=1` for the `tlania` repository (the Pages
  repository is not published yet, Phase 8), the GUI batteries' environment file while they run.
- Inventory: RPM names and enabled units compared with `docs/baseline/vm-2026-11`
  ([../baseline/iso-vs-vm.md](../baseline/iso-vs-vm.md)).

Secure Boot (`--firmware uefi-sb`): `iso/fetch-ovmf.sh` takes `OVMF_CODE.secboot.fd` +
`OVMF_VARS.secboot.fd` from AlmaLinux 10's `edk2-ovmf` ("SB enabled, MS certs enrolled"); the host's
Arch `edk2-ovmf` ships the secboot code but no VARS file with enrolled keys.

## Netinstall (T9.7)

```sh
curl -O https://tlaniapbx.github.io/tlania-repo/tlania-netinstall.sh   # once published
bash tlania-netinstall.sh            # asks before changing anything
bash tlania-netinstall.sh --yes --reboot
```

On AlmaLinux OS 10 x86_64 as root: refuses other systems, warns on a system that is not clean
(web server, database, PBX or Remi already there), keeps SELinux as it is, imports the release key
only if its fingerprint is `A6D248297AB2E6CEE70A5C5E755FC7779BC99E1A`, installs `epel-release`,
enables CRB, pins PHP 8.4, installs `tlania-release`, then `@tlania` + the `php8.4-*` list,
enables the same services and firewall ports as the kickstart. Remi is never configured. A second
run changes nothing. The first boot runs after the reboot (passwords on the console).
`--repo URL --key-url URL --no-repo-gpgcheck` point it at a mirror or test repository.
