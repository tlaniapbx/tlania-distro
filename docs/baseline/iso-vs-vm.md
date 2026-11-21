# Fresh ISO / netinstall install vs the reference VM (T9.8, T9.7)

Product name from D20 (2026-11-21): Tlania 0.1.0 alpha. Baseline: `vm-2026-11/packages.txt` (1226
RPM names) and `vm-2026-11/units.txt` (68 enabled unit files) of the reference VM <retired reference VM>
(not touched for this comparison). Fresh systems: `iso/test-install.sh` runs on the ISO built from
the CI artifacts of 2026-11-21 (BIOS run `f1-bios`, UEFI run `d2-uefi`) and the netinstall run of
`netinstall/tests/test-netinstall.sh`. Lists per run in `/home/desarrollo/tlania-lab/iso/test-runs/<run>/`
(`rpm-only-iso.txt`, `rpm-only-vm.txt`, `units-only-*.txt`). Names are compared as RPM names;
the components still carry their pre-rename names on both sides, so no name mapping was needed.

| System | RPM names | only on the fresh system | only on the VM | enabled units only fresh / only VM |
|---|---|---|---|---|
| ISO, BIOS (`f1-bios`, after the battery) | 966 | 29 | 289 | 2 / 17 |
| ISO, UEFI (`d2-uefi`, after the battery) | 1010 | 45 | 261 | 3 / 13 |
| netinstall on AlmaLinux 10.3 minimal, UEFI (before any battery) | 995 | 42 | 273 | 1 / 12 |

## Only on the fresh system (all explained)

| Packages | Why |
|---|---|
| `php8.4`, `php8.4-{cli,common,enchant,fpm,gd,intl,ldap,mbstring,mysqlnd,opcache,pdo,pecl-zip,process,soap,xml}`, `libzip`, `gd` | D9 revised: AppStream PHP 8.4 instead of Remi PHP 8.5 (the VM has `php-*` 8.5 from Remi, `remi-libzip`, `gd3php`, `oniguruma5php`, `remi-release`) |
| `tlania-asterisk`, `tlania-asterisk-moh`, `tlania-asterisk-sounds-core-en` | D8: Asterisk 24.0.0 as an RPM; on the VM Asterisk was built from source (no package) |
| `tlania`, `tlania-release`, `tlania-branding` | Phase 8 packages, not installed on the VM yet |
| `glibc-langpack-en`, `langpacks-*-en`, `hunspell-en` | the kickstart adds English support next to `es_MX` |
| UEFI only: `shim-x64`, `grub2-efi-x64`, `grub2-tools-extra`, `efibootmgr`, `efi-filesystem`, `efivar-libs`, `mokutil`, `fwupd`, `fwupd-efi`, `libjcat`, `libdrm`, `libpciaccess`, `mtools`, `ntfs-3g*` | UEFI boot and the firmware updater the installer adds on UEFI (the VM boots with BIOS: it has `grub2-pc` instead) |
| (none from the tests) | `vm.sh setup` installs the SIPp build dependencies (`cmake`, `libpcap-devel`, `ncurses-devel`, `openssl-devel`…) on the fresh systems; the VM has them from the same step, so they do not appear in either column after the battery |
| units: `rpmdb-migrate.service`, `rpmdb-rebuild.service` (fresh install markers), `fwupd-refresh.timer` (UEFI) | stock AlmaLinux behaviour of a new install |

## Only on the VM (all explained)

| Packages / units | Why |
|---|---|
| Remi PHP 8.5 (`php`, `php-*`, `remi-*`, `php-rlerdorf-geoip`, `php-pecl-imap`, `php-sodium`) | D9: the VM keeps Remi 8.5; fresh installs use AppStream 8.4 |
| Asterisk build tree dependencies (`*-devel`, `autoconf`, `automake`, `bison`, `flex`, `libtool`, `rpm-build`, `spandsp-devel`, `jansson-devel`, `libsrtp-devel`, `kernel-devel`…) | manual source build of Asterisk on the VM (install-steps-map row 8); the RPM needs none of them |
| AlmaLinux "Server" environment: `cockpit*`, `podman`/`buildah`/containers, `sssd-*`, `PackageKit`, `tuned`, `smartmontools`, `sos`, `plocate`, `setroubleshoot-server`, `iscsi-initiator-utils`, `device-mapper-multipath`, `libstoragemgmt`, `mcelog`, `udisks2-*`, `bash-completion`, `vim-enhanced`, `tcpdump`, `strace`… | the VM was installed with the Server environment; the ISO installs `@^minimal-environment` + `@tlania` (T9.1 decision). Their units (`cockpit.socket`, `iscsid.socket`, `iscsi-*`, `multipathd`, `libstoragemgmt`, `mcelog`, `nvmefc-boot-connections`, `plocate-updatedb.timer`, `smartd`, `tuned`) are the 12-17 enabled units only on the VM |
| `GeoIP`, `GeoIP-devel`, `GeoIP-GeoLite-data`, `libmaxminddb` | hand-installed on the VM for the old GeoIP build (T2.10); `issabel-geoip` bundles its library |
| `grub2-pc`, `grub2-pc-modules` | BIOS VM (also on the ISO BIOS install) |
| `qemu-guest-agent`, `bluez`/`bluetooth.service`, `mdmonitor`, `raid-check.timer`, `udisks2` (BIOS ISO run) | hardware/hypervisor dependent (Proxmox VM with guest agent; QEMU test without an agent channel on the BIOS run) |

## Services and functional state

Every service of the VM's running set is active on the fresh systems (guest checks, 42/42 on every
run): asterisk, httpd, php-fpm, mariadb (MariaDB 11.8), postfix, prosody, cyrus-imapd, fail2ban,
sshd, chronyd, crond, NetworkManager, rsyslog, auditd; the component units of the baseline
(`issabel-firewall`, `issabel-firstboot`, `issabel-portknock`, `amportal-reload`, `storage.path`,
`issabel-geoip-update.timer`) are enabled; the product nftables table `inet issabel` replaced
firewalld after the first boot; SELinux enforcing with 0 AVC denials; no failed units (the VM has
`logrotate.service` failed, T0.5).

Functional differences: see [../installer/results.md](../installer/results.md) (finding F1: the
web single sign-on file is missing on fresh installs, so the tlaniaPBX pages ask for their own
login; everything else matches the VM battery).
