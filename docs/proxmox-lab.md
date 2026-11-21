# Proxmox test lab (192.168.100.200)

Install-test harness for Tlania ISOs on a Proxmox VE host, prepared 2026-11-21 at the
user's request. It complements (does not replace) the local QEMU boot tests
(`iso/test-install.sh`, D8) and the `.105` VM battery — release-evidence rules stay
those of the tlania-distro plan.

> **⚠️ Hardware limit (measured 2026-11-21)**: the host CPU (Xeon E5-2643 v1) is
> x86-64-v2; Tlania/AlmaLinux 10 requires x86-64-v3, so **Tlania guests cannot boot on
> this host** (glibc aborts: `CPU does not support x86-64-v3`). The lab is fully wired
> (API, ISO, template, VM 200, CT 210, Digium passthrough) and becomes usable for Tlania
> once the host gets a v3-capable CPU (drop-in E5-26xx v3/v4) — until then, Tlania
> install tests run on the dev machine's QEMU (D8, `-cpu host`), which is v3-capable.
> NOTE: a PENDING user proposal to rebase Tlania on Debian 13 + Asterisk 23 (v2-compatible)
> would remove this limitation and make the lab immediately usable — see
> `tlania-distro/docs/debian13-asterisk23-proposal.md` and stop-point U6 in the plan.

## Host facts

| Item | Value |
|---|---|
| Host | `192.168.100.200`, node `pve`, PVE 9.2 standalone (16 cores / 330 GB RAM) |
| API | `https://192.168.100.200:8006/api2/json/` |
| API auth | token-only user `claude@pve!claude-code` (privsep=1, role Administrator on `/`) |
| Token secret | `~/tlania-lab/pve-api-token` (0600, outside every repo) |
| SSH | `pve_ssh "<cmd>"` helper from `~/tlania-lab/pve.env` (sshpass -e; password `~/tlania-lab/pve-sshpass`, 0600); dedicated key + `ssh pve-lab` alias = optional human one-liner |
| Disk storage | `storage_ssd` · ISO/template storage `storage_isos` · bridge `vmbr0` |

## Ready assets

- ISO: `storage_isos:iso/tlania-0.1.0-alpha.1-x86_64.iso` (upload newer builds with the API
  upload recipe in automation-recipes §4).
- LXC template: `storage_isos:vztmpl/almalinux-10-default_20250930_amd64.tar.xz`.
- Test VM `200` `tlania-test-01`: q35, UEFI (`efidisk0` pre-enrolled-keys=0), 2 vCPU / 4 GB /
  20 GB, Tlania ISO in IDE CD-ROM — stopped, boots the installer (boot smoke passed).
- Test CT `210` `tlania-ct-test`: AlmaLinux 10 template, unprivileged, 2 vCPU / 2 GB / 8 GB,
  `features: nesting=1` (required — Alma 10 ships systemd 257, which cannot boot an
  unprivileged LXC without nesting).

## Digium TDM410 passthrough (added 2026-11-21)

Card: **Digium Wildcard TDM410** (4 analog ports) `d161:8005` rev 11 at PCI `0000:25:04.0` —
bound to `vfio-pci` on the host (live + persistent, host never loads dahdi) and assigned to
VM 200 (`hostpci0=0000:25:04.0,pcie=1`). Full guide with the in-VM DAHDI path:
`/home/desarrollo/github/proxmox/docs/digium-passthrough.md`. Key caveat for hardware tests:
the current `tlania-asterisk` RPM is built **without** dahdi (`chan_dahdi`) — building dahdi
3.4.0 for the EL10 kernel needs the patched asset `PBX/assets/dahdi-3.4.0-modern-kernels/`.

## How it plugs into the tlania-distro plan

- **T9.8 ISO install reruns**: start VM 200 (`POST .../qemu/200/status/start`), watch via
  noVNC or poll status, then record the result as the phase-file evidence line (mirroring the
  `$TLANIA_LAB/iso/test-runs/<ts>-<fw>/summary.txt` convention).
- **Phase 10 fresh-install tests (T10.7 "second machine")**: create VMs `201–249` with the
  recipes (sizing precedent: 2 vCPU / 4 GB / 20 GB, q35, bios|uefi|uefi-sb).
- Recipes (create VM/CT, upload ISO, snapshot, rollback, guest exec, async task polling):
  `/home/desarrollo/github/proxmox/docs/automation-recipes.md`.
- Session bootstrap + guardrails: read `/home/desarrollo/github/proxmox/CLAUDE.md` first;
  bootstrap in `docs/integration-claude-code.md` (`source ~/tlania-lab/pve.env`,
  `pve_api_check`).
- Async task polling gotcha: pass the **raw UPID** in the tasks URL (do not percent-encode it);
  see the polling example in `docs/api-access.md`.

## Hard rules (enforced by the proxmox workspace CLAUDE.md)

1. Test VMIDs `200–249` only; never touch VMs `100–109` or CTs `9000–9001`.
2. Untouchables: prod PBX `172.16.20.1` and gateway `172.16.20.160`. The former reference VM is
   retired (user, 2026-11-21: nothing points at it any more): never contact it; every test target
   is new infrastructure created in this lab.
3. Secrets never in repos/argv/logs/commits (gitleaks); access only via the
   `pve_auth_header` / `pve_ssh` helpers; no `sshpass -p` inline.
4. Destructive operations only on resources the session created; report every cleanup.
