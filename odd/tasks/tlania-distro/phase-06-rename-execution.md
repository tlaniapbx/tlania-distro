# Phase 6 — Execute the rename (atomic branch `tlania`)
Index: [../tlania-distro.md](../tlania-distro.md) · Specs: S3, S8, S9, S10 · Route: T6.2 inline, T6.3 delegated parallel writers (Writer trigger a), rest inline · Depends on: Phases 2, 3, 4 (tag `pre-rename`), Phase 5

Objective: every repo renamed on branch `tlania`. Paths cross repos, so a half-renamed system cannot work: `main` moves in all repos at the same time, only after the seam check and Phase 7 (migration) are green.

## Entry criteria
- [ ] Tag `pre-rename` on all repos; battery equals baseline
- [ ] Phase 5 exit gate
- [ ] `main` frozen: no other change lands until the switch (T6.10)

## Tasks

### T6.1 Branch and commit convention
- [x] Branch `tlania` from `pre-rename` in the 19 repos; CI sibling checkouts follow the branch (T1.6)
- [x] Commit 1 per repo, tool-only: `refactor(rename): mechanical issabel to tlania rename` + body with tool version, map hash and report counts (exception to the ~400-line slice: generated, S10)
- [x] Commit 2..n: hand fixes, small and reviewable
Evidence: (2026-11-21) tags pre-rename/pre-rename-packaged pushed on 21 repos; dry run at the tag: 0 unclassified except 3 length-dependent; `tlania-rename --apply --allow-length-dependent` commit 1 in 19 repos (framework 17cd67c 282 files, tlaniaPBX 3ae40813 1193 files, …); source gate GREEN in all 19; specs renamed (tlania-*.spec, tlaniaPBX.spec). Hand fixes delegated to 8 writers W0-W7 (W0 = framework, W8 umbrella later); shared brief /home/desarrollo/tlania-lab/w6-common.md.

### T6.2 `tlania-framework` first
Route: inline (every other repo depends on its paths, helpers, Smarty wrapper and SELinux policy) · Risk: items 2, 3
- [x] `tlania-rename --apply`; commit 1
- [x] Spec renamed (`tlania-framework.spec`): Name, subpackage `tlania-framework-themes-extra`, `%files`, scriptlet command names; `Obsoletes`/`Provides` added per D5 (bounds = next release)
- [x] `IssabelSmarty` → `TlaniaSmarty` (+ plugin registrations), `/usr/share/tlania`, `/etc/tlania.conf`, helpers `tlania-helper`, `tlania-menumerge`, `tlania-menuremove`, `tlania-dbprocess`
- [x] SELinux source `tlania.cil` (types renamed); sudoers file `tlania`; httpd confs `tlania*.conf`
- [x] `php -l`, PHPCompatibility, repo tests, source gate GREEN
- [ ] Verify: CI green; package gate GREEN on its RPMs
Evidence:

### T6.3 Remaining repos in parallel
Route: delegated — 8 writers launched together; parent owns git, the map and the allowlist (writers report needed map changes, never edit them)
| Writer | Repos (allowed edit surface = these repos only) |
|---|---|
| W1 | tlaniaPBX (incl. `tests/real-server/`, harness default dir `/root/tlania-install`) |
| W2 | tlania-pbx, tlania-control-panel |
| W3 | tlania-system, tlania-config_helpers |
| W4 | tlania-security, tlania-packetbl, tlania-portknock, tlania-geoip |
| W5 | tlania-email_admin, tlania-prosody-auth, tlania-storage |
| W6 | tlania-reports, tlania-agenda, tlania-my_extension, tlania-extras |
| W7 | tlania-endpointconfig2, tlania-firstboot |
| W8 | tlania umbrella: docs, docker stack (`issabel/*` images → `tlania-distro/*`), CLAUDE.md |
- [x] Each prompt carries: `## Allowed edit surfaces`, spec reference (this file, T6.3, S3/S8/S9/S10), the invariants (use the renamer only; reuse framework's renamed helpers; no repo-wide formatters; no map edits), test-first policy and runner, `## Verification` commands, Key Learnings block
- [ ] W1 … W8 returned and each diff checked against its surface (8 boxes: W1 [x] W2 [x] W3 [x] W4 [x] W5 [x] W6 [x] W7 [x] W8 [ ])
- [x] Per repo: source gate GREEN, CI green on `tlania`
- [ ] Verify (seam check, once): build all RPMs from `tlania` branches and install them together in a clean AlmaLinux 10.3 systemd container
Evidence (2026-11-21): W1-W7 returned, diffs checked against surfaces, parent fix-ups applied (canonical endpoint gate, gate data sync, D20 changelog wording, keep entries); `bash tests/no_issabel_test.sh` and `tests/no_external_endpoints_test.sh` = 0 after commit in all 19 component repos; GitHub CI el10 `completed success` on the head of `tlania` in all 19 (framework 9284bd7, firstboot bcf5a70, config_helpers 4b41225, tlaniaPBX 1e7e16e, pbx bbbd39d, system bdab3df, security da3ac2b, email_admin 77966cd, reports a04ccfd, agenda 850159b, endpointconfig2 556ecfb, my_extension 4c451c1, extras 053b5d8, storage bc62e03, geoip 956709c, packetbl 5a2cb02, portknock 9522a1e, prosody-auth c5da692, control-panel 0087b91). W8 (umbrella docker stack) still running; seam install open.

### T6.4 Cross-repo identifiers
Risk: item 3
- [ ] Privileged helper names called from other modules; `/etc/tlania.conf` keys; shared tables; Smarty plugin names; menu ids referenced across modules
- [ ] grep of each old cross-repo identifier over the whole workspace = 0 outside allowlist
- [ ] Verify: container install → every menu page returns 200 (pages test in docker as rehearsal)
Evidence:

### T6.5 UI text and i18n
- [ ] All languages: value "Issabel" → "Tlania"; keys consistent with callers; `.mo` regenerated
- [ ] Sweeps re-run: `i18n_printf_test.php`, `.lang` `php -l` (security/reports)
- [ ] Verify: pages test with server language es, en and br: no fatal, web gate GREEN
Evidence:

### T6.6 Artwork and theme
Specs: D15
- [x] Tlania wordmark SVG + PNG sizes, favicon, login logo, dashboard spinner, PDF report logo, email template logo → `tlania-branding` asset directory
- [x] Remove `tania-brand.js` runtime text rewriting once templates say Tlania natively; themes `tania*` keep their names (they are not "issabel")
- [x] Remove every Issabel/Elastix image file (inventory class "images"); visual check by listing image names + screenshots
- [ ] Verify: screenshots of login, dashboard, about, a PDF report, firstboot dialog
Evidence (T6A writer, 2026-11-21): tlania-framework 323309c, 090c6b7, 9284bd7 (Release 29): Neon/GSAP/lottie/IRANSans removed; official Bootstrap 3.4.1 dist (sha pinned) + own `css/tlania-shell.css`/`js/tlania-shell.js` (only `toggle_sidebar_menu()`/`readNoti()` are used by other code); farsi_rtl with Vazirmatn 33.003 + OFL.txt; monoline SVG wordmark, mark, spinner, favicon, PNG sizes, PDF and e-mail logos (masters in tlania-release a244f56/ec32d6f → `/usr/share/tlania/branding/`); Issabel/Elastix/Palosanto images and tania-brand.js removed; theme_licensing_test.php 58 checks (58 FAIL on old HEAD); framework loop 30/30, source gate 0, endpoint gate PASS; headless screenshots of login/dashboard/module/form/about for all 4 themes + mobile, no page errors/404s (scratchpad shot2). Follow-up done: tlania-reports a04ccfd cel.tpl → tlania-shell.css. Open: screenshots of a PDF report and the firstboot dialog (not in the framework-only image) → T6.4 seam / Phase 10; PDF and e-mail logos not wired into reports/e-mail modules yet.

### T6.7 Console and CLI surface
- [ ] Commands renamed (14 in `/usr/bin`, 3 in `/usr/sbin`); `--help` texts say Tlania; firstboot dialog titles; `tlania-change-language`
- [ ] Docs/help updated for each renamed command
- [ ] Verify: each command runs `--help`/no-arg without error in the container
Evidence:

### T6.8 Version bookkeeping
- [ ] Each spec: Release bumped, `%changelog` entry "Renamed from issabel-X; part of Tlania 0.1.0 alpha" (older entries untouched)
- [ ] `Obsoletes: issabel-X < V-R` and `Provides: issabel-X = %{version}-%{release}` verified with `rpm -qp --obsoletes --provides`
- [ ] `elastix-*` Obsoletes/Provides/Conflicts kept as they were
Evidence:

### T6.9 Static analysis and regression after rename
- [ ] `php -l`, PHPCompatibility, ShellCheck, PHPStan vs the T4.10 baseline: no new finding
- [ ] All repo test suites green on PHP 8.5 and with `php=appstream`
- [ ] Docker stack full run (rehearsal only): harness, battery, smoke, CRUD, module pages
- [ ] Differential check: for each renamed CLI command, same stdout/stderr/exit code as the `pre-rename` one modulo the name map
Evidence:

### T6.10 Hold point
- [ ] `tlania` branches are NOT merged to `main` yet: merge happens at T7.12 after the migration work, in all repos together
Evidence:

### T6.11 Licensing clean-up before going public (added 2026-11-21, found by T1.3)
Specs: S4, S11 · Risk: item 3 (legal) · must be closed before T11.6
- [x] `tlania-reports` billing_rates `jqueryTooltip.js` ("todos los derechos reservados", no license): replace with jQuery UI tooltip (already shipped) or own code; test the page
- [x] IRANSans (farsi_rtl theme): replace with Vazirmatn (OFL-1.1) unless its license allows redistribution
- [x] Neon admin theme (base of tania/tania2/tania3 CSS/JS): research 2026-11-21: Envato Regular License clause 8 forbids redistribution with source → replace with Bootstrap 3.4.1 (MIT) + own Tlania CSS (with T6.6)
- [x] AGPL-3.0 modules of tlaniaPBX (callforward, iaxsettings, managersettings, sipsettings, userman): SPDX expression and NOTICE updated; AGPL §13 source offer in the GUI footer/About (links to the public repos)
- [x] GSAP 1.9.3 (revocable no-charge license) → CSS transitions; amCharts 4.10.17 (linkware, no-sale clause conflicts with GPL) → MIT alternative (jsVectorMap/ECharts): replace before going public (decision 2026-11-21)
- [x] Upstream licenses confirmed for the "not stated" JS/font files; THIRD_PARTY.md updated
- [x] Verify: THIRD_PARTY.md of every repo has no "not stated" license left; LEGAL.md lists every non-OSI component
Evidence (T6B writer, 2026-11-21): reports bb45cff (jQuery UI tooltip, also fixes an HTML injection of the old code; headless check), security da3ac2b (amCharts → jsVectorMap 1.7.0 MIT, map behaviour kept, headless screenshot), pbx 2ccb4a5, system bdab3df, endpointconfig2 1c63267, tlaniaPBX 5a31aee1 (SPDX incl. AGPL-3.0-or-later AND AGPL-3.0-only, footer 'Código fuente / Source code' link + package version on every admin page, tests RED 20 → GREEN); license texts added for Moment.js, Roboto, toastr, DataTables Select, AmplitudeJS, JustGage, liteUploader, SweetAlert2, Unpoly, jsTree, jquery.alphanum, Recorder.js, …; GSAP only in tlania-framework (T6A). Open: tlaniaPBX bulma-checkbox.css (unknown origin) → rewrite as own CSS; framework part (Neon, GSAP, IRANSans) with T6A.

## Exit gate
- [ ] Source, package and web gates GREEN on every repo (`tlania` branch)
- [ ] Seam install green in a clean container
- [ ] No regression vs `pre-rename` in suites and static analysis

## Rollback
Delete branch `tlania` in the affected repo and re-run the tool; `main` is untouched during this phase.
