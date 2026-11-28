# Legal risk register

Generated 2026-11-28 for the 23 Tlania repositories. This register is a technical control document. It is not legal advice and it is not a legal certification of compliance or a legal opinion; a technically complete inventory is not a compliance finding (spec S12). Items flagged "Legal review: Yes" need a decision by qualified counsel or by the rights holder before any publication claim. Fields that could not be derived are NOASSERTION.

## 1. Method and sources

Merged inputs: `unresolved-licenses.csv` (47 rows, UL-001..UL-047), `compatibility-issues.csv` (14 rows, CI-001..CI-014), media incidents MED-01..MED-14 (`docs/legal/MEDIA-LICENSE-COMPLIANCE.md`, `media-inventory.csv`), ISO gaps G1..G11 (`ISO-LICENSE-COMPLIANCE.md`), Debian findings F01..F15 and F18 (`DEBIAN-LICENSE-COMPLIANCE.md`, `debian-packages.csv`), the dry-run of `tools/license-audit` over the 23 repositories (`files.csv`), and checks executed for this report (`validation-results.json`). Related rows are grouped into one risk; the source IDs are in the Evidence column so no row is lost. The bulk "no header" rows UL-035..UL-046 are grouped in R-009 and the repeated README/NOTICE rows UL-025..UL-030 in R-007.

Severity scale:

| Level | Meaning |
|---|---|
| Critical | A distribution may break a license condition or two licenses may be mutually exclusive in one work; blocks publication until decided |
| High | Likely obligation gap or unproven right to redistribute; needs a decision or evidence before release |
| Medium | Documentation, attribution or label defect with a clear fix; or a combination that probably works but is unproven |
| Low | Conformance or hygiene |
| Informational | Recorded, no action expected |

Totals: Critical 2, High 15, Medium 11, Low 5, Informational 2 (35 risks).

## 2. Critical

| ID | Severity | Description | Repo | File or path | Evidence | License | Impact | Recommendation | Status | Legal review |
|---|---|---|---|---|---|---|---|---|---|---|
| R-001 | Critical | digium_phones: module metadata says GPLv2, LICENSE is GPLv3, 10 files carry AGPL headers, NOTICE does not list the module as AGPL | tlaniaPBX | digium_phones/module.xml; digium_phones/LICENSE; 10 AGPL-headed files | UL-018, UL-019, CI-001 | AGPL-3.0-or-later (headers) vs GPL-2.0 vs GPL-3.0 (labels) | Aggregate license of the module unknown; AGPL section 13 network source duty may be unmet; cannot claim a single license | Counsel decides the aggregate license; fix NOTICE (documentation only); confirm the section 13 source link; no header change | Open | Yes |
| R-002 | Critical | About 10 GPL-2.0-only files inside GPLv3/AGPL modules (phpinfo, accountcodepreserve, extensionsettings, php-asmanager.php) | tlaniaPBX | module directories with GPLv3 or AGPL LICENSE | UL-015, CI-002 | GPL-2.0-only vs GPL-3.0 / AGPL-3.0 | If one combined work, no distribution satisfies both: possible incompatibility (not declared) | Document each file as separate work or isolate it; never convert to v3 (S2) | Open | Yes |

## 3. High

| ID | Severity | Description | Repo | File or path | Evidence | License | Impact | Recommendation | Status | Legal review |
|---|---|---|---|---|---|---|---|---|---|---|
| R-003 | High | AGPL modules combined with GPL-2.0-or-later files; iaxsettings and managersettings labeled AGPL-3.0-only on link evidence only | tlaniaPBX | callforward, sipsettings, userman, iaxsettings, managersettings, trunkbalance | UL-017, UL-019, UL-020, CI-001, CI-003 | AGPL-3.0-only/-or-later with GPL-2.0-or-later | Combination is distributable only under v3 terms with section 13 offer | Document aggregate license; keep source link in UI footer; confirm version evidence | Open | Yes |
| R-004 | High | Framework mixes GPL-2.0-only (211 files), GPL-3.0-or-later (83) and LGPL (50) in one PHP request | tlania-framework | framework/html/pbxapi/lib (Fat-Free, GPL-3), libs/smarty, libs/tcpdf (LGPL-3) | CI-004, UL-023, UL-024 | GPL-2.0-only, GPL-3.0-or-later, LGPL-3.0-or-later | Possible incompatible combination if one work | Review the combined framework; confirm library versions; no header change | Open | Yes |
| R-005 | High | phpqrcode (LGPL-3, 16 files) used from GPL-2.0-only code | tlania-pbx | modules/qr_batch | CI-005 | LGPL-3.0 vs GPL-2.0-only | Not compatible by itself if linked as one work | Review linking mode; keep qr_batch isolated if needed | Open | Yes |
| R-006 | High | GPL-2.0-only helper script distributed in a package labeled GPL-3.0-or-later | tlania-firstboot; tlania-prosody-auth | tlania-admin-passwords:14; setup/usr/share/tlania/privileged/prosodygroup:13 | CI-006, CI-007, UL-007, UL-008 | GPL-2.0-only vs GPL-3.0-or-later | A v2-only file cannot be redistributed as v3-or-later | Keep file GPL-2.0-only; state in NOTICE; confirm it runs as separate program | Open | Yes |
| R-007 | High | Inherited Issabel/Elastix header 'subject to the General Public License (GPL) Version 2' is non-standard wording; READMEs said 'GPLv2 or later' | agenda, control-panel, endpointconfig2, extras, my_extension, email_admin, pbx, reports, security, system, storage, framework | default.conf.php:9-10 and equivalents; README labels | UL-001..UL-005, UL-023, UL-025..UL-030 | GPL-2.0-only (decided by header text, S19) | Wrong side of 'only' versus 'or later' would widen a grant the holder did not give | Confirm the wording means GPL-2.0-only; the label 'GPLv2 o posterior' still appears in packetbl and portknock READMEs (packetbl headers are GPL-2.0-or-later; portknock is under review) | Partly mitigated; decision pending | Yes |
| R-008 | High | About 532 category C files (original Tlania, no header) blocked: needs-license-decision because the repo contains GPL-2.0-only code | 15 repos (framework 225, email_admin 50, security 42, control-panel 39, system 36, endpointconfig2 29, pbx 25, reports 21, firstboot 13, storage 11, prosody-auth 10, my_extension 10, extras 10, agenda 10, distro 1) | dry-run `blocked` rows in files.csv | S6, S19; odd log T4 (says about 1,060; not reproduced) | Undecided: GPL-3.0-or-later vs the license of the combined work | These files have no header; no license is assigned until the owner decides | Decided under S20: GPL-2.0-or-later for files with verified originality; files that are inherited or unclear stay without license until upstream evidence or a maintainer decision | Closed: 466 files headered (336 + 130 after the file-by-file review); 53 inherited, 4 adapted and 7 third-party files are attributed to their real holder and license (S21, 64 of 65); the last one (`tlania-system` tests/fixtures/issabel5/asterisk.sql) was resolved by rewriting its derived texts (S22); nothing from the original 531 remains open, only the legal-review flags | Yes |
| R-009 | High | Many tracked text files with no license header or only a copyright line | tlaniaPBX (1,199 class L), framework 292, system 409, reports 278, pbx 204, security 164, email_admin 135, others | files.csv category L (2,930 files) | UL-022, UL-035..UL-046 | NOASSERTION | Origin and license cannot be stated; class L gets no automatic license | Provenance check per directory; incident register; never assign by README | Open | Yes (bulk) |
| R-010 | High | 29 class M files (header contradicts other evidence) | tlaniaPBX | files.csv category M | S7 | NOASSERTION | Contradiction unresolved | Incident register; counsel decides | Open | Yes |
| R-011 | High | Tania mascot, greca art and README logo have no provenance or per-asset license; AI use neither stated nor excluded | tlania-framework (and 23 identical README copies) | docs/images/tlania-logo.webp (23 copies); framework themes images; NOTICE:17-19 | MED-01 | NOASSERTION | Cannot claim the artwork is cleared or GPL; trademark and mascot reuse undefined | Holder statement of authorship and tools; per-asset license decision | Decision pending (user) | Yes |
| R-012 | High | No Tlania trademark or brand policy; GPL grants do not cover name, logo or Tania | tlania-distro | LEGAL.md section Marcas | MED-02 | n/a | Derivatives may use the name or mascot without a stated rule | Publish a brand policy; decide mascot reuse | Decision pending (user) | Yes |
| R-013 | High | ElevenLabs rights rest on an owner confirmation; no plan, terms version or voice origin stored | tlania-sounds-es-mx | debian/copyright (Files: * comment); README.md; docs/manual/15-limites-conocidos.md:15 | MED-03, G11, F04, UL-031 | CC-BY-SA-3.0 (declared) | Redistribution and share-alike claims on generated audio unproven | Store terms and plan evidence; counsel reviews; keep GPL off the audio | Open | Yes |
| R-014 | High | 108 prompt recordings in tlaniaPBX and 3 music WAV in tlania-pbx have no credit or license; blanket GPL is unsupported | tlaniaPBX; tlania-pbx | core/sounds, dictate, directory, ivr, pbdirectory, speeddial; setup/asterisk/moh/*.wav | MED-06, MED-07 | NOASSERTION | Possible third-party audio; same class as the removed FreePlay tracks | Provenance evidence or removal before release | Open | Yes |
| R-015 | High | ISO carries no source; GPL source for Debian binaries depends on a written offer held in LEGAL.md (Spanish, not inside the ISO) and third-party sites | tlania-distro / ISO | LEGAL.md:135-143; iso/sources-list.sh:9-10; iso/build-iso.sh:418-421 | G1, G2, G3 | GPL-2.0, GPL-3.0, LGPL | Source obligations (GPLv2 s3, GPLv3 s6) may be unmet for physical media | Counsel confirms offer validity; embed offer text in the ISO or ship source; decide the source distribution policy | Open | Yes |
| R-016 | High | Vendor firmware and phone binaries under a blanket GPL-2.0-only | tlania-endpointconfig2 | debian/copyright blanket stanza; firmware directories | F01 | NOASSERTION | A blob without source cannot be GPL by label; redistribution terms unknown | Confirm vendor terms; separate stanza | Open | Yes |
| R-017 | High | Written secret hygiene: a personal access token with very broad scopes was pasted in chat (value not stored anywhere in the repos) | external | odd log L8 | L8 | n/a | Credential exposure | Revoke and issue a fine-grained token limited to the 23 repositories | Open (user action) | No |

## 4. Medium

| ID | Severity | Description | Repo | File or path | Evidence | License | Impact | Recommendation | Status | Legal review |
|---|---|---|---|---|---|---|---|---|---|---|
| R-018 | Medium | no_issabel source gate fails in 17 repos after the legal files were added: COPYRIGHT.md, docs/legal/PROVENANCE.md and REUSE.toml mention the upstream name (required provenance references) | config_helpers, extras, firstboot, framework, geoip, my_extension, packetbl, pbx, tlaniaPBX, portknock, prosody-auth, reports, security, sounds-es-mx, storage, system, distro | tests/no_issabel_test.sh run per repo (1-9 hits each; distro 27,319 hits mostly baseline docs) | validation-results.json V04 | n/a | CI gate red; deleting provenance would violate S1 | Add these paths to rename/keep.txt and re-export the gate copies; do not remove provenance text | Closed: allow rule added to rename/keep.txt, gate copies re-exported, 0 hits in 20 repos | No |
| R-019 | Medium | PHP-3.0 PEAR files (DB, XML_Serializer, XML_Parser) in GPL trees | tlaniaPBX | framework/amp_conf/htdocs/admin/libraries/pear/DB.php; core/XML_Unserializer.php | third-party-inventory.csv | PHP-3.0 | PHP-3.0 is not GPL-compatible as one work | Keep unmodified with notices; counsel; replace if needed | Open | Yes |
| R-020 | Medium | Apache-2.0 components (pdfmake vfs Roboto fonts) in GPL-2.0-only repos | tlania-pbx, tlania-reports, tlania-agenda | modules/monitoring/themes/default/js/vfs_fonts.LICENSE.txt; cdrreport | third-party-inventory.csv | Apache-2.0 vs GPL-2.0-only | Incompatible in one work per FSF view; browser-side bundle is likely separate | Keep text and NOTICE; counsel confirms | Open | Yes |
| R-021 | Medium | CC-BY-SA audio next to GPLv2 root LICENSE; mixed scopes in one package | tlania-sounds-es-mx | LICENSE; NOTICE; debian/copyright; sources/get-orig.sh | CI-010, MED-04, MED-05, UL-031 | CC-BY-SA-3.0 and GPL-2.0-only | Root LICENSE could be read as covering the audio; attribution incomplete | Keep scopes explicit per file set; add LICENSE/CREDITS in tarballs | Open | Yes |
| R-022 | Medium | Debian copyright stanzas contradict file headers in 20 files; images, fonts and audio covered by the code license | tlaniaPBX, framework, config_helpers, firstboot, prosody-auth and others | debian/copyright | F03, F11 | as stated | Misleading machine-readable licenses | Narrow the Files globs; split media stanzas | Open | Yes |
| R-023 | Medium | README, NOTICE, LICENSE disagree on the license (config_helpers, firstboot, prosody-auth, geoip, portknock, packetbl, sounds-es-mx) | as listed | README.md; NOTICE; LICENSE; COPYING | UL-006, UL-009, UL-010, UL-011, F06, F07 | varies | Users read the wrong license | Correct labels in documentation only after the header evidence | Open (README labels in packetbl and portknock not yet reconciled) | Yes (some) |
| R-024 | Medium | Embedded and bundled third-party code without complete notices (Chart.js embeds @kurkle/color; OFL text missing for Inter, Space Grotesk, IBM Plex Mono, Font Awesome 4.4.0; theme tania lacks icon attribution; Entypo license from upstream only) | tlania-framework | framework/html/libs/js/chart.js; themes/*/fonts/tania/LICENSE.md; themes/tania/images/tania/icons | MED-09, MED-11, MED-13, THIRD-PARTY.md | MIT, OFL-1.1, CC-BY-4.0 | Attribution and license-text conditions not met | Add the license texts and ATTRIBUTION.md | Open | No |
| R-025 | Medium | About 2,500 inherited raster images, flags and wallpapers have blanket evidence only; probable Silk Icon Set (CC-BY-2.5) files without attribution; MED-10 branding carries two licenses | framework and 13 module repos; tlania-release | image directories; tlania-release/debian/copyright:12-15 | MED-08, MED-10, MED-12 | NOASSERTION | Per-file provenance unknown | Sample-based provenance check or accept the blanket claim in writing | Open | Yes |
| R-026 | Medium | Debian non-free-firmware redistributed without license inventory; netinst packages not mapped to sources; SBOM licenses all NOASSERTION; /usr/share/doc copyright preservation untested | tlania-distro / ISO | iso/lib/iso-build.sh:131-133; iso/sbom.sh:74-76 | G4, G5, G6, G7 | proprietary redistributable | Notice and source mapping gaps | Inventory firmware licenses; add a closure check | Open | Yes (G5) |
| R-027 | Medium | email_admin vendored libs of unspecified GPL version inside a GPL-2.0-only package; asterisk: no file header, linking exception to keep | tlania-email_admin; tlania-asterisk | cyradm.php, sieve-php.lib.php; whole asterisk repo | CI-008, CI-011, UL-032, F09 | unspecified | Version of third-party grant unknown | Identify upstream license; keep exceptions | Open | Yes |
| R-028 | Medium | Headers inserted in 1,236 files were not independently verified (T11 pending); reuse lint run by the orchestrator: 22 of 22 exit 0 | all | validation-results.json V08, V09, V10 | T11 | n/a | Residual error risk in the header commits | Run the independent verifier and reuse lint | Open | No |

## 5. Low

| ID | Severity | Description | Repo | File or path | Evidence | License | Impact | Recommendation | Status | Legal review |
|---|---|---|---|---|---|---|---|---|---|---|
| R-029 | Low | Wrong email taniapbx@gmail.com remains in 15 tracked files (14 in tlania-distro, 1 test in tlaniaPBX) | tlania-distro; tlaniaPBX | tlaniaPBX/tests/upgrade/deb_upgrade_test.sh:76; docs/legal/*, tools/license-audit/* | S4, F13 | n/a | Residual typo; most hits document the typo itself | Fix the test value; keep the documented mentions | Open | No |
| R-030 | Low | tlania-distro has no REUSE.toml or LICENSES/ yet | tlania-distro | repo root | S10 | n/a | reuse lint would fail for the umbrella repo | Add REUSE.toml in a follow-up commit | Open | No |
| R-031 | Low | Tool misreads '@version 2.6.4' as LGPL-2.6-only | tlaniaPBX | superfecta/includes/rain.tpl.class.php | TOOL-01 | NOASSERTION | False identifier in dry-run output (not applied; recorded as NOASSERTION in files.csv) | Fix the detector and add a test | Open | No |
| R-032 | Low | Debian packaging details: Licence texts without full text (5 paragraphs), residual SPDX-style names, hello package identity, Homepage/Vcs gaps, tarball globs, patch license | several | debian/copyright, debian/control | F05, F10, F12, F14, F15, F18 | as stated | Policy conformance only | Fix in the packaging cycle | Open | No |
| R-033 | Low | Blanket Files: * with collective holders; individual holders incomplete in tlaniaPBX | most repos; tlaniaPBX | debian/copyright | F02, F08 | as stated | Holder completeness not established | Complete holders where evidence exists; never invent | Open | Yes (F02) |

## 6. Informational

| ID | Severity | Description | Repo | File or path | Evidence | License | Impact | Recommendation | Status | Legal review |
|---|---|---|---|---|---|---|---|---|---|---|
| R-034 | Info | Mixed GPL-2.0-only and GPL-2.0-or-later in system; GPL-2.0-or-later with ISC in geoip; packetbl texts; distro vendored test code | tlania-system; tlania-geoip; tlania-packetbl; tlania-distro | per CI rows | CI-009, CI-012, CI-013, CI-014, UL-012, UL-033, UL-034, UL-047 | as stated | No incompatibility expected | Record per file; keep texts | Accepted | No |
| R-035 | Info | odd log T4 said about 1,060 blocked files; the file-level recount gives 532 | audit | files.csv | summary.json | n/a | Explained: the earlier figure counted the reason string in the JSON reports, which appears about twice per blocked file (1,062 / 2 = 531, plus one); 532 is the file count | none | Closed | No |

## 7. Source-ID coverage

| Source | IDs | Where merged |
|---|---|---|
| unresolved-licenses.csv | UL-001..UL-047 | R-001, R-002, R-003, R-004, R-006, R-007, R-009, R-013, R-021, R-023, R-027, R-034 |
| compatibility-issues.csv | CI-001..CI-014 | R-001..R-006, R-021, R-027, R-034 |
| media incidents | MED-01..MED-14 | R-011, R-012, R-013, R-014, R-021, R-024, R-025 (MED-14 test-fixture WAVs and MED-13 are low and grouped in R-024/R-025) |
| ISO gaps | G1..G11 | R-015, R-026, R-013 (G11), R-023 (G10) |
| Debian findings | F01..F15, F18 | R-016, R-022, R-023, R-027, R-029, R-032, R-033 |
| This task | V04, V06, V07, V08..V10, TOOL-01, T4 count | R-018, R-028, R-029, R-030, R-031, R-035 |

## 8. Review status

- Legal review required: R-001, R-002, R-003, R-004, R-005, R-006, R-007, R-008, R-009, R-010, R-011, R-012, R-013, R-014, R-015, R-016, R-019, R-020, R-021, R-022, R-023, R-025, R-026, R-027, R-033 (partly), and the compatibility cases in `LICENSE-COMPATIBILITY-MATRIX.md` section 5.
- No risk here has been resolved by changing a header, converting a license or editing code (S1, S2, S18).
- Publication readiness per repository is in `AUDIT-REPORT.md`; the register is the reason behind each classification.
