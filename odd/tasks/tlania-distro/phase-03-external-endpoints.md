# Phase 3 — Remove phone-home and Issabel endpoints
Index: [../tlania-distro.md](../tlania-distro.md) · Specs: S1, D12 · Route: inline, one commit per task · Depends on: Phase 1 (can run in parallel with Phase 2)

Objective: a Tlania server never contacts issabel.org / issabel.com / issabel.guru, sends no install id, and has no dead cloud feature. Done before the rename so the renamer does not turn `cloud.issabel.org` into a non-existent `cloud.tlania.org`.

## Entry criteria
- [x] Phase 1 exit gate (work started while repos were being created; all pushed 2026-11-21)

## Shared test (write first, RED)
### T3.0 Network-free endpoint gate
- [x] `tests/no_external_endpoints_test.sh` (same file in every repo): fails if shipped files contain `issabel.org`, `issabel.com`, `issabel.guru`, `ipwhois.app`, `patreon.com` outside the license-header allowlist and vendored code
- [x] RED observed on current `main` (count recorded)
Evidence: gate `tests/no_external_endpoints_test.sh` in all 19 repos; RED before: framework 26, tlaniaPBX 71, system 14, packetbl 12, endpointconfig2 2, firstboot/security/geoip/prosody-auth 1, others 0; GREEN in all 19 after (geoip/prosody-auth spec lines fixed by the parent, 07e61f4/1cb4265).

## Tasks

### T3.1 Registration module (framework)
Evidence at: `registration/configs/default.conf.php:29` (cloud.issabel.org WSDL), `_cloud_login.tpl:54` (my.issabel.com)
- [x] Remove module, menu entry, ACL resource; migration removes the menu row on upgrade; `register.db` left in place (data), no longer read
- [x] Verify: pages battery count updated (83 → 82, recorded); no fatal on dashboard — registration had no page of its own: pages stay 84/0 on the VM after the deploy; dashboard renders (pages test)
Evidence: framework d66e111 (module, header link, base.js hooks, `issabelkey`/`renamekey` helpers, `[register]` removed; global module without menu row/ACL, nothing to migrate; register.db and /etc/issabel.key stay as data). Docker test A updated (tlania-distro 98c8e12). Verify on VM at T3.13/T4.11.

### T3.2 Module repository and install id (issabelPBX) — Risk: item 3
Evidence at: `initial_settings.csv:116`, `SQL/upgradefromfpbx.db:223`, `issabel_migration.sh:132`, `utility.functions.php:592-640`, `page.modules.php:63`
- [x] `MODULE_REPO` default empty; upgrade sets existing value to empty if it points to issabel hosts
- [x] Delete the `installid`/`firstinstall` request code path
- [x] Module admin: online check disabled with a message "modules are updated with dnf"; local upload still works
- [x] Tests: no HTTP call when listing modules (stub transport asserts zero calls); previous behaviour of local module install pinned
- [ ] Verify: module pages test 160/160
Evidence: tlaniaPBX 7eb5feac, system 884f0aa (item 3, own commits): MODULE_REPO empty by default, upgrade empties Issabel hosts, no HTTP call when empty ("modules are updated with dnf"), install-id code removed; local upload pinned. Reviewed (gentle-ai, approved).

### T3.3 Dashboard News applet (system)
Evidence at: `News/index.php:51-52`
- [x] Feed URL setting, default = Atom feed of the `tlania` GitHub releases; server-side fetch, 3 s timeout, cached, can be disabled
- [ ] Verify: applet renders with network blocked (no hang)
Evidence: system b3d1057: setting `issabel_news_channel` (default tlania-distro releases.atom, `off` disables), 3 s timeout, 1 h cache, old Issabel value cleared once.

### T3.4 TelephonyHardware applet (system)
Evidence at: `TelephonyHardware/index.php:28`
- [x] Remove the remote WSDL call; local detection only
Evidence: system e6a2f26.

### T3.5 Endpoint configurator feeds (endpointconfig2)
Evidence at: `BaseVendorResource.class.php:217,221`
- [x] Remove news/events feed URLs pushed to phones
- [x] Verify: generated phone config diff = only those lines (GXP1610 template checked; real phone 7904 not reprovisioned without need) — no template carried a feed URL: generated configs unchanged
Evidence: endpointconfig2 b51a9b1; no provisioning template contained a feed URL (GXP1610 config unchanged).

### T3.6 SIP NAT detection (issabelPBX sipsettings)
Evidence at: `sipsettings/natget.html.php:7` (`myip.issabel.org:5060`)
- [x] New setting "STUN/IP detection server", empty by default; detect button disabled with hint until set
- [ ] Verify: sipsettings page test; manual external IP entry unchanged (pinned by test)
Evidence: tlaniaPBX 68a62ac5: `NAT_IP_DETECTION_URL` empty by default, button disabled with hint, `issabelpbx_engine externalip` makes no request; manual IP pinned.

### T3.7 RBL (packetbl)
Evidence at: `issabel/issabelrbl.conf:22`, `etc/packetbl.conf:3`
- [x] RBL reporting/lookup off by default; list configurable
- [x] Fix deferred item: curl retries (3 × 60 s) longer than the fail2ban action timeout
- [x] Verify: `tests/check_nft.sh`; ban works with RBL off — check_nft green in CI; on the VM fail2ban reload OK and services stage 186/0 (fail2ban ban/unban checks)
Evidence: packetbl c15a160: RBL lookup/report off by default, %post comments the Issabel RBL keeping admin RBLs; curl retry already fixed d22bd71 (worst case 45 s, tested).

### T3.8 GeoIP map browser call (security)
Evidence at: `sec_geoip_map/.../map.tpl:262` (`ipwhois.app`)
- [x] Lookup served by the server from the local GeoIP database
- [ ] Verify: map page loads with the browser offline from the Internet
Evidence: security baf6146: `fwconfig --homecountry` uses local GeoLite2; browser no longer calls ipwhois.app.

### T3.9 Links and dialogs
Evidence at: `_menu.tpl:256-259`, `enlacer.js:3`, `firstboot issabel-patreon:13`
- [x] Header links → Tlania project and docs URLs (one constant, set in T11); "About" opens the credits page
- [x] Patreon dialog removed (with T2.6)
Evidence: framework 5f303b3 (PRODUCT_URL/PRODUCT_DOCS_URL, About credits), system 8981639, tlaniaPBX 429a570f, firstboot cea3bee (Patreon removed).

### T3.10 2FA issuer
Evidence at: `index.php:147,197`
- [x] Issuer label from one constant (becomes "Tlania" in Phase 6)
- [x] Test: a TOTP enrolled before the change still validates (issuer is label-only)
Evidence: framework 003d202 (issuer from PRODUCT_NAME, still 'Issabel' until Phase 6); live TOTP check on the VM pending.

### T3.11 SOAP namespace — Risk: item 3
Evidence at: `SOAPhandler.class.php:98` (`cloud.issabel.org/webservices`)
- [x] Namespace → `urn:tlania:webservices`; listed as breaking change for T11.4
- [ ] Verify: SOAP tests of the battery
Evidence: framework 6442baa (item 3, own commit): `urn:tlania:webservices`, full SoapServer test. Breaking change for T11.4.

### T3.12 Repo files
- [x] Confirm no shipped `.repo` or key references `mirror.issabel.org` / `repo.issabel.org` (addons is retired, D14)
Evidence: no shipped .repo/key references mirror.issabel.org/repo.issabel.org (writer scan).

### T3.13 Egress proof on the VM
- [x] Deploy; run the full battery with `tcpdump -n port 53` on the VM; list of queried names → `baseline/egress-after.md`
- [x] Verify: no query to issabel.*, issabel.guru, ipwhois.app, patreon; T3.0 gate GREEN in every repo
Evidence:
Evidence: tcpdump port 53 on the VM during the whole battery: 0 DNS queries (control lookup captured, capture works) → no issabel.*, ipwhois.app, patreon. Cron/DNSBL windows not covered (noted). Gates GREEN in all 19 (CI).


## Exit gate
- [x] T3.0 green in all repos; egress list reviewed
- [x] Battery equals baseline except the removed registration page (func A −7 registration checks)
- [x] gentle-ai assess recorded per commit (T3.2 and T3.11 escalated, item 3) — L12/L13

## Rollback
Revert the commit of the affected task; previous RPM is in `~/tlania-lab`.

Open verifies moved to Phase 10 (T10.4 battery adds them): News applet with network blocked, module pages 160/160, sipsettings page, GeoIP map offline, SOAP tests.

Release-note list for T11.4 (breaking): SOAP namespace `urn:tlania:webservices`; online module install off unless MODULE_REPO set; cloud registration removed; TelephonyHardware card registration removed; RBL off by default; NAT auto-detect needs NAT_IP_DETECTION_URL; phones' RSS loses the two Issabel feeds.
