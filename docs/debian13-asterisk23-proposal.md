# Proposal: rebase Tlania on Debian 13 + Asterisk 23 (PENDING USER DECISION)

Status: **DECIDED 2026-11-21 (plan log L23, decision D22): Debian 13 + Asterisk 24 LTS** (24, not 23: Asterisk 23 is a standard release, security-fix-only since 2026-10-15, EOL 2027-10-15). The plan is in `odd/tasks/tlania-distro.md` (plan v3, phases 13-19); research in `docs/debian/`. Correction to open question 4 below: E5-26xx v3/v4 CPUs use socket LGA2011-3 and are not drop-in for an E5-2643 v1 board (from memory, not re-verified). The text below is the original proposal, kept as the record.

Original status: proposal recorded 2026-11-21 — NOT decided. Registered in the plan log (L22)
and as stop-point U6 in `odd/tasks/tlania-distro/START-HERE.md`. The user raised it while
reviewing the Proxmox lab findings ("usar otra distro como base", "el cambio de distro base
para debian 13 y asteris 23"). Nothing in the plan's established decisions (D9/D17/D20-D21,
phases 0-11) changes until the user picks.

## Motivation (real and verified)

- The Proxmox lab host (192.168.100.200) has a **x86-64-v2 CPU** (Xeon E5-2643 v1).
  **AlmaLinux 10 requires x86-64-v3** — no Tlania/Alma 10 guest can boot there (measured:
  glibc aborts at init). **Debian 13 runs fine on v2 hardware** — the PVE host itself is
  Debian 13, and the `debian-13` LXC template is already downloaded in the lab. A Debian 13
  base would make the Proxmox lab usable for Tlania without touching hardware.

## What the change means

| Area | Current (Alma 10 + Asterisk 24 LTS) | Debian 13 + Asterisk 23 |
|---|---|---|
| Packaging | RPM, 19 repos with `*.spec`, CI green (`el10.yml`, `almalinux:10`) | DEB: rewrite packaging for 19 repos (`debhelper`), new CI (`debian:13`) |
| ISO build | `mkksiso` + kickstart (phase 9 done for EL10) | Debian installer (preseed) + `live-build`/`simple-cdd` — phase 9 work redone |
| Asterisk | 24 LTS, EOL 2031 (D-plan), built from source RPM | 23 — ⚠️ **verify**: standard (non-LTS) release, likely already at/near EOL in this timeframe; Debian 13's `asterisk` package version + headers must be checked, or build from source |
| PHP stack | AppStream 8.4 / Remi 8.5 (D9) | Debian PHP packages (verify 8.4/8.5 availability; sury repo likely) |
| Init/security | systemd + SELinux (enforcing policies in framework) | systemd + **AppArmor** — SELinux policy work is discarded/replaced |
| Upgrade path from Issabel 5 | RPM → RPM migration (bridge release T7.2 already built) | **Broken**: existing Issabel installs are RPM/CentOS-7; a deb-based Tlania cannot upgrade them in place — fresh-install + data migration only |
| File paths/product | `/etc/tlania.conf`, `/usr/share/tlania`, `tlania-*` services | Mostly unchanged (paths are distro-neutral); unit locations similar |

## What survives vs what is discarded

- **Survives**: the Phase 6 rename (code, names, readers), PHP modernization work, the docker
  test stack (rebase images to `debian:13`), framework/tlaniaPBX source code, test batteries
  (logic), docs/baseline logic, gitleaks/CI hygiene conventions.
- **Discarded or redone**: all 19 RPM specs, the EL10 CI workflows, the phase-9 ISO/kickstart
  work (T9.x), the issabel-bridge release (T7.2) as an upgrade artifact, SELinux policy work
  (T2.x), the `.105` VM baseline specifics tied to Alma/RPM.

## Open questions to answer BEFORE deciding

1. **Asterisk 23 support window** — check asterisk.org: if 23 is a standard release already
   past/at EOL, this point alone favors staying on 24 LTS (or taking 23 knowingly).
2. Debian 13 availability: `asterisk` package version, PHP 8.4/8.5, MariaDB 11.8 (D-spec).
3. Strategic: does Tlania need to upgrade existing Issabel 5 (RPM) installs in place, or is
   fresh-install + data migration acceptable? This decides how much of T7.2/T7.x survives.
4. Hardware alternative (cheaper than a rebase): drop-in CPU **E5-26xx v3/v4** (same
   LGA2011 socket) makes the current Alma 10 lab fully usable — compare costs.
5. Interim option (no rebase): validate the Digium/DAHDI/Asterisk path now on a v2-capable
   **Ubuntu 24.04** guest in the Proxmox lab (ISO already in `storage_isos`), while Tlania
   install tests run on the dev machine's QEMU (`-cpu host`, v3-capable — verified).

## Relation to the lab (already wired)

The lab needs **no changes** for either outcome: API/SSH automation, VM 200, ISO/template
storage and the Digium passthrough (mapping `tlania-tdm410`) are distro-agnostic. If Debian
13 is chosen, the existing `debian-13-standard` LXC template and the ISO upload recipe make
the lab immediately usable; if Alma 10 stays, the host needs a v3 CPU for Tlania guests.
