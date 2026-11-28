# Installer results (T17.5), 2026-11-23

Procedures: [README.md](README.md). Product: Tlania 0.1.0 alpha 2 on Debian 13.

Evidence lives on the build host, under `~/.cache/`, not in this repository. Every number below
names its run directory and the file line it comes from:

| Short name | Directory on the build host | What it holds |
|---|---|---|
| round 4 | `~/.cache/isom5/` | ISO build (`iso-out/build.log`, `iso-out/SHA256SUMS`, `iso-out/packages.tsv`, `heads.txt`) and the runs `runs/<firmware>-<cpu>-<n>/` (`summary.txt`, `timings.txt`, `checks.txt`, `dpkg-query.txt`) |
| round 5 | `~/.cache/isom6/` | same layout, rebuilt from tlania-distro `4331e58` |
| round 6 | `~/.cache/isom7/` | same layout, rebuilt from tlania-distro `d22b41a`; adds `iso-out/netinst-packages.tsv` and, per run, `versions.txt`, `inventory.txt`, `secureboot.txt`, `cpu-ldso.txt` (and `runs/uefi-host-2/fx89.txt`) |
| round 7 | `~/.cache/isom8/` | ISO build only, release mode with `--snapshot` (`iso-out/build.log`, `iso-out/SHA256SUMS`, `iso-out/packages.tsv`, `heads.txt`); no `runs/` |
| round 7b | `~/.cache/isom9/` | same layout as round 6 over virtio-scsi; adds `slotA.log`, `slotB.log` and, on `runs/uefi-host-1`, `asterisk-V.txt`, `php-v.txt`, `mariadb-version.txt`, `uname-r.txt` |
| netinstall | `~/.cache/fx10/` | `logs/qemu-2.log` (harness output), `out-run2/` (`summary.txt`, `timings.txt`, `dpkg-1.txt`, `dpkg-2.txt`) |
| netinstall alpha.2 | `~/.cache/netinst/` | `logs/run1.log`, `logs/run2.log` (harness output), `out-run1-stock-checks/` and `run/out/` (same files plus `base-sources.txt`, `guest-checks.txt`), `run/qemu/base.qcow2` |

Harnesses: ISO runs `lab/qemu-iso-install.sh --run-dir R --iso I --firmware bios|uefi|uefi-sb
--cpu host|Nehalem|qemu64 --stages "..."` (round 5 through `isom6/matrix.sh` and `isom6/launch.sh`,
round 6 through `isom7/matrix.sh`, round 7b through `isom9/matrix.sh` with `--cdrom-bus scsi`);
netinstall `netinstall/tests/test-netinstall.sh` in QEMU.

## ISO builds

Command (`isom6/iso.sh`; rounds 4 and 6 the same with `isom5` and `isom7` paths): `iso/build-iso.sh --repo pool-in
--out iso-out --keys <signing dir> --netinst debian-13.8.0-amd64-netinst.iso --work iso-work
--install tlania`. No `--snapshot` was passed: the Debian closure was resolved against the live
`deb.debian.org` at build time (build.log: "closure: apt sources (Debian deb.debian.org, live +
Tlania)").

| Item | Round 4 (`isom5`) | Round 5 (`isom6`) | Round 6 (`isom7`) | Source |
|---|---|---|---|---|
| tlania-distro | `3f2b67c` | `4331e58` | `d22b41a` (`heads.txt` records `main dirty=5`) | `heads.txt` |
| Other inputs | 22 Tlania repositories, all `debian13 dirty=0` (tlania-asterisk 24.0.0-11, tlania-framework 5.0.0.44, tlaniaPBX 2.12.0.33, tlania-release 0.1.0~alpha2, tlania-email_admin 5.0.0.28) | same commits except tlania-email_admin 5.0.0.29 (`8dded80`) | same 22 versions, all `debian13 dirty=0`, every commit id new (e.g. tlaniaPBX 2.12.0.33 `b733eb52`, tlania-email_admin 5.0.0.29 `a278a7d`) | `heads.txt`; `diff isom6/heads.txt isom7/heads.txt` |
| Base image | `debian-13.8.0-amd64-netinst.iso`, sha512 `825d85a0…230558eaadb`, signed by `DF9B9C49EAA9298432589D76DA87E80D6294BE9B` | same | same | `iso-out/build.log` "netinst verified" |
| Debian snapshot | none (live mirror, closure resolved 12:12:04 UTC) | none (live mirror, closure resolved 13:44:07 UTC) | none (live mirror, closure resolved 15:49:53 UTC) | `iso-out/build.log` "closure: resolve" stamp |
| Tlania packages in | 32 | 32 | 32 | `iso-out/build.log` "Tlania packages: 32" |
| Closure | 967 files | 967 files | 967 files | `iso-out/build.log` "closure: 967 files" |
| `packages.tsv` rows | 969 (debian 907, debian-security 30, tlania 32) | 969 (debian 907, debian-security 30, tlania 32) | 969 (debian 907, debian-security 30, tlania 32) | `iso-out/build.log` "packages.tsv: 969 rows"; `grep -v '^#' iso-out/packages.tsv \| cut -f3 \| sort \| uniq -c` |
| Pool size | 636M | 636M | 636M | `iso-out/build.log` "pool: 969 packages (636M)" |
| Layout gate | 44 passed, 0 failed | 44 passed, 0 failed | 48 passed, 0 failed | `iso-out/build.log` (`iso/tests/iso_layout_test.sh`) |
| Build time | 538 s (12:11:46 to the outputs stage at 12:20:44) | 593 s (13:43:43 to 13:53:36) | 506 s (15:49:30 to the outputs stage at 15:57:56) | `iso-out/build.log` stage stamps |
| Output | `tlania-0.1.0-alpha.2-amd64.iso` | `tlania-0.1.0-alpha.2-amd64.iso` | `tlania-0.1.0-alpha.2-amd64.iso` | `iso-out/build.log` "build-iso: ISO" |
| Size | 1457127424 bytes (1.36 GiB) | 1457127424 bytes (1.36 GiB) | 1457127424 bytes (1.36 GiB) | `iso-out/build.log` "build-iso: ISO … bytes" |
| sha256 | `772d4035abfb97ae35c4c381c36dd1a580f5b4ee84e79fb4d411b2ea3388a47b` | `6d91ecc8884295392da28da86aefe8e8bc75de8cd900d46be9207e394027008c` | `b5548886d60c1a96bce52b81648a109778f8fa5dcd14ed48a79ba9579eac6a46` | `iso-out/SHA256SUMS` |
| Pool signing subkey | `F612214267D887A14FCB03FA8FB57350DD0CF4F7` (SHA-512) | same | same |
| netinst inventory | — | — | 495 packages | `iso-out/build.log` "netinst-packages.tsv: 495 packages" |
| Base upgrade gate (FX-90) | — | — | "7 netinst package(s) upgraded to the pool version by safe-upgrade"; simulation left out `grub-efi-amd64 grub-efi grub-efi-ia32` (conflicting netinst packages) | `iso-out/build.log` "pool: the install's safe-upgrade" stage | `iso-out/build.log` "pool: signing Release files" |

The two ISOs differ in tlania-distro (`3f2b67c` → `4331e58`) and tlania-email-admin
(5.0.0.28 → 5.0.0.29); same size, different sha256 (`heads.txt`, `iso-out/SHA256SUMS`).
Round 6 is built from tlania-distro `d22b41a`, which contains the FX-90 fix `9d017ff`
(`git merge-base --is-ancestor 9d017ff d22b41a`), with the same package versions as round 5 and
the same size; its layout gate has 48 checks instead of 44 (`isom7/iso-out/build.log`).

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

### Round 6 (`isom7`, ISO sha256 `b5548886…`)

| Run dir | Install s | First boot s | Stages s | Packages | checks | inventory | pages | func-a | func-b | battery (T6) | Result |
|---|---|---|---|---|---|---|---|---|---|---|---|
| `isom7/runs/bios-host-1` | 460 | 114 | 968 | 933 | 44/0 | 2/0 | 84/0 | 363/0/0 | 459/0 | 187/0/1 | GREEN |
| `isom7/runs/bios-host-2` | 470 | 114 | 1057 | 933 | 44/0 | 2/0 | 84/0 | 363/0/0 | 459/0 | 187/0/1 | GREEN |
| `isom7/runs/bios-nehalem-1` | 490 | 114 | — | 933 | 45/0 | 2/0 | — | — | — | — | GREEN |
| `isom7/runs/bios-nehalem-2` | 500 | 131 | — | 933 | 45/0 | 2/0 | — | — | — | — | GREEN |
| `isom7/runs/bios-qemu64-1` | 490 | 121 | — | 933 | 45/0 | 2/0 | — | — | — | — | GREEN |
| `isom7/runs/bios-qemu64-2` | 490 | 130 | — | 933 | 45/0 | 2/0 | — | — | — | — | GREEN |
| `isom7/runs/uefi-host-1` | 470 | 114 | 974 | 941 | 44/0 | 2/0 | 84/0 | 363/0/0 | 459/0 | 187/0/1 | GREEN |
| `isom7/runs/uefi-host-2` | 480 | 115 | 972 | 941 | 44/0 | 2/0 | 84/0 | 363/0/0 | 459/0 | 187/0/1 | GREEN |
| `isom7/runs/uefi-nehalem-1` | 490 | 115 | — | 941 | 45/0 | 2/0 | — | — | — | — | GREEN |
| `isom7/runs/uefi-nehalem-2` | 500 | 131 | — | 941 | 45/0 | 2/0 | — | — | — | — | GREEN |
| `isom7/runs/uefi-qemu64-1` | 510 | 130 | — | 941 | 45/0 | 2/0 | — | — | — | — | GREEN |
| `isom7/runs/uefi-qemu64-2` | 500 | 130 | — | 941 | 45/0 | 2/0 | — | — | — | — | GREEN |
| `isom7/runs/uefisb-host-1` | 470 | 114 | 1055 | 941 | 44/0 | 2/0 | 84/0 | 363/0/0 | 459/0 | 187/0/1 | GREEN |
| `isom7/runs/uefisb-host-2` | 781 (F5) | 114 | 968 | 941 | 44/0 | 2/0 | 84/0 | 363/0/0 | 459/0 | 187/0/1 | GREEN |
| `isom7/runs/uefisb-nehalem-1` | 510 | 115 | — | 941 | 45/0 | 2/0 | — | — | — | — | GREEN |
| `isom7/runs/uefisb-nehalem-2` | 500 | 131 | — | 941 | 45/0 | 2/0 | — | — | — | — | GREEN |
| `isom7/runs/uefisb-qemu64-1` | 510 | 130 | — | 941 | 45/0 | 2/0 | — | — | — | — | GREEN |
| `isom7/runs/uefisb-qemu64-2` | 510 | 130 | — | 941 | 45/0 | 2/0 | — | — | — | — | GREEN |

Round 6: 18 GREEN of 18 (`grep -l 'result GREEN' isom7/runs/*/summary.txt | wc -l` = 18), every
one of the 9 rows twice in a row, no relaunch. New in round 6: the inventory column is the
`inventory (packages.tsv + netinst-packages.tsv): RESUMEN` line of `summary.txt`
(`runs/<run>/inventory.txt`: every installed name=version is in one of the two lists, FX-91; every
installed package the pools carry is at a pool version, FX-90); and checks count one more than
round 5 (44 on `host`, 45 on the CPU rows) for the new guest check `PASS: nothing installed is
older than the medium's pools` (`diff` of `isom6/runs/bios-host-1/checks.txt` and
`isom7/runs/bios-host-1/checks.txt`; present in all 18 `isom7/runs/*/checks.txt`).
`uefisb-host-2` needed the firmware retry once (F5); its install time includes the 300 s wait.

Rows proven from inside the guest (`runs/<run>/checks.txt`, counted with
`grep -h 'CPU row\|firmware row uefi-sb' isom6/runs/*/checks.txt | sort | uniq -c`):
- `PASS: CPU row v2: x86-64-v2 supported, v3 not`: 6 runs (every `*-nehalem-*` in round 5);
- `PASS: CPU row v1: no level above the baseline`: 6 runs (every GREEN `*-qemu64-*` in round 5);
- `PASS: firmware row uefi-sb: SecureBoot enabled`: 6 runs (every GREEN `uefisb-*` in round 5);
  the summary line `firmware (guest): SecureBoot enabled` agrees in the same runs and in
  `isom5/runs/uefisb-host-1`. The CPU row check is why `nehalem` and `qemu64` runs count 44 checks and `host` runs 43.
- Round 6 has the same three counts, 6 runs each (`grep -h 'CPU row\|firmware row uefi-sb'
  isom7/runs/*/checks.txt | sort | uniq -c`); all 6 `uefisb-*` summaries read `firmware (guest):
  SecureBoot enabled` and `runs/uefisb-*/secureboot.txt` shows the `SecureBoot` efivar's last byte
  1; the 6 plain `uefi-*` summaries read `This system doesn't support Secure Boot`.

Timing ranges across rounds 4 and 5 (tables above): install 410-480 s, first boot 114-131 s,
full stages (pages, func-a, func-b, battery) 957-1054 s. The CPU rows (Nehalem, qemu64)
install 10-50 s slower than `host` on the same firmware and round (tables above). Round 6
(`isom7/runs/*/timings.txt`): install 460-510 s (481 s for `uefisb-host-2` counted from its
retry at 18:10:23 UTC to install-end 18:18:24 UTC), first boot 114-131 s, full stages
968-1057 s; each install is 20-60 s longer than the same row's round 5 runs, and now includes the
safe-upgrade from the pools (F2).

The online Tlania apt source is disabled in the guest while it is unpublished, and
`/etc/tlania-docker.env`, `/root/tlania-install` and a `[test]` context in
`extensions_custom.conf` exist only while the batteries run (`test-only guest change` lines of
every full-stage `summary.txt`). Battery sources: tlaniaPBX `debian13 895dc70b`; GUI battery from
tlania-distro `3f2b67c` (round 4) and `4331e58` (round 5) (`summary.txt` "battery source" lines).
Round 6: tlaniaPBX `debian13 b733eb52`, GUI battery from tlania-distro `d22b41a`
(`isom7/runs/*/summary.txt` "battery source" lines).

### Round 7 / 7b (`isom8` / `isom9`, release mode, pinned Debian snapshot)

Both ISOs were built in release mode against the pinned Debian snapshot (`isom8/iso.sh`,
`isom9/iso.sh`):

```
iso/build-iso.sh --repo pool-in --out iso-out --keys <signing dir> \
  --netinst debian-13.8.0-amd64-netinst.iso --work iso-work --install tlania \
  --snapshot 20261123T160000Z
```

| Item | Round 7 (`isom8`) | Round 7b (`isom9`) | Source |
|---|---|---|---|
| tlania-distro | `9b9faea` (`main dirty=0`) | `78d1715` (`main dirty=3`) | `heads.txt` |
| Changed inputs | tlania-email_admin 5.0.0.30 (`3e94229`), tlania-framework 5.0.0.44, tlaniaPBX 2.12.0.33 | tlania-email_admin 5.0.0.30, tlania-framework 5.0.0.46 (`050df9b`), tlaniaPBX 2.12.0.34 (`3cab2a8`) | `heads.txt` (23 lines each) |
| Debian archive | snapshot.debian.org `20261123T160000Z` | same | `iso-out/build.log` "Debian archive" |
| Tlania packages in | 32 | 32 | `iso-out/build.log` "Tlania packages: 32" |
| Closure | 969 files | 969 files | `iso-out/build.log` "closure: 969 files" |
| `packages.tsv` rows | 971 (debian 908, debian-security 31, tlania 32) | 971 (debian 908, debian-security 31, tlania 32) | `iso-out/build.log` "packages.tsv: 971 rows" |
| Pool size | 634M | 634M | `iso-out/build.log` "pool: 971 packages (634M)" |
| netinst inventory | 495 packages | 495 packages | `iso-out/build.log` "netinst-packages.tsv" |
| Base upgrade gate (FX-90) | 7 netinst packages upgraded by safe-upgrade | same | `iso-out/build.log` "base upgrade" |
| Layout gate | 48 passed, 0 failed | 48 passed, 0 failed | `iso-out/build.log` |
| Build time | 507 s (19:59:34 to the last stamp 20:08:01) | 538 s (22:08:10 to the last stamp 22:17:08) | `iso-out/build.log` stage stamps |
| Size | 1454243840 bytes | 1454243840 bytes | `iso-out/build.log` "build-iso: ISO … bytes" |
| sha256 | `d77e13b73be13ebb858f528f542a13938cd6cc17768aa800a48fd2394bcfbf5c` | `4c585e4c094a48020a4a30224b6f5c2e8229436d1f7ee504ddc17d4f2fe22a51` | `iso-out/SHA256SUMS` |

The tlania-distro commits above (`9b9faea`, `78d1715`, and the GUI battery source `08dd7ef`)
predate the history rewrite and are not in the current tlania-distro history (plan L164).
Round 7 (`isom8`) has no `runs/` directory: its matrix was never run (plan L143: "Matrix for
round 7 pending"), and round 7b replaced it after the tlaniaPBX 2.12.0.34 rebuild.

Round 7b matrix: `isom9/matrix.sh`, two slots (`isom9/slotA.log`, `isom9/slotB.log`), each run:

```
lab/qemu-iso-install.sh --run-dir runs/<run> --iso iso-out/tlania-0.1.0-alpha.2-amd64.iso \
  --firmware bios|uefi|uefi-sb --cpu host|Nehalem|qemu64 --ssh-port <p> --https-port <p> \
  --cdrom-bus scsi --stages "checks pages funca funcb battery"   # host rows
                   --stages "checks"                              # Nehalem and qemu64 rows
```

(environment: `OVMF_DIR=OVMF_SB_DIR=~/.cache/isom5/ovmf-sb`, pinned tlania-distro, tlaniaPBX and
tlania-security clones; stage lists from the `start` lines of the slot logs). Every
`summary.txt` first line names `cdrom-bus scsi` (18 of 18). Columns as in the earlier rounds;
CPU level is the highest `x86-64-vN (supported, searched)` line of `runs/<run>/cpu-ldso.txt`
(`ld.so --help` in the guest), with the guest check line for the CPU rows.

| Run dir | Firmware | CPU | Install s | First boot s | Stages s | CPU level (guest) | Packages | checks | inventory | pages | func-a | func-b | battery (T6) | Result |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| `isom9/runs/bios-host-1` | bios | host | 460 | 130 | 975 | v3 (v4 not) | 935 | 44/0 | 2/0 | 84/0 | 363/0/0 | 459/0 | 187/0/1 | GREEN |
| `isom9/runs/bios-host-2` | bios | host | 470 | 116 | 966 | v3 (v4 not) | 935 | 44/0 | 2/0 | 84/0 | 363/0/0 | 459/0 | 187/0/1 | GREEN |
| `isom9/runs/bios-nehalem-1` | bios | Nehalem | 481 | 130 | — | v2, v3 not | 935 | 45/0 | 2/0 | — | — | — | — | GREEN |
| `isom9/runs/bios-nehalem-2` | bios | Nehalem | 490 | 115 | — | v2, v3 not | 935 | 45/0 | 2/0 | — | — | — | — | GREEN |
| `isom9/runs/bios-qemu64-1` | bios | qemu64 | 481 | 114 | — | v1 (none above baseline) | 935 | 45/0 | 2/0 | — | — | — | — | GREEN |
| `isom9/runs/bios-qemu64-2` | bios | qemu64 | 490 | 131 | — | v1 (none above baseline) | 935 | 45/0 | 2/0 | — | — | — | — | GREEN |
| `isom9/runs/uefi-host-1` | uefi | host | 470 | 130 | 971 | v3 (v4 not) | 943 | 44/0 | 2/0 | 84/0 | 363/0/0 | 459/0 | 187/0/1 | GREEN |
| `isom9/runs/uefi-host-2` | uefi | host | 471 | 114 | 1056 | v3 (v4 not) | 943 | 44/0 | 2/0 | 84/0 | 363/0/0 | 459/0 | 187/0/1 | GREEN |
| `isom9/runs/uefi-nehalem-1` | uefi | Nehalem | 490 | 130 | — | v2, v3 not | 943 | 45/0 | 2/0 | — | — | — | — | GREEN |
| `isom9/runs/uefi-nehalem-2` | uefi | Nehalem | 500 | 130 | — | v2, v3 not | 943 | 45/0 | 2/0 | — | — | — | — | GREEN |
| `isom9/runs/uefi-qemu64-1` | uefi | qemu64 | 501 | 130 | — | v1 (none above baseline) | 943 | 45/0 | 2/0 | — | — | — | — | GREEN |
| `isom9/runs/uefi-qemu64-2` | uefi | qemu64 | 511 | 130 | — | v1 (none above baseline) | 943 | 45/0 | 2/0 | — | — | — | — | GREEN |
| `isom9/runs/uefisb-host-1` | uefi-sb | host | 460 | 131 | 1052 | v3 (v4 not) | 943 | 44/0 | 2/0 | 84/0 | 363/0/0 | 459/0 | 187/0/1 | GREEN |
| `isom9/runs/uefisb-host-2` | uefi-sb | host | 470 | 130 | 1067 | v3 (v4 not) | 943 | 44/0 | 2/0 | 84/0 | 363/0/0 | 459/0 | 187/0/1 | GREEN |
| `isom9/runs/uefisb-nehalem-1` | uefi-sb | Nehalem | 500 | 131 | — | v2, v3 not | 943 | 45/0 | 2/0 | — | — | — | — | GREEN |
| `isom9/runs/uefisb-nehalem-2` | uefi-sb | Nehalem | 511 | 130 | — | v2, v3 not | 943 | 45/0 | 2/0 | — | — | — | — | GREEN |
| `isom9/runs/uefisb-qemu64-1` | uefi-sb | qemu64 | 512 | 130 | — | v1 (none above baseline) | 943 | 45/0 | 2/0 | — | — | — | — | GREEN |
| `isom9/runs/uefisb-qemu64-2` | uefi-sb | qemu64 | 500 | 130 | — | v1 (none above baseline) | 943 | 45/0 | 2/0 | — | — | — | — | GREEN |

Round 7b: 18 GREEN of 18 (`grep -l 'result GREEN' isom9/runs/*/summary.txt`), every row twice
in a row, no relaunch and no firmware retry: no `install-retry` stamp in any
`runs/*/timings.txt`, no `serial-install-f8-*.log`, and no F8/"untouched"/"retrying" line in any
`runs/<run>.log`. Ranges (`runs/*/timings.txt`): install 460-512 s, first boot 114-131 s, full
stages 966-1067 s. Guest evidence:
- CPU rows: `grep -h 'CPU row\|firmware row uefi-sb' isom9/runs/*/checks.txt | sort | uniq -c`
  gives 6 `PASS: CPU row v2: x86-64-v2 supported, v3 not`, 6 `PASS: CPU row v1: no level above
  the baseline`, 6 `PASS: firmware row uefi-sb: SecureBoot enabled`; the `host` rows run on an
  `Intel(R) Xeon(R) CPU E5-2680 v4` model name (`cpu-ldso.txt`).
- Firmware: the 6 `uefisb-*` summaries read `firmware (guest): SecureBoot enabled`; the 6 plain
  `uefi-*` read `This system doesn't support Secure Boot`; the BIOS rows show F4's `mokutil`
  message with `bios-boot`.
- FX-90/91: all 18 `versions.txt` have `uname -r: 6.12.118+deb13-amd64`, `libkrb5-3
  1.21.3-5+deb13u2 ii` and "every installed package is at the pool version"; all 18
  `checks.txt` have `PASS: nothing installed is older than the medium's pools`; inventory 2/0
  in all 18.
- Packages: 935 (BIOS) and 943 (UEFI), two more than round 6; the name lists differ by exactly
  `libzip5 php8.4-zip`, present only in round 7b (`comm -3` of the sorted names of
  `isom7/runs/bios-host-1/dpkg-query.txt` and `isom9/runs/bios-host-1/dpkg-query.txt`, same
  for `uefi-host-1`).
- FX-96 (F6): `isom9/runs/uefi-host-2/fx89.txt` "upload http 200", the bytes landed in
  `/var/lib/tlania-webmail/temp`, and `/var/log/tlania-webmail/errors.log 1 -> 1 (no new
  lines)` (php-fpm, Apache and tlaniapbx logs: no new lines either).
- Versions (`isom9/runs/uefi-host-1/asterisk-V.txt`, `php-v.txt`, `mariadb-version.txt`,
  `uname-r.txt`): Asterisk 24.0.0, PHP 8.4.28, MariaDB 11.8.9, kernel 6.12.118+deb13-amd64.
- Battery sources: tlaniaPBX `debian13 3cab2a82`, GUI battery from tlania-distro `08dd7ef`
  (6 full-stage `summary.txt`).

F8 study (FX-97, plan L150): the firmware failure behind F1 and F5 (OVMF/shim `Device Error`
reading `\EFI\BOOT\grubx64.efi` from the DVD) happened in 19 of 100 UEFI boots with the ISO on
an emulated AHCI DVD and in 0 of 100 over virtio-scsi (p≈7e-7). With round 7b's 18 runs over
virtio-scsi (0 F8 on BIOS, UEFI and UEFI-SB) that is 0 of 118, and `--cdrom-bus scsi` became the
harness default (plan L164; `docs/installer/README.md` F8). The study's per-boot files are not
under `~/.cache/`; its counts come from the plan Log (L150), not from a run directory here.

## Netinstall (QEMU), 0.1.0~alpha2, Debian snapshot 20261123T160000Z

QEMU replaces the Proxmox lab rows (user decision "QEMU sustituye al lab", L163). Files under
`~/.cache/netinst/` (`logs/run1.log`, `logs/run2.log`, `out-run1-stock-checks/`, `run/out/`,
`run/qemu/base.qcow2` + `base.method`).

- Base: the unmodified `debian-13.8.0-amd64-netinst.iso` (signature by the pinned Debian CD key
  DF9B9C49EAA9298432589D76DA87E80D6294BE9B, then the signed sha512), its `install.amd` kernel
  and initrd, `url=` preseed served by the host; every Debian package from snapshot.debian.org
  at the rc pin (mirror, `trixie-updates`, and `trixie-security` as apt-setup `local0`).
  `run/out/base-sources.txt`: 5 `deb`/`deb-src` lines, all at the pin. Saved as
  `run/qemu/base.qcow2`, `base.method` = `netinst-kernel-initrd-url-preseed;snapshot=20261123T160000Z`.
- Repository: `~/.cache/isom9/pool-in` (the 38 `.deb` of the alpha.2 ISO build, `heads.txt`
  there), copied to `~/.cache/netinst/debs`. There is no local T16.2 aptly tree, so
  `test-netinstall.sh` built its signed test tree from this set: 32 packages (dbgsym excluded),
  keyring rebuilt with the throwaway key, served by the host over HTTP (`10.0.2.2:18420`).

| Step | Run A (stock guest checks) | Run B (base reused) | Source |
|---|---|---|---|
| base install (UEFI, KVM) | 322 s | reused | `timings.txt` "qemu base-install 322s" |
| `tlania-netinstall.sh` run 1 | exit 0, 390 s, "tlania 0.1.0~alpha2, 916 packages installed" | exit 0, 531 s, 916 | `timings.txt` "qemu run-1" |
| run 2 (idempotence) | exit 0, 2 s, "already installed", `dpkg-query -W` identical (916), `/etc/apt` identical | same | `summary.txt` |
| reboot + first boot from the answers file | success, 28 s; answers consumed, markers gone, `inet tlania` loaded | success, 34 s | `summary.txt` |
| GUI (`seam.sh gui`) | 3 checks pass | 3 checks pass | `gui.txt` |
| guest checks | `RESUMEN: PASS=43 FAIL=1` | `RESUMEN: PASS=44 FAIL=0` | `guest-checks.txt` |
| harness | `tests: pass=16 fail=1` | `tests: pass=15 fail=0` | `logs/run*.log` |

The one FAIL of run A is `iso/lib/guest-checks.sh` `pool_check`: "no deb
file:/var/lib/tlania/pool/ source (the medium's pools)". A netinstall guest has no medium, so
the FX-90 rule cannot pass as written. Run B used `GUEST_CHECKS=~/.cache/netinst/guest-checks.netinstall.sh`,
a copy where the same check falls back to the guest's enabled APT sources when
`tlania-netinstall.sources` or `tlania.sources` exists. Result: "nothing installed is older than
the enabled APT sources (netinstall, no medium) (apt: nothing to upgrade from them)". The change
is in `~/.cache/netinst/guest-checks-netinstall.patch`. It is not applied to `iso/lib/guest-checks.sh`
(outside this task's edit surface): until it is, the QEMU netinstall row stays at FAIL=1.

Found on the way: the d-i `apt-setup` 0.198 `91security` generator always writes
`http://HOST/debian-security` and has no path setting. A snapshot security host is a 404, and
that shows a critical "Cannot access repository" dialog that stops the unattended install
(`logs/attempt1-base-console.log`). `netinstall/tests/lib/qemu-preseed.sh` removes security
from `services-select` and adds the snapshot's security archive as `local0`
(`netinstall/tests/qemu_preseed_test.sh`).

## Netinstall (QEMU), earlier run (0.1.0~alpha1, live mirror)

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

Round 6 has 933 (BIOS) and 941 (UEFI), one more than round 5 on both
(`isom7/runs/*/summary.txt` `packages` lines). The name lists differ by exactly one package,
`linux-image-6.12.118+deb13-amd64`, present only in round 6
(`comm -3` of the sorted names of `isom6/runs/bios-host-1/dpkg-query.txt` and
`isom7/runs/bios-host-1/dpkg-query.txt`, same for `uefi-host-1`). The safe-upgrade moves the
`linux-image-amd64` metapackage from 6.12.117-1 to 6.12.118-1, which installs the new kernel
image package beside the netinst's `linux-image-6.12.117+deb13-amd64`; the old image stays
installed (`isom7/runs/bios-host-1/versions.txt`: both `ii`). The four krb5 packages change version,
not name, so they do not change the count. The netinstall comparison below is round 5's.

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

## Proxmox lab (D-L181) — dress rehearsals, not rc evidence

These rows ran on the Proxmox lab after decision D-L181 (plan L181, L183-L185). They are real
hardware, not emulation, and are kept apart from the QEMU rounds above: no number here is
copied from a QEMU run, and no QEMU number is copied here. None of them is rc evidence; they
rehearse the T19.6 lab rows, which are refilled from the rc ISO (see "rc rows" below).

Host CPU: Intel Xeon E5-2643 (v1), no AVX2, so the host is an **x86-64-v2** machine (plan
L181, read-only API check). A VM with CPU type `host` is the real v2 hardware row; `Nehalem`
and `qemu64` are CPU models that Proxmox's KVM presents on that same host.

Harness: `lab/pve-iso-install.sh` (unattended install from the uploaded ISO plus an answers
ISO, offline first boot, guest checks, optional `--stages`, snapshot `installed` when green),
then `pve-battery.sh` for the batteries from the `installed` snapshot (plan L184). Run
directories on the build host:

| Short name | Directory on the build host | What it holds |
|---|---|---|
| lab alpha.2 (VM 202) | `~/.cache/lab19/` | `install-202.log`, `pages-202.log`, `before.jsonl`/`after.jsonl` (inventory) and `run-202/` (`summary.txt`, `timings.txt`, `checks.txt`, `checks-v2.txt`, `stages.txt`, `pages/report.txt`, `dpkg-query.txt`) |
| lab alpha.2 (VM 206, 207) | `~/.cache/lab19b/` | `resume-*.log`, `resume2-*.log`, `post-*.log`, `after.jsonl` and `run-206/`, `run-207/` (same files as `run-202/` without `checks-v2.txt`) |
| lab pre-rc (VM 204, 203) | `~/.cache/lab19c/` | `vm204.log`, `vm203.log`, `inventory-after.json`, `run-204/` (same files, plus `pass-1/`, `pass-2/` of `pve-battery.sh`), `run-203/` (`offline.txt`, `checks-offline.txt`, `offline-apt-*.txt`) |

ISOs:

| ISO | sha256 | Source |
|---|---|---|
| `tlania-0.1.0-alpha.2-amd64.iso` (= round 7b) | `4c585e4c094a48020a4a30224b6f5c2e8229436d1f7ee504ddc17d4f2fe22a51` | `~/.cache/isom9/iso-out/SHA256SUMS`; `~/.cache/lab19/upload.log` "iso upload rc=0" |
| `tlania-0.1.0-alpha.3-lab-only-amd64.iso` (pre-rc, lab only, never published) | `721c5f502da91b8a8237b3a888326bd161b2d1f35913a437c7acf0bf139d2a87` | `~/.cache/prerc/iso-out/lab-only-SHA256SUMS`; same Debian snapshot `20261123T160000Z`, 32 Tlania packages, layout gate "50 passed, 0 failed" (`~/.cache/prerc/iso-out/lab-only-build.log`); `~/.cache/lab19c/upload-iso.log` "UPLOAD-OK" |

Columns: install = `install-start` → `install-end`; first boot = `install-end` →
`firstboot-end` (both from `run-*/timings.txt`, offline); checks = the `RESUMEN` line of
`run-*/checks.txt` (as in `summary.txt`); CPU row = the `ld.so levels` and `CPU row` lines of the
same file; pages = `pages/report.txt`; func-a/func-b from `pve-battery.sh` (`pass-N/summary`);
snapshot = the `snapshot` line of the run's log.

| VMID | Firmware | CPU type | ISO | Install s | First boot s | Packages | checks | CPU row in the guest | pages | func-a | func-b | Snapshot | Result |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 202 | BIOS | `host` (real v2) | alpha.2 | 1051 | 202 | 936 | 44/0; 45/0 in `checks-v2.txt` | `ld.so levels: x86-64-v2`; `PASS: CPU row v2: x86-64-v2 supported, v3 not` (`checks-v2.txt`) | 84/0 | — | — | `installed` (`lab19b/after.jsonl`) | GREEN (rehearsal) |
| 206 | UEFI | `Nehalem` | alpha.2 | 1175 (a) | 1100 (a) | 944 | 45/0 | `ld.so levels: x86-64-v2`; `PASS: CPU row v2: x86-64-v2 supported, v3 not` | 84/0 (b) | — | — | `installed` (`lab19b/post-206.log`) | GREEN (rehearsal) |
| 207 | BIOS | `qemu64` | alpha.2 | 1175 (a) | 1084 (a) | 936 | 45/0 | `ld.so levels:` (empty); `PASS: CPU row v1: no level above the baseline` | 84/0 (b) | — | — | `installed` (`lab19b/post-207.log`) | GREEN (rehearsal) |
| 204 | UEFI | `host` (real v2) | pre-rc lab-only | 1071 | 216 | 944 | 44/0 | `ld.so levels: x86-64-v2` (no `CPU row` check in this run) | 84/0; pass-1 84/0, pass-2 84/0 | pass-1 363/0/0, pass-2 363/0/0 | pass-1 459/0, pass-2 459/0 | `installed` (`lab19c/vm204.log`) | GREEN install; battery blocked (c) |
| 203 | UEFI | `host` (real v2) | pre-rc lab-only | 1071 | 216 | 946 | 44/0; offline 43/1 (d) | `ld.so levels: x86-64-v2` | — | — | — | skipped (offline result red) | RED (d), fixed by FX-111 |

Sources per row: `~/.cache/lab19/run-202/`, `~/.cache/lab19b/run-206/`,
`~/.cache/lab19b/run-207/`, `~/.cache/lab19c/run-204/` (and `pass-1/`, `pass-2/`),
`~/.cache/lab19c/run-203/`.

- VM 202: the install log ends `BGRUN-EXIT rc=1` after "first boot complete (offline)"
  (`lab19/install-202.log`): the lab script's summary step failed under `set -e`, fixed after this
  run (plan L183); `summary.txt` reads `result GREEN`. `checks.txt` (44/0) predates the `CPU row`
  check; `checks-v2.txt` is the same guest re-checked with it (45/0). Pages ran separately
  (`lab19/pages-202.log`, `RESUMEN: PASS=84 FAIL=0`).
- (a) VM 206 and 207 were installed in parallel and a reboot of the local build host interrupted
  the harness (`lab19b/resume-206.log`, `resume-207.log`: "install already powered off (step 1
  done before the local reboot)"). Both `timings.txt` hold the same `install-end` second and an
  874 s gap before `firstboot-start`, so the install and first boot seconds of these two rows are
  not per-VM measurements; `firstboot-start` → `firstboot-end` is 226 s (206) and 210 s (207).
- (b) The first `pages` stage of VM 206 and 207 returned `stages pages rc=2` with "tar: Esto no
  parece un archivo tar" (`lab19b/resume2-206.log`, `resume2-207.log`), a battery-source copy
  failure of the harness, not a guest result; the re-run passed 84/0 and took the snapshot
  (`lab19b/post-206.log`, `post-207.log`). `summary.txt` of both still carries the first attempt.
- (c) VM 204, two `pve-battery.sh` passes from the `installed` snapshot: pages, func-a and func-b
  green in both (`lab19c/run-204/pass-1/summary`, `pass-2/summary`); the T6 battery stopped at
  `setup=100` with every stage `127` because `apt` refused the unpublished `tlania-13-testing`
  source ("no tiene un fichero de Publicación", one line in each `pass-N/battery.log`). Fixed
  since (plan L185); no stage result exists for these passes.
- (d) VM 203, offline row: with no default route ("offline network: no default route"),
  `apt-get install zerofree` came from the Debian disc pool
  (`file:/var/lib/tlania/pool/debian trixie-tlania-iso`) and `apt-get install tlania-asterisk-dev`
  from the Tlania disc pool (`file:/var/lib/tlania/pool/tlania tlania-13-testing`), both `rc=0`
  (`offline-apt-zerofree.txt`, `offline-apt-tlania-asterisk-dev.txt`); offline checks 43/1, the
  failure `FAIL: service prosody active` (`checks-offline.txt`): prosody crash-looped without
  `/etc/resolv.conf`, FX-111, fixed in tlania-prosody-auth 1.0.12 (plan L185). With the network
  up the same guest passed 44/0 (`checks.txt`).
- Not in these rows: the `journalctl -k` `invalid opcode` count and the `02 03 05 06` stages
  that T19.6 asks for per lab row; they were not recorded in these run directories.

### rc rows (T19.6): `tlania-0.1.0-alpha.3-rc2`

The T19.6 rows come from the rc2 ISO built from zero (T19.1b), each from its own run directory,
never from the rows above or from a QEMU row. ISO `tlania-0.1.0-alpha.3-rc2-lab-only-amd64.iso`,
sha256 `eb8e6dd6ddb6f4a04d31bfa8ca02549eeb9577ee15c6e66be922085174682e67` (from-zero run-1,
uploaded to the lab ISO storage with the checksum verified by Proxmox, `t19.1b/iso-installed.txt`;
the ISO of each lab install is named in `lab-logs/install-<VMID>.log`). Test sources of every
battery: `tests-ref tlania-0.1.0-alpha.3-rc2` (tlania-distro `a43b0f7`, tlaniaPBX `b8e185d`,
tlania-security `9170da3`).

Evidence root: `~/tlania-lab/d13/runs/rc2/` on the build host; every path below is relative to
it. Columns as in the rehearsal table above; `invalid opcode` = the `no 'invalid opcode' trap in
the kernel log` check of `checks.txt`; stages and battery = the summary lines of `stages.txt`
(per-stage `RESUMEN` lines of `battery.log`: 02 register, 03 call/CDR/recording, 05 telephony,
06 transport); battery = `vm.sh` with the stages listed, T6 = stage 11.

**Lab rows (real hardware, Proxmox).** Host CPU as stated above: Intel Xeon E5-2643 (v1), no
AVX2, an **x86-64-v2** machine. CPU type `host` passes that CPU through; `Nehalem` and `qemu64`
are CPU models that Proxmox's KVM presents on the same host.

| VMID | Firmware | CPU type | ISO | Install s | First boot s | Packages | checks | CPU row in the guest | `invalid opcode` | pages | stages `02 03 05 06` | battery | Snapshot | Result | Evidence |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 206 | UEFI | `host` (real v2) | rc2 | 1856 | 263 | 944 | 44/0 | `ld.so levels: x86-64-v2` (no `CPU row` check on `host`) | PASS (0 traps) | 84/0 | 5/0/0, 3/0/0, 28/0/0, 13/0/0 | `setup 00 01 02 03 04 05 06 11 10 09` PASS: 04 2/0/0, T6 187/0/1, 10 4/0/0, every stage exit 0 | `installed` | GREEN | `t19.6/vm206-uefi-host/` |
| 207 | UEFI | `Nehalem` | rc2 | 1916 | 273 | 944 | 45/0 | `ld.so levels: x86-64-v2`; `PASS: CPU row v2: x86-64-v2 supported, v3 not` | PASS (0 traps) | 84/0 | 5/0/0, 3/0/0, 28/0/0, 13/0/0 | `setup 00 01 02 03 04 05 06 11 10 09` PASS: 04 2/0/0, T6 187/0/1, 10 4/0/0, every stage exit 0 | `installed` | GREEN | `t19.6/vm207-uefi-nehalem/` |
| 208 | BIOS | `qemu64` | rc2 | 1896 | 266 | 936 | 45/0 | `ld.so levels:` (empty); `PASS: CPU row v1: no level above the baseline` | PASS (0 traps) | 84/0 | 5/0/0, 3/0/0, 28/0/0, 13/0/0 | `setup 00 01 02 03 04 05 06 11 10 09` PASS: 04 2/0/0, T6 187/0/1, 10 4/0/0, every stage exit 0 | `installed` | GREEN | `t19.6/vm208-bios-qemu64/` |
| 202 | BIOS | `host` (real v2) | rc2 | 1815 | 250 | 936 | 44/0 | `ld.so levels: x86-64-v2` (no `CPU row` check on `host`) | PASS (0 traps) | — (a) | — (a) | — (a) | `installed` | GREEN | `t19.6/vm202-bios-host/` |

- (a) VM 202 is the BIOS `host` install row (install, first boot and guest checks only, from
  `summary.txt`); its batteries are T19.2's, from the same `installed` snapshot, and are not
  repeated in this table.
- Every lab row: `PASS: service asterisk active` in `checks.txt`, so Asterisk runs on all three
  CPU types with no illegal-instruction trap.

**QEMU row (emulated, local build host).** Not the lab: a local QEMU guest (`summary.txt`
"local qemu firmware uefi cpu qemu64"), like the rounds above, from the rc2 ISO (inventory
against `lab-only-packages.tsv` + `lab-only-netinst-packages.tsv`, `RESUMEN: PASS=2 FAIL=0`; the
run directory does not record the ISO file name).

| Run dir | Firmware | CPU | Install s | First boot s | Packages | checks | CPU row in the guest | `invalid opcode` | pages | stages `02 03 05 06` | battery | Result | Evidence |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| `qemu-uefi-qemu64` | UEFI (no Secure Boot) | `qemu64` | 501 | 130 | 943 | 45/0 | `ld.so levels:` (empty); `PASS: CPU row v1: no level above the baseline` | PASS (0 traps) | 84/0 | 5/0/0, 3/0/0, 28/0/0, 13/0/0 | `setup 00 01 02 03 04 05 06` PASS: 04 2/0/0, every stage exit 0 (stages 11 10 09 not run) | GREEN | `t19.6/qemu-uefi-qemu64/` |

Works on x86-64-v1 and x86-64-v2: v1 by the `qemu64` rows (lab VM 208 and the local QEMU row,
`CPU row v1`), v2 by the `Nehalem` row (VM 207, `CPU row v2`, v3 not) and the real v2 host (VMs 206
and 202, `ld.so levels: x86-64-v2`), each with the install GREEN, guest checks FAIL=0 and, on the
three lab CPU types, pages and the full battery green.

Check: `tools/release/rc-evidence.sh --tag tlania-0.1.0-alpha.3-rc2 ~/tlania-lab/d13/runs/rc2`
line 9 `T19.6: PASS (4 lab row(s), 1 QEMU row(s), all GREEN, no copied row)`.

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

**F2 — the ISO's security updates were not installed (FX-90); resolved in round 6.** Every round 5 guest kept
`libkrb5-3 1.21.3-5+deb13u1` and kernel `linux-image-amd64 6.12.117-1` from the netinst, while the
pool carries `1.21.3-5+deb13u2` and `6.12.118-1` from debian-security (`isom6/runs/bios-host-1/dpkg-query.txt`
and `isom6/runs/uefi-host-1/dpkg-query.txt` against `isom6/iso-out/packages.tsv`). Five
packages differ: `libgssapi-krb5-2 libk5crypto3 libkrb5-3 libkrb5support0` (+deb13u1 vs
+deb13u2) and `linux-image-amd64` (6.12.117-1 vs 6.12.118-1)
(`join` of the guest's name/version with `packages.tsv`, version mismatch only). Cause: the
round 5 preseed has `pkgsel/upgrade select none`. Fixed in tlania-distro `9d017ff` (installs run
a safe-upgrade from the disc pools; the build stops when a base package would stay older); that
fix is not in the round 4 or round 5 ISO. **Round 6 (`d22b41a`, which contains `9d017ff`) proves
it in real installs:** the build ran the base upgrade gate ("7 netinst package(s) upgraded to the
pool version by safe-upgrade", `isom7/iso-out/build.log`); all 18 guests run kernel
`6.12.118+deb13-amd64` (`uname -r` line of `isom7/runs/*/versions.txt`, 18 of 18) and have
`libkrb5-3 1.21.3-5+deb13u2` (same files, 18 of 18; `libgssapi-krb5-2 libk5crypto3
libkrb5support0` at +deb13u2 too); the install log line "every installed package is at the pool
version (nothing to upgrade from the pool)" is in all 18 `versions.txt`; the guest check
`PASS: nothing installed is older than the medium's pools` is in all 18 `checks.txt`; and the
inventory (FX-91) is `RESUMEN: PASS=2 FAIL=0` in all 18 `inventory.txt`. The `uefisb-*` rows boot
the pool kernel with SecureBoot enabled (`summary.txt`, `secureboot.txt`).

**F3 — run not started without the OVMF directory (`isom5/runs/uefi-qemu64-0-ovmfdir`).** The
harness refused: "uefi needs Debian's OVMF (OVMF_CODE_4M.fd, OVMF_VARS_4M.fd) in OVMF_DIR or
OVMF_SB_DIR filled by iso/fetch-ovmf.sh" (`isom5/runs/uefi-qemu64-0-ovmfdir.log`, `BGRUN-EXIT
rc=1`). Launch error, no guest booted; the row ran as `isom5/runs/uefi-qemu64-1`.

**F4 — BIOS guests report a missing `mokutil`.** The `firmware (guest)` line of every BIOS
`summary.txt` reads `bash: línea 1: mokutil: orden no encontrada bios-boot` (6 round 6, 6 round 5 and 3
round 4 BIOS runs): `mokutil` is only pulled in with shim on UEFI (package list above). The row
still passes (`bios-boot`); the message is harness noise, not a guest defect.

**F5 — firmware did not start the installer once (`isom7/runs/uefisb-host-2`).** Same symptom as
F1: "install: disk untouched after 300 s (firmware did not start the installer), retrying once"
(`isom7/runs/uefisb-host-2.log`; `timings.txt` install-start 18:05:23, install-retry 18:10:23
"firmware never started the installer", install-end 18:18:24 UTC). Unlike F1 the retry
installed, and the run went GREEN without a relaunch. Not seen on the other 17 round 6 runs.

**F6 — webmail `php-zip` errors on attachment upload (`isom7/runs/uefi-host-2/fx89.txt`, FX-96).**
The FX-89 probe uploaded an attachment through webmail successfully ("upload http 200", the bytes
landed in `/var/lib/tlania-webmail/temp`), but `/var/log/tlania-webmail/errors.log` gained 3 lines
"PHP Error: php-zip extension is required for the zipdownload plugin" (same file, "3 -> 6 NEW
LINES"). This is FX-96, fixed in tlania-email-admin 5.0.0.30, after this ISO (round 6 ships
5.0.0.29, `isom7/heads.txt`). Resolved in round 7b (5.0.0.30, `isom9/heads.txt`): the same
probe leaves `errors.log` at "1 -> 1 (no new lines)" (`isom9/runs/uefi-host-2/fx89.txt`), and
every round 7b guest has `php8.4-zip` and `libzip5` (section Round 7 / 7b).

## Not yet measured

- Lab rows (real x86-64-v2 hardware) on the rc ISO: measured on rc2 (section "rc rows (T19.6)"),
  except the attended console install below.
- The attended console install on the current ISO: not run in rounds 4 to 7b nor in the lab.
- The rc ISO rebuilt after the history rewrite and the key UID change (plan L164): round 7b
  predates both.
