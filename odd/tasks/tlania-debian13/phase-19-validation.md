# Phase 19 — Validation on real machines: Proxmox lab, hardware, soak
Index: [../tlania-debian13.md](../tlania-debian13.md) · Specs: S2, S7, S12, S14 · Route: inline + per-action workers for batteries + independent verifier · Depends on: Phases 15-18

Objective: the release candidate is proven on machines that are not containers: installed from the ISO in the Proxmox lab (real x86-64-v2 hardware), with the full battery, the migration, the telephony card and a soak. Replaces Phase 10 (upgrade of the reference VM): the reference VM 172.16.19.105 is now untouchable and serves only as the functional reference through its recorded baseline.

Lab rules (hard): test VMIDs 200-249 only; never VMs 100-199 nor CTs 9000-9001; never 172.16.20.1, 172.16.20.160, 172.16.19.105; secrets from `~/tlania-lab/pve.env`, never in argv, a repo or a log; no PSTN call without the user's number and OK.

## Entry criteria
- [ ] Phase 17 exit gate (ISO twice green in QEMU)
- [ ] Phase 18 exit gate (migration rehearsal)
- [ ] All repos: `main` switched (T19.1 precondition below)

## Tasks

### T19.1 Atomic switch of `main` and release candidate
Risk: item 3
- [ ] In the 19 component repos, tlania-asterisk and tlania-release: `main` fast-forwarded (or reset with the old head kept as tag `main-before-debian13`) to `debian13` in all repos in one session; CI green on `main` everywhere; deploy keys and sibling checkouts still working
- [ ] Tag `tlania-0.1.0-alpha.1-rc1` on every repo; rc packages published to a staging snapshot of the testing suite; ISO rebuilt from the tags
- [ ] Verify: one command lists the 22 repos with the same tag and green CI
Evidence:

### T19.1b Whole creation process from zero in the lab (S15)
Risk: item 5
- [ ] `lab/from-zero.sh` (tlania-distro), run on the lab builder VM 220 reverted to snapshot `clean`: bootstrap → clone the 22 repos at the rc tags → build every `.deb` (and source package) → aptly repository signed with a lab-only throwaway key → ISO build → output checksums. No artifact, cache or key from the dev machine; network only to Debian mirrors, GitHub and the upstream tarballs pinned by checksum
- [ ] The ISO produced there is the one installed in T19.2 on a new clean VM (VMIDs 200-249), through the API recipes; the whole chain is one logged run with timings
- [ ] Reproducibility check: the package list and versions equal the CI-built rc (binary equality where `SOURCE_DATE_EPOCH` builds allow; differences explained)
- [ ] Verify: the run repeated once more from `clean` gives the same result (twice green)
Evidence:

### T19.2 Fresh install on the lab
- [ ] ISO uploaded to the Proxmox storage; VM 200 installed attended (console) and VM 202 unattended (answers disk); first boot; web login
- [ ] Guest checks, pages, func A/B: the numbers of the functional baseline (S7 as amended: pages 84, func A 361, func B 459 — or the recorded reasons for each difference)
- [ ] Battery `vm.sh` ported to the lab VM (`VM=<lab ip> PSTN=0`), stage order `setup 00 01 02 03 04 05 06 11 10 09`; stage 10 checks AppArmor denials and failed units instead of AVC
- [ ] Deferred verifications inherited from Phase 3 (News offline, module pages, sipsettings, GeoIP map offline, SOAP) run here
Evidence:

### T19.3 Offline and network behaviour
- [ ] Install and first boot with no network at all; then with network: 0 DNS queries to issabel.*/third parties during the battery (the T3.13 check), only Debian mirrors and the Tlania repo when the admin updates
- [ ] `apt upgrade` from the staging testing suite on the installed VM (a rebuilt package with a higher version) keeps data and services
Evidence:

### T19.4 Telephony hardware (non-gating for the alpha unless it passes)
- [ ] VM with the TDM410 passthrough (mapping `tlania-tdm410`): `tlania-dahdi-dkms` + `tlania-asterisk-dahdi` installed, `dahdi_scan`, GUI hardware detection, FXS/FXO port test as far as the lab wiring allows (no PSTN call without the user's OK)
- [ ] Kernel update inside the VM: DKMS rebuilds or the documented hold applies
- [ ] Result decides the wording of the release notes: "DAHDI experimental, tested with TDM410" or "no DAHDI in 0.1.0 alpha"
Evidence:

### T19.5 Migration on the lab
- [ ] The Phase 18 rehearsal repeated against the rc ISO install (source: QEMU EL10 guest and the T0.6 backups); the battery after import
Evidence:

### T19.6 Hardware claim
- [ ] Table in `docs/installer/results.md`: Proxmox host CPU model and level, QEMU `qemu64`/`Nehalem`/`host` rows, each with install + battery result — the evidence for "runs on x86-64-v1/v2"
Evidence:

### T19.7 Soak and resilience
- [ ] 24 h soak on the lab VM with a SIPp call generator at low rate: no memory growth trend, no failed unit, logs rotate, fail2ban and nftables state stable
- [ ] Reboot ×3, power-cut simulation (VM reset) during idle: services return, DBs consistent
- [ ] Backup from the GUI → restore on a second fresh VM → battery
Evidence:

### T19.8 Independent verification of the release candidate
- [ ] Independent verifier: whole feature document, rc tags as baseline, probe commands; verdict per S#; one correction batch for blockers, then one recheck
- [ ] Any change after rc1 → rc2 with the affected rows re-run
Evidence:

## Exit gate
- [ ] Fresh install, battery, migration and soak green on the lab with evidence
- [ ] Verifier verdict recorded
- [ ] Known limits list final (input of the release notes)

## Rollback
Lab VMs are disposable (snapshots `clean`). `main` can return to tag `main-before-debian13` in all repos.
