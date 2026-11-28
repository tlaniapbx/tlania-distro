# License compatibility matrix

Status: technical analysis for the 23 Tlania repositories, generated on 2026-11-28 from the inventories in `reports/license-audit/`. It is an engineering control document. It is not legal advice and not a certification of legal compliance; a technically complete inventory is not a legal opinion (spec S12). Every cell marked `R` and every case in section 5 needs review by qualified counsel before any publication claim.

## 1. How to read this document

Compatibility is a property of how two works are combined, not of two license names. The same pair of licenses can be fine as two programs in one image and a problem as one linked binary. Two rules are applied throughout:

- Shipping two licenses in one ISO, one package or one repository is not, by itself, a conflict. A conflict can only arise when one work is a derivative or combined work of the other, or when a license's own conditions (source offer, notices, share-alike, network clause) are not met.
- Both licenses being open source is not, by itself, compatibility. GPL-2.0-only, Apache-2.0 and PHP-3.0 are all open source and still do not combine freely.

Per-file decisions follow S19 (the text of the file's own header decides its identifier; nothing is converted). This matrix never changes a header; it tells reviewers where a combination needs a decision.

## 2. Integration modes

| Mode | Meaning | Does the license mix constrain the whole? |
|---|---|---|
| M1 Same combined work | One program or one derivative work: static link, same address space, `include`/`require` of PHP into one request, copied code, modified file | Yes. The result must satisfy every license at once (matrix in section 4). |
| M2 Linked library | Dynamic link or runtime load of a library into the program | Usually yes for GPL/AGPL (the FSF view is that dynamic linking still forms one work); LGPL, MIT, BSD, Zlib allow it under their own terms. Review needed per case. |
| M3 Separate program | Distinct executables started by one another, own process, own license | No. Each program keeps its own license; only notices and source offers per program apply. |
| M4 IPC / network protocol | Sockets, pipes, AMI, AGI, HTTP, D-Bus between independent programs | No by itself. Becomes M1 if the exchanged structures are intimately shared or one program is useless without the other's internals (review). AGPL section 13 adds a network source duty to the AGPL program only. |
| M5 Distribution aggregation | Several independent works on one medium (ISO, `.deb` pool, repository) | No. GPLv2 s.2 and GPLv3 s.5 "aggregate": the licenses of the other works do not extend. Each work's source duties still apply. |
| M6 Build dependency | A tool used to build (compiler, generator, test harness) not part of the output | No, unless the tool's output embeds its code (runtime, templates) which then is M1. |
| M7 Media | Fonts, images, audio, icons next to code | Copyright of the media is separate. A GPL code license does not license the media, and a media license does not bind the code unless the media is embedded into a combined work (for example a font compiled into a binary, review). Never assign a code license to media (S11). |
| M8 Documentation | Manuals, READMEs, man pages | Separate work. CC-BY-SA documentation next to GPL code is normally M5. Documentation embedded as source comments follows the code. |

## 3. License families found

Sources: `license-inventory.csv` (126 rows), the `LICENSES/` directory of each repo (20 distinct texts: AGPL-3.0-or-later, Apache-2.0, Autoconf-exception-generic, BSD-2-Clause, BSD-3-Clause, CC-BY-SA-3.0, FSFUL, GPL-2.0-only, GPL-2.0-or-later, GPL-3.0-or-later, HPND-sell-variant, ISC, LGPL-2.1-only, LGPL-3.0-only, LGPL-3.0-or-later, MIT, OFL-1.1, PHP-3.0, Zlib, and `LicenseRef-Tlania-Unresolved`), `third-party-inventory.csv` (121 rows) and `media-inventory.csv` (54 rows).

| Family | Where it appears (evidence) | Count in headers (dry-run, 23 repos) |
|---|---|--:|
| GPL-3.0-or-later | Tlania original code (631 headers inserted), tlania-release, config_helpers, firstboot, portknock, framework `pbxapi/lib` (Fat-Free Framework, `framework/html/pbxapi/lib/base.php:11`) | 477 files decided |
| GPL-2.0-or-later | tlaniaPBX (FreePBX lineage), tlania-geoip, tlania-packetbl | 357 |
| GPL-2.0-only | Issabel/Elastix "(GPL) Version 2" headers in agenda, control-panel, endpointconfig2, extras, my_extension, framework (211), pbx (143), system (348) | 346 |
| AGPL-3.0 (only and or-later) | tlaniaPBX modules callforward, sipsettings, userman, iaxsettings, managersettings, digium_phones, trunkbalance | 3 headers inserted by Tlania; 10 inherited in digium_phones |
| LGPL-2.1 / LGPL-3.0 | Smarty 5.8.5 and TCPDF 6.11.4 (`tlania-framework/framework/html/libs/`), phpqrcode in `tlania-pbx/modules/qr_batch` (16 files) | 50 in framework |
| MIT / Expat | jQuery 3.7.1, jQuery UI 1.14.2, Chart.js 4.6.1 (embeds @kurkle/color, "(c) 2023 Jukka Kurkela"), chartjs adapters in reports | 41 in framework |
| BSD-2 / BSD-3 | Firebase PHP-JWT, Services_JSON (header says only "BSD"), packetbl build scripts | NOASSERTION (not counted) |
| Apache-2.0 | pdfmake virtual file system with Roboto fonts (`tlania-pbx/modules/monitoring/themes/default/js/vfs_fonts.LICENSE.txt`, reports `cdrreport`), `tlania-distro/docker/tests/browser/package-lock.json` | 3 repos ship the text |
| MPL-2.0 | None found as a license text; "MPL-style" wording appears in the inherited Issabel header ("subject to the General Public License (GPL) Version 2") and is not MPL | 0 |
| CC-BY-4.0 | Font Awesome Free silhouettes in 65 derived icons per theme (`themes/tania2`, `tania3`, `ATTRIBUTION.md`) | media |
| CC-BY-SA-3.0 | Asterisk sounds and MOH, tlaniaPBX music tracks (5), tlania-sounds-es-mx audio | media |
| OFL-1.1 | Inter, Space Grotesk, IBM Plex Mono, Vazirmatn, Font Awesome 4.4.0 font files | media |
| PHP-3.0 | PEAR DB 1.12.3 (`tlaniaPBX/framework/amp_conf/htdocs/admin/libraries/pear/DB.php`), PEAR XML_Serializer/XML_Parser (`tlaniaPBX/core/XML_Unserializer.php`) | NOASSERTION (not counted) |
| Zlib | `tlania-pbx/LICENSES/Zlib.txt` | 1 repo |
| ISC | `tlania-geoip/setup/src/geoip-csv-to-dat.cpp` (UL-033) | 1 |
| Other / custom | Autoconf exception (packetbl `config.guess`), FSFUL, HPND-sell-variant, Bitstream-Vera (DejaVu fonts in TCPDF), TU-Berlin-1.0 (Asterisk), non-free-firmware blobs from Debian, `LicenseRef-Tlania-Unresolved` for files with no decidable license | see registers |

8,379 of 9,566 analyzed files carry no license in their header (categories E media, G legal texts, L unknown, etc.); these are not assigned a license (S19).

## 4. Matrix: same combined work (mode M1)

Legend: `C` compatible in one combined work (a distribution that satisfies both exists; the resulting license of the whole is in the notes below). `X` incompatible in the same work (no distribution of the whole satisfies both texts, or only by breaking one of them). `R` review needed (depends on version wording, exceptions, how the files are combined, or facts not in the repository). The matrix is symmetric: it answers whether code under the row license and code under the column license can be merged into one work, not who may relicense whom. It is generic; the case in section 5 decides.

| Row / Col | GPL-2.0-only | GPL-2.0-or-later | GPL-3.0 (only/or-later) | LGPL-2.1 | LGPL-3.0 | AGPL-3.0 | MIT | BSD-2/3 | Apache-2.0 | MPL-2.0 | CC-BY-4.0 | CC-BY-SA-3.0 | OFL-1.1 | PHP-3.0 | Zlib | custom |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| **GPL-2.0-only** | C | C | X | C | X | X | C | C | X | R | R | X | R | X | C | R |
| **GPL-2.0-or-later** | C | C | C | C | C | C | C | C | C | R | R | X | R | X | C | R |
| **GPL-3.0 (only/or-later)** | X | C | C | C | C | C | C | C | C | R | R | X | R | X | C | R |
| **LGPL-2.1** | C | C | C | C | R | R | C | C | R | R | R | X | R | R | C | R |
| **LGPL-3.0** | X | C | C | R | C | C | C | C | C | R | R | X | R | R | C | R |
| **AGPL-3.0** | X | C | C | R | C | C | C | C | C | R | R | X | R | X | C | R |
| **MIT** | C | C | C | C | C | C | C | C | C | C | C | R | R | C | C | R |
| **BSD-2/3** | C | C | C | C | C | C | C | C | C | C | C | R | R | C | C | R |
| **Apache-2.0** | X | C | C | R | C | C | C | C | C | C | R | R | R | R | C | R |
| **MPL-2.0** | R | R | R | R | R | R | C | C | C | C | R | R | R | R | C | R |
| **CC-BY-4.0** | R | R | R | R | R | R | C | C | R | R | C | R | R | R | C | R |
| **CC-BY-SA-3.0** | X | X | X | X | X | X | R | R | R | R | R | C | R | R | R | R |
| **OFL-1.1** | R | R | R | R | R | R | R | R | R | R | R | R | C | R | R | R |
| **PHP-3.0** | X | X | X | R | R | X | C | C | R | R | R | R | R | C | C | R |
| **Zlib** | C | C | C | C | C | C | C | C | C | C | C | R | R | C | C | R |
| **custom** | R | R | R | R | R | R | R | R | R | R | R | R | R | R | R | R |

Notes that fix the non-obvious cells:

- GPL-2.0-only with GPL-3.0 or LGPL-3.0 or AGPL-3.0 is `X`: GPLv2 forbids further restrictions and GPLv3 adds conditions; "only" cannot be relaxed to v3. GPL-2.0-or-later with GPL-3.0 is `C` because the or-later grant lets the combination be offered under v3 only (the GPL-2.0-or-later file stays GPL-2.0-or-later; the combined work is distributed under GPL-3.0).
- LGPL-2.1 with GPL-2.0-only is `C` through LGPL-2.1 section 3 (conversion to GPL v2 or any later version). LGPL-3.0 is GPL-3.0 plus additional permissions, so it follows GPL-3.0 in this matrix.
- AGPL-3.0 with GPL-3.0 is `C` through section 13 of each license; the combined work carries the AGPL network source duty.
- Apache-2.0 with GPL-2.0-only is `X` in the FSF's view (patent termination and indemnity terms are additional restrictions under GPLv2); with GPL-3.0 and GPL-2.0-or-later (elected v3) it is `C`. This is a published position, not a court holding: treat as legal-review.
- MPL-2.0 is `R` with the GPL family: it is compatible through the "Secondary License" mechanism (section 3.3) unless the MPL file is marked "Incompatible With Secondary Licenses"; each file must be checked.
- CC-BY-4.0 with GPL-3.0 is one-way per the FSF; it is not designed for software, so `R`. CC-BY-SA-3.0 is `X` with the GPL family in one work (share-alike requires CC-BY-SA or an explicitly compatible license, and the GPL is not on the list for 3.0); that is why Tlania keeps audio as separate data (modes M5/M7).
- OFL-1.1 is `R` with everything: it allows bundling and embedding of the font with software but forbids selling the font alone and requires the Reserved Font Name rules for modified versions.
- PHP-3.0 is `X` with the GPL family: the PHP license restricts use of the name "PHP" in derived product names and requires a specific acknowledgment, additional conditions the GPL does not allow. PEAR files marked PHP-3.0 therefore need to stay separate files and separate works, or be replaced.
- BSD-4-clause (advertising clause) is not present in the repositories and is not covered here.

## 5. Concrete Tlania cases

Evidence rows are in `reports/license-audit/compatibility-issues.csv` (CI-001..CI-014) and `unresolved-licenses.csv` (UL-001..UL-047). None of these is declared incompatible. Each is classed by what the evidence shows and marked `legal review: yes` where a decision is open.

| Case | Mode and evidence | Matrix reading | Classification | Next step |
|---|---|---|---|---|
| digium_phones: module metadata GPLv2, LICENSE GPLv3, 10 files whose header grants "GNU General Public License Version 2" but cites the Affero license in its warranty/copy text (corrected: an earlier version said AGPL headers); NOTICE does not list digium_phones among AGPL modules (CI-001, CI-003, UL-018, UL-019; `tlaniaPBX/digium_phones/module.xml`, `tlaniaPBX/digium_phones/LICENSE`) | M1: modules `include` into one PHP framework request | The three labels cannot all be true for one file set. If the AGPL headers are the grant (S19), the module is AGPL; combined with GPL-2.0-or-later files this is `C` only under v3 terms with the AGPL section 13 offer; with any GPL-2.0-only file it is `X` | Review needed, critical | Counsel decides the aggregate license; fix NOTICE to list the module (documentation only, no header change); confirm section 13 source link for the module |
| GPL-2.0-only files inside GPLv3/AGPL modules (CI-002, UL-015: about 10 files, for example `phpinfo`, `accountcodepreserve`, `extensionsettings`, `php-asmanager.php` in tlaniaPBX) | M1 if the file is included by the module's code; M3/M4 if it is a separate script | `G2o` with `G3`/`A3`/`L3` is `X` if one work | Review needed, critical | Document whether each file is a separate work or isolate it; never convert to v3 (S2) |
| tlaniaPBX AGPL modules and GPL-2.0-or-later files (CI-001/003, UL-017, UL-020) | M1 | `G2+` with `A3` is `C` (elect v3) | Compatible with conditions | Keep section 13 offer; NOTICE labels "AGPL-3.0-only" for iaxsettings and managersettings are only supported by links, confirm |
| PHP-3.0 PEAR in a GPL tree (`pear/DB.php`, `core/XML_Unserializer.php`) | M1 (PHP `include`) or vendored library | `PHP` with any GPL is `X` as one work | Review needed, high | Keep the PEAR files unmodified with their notices, as separately licensed files; confirm no relicensing and no use of "PHP" in the product name; replace if counsel advises |
| LGPL-3.0 libraries (Smarty, TCPDF, phpqrcode) against GPL-2.0-only code (CI-004, CI-005: framework 211 files GPL-2.0-only plus 50 LGPL; `tlania-pbx/modules/qr_batch` 16 phpqrcode files vs 143 GPL-2.0-only files) | M2: PHP `include`/library, same process | `L3` with `G2o` is `X` as one work. LGPL-3.0-or-later is not GPLv2-compatible; LGPL-2.1 would be `C` | Review needed, high | Check the exact version of each library notice (2.1 vs 3); if v3 only, treat the library as a separate work called through an interface or obtain counsel's view on the PHP include boundary |
| GPL-2.0-only script in a GPL-3.0-or-later package (CI-006 firstboot `tlania-admin-passwords:14`, CI-007 prosody-auth `setup/usr/share/tlania/privileged/prosodygroup:13`) | M5 inside one package, usually M3 (separate script run by sudo) | `G2o` with `G3` is `X` as one work; as separate programs it is fine | Compatible if separate programs; review needed to confirm | NOTICE states the file stays GPL-2.0-only; confirm it does not link into the v3 code |
| Apache-2.0 in a GPL-2.0-only repo (pdfmake `vfs_fonts` Roboto, `tlania-pbx/modules/monitoring/themes/default/js/2_vfs_fonts.js`; agenda and reports ship `Apache-2.0` text) | Mostly M7 (font data inside a JS bundle) and a JS library served to the browser (M4 over HTTP, not linked into the PHP) | `Apa` with `G2o` is `X` as one work | Review needed, medium | Keep the Apache text and NOTICE; the browser-side bundle is a separate work from the server code; counsel confirms |
| CC-BY-SA-3.0 audio next to GPL packaging (CI-010, MED-05: `tlania-sounds-es-mx` LICENSE GPLv2, `debian/*` GPL-2.0-only, audio CC-BY-SA-3.0; tlaniaPBX 5 music tracks) | M5/M7: data package, no linking | `SA3` with any GPL is `X` as one work, but audio and packaging are separate works | Compatible as aggregation; review needed for the root `LICENSE` (it would wrongly cover the audio) and for the ElevenLabs terms | Do not put a GPL notice on the audio (S11); state scopes per file set; ElevenLabs terms are a separate decision |
| Firmware and phone binaries in endpointconfig2 under a blanket GPL-2.0-only (F01) | M7 / M5: vendor firmware shipped as data | Not a license pair: a blob with no source cannot be GPL by labeling | Review needed, high | Confirm vendor redistribution terms; remove the blanket label for those files in `debian/copyright` |
| Inherited GPL-2.0-only plus GPL-3.0-or-later in one GUI framework (CI-004) | M1 in one PHP request | `G2o` with `G3` is `X` if the files form one work | Review needed, high | Decide whether the v3 files (for example `pbxapi/lib` Fat-Free Framework) are a separate work; no header changes |
| packetbl GPLv3 `LICENSE` plus GPLv2 `COPYING` plus GPL-2.0-or-later headers (CI-009, UL-011) | One C daemon | `G2+` with `G3` is `C` (elect v3) | Compatible | Keep both texts; explain in NOTICE |
| GPL-2.0-or-later tlania-geoip with ISC converter (CI-013, UL-033) | M1 in one package | `G2+` with ISC (permissive) is `C` | Compatible | Keep the ISC notice |
| Asterisk GPL-2.0-only with linking exception built into the binary (CI-011) | M2 (modules loaded) | The exception covers listed protocols, not arbitrary GPLv3-only code | Review needed, medium | Keep exceptions; list linked libraries; counsel checks the OpenSSL case in Debian 13 (ISO-G list) |
| CC-BY-4.0 Font Awesome Free silhouettes in original icons (MED-11) | M7 | `BY4` with code is irrelevant (media); the CC-BY duty is attribution | Compatible with attribution | Add `ATTRIBUTION.md` to theme `tania` |
| OFL-1.1 fonts (MED-09) | M7 | `OFL` with code `R` only if the font is embedded in one file | Compatible with conditions | Ship the OFL text and per-family notices |

## 6. What the matrix does not decide

- It does not decide whether a particular PHP `include`, a dynamic load or an IPC exchange creates a derivative work; that is a legal question about the facts of each case.
- It does not cover Debian packages from the base distribution (their licenses are in `debian/copyright` of each package; ISO-level obligations are in `ISO-LICENSE-COMPLIANCE.md` and `SOURCE-DISTRIBUTION-POLICY.md`).
- Trademark and brand use (Tlania, Tania, Asterisk, Debian) is separate from copyright (MED-02).
- Patent terms are noted only where a license names them (Apache-2.0, GPLv3 section 11).

Related: `LEGAL-RISKS.md` (risk register), `AUDIT-REPORT.md` (executive report), `LICENSE-POLICY.md`, `THIRD-PARTY.md`.
