# Phase 3 — Remove phone-home and Issabel endpoints
Index: [../tlania-distro.md](../tlania-distro.md) · Specs: S1, D12 · Route: inline, one commit per task · Depends on: Phase 1 (can run in parallel with Phase 2)

Objective: a Tlania server never contacts issabel.org / issabel.com / issabel.guru, sends no install id, and has no dead cloud feature. Done before the rename so the renamer does not turn `cloud.issabel.org` into a non-existent `cloud.tlania.org`.

## Entry criteria
- [ ] Phase 1 exit gate

## Shared test (write first, RED)
### T3.0 Network-free endpoint gate
- [ ] `tests/no_external_endpoints_test.sh` (same file in every repo): fails if shipped files contain `issabel.org`, `issabel.com`, `issabel.guru`, `ipwhois.app`, `patreon.com` outside the license-header allowlist and vendored code
- [ ] RED observed on current `main` (count recorded)
Evidence:

## Tasks

### T3.1 Registration module (framework)
Evidence at: `registration/configs/default.conf.php:29` (cloud.issabel.org WSDL), `_cloud_login.tpl:54` (my.issabel.com)
- [ ] Remove module, menu entry, ACL resource; migration removes the menu row on upgrade; `register.db` left in place (data), no longer read
- [ ] Verify: pages battery count updated (83 → 82, recorded); no fatal on dashboard
Evidence:

### T3.2 Module repository and install id (issabelPBX) — Risk: item 3
Evidence at: `initial_settings.csv:116`, `SQL/upgradefromfpbx.db:223`, `issabel_migration.sh:132`, `utility.functions.php:592-640`, `page.modules.php:63`
- [ ] `MODULE_REPO` default empty; upgrade sets existing value to empty if it points to issabel hosts
- [ ] Delete the `installid`/`firstinstall` request code path
- [ ] Module admin: online check disabled with a message "modules are updated with dnf"; local upload still works
- [ ] Tests: no HTTP call when listing modules (stub transport asserts zero calls); previous behaviour of local module install pinned
- [ ] Verify: module pages test 160/160
Evidence:

### T3.3 Dashboard News applet (system)
Evidence at: `News/index.php:51-52`
- [ ] Feed URL setting, default = Atom feed of the `tlania` GitHub releases; server-side fetch, 3 s timeout, cached, can be disabled
- [ ] Verify: applet renders with network blocked (no hang)
Evidence:

### T3.4 TelephonyHardware applet (system)
Evidence at: `TelephonyHardware/index.php:28`
- [ ] Remove the remote WSDL call; local detection only
Evidence:

### T3.5 Endpoint configurator feeds (endpointconfig2)
Evidence at: `BaseVendorResource.class.php:217,221`
- [ ] Remove news/events feed URLs pushed to phones
- [ ] Verify: generated phone config diff = only those lines (GXP1610 template checked; real phone 7904 not reprovisioned without need)
Evidence:

### T3.6 SIP NAT detection (issabelPBX sipsettings)
Evidence at: `sipsettings/natget.html.php:7` (`myip.issabel.org:5060`)
- [ ] New setting "STUN/IP detection server", empty by default; detect button disabled with hint until set
- [ ] Verify: sipsettings page test; manual external IP entry unchanged (pinned by test)
Evidence:

### T3.7 RBL (packetbl)
Evidence at: `issabel/issabelrbl.conf:22`, `etc/packetbl.conf:3`
- [ ] RBL reporting/lookup off by default; list configurable
- [ ] Fix deferred item: curl retries (3 × 60 s) longer than the fail2ban action timeout
- [ ] Verify: `tests/check_nft.sh`; ban works with RBL off
Evidence:

### T3.8 GeoIP map browser call (security)
Evidence at: `sec_geoip_map/.../map.tpl:262` (`ipwhois.app`)
- [ ] Lookup served by the server from the local GeoIP database
- [ ] Verify: map page loads with the browser offline from the Internet
Evidence:

### T3.9 Links and dialogs
Evidence at: `_menu.tpl:256-259`, `enlacer.js:3`, `firstboot issabel-patreon:13`
- [ ] Header links → Tlania project and docs URLs (one constant, set in T11); "About" opens the credits page
- [ ] Patreon dialog removed (with T2.6)
Evidence:

### T3.10 2FA issuer
Evidence at: `index.php:147,197`
- [ ] Issuer label from one constant (becomes "Tlania" in Phase 6)
- [ ] Test: a TOTP enrolled before the change still validates (issuer is label-only)
Evidence:

### T3.11 SOAP namespace — Risk: item 3
Evidence at: `SOAPhandler.class.php:98` (`cloud.issabel.org/webservices`)
- [ ] Namespace → `urn:tlania:webservices`; listed as breaking change for T11.4
- [ ] Verify: SOAP tests of the battery
Evidence:

### T3.12 Repo files
- [ ] Confirm no shipped `.repo` or key references `mirror.issabel.org` / `repo.issabel.org` (addons is retired, D14)
Evidence:

### T3.13 Egress proof on the VM
- [ ] Deploy; run the full battery with `tcpdump -n port 53` on the VM; list of queried names → `baseline/egress-after.md`
- [ ] Verify: no query to issabel.*, issabel.guru, ipwhois.app, patreon; T3.0 gate GREEN in every repo
Evidence:

## Exit gate
- [ ] T3.0 green in all repos; egress list reviewed
- [ ] Battery equals baseline except the removed registration page
- [ ] gentle-ai assess recorded per commit (T3.2 and T3.11 escalated, item 3)

## Rollback
Revert the commit of the affected task; previous RPM is in `~/tlania-lab`.
