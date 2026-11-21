# Phase 13 — Debian 13 foundation: environments, spikes, frozen EL10 line
Index: [../tlania-debian13.md](../tlania-debian13.md) · Specs: S7, S12, S14, D22-D36 · Route: inline + per-action workers for builds · Depends on: Phase 6 (rename on `tlania`, CI green)

Objective: every later phase stands on measured facts, not on research notes: the build and test environments exist, the EL10 line is frozen and recoverable, and each risky assumption of D22-D36 has a spike with a recorded result. No product code changes in this phase except on throwaway branches.

Inputs: `docs/debian/research-2026-11-21.md` (facts with sources, [V]/[I]/[NC] marks), `docs/debian/el-assumptions-inventory.md` (where the code assumes EL), `docs/proxmox-lab.md` and `/home/desarrollo/github/proxmox/` (lab rules).

## Entry criteria
- [x] U6 decided by the user (L23): Debian 13 + Asterisk 24 LTS
- [x] Research and inventory saved under `docs/debian/`

## Tasks

### T13.1 Freeze the EL10 line
Risk: none (tags only)
- [x] Tag `el10-final` on the head of `tlania` in the 19 component repos, on `main` of tlania-asterisk, tlania-release and tlania-distro; tag `el10-bridge-final` on every `issabel-bridge` branch (15 repos) and on `bridge-tests` of tlania-distro; push the tags
- [x] `docs/el10-archive.md` in tlania-distro: what the EL10 line reached (RPM CI green on 19 repos, ISO built, T9.8 pending, T7.2 bridge built), where each artifact lives, how to rebuild it; the EL10 ISO copy kept in the Proxmox storage is the migration-source image for Phase 18
- [x] Branch `debian13` created from `tlania` in the 19 component repos and from `main` in tlania-asterisk / tlania-release; tlania-distro keeps working on `main` (umbrella); CI workflows on `debian13` get the new job in T13.4
- [x] Verify: `git tag -l el10-final` present on the 22 remotes; `git diff el10-final debian13` empty at creation
Evidence (2026-11-21): annotated tags `el10-final` (22 repos) and `el10-bridge-final` (15 component repos + tlania-distro) pushed; `git ls-remote` shows tag + branch `debian13` on the 21 code remotes and the tag on tlania-distro (22/22); `git diff el10-final debian13` empty in the 21 repos; local checkouts switched to `debian13`; `docs/el10-archive.md` written. CI job on `debian13` comes in T13.4 (the `el10.yml` trigger lists `main, tlania`, so `debian13` pushes run no CI until then).

### T13.2 Build and test environments
Specs: S15 (the lab must run the whole creation process from zero)
- [ ] Lab builder VM (VMID 220, Debian 13 minimal from the official netinst, snapshot `clean`) + `lab/bootstrap-builder.sh` in tlania-distro: from that clean VM, with only git access to the repos, installs the build tools from Debian and nothing copied from the dev machine
- [ ] Docker: `tlania/deb-build:13` image (debian:13 + build-essential, debhelper, devscripts, lintian, piuparts-slave tools, aptly, xorriso, php8.4-cli) in `tlania-distro/docker/deb-build/`; documented in `docker/README.md`
- [ ] Docker test base `tlania/base:deb13` (debian:13 with systemd as PID 1, apache2 as www-data, php8.4-fpm pool `tlania` as user asterisk, mariadb 11.8, `policy-rc.d` handling documented); smoke: systemd `running`
- [ ] Proxmox lab: Debian 13 cloud/netinst template VM (VMID 201) and LXC from the existing `debian-13-standard` template (VMID 211), created through the API recipes; snapshot `clean`; SSH key access; never VMIDs outside 200-249
- [ ] Local QEMU recipe for Debian 13 guests with `-cpu Nehalem` (x86-64-v2) and `-cpu qemu64` (v1) to prove the hardware claim of D22
- [ ] Verify: a hello-world `.deb` built in the image installs in the base container, in the LXC and in the QEMU v1 guest
Evidence:

### T13.3 Spikes (each: question, method, result, decision confirmed or changed)
Output: `docs/debian/spikes.md`, one section per spike
- [ ] S-AST: Asterisk 24 (latest 24.x at that date) builds on trixie with GCC 14/OpenSSL 3.5, bundled pjproject, the D8 module list, without native CPU flags; the binary starts on the `qemu64` guest; module directory decided (D27)
- [ ] S-WEB: Apache as `www-data` + php-fpm pool `tlania` as `asterisk` through `proxy_fcgi`, drop-ins only (no edit of a conffile owned by another package): the framework login, a module page, file upload, session storage, `sudo` helpers and the SSE stream of the control panel work (D28)
- [ ] S-DB: MariaDB 11.8 trixie defaults (root unix socket, strict mode, charset) against the framework and tlaniaPBX schemas; `odbc-mariadb` DSN for Asterisk (cdr_adaptive_odbc)
- [ ] S-MAIL: Cyrus 3.10 + sasl2-bin + postfix-lmdb on trixie with the paths of the inventory §3 (`/etc/sasldb2`, `/var/spool/cyrus`, `/var/lib/cyrus`): create a mailbox, deliver, read through the webmail config (D30)
- [ ] S-NET: NetworkManager on a d-i server install managing the primary interface (`nmcli` as the GUI uses it) without fighting ifupdown (D29)
- [ ] S-F2B: fail2ban 1.1 trixie with the `nftables-tlania` action and the Tlania jails; sshd/postfix jails on the journal backend; mail statistics source (D31)
- [ ] S-DAHDI: dahdi-dkms on kernel 6.12 (trixie 3.1.0 package vs upstream snapshot) in the Proxmox VM with the TDM410 passthrough: module loads, `dahdi_scan` sees 4 ports; Secure Boot/MOK noted (D33)
- [ ] S-ISO: xorriso remaster of the official netinst with a signed on-disc pool and preseed: offline install in QEMU BIOS + UEFI + Secure Boot, bug #1110957 handled (D34)
- [ ] S-KEY: the existing Tlania RSA-4096 key verifies an `InRelease` with apt 3.0/sqv on trixie (SHA-512 signatures, self-signature hash) — reuse or new key (D35)
- [ ] S-APPARMOR: stock trixie state for apache2, php-fpm, mariadb, asterisk; nothing blocks the stack (D32)
- [ ] Verify: each spike section has the exact commands and the observed output; every decision D27-D35 marked `confirmed` or rewritten with its Log entry
Evidence:

### T13.4 CI skeleton
Risk: item 5
- [ ] `.github/workflows/deb13.yml` + `.github/ci/deb13.sh` (one copy, synced to every repo as `el10.*` was): `debian:13` container, build-deps from `debian/control`, `dpkg-buildpackage -us -uc -b`, lintian (warnings reported, errors fail), install of the built `.deb` plus siblings, the repo tests as a plain user; per-repo `deps`/`skip`/`asroot` reused
- [ ] `el10.yml` kept only on tag `el10-final` (removed from `debian13` when the repo's `.deb` job is green — per repo, in Phase 15)
- [ ] Verify: the skeleton runs green on one pilot repo (tlania-config_helpers: no scriptlets)
Evidence:

## Exit gate
- [ ] Environments reproducible from the repo (images, lab recipes)
- [ ] All ten spikes recorded; no decision left `[NC]`
- [ ] EL10 line tagged and documented

## Rollback
Nothing shipped. Delete the `debian13` branches; the `tlania` branches and `el10-final` tags are the previous state.
