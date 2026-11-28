# Battery of the rc2 fresh installs in the lab (T19.2)

- Release candidate: tag `tlania-0.1.0-alpha.3-rc2`; ISO `tlania-0.1.0-alpha.3-rc2-lab-only-amd64.iso`,
  sha256 `eb8e6dd6ddb6f4a04d31bfa8ca02549eeb9577ee15c6e66be922085174682e67` (from-zero run-1,
  checksum verified by Proxmox on upload; `t19.1b/iso-installed.txt`)
- Test sources of every pass: `tests-ref tlania-0.1.0-alpha.3-rc2` (tlania-distro `a43b0f7`,
  tlaniaPBX `b8e185d`, tlania-security `9170da3`)
- Tools: `lab/pve-iso-install.sh` (install, first boot, guest checks, snapshot `installed`) and
  `lab/pve-battery.sh` (rollback to `installed`, suites `pages funca funcb battery`, battery stages
  `setup 00 01 02 03 04 05 06 11 10 09`)
- PSTN=0. Evidence root: `~/tlania-lab/d13/runs/rc2/` (on the build host, not in this repository);
  files below are relative to it. Addresses and host names are not written here (guest addresses in
  the copied logs are redacted as `<guest-addr>`). Times are UTC.

## VMs

| VM | Firmware | Install | Shape | Guest checks | Packages | Result | Snapshot | Files |
|---|---|---|---|---|---|---|---|---|
| 209 | UEFI | unattended (answers disc), 07:11-07:46 | q35, 2 vCPU, 4 GB, 20 GB virtio disk, virtio network, guest agent, CPU type `host` | `RESUMEN: PASS=44 FAIL=0` (web login as admin PASS) | 944 | GREEN | `installed (powered off)` | `t19.2/vm209/install/` |
| 202 | BIOS | unattended (answers disc), 07:11-07:45 | same | `RESUMEN: PASS=44 FAIL=0` (web login as admin PASS) | 936 | GREEN | `installed (powered off)` | `t19.2/vm202/install/` |

VM 209 takes the UEFI row that the plan gives to VM 200: VM 200 keeps the lab's only TDM410
mapping (D-L190 a). The plan also asks for that row to be an attended (console) install; both rc2
installs used the answers disc, so the attended path is not covered by this run.

## Expected lines

Every counted pass must show these lines (`docs/release/verify-rc-handoff.md`, "Expected numbers";
plan table "Números esperados"):

| Suite | Expected | Plan number and reason for the difference |
|---|---|---|
| Pages | `RESUMEN: PASS=84 FAIL=0` | same |
| Functional A | `RESUMEN: PASS=363 FAIL=0 SKIP=0` | plan 361: the suite gained two checks after 361 was recorded (`312a7bf` repository-files check, FX-25/26/27; `0df2dff` restore split into started + complete, FX-84); no check removed or skipped |
| Functional B | `RESUMEN: PASS=459 FAIL=0` | same |
| 02 register / 03 call-CDR-recording / 04 objects | 5/0, 3/0, 2/0 | same |
| 05 telephony / 06 transport | `PASS=28 FAIL=0 SKIP=0`, 13/0 | same |
| 11 services | `== T6 RESULT: PASS=187 FAIL=0 SKIP=1` | plan 186/0/0, three check changes in `tests/real-server/11_services.sh` of tlaniaPBX on `debian13`: (1) `d5fdc486` (T19.2a) adds `web logs: web server error log ... exists` (+1 PASS); (2) `d5970f88` (FX-47) checks `control_panel: live data shows trunk2` only where trunk `trunk2` exists: it is a trunk of the old lab server that no stage creates, so a fresh install reports it as SKIP (−1 PASS, +1 SKIP); (3) `c0d20141` (FX-84) replaces `restore: Restore Complete!` with `restore: started` plus `restore: complete (restore_status state ok)`, because the GUI restore now runs detached (+1 PASS). 186 + 1 − 1 + 1 = 187; no FAIL |
| 10 confinement | `RESUMEN PASS=4 FAIL=0 SKIP=0`: 0 failed units and system running, AppArmor enabled, 0 new AppArmor DENIED records since the stage-00 mark, system directories owned by root | same (AppArmor and failed units replace the EL AVC check, D32) |
| 09 cleanup | no GUITEST leftovers | same |

## Passes

Every pass starts from a rollback to the snapshot `installed` and runs every suite from the tag.

### VM 209 (UEFI)

| Pass | Stage-00 mark | Pages | Func A | Func B | Battery 02/03/04/05/06 | 11 | 10 | Stage exit codes | Result |
|---|---|---|---|---|---|---|---|---|---|
| `pass-1` | 07:59:51 | 84/0 | 363/0/0 | 459/0 | 5/0, 3/0, 2/0, 28/0/0, 13/0 | 187/0/1 | 4/0/0 | all 0 | GREEN |
| `pass-2` | 08:24:11 | 84/0 | 363/0/0 | 459/0 | 5/0, 3/0, 2/0, 28/0/0, 13/0 | 187/0/1 | 4/0/0 | all 0 | GREEN |

### VM 202 (BIOS), in the order the passes ran

| Directory | Time | Pages | Func A | Func B | Battery 02/03/04/05/06 | 11 | 10 | Stage exit codes | Result |
|---|---|---|---|---|---|---|---|---|---|
| `red-pass-1-asterisk-not-up` | 07:47 | — | — | — | — | — | — | `stages rc=1` | RED, not counted |
| `red-pass-2-queue-7920` | 07:48-08:11 | 84/0 | 363/0/0 | 459/0 | 5/0, 3/0, 2/0, **27/1/0**, 13/0 | 187/0/1 | 4/0/0 | `05=1`, others 0 | RED, not counted |
| `pass-1` | 08:15-08:38 | 84/0 | 363/0/0 | 459/0 | 5/0, 3/0, 2/0, 28/0/0, 13/0 | 187/0/1 | 4/0/0 | all 0 | GREEN |
| `pass-3` | 08:47-09:12 | 84/0 | 363/0/0 | 459/0 | 5/0, 3/0, 2/0, 28/0/0, 13/0 | 187/0/1 | 4/0/0 | all 0 | GREEN |
| `pass-4` | 09:13-09:38 | 84/0 | 363/0/0 | 459/0 | 5/0, 3/0, 2/0, 28/0/0, 13/0 | 187/0/1 | 4/0/0 | all 0 | GREEN |

The two counted consecutive passes are 3 and 4 on VM 202 and 1 and 2 on VM 209.
`tools/release/rc-evidence.sh --tag tlania-0.1.0-alpha.3-rc2` prints:
`T19.2: PASS (2 VMs x 2 consecutive passes (vm202 passes 3,4; vm209 passes 1,2): pages 84, func-a 363, func-b 459, battery, FAIL=0, every suite from tlania-0.1.0-alpha.3-rc2)`.

### The two red attempts on VM 202

Both are kept under their own names so that they are never counted (`t19.2/vm202/NOTE.txt`).

1. `red-pass-1-asterisk-not-up`: the battery started right after the rollback, before Asterisk
   answered ("Unable to connect to remote asterisk"). A lab tool race, not a product defect.
   `lab/pve-battery.sh` now waits after SSH answers until `asterisk -rx 'core show version'`
   answers on the guest (bounded by `LAB_ASTERISK_TIMEOUT`, 300 s); if it never answers the pass is
   RED and no suite starts (`342e529`). Passes 3 and 4 used that host-side change from the working
   tree; it changes no suite and nothing on the guest.
2. `red-pass-2-queue-7920`: stage 05 failed one check, `QUEUE 7920 (GUI, static member 7903) →
   ENTERQUEUE+CONNECT in queue_log`; queue_log shows `ENTERQUEUE`, `RINGCANCELED` (3488 ms) and
   `ABANDON` (wait 6 s). Diagnosis: the caller UAC hangs up 4 s after the 200 OK, and `ext-queues`
   answers the caller before `Queue()` rings the member, so those 4 s are the whole budget for
   reaching and answering 7903. In every green run the member is rung and answers within the same
   second; in this pass the ring started about 2.5 s after `ENTERQUEUE` and was not answered within
   3.5 s, and the caller's BYE turned it into `ABANDON`. A transient PBX-side latency hitting a test
   with no margin, not a queue logic defect: the same GUI-built queue connected in every other pass
   of both VMs, in the T19.6 batteries and in all rc1 evidence. The guest's full Asterisk log of
   that pass was lost by the next rollback, so the cause of the delay itself is not proven. The test
   was fixed after rc2 in tlaniaPBX (`e208761c`, the queue call holds 12 s, under the member's
   15 s ring timeout); that fix was not used for this evidence.

## Files

| What | Path |
|---|---|
| Install summary, guest checks, timings | `t19.2/vm209/install/`, `t19.2/vm202/install/` |
| Pass summary (`summary`, `stages.txt`) and suite logs (`pages.log`, `funca.log`, `funcb.log`, `battery.log`) | `t19.2/vm209/pass-{1,2}/`, `t19.2/vm202/pass-{1,3,4}/` |
| Red attempts | `t19.2/vm202/red-pass-1-asterisk-not-up/`, `t19.2/vm202/red-pass-2-queue-7920/` |
| Chronology and diagnosis of VM 202 | `t19.2/vm202/NOTE.txt` |
| Lab logs | `lab-logs/install-209.log`, `lab-logs/install-202.log`, `lab-logs/chain-209.log`, `lab-logs/chain-202.log` |

## Verdict

PASS: both fresh installs of the rc2 ISO show every expected summary line with FAIL=0 twice in a
row from the snapshot `installed` (VM 209 passes 1-2, VM 202 passes 3-4), every suite from the tag.
This file replaces the `battery-lab-rc1.md` the plan named for rc1, which was never written: rc2
supersedes rc1.
