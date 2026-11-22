# lab/ — Tlania Proxmox lab and local QEMU scripts

Developer tooling that drives the Proxmox test lab (`192.168.100.200`, rules in
`docs/proxmox-lab.md` and `/home/desarrollo/github/proxmox/CLAUDE.md`) and the
local QEMU guests used as the second environment. Read those rule files before
using anything here. All scripts are English, `bash -euo pipefail`, and share
`lib.sh`.

## Hard rules (from the lab documents, enforced by the scripts)

- Test VMIDs `200–249` only; never touch VMs `100–199` or CTs `9000–9001`.
- Untouchable: the production PBX `172.16.20.1`, the gateway `172.16.20.160`,
  the retired reference VM.
- Guests created by these scripts carry the tag `tlania-test`; lifecycle
  actions on an existing guest need `--force-owned`, so nothing outside this
  tag is ever modified.
- Access data (API token, SSH keys, guest addresses) lives in
  `~/tlania-lab/` outside every repository; secrets never reach argv, logs or
  a commit.
- No PSTN calls, ever, without the user's number and OK.

## Scripts

| Script | Purpose |
|---|---|
| `lib.sh` | shared API helpers (sourced, never run) |
| `build-preseed-iso.sh` | unattended Debian 13 netinst ISO (preseed + lab key) |
| `pve-create-vm.sh` | install a Debian 13 VM from the preseed ISO, snapshot `clean` |
| `pve-create-ct.sh` | create a Debian 13 LXC from the Proxmox template |
| `pve-guest.sh` | lifecycle on an existing guest: `status`, `start`, `stop`, `snapshot`, `rollback`, `exec` (VMs), `destroy` |
| `bootstrap-builder.sh` | turn the clean builder VM (220) into the Debian package builder |
| `qemu-deb13.sh` | local headless Debian 13 guests proving the x86-64-v1/v2 claim |

## The builder VM (T13.2, `bootstrap-builder.sh`)

VM 220 `tl13-builder220` is the machine the whole Tlania build must run on
from zero (S15): Debian 13 minimal installed with `pve-create-vm.sh`, snapshot
`clean` = pristine state, no toolchain.

    lab/pve-guest.sh 220 --force-owned rollback clean
    lab/pve-guest.sh 220 --force-owned start
    lab/bootstrap-builder.sh 220 --force-owned

The bootstrap installs the packaging toolchain (`docker/deb-build` package set
plus the Asterisk `Build-Depends` of `docs/debian/research-2026-11-21.md`)
with apt from the Debian mirrors only — nothing is copied from the dev
machine. It is idempotent; rerunning it installs nothing new. After any build
experiment, restore the pristine state with `rollback clean` + `start`.

Git access to the private `tlaniapbx` repositories is proven (and later
used) without persisting a credential: the token arrives on stdin, is used
once by a transient git credential helper on the guest, and is never written
to the guest disk or its gitconfig:

    printf '%s\n' "$GITHUB_API_KEY" | lab/bootstrap-builder.sh 220 --force-owned git-check

## Local QEMU guests (T13.2, `qemu-deb13.sh`)

The D22 hardware claim (the ISO installs and the system runs on x86-64-v1 and
x86-64-v2 CPUs) is proven locally with the official Debian 13 genericcloud
image: `v1` = `-cpu qemu64`, `v2` = `-cpu Nehalem`. Everything is kept under
`~/tlania-lab/d13/qemu-spike/` (never inside a repository):

    lab/qemu-deb13.sh download        # image + SHA512SUMS (checksum over HTTPS; no detached
                                       #   signature exists for genericcloud), seed ISOs
    lab/qemu-deb13.sh run v2          # fresh overlay guest, headless, 768 MB, ssh 127.0.0.1:22023
    lab/qemu-deb13.sh cpu v2          # CPU model + v1/v2 flags of the running guest
    lab/qemu-deb13.sh hello v1 ../docker/deb-build/out/tlania-hello_5.0.0.1_all.deb
    lab/qemu-deb13.sh stop v2

Guests are throwaways (the overlay is deleted on `stop`), use a throwaway
cloud-init user `spike` with the lab SSH key (no passwords at all), and are
reachable only through user-mode networking on `127.0.0.1` — never bridged
into the lab network. Resources stay modest (1 vCPU, 768 MB) because other
build/install jobs share this host; only qemu processes started by this
script (own pidfiles) are ever signalled.
