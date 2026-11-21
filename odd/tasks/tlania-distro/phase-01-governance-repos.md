# Phase 1 — Governance, repositories, workspace, CI
Index: [../tlania-distro.md](../tlania-distro.md) · Specs: S4, S5, S11 · Route: inline · Depends on: Phase 0 exit gate

Objective: a clean home for Tlania — new repos (private until Phase 11), new workspace folder, licenses in order, no secret in any history, CI that builds and keeps the RPMs. No code behaviour changes in this phase.

## Entry criteria
- [x] Phase 0 exit gate passed
- [x] `GITHUB_API_KEY` (account `tlaniapbx`) usable through the one-shot credential helper

## Tasks

### T1.1 Secret scan of every history to be published
Specs: S11 · Risk: item 2
- [x] `gitleaks detect --log-opts=--all --redact` on each of the 19 forks (branch `main` history only; `master` is not migrated)
- [x] Same on the umbrella content: `PBX/docker/`, `PBX/docs/`, `PBX/tools/`, `PBX/odd/`
- [x] Triage table `secrets-triage.md` (kept local, never published): real secret → rotate + remove from history; test fixture (docker dev password, fixed AMI secret of `docker/asterisk/config`) → allowlist entry in `.gitleaks.toml` with reason
- [x] Also scan for personal data that must not be public: lab IPs/phone numbers (5550101, 5550100), customer names, the gateway password
- [x] Decide what of `odd/` is published (decision: only this feature's documents, sanitized; older logs stay private in PBX/)
- [x] Verify: gitleaks exit 0 on every history that T1.4 will push
Evidence: (2026-11-21, started before the Phase 0 gate because it is read-only) triage in `/home/desarrollo/tlania-lab/secret-scan/secrets-triage.md` (local only). gitleaks 8.30.1 on `origin/main` (the local `main` branch is stale in most forks: T1.4 must use `origin/main` = `modernization`): framework 24, issabelPBX 11, endpointconfig2 7, security 5, panel 2, pbx 1, geoip 1, others 0; umbrella docker 4, docs/odd/tools 0. All are upstream-public defaults already replaced (pbxapi JWT → `pbxapijwtsecret`, framework b97dbaf; fw_ari deleted 647ac43d), fixtures, doc examples or Ember false positives: no secret to rotate. Personal data: the two phone numbers in issabelPBX docs + 11 history hits → `filter-repo --replace-text` at T1.4; lab RFC 1918 IPs kept. Open: `.gitleaks.toml` allowlist per repo + verify box at T1.4. Side finding for Phase 4: `pbxapi/index.php` sets Fat-Free `DEBUG 255` (stack traces to clients).

Evidence (2026-11-21, close): `.gitleaks.toml` committed in every repo; CI gitleaks job green on all 19 + tlania-asterisk.
### T1.2 License inventory and repair
Specs: S4, S9, S11 · Risk: none (no relicensing)
- [x] Table per repo: LICENSE file, spec `License:`, header license links, upstream license
- [x] Add LICENSE where missing: agenda, endpointconfig2, extras, firstboot, geoip, my_extension, panel-issabel5, prosody-auth — with the license their headers/upstream declare
- [x] Conflicts documented, both texts kept, nothing relicensed: packetbl (spec GPL-2.0-or-later vs GPLv3 file), bare `GPL` specs with GPLv2 header links vs GPLv3 LICENSE files
- [x] Spec `License:` normalized to SPDX expressions matching the evidence
- [x] Verify: table reviewed; `rpmlint` has no `invalid-license`
Evidence: (2026-11-21) table in `PBX/docs/baseline/licenses.md` (moves to `tlania-distro/docs/` at T1.5). 9 repos without LICENSE (firstboot, agenda, endpointconfig2, my_extension, extras, geoip, prosody-auth, panel-issabel5 — the plan list was right — plus none else). Elastix headers declare "GPL Version 2" without "or later" in 13 repos whose LICENSE file is GPLv3: SPDX `GPL-2.0-only AND GPL-3.0-or-later`, both texts kept. packetbl: GPLv3 file vs GPL-2+ spec/headers → add GPLv2 COPYING. Pending: files + spec edits in the new repos after T1.4, rpmlint.

Evidence (close): per-repo commit "chore(license): SPDX License tag…": GPLv2 text (from the Asterisk tarball, pure FSF text) added to agenda, endpointconfig2, my_extension, extras, control-panel, geoip; GPLv3 to firstboot, prosody-auth; packetbl COPYING (GPLv2) next to its GPLv3 file. SPDX per licenses.md (geoip also LGPL-2.1-or-later for geoip-api-c). First CI run failed only on rpmlint `invalid-license GPL` (build and tests green); rerun after the fix: see L12.
Evidence (CI 2026-11-21): rpmlint step green on all 19 (no invalid-license).

### T1.3 NOTICE and third-party lists
Specs: S4, S11
- [x] `NOTICE` per repo: Tlania © 2026 Evert Daniel Romero Garrido (modernization); derived from Issabel © Issabel Foundation; Issabel derived from Elastix © PaloSanto Solutions; distributed with AlmaLinux OS packages, not AlmaLinux OS, not endorsed
- [x] `THIRD_PARTY.md` per repo with name, version, license, path: Smarty 5.8.5, TCPDF 6.11.4, Font Awesome, jQuery 3.7.1, jQuery UI 1.14.2, Chart.js, Firebase JWT, Parsedown, PEAR DB 1.12.3, PEAR 1.10.18, phpagi, phpSysInfo, phpqrcode, geoip-api-c, Ember 1.5.1, Handlebars, vendored JS in reports/security/endpointconfig2
- [x] Verify: every vendored directory found by `find -name 'LICENSE*' -o -name 'COPYING*'` under libs is listed
Evidence: (2026-11-21, writer) NOTICE + THIRD_PARTY.md + SECURITY.md/CONTRIBUTING.md pointers in all 19 component repos (one commit each), full SECURITY/CONTRIBUTING, CODEOWNERS and issue templates in tlania-distro; every LICENSE/COPYING in vendored dirs mapped (framework 22, tlaniaPBX 71, pbx 1, geoip 2, packetbl 1), header/VERSION scan for files without license files; gitleaks clean, no personal data, endpoint gate green in 19. Licensing problems found → T6.11.

### T1.4 Create the GitHub repositories
Specs: S5 · Risk: item 5 · Outward-facing: private repos only; public is T11.6
- [x] Create private repos (map in the index): 19 components + `tlania-distro`, `tlania-release`, `tlania-asterisk`, `tlania-repo`
- [x] For each component: fresh clone of the fork, keep only `main`, apply `git filter-repo` if T1.1 requires, push as `main` of the new repo
- [x] Verify tree hash of new `main` head = fork `main` head (when no filter was needed) or diff = only the filtered strings
- [ ] Repo settings: description "Tlania … basada en Issabel", topics, default `main`, branch protection (CI required, no force-push), Pages on `tlania-repo`
  - (2026-11-21) descriptions and topics (tlania, pbx, asterisk, almalinux, issabel) set on all 23; default branch main. Branch protection and Pages are refused on private repos of the free plan ("Upgrade to GitHub Pro or make this repository public"): both move to T11.6, right after going public.
- [x] Old forks: left untouched and private (archive)
- [x] Verify: `gh repo list tlaniapbx` shows 23 new repos, all private
Evidence: (2026-11-21) clean single-branch clones of `modernization` (= `origin/main` in every fork, local `main` is stale) in `/home/desarrollo/github/Tlania/<repo>`; heads equal the fork `origin/main` heads before any new commit (list in L10). tlaniaPBX: `git filter-repo --replace-text` <phone>→5550101, <phone>→5550100 (history 0 hits after; tree diff vs fork = only those strings). GitHub: 10 private repos created, then the secondary rate limit for content creation blocked the rest; `~/tlania-lab/migrate/create_and_push.sh` creates the other 13 with backoff and pushes `main` (running). D19: umbrella = `tlania-distro`.

Evidence (close): all 23 created (13 after a ~1 h secondary rate limit, one request per 20 min), all private; 19 components + tlania-distro + tlania-asterisk pushed, origin/main = local HEAD. Repo settings (topics, branch protection, Pages) still open.
### T1.5 New workspace folder
Specs: S3 · Risk: none
- [x] `/home/desarrollo/github/Tlania/` with clones named as the repos; remotes `origin` = tlaniapbx/tlania-*, `upstream` = IssabelFoundation/<old>
- [x] `tlania-distro/` umbrella receives: `docs/` (research 01-06), `docker/` (moved from PBX level), `tools/phpcs/`, `odd/tasks/tlania-distro*` (this plan; PBX keeps a pointer file)
- [x] `Tlania/CLAUDE.md` rewritten: new paths, names, `main` default everywhere, CI description, gotchas kept
- [x] Hooks/skills paths (`php8-check`, `asterisk22-check`) checked against the new folder
- [x] Verify: `make -C tlania-distro/docker smoke DOCKER="sudo docker"` passes unchanged (pure move)
Evidence: workspace `/home/desarrollo/github/Tlania/` with the 19 component clones (origin = tlaniapbx/tlania-*, upstream = IssabelFoundation/<old>), `tlania-distro` umbrella (commit 269f364: docs/research, docs/baseline, docker/ without node_modules, tools/phpcs config, the plan; README es, LICENSE GPLv3, NOTICE, .gitleaks.toml), `Tlania/CLAUDE.md`. The plan's working copy moved to `tlania-distro/odd/tasks/` (PBX keeps a pointer file). docker/: build context = workspace root (`context: ../..`, per-Dockerfile `.dockerignore`), module layers get a `tar --transform` stream mapping `tlania-<repo>` → old folder names, Dockerfiles unchanged except 5 COPY lines. Open: smoke run (needs docker build) and hooks/skills check.
Evidence (2026-11-21, smoke worker): on a snapshot of the repos just before the rename (the scope of T1.5: a pure move) `make build` + the 10 module layers rc=0 (92 min); smoke framework 19/19, issabelpbx all PASS, controlpanel 25/27 (2 = issabelPBX login 302 to the SSO page, a known limit of the smoke script). Ran as compose project tlania-smoke with a subnet override (compose.yaml fixes 172.30.0.0/24, held by the old issabel-dev stack); old images kept as <tag>-pre-t15. Skills php8-check/asterisk22-check are path-independent (run on a given path). On today's HEAD the Dockerfiles still read issabel-*.spec → Phase 6 W8.

### T1.6 CI in the new repos
Specs: S5 · Risk: item 5
- [x] Copy `.github/workflows/el10.yml` + `.github/ci/el10.sh`; triggers: `main`, `tlania`, PRs
- [x] Sibling checkouts use the same branch name as the running ref, falling back to `main` (today hard-coded `ref: main`, el10.yml:49,56) — needed for the atomic rename branch of Phase 6
- [x] New deploy keys for private siblings (`TLANIA_FRAMEWORK_DEPLOY_KEY`, `TLANIA_EMAIL_ADMIN_DEPLOY_KEY`); removed at T11.6
- [x] Upload built RPMs as artifacts on success (today only failure logs)
- [x] Delete upstream `main.yml` (`asternic/rpmbuild@centos8`, fails on every push)
- [x] Add `gitleaks` and `rpmlint` jobs
- [x] Verify: green run on all 19 repos with RPM artifacts present
Evidence: shared files in `~/tlania-lab/repo-files/` (el10.yml, el10.sh, .gitleaks.toml) committed in all 19 repos ("ci: Tlania EL10 workflow…"): triggers main/tlania/PR; sibling clone of the same branch else main with TLANIA_* deploy keys; PHP matrix `appstream-8.4` (new el10.sh variant: AlmaLinux 10.3 `php8.4-*` packages) + `remi-8.5`; RPM artifacts on success; gitleaks job (8.30.1, sha256-checked) and rpmlint (fails only on invalid-license); upstream main.yml/el8-rpm.yml removed. 18 test sibling paths changed to `../tlania-<repo>`: affected tests pass in the Tlania layout (agenda, reports r1, extras, pbx modules, system email_restore, my_extension, panel web_actions, geoip update), gitleaks with in-tree config exit 0 on all 19. Deploy keys generated (`~/tlania-lab/keys/deploy/`, 0600), to install when the repos exist. Open: keys/secrets, green runs.

Evidence (close): read-only deploy keys on tlania-framework (id 170644346) and tlania-email_admin (170644349); secrets TLANIA_FRAMEWORK_DEPLOY_KEY / TLANIA_EMAIL_ADMIN_DEPLOY_KEY in the 19 repos.
Evidence: push runs 44886958130…44887036716 all success (matrix appstream-8.4 + remi-8.5, gitleaks, rpmlint); RPM artifacts uploaded on appstream-8.4.

### T1.7 Project files for a public project
Specs: S11
- [x] `SECURITY.md` (how to report, supported versions), `CONTRIBUTING.md` (branch/commit convention, tests required), issue templates, `CODEOWNERS` in the umbrella; short pointer files in each component repo
- [x] Verify: files present; links resolve
Evidence: same commits as T1.3 (links to tlania-distro resolve once public, T11.6).

## Exit gate
- [ ] 23 private repos with green CI and artifacts
- [x] gitleaks clean on all of them
- [x] Workspace `Tlania/` operational (docker smoke green)
- [x] LICENSE + NOTICE + THIRD_PARTY in every repo

## Rollback
Delete the new repos (they hold no unique work yet); PBX/ is untouched.
