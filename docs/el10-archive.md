# The AlmaLinux 10 / RPM line (plan v2) — archive note

Frozen 2026-11-21 by decision D22 (base Debian 13 + Asterisk 24 LTS). Nothing here is continued; everything is recoverable from the tags below.

## Tags

| Tag | Where | What it points at |
|---|---|---|
| `el10-final` | 19 component repos (head of branch `tlania`), `tlania-asterisk`, `tlania-release` (head of `main`), `tlania-distro` (commit before plan v3) | renamed code with RPM specs, `el10.yml` CI, SELinux policy, kickstart ISO scripts |
| `el10-bridge-final` | 15 component repos (branch `issabel-bridge`), `tlania-distro` (branch `bridge-tests`) | bridge release of the `issabel-*` packages and its test harness (T7.2) |
| `pre-rename`, `pre-rename-packaged` | component repos | inputs of the rename (plan v2 checkpoints) |

## What the line reached

- RPM CI (`.github/workflows/el10.yml`, AlmaLinux 10, PHP AppStream 8.4 and Remi 8.5) green on the head of `tlania` in all 19 component repos.
- `tlania-asterisk` 24.0.0 RPMs, `tlania-release` 0.1.0-0.1.alpha1 (testing channel only, D21).
- ISO `tlania-0.1.0-alpha.1-x86_64.iso` (kickstart, 1.89 GiB) installed on BIOS, UEFI and Secure Boot in QEMU; the automated install test (T9.8) was not green twice: bug F1 was fixed afterwards and the rerun was never made. A copy of that ISO is in the Proxmox lab ISO storage; it is the EL10 source image for the migration tests of Phase 18. It needs an x86-64-v3 CPU.
- Bridge release built and tested in containers (obsoletion scenario green); its independent verification was never run.
- Not done: phases 7 (rest), 8 (release workflow), 10 (validation on the reference VM).

## Rebuilding something from this line

`git checkout el10-final` in the repo, then `.github/ci/el10.sh` inside an `almalinux:10` container (see `docs/installer/README.md` at that tag for the ISO). The lab build outputs were deleted; only the tags and the ISO copy remain.

## Reused by plan v3

The rename, all PHP/JS code, the test logic and gates, the artwork and licensing clean-up, the signing key (if it passes apt 3.0/sqv), the QEMU install-test harness, the first-boot contract, the backup logic of `tlania-migrate-from-issabel --prepare` (base of `tlania-export`).
