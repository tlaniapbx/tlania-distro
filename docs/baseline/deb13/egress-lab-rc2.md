# DNS egress of an installed rc2 guest during the battery (T19.3)

- Release candidate: tag `tlania-0.1.0-alpha.3-rc2`; ISO `tlania-0.1.0-alpha.3-rc2-lab-only-amd64.iso`,
  sha256 `eb8e6dd6ddb6f4a04d31bfa8ca02549eeb9577ee15c6e66be922085174682e67` (from-zero run-1,
  checksum verified by Proxmox on upload; `t19.1b/iso-installed.txt`)
- Guest: VM 204 (UEFI, CPU type `host`), installed unattended from that ISO (`lab-logs/install-204.log`,
  `t19.3/install-204/summary.txt`: checks `RESUMEN: PASS=44 FAIL=0`, result GREEN), captured from the
  snapshot `installed` on 2026-11-28T08:14:05Z
- Tool: `lab/pve-egress.sh` (the T3.13 method) with the allow list `lab/egress-allow-t19.3.txt`;
  test sources `tests-ref tlania-0.1.0-alpha.3-rc2` (tlania-distro `a43b0f7`, tlaniaPBX `b8e185d`,
  tlania-security `9170da3`)
- PSTN=0. Evidence root: `~/tlania-lab/d13/runs/rc2/` (on the build host, not in this repository);
  files below are relative to it. Addresses and the guest's own host name are not written here.

## Suites run during the capture

From `t19.3/egress.txt` (suites `pages funca funcb battery`, battery stages
`setup 00 01 02 03 04 05 06 11 10 09`):

| Suite | Summary line | Verdict |
|---|---|---|
| Pages | `RESUMEN: PASS=84 FAIL=0` | PASS |
| Functional A | `RESUMEN: PASS=363 FAIL=0 SKIP=0` | PASS |
| Functional B | `RESUMEN: PASS=459 FAIL=0` | PASS |
| Battery (`vm.sh`) | `== T6 RESULT: PASS=187 FAIL=0 SKIP=1`, stage 10 `RESUMEN PASS=4 FAIL=0 SKIP=0`, every stage exit code 0 | PASS (`battery GREEN`) |

## Control query

The capture sends a query for a name that cannot exist before the suites start and another after
they end; both must be seen, which proves the capture was listening for the whole battery:

- `start.tlania-egress-control.invalid` — seen (`control start ... seen`)
- `end.tlania-egress-control.invalid` — seen (`control end ... seen`)

## Counts

| Count | Value | Source |
|---|---|---|
| Queries captured (control queries included) | 31 | `queries 31` (`t19.3/egress.txt`); 31 query lines in `t19.3/egress-204/dns-capture.txt` |
| Queries for `issabel.*` (any name containing `issabel`) | 0 | `grep -ci issabel t19.3/egress-204/dns-capture.txt` → 0 |
| Names outside the allow list | 0 | `outside 0`, `result PASS` (`t19.3/egress.txt`) |
| Private reverse lookups | 0 | `local-reverse 0` (`t19.3/egress.txt`) |

## Names queried

Every distinct name of `t19.3/egress-204/dns-names.txt`, with the classification of
`t19.3/egress-204/dns-check.txt` and the query types counted from `dns-capture.txt`:

| Name | Queries | Classification | Allow-list entry |
|---|---|---|---|
| `start.tlania-egress-control.invalid` | 1 A | control | — (classified by the tool) |
| `end.tlania-egress-control.invalid` | 1 A | control | — (classified by the tool) |
| `<own host name>` | 7 AAAA | own host | — (classified by the tool) |
| `<own host name>.localdomain` | 4 AAAA | own host | — (classified by the tool) |
| `_http._tcp.deb.debian.org` | 3 SRV | allowed | `deb.debian.org` (Debian mirror; SRV prefix stripped) |
| `_http._tcp.security.debian.org` | 2 SRV | allowed | `security.debian.org` (Debian security; SRV prefix stripped) |
| `debian.map.fastlydns.net` | 5 A, 5 AAAA | allowed | `debian.map.fastlydns.net` (CDN target of `deb.debian.org`) |
| `_https._tcp.tlaniapbx.github.io` | 1 SRV | allowed | `tlaniapbx.github.io` (Tlania repository; SRV prefix stripped) |
| `tlaniapbx.github.io` | 1 A, 1 AAAA | allowed | `tlaniapbx.github.io` (Tlania repository) |

Total: 31 queries (2 control, 11 own host, 18 Debian mirrors and the Tlania repository).
The allow-list entry `*.debian.pool.ntp.org` was not queried in this run.

## Verdict

PASS: during the full battery the installed guest queried only the Debian mirrors, the Debian
security archive and the Tlania repository (the apt sources of the installed system), plus its own
host name; 0 queries for `issabel.*` or any other third party; the control queries prove the
capture was running. This file replaces the `egress-lab-rc1.md` the plan named for rc1: the rc1
T19.3 row was red (FX-133) and rc2 supersedes it.
