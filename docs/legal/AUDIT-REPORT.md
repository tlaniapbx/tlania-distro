# Audit report: license, copyright and authorship of the Tlania repositories

Date: 2026-11-28. Branch audited: `chore/license-compliance` (22 repositories from `debian13`; `tlania-distro` from `main`). Spanish executive version: `reports/license-audit/AUDIT-REPORT.md`.

**This report is a technical inventory and an engineering control record. It is not a legal certification of compliance and not legal advice.** A technically complete inventory is not a legal opinion (spec S12). Every statement about a license is derived from the text found in the repositories; where the text does not decide, the field is NOASSERTION and the case is in the risk register.

## 1. Summary

- 23 repositories audited; 9,566 tracked files classified (A-M) by `tools/license-audit` in dry-run.
- Headers applied: 21 commits, 1,236 files, 10,422 lines added, 0 lines deleted. Only comment lines were inserted. Original copyrights, authors, notices and exceptions were not removed.
- 20 license texts in `LICENSES/` across 22 repositories; `REUSE.toml` in 22 repositories (`tlania-distro` has none yet).
- 35 risks registered: 2 critical, 15 high, 11 medium, 5 low, 2 informational (`docs/legal/LEGAL-RISKS.md`).
- Publication readiness: 0 repositories "Ready for review", 3 "Ready with observations", 6 "Needs corrections", 13 "Needs legal review", 1 "Blocked" (tlaniaPBX).
- No repository is cleared for publication by this report. Publication to GitHub remains the owner's decision (S14).

## 2. Scope and method

| Item | Value |
|---|---|
| Repositories | 23: tlaniaPBX, tlania-framework, tlania-pbx, tlania-control-panel, tlania-my_extension, tlania-agenda, tlania-reports, tlania-security, tlania-geoip, tlania-packetbl, tlania-portknock, tlania-email_admin, tlania-prosody-auth, tlania-endpointconfig2, tlania-extras, tlania-storage, tlania-system, tlania-firstboot, tlania-config_helpers, tlania-asterisk, tlania-sounds-es-mx, tlania-release, tlania-distro |
| Tool | `tools/license-audit/audit.py --dry-run` (Python 3 standard library), 121 unit tests |
| License rule (S19) | The text of each file's own header decides its SPDX identifier ("version 2 ... any later version" is GPL-2.0-or-later; "version 2" with no later clause is GPL-2.0-only). No header means no assigned license (class L or M). Labels in LICENSE, NOTICE, README, debian/copyright never override a header |
| Edit rule (S18) | Only copyright and license header comments change; no code token changes |
| Excluded | Upstream and third-party repositories are never modified |

## 3. Files analyzed by category

A inherited unmodified, B inherited and modified, C original Tlania, D vendored, E media/binary, F generated, G legal texts, H documentation, I data/symlink/empty, J Debian packaging, K repository metadata, L unknown license or origin, M contradiction.

| A | B | C | D | E | F | G | H | I | J | K | L | M | Total |
|--:|--:|--:|--:|--:|--:|--:|--:|--:|--:|--:|--:|--:|--:|
| 92 | 648 | 1,120 | 1,204 | 2,133 | 69 | 473 | 430 | 46 | 241 | 151 | 2,930 | 29 | 9,566 |

Reading the result: 1,120 files are original Tlania work (C); of these 588 already carry the Tlania header (418 in-file, 170 by `.license` sidecar) and 532 are blocked by `needs-license-decision` (section 8). 2,930 files (class L) have no decidable license and 29 (class M) contradict other evidence; neither receives an automatic license. 2,133 media/binary files (E) never receive a code license. Header-level SPDX identifiers decided by the tool: GPL-3.0-or-later 477, GPL-2.0-or-later 357, GPL-2.0-only 346, AGPL-3.0-or-later 3, MIT 2, ISC 1; 8,379 files have none. (One tool misread, `LGPL-2.6-only` in `tlaniaPBX/superfecta/includes/rain.tpl.class.php`, is recorded as NOASSERTION.)

## 4. Headers applied and SPDX identifiers

Counted with `git log --grep 'add Tlania' --numstat` in each repository:

| Measure | Value |
|---|--:|
| Repositories with a header commit | 21 (none in tlania-asterisk and tlania-sounds-es-mx: no eligible file) |
| Header commits | 21 |
| Files with a header added | 1,236 (tlaniaPBX 478, tlania-distro 361, framework 86, system 61, security 47, email_admin 31, reports 28, pbx 24, endpointconfig2 19, release 19, packetbl 16, agenda 15, config_helpers 13, geoip 10, my_extension 6, portknock 6, extras 4, storage 3, firstboot 1, prosody-auth 1, control-panel 7) |
| Lines added / deleted | 10,422 / 0 |
| SPDX identifiers written in headers | GPL-3.0-or-later 631, GPL-2.0-or-later 308, GPL-2.0-only 293, AGPL-3.0-or-later 3, ISC 1 (5 distinct) |
| License texts in `LICENSES/` | 20 distinct (AGPL-3.0-or-later, Apache-2.0, Autoconf-exception-generic, BSD-2-Clause, BSD-3-Clause, CC-BY-SA-3.0, FSFUL, GPL-2.0-only, GPL-2.0-or-later, GPL-3.0-or-later, HPND-sell-variant, ISC, LGPL-2.1-only, LGPL-3.0-only, LGPL-3.0-or-later, MIT, OFL-1.1, PHP-3.0, Zlib, LicenseRef-Tlania-Unresolved) in 22 repositories |
| Legal documents per repository | COPYRIGHT.md in 22, REUSE.toml in 22, `docs/legal/PROVENANCE.md` in 23, NOTICE in 23, debian/copyright (DEP-5) in 22 |
| Inherited modified files recorded (class B) | 648 (`reports/license-audit/modified-files.csv`) |
| Distinct copyright holder strings found | 217 (`copyright-inventory.csv`) |

## 5. Debian, ISO and media audits

- Debian: 33 packages audited from 22 source repositories (`debian-packages.csv`); maintainer `Evert Daniel Romero Garrido <tlaniapbx@gmail.com>` in control and changelog trailers of 22 of 22; 211 correct address occurrences inside `debian/`, none of the wrong `taniapbx@` form. Structural DEP-5 check only (lintian and cme unavailable offline). Findings F01-F15 and F18.
- ISO: 45 rows (`iso-packages.csv`); no ISO was built for this audit, so the Debian closure is NOASSERTION. Gaps G1-G11, principally the source offer (G1, G2).
- Media: 54 inventory rows (`media-inventory.csv`), incidents MED-01..MED-14. No media was assigned a GPL license.
- Third party: 121 components (`third-party-inventory.csv`).

## 6. Tests and checks actually run

Only these were executed for this report (full detail in `reports/license-audit/validation-results.json`):

| Check | Result |
|---|---|
| `python3 -m pytest tools/license-audit/tests` | 121 passed |
| `python3 -m pytest rename/tests` | 47 passed, 1 skipped |
| `audit.py --dry-run` over 23 repos | 0 changes planned; 532 blocked |
| `no_issabel` source gate per repo | 20 repos have it: all 20 pass (0 hits) on the committed state after the provenance allow rule in `rename/keep.txt` was added and the gate copies were re-exported (it first failed in 16 repos because COPYRIGHT.md, `docs/legal/PROVENANCE.md` and `REUSE.toml` name the upstream; fixed, R-018); distro keeps its 27,319 baseline hits (report mode, unchanged); asterisk and release have no gate |
| Header commits additions-only (numstat) | 21 commits, +10,422 / -0 |
| Wrong email scan | 25 occurrences of `taniapbx@gmail.com` remain in tracked files, all in allowed places (tlania-distro records, history-rewrite tooling and its tests, tools/license-audit tests, one tlaniaPBX upgrade test); `tools/rewrite-history.sh:45,58` uses it as a functional default and is left unchanged on purpose (S18) |
| `REUSE.toml` present | 22 of 23 |

A REUSE pass is not license resolution: the 22 passes depend on a catch-all `LicenseRef-Tlania-Unresolved` annotation that covers about 5,800 files (for example 1,849 of 2,626 in tlania-framework), and tlania-distro itself needed its own REUSE.toml. Not executed in this report task and therefore NOASSERTION: lintian/cme, the independent verifier T11, and the token-equality check (S18), which `validate.py` ran at apply time (0 deleted lines, 0 syntax failures, 0 mode changes per the task log) but was not repeated. `reuse lint` (REUSE 6.3.0, run by the orchestrator in a scratch venv) passed on 22 of 22 repositories; tlania-distro has no REUSE.toml yet (R-030).

## 7. Per-repository table

Columns A-M are the dry-run categories; "Blocked C" are original Tlania files with no header held back for a license decision; "Header files" are files that received a header commit.

| Repo | Files | A | B | C | D | E | F | G | H | I | J | K | L | M | Blocked C | Header files | no_issabel gate | Readiness |
|---|--:|--:|--:|--:|--:|--:|--:|--:|--:|--:|--:|--:|--:|--:|--:|--:|---|---|
| tlania-agenda | 145 | 1 | 15 | 10 | - | 44 | 2 | 9 | 4 | - | 9 | 7 | 44 | - | 10 | 15 | pass | Needs legal review |
| tlania-asterisk | 52 | - | - | - | - | 2 | - | 8 | 5 | - | 22 | 7 | 8 | - | 0 | 0 | none | Ready with observations |
| tlania-config_helpers | 47 | - | - | 13 | - | 2 | - | 11 | 5 | - | 9 | 5 | 2 | - | 0 | 13 | 0 hits (gate passes) | Needs legal review |
| tlania-control-panel | 119 | 1 | 7 | 39 | - | 28 | 1 | 9 | 4 | - | 8 | 8 | 14 | - | 39 | 7 | pass | Needs legal review |
| tlania-distro | 831 | - | - | 362 | 3 | 17 | 2 | 144 | 254 | 25 | - | 9 | 15 | - | 1 | 361 | 27319 (baseline, report mode) | Needs legal review |
| tlania-email_admin | 318 | 2 | 31 | 50 | - | 66 | - | 8 | 4 | - | 16 | 6 | 135 | - | 50 | 31 | pass | Ready with observations |
| tlania-endpointconfig2 | 243 | 4 | 19 | 29 | 33 | 35 | 1 | 9 | 5 | 2 | 12 | 7 | 87 | - | 29 | 19 | pass | Needs legal review |
| tlania-extras | 70 | - | 4 | 10 | - | 6 | 1 | 10 | 4 | - | 8 | 6 | 21 | - | 10 | 4 | 0 hits (gate passes) | Needs legal review |
| tlania-firstboot | 51 | - | 1 | 13 | - | 2 | - | 9 | 4 | - | 12 | 6 | 4 | - | 13 | 1 | 0 hits (gate passes) | Needs legal review |
| tlania-framework | 2,660 | 28 | 86 | 225 | 717 | 1225 | 12 | 25 | 14 | 7 | 22 | 7 | 292 | - | 225 | 86 | 0 hits (gate passes) | Needs legal review |
| tlania-geoip | 39 | - | 1 | 9 | - | 2 | - | 9 | 4 | - | 10 | 4 | - | - | 0 | 10 | 0 hits (gate passes) | Needs corrections |
| tlania-my_extension | 66 | - | 6 | 10 | - | 7 | - | 9 | 4 | - | 8 | 8 | 14 | - | 10 | 6 | 0 hits (gate passes) | Needs legal review |
| tlania-packetbl | 70 | - | 3 | 13 | - | 2 | - | 15 | 4 | - | 10 | 5 | 18 | - | 0 | 16 | 0 hits (gate passes) | Needs corrections |
| tlania-pbx | 796 | 8 | 24 | 25 | 425 | 67 | 6 | 13 | 6 | - | 11 | 7 | 204 | - | 25 | 24 | 0 hits (gate passes) | Needs legal review |
| tlania-portknock | 35 | - | - | 6 | - | 2 | - | 8 | 4 | - | 9 | 4 | 2 | - | 0 | 6 | 0 hits (gate passes) | Needs legal review |
| tlania-prosody-auth | 42 | - | 1 | 10 | - | 2 | - | 9 | 4 | - | 8 | 6 | 2 | - | 10 | 1 | 0 hits (gate passes) | Needs legal review |
| tlania-release | 74 | - | - | 19 | - | 16 | - | 18 | 5 | - | 9 | 7 | - | - | 0 | 19 | none | Ready with observations |
| tlania-reports | 477 | 6 | 28 | 21 | 6 | 95 | 9 | 10 | 9 | - | 8 | 7 | 278 | - | 21 | 28 | 0 hits (gate passes) | Needs corrections |
| tlania-security | 399 | 4 | 47 | 42 | 4 | 95 | 9 | 9 | 6 | - | 13 | 6 | 164 | - | 42 | 47 | 0 hits (gate passes) | Needs corrections |
| tlania-sounds-es-mx | 34 | - | - | - | - | 2 | - | 8 | 4 | - | 5 | 8 | 7 | - | 0 | 0 | 0 hits (gate passes) | Needs legal review |
| tlania-storage | 64 | 1 | 3 | 11 | - | 10 | - | 9 | 4 | - | 9 | 6 | 11 | - | 11 | 3 | 0 hits (gate passes) | Needs corrections |
| tlania-system | 741 | 10 | 61 | 36 | - | 189 | 3 | 10 | 6 | - | 10 | 7 | 409 | - | 36 | 61 | 0 hits (gate passes) | Needs corrections |
| tlaniaPBX | 2,193 | 27 | 311 | 167 | 16 | 217 | 23 | 104 | 67 | 12 | 13 | 8 | 1199 | 29 | 0 | 478 | 0 hits (gate passes) | Blocked |
| **Total** | **9,566** | **92** | **648** | **1,120** | **1,204** | **2,133** | **69** | **473** | **430** | **46** | **241** | **151** | **2,930** | **29** | **532** | **1,236** | | |

## 8. Risks

35 risks in `docs/legal/LEGAL-RISKS.md`. The ones that decide publication:

- Critical: digium_phones license conflict (R-001) and about 10 GPL-2.0-only files inside GPLv3/AGPL modules in tlaniaPBX (R-002).
- High: GPL-2.0-only against GPL-3.0/LGPL-3 libraries in framework and pbx (R-004, R-005); GPL-2.0-only helpers in v3 packages (R-006); non-standard Issabel grant wording and README labels (R-007); 532 blocked C files (R-008); 2,930 L-class files (R-009); mascot and brand (R-011, R-012); ElevenLabs terms (R-013); audio without credits (R-014); the ISO source offer (R-015); vendor firmware under a blanket GPL (R-016); a broad-scope access token pasted in chat that should be revoked (R-017).
- Medium: red `no_issabel` gate (R-018), PHP-3.0 PEAR (R-019), Apache-2.0 bundles (R-020), CC-BY-SA beside GPL (R-021) and attribution gaps.

## 9. Publication readiness

Classes: Ready for review / Ready with observations / Needs corrections / Needs legal review / Blocked. Rule applied: Blocked when a critical risk is attached; Needs legal review when a high risk with "legal review: yes" is attached; Needs corrections when a failing check has a clear fix; Ready with observations when only medium or lower items remain; no repository is classed "Ready for review" because T11 and `reuse lint` have not run. The class is a triage of this inventory, not an approval.

| Class | Repositories |
|---|---|
| Blocked | tlaniaPBX |
| Needs legal review | tlania-agenda, tlania-config_helpers, tlania-control-panel, tlania-distro, tlania-endpointconfig2, tlania-extras, tlania-firstboot, tlania-framework, tlania-my_extension, tlania-pbx, tlania-portknock, tlania-prosody-auth, tlania-sounds-es-mx |
| Needs corrections | tlania-geoip, tlania-packetbl, tlania-reports, tlania-security, tlania-storage, tlania-system |
| Ready with observations | tlania-asterisk, tlania-email_admin, tlania-release |
| Ready for review | none |

Caveat: the "Needs corrections" repositories also carry medium legal items (README/NOTICE labels); their class reflects the failing gate, the lowest fixable level, not the absence of legal questions.

## 10. Pending decisions

1. Exactly 532 original Tlania files are blocked `needs-license-decision` in 15 repositories (framework 225, email_admin 50, security 42, control-panel 39, system 36, endpointconfig2 29, pbx 25, reports 21, and seven more repositories): the owner decides between GPL-3.0-or-later for each separate work and the license of the combined work (S6, S19). The task log said about 1,060; the recount does not reproduce it (R-035).
2. MED-01 (mascot Tania and pictorial art: authorship, tools, license) and MED-02 (trademark and brand policy).
3. ElevenLabs terms and plan evidence for the es-MX voice set (MED-03, G11).
4. Firmware and phone binaries in endpointconfig2 (F01, R-016); non-free-firmware in the ISO (G5).
5. ISO source offer: ship source or embed the written offer; validity of the offer for physical media (G1-G4).
6. Aggregate license of tlaniaPBX modules (digium_phones, AGPL modules, GPL-2.0-only files).
7. Chart.js embedded component notice (@kurkle/color), OFL text for the bundled fonts, attribution file for theme `tania`.
8. Revoke the broad-scope token supplied in chat (R-017) and issue a fine-grained one.
9. Done: provenance files are allow-listed in the `no_issabel` gate (R-018, closed).

## 11. Evidence index

`docs/legal/`: LICENSE-POLICY, COPYRIGHT-POLICY, HEADER-STANDARD, PROVENANCE, THIRD-PARTY, DEBIAN-LICENSE-COMPLIANCE, ISO-LICENSE-COMPLIANCE, SOURCE-DISTRIBUTION-POLICY, MEDIA-LICENSE-COMPLIANCE, LICENSE-COMPATIBILITY-MATRIX, LEGAL-RISKS, AUDIT-REPORT. `reports/license-audit/`: summary.json, repositories.csv, files.csv, copyright-inventory.csv, modified-files.csv, validation-results.json, SBOM.spdx, license-inventory.csv, third-party-inventory.csv, media-inventory.csv, debian-packages.csv, iso-packages.csv, unresolved-licenses.csv, compatibility-issues.csv.

## 11. Resolution of the files blocked by `needs-license-decision` (S20)

Update after the report above, which is a snapshot of the dry-run before this step. Method: five read-only agents compared every blocked file against the public IssabelFoundation upstream (path with reverse rename map, content similarity >= 0.6, local history) and wrote one verdict per file (`reports/license-audit/originality-verdicts.csv`, with evidence). The parent re-checked every ORIGINAL row against git history (only Tlania commits, first commit on or after 2026-11-14) and against credits in the file text.

| Repo | ORIGINAL (header assigned) | INHERITED | UNCLEAR |
|---|---:|---:|---:|
| tlania-framework | 116 | 52 | 57 |
| tlania-email_admin | 49 | 0 | 1 |
| tlania-control-panel | 32 | 0 | 7 |
| tlania-security | 27 | 0 | 15 |
| tlania-system | 19 | 0 | 17 |
| tlania-endpointconfig2 | 17 | 0 | 12 |
| tlania-reports | 19 | 0 | 2 |
| tlania-pbx | 14 | 0 | 11 |
| tlania-extras | 10 | 0 | 0 |
| tlania-storage | 9 | 1 | 1 |
| tlania-firstboot | 8 | 0 | 5 |
| tlania-prosody-auth | 6 | 0 | 4 |
| tlania-agenda | 5 | 0 | 5 |
| tlania-my_extension | 5 | 0 | 5 |
| **Total** | **336** | **53** | **142** |

- ORIGINAL files got the Tlania header ("Based on Issabel 5") and the SPDX identifier `GPL-2.0-or-later`: compatible with the GPL-2.0-only combined work, it does not narrow Tlania's own grant, and it follows the Tlania "or later" preference. This license choice is the maintainer's decision under S20 and needs legal review.
- INHERITED (53, 52 of them in tlania-framework: themes copied from upstream) and UNCLEAR (142) keep **no license** (class L). 6 vendored third-party files (Firebase JWT, Glyphicons) were moved from ORIGINAL to UNCLEAR because Tlania cannot license them.
- Evidence limit: for tlania-control-panel the public repository `IssabelFoundation/panel-issabel5` does not exist, so its 39 verdicts used the local fetched `upstream/*` refs of the archived workspace as a proxy.
- One more file, `tools/rewrite-history.sh` in tlania-distro, was blocked only by a holder-detection false positive; it got a normal GPL-3.0-or-later Tlania header.
- Checks per repo after applying: 0 deleted lines, 0 syntax failures, 0 mode changes, `no_issabel` gate 0 hits, `reuse lint` exit 0 (the `LICENSES/GPL-2.0-or-later.txt` text was added), second tool run plans 0 changes.
- Remaining open items: 195 files without license (53 inherited, 142 unclear) need either upstream evidence or a maintainer decision; R-008 is closed for the 336 resolved files and stays open for those 195.

### 11.1 Second pass: the 142 UNCLEAR files, one by one

Four read-only reviewers read every one of the 142 files and classified each mention of Issabel, Elastix or paloSanto as functional (class name, path, pattern, assertion of absence, fixture string), credit, or copied text (`reports/license-audit/unclear-resolution.csv`, with the key lines). The parent re-checked the ORIGINAL rows for credit-like lines (4 hits, all the phrase "written by tlania-export", not an authorship credit).

| Result | Files | Handling |
|---|---:|---|
| ORIGINAL | 130 | Tlania header with "Based on Issabel 5" and the SPDX identifier `GPL-2.0-or-later`, applied in 13 repos |
| DERIVED | 5 | No Tlania license: `tlania.ini` (4 directives and the first comment adapted from upstream `issabel.ini`), three identical `login.tpl` (footer credit sentence matches upstream) and the fixture `tests/fixtures/issabel5/asterisk.sql` (schema and setting texts from IssabelPBX/FreePBX) |
| THIRD_PARTY | 7 | No Tlania header: Firebase php-jwt v7.2.1 (2 files, mapped to BSD-3-Clause), Glyphicons Halflings from Bootstrap 3.4.1 (4 identical SVG, MIT per the bundled bootstrap license) and the stock DataTables English language file |

Resulting state of the 531 files first blocked by the license decision: 466 now carry a Tlania header (336 + 130), 53 inherited and 5 derived have no Tlania license because Tlania does not own them, and 7 third-party files are not Tlania's to license: the 2 Firebase php-jwt files map to their component license `BSD-3-Clause` in `REUSE.toml`, and the 4 Glyphicons SVG files already map to `MIT` (Bootstrap 3.4.1 dist; correction: an earlier version of this paragraph wrongly said they stayed under the placeholder). Section 11.2 resolves the rest. Checks per repo: 0 deleted lines, 0 syntax failures, 0 mode changes, `no_issabel` gate 0 hits, `reuse lint` exit 0, and a second tool run plans 0 changes.

### 11.2 The remaining 65 files (53 inherited, 5 derived, 7 third-party)

These files are not Tlania's work, so the resolution is attribution to their real holder and license, with evidence, and not a Tlania license. Effective license per file, read with `reuse spdx` (`reports/license-audit/inherited-derived-third-party-resolution.csv`):

| Group | Files | Effective license | Basis |
|---|---:|---|---|
| Inherited, no notice | 50 | `GPL-2.0-or-later`, holder "Issabel Foundation and contributors" | README of IssabelFoundation/framework (57989dd) and IssabelFoundation/storage (feb237d), section License: "GPLv2 or Later", quoting "either version 2 of the License, or (at your option) any later version". Their `LICENSE` file is the GPL v3 text, which that grant allows. |
| Inherited, own notice | 3 | `MIT` | `loadingoverlay.js` (Gaspare Sganga) states MIT in its own header; the tool had not recognized that header style |
| Adapted by Tlania | 4 | `GPL-2.0-or-later` | The upstream grant applies to the derived text; Tlania also holds the copyright of its own modifications |
| Third-party | 7 | 2 `BSD-3-Clause` (Firebase php-jwt), 4 `MIT` (Glyphicons from Bootstrap 3.4.1), 1 `MIT` (DataTables English language file, holder SpryMedia Limited) | Component licenses and the bundled `LICENSE-bootstrap.txt`; the DataTables mapping follows THIRD_PARTY.md and is listed for legal review |
| Unresolved | 1 | `LicenseRef-Tlania-Unresolved` | `tests/fixtures/issabel5/asterisk.sql` in tlania-system: IssabelPBX has a v3 `LICENSE` text but no per-project grant and no notice in the SQL, so there is no evidence |

So 64 of the 65 were resolved in this step and the last one in section 11.3. The attribution of the inherited files is an engineering conclusion from the upstream README, not legal advice, and is flagged for legal review (decision S21).

### 11.3 Last open file: `tests/fixtures/issabel5/asterisk.sql` (tlania-system)

Resolved by removing what was derived and keeping what is functional. The fixture imitates an Issabel 5 database dump for the restore test. Its table structure and setting identifiers (keywords, values, options) are the interface the restore must match; the descriptive texts (setting names, descriptions, categories, notification messages) came from IssabelPBX/FreePBX and were replaced by Tlania's own wording in a separate commit. `backup_issabel5_restore_test.php` gives the same output before and after the text change and after the header (normalized diff identical). The file now carries the Tlania header with `GPL-2.0-or-later` (decision S22), `no_issabel` gate 0 hits, `reuse lint` exit 0. Whether bare table structure and identifiers are protectable expression is a legal question; this conclusion is engineering and goes to legal review. With this, all 531 files first blocked by the license decision are resolved: 467 carry a Tlania header and 64 are attributed to their real holder and license.
