# S-DAHDI: dahdi-dkms on the trixie kernel with the TDM410 (D33)

## Status
**Done 2026-11-21** (partially blocked by lab hardware, see Result). DKMS build on kernel 6.12,
`wctdm24xxp` load and Secure Boot state answered on VM 202; the 4-port scan could not run
because the host firmware blocks VFIO attach of the card (RMRR). D33 confirmed with a caveat
for T19.4. VM 202 was destroyed in the same session (16:56); VM 200 never left `stopped`.

## Question
Does the trixie `dahdi-dkms` build on kernel 6.12, does `wctdm24xxp` load and see the four ports,
and what is the Secure Boot state?

## Method

Ran the exact command list of this spike on 2026-11-21 (VM 202 `tl13-dahdi202`, created with
`lab/pve-create-vm.sh 202 --name tl13-dahdi202`, unattended preseed ISO
`storage_isos:iso/tlania-lab-debian-13.8.0-amd64-netinst-preseed.iso`, same install path as
VM 201; install up in ~480s, snapshot `clean`). Precondition checked first: VM 200 `stopped`.

```bash
lab/pve-guest.sh 200 --force-owned status          # ownership tag check fails on 200 (tags
                                                   # 'test;tlania', pre-tag guest); state verified
                                                   # read-only through the API: stopped
lab/pve-create-vm.sh 202 --name tl13-dahdi202
. lab/lib.sh; lab_init
lab/pve-guest.sh 202 --force-owned shutdown
lab_api_data PUT "/nodes/$LAB_NODE/qemu/202/config" --data-urlencode "hostpci0=mapping=tlania-tdm410,pcie=1"
lab/pve-guest.sh 202 --force-owned start           # FAILED — see Result 3
lab_api_data PUT "/nodes/$LAB_NODE/qemu/202/config" --data-urlencode "delete=hostpci0"
lab/pve-guest.sh 202 --force-owned start           # boots without the card; steps below in the guest
# in the guest (lab/pve-guest.sh 202 --force-owned exec):
#   mokutil --sb-state; lspci -nn
#   apt-get install -y linux-headers-amd64 dahdi-dkms dahdi; dkms status
#   tail /var/lib/dkms/dahdi/3.1.0+git20230717/6.12.117+deb13-amd64/x86_64/log/make.log
#   modprobe wctdm24xxp; lsmod | grep -E 'wctdm|dahdi'; dahdi_hardware; dahdi_scan
lab/pve-guest.sh 202 --force-owned destroy         # done 16:56; VM 200 verified stopped after
```

## Observed output

1. **Kernel / packages**: guest kernel `6.12.117+deb13-amd64`; `dahdi-dkms` and `dahdi-linux`
   `1:3.1.0+git20230717~dfsg-10.1`, `dahdi` `1:3.1.0-2.1`, `linux-headers-amd64` `6.12.117-1`
   (build with GCC 14, pulled in by apt). The Debian package note "patch for 6.11 only" did not
   hold for 6.12.117 — the package builds as shipped.
2. **DKMS build**: `dkms status` → `dahdi/3.1.0+git20230717, 6.12.117+deb13-amd64, x86_64: installed`.
   `make.log` tail: `MODPOST ... Module.symvers` … `# exit code: 0`, elapsed 4m54s. Modules
   installed under `/lib/modules/6.12.117+deb13-amd64/updates/dkms/` (incl. `wctdm24xxp`,
   `dahdi_voicebus`, `oct612x`, oslec echo cancellers).
3. **Card passthrough FAILED on the host** (start with `hostpci0=mapping=tlania-tdm410,pcie=1`):
   task `qmstart` failed — `kvm: -device vfio-pci,host=0000:25:04.0,...: vfio 0000:25:04.0:
   failed to setup container for group 19: Failed to set group container: Invalid argument`.
   Host dmesg (kernel `7.0.14-20-pve`, card bound to `vfio-pci`, group 19):
   `vfio-pci 0000:25:04.0: Firmware has requested this device have a 1:1 IOMMU mapping,
   rejecting configuring the device without a 1:1 mapping. Contact your platform vendor.`
   The HP BIOS declares RMRRs covering the card (and `DMAR: [Firmware Bug]: Your BIOS is broken;
   bad RMRR` for one region). No runtime escape: `vfio_iommu_type1` exposes only
   `allow_unsafe_interrupts`, `disable_hugepages`, `dma_entry_limit`; the rejection is in the
   intel-iommu attach path, kernel-cmdline/BIOS territory. This means the mapping on VM 200 has
   also never actually started with the card. Fixing needs a host kernel patch (ignore-RMRR),
   a DMAR ACPI override, or a BIOS/host change — all out of scope here (reboot would disturb
   running guests 201/211/220). No such attempt was made.
4. **Secure Boot / MOK**: `mokutil --sb-state` → `SecureBoot disabled` / `Platform is in Setup
   Mode` (OVMF, `pre-enrolled-keys=0`, as `lab/pve-create-vm.sh` creates guests without
   `--secure-boot`). The unsigned DKMS module loads without any MOK enrollment.
5. **Module load (without hardware)**: `modprobe wctdm24xxp` rc=0; `lsmod` shows
   `wctdm24xxp 139264 0`, `dahdi_voicebus 90112 1 wctdm24xxp`, `dahdi 286720 2 wctdm24xxp,dahdi_voicebus`.
   `dahdi_hardware` and `dahdi_scan` print nothing (rc=0): correct — no card in the guest, so the
   four-port observation could not be made. No `dahdi_cfg`, no Asterisk, no calls of any kind.

## Result
- **Trixie `dahdi-dkms` 3.1.0 builds and installs on 6.12.117 with GCC 14**: yes (exit 0). The
  upstream-snapshot fallback for the *package* is not needed for the build itself.
- **`wctdm24xxp` loads**: yes, cleanly, with Secure Boot off and no MOK.
- **Four ports visible**: **not answered** — the TDM410 cannot be attached to any VM on this
  host until the RMRR problem is solved (host firmware/kernel, not a Debian/DAHDI issue).
- **Secure Boot state**: disabled / Setup Mode in the lab; MOK enrollment is therefore not part
  of the lab path. On real SB-enabled hardware, DKMS-signed-local modules need MOK (or a distro
  signing key) — packaging decision, recorded under D33/D46 as product follow-up.

## Decision
**D33: confirmed (DAHDI stays optional, experimental, non-gating; `tlania-dahdi-dkms` can be the
trixie 3.1.0 package base rather than a pinned upstream snapshot — the package builds on 6.12
as shipped), with one change of fact**: the lab TDM410 is *not currently usable* as validation
hardware for T19.4 — PCI passthrough of the card is blocked by the host BIOS RMRR/firmware bug,
so hardware validation needs either the host fix (ignore-RMRR kernel patch / DMAR override /
BIOS) or a different machine. This does not weaken D33 (DAHDI remains non-gating); it moves the
hardware proof for T19.4 to a dependency that must be resolved before that task.

## Follow-ups
- If the trixie package fails to build: upstream `dahdi-linux` git master, record the commit.
  (Not triggered: the package builds on 6.12.117.)
- **T19.4 blocker (new)**: decide the TDM410 path — ignore-RMRR kernel patch on the PVE host,
  DMAR/ACPI override, BIOS update, or a different host; until then no lab VM can see the card.
- MOK story for Secure-Boot-enabled real hardware (DKMS module signing / `tlania-dahdi-dkms`
  enrollment guidance) — packaging follow-up under D33/D46.

## Lab state after the spike
VM 202 destroyed at 16:56 (`lab/pve-guest.sh 202 --force-owned destroy`, rc=0, disks purged);
VM 200 verified `stopped` afterwards; VMs 201/211/220 and CT 210 untouched; the mapping
`tlania-tdm410` and VM 200's `hostpci0` unchanged.
