# Phase 10 — Upgrade the real VM and validate everything
> **SUPERSEDED 2026-11-21 by D22 (base Debian 13): replaced by phase 19. Kept as the record of the EL10/RPM line (tag `el10-final`); unchecked boxes below are not pending work.**
Index: [../tlania-distro.md](../tlania-distro.md) · Specs: S2, S5, S7, S12 · Route: inline for the upgrade, per-action workers for long batteries, independent verifier at the end · Depends on: Phases 7, 8, 9

Objective: the real server <retired reference VM> becomes Tlania by the documented procedure and passes the same battery as before; a fresh ISO install passes it too.

## Constraints (carried from real-server-validation S3)
- Production PBX 172.16.20.1 and the GXW4104 gateway config are never touched; gateway reboot only with user approval
- SELinux stays enforcing; firewall stays active; never `sshd stop`, no date/shutdown actions
- Passwords never in argv; test data marked GUITEST and removed; the phone's extension 7904 is never deleted by a cleanup

## Entry criteria
- [ ] Rehearsal green (T7.10), repo `testing` live (T8.4), ISO test green (T9.8)
- [ ] Fresh hypervisor snapshot confirmed by the user (U4) and T0.6 backups verified again
- [ ] User told when the upgrade starts (services restart, phone 7904 may show Unavailable up to 3600 s)

## Tasks

### T10.1 Pre-flight on the VM
- [ ] `dnf upgrade` of the OS first if pending (separate transaction, battery quick check) — do not mix layers
- [ ] `tlania-migrate-from-issabel --check` (from the bridge package): all preconditions green
- [ ] Record `dnf history` id before the change
Evidence:

### T10.2 Bridge, then upgrade
Risk: items 1, 2, 5
- [ ] Install bridge `issabel-*` release (old names); quick battery (pages + telephony smoke)
- [ ] `tlania-migrate-from-issabel --prepare` (marker + migration backup)
- [ ] Add the Tlania `testing` repo and key; `dnf upgrade` → every `issabel-*` replaced by `tlania-*` in one transaction; transaction log saved
- [ ] `--finish` ran (posttrans) — check `--status` and `/var/log/tlania/migration.log`
- [ ] Verify: `rpm -qa | grep -i issabel` empty; runtime gate GREEN; `/etc` root:root; services table equals baseline; web login; SSH never dropped
Evidence:

### T10.3 Idempotency and reinstall
- [ ] `dnf reinstall 'tlania*'` all together → no data change (checksums of configs and DB dumps before/after), `/etc` ownership intact
- [ ] `tlania-migrate-from-issabel --finish` again → no-op
Evidence:

### T10.4 Full battery (same as T0.7)
Route: per-action worker
- [ ] `vm.sh setup` (pushes the renamed stage scripts) then stages 00-11, pages, func A/B, SELinux audit
- [ ] Expected = `battery-before.md` minus the removed registration page; web gate and egress check included
- [ ] Verify: numbers written in `baseline/battery-after-upgrade.md`; any difference explained or fixed in the owning repo (fix → RPM → redeploy → rerun the affected stage)
Evidence:

### T10.5 Backup and restore on the real VM
Risk: item 1
- [ ] Restore the T0.6 Issabel 5 backup on the upgraded VM → battery subset (pages, telephony, mail)
- [ ] Take a Tlania backup → restore it → same subset
- [ ] Verify: SASL users and mail still work after restore (email_admin gotcha)
Evidence:

### T10.6 Real devices and PSTN
- [ ] Phone 7904 (GXP1610) registered to <retired reference VM, 2nd NIC> and can call *43
- [ ] Inbound: call to 5550101 → DID 400 → echo, with recording
- [ ] Outbound: one call ≤ 30 s through `gw160`, only after the user gives the number and the OK; user told when it will ring (stage 05)
- [ ] WebRTC real-browser test (`webrtc/run.sh`, ext 7906)
Evidence:

### T10.7 Fresh install on a second machine
- [ ] ISO installed on a second lab VM or hardware provided by the user (U4), UEFI + Secure Boot if available
- [ ] Battery (non-PSTN) against it; optionally registered to the lab gateway only with user approval
- [ ] Verify: results in `baseline/battery-iso.md`
Evidence:

### T10.8 Soak and logs
- [ ] 24 h after the upgrade: `systemctl --failed` empty, logrotate ran, no new AVC, no PHP fatals in php-fpm/httpd logs, `/var/log/asterisk/tlaniapbx.log` reviewed for new warnings, timers fired (`tlania-geoip-update`)
Evidence:

### T10.9 Independent verification and closure
Specs: S13
- [ ] Independent verifier over the whole feature (all S#), baseline = `pre-rename`, probes returned → regression tests
- [ ] One correction batch + one recheck if needed
- [ ] Leftover cleanup on the VM: old `settings.db.bak-*`, `/root/issabel-install` archived to the dev machine then removed, GUITEST data
- [ ] Only now: T0.6 restore points may be archived (not deleted) and the hypervisor snapshot released by the user
Evidence:

## Exit gate
- [ ] Upgraded VM: battery equals baseline, runtime gate green, 24 h soak clean
- [ ] Fresh ISO install: battery green
- [ ] Verifier verdict per S# with no open blocker

## Rollback
1. `dnf history undo <id>` is NOT relied on (renames + data moves). 2. Restore the hypervisor snapshot (fastest, complete). 3. Without snapshot: reinstall `~/tlania-lab/rpms-issabel-final/`, restore the T0.6 backup and the independent DB/config copy. The rollback path is rehearsed once in T7.10.
