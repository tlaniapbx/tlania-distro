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
- [x] Lab builder VM (VMID 220, Debian 13 minimal from the official netinst, snapshot `clean`) + `lab/bootstrap-builder.sh` in tlania-distro: from that clean VM, with only git access to the repos, installs the build tools from Debian and nothing copied from the dev machine
- [x] Docker: `tlania/deb-build:13` image (debian:13 + build-essential, debhelper, devscripts, lintian, piuparts-slave tools, aptly, xorriso, php8.4-cli) in `tlania-distro/docker/deb-build/`; documented in `docker/README.md`
- [x] Docker test base `tlania/base:deb13` (debian:13 with systemd as PID 1, apache2 as www-data, php8.4-fpm pool `tlania` as user asterisk, mariadb 11.8, `policy-rc.d` handling documented); smoke: systemd `running`
- [x] Proxmox lab: Debian 13 cloud/netinst template VM (VMID 201) and LXC from the existing `debian-13-standard` template (VMID 211), created through the API recipes; snapshot `clean`; SSH key access; never VMIDs outside 200-249
- [x] Local QEMU recipe for Debian 13 guests with `-cpu Nehalem` (x86-64-v2) and `-cpu qemu64` (v1) to prove the hardware claim of D22
- [x] Verify: a hello-world `.deb` built in the image installs in the base container, in the LXC and in the QEMU v1 guest
Evidence (2026-11-21, docker half): VM 220 `tl13-builder220` installed via `lab/pve-create-vm.sh` (netinst 13.8 + `lab/preseed/trixie-minimal.cfg`, snapshot `clean`, ~480 s; `~/tlania-lab/d13/create-220.log`). `tlania/deb-build:13` and `tlania/base:deb13` built from `docker/deb-build/` and `docker/base-deb13/`; `tl13-base-1` boots with systemd `running` (0 failed units, no extra masking needed); hello `.deb` builds lintian-clean in `deb-build:13` and installs+runs in the base container; `https://127.0.0.1:39443/healthz.php` → `ok php=8.4.28 user=asterisk`; FPM repeated-pool merge measured working (stock `[www]` neutralised by `zz-*.conf`). Details: `docs/debian/spikes/ENV-docker.md`. T13.2 complete (2026-11-21): `lab/bootstrap-builder.sh` drives VM 220 over the lab key — 39 packages installed from `deb.debian.org`+`security.debian.org` only (verified via sources.list grep), idempotent (second run: 0 newly installed), `git-check` proves ls-remote of the private distro repo with a stdin-only token (never argv, transient tmpfs helper, nothing persisted); VM 220 left pristine at `clean`. `lab/qemu-deb13.sh` boots genericcloud 13.7 guests: v2/Nehalem shows sse4_2/popcnt/ssse3 present, v1/qemu64 shows them absent (D22 claim proven). Hello `.deb` installs and runs in the base container (ENV-docker), in CT 211 (`tlania-hello ok on Debian 13.6`) and in the QEMU v1 guest (`tlania-hello ok on Debian 13.7`), each guest rolled back/removed after.

### T13.3 Spikes (each: question, method, result, decision confirmed or changed)
Output: `docs/debian/spikes.md`, one section per spike
- [x] S-AST: Asterisk 24 (latest 24.x at that date) builds on trixie with GCC 14/OpenSSL 3.5, bundled pjproject, the D8 module list, without native CPU flags; the binary starts on the `qemu64` guest; module directory decided (D27)
- [x] S-WEB: Apache as `www-data` + php-fpm pool `tlania` as `asterisk` through `proxy_fcgi`, drop-ins only (no edit of a conffile owned by another package): the framework login, a module page, file upload, session storage, `sudo` helpers and the SSE stream of the control panel work (D28)
- [x] S-DB: MariaDB 11.8 trixie defaults (root unix socket, strict mode, charset) against the framework and tlaniaPBX schemas; `odbc-mariadb` DSN for Asterisk (cdr_adaptive_odbc)
- [x] S-MAIL: Cyrus 3.10 + sasl2-bin + postfix-lmdb on trixie with the paths of the inventory §3 (`/etc/sasldb2`, `/var/spool/cyrus`, `/var/lib/cyrus`): create a mailbox, deliver, read through the webmail config (D30)
- [x] S-NET: NetworkManager on a d-i server install managing the primary interface (`nmcli` as the GUI uses it) without fighting ifupdown (D29)
- [x] S-F2B: fail2ban 1.1 trixie with the `nftables-tlania` action and the Tlania jails; sshd/postfix jails on the journal backend; mail statistics source (D31)
- [x] S-DAHDI: dahdi-dkms on kernel 6.12 (trixie 3.1.0 package vs upstream snapshot) in the Proxmox VM with the TDM410 passthrough: module loads, `dahdi_scan` sees 4 ports; Secure Boot/MOK noted (D33)
- [ ] S-ISO: xorriso remaster of the official netinst with a signed on-disc pool and preseed: offline install in QEMU BIOS + UEFI + Secure Boot, bug #1110957 handled (D34)
- [x] S-KEY: the existing Tlania RSA-4096 key verifies an `InRelease` with apt 3.0/sqv on trixie (SHA-512 signatures, self-signature hash) — reuse or new key (D35)
- [x] S-APPARMOR: stock trixie state for apache2, php-fpm, mariadb, asterisk; nothing blocks the stack (D32)
- [ ] Verify: each spike section has the exact commands and the observed output; every decision D27-D35 marked `confirmed` or rewritten with its Log entry
Evidence (2026-11-21, 8 of 10 executed, each in `docs/debian/spikes/<name>.md` with exact commands + observed output): S-WEB — D28 confirmed; `User asterisk` alternative measured broken (503 on every .php: FPM socket is www-data-owned); Debian's stock `/var/www/html/index.html` shadows `index.php` at `/` (Phase 15 packaging item); SSE works with `flushpackets=auto` + `ob_end_clean()`. S-DB — root `GRANT USAGE ... IDENTIFIED BY` (today `tlania-admin-passwords:514`) silently drops `unix_socket` auth; proven fix `ALTER USER root@localhost IDENTIFIED VIA unix_socket OR mysql_native_password USING PASSWORD(...)`; ODBC works as driver name `MariaDB Unicode` over `/run/mysqld/mysqld.sock`; `sql_mode` identical to alma10; `/sbin/pidof` and `mysql`/`mysqldump` client names need the T14.1 layer. S-NET — D29 confirmed + refinement: the handover needs stanza removal + `systemctl restart NetworkManager` (reload insufficient, NM 1.52.1). S-F2B — D31 confirmed: journal backend default, no `/var/log/{auth,mail}.log` without rsyslog, nftables action works in a custom table, bans persist restarts. S-MAIL — D30 confirmed: Debian splits `cyrus-pop3d`/`cyrus-nntpd`/`cyrus-caldav` (stock `cyrus.conf` exits 78/CONFIG without them); LMTP delivery needs master.cf chroot `y`→`n` + postfix in group `mail`; SASL db is `/etc/sasldb2`; spool uses UUID paths; logs journal-only (`postfix_stats.php` source moves to the journal). S-DAHDI — D33 confirmed as optional/non-gating: trixie `dahdi-dkms` 3.1.0 builds on 6.12.117 (GCC 14, ~5 min) and `wctdm24xxp` loads with Secure Boot off; the 4-port `dahdi_scan` is blocked by the host BIOS RMRR on VFIO attach (T19.4 dependency; VM 202 created and destroyed for it). S-KEY — D35 confirmed: the RSA-4096 key's SHA-512 self-signatures pass apt 3.0.4/sqv 1.3.0 on trixie (update+install+run green; tampered index rejected; subkey expires 2028-11-20 → rotate in Phase 16). S-APPARMOR — D32 confirmed: stock trixie confines nothing in the service set, all daemons `unconfined`, 0 DENIED. S-AST (2026-11-21): Asterisk 24.0.0 builds clean on trixie (GCC 14.2.0/OpenSSL 3.5.9, bundled pjproject 2.17.0 — configure fetches it, D41 orig-tarball must include it — D8 menuselect verbatim, `--disable BUILD_NATIVE` mandatory since it defaults on) and runs on the qemu64 v1 guest: `Asterisk Ready.`, 311 modules loaded, graceful stop rc=0, 0 v2/v3-only mnemonics in 1.85M disassembled. D27 confirmed (`/usr/lib/asterisk/modules`, no multiarch; `libasteriskpj.so.2` ships with the deb). Pending: S-ISO — first attempt produced the remastered ISO + signed on-disc pool (packages.tsv, 36 entries) but stalled when the offline BIOS install hit d-i's "No network interfaces were found" dialog (preseed still requires netcfg); relaunched with the nohup+poll pattern.

### T13.4 CI skeleton
Risk: item 5
- [x] `.github/workflows/deb13.yml` + `.github/ci/deb13.sh` (one copy, synced to every repo as `el10.*` was): `debian:13` container, build-deps from `debian/control`, `dpkg-buildpackage -us -uc -b`, lintian (warnings reported, errors fail), install of the built `.deb` plus siblings, the repo tests as a plain user; per-repo `deps`/`skip`/`asroot` reused
- [ ] `el10.yml` kept only on tag `el10-final` (removed from `debian13` when the repo's `.deb` job is green — per repo, in Phase 15)
- [x] Verify: the skeleton runs green on one pilot repo (tlania-config_helpers: no scriptlets)
  Evidence (2026-11-21): GitHub run 44973539124 on `tlaniapbx/tlania-config_helpers` `debian13` @ 5b35ab8 — jobs `deb13` success and `gitleaks` success; log: `tlania-config-helpers 5.0.0.5 install ok installed`, `tests: pass=3 fail=0 skip=0 (Debian 13)`, lintian 2 × `W: no-manual-page`, 0 errors. The first run (44969004497 @ 60d0a05) failed at checkout ("Problem with the SSL CA cert"): fixed by installing `ca-certificates` in the bootstrap step (5b35ab8).
Evidence (2026-11-21): skeleton written in tlania-config_helpers (deb13.yml mirrors el10.yml incl. sibling clones, artifacts and the gitleaks job; deb13.sh = base set + per-repo deps + `apt-get build-dep .` + `dpkg-buildpackage -us -uc -b` → ci-out (deb+changes+buildinfo, the buildinfo is required by lintian) + `lintian --fail-on error` + install loop over ci-out/*.deb + plain-user tests with skip/asroot). Minimal honest debian/ for the pilot (native 5.0.0, GPL-3.0-or-later, two scripts to usr/bin). Local container run green end-to-end: build ok, lintian 0 errors / 2 no-manual-page warnings (reported), install ok, tests pass=3 fail=0 as ci. GitHub Actions run pending the parent's push of `debian13`.

## Exit gate
- [ ] Environments reproducible from the repo (images, lab recipes)
- [ ] All ten spikes recorded; no decision left `[NC]`
- [x] EL10 line tagged and documented
  Evidence (2026-11-21): `git ls-remote --tags origin el10-final` answers on all 22 remotes (19 components, tlania-asterisk, tlania-release, tlania-distro); `docs/el10-archive.md` present.

## Rollback
Nothing shipped. Delete the `debian13` branches; the `tlania` branches and `el10-final` tags are the previous state.
