# Legal review dossier for qualified counsel

Status: DRAFT prepared on 2026-11-28 for qualified counsel and the project owner. Branch `chore/license-compliance`.

This document is an engineering hand-over, not legal advice. Its author is not a lawyer. Nothing here states that any file, package, image, recording or distribution is legally cleared, compliant or incompatible. Every "engineering recommendation" is a technical suggestion that counsel or the owner may accept, change or reject. Where a fact could not be established from the repositories the text says `NOASSERTION` or "to be provided by the owner".

Scope: the risks of `docs/legal/LEGAL-RISKS.md` marked "Legal review: Yes" (R-001..R-016, R-019..R-027, R-033, and the bulk items R-008..R-010). R-017 (token hygiene), R-018, R-024, R-028..R-032, R-034 and R-035 are not legal questions and are not repeated here.

## 0. How to read this dossier

- Paths are relative to `~/github/Tlania/`; the first path component is the repository. Line numbers were re-checked on 2026-11-28 against the working trees after the header commits, so some differ from the older numbers printed in `LEGAL-RISKS.md` (the register is being updated by the parent; where a number moved the new one is given).
- Decision rules already applied by the owner (not by this document): S2 (never convert a license), S19 (the text of the file's own header decides its identifier; READMEs, LICENSE, NOTICE and `debian/copyright` labels never override it), S20, S21, S22 (files with proven Tlania origin or proven upstream grant). They are in `tlania-distro/odd/tasks/tlania-license-compliance.md`.
- "Done" lists what is already in the repositories. No header, license text or code was changed to resolve any item in this dossier (S1, S2, S18); the only content change was S22 (descriptive text of one test fixture, documented in R-008).
- Companion files to hand over are indexed in section 9.

### 0.1 Discrepancies found while verifying evidence

Counsel should know these differ from the register text:

1. `LEGAL-RISKS.md` R-013 cites `tlania-sounds-es-mx/docs/manual/15-limites-conocidos.md:15`. That file is not in the sounds repository; it is `tlania-distro/docs/manual/15-limites-conocidos.md:15`.
2. R-002 says the GPL-2.0-only files sit "inside modules with a GPLv3 or AGPL LICENSE". For `tlaniaPBX/accountcodepreserve`, `tlaniaPBX/extensionsettings` and `tlaniaPBX/phpinfo` there is no module `LICENSE` file, and `module.xml` says GPLv2, GPLv2 and GPLv2+ (`accountcodepreserve/module.xml:7`, `extensionsettings/module.xml:7`, `phpinfo/module.xml:7`). The repository root `tlaniaPBX/LICENSE:2` is GPL version 3. The combination question remains (same installed framework, root LICENSE v3) but the premise is "same repository and same PHP runtime", not "same module directory".
3. `tlaniaPBX/trunkbalance/module.xml:6` says `GPLv2+` and the module directory has no `LICENSE` file, while `tlaniaPBX/trunkbalance/agi-bin/sqltrunkbal.php:14` carries the SPDX tag AGPL-3.0-or-later (added from the file's own AGPL text at `:26`). `tlaniaPBX/NOTICE:16-17` does not list trunkbalance among the AGPL modules.
4. `tlania-email_admin` vendored libraries are not both "unspecified": `setup/usr/share/tlania/libs/email/cyradm.php:11-12` states "either version 2 of the License, or (at your option) any later version"; `.../sieve-php.lib.php:6-8` says only "Released under the GNU General Public License" with no version (it quotes SquirrelMail).
5. phpqrcode: `tlania-pbx/modules/qr_batch/libs/phpqrcode/qrencode.php:10` says "PHP QR Code is distributed under LGPL 3" and `:7` says it is based on libqrencode "distributed under LGPL 2.1"; `.../phpqrcode/LICENSE:2` is the LGPL v3 text.

---

## 1. Group A: AGPL modules and GPL-2.0 code in the tlaniaPBX tree (R-001, R-002, R-003)

Common facts: tlaniaPBX is the FreePBX-2.x lineage PHP application. Its modules are loaded into one PHP framework request (`tlania-distro/docs/legal/LICENSE-COMPATIBILITY-MATRIX.md` section 2, mode M1; this is the audit's description, not a legal finding). Root license text: `tlaniaPBX/LICENSE:2` (GPL v3). NOTICE declares "GPL-2.0-or-later AND GPL-3.0-or-later AND AGPL-3.0-or-later AND AGPL-3.0-only" (`tlaniaPBX/NOTICE:13`).

### R-001 digium_phones: four different license statements in one module (Critical)

(a) Question for counsel: the module `digium_phones` states GPL v2 in its file headers, cites the GNU Affero General Public License in the warranty boilerplate of 10 files, says GPLv2 in `module.xml` (with a link to the GPL-3.0 text) and ships a GPL v3 `LICENSE`. Which grant governs, and can the module be shipped as GPL-2.0-only?

(b) Evidence (re-read from the file text on 2026-11-28; the earlier register wording that these files "carry AGPL headers" is not supported):
- Grant sentence in the header: `tlaniaPBX/digium_phones/classes/digium_phones.php:11-12` ("This program is free software, distributed under the terms of the GNU General Public License Version 2."), author Jason Parker, Digium. By the header-text rule (S19) this reads as GPL-2.0-only.
- Boilerplate that names Affero: the warranty and copy paragraph at `.../digium_phones.php:17,19` and `.../classes/digium_phones_firmware.php:17,19`; 10 of the 28 PHP files of the module contain the word "Affero" (`classes/digium_phones_firmware_conf.php`, `classes/digium_phones_firmware_manager.php`, `classes/digium_phones_firmware_package.php`, `conf/res_digium_phone_{firmware,general,applications,devices}.php`, `conf/digium_phones_contacts.php` and the two above). This is an internal inconsistency of the header, not a grant.
- `tlaniaPBX/digium_phones/module.xml:9-10`: license element "GPLv2" and a licenselink to `gpl-3.0.txt`.
- `tlaniaPBX/digium_phones/LICENSE:2`: "Version 3, 29 June 2007" (GPL v3 text).
- `tlaniaPBX/NOTICE:16-17` lists only callforward, sipsettings, userman and iaxsettings, managersettings as AGPL modules (digium_phones is correctly not among them).
- Register: `tlania-distro/reports/license-audit/unresolved-licenses.csv` UL-018, UL-019; `compatibility-issues.csv` CI-001, CI-003 (their wording about AGPL headers in digium_phones is being corrected by the parent).

(c) Options and consequence:
1. Treat the grant sentence as controlling (S19): module is GPL-2.0-only; the Affero wording, the module.xml link and the v3 LICENSE are documented as inconsistencies; consequence: a GPL-2.0-only module in a tree with GPL-3 and AGPL modules raises the R-002 question, and no AGPL section 13 duty attaches to this module.
2. Ask the holders (Digium/Sangoma lineage) which license was intended: only they can change the grant.
3. Remove or replace the module: loss of Digium phone provisioning.
4. Counsel drafts an aggregate-license statement for the module.

(d) Engineering recommendation: option 1 as the documented position, with no header edit, because the grant sentence is the only operative statement written by the holder and a LICENSE file or metadata line cannot widen or narrow it (S19). The item moves from "AGPL network duty unmet" to "which of four statements governs", which is a smaller question.

(e) Done: header-based identifier recorded; the inconsistency is listed in `unresolved-licenses.csv`; no header, LICENSE or module.xml edited.

(f) Unlocks: a single stated license for the module and its place in the R-002 analysis.

### R-002 GPL-2.0-only files in the same installation as GPLv3/AGPL code (Critical)

(a) Question: do GPL-2.0-only files (those that say "version 2" with no later-version clause) distributed in the same package and PHP runtime as GPL-3.0 or AGPL-3.0 modules form one combined work, so that no distribution can satisfy both, or can they be documented as separate works?

(b) Evidence (headers as read on 2026-11-28):
- `tlaniaPBX/accountcodepreserve/functions.inc.php:6` ("version 2."), `module.xml:7` GPLv2.
- `tlaniaPBX/extensionsettings/page.extensionsettings.php:8` ("version 2"), `module.xml:7` GPLv2.
- `tlaniaPBX/phpinfo/page.phpinfo.php:5` ("terms of version 2 the GNU General Public"), `module.xml:7` GPLv2+ (the header text decides, S19, so the identifier is by the header wording).
- `tlaniaPBX/framework/amp_conf/htdocs/admin/libraries/php-asmanager.php:9-10` ("GNU Public License v2", copyright 2004 Matthew Asham, phpAGI); the framework includes it from `tlaniaPBX/framework/amp_conf/htdocs/admin/bootstrap.php`.
- Counterpart code: the AGPL-labeled modules of R-003 (grant by LICENSE file and module metadata, see R-003), `tlaniaPBX/trunkbalance/agi-bin/sqltrunkbal.php:14` (the one file with an AGPL-3.0-or-later tag), and root `tlaniaPBX/LICENSE:2` (v3). The digium_phones module (R-001) is itself GPL v2 by its header sentence.
- Register rows: UL-015, CI-002. Matrix reading: `LICENSE-COMPATIBILITY-MATRIX.md` section 4 (GPL-2.0-only with GPL-3.0/AGPL-3.0 is X "if one work") and section 5, row 2.

(c) Options:
1. Document each file as a separate work (separate program or loaded without forming a derivative): consequence: each keeps GPL-2.0-only, NOTICE states it; needs counsel's view on PHP `include`.
2. Ask the holders for an "or later" grant or relicense: consequence: only holders can; phpAGI is third-party (sourceforge project).
3. Replace the file with an equivalent under a compatible license (php-asmanager is a client of the Asterisk AMI): consequence: code change, tests, outside S18.
4. Remove the module (accountcodepreserve, extensionsettings, phpinfo are optional modules): consequence: feature loss.

(d) Recommendation: option 1 now as a documented position, with option 3 evaluated for php-asmanager only if counsel finds one combined work. Reason: converting to v3 is forbidden by S2 and the files are small, isolated and replaceable.

(e) Done: files identified and left unchanged; `REUSE.toml` maps them (`tlaniaPBX/REUSE.toml:34-36,182`); matrix and CSV rows written.

(f) Unlocks: whether the tlaniaPBX package can be described as one license or must be split into stanzas; whether ISO publication is blocked on tlaniaPBX.

### R-003 AGPL modules combined with GPL-2.0-or-later files; "only" labels on link evidence (High)

(a) Question: the AGPL grant for callforward, sipsettings, userman, iaxsettings and managersettings is stated by a reference in the source ("license file inside the module"), the module `LICENSE` (AGPL v3) and `module.xml` rather than by a per-file notice; is that a sufficient grant, may these modules be distributed together with GPL-2.0-or-later framework code by electing v3 for the combination, and is "AGPL-3.0-only" for iaxsettings and managersettings the right reading when `callforward` and `sipsettings` say "AGPLv3+" in `module.xml`?

(b) Evidence:
- AGPL modules and their module metadata: `tlaniaPBX/callforward/module.xml:7-10` (AGPLv3+ and agpl link); `tlaniaPBX/sipsettings/module.xml:9-10` (AGPLv3+); `tlaniaPBX/iaxsettings/module.xml:7-8` and `tlaniaPBX/managersettings/module.xml:7-8` (AGPLv3, agpl-3.0 link, no "or later" wording; `iaxsettings/LICENSE`, `managersettings/LICENSE` present); `tlaniaPBX/userman/LICENSE` present (`userman` has no `module.xml` in this tree).
- Operative grant text in these modules: the PHP files do not name a license version. For example `tlaniaPBX/callforward/functions.inc.php:4` says only "License for all code of this TlaniaPBX module can be found in the license file inside the module"; no PHP file of callforward, sipsettings, userman, iaxsettings or managersettings contains the word "Affero". The grant therefore rests on the module `LICENSE` file (`callforward/LICENSE:1-2`, `sipsettings/LICENSE`, `userman/LICENSE`, `iaxsettings/LICENSE`, `managersettings/LICENSE`: GNU Affero General Public License Version 3, 19 November 2007) plus `module.xml`. The only SPDX AGPL tags in the module directories are in two `.po` translation headers (`iaxsettings/i18n/sv_SE/LC_MESSAGES/iaxsettings.po:12`, `sipsettings/i18n/sv_SE/LC_MESSAGES/sipsettings.po:11`).
- NOTICE labels: `tlaniaPBX/NOTICE:16-17`.
- Section 13 source offer: `tlania-distro/LEGAL.md:73-80` (footer link; the footer file path is quoted from LEGAL.md, not re-verified here).
- Register: UL-017, UL-019, UL-020, CI-001, CI-003. `tlaniaPBX/callforward/module.xml:7-10` also lists a second license element (GPLv2) with a gpl-3.0 link (UL-017).

(c) Options: (1) accept "AGPL-3.0-only" for iaxsettings and managersettings as the conservative reading and describe the aggregate under v3 terms; (2) ask upstream (FreePBX/Schmooze lineage) which version they intended; (3) record both as NOASSERTION version "AGPL-3.0" until evidence exists.

(d) Recommendation: option 1 now, option 2 if the version matters to a downstream user, because "only" is the narrower reading and cannot widen a grant.

(e) Done: S19 identifiers recorded per file; NOTICE already documents the five modules; LEGAL.md section 13 text exists.

(f) Unlocks: the aggregate license sentence for tlaniaPBX and the exact module list for the network source offer.

---

## 2. Group B: GPL-2.0-only code with GPL-3.0 and LGPL-3.0 code in the Issabel-lineage packages (R-004, R-005, R-006, R-007)

Facts common to the group: the inherited Issabel/Elastix header says `(GPL) Version 2 (the "License")` with no later-version clause, so by S19 those files are GPL-2.0-only. Example: `tlania-agenda/modules/address_book/configs/default.conf.php:14,25` (SPDX tag and header text). Matrix reading: GPL-2.0-only with GPL-3.0, LGPL-3.0 or AGPL-3.0 is X "if one work" (`LICENSE-COMPATIBILITY-MATRIX.md` section 4).

### R-004 tlania-framework: GPL-2.0-only, GPL-3.0-or-later and LGPL-3.0 libraries in one PHP request (High)

(a) Question: are the GPL-2.0-only framework files, the GPL-3.0-or-later Fat-Free Framework files and the LGPL-3.0-or-later libraries (Smarty, TCPDF) one combined work, and if so how may it be distributed?

(b) Evidence:
- Declared in `tlania-framework/NOTICE:11-13` ("GPL-2.0-only AND GPL-3.0-or-later"; "Elastix 'GPL Version 2' header are GPL-2.0-only") and `tlania-framework/debian/copyright:13-17`.
- GPL-3 side: `tlania-framework/framework/html/pbxapi/lib/base.php:10,16,18` (GPL text, Fat-Free Framework).
- LGPL side: `tlania-framework/framework/html/libs/smarty/LICENSE:5-6` ("either version 3.0 of the License, or (at your option) any later version"); `tlania-framework/framework/html/libs/tcpdf/LICENSE.TXT:6-7` ("either version 3 ... or any later version").
- Counts: GPL-2.0-only 211 files, GPL-3.0-or-later 83, LGPL 50 (register R-004, from the dry run in `reports/license-audit/files.csv`).
- Register: CI-004, UL-023, UL-024.

(c) Options: (1) treat pbxapi (own subtree, own entry point) and each library as separately licensed works and state the boundaries; (2) replace or isolate Smarty/TCPDF behind an interface; (3) request an "or later" grant from holders of the GPL-2.0-only files (Elastix/PaloSanto, Issabel Foundation), who are the only ones who can give it; (4) distribute the framework under a stated aggregate license decided by counsel.

(d) Recommendation: option 1 for documentation now, with a library-boundary map (which PHP file `include`s which library) as an input for counsel. Reason: the facts about how files load decide the matter; the audit did not trace PHP includes.

(e) Done: per-file identifiers; third-party inventory in `tlania-framework/THIRD_PARTY.md`; no relabel.

(f) Unlocks: whether the framework RPM/deb can be described with a single aggregate license, and the wording of `debian/copyright`.

### R-005 phpqrcode (LGPL-3) used from GPL-2.0-only code (High)

(a) Question: does `modules/qr_batch` in `tlania-pbx` form a combined work with the phpqrcode library such that an LGPL-3.0 library cannot be used by GPL-2.0-only module code?

(b) Evidence: `tlania-pbx/modules/qr_batch/libs/phpqrcode/LICENSE:2` (v3 text); `.../phpqrcode/qrlib.php:14` (LGPL notice); `.../phpqrcode/qrencode.php:7,10` ("Based on libqrencode ... LGPL 2.1"; "PHP QR Code is distributed under LGPL 3"); register CI-005 (143 GPL-2.0-only files plus 16 phpqrcode files).

(c) Options: (1) accept the "LGPL 2.1 or later" ancestry only if upstream confirms the PHP wrapper also offers 2.1 (the file says 3); (2) isolate qr generation behind a separate process or replace with a permissively licensed generator; (3) counsel decides the PHP `include` boundary; (4) remove qr_batch.

(d) Recommendation: option 3, then option 2 only if counsel says combined. Reason: replacing a small QR generator is cheap if needed.

(e) Done: license text and notices kept; the library is already isolated in `libs/phpqrcode`; `tools` subdirectory removed in packaging (`tlania-pbx/debian/rules`, per `DEBIAN-LICENSE-COMPLIANCE.md` section 5, not re-opened here).

(f) Unlocks: whether `tlania-pbx` stays in the ISO under a mixed-license description.

### R-006 GPL-2.0-only helper scripts in packages labeled GPL-3.0-or-later (High)

(a) Question: may a separate helper script that is GPL-2.0-only be shipped inside a package whose declaration is GPL-3.0-or-later, if it runs as its own program (invoked through sudo), without relicensing it?

(b) Evidence:
- `tlania-firstboot/tlania-admin-passwords:16` (SPDX tag GPL-2.0-only) and `:29` ("(GPL) Version 2 (the "License")"); package declaration `tlania-firstboot/debian/copyright:12` (GPL-3.0-or-later).
- `tlania-prosody-auth/setup/usr/share/tlania/privileged/prosodygroup:15` and `:27` (same wording); `tlania-prosody-auth/debian/copyright` (GPL-3.0-or-later for the package).
- Register: CI-006, CI-007, UL-007, UL-008; matrix section 5 row "GPL-2.0-only script in a GPL-3.0-or-later package".

(c) Options: (1) separate stanza in `debian/copyright` and a NOTICE sentence stating the file remains GPL-2.0-only; (2) keep as is, if counsel agrees "mere aggregation"; (3) ask the Issabel holders for or-later; (4) rewrite the helper (own work, new header).

(d) Recommendation: option 1, because it changes nothing in the file and makes the scope explicit.

(e) Done: files untouched; NOTICE and `debian/copyright` stanza edits were not made by the audit (R-022 lists them).

(f) Unlocks: correct stanzas for two packages.

### R-007 Wording of the inherited "GPL Version 2" header and wrong-side README labels (High)

(a) Question: does the inherited sentence "subject to the General Public License (GPL) Version 2" grant GPL-2.0-only (no later-version option), as the owner decided under S19, or could it be read differently?

(b) Evidence: header text at `tlania-agenda/modules/address_book/configs/default.conf.php:25` and equivalents in agenda, control-panel, endpointconfig2, extras, my_extension, email_admin, pbx, reports, security, system, storage, framework; README labels "GPLv2 o posterior" (`tlania-packetbl`, `tlania-portknock` still, per R-007/R-023; others corrected); register UL-001..UL-005, UL-023, UL-025..UL-030; `NOTICE:11-12` of each repo.

(c) Options: (1) counsel confirms GPL-2.0-only; (2) counsel reads it as "GPL v2" generically and recommends asking the holders; (3) keep NOASSERTION version for these files.

(d) Recommendation: option 1; any wider reading would widen a grant the holders did not write (S2). A confirmation costs nothing.

(e) Done: S19 recorded; the READMEs that said "or later" for these repos were corrected except where listed in R-023.

(f) Unlocks: the identifier of about 346 headered files (`LICENSE-COMPATIBILITY-MATRIX.md` section 3) and the basis of all Group B conclusions.

---

## 3. Group C: PHP-3.0, Apache-2.0 and third-party libraries inside GPL trees (R-019, R-020, R-027)

### R-019 PHP-3.0 PEAR files in tlaniaPBX (Medium)

(a) Question: may PEAR files under the PHP License 3.0 (DB, XML_Serializer/XML_Unserializer, XML_Parser) be distributed as separately licensed files in a package otherwise under GPL-2.0-or-later and GPL-3.0-or-later, and does the PHP License's name restriction affect the product?

(b) Evidence: `tlaniaPBX/framework/amp_conf/htdocs/admin/libraries/pear/DB.php:12-13` and `tlaniaPBX/core/XML_Unserializer.php:13-14` (reference `php.net/license/3_0.txt`); `tlaniaPBX/debian/copyright:87,833` (License: PHP-3.0); `tlania-distro/reports/license-audit/third-party-inventory.csv`; matrix section 4 note (PHP-3.0 with GPL is X as one work).

(c) Options: (1) keep unmodified with notices as separate files (current state); (2) replace with a GPL-compatible database/XML layer; (3) obtain the PEAR project's view. (d) Recommendation: option 1 and a counsel opinion; replace only if counsel says the include forms one work, since DB.php is the core database layer (large change). (e) Done: files unmodified; text in `debian/copyright`. (f) Unlocks: whether tlaniaPBX needs a split stanza and a statement.

### R-020 Apache-2.0 pdfmake/Roboto bundles in GPL-2.0-only repos (Medium)

(a) Question: is the browser-side pdfmake virtual file system with Roboto fonts (Apache-2.0), served over HTTP to the browser, a separate work from the GPL-2.0-only server code?

(b) Evidence: `tlania-pbx/modules/monitoring/themes/default/js/vfs_fonts.LICENSE.txt:1-3` (Apache text) and `.../2_vfs_fonts.js`; `tlania-reports/modules/graphic_report/themes/default/js/vfs_fonts.LICENSE.txt` and `.../vfs_fonts.js`; `tlania-reports/modules/channelusage/themes/default/js/vfs_fonts.js`; `tlania-reports/LICENSES/Apache-2.0.txt`; `tlania-agenda/LICENSES/Apache-2.0.txt` (the agenda file that actually carries Apache code was not located in this review: to be provided by the audit owner); matrix section 5 row "Apache-2.0 in a GPL-2.0-only repo".

(c) Options: (1) accept as separate browser-side work, keep text and NOTICE; (2) replace the bundle with a font-free or differently licensed build; (3) remove the PDF export from those modules. (d) Recommendation: option 1 plus counsel confirmation; the FSF position that Apache-2.0 is incompatible with GPL-2.0-only concerns one combined work. (e) Done: license text shipped; matrix row. (f) Unlocks: NOTICE wording for three repos.

### R-027 Vendored libraries of unclear grant (email_admin) and the asterisk linking exception (Medium)

(a) Question: what license governs `sieve-php.lib.php` (which says only "GNU General Public License") and is the Asterisk linking exception, plus linking to OpenSSL from Debian, handled correctly?

(b) Evidence: `tlania-email_admin/setup/usr/share/tlania/libs/email/sieve-php.lib.php:6-8`; `.../cyradm.php:11-12`; `tlania-email_admin/debian/copyright:19,28` (stanzas and comments); `tlania-asterisk/debian/copyright:13,18-21,56` (exception, "Asterisk is distributed under the GNU GPL version 2 with the exceptions"); `tlania-asterisk/NOTICE`; register CI-008, CI-011, UL-032, F09.

(c) Options: for sieve-php: (1) keep as GPL (version unspecified), NOASSERTION version; (2) identify the upstream release and its license; (3) replace. For Asterisk: (1) keep the exception text verbatim and list linked libraries; (2) counsel analysis of OpenSSL (Debian 13 package) against GPL-2.0-only with the Asterisk exception. (d) Recommendation: do both "keep" options now; (2) for sieve-php is a quick upstream check by the owner. (e) Done: stanzas preserve the notices; no header added to asterisk files (no file has a header, UL-032). (f) Unlocks: the Asterisk package stanza and Debian archive eligibility questions in Group G.

---

## 4. Group D: files without a notice, contradictions, and decisions taken by the owner (R-008, R-009, R-010)

### R-008 The 532 original-Tlania files without header (High; register status Closed, legal flags remain)

(a) Question: is it acceptable that new Tlania files within a repository containing GPL-2.0-only code carry GPL-2.0-or-later (S20), that inherited files with no notice take the upstream README grant "GPLv2 or Later" as GPL-2.0-or-later with holder "Issabel Foundation and contributors" via `REUSE.toml` mapping (S21), and that the descriptive texts of the fixture `asterisk.sql` were rewritten to remove derived text (S22)?

(b) Evidence: `tlania-distro/odd/tasks/tlania-license-compliance.md` S20, S21, S22 and log L10-L14; `reports/license-audit/originality-verdicts.csv` (531 verdicts with the evidence), `reports/license-audit/unclear-resolution.csv` (142 reviewed file by file); the S22 change is a commit in `tlania-system` (hash in the task file; rewritten file `tests/fixtures/issabel5/asterisk.sql`); each repository `REUSE.toml`.

(c) Options: (1) accept the owner's decisions as documented; (2) counsel advises a different identifier for the new files (for example GPL-3.0-or-later cannot be combined with the GPL-2.0-only work, so the alternatives are GPL-2.0-only or leaving the repository-level license); (3) ask upstream for confirmation of the README grant for inherited files; (4) remove or rewrite files whose origin is only "inherited, no evidence".

(d) Recommendation: option 1 with an upstream confirmation request for the README grant (option 3), because a README sentence is weaker evidence than a file notice and the mapping is in `REUSE.toml`, not in the files, so it is reversible.

(e) Done: 466 files headered; 64 of 65 mapped by `REUSE.toml`; the last file resolved by S22; `unclear-resolution.csv` keeps per-file evidence; no file lost an original notice.

(f) Unlocks: removal of the "needs-license-decision" placeholder family for 15 repositories.

### R-009 Bulk files with no header (High)

(a) Question: for the tracked text files that carry no license header or only a copyright line (2,930 class L files in `files.csv`), may the project assert nothing (NOASSERTION) and rely on repository-level declarations, or must the owner obtain provenance first?

(b) Evidence: `reports/license-audit/files.csv` (category L); `unresolved-licenses.csv` UL-022, UL-035..UL-046 (counts per repository); tlaniaPBX: 395 files with a copyright line only and 904 with no header (UL-022).

(c) Options: (1) keep NOASSERTION with `LicenseRef-Tlania-Unresolved` placeholder (current); (2) per-directory provenance by git history and upstream comparison, as done for S20; (3) accept the repository-level declaration in writing as the owner's statement of grant (his own files only). (d) Recommendation: option 2 for the largest directories, option 1 meanwhile. (e) Done: placeholder `LicenseRef-Tlania-Unresolved` text and incident register. (f) Unlocks: a defensible per-repository publication statement.

### R-010 Class M files: header contradicts other evidence (High)

(a) Question: for the 29 class M files in tlaniaPBX, which statement controls: the file header or the module metadata and LICENSE?

(b) Evidence: `reports/license-audit/files.csv` (rows with category M; 29 rows found by count on 2026-11-28); related UL-013..UL-016 (core and module LICENSE vs headers: `tlaniaPBX/core/LICENSE:2` v3 versus `core/etc/http.conf` and `rtp.conf` "or later" at lines 11-12; `customcontexts/LICENSE:2`, `queues/LICENSE:2`, `superfecta/LICENSE:2` v2 versus "any later version" headers).

(c) Options: (1) S19 header text controls (current practice; the more generous "or later" header wins because it is the holder's grant in the file); (2) obtain holder confirmation; (3) counsel decides per file. (d) Recommendation: option 1 documented, option 3 for the 29. (e) Done: no automatic license. (f) Unlocks: the class M list closes.

---

## 5. Group E: media, mascot, brand and AI-generated audio (R-011, R-012, R-013, R-014, R-021, R-025)

### R-011 Tania mascot, greca art, README logo: no provenance (High)

(a) Question: on what basis may Tlania distribute and license the Tania mascot, the greca ornament and the README logo, given that authorship, tools (including any generative AI) and creation dates are undocumented, and what license may the owner grant?

(b) Evidence:
- `tlania-framework/NOTICE:17-19` ("the Tlania artwork are original work under the license of this repository").
- `tlania-framework/THIRD_PARTY.md:57-62` (mascot images, `favicon.ico` and greca "declared as the holder's own work", author, tool and date not documented; MED-01).
- Files: `tlania-framework/docs/images/tlania-logo.webp` (SHA-256 `ae5d289f23d2e44ade63734de1ff6013ea76ee1ea92d1e365821e388b980a651`), `.../cenefa-greca-escalonada-01.webp` (`74a7097a48e393cc84b8adacfdbd3aa4c3de0bb71c56256c9b8e82f0d65a6925`), identical copies in 23 repositories (MED-01); theme images under `tlania-framework/framework/html/themes/tania/images/tania/` (`tania-avatar.webp`, `tania-hero.webp`, `tania-greca-band.png`, ...).
- MED-10: the SVG marks in `tlania-release/src/branding/` are declared GPL-3.0-or-later (`tlania-release/debian/copyright:12-15`, `tlania-release/src/branding-README.md:3-4`) while the same artwork in framework is under "the license of this repository" (GPL-2.0-only declaration).
- Companion: `MEDIA-LICENSE-COMPLIANCE.md` section "Tlania logos, mascot Tania, decorative art"; `media-inventory.csv`.

(c) Options: (1) owner declares authorship and grants a license (GPL-3.0-or-later like the code; CC-BY-SA-4.0; CC-BY-4.0; or all rights reserved with a permission policy); (2) if generative AI was used, counsel advises on protectability and terms of the tool, then choose the grant accordingly; (3) replace the artwork with documented-origin art; (4) remove it from packages.

(d) Recommendation: complete `ASSET-PROVENANCE-DECLARATION.md` first (facts only the owner has). If artwork is to be reserved, do not use GPL for the mascot and logo; keep code GPL and publish the brand policy (R-012). Reason: a GPL grant lets anyone modify and redistribute the art, which conflicts with brand control.

(e) Done: inventory, MED-01/MED-10 incidents, declaration template, no asset edited; no license assigned by default (S11).

(f) Unlocks: the license mapping for about 36 theme images, 15 greca files, 46 README copies and 4 dividers (`MEDIA-LICENSE-COMPLIANCE.md` summary table).

### R-012 No trademark or brand policy (High)

(a) Question: what brand-use rules should apply to the names Tlania, Tlania PBX, Tania and the logo, and is a policy sufficient without trademark registration?

(b) Evidence: `tlania-distro/LEGAL.md:100-119` ("Marcas": only third-party marks and non-affiliation); `docs/legal/MEDIA-LICENSE-COMPLIANCE.md` section "Trademark and brand usage" (MED-02).

(c) Options: publish `TRADEMARK-POLICY-DRAFT.md` as is; edit it; do not publish and rely on GPL terms; register marks (not assumed). (d) Recommendation: counsel reviews the draft, owner approves, then publish in `LEGAL.md` and README. (e) Done: draft written, not in force. (f) Unlocks: R-011 grant choice and derivative-naming rules.

### R-013 ElevenLabs-generated Spanish voice set (High)

(a) Question: do the terms in force when the audio was generated allow commercial redistribution and sublicensing of the output under CC-BY-SA-3.0, and is the voice origin (stock, designed, cloned) and consent properly documented?

(b) Evidence: `tlania-sounds-es-mx/debian/copyright:11-22` (Files: * CC-BY-SA-3.0; comment: "speech generated with ElevenLabs text to speech (model eleven_v4) from the project's own voice"; "confirmed by the project owner, 2026-11-23"); `tlania-sounds-es-mx/README.md:71-75,94-95`; `tlania-sounds-es-mx/debian/changelog:3-5`; `tlania-sounds-es-mx/debian/control:23,39` ("recorded with the voice of Tania"); `tlania-distro/docs/manual/15-limites-conocidos.md:15`; pinned release hashes `tlania-sounds-es-mx/sources/tlania-sounds-es-mx.sha256`; release is private (`tlania-sounds-es-mx/sources/get-orig.sh:20`). Generator and inventories outside the 23 repositories: `~/github/APBX/scripts/generar_voces.py`, `~/github/APBX/voces-es/inventario-core-24.csv`, `inventario-extra-24.csv` (exist; contents not re-audited here, see `MEDIA-LICENSE-COMPLIANCE.md` section 5.1). No plan, terms version, invoice or voice-origin record is stored.

(c) Options: (1) owner supplies dated terms snapshot, plan proof and voice-origin evidence; counsel confirms CC-BY-SA-3.0 is permitted; (2) relicense the audio under a different license the terms allow; (3) re-record or regenerate with documented rights; (4) withdraw the audio from the ISO.

(d) Recommendation: option 1 using the ElevenLabs section of `ASSET-PROVENANCE-DECLARATION.md`; keep GPL off the audio. Reason: the declaration costs the owner minutes and decides whether the share-alike claim can stand.

(e) Done: separation of scopes (GPL packaging vs CC-BY-SA audio) documented; SHA-256 pins; the control text "recorded" vs "generated" is flagged in F04 but not changed.

(f) Unlocks: statement on the audio license, `debian/control` wording, and ISO inclusion of the set.

### R-014 Audio without credit or license: 108 prompts (tlaniaPBX) and 3 music WAV (tlania-pbx) (High)

(a) Question: can these recordings be redistributed, given no credit or license and the precedent that FreePlay Music tracks were removed because their license was Asterisk-only?

(b) Evidence: `tlaniaPBX/core/sounds`, `dictate`, `directory`, `ivr`, `pbdirectory`, `speeddial`, `framework/amp_conf/sounds` (MED-06); `tlania-pbx/setup/asterisk/moh/` three WAV: `do_tlania_dream_of_electric_sheep.wav`, `la_terminal.wav`, `little_tlania.wav`; `tlania-pbx/debian/changelog` (FreePlay removal) and `tlania-distro/LEGAL.md` (removed components list around line 90-110); MED-06, MED-07.

(c) Options: (1) provenance evidence from upstream FreePBX/Issabel; (2) owner declares own recordings; (3) replace with Asterisk CC-BY-SA prompts; (4) remove. (d) Recommendation: option 2 for the three Tlania-named WAV (owner knows), option 1 then 3 for prompts. (e) Done: inventory only. (f) Unlocks: ISO media list.

### R-021 CC-BY-SA audio next to a GPLv2 root LICENSE (Medium)

(a) Question: is the scope statement (GPL-2.0-only for packaging, CC-BY-SA-3.0 for audio) sufficient given a root `LICENSE` with GPL v2 text?
(b) Evidence: `tlania-sounds-es-mx/LICENSE`, `NOTICE`, `README.md:71-75`, `debian/copyright:11,23,31`; CI-010, MED-04, MED-05, UL-031.
(c) Options: (1) per-file-set scope text plus LICENSE/CREDITS inside the audio tarballs; (2) rename root license file; (3) counsel review. (d) Recommendation: option 1 with counsel read. (e) Done: scopes documented in `debian/copyright` and README. (f) Unlocks: next audio release credits.

### R-025 About 2,500 inherited raster images, Silk Icon probable files and branding double license (Medium)

(a) Question: is a blanket statement that inherited UI images come from the Issabel/Elastix distributions enough, and do files matching the Silk Icon Set (CC-BY-2.5) need attribution?
(b) Evidence: `tlaniaPBX/framework/README.md:34` (Silk Icon Set CC-BY-2.5 attribution); Silk-named files `tlania-framework/framework/html/images/` (e.g. `user_add.png`, `telephone_key.png`); `tlania-release/debian/copyright:12-15`; MED-08, MED-10, MED-12.
(c) Options: (1) checksum comparison with Silk 1.3 then attribution; (2) accept blanket in writing; (3) replace. (d) Recommendation: option 1 (cheap, offline once the Silk archive is available) then 2 for the rest. (e) Done: inventory. (f) Unlocks: attribution lines in `debian/copyright`/NOTICE.

---

## 6. Group F: ISO source obligations, firmware and notices (R-015, R-016, R-026)

### R-015 ISO carries no source; written offer lives outside the ISO (High)

(a) Question: is a written offer for the Debian binaries (valid for three years) that is published in `LEGAL.md` and linked to third-party sources, but not stored on the ISO, sufficient for GPLv2 section 3 and GPLv3 section 6 when the ISO is distributed as physical or downloaded media?

(b) Evidence: `tlania-distro/LEGAL.md:121-145` (offer text at `:135-145`); `tlania-distro/iso/sources-list.sh:9-10` (header says the offer is not part of SOURCES.md); the ISO top-level file list `tlania-distro/iso/build-iso.sh:425` (`/tlania /LICENSE /NOTICE /SOURCES.md /packages.tsv /netinst-packages.tsv`, no offer, no source); `tlania-distro/iso/build-iso.sh:422-424` copies LICENSE, NOTICE and the TSV files; `tlania-distro/iso/sources-list.sh:50-60` (Debian rows point at sources.debian.org and snapshot.debian.org); `docs/release/repository.md:251` (`deb-src` disabled by default, per audit; file not re-opened here); G1, G2, G3.

(c) Options: (1) embed the offer text (English plus Spanish) in the ISO and in `SOURCES.md`; (2) ship a source ISO or per-package source tarball set for the exact versions; (3) both; (4) rely on network access (6(d)) with documented equal access. See `ISO-SOURCE-OFFER-DRAFT.md`.

(d) Recommendation: option 3 in two steps: embed the offer first (small, in `iso/build-iso.sh`), then retain a source set per release. Reason: the offer text must be where the binary is; third-party archives are not under the project's control.

(e) Done: offer text exists in `LEGAL.md`; SOURCES.md maps each binary to source package and version; build is pinned to snapshot.debian.org (`iso/lib/iso-build.sh:114-120,132-141`); nothing built or changed by the audit.

(f) Unlocks: publication of any ISO or release candidate.

### R-016 Vendor firmware and phone binaries under a blanket GPL-2.0-only (High)

(a) Question: what are the redistribution terms of the firmware and binaries in `tlania-endpointconfig2/setup/tftpboot/`, and may they be listed as GPL-2.0-only?

(b) Evidence: `tlania-endpointconfig2/debian/copyright:12` (Files: *, blanket stanza); `tlania-endpointconfig2/debian/rules:20-22` (installs `setup/tftpboot/` and unpacks `P0S3-08-8-00.zip`); 16 tracked files under `setup/tftpboot/` (`P0S3-08-8-00.zip`, `P0S3-08-4-00.loads`, `P0S3-08-4-00.sb2`, `F0V00X600000.cfg`, `merlin2.pcm`, `RINGLIST.DAT`, `backgrounds/`...); F01 in `DEBIAN-LICENSE-COMPLIANCE.md`. Vendor and holder: NOASSERTION (names suggest phone firmware, not verified).

(c) Options: (1) owner/upstream identifies vendor and terms; dedicated stanza; (2) remove from the package and let the user fetch; (3) replace with generated configs only. (d) Recommendation: option 1; if terms are not found, option 2. Reason: a binary with no source cannot be GPL by label. (e) Done: audit only. (f) Unlocks: endpointconfig2 stanza and ISO inclusion.

### R-026 Non-free-firmware redistribution, netinst mapping, SBOM licenses, copyright-file preservation (Medium)

(a) Question: what notices and license inventory must accompany the Debian `non-free-firmware` packages and the netinst `/firmware` content on the ISO, and are Debian's `/usr/share/doc/*/copyright` files sufficient?

(b) Evidence: `tlania-distro/iso/lib/iso-build.sh:132-141` (Components: main non-free-firmware); `tlania-distro/iso/packages/installer-extras.list:9-10,38-39` (intel-microcode, amd64-microcode); `tlania-distro/iso/lib/iso-build.sh:544-562` (`netinst_list` writes name, version, architecture only); `tlania-distro/iso/sbom.sh:74-76` (licenseConcluded, licenseDeclared, copyrightText all NOASSERTION); no copyright-preservation test in `tlania-distro/iso/tests/` (listed: build_inputs, closure, iso_layout, lab_key, lists, preseed, product_version, sbom, snapshot, upgrade); G4..G7.

(c) Options: inventory firmware licenses from `/usr/share/doc/*/copyright`; add a closure check; ship a notices file. See `ISO-SOURCE-OFFER-DRAFT.md` section 5. (d) Recommendation: inventory plus check, because the data is available at build time. (e) Done: policy text in `SOURCE-DISTRIBUTION-POLICY.md`; no script changed. (f) Unlocks: a real per-release license inventory.

---

## 7. Group G: Debian copyright stanzas and package labels (R-022, R-023, R-033)

### R-022 Stanza licenses contradict file headers; media under code licenses (Medium)

(a) Question: how should `debian/copyright` describe files whose header differs from the stanza license (20 files in 3 repositories) and the images, fonts and audio covered today by code-license stanzas?
(b) Evidence: F03 and F11 in `DEBIAN-LICENSE-COMPLIANCE.md`; `tlania-firstboot/tlania-admin-passwords:29` vs `tlania-firstboot/debian/copyright:12`; tlaniaPBX 16 "version 2" files vs `tlaniaPBX/debian/copyright:17`; `tlaniaPBX/trunkbalance/agi-bin/sqltrunkbal.php:14` vs the GPL blanket; media counts in F11 (framework 1,196 images under the code stanza).
(c) Options: narrow `Files:` globs and split media stanzas to `NOASSERTION`/own license; leave blanket with disclaimer. (d) Recommendation: split stanzas after counsel answers Groups A and B. (e) Done: audit only. (f) Unlocks: Debian-archive-grade copyright files.

### R-023 README, NOTICE and LICENSE disagree (Medium; some items need counsel)
(a) Question: which text states the license of a header-less package (config_helpers, firstboot, prosody-auth, geoip, portknock, packetbl, sounds-es-mx) and may "GPL-3.0-or-later" be declared over files that carry no notice? (b) Evidence: `tlania-config_helpers/debian/copyright:10`, `tlania-firstboot/debian/copyright:12`, README lines 76-80 (config_helpers), 80 (firstboot), 77 (prosody-auth) per F03/F06; `tlania-packetbl/LICENSE:2` (v3), `tlania-packetbl/COPYING:2` (v2), `tlania-packetbl/packetbl.c:5-9`; UL-006..UL-011. (c) Options: declare per file by evidence; declare owner-chosen license for own original files only; leave NOASSERTION. (d) Recommendation: own original files only, never over inherited text. (e) Done: S19 headers for eligible files. (f) Unlocks: README corrections.

### R-033 Collective holders in blanket stanzas; tlaniaPBX holders incomplete (Low, legal flag F02)
(a) Question: are the collective holder lines ("Issabel Foundation and contributors", "PaloSanto Solutions S.A.", "FreePBX 2.x authors") sufficient, or must individual holders named in headers (Digium, Sangoma, Bandwidth.com, Mikael Carlsson, PostMet, Asternic and others) be listed? (b) Evidence: `tlaniaPBX/debian/copyright:17-34` (holders listed include Digium, Sangoma, Bandwidth.com, Astrogen, PostMet, Asternic, Mikael Carlsson, Coalescent, John Fawcett, Luke Morton, WeBRainstorm, Igor Okunev, Magnus Ullberg); F02 (counts per name are in `DEBIAN-LICENSE-COMPLIANCE.md`). Note: more holders are listed now than F02 recorded, so F02 needs a re-run. (c) Options: complete from headers only; keep collective with a "and other contributors" clause. (d) Recommendation: complete from headers, never invent. (e) Done: lines above. (f) Unlocks: final holder list.

---

## 8. Checklist of questions for counsel (one page)

1. digium_phones (R-001): four statements (header GPL v2, Affero boilerplate, module.xml GPLv2, LICENSE v3); which governs and can it ship as GPL-2.0-only.
2. GPL-2.0-only files with GPL-3/AGPL code in tlaniaPBX (R-002, R-003): separate works or one work; is a grant by LICENSE file reference sufficient for the AGPL modules, and is "AGPL-3.0-only" the right reading for iaxsettings and managersettings.
3. Framework combination (R-004): are GPL-2.0-only, GPL-3.0-or-later and LGPL-3.0 libraries (Smarty, TCPDF) one work.
4. phpqrcode (R-005): LGPL-3 under GPL-2.0-only module code.
5. GPL-2.0-only helpers in v3 packages (R-006): stanza and NOTICE wording.
6. "(GPL) Version 2" header (R-007): confirm GPL-2.0-only.
7. S20/S21/S22 decisions (R-008): GPL-2.0-or-later for verified-original files; README grant for inherited files; S22 rewrite.
8. Header-less and class M files (R-009, R-010): acceptable handling.
9. PHP-3.0 PEAR (R-019) and Apache-2.0 bundles (R-020): separate works; any name restriction.
10. Vendored libraries and Asterisk exception with OpenSSL (R-027).
11. Mascot, greca, logo (R-011): license choice and effect of generative AI use.
12. Brand policy (R-012): review `TRADEMARK-POLICY-DRAFT.md`.
13. ElevenLabs voice (R-013): terms, sublicensing under CC-BY-SA-3.0, voice consent.
14. Uncredited audio (R-014) and CC-BY-SA vs GPL scopes (R-021); inherited images and Silk (R-025).
15. Source offer sufficiency (R-015): validity, duration, commercial use, 6(d) equivalent access; review `ISO-SOURCE-OFFER-DRAFT.md`.
16. Firmware (R-016, R-026): vendor terms; non-free-firmware notices.
17. Debian stanzas (R-022, R-023, R-033): split media; holder lists.
18. Independence wording versus Debian (`NOTICE:8-9`).

Owner actions that precede or accompany counsel: complete `ASSET-PROVENANCE-DECLARATION.md`; approve or edit `TRADEMARK-POLICY-DRAFT.md`; approve the source-distribution policy (`SOURCE-DISTRIBUTION-POLICY.md` section 4).

## 9. Index of evidence files to hand over

In `tlania-distro/docs/legal/`: `LEGAL-RISKS.md`, `LICENSE-COMPATIBILITY-MATRIX.md`, `MEDIA-LICENSE-COMPLIANCE.md`, `ISO-LICENSE-COMPLIANCE.md`, `SOURCE-DISTRIBUTION-POLICY.md`, `DEBIAN-LICENSE-COMPLIANCE.md`, `THIRD-PARTY.md`, `PROVENANCE.md`, `AUDIT-REPORT.md`, `LICENSE-POLICY.md`, `HEADER-STANDARD.md`; and the drafts `TRADEMARK-POLICY-DRAFT.md`, `ASSET-PROVENANCE-DECLARATION.md`, `ISO-SOURCE-OFFER-DRAFT.md`.

In `tlania-distro/reports/license-audit/`: `unresolved-licenses.csv`, `compatibility-issues.csv`, `files.csv`, `license-inventory.csv`, `third-party-inventory.csv`, `media-inventory.csv`, `iso-packages.csv`, `debian-packages.csv`, `originality-verdicts.csv`, `unclear-resolution.csv`, `inherited-derived-third-party-resolution.csv`, `copyright-inventory.csv`, `modified-files.csv`, `repositories.csv`, `SBOM.spdx`, `summary.json`, `validation-results.json`.

Decision log: `tlania-distro/odd/tasks/tlania-license-compliance.md` (S1..S22, L1..L14).

Per repository: `LICENSE`, `NOTICE`, `COPYRIGHT.md`, `REUSE.toml`, `debian/copyright`, `THIRD_PARTY.md` (where present) for tlaniaPBX, tlania-framework, tlania-pbx, tlania-firstboot, tlania-prosody-auth, tlania-email_admin, tlania-endpointconfig2, tlania-asterisk, tlania-sounds-es-mx, tlania-release, tlania-reports, tlania-agenda.

Not verified in this review (no network, not opened): upstream license texts and vendor terms; ElevenLabs terms; Silk Icon Set checksums; the admin-UI footer file cited by `LEGAL.md`; `docs/release/repository.md:251`; the agenda file that carries Apache-2.0 code; whether any PHP `include` joins the libraries named in Groups A to C.
