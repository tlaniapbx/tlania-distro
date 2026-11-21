# Battery on the untouched reference VM (T0.7, S7)

- VM: <retired reference VM> (AlmaLinux 10, Issabel modernization install, untouched since L9)
- Run: 2026-11-20 23:53 CST (final.sh start) to 2026-11-21 00:06 CST (stage 11 end)
- PSTN=0 (no outbound PSTN call); no repository or VM fix applied; no test rerun (no failure occurred)

## Commands

1. On the VM as root: `cd /root/issabel-install && nohup ./final.sh > final-run-t07.log 2>&1 &`
   (writes `final-start`, `final-audit-mark`, runs `pages_test.sh pages` and `runfunc.sh`)
2. From the dev machine: `cd issabelPBX/tests/real-server && VM=<retired reference VM> PSTN=0 ./vm.sh setup 00 01 02 03 04 05 06 09 10 11`
   (SIPp already built, setup only pushed the stage scripts; exit code 0)
3. AVC count since `final-audit-mark`: `tail -n +$((mark+1)) /var/log/audit/audit.log | grep -c 'type=AVC'`
4. `asterisk -rx 'pjsip show endpoint 7904'`, `systemctl --failed`

## Results

| Suite | Summary line | Expected (L9) | Verdict |
|---|---|---|---|
| Pages (`pages_test.sh`) | `RESUMEN: PASS=84 FAIL=0` | 83/83 | different: +1 page, 0 fail |
| Functional A (`func_a.sh`, rc=0) | `RESUMEN: PASS=354 FAIL=0 SKIP=2` | 360/0 | different: 6 fewer PASS, 2 SKIP, 0 fail |
| Functional B (`func_b.sh`, rc=0) | `RESUMEN: PASS=459 FAIL=0` | 457/0 | different: +2 PASS, 0 fail |
| 02 register | `RESUMEN PASS=5 FAIL=0` | 5 | equal |
| 03 call/CDR/recording | `RESUMEN PASS=3 FAIL=0` | 3 | equal |
| 04 objects | `RESUMEN PASS=2 FAIL=0` | (not listed) | n/a |
| 05 telephony | `RESUMEN PASS=28 FAIL=0 SKIP=0` | 26 | different: +2 PASS, 0 fail |
| 06 transport | `RESUMEN PASS=13 FAIL=0` | 13/13 | equal |
| 09 cleanup | leftovers empty (only 7904 listed, as preserved); trunk2, DID 400, test-echo, route 9_outside preserved | - | ok |
| 10 SELinux | `SELinux Enforcing; new AVC denials: 0`; system directories owned by root: yes | 0 | equal |
| 11 services (T6) | `== T6 RESULT: PASS=148 FAIL=0 SKIP=2` | 171/0 (webmail skip) | different: 23 fewer PASS, 2 SKIP, 0 fail; webmail now runs and passes |

No FAIL in any suite.

### SKIP lines (verbatim)

- func A: `SKIP: conference: live participant (test dialplan 600@test missing)`
- func A: `SKIP: backup_restore: restore (custom sounds hold foreign files)`
- func B (informational lines, not counted as SKIP in RESUMEN): `SKIP: firewall active before the run, activate/deactivate cycle not exercised`, `SKIP: no eth0 interface, port knocking interface test not exercised`
- stage 11: `SKIP: agenda reminder: GUITEST 7901 missing (./vm.sh setup 00 01 first)`
- stage 11: `SKIP: endpoint: GUITEST 7901 missing`

The two stage-11 skips come from the stage order requested (`09` cleanup deletes the GUITEST extensions 7901-7907 before `11` runs); the agenda and endpointconfig2 blocks need 7901. This most likely explains the 171 -> 148 gap (the L9 run presumably ran 11 before 09); not verified by a second run, since nothing failed.

## SELinux

- `final-audit-mark` = 28011; AVC lines after it at 00:06: **0**. No distinct comm/tcontext to list.
- `getenforce`: Enforcing.

## Phone 7904

`pjsip show endpoint 7904` still shows ` Endpoint:  7904/7904  Unavailable  0 of inf`, InAuth `auth7904/7904`, AOR `7904`, transport-udp. Configured; Unavailable is the expected between-registrations state.

## Units and firewall

- `systemctl --failed`: `logrotate.service loaded failed failed Rotate log files` (pre-existing, T0.5; not touched).
- Firewall: Issabel nftables table `inet issabel` loaded (79 lines, `tcp dport 22 accept` present); stage 11 confirmed `nft table identical to before`. `nftables.service` and `firewalld` report inactive (Issabel loads its own table; their state before the run was not captured).
- fail2ban, asterisk, httpd, php-fpm, mariadb: active.

## Comparison against the expected baseline

Not identical. Zero failures everywhere and 0 new AVC denials, but counts differ: pages 84 (83), func A 354+2 SKIP (360), func B 459 (457), stage 05 28 (26), services 148+2 SKIP (171). Equal: register 5, call 3, transport 13/13, SELinux 0.

## Raw outputs

- VM: `/root/issabel-install/final-run-t07.log`, `/root/issabel-install/pages/report.txt`, `/root/issabel-install/func/a.txt`, `/root/issabel-install/func/b.txt` (func/ and pages/ overwritten by this run)
- Dev machine (scratch, not durable): `/tmp/claude-1001/-home-desarrollo-github-PBX/2e135d90-db0d-4d24-9f5d-5e90b8fdf7bd/scratchpad/t07-vmsh.log`

## Rerun of stage 11 in the right order (2026-11-21 00:12, parent)
The first run ran stage `09` (cleanup, removes GUITEST 7901-7907) before `11`, so 2 service checks skipped and 23 fewer ran. Rerun `vm.sh 01 11 09` (PSTN=0): **services PASS=186 FAIL=0 SKIP=0** (webmail now runs; the `FAILURE(not-authorized)` and `LOGIN-REFUSED` lines are the expected negative-auth checks).

## Baseline adopted for later phases (S7)
pages 84/0, func A 354/0 (2 SKIP: conference live participant needs the lab dialplan 600@test; restore of custom sounds skipped because the directory holds non-test files), func B 459/0, register 5/0, call/CDR 3/0, objects 2/0, telephony 28/0, transport 13/13, services 186/0, SELinux 0 new AVC. Differences from L9 (2026-11-19) are test-suite growth (pages +1, B +2, telephony +2, services +15 incl. webmail) and the two A skips; no failure anywhere. Stage order for every later battery: `setup 00 01 02 03 04 05 06 11 10 09`.
