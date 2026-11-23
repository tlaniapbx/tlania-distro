# Installer results (T17.5), 2026-11-23

Procedures: [README.md](README.md). Product: Tlania 0.1.0 alpha 2 on Debian 13.

Evidence lives on the build host, under `~/.cache/`, not in this repository. Every number below
names its run directory and the file line it comes from:

| Short name | Directory on the build host | What it holds |
|---|---|---|
| round 4 | `~/.cache/isom5/` | ISO build (`iso-out/build.log`, `iso-out/SHA256SUMS`, `iso-out/packages.tsv`, `heads.txt`) and the runs `runs/<firmware>-<cpu>-<n>/` (`summary.txt`, `timings.txt`, `checks.txt`, `dpkg-query.txt`) |
| round 5 | `~/.cache/isom6/` | same layout, rebuilt from tlania-distro `4331e58` |
| netinstall | `~/.cache/fx10/` | `logs/qemu-2.log` (harness output), `out-run2/` (`summary.txt`, `timings.txt`, `dpkg-1.txt`, `dpkg-2.txt`) |

Harnesses: ISO runs `lab/qemu-iso-install.sh --run-dir R --iso I --firmware bios|uefi|uefi-sb
--cpu host|Nehalem|qemu64 --stages "..."` (round 5 through `isom6/matrix.sh` and `isom6/launch.sh`);
netinstall `netinstall/tests/test-netinstall.sh` in QEMU.

## ISO builds

Command (`isom6/iso.sh`; round 4 the same with `isom5` paths): `iso/build-iso.sh --repo pool-in
--out iso-out --keys <signing dir> --netinst debian-13.8.0-amd64-netinst.iso --work iso-work
--install tlania`. No `--snapshot` was passed: the Debian closure was resolved against the live
`deb.debian.org` at build time (build.log: "closure: apt sources (Debian deb.debian.org, live +
Tlania)").

| Item | Round 4 (`isom5`) | Round 5 (`isom6`) | Source |
|---|---|---|---|
| tlania-distro | `3f2b67c` | `4331e58` | `heads.txt` |
| Other inputs | 22 Tlania repositories, all `debian13 dirty=0` (tlania-asterisk 24.0.0-11, tlania-framework 5.0.0.44, tlaniaPBX 2.12.0.33, tlania-release 0.1.0~alpha2, tlania-email_admin 5.0.0.28) | same commits except tlania-email_admin 5.0.0.29 (`8dded80`) | `heads.txt` |
| Base image | `debian-13.8.0-amd64-netinst.iso`, sha512 `825d85a0…230558eaadb`, signed by `DF9B9C49EAA9298432589D76DA87E80D6294BE9B` | same | `iso-out/build.log` "netinst verified" |
| Debian snapshot | none (live mirror, closure resolved 12:12:04 UTC) | none (live mirror, closure resolved 13:44:07 UTC) | `iso-out/build.log` "closure: resolve" stamp |
| Tlania packages in | 32 | 32 | `iso-out/build.log` "Tlania packages: 32" |
| Closure | 967 files | 967 files | `iso-out/build.log` "closure: 967 files" |
| `packages.tsv` rows | 969 (debian 907, debian-security 30, tlania 32) | 969 (debian 907, debian-security 30, tlania 32) | `iso-out/build.log` "packages.tsv: 969 rows"; `grep -v '^#' iso-out/packages.tsv \| cut -f3 \| sort \| uniq -c` |
| Pool size | 636M | 636M | `iso-out/build.log` "pool: 969 packages (636M)" |
| Layout gate | 44 passed, 0 failed | 44 passed, 0 failed | `iso-out/build.log` (`iso/tests/iso_layout_test.sh`) |
| Build time | 538 s (12:11:46 to the outputs stage at 12:20:44) | 593 s (13:43:43 to 13:53:36) | `iso-out/build.log` stage stamps |
| Output | `tlania-0.1.0-alpha.2-amd64.iso` | `tlania-0.1.0-alpha.2-amd64.iso` | `iso-out/build.log` "build-iso: ISO" |
| Size | 1457127424 bytes (1.36 GiB) | 1457127424 bytes (1.36 GiB) | `iso-out/build.log` "build-iso: ISO … bytes" |
| sha256 | `772d4035abfb97ae35c4c381c36dd1a580f5b4ee84e79fb4d411b2ea3388a47b` | `6d91ecc8884295392da28da86aefe8e8bc75de8cd900d46be9207e394027008c` | `iso-out/SHA256SUMS` |
| Pool signing subkey | `F612214267D887A14FCB03FA8FB57350DD0CF4F7` (SHA-512) | same | `iso-out/build.log` "pool: signing Release files" |

The two ISOs differ in tlania-distro (`3f2b67c` → `4331e58`) and tlania-email-admin
(5.0.0.28 → 5.0.0.29); same size, different sha256 (`heads.txt`, `iso-out/SHA256SUMS`).

## Matrix

Columns: install = `install-start` → `install-end` (offline, `-nic none`); first boot =
`install-end` → `firstboot-end`; stages = `reboot-ssh-up` → `stages-end`. All seconds come from
`runs/<run>/timings.txt` (also printed as "seconds since previous step" in `summary.txt`).
Counts are the `RESUMEN`/`RESULT` lines of `runs/<run>/summary.txt`. Packages is the
`packages N` line of `summary.txt` (`dpkg-query -W` in the guest; the late marker
`TLANIA-LATE-DONE packages=N` agrees in every run). `—` means the stage was not requested
(CPU rows run `checks` only).

### Round 4 (`isom5`, ISO sha256 `772d4035…`)

| Run dir | Install s | First boot s | Stages s | Packages | checks | pages | func-a | func-b | battery (T6) | Result |
|---|---|---|---|---|---|---|---|---|---|---|
| `isom5/runs/bios-host-1` | 430 | 114 | 963 | 932 | 43/0 | 84/0 | 363/0/0 | 459/0 | 187/0/1 | GREEN |
| `isom5/runs/bios-host-2` | 430 | 114 | 1050 | 932 | 43/0 | 84/0 | 363/0/0 | 459/0 | 187/0/1 | GREEN |
| `isom5/runs/bios-nehalem-1` | 450 | 130 | — | 932 | 44/0 | — | — | — | — | GREEN |
| `isom5/runs/uefi-host-1` | 431 | 114 | 1054 | 940 | 43/0 | 84/0 | 363/0/0 | 459/0 | 187/0/1 | GREEN |
| `isom5/runs/uefi-host-2` | 430 | 114 | 959 | 940 | 43/0 | 84/0 | 363/0/0 | 459/0 | 187/0/1 | GREEN |
| `isom5/runs/uefi-qemu64-1` | 450 | 114 | — | 940 | 44/0 | — | — | — | — | GREEN |
| `isom5/runs/uefisb-host-1` | 430 | 114 | 965 | 940 | 43/0 | 84/0 | 363/0/0 | 459/0 | 187/0/1 | GREEN |
| `isom5/runs/uefi-qemu64-0-ovmfdir` | — | — | — | — | — | — | — | — | — | not started (F3) |

Notation: checks and pages PASS/FAIL; func-a PASS/FAIL/SKIP; func-b PASS/FAIL; battery
`T6 RESULT` PASS/FAIL/SKIP (plus `RESUMEN PASS=4 FAIL=0 SKIP=0` and every stage exit 0 in the same
summary line). Round 4: 7 GREEN of 7 runs that reached `summary.txt`
(`grep -l 'result GREEN' isom5/runs/*/summary.txt | wc -l` = 7).

### Round 5 (`isom6`, ISO sha256 `6d91ecc8…`)

| Run dir | Install s | First boot s | Stages s | Packages | checks | pages | func-a | func-b | battery (T6) | Result |
|---|---|---|---|---|---|---|---|---|---|---|
| `isom6/runs/bios-host-1` | 410 | 114 | 1046 | 932 | 43/0 | 84/0 | 363/0/0 | 459/0 | 187/0/1 | GREEN |
| `isom6/runs/bios-host-2` | 430 | 115 | 1052 | 932 | 43/0 | 84/0 | 363/0/0 | 459/0 | 187/0/1 | GREEN |
| `isom6/runs/bios-nehalem-1` | 440 | 115 | — | 932 | 44/0 | — | — | — | — | GREEN |
| `isom6/runs/bios-nehalem-2` | 440 | 115 | — | 932 | 44/0 | — | — | — | — | GREEN |
| `isom6/runs/bios-qemu64-1` | 450 | 120 | — | 932 | 44/0 | — | — | — | — | GREEN |
| `isom6/runs/bios-qemu64-2` | 460 | 130 | — | 932 | 44/0 | — | — | — | — | GREEN |
| `isom6/runs/uefi-host-1` | 440 | 114 | 970 | 940 | 43/0 | 84/0 | 363/0/0 | 459/0 | 187/0/1 | GREEN |
| `isom6/runs/uefi-nehalem-1` | 470 | 130 | — | 940 | 44/0 | — | — | — | — | GREEN |
| `isom6/runs/uefi-nehalem-2` | 460 | 130 | — | 940 | 44/0 | — | — | — | — | GREEN |
| `isom6/runs/uefi-qemu64-1` | 461 | 130 | — | 940 | 44/0 | — | — | — | — | GREEN |
| `isom6/runs/uefi-qemu64-2` | 469 | 131 | — | 940 | 44/0 | — | — | — | — | GREEN |
| `isom6/runs/uefisb-host-1` | 442 | 114 | 1052 | 940 | 43/0 | 84/0 | 363/0/0 | 459/0 | 187/0/1 | GREEN |
| `isom6/runs/uefisb-host-2` | 440 | 114 | 957 | 940 | 43/0 | 84/0 | 363/0/0 | 459/0 | 187/0/1 | GREEN |
| `isom6/runs/uefisb-nehalem-1` | 470 | 130 | — | 940 | 44/0 | — | — | — | — | GREEN |
| `isom6/runs/uefisb-nehalem-2` | 461 | 130 | — | 940 | 44/0 | — | — | — | — | GREEN |
| `isom6/runs/uefisb-qemu64-1` | 470 | 130 | — | 940 | 44/0 | — | — | — | — | GREEN |
| `isom6/runs/uefisb-qemu64-2` | — | — | — | — | — | — | — | — | — | failed (F1) |
| `isom6/runs/uefisb-qemu64-3` | 480 | 130 | — | 940 | 44/0 | — | — | — | — | GREEN |

Round 5: 17 GREEN, 1 failed (`grep -l 'result GREEN' isom6/runs/*/summary.txt | wc -l` = 17).
Two GREEN runs in a row on 7 of the 9 rows; `uefi/host` has one round 5 run
(`isom6/runs/uefi-host-1`; round 4 has two, `isom5/runs/uefi-host-1` and `-2`), and
`uefi-sb/qemu64` has two GREEN runs (`-1`, `-3`) with the F1 failure (`-2`) between them.

Rows proven from inside the guest (`runs/<run>/checks.txt`, counted with
`grep -h 'CPU row\|firmware row uefi-sb' isom6/runs/*/checks.txt | sort | uniq -c`):
- `PASS: CPU row v2: x86-64-v2 supported, v3 not`: 6 runs (every `*-nehalem-*` in round 5);
- `PASS: CPU row v1: no level above the baseline`: 6 runs (every GREEN `*-qemu64-*` in round 5);
- `PASS: firmware row uefi-sb: SecureBoot enabled`: 6 runs (every GREEN `uefisb-*` in round 5);
  the summary line `firmware (guest): SecureBoot enabled` agrees in the same runs and in
  `isom5/runs/uefisb-host-1`. The CPU row check is why `nehalem` and `qemu64` runs count 44 checks and `host` runs 43.

Timing ranges across both rounds (tables above): install 410-480 s, first boot 114-131 s,
full stages (pages, func-a, func-b, battery) 957-1054 s. The CPU rows (Nehalem, qemu64)
install 10-50 s slower than `host` on the same firmware and round (tables above).

The online Tlania apt source is disabled in the guest while it is unpublished, and
`/etc/tlania-docker.env`, `/root/tlania-install` and a `[test]` context in
`extensions_custom.conf` exist only while the batteries run (`test-only guest change` lines of
every full-stage `summary.txt`). Battery sources: tlaniaPBX `debian13 895dc70b`; GUI battery from
tlania-distro `3f2b67c` (round 4) and `4331e58` (round 5) (`summary.txt` "battery source" lines).

## Netinstall (QEMU)

`fx10/out-run2/summary.txt` and `fx10/logs/qemu-2.log` (`test-netinstall.sh`, UEFI, `== [738s]
tests: pass=16 fail=0`):

| Step | Seconds | Result | Source |
|---|---|---|---|
| Debian 13 base install from `debian-13.8.0-amd64-netinst.iso` (preseed over HTTP) | 314 | installed | `out-run2/timings.txt` "qemu base-install 314s" |
| `tlania-netinstall.sh` run 1 | 300 | exit 0, "tlania 0.1.0~alpha1, 910 packages installed" | `out-run2/timings.txt` "qemu run-1 300s 910 packages" |
| run 2 (idempotence) | 3 | exit 0, `dpkg-query -W` identical (910 packages), `/etc/apt` identical | `out-run2/timings.txt` "qemu run-2 3s"; `wc -l out-run2/dpkg-1.txt out-run2/dpkg-2.txt` = 910 each |
| reboot + first boot from the answers file | 22 | success, markers gone, `nft` table loaded | `out-run2/timings.txt` "qemu reboot+firstboot 22s" |
| GUI | — | admin login 200, 84 menu pages 200, `/admin/config.php` 200 (3 checks) | `out-run2/summary.txt` "gui PASS" lines |
| guest checks | — | `RESUMEN: PASS=43 FAIL=0` | `out-run2/summary.txt` |

The netinstall test repository was a signed test tree of 31 Tlania packages at 0.1.0~alpha1
(`out-run2/summary.txt` "signed test tree: 31 packages"), older than the ISO's 32 packages at
0.1.0~alpha2.

## ISO vs netinstall packages

The ISO's 932 is a BIOS guest; a UEFI guest from the same ISO has 940; the netinstall guest
booted UEFI and has 910 (`packages` lines above; `out-run2/summary.txt` "firmware row uefi").
BIOS vs UEFI on the ISO: BIOS adds `grub-pc grub-pc-bin` (2); UEFI adds `efibootmgr
grub-efi-amd64 grub-efi-amd64-bin grub-efi-amd64-signed grub-efi-amd64-unsigned mokutil
shim-helpers-amd64-signed shim-signed shim-signed-common shim-unsigned` (10): 932 − 2 + 10 = 940.

Like-for-like (UEFI), with

```
n(){ cut -f1 "$1" | sed 's/:amd64$//' | LC_ALL=C sort; }
LC_ALL=C comm -23 <(n isom6/runs/uefi-nehalem-1/dpkg-query.txt) <(n fx10/out-run2/dpkg-1.txt)  # ISO only: 39
LC_ALL=C comm -13 <(n isom6/runs/uefi-nehalem-1/dpkg-query.txt) <(n fx10/out-run2/dpkg-1.txt)  # netinstall only: 9
```

940 − 39 = 910 − 9 = 901 packages in common. (`uefi-nehalem-1` and `uefisb-host-1` have the
same name list: `diff` of the two is empty.) The BIOS guest against the netinstall gives 41 ISO-only
and 19 netinstall-only (the 39 + `grub-pc grub-pc-bin`; the 9 + the 10 UEFI packages above), 891
in common.

ISO only, 39 packages, by reason:

| Reason | Packages | Count |
|---|---|---|
| ISO preseed selects `tasksel/first standard, ssh-server`; the netinstall base preseed selects `ssh-server` only (`git show 4331e58:iso/preseed/preseed.cfg`, line 65; `fx10/run/qemu/preseed-www/preseed.cfg`, line 37). The standard task and what it pulls in | `apt-listchanges bind9-dnsutils bind9-host bind9-libs bsdextrautils bzip2 debian-faq doc-debian groff-base inetutils-telnet iputils-tracepath libfile-fcntllock-perl libfstrm0 libgnutls-dane0t64 libjemalloc2 libmaxminddb0 libnss-systemd libpam-wtmpdb libpipeline1 libprotobuf-c1 libuchardet0 liburcu8t64 libuv1t64 man-db python3-debconf python3-debian python3-debianbts python3-reportbug reportbug traceroute util-linux-extra wtmpdb` | 32 |
| ISO partitions with LVM (`partman-auto/method string lvm`, preseed line 32); the netinstall base uses `regular` (base preseed line 28) | `dmeventd libdevmapper-event1.02.1 liblvm2cmd2.03 lvm2` | 4 |
| Newer Tlania packages on the ISO add Recommends: `tlania-asterisk` 24.0.0-11 recommends `tlania-asterisk-sounds-core-es`, which recommends `tlania-asterisk-sounds-extra-es`; `tlania-email-admin` 5.0.0.29 recommends `roundcube-plugins`. The netinstall tree's `tlania-asterisk` 24.0.0-5 and `tlania-email-admin` 5.0.0.18 do not (`dpkg-deb -f <deb> Recommends` on `isom6/pool-in` and on the test tree) | `roundcube-plugins tlania-asterisk-sounds-core-es tlania-asterisk-sounds-extra-es` | 3 |

Netinstall only, 9 packages, by reason:

| Reason | Packages | Count |
|---|---|---|
| The netinstall base was installed in English (`debian-installer/locale string en_US.UTF-8`, base preseed line 5); the ISO installs es_MX (preseed line 20). tasksel's language task and its dictionaries | `iamerican ibritish ienglish-common ispell task-english` | 5 |
| The online base install ran stock d-i hardware detection, which added CPU microcode. The ISO removes that step for Debian bug #1110957 and installs only the hypervisor agent in a VM (`iso/late/in-target.sh`, the `systemd-detect-virt` case: `qemu-guest-agent` under KVM, `intel-microcode` only on bare metal); `intel-microcode` is in the ISO pool (`packages.tsv`) but not selected in QEMU | `intel-microcode iucode-tool` | 2 |
| The netinstall base ran `pkgsel/upgrade select full-upgrade` online (base preseed line 39) and got kernel 6.12.118; the round 5 ISO installs with `pkgsel/upgrade select none` (preseed line 67) and keeps the netinst's 6.12.117 (see F2) | `linux-image-6.12.118+deb13-amd64` | 1 |
| Installed in the English base only; not traced further | `util-linux-locales` | 1 |

Both guests have `qemu-guest-agent 1:10.0.13+ds-0+deb13u1` (`grep qemu-guest-agent` on both
inventories).

## Findings

**F1 — firmware did not start the installer (`isom6/runs/uefisb-qemu64-2`).** The first attempt
left the disk untouched for 300 s ("install: disk untouched after 300 s (firmware did not start
the installer), retrying once", `isom6/runs/uefisb-qemu64-2.log`; serial: `start_image() returned
Device Error` / `BdsDxe: No bootable option or device was found.`,
`serial-install-f8-retry.log`). The retry ended at 16:07:30 UTC without the marker
("no TLANIA-LATE-DONE marker on the serial port", same log; `timings.txt` install-start
15:49:30, install-retry 15:54:30, install-end 16:07:30). The row was relaunched as
`uefisb-qemu64-3` at 16:07:59 UTC (`isom6/runs/uefisb-qemu64-3/timings.txt`) and went GREEN. Same symptom the
harness's firmware retry exists for (T17.5c notes it appeared with the host loaded); not reproduced on the other
17 round 5 runs.

**F2 — the ISO's security updates were not installed (FX-90).** Every round 5 guest kept
`libkrb5-3 1.21.3-5+deb13u1` and kernel `linux-image-amd64 6.12.117-1` from the netinst, while the
pool carries `1.21.3-5+deb13u2` and `6.12.118-1` from debian-security (`isom6/runs/bios-host-1/dpkg-query.txt`
and `isom6/runs/uefi-host-1/dpkg-query.txt` against `isom6/iso-out/packages.tsv`). Five
packages differ: `libgssapi-krb5-2 libk5crypto3 libkrb5-3 libkrb5support0` (+deb13u1 vs
+deb13u2) and `linux-image-amd64` (6.12.117-1 vs 6.12.118-1)
(`join` of the guest's name/version with `packages.tsv`, version mismatch only). Cause: the
round 5 preseed has `pkgsel/upgrade select none`. Fixed in tlania-distro `9d017ff` (installs run
a safe-upgrade from the disc pools; the build stops when a base package would stay older); that
fix is not in either ISO above, so **round 6 is pending** and the matrix above is the evidence for
`4331e58`, not for the current `main`.

**F3 — run not started without the OVMF directory (`isom5/runs/uefi-qemu64-0-ovmfdir`).** The
harness refused: "uefi needs Debian's OVMF (OVMF_CODE_4M.fd, OVMF_VARS_4M.fd) in OVMF_DIR or
OVMF_SB_DIR filled by iso/fetch-ovmf.sh" (`isom5/runs/uefi-qemu64-0-ovmfdir.log`, `BGRUN-EXIT
rc=1`). Launch error, no guest booted; the row ran as `isom5/runs/uefi-qemu64-1`.

**F4 — BIOS guests report a missing `mokutil`.** The `firmware (guest)` line of every BIOS
`summary.txt` reads `bash: línea 1: mokutil: orden no encontrada bios-boot` (6 round 5 and 3
round 4 BIOS runs): `mokutil` is only pulled in with shim on UEFI (package list above). The row
still passes (`bios-boot`); the message is harness noise, not a guest defect.

## Not yet measured

- Round 6 (an ISO with `9d017ff`): build and the 9-row matrix twice (F2).
- Lab row (real x86-64-v2 hardware) and the attended console install on the current ISO: not
  run in rounds 4 and 5.
