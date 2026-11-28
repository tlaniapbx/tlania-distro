# Debian packaging licence audit (T6 / S11)

Date: 2026-11-28. Scope: `debian/` of the 22 repositories under `~/github/Tlania/` that carry
packaging, plus the test-only `tlania-distro/docker/deb-build/hello/debian/` (the 23rd repository,
`tlania-distro`, has no Debian source package of its own). Read-only audit; no repository was modified.

**This is an engineering inventory, not legal advice or a legal certification.** Where the evidence
does not decide a licence the answer is `NOASSERTION` and the item is listed under "Needs legal
review". No licence was assigned by this audit.

Companion data: `reports/license-audit/debian-packages.csv` (one row per binary package, 33 rows;
`issues` holds the finding IDs below). Baseline: T0 inventory (2026-11-28).

## 1. Method and limits

- Parsed every `debian/copyright` with a script (not committed): header fields, stanza fields, every
  `License:` name against a standalone paragraph or inline text, `Files:` globs against `git ls-files`,
  ownership of each tracked file by the last matching stanza.
- Compared the licence wording in the first 4000 bytes of each tracked file with the licence of the
  stanza that owns it (GPL/LGPL/AGPL version and "or later" wording only; `LICENSE`, `COPYING`,
  `NOTICE`, `README`, `debian/`, `*.md|txt|po|html` skipped).
- Read `control`, `changelog`, `rules`, `source/format`, `patches/`, `*.docs`, `*.install`,
  `lintian-overrides`, plus `LICENSE`, `NOTICE`, `THIRD_PARTY.md`, `README.md` of each repository.
- Not done: `lintian`, `cme check dpkg-copyright` and `licensecheck` are not installed here, so DEP-5
  validity is a structural check, not a tool verdict. No network: upstream names of the Issabel repos
  are taken from the T0 remotes list, and statements about Debian's `common-licenses` (no AGPL) are
  from memory and unverified. Binary files (images, audio, firmware) were not inspected for embedded
  metadata. Headers are checked only for files that carry any (see section 4).
- Asterisk 24.0.0 tarball was available locally (`~/tlania-lab/build-asterisk/dl/`); its SHA-256
  matches `tlania-asterisk/sources/tlania-asterisk.sha256`. It was listed and sampled, not scanned in full.

## 2. Summary

| Check | Result |
|---|---|
| `debian/copyright` present and `Format:` URL correct (22 + hello) | yes, all (`debian/copyright:1`) |
| `Files:` stanzas have `Copyright` and `License`; every referenced licence has a paragraph | yes, all |
| Licence text complete (full text or `/usr/share/common-licenses/` reference) | no: 5 paragraphs in 2 repos (F05) |
| `Files:` globs match tracked files | yes, except tarball-only globs in asterisk and sounds-es-mx (F15) |
| Maintainer `Evert Daniel Romero Garrido <tlaniapbx@gmail.com>` in `control` and every changelog trailer | yes, 22/22 (hello uses `Tlania Project <packages@tlania.invalid>`, F12) |
| `Upstream-Contact` = same identity | yes, 22/22 |
| Wrong email `taniapbx@` inside any `debian/` file | none (211 correct occurrences); remains outside `debian/` (F13) |
| Source format | 20 `3.0 (native)`, 2 `3.0 (quilt)` (asterisk, sounds-es-mx) |
| Patches | 1 patch in the whole set: `tlania-asterisk/debian/patches/reproducible-build-h.patch` (F18) |
| Original holders (Issabel Foundation, PaloSanto, Elastix lineage, FreePBX/Schmooze) kept | yes as collective names; individual and third-party holders incomplete in tlaniaPBX (F02, F08) |
| Mismatches between stanza licence and file headers | 20 files in 3 repos (F03) |

Positive observations: every repository repeats "Nothing was relicensed", a disclaimer of Debian
endorsement, and the Issabel/Elastix lineage in `NOTICE`; the `tlania-pbx` changelog (33-43) and
`tlania-security` changelog (36) record removal of components with "Asterisk-only" or unknown licence
and of media without origin; `tlania-asterisk` and `tlaniaPBX` ship the upstream licence/credit files
of sounds and MOH (`tlania-asterisk/debian/rules:125-135`).

## 3. Per-repository table

`std` = no structural finding. Finding IDs are in section 4. Licence/holders are as declared in the
`Files: *` stanza; third-party stanzas are listed in the CSV.

| Repo | Binary packages | Declared (`Files: *`) / other stanzas | DEP-5 | Findings |
|---|---|---|---|---|
| tlania-agenda | tlania-agenda | GPL-2.0-only / Expat, Apache-2.0 | ok | F06 F08 F10 F11 |
| tlania-asterisk | tlania-asterisk (+ -dev, -odbc, -dahdi, sounds-core-en, moh) | GPL-2.0-only with Asterisk-linking-protocols exception / TU-Berlin-1.0, BSD-3-Clause, GPL-2.0-or-later (pjproject), CC-BY-SA-3.0 | ok | F09 F10 F11 F15 F18 |
| tlania-config_helpers | tlania-config-helpers | GPL-3.0-or-later | ok | F03 F06 F08 F10 F14 |
| tlania-control-panel | tlania-control-panel | GPL-2.0-only / Expat | ok | F06 F08 F10 F11 |
| tlania-distro (hello) | tlania-hello | GPL-2+ | ok (minimal) | F12 |
| tlania-email_admin | tlania-email-admin | GPL-2.0-only AND GPL-3.0-or-later / Expat, sieve-php note | ok | F06 F08 F10 F11 |
| tlania-endpointconfig2 | tlania-endpointconfig2 | GPL-2.0-only / Expat | ok | F01 F06 F08 F10 F11 |
| tlania-extras | tlania-extras | GPL-2.0-only / Expat, GPL-2.0-or-later | ok | F06 F08 F10 F11 |
| tlania-firstboot | tlania-firstboot | GPL-3.0-or-later | ok | F03 F06 F08 F10 |
| tlania-framework | tlania-framework, -themes-extra | GPL-2.0-only AND GPL-3.0-or-later / 8 more licences (LGPL, OFL, CC-BY-SA, Bitstream-Vera, BSD, Expat) | partial | F05 F06 F08 F10 F11 F14 |
| tlania-geoip | tlania-geoip | GPL-2.0-or-later / ISC | ok | F08 F10 |
| tlania-my_extension | tlania-my-extension | GPL-2.0-only / Expat | ok | F06 F08 F10 F11 |
| tlania-packetbl | tlania-packetbl | GPL-2.0-or-later / FSFUL, HPND, Autoconf exception | ok | F07 F08 F10 |
| tlania-pbx | tlania-pbx | GPL-2.0-only AND GPL-3.0-or-later / LGPL-3.0-or-later, Apache-2.0, Expat | ok | F06 F08 F10 F11 |
| tlaniaPBX | tlaniapbx | GPL-2.0-or-later AND GPL-3.0-or-later / AGPL-3.0 (-only, -or-later), LGPL, BSD, PHP-3.0, CC-BY-SA-3.0, Expat | partial | F02 F03 F05 F06 F08 F10 F11 F13 |
| tlania-portknock | tlania-portknock | GPL-3.0-or-later | ok | F03 F08 F10 |
| tlania-prosody-auth | tlania-prosody-auth | GPL-3.0-or-later / GPL-2.0-only (one helper) | ok | F03 F06 F08 F10 |
| tlania-release | tlania-release, -archive-keyring, tlania, -branding | GPL-3.0-or-later | ok | F08 F10 F11 F14 |
| tlania-reports | tlania-reports | GPL-2.0-only AND GPL-3.0-or-later / Expat, Apache-2.0 | ok | F06 F08 F10 F11 |
| tlania-security | tlania-security | GPL-2.0-only AND GPL-3.0-or-later / Expat | ok | F06 F08 F10 F11 |
| tlania-sounds-es-mx | tlania-asterisk-sounds-core-es, -extra-es | CC-BY-SA-3.0 / GPL-2.0-only (debian/*) | ok | F04 F06 F10 F15 |
| tlania-storage | tlania-storage | GPL-2.0-only AND GPL-3.0-or-later / Expat | ok | F06 F08 F10 F11 |
| tlania-system | tlania-system | GPL-2.0-only AND GPL-3.0-or-later / Expat | ok | F03 F06 F08 F10 F11 |

## 4. Findings by severity

### High

**F01 - tlania-endpointconfig2 ships vendor firmware and phone binaries under a blanket GPL-2.0-only.**
`debian/copyright:12` (`Files: *`, GPL-2.0-only) covers `setup/tftpboot/` (16 tracked files):
`P0S3-08-8-00.zip` (5 files dated 2007: `.bin`, `.sbn`, `.sb2`, `.loads`), `P0S3-08-4-00.loads/.sb2`,
`F0V00X600000.cfg`, `merlin2.pcm`, `RINGLIST.DAT`, `backgrounds/fanvil/*`, `backgrounds/grandstream/*`.
`debian/rules:21-22` unpacks and installs the zip. The names suggest third-party phone firmware
(vendor not verified); no `THIRD_PARTY.md` or `NOTICE` row mentions them. Redistribution right and
holder: NOASSERTION. Recommend a dedicated stanza (or removal from the package) after provenance is known.

**F02 - tlaniaPBX: holders and media under one blanket stanza.**
`tlaniaPBX/debian/copyright:17-22` lists only Evert, Issabel, PaloSanto and "FreePBX 2.x authors" for
everything not listed elsewhere. File headers name other holders that have no entry (grep of tracked
files; file counts approximate): Digium (82 files mention it), Sangoma (38), Bandwidth.com (106),
Mikael Carlsson (69), PostMet (51), Asternic (26), Coalescent Systems (10), John Fawcett (9), Astrogen,
Luke Morton, WeBRainstorm, EllisLab, Igor Okunev, Magnus Ullberg, Rob Thomas. Also 108 audio files
(for example `core/sounds`, `dictate/sounds`, `directory/sounds`, `ivr/sounds/en`,
`framework/amp_conf/sounds`) fall under `Files: *` GPL with no provenance; 5 are covered separately as
CC-BY-SA-3.0 (`tgzassets/moh/*`, `debian/copyright:24-33`). The `NOTICE`/`THIRD_PARTY.md` set is
largely mirrored in `debian/copyright` (a name check found no missing vendored library), so the gap is
mainly first-party-looking modules that carry other holders' headers.

**F03 - Stanza licence contradicts the licence wording in the file header.** Header wording is the
primary evidence (T0 L5), so these are not resolved by NOTICE or README.
- `tlania-firstboot/tlania-admin-passwords:13-14` says "(GPL) Version 2", no "or later"; owned by
  `debian/copyright:12` (`Files: *`, GPL-3.0-or-later).
- `tlania-system/setup/usr/sbin/tlania_migration.sh:6` and `tlania_migration_fpbx.sh:6` say GPL 2 or
  later; owned by `debian/copyright:13-17` (GPL-2.0-only and GPL-3.0-or-later).
- tlaniaPBX: 16 files say GPL 2 without "or later" under `debian/copyright:17` (GPL-2.0-or-later and
  GPL-3.0-or-later), e.g. `accountcodepreserve/functions.inc.php:5`,
  `digium_phones/classes/digium_phones.php:12`, `digium_phones/classes/digium_phones_firmware.php:12`;
  `trunkbalance/agi-bin/sqltrunkbal.php:12` says AGPL-3 or later under the GPL blanket.
- `tlania-config_helpers`, `tlania-portknock`, `tlania-prosody-auth`, `tlania-firstboot` declare
  GPL-3.0-or-later for `Files: *` (`debian/copyright:10,12,13,12`) while most of their files
  have no licence header and their README quotes the original "GPLv2 or later" notice
  (`README.md:76,80,77`; portknock `README.md:76-78` explains the change). The repeated sentence
  "Nothing was relicensed" conflicts with a GPL-3.0-or-later declaration over files whose own text is
  silent or older. Per-file licence of header-less files: NOASSERTION.

**F04 - tlania-sounds-es-mx: contradictory licence and provenance statements for AI-generated audio.**
`debian/copyright:11-19` declares `Files: *` CC-BY-SA-3.0, holder "2026 Evert Daniel Romero Garrido
(APBX voice project)", and says the prompts are text-to-speech output of a third-party service whose
paid-plan terms permit commercial redistribution "confirmed by the project owner, 2026-11-23"
(`debian/changelog:3-5`). No terms document, plan receipt or service version is stored in the
repository (unverified; no network). `debian/control:22-24,37-40` describes the sounds as "recorded
with the voice of Tania", which conflicts with "generated". `LICENSE` is GPL v2 text and
`README.md:75` says GPL v2; `NOTICE` has no licence statement. The Sangoma holder is only on the
tone stanza (`copyright:22-27`) although the prompt texts are an adaptation of Asterisk's CC-BY-SA
texts. Voice likeness of the mascot and the service terms: NOASSERTION.

**F05 - Licence paragraphs without full text.** DEP-5 and Debian Policy 12.5 expect the full text in
`debian/copyright` unless the licence is in `/usr/share/common-licenses/` (AGPL and OFL are not, from
memory, unverified).
- `tlaniaPBX/debian/copyright:146-148` and `150-152` (AGPL-3.0-or-later, AGPL-3.0-only): text only
  "ships as the LICENSE file of each module in /usr/src/tlaniaPBX".
- `tlaniaPBX/debian/copyright:53-56` (PHP-3.0): text by path reference.
- `tlaniaPBX/debian/copyright:78` stanza: "The header points to the license of the module it ships in".
- `tlania-framework/debian/copyright:175-178` (OFL-1.1): link and path only.
- `tlania-framework/debian/copyright:541-546` (Bitstream-Vera): summary, refers to "the full license
  text shipped with the fonts".

### Medium

**F06 - README contradicts NOTICE/debian on the licence.** `README.md` says "GPLv2 o posterior" at
agenda:83, control-panel:81, endpointconfig2:77, extras:81, my_extension:78, system:78, firstboot:80,
config_helpers:76, prosody-auth:77 (email_admin, framework, pbx, reports, security, storage use the
same line) while NOTICE/`debian/copyright` say GPL-2.0-only or GPL-3.0-or-later. Other cases:
`tlaniaPBX/README.md:9,179` (GPL v3 only) vs GPL-2+/3+/AGPL in `debian/copyright:5-8`;
`tlania-sounds-es-mx/README.md:75` (GPL v2) vs CC-BY-SA-3.0 (F04).

**F07 - tlania-packetbl: three licence statements.** `LICENSE` is GPL v3 (kept from Issabel),
`COPYING` is GPL v2, `debian/copyright:6-9` and `NOTICE:12-16` declare GPL-2.0-or-later; the sampled
headers (`packetbl.c:5-9`) say "version 2 ... or any later version". Consistent in effect, but the
package documentation points to two different full texts.

**F08 - Blanket `Files: *` with collective holders.** In most repositories `Files: *` names
"2026 Evert Daniel Romero Garrido", "Issabel Foundation and contributors", "PaloSanto Solutions S.A."
for every file not listed elsewhere. This asserts a 2026 holder for untouched upstream files and hides
individual holders in headers (e.g. `tlania-packetbl/packetbl.c:3-4`: Alvaro Cano 2017, Nicolas
Gudino 2019; Elastix-era author names in header banners). Original holders are present, but only as
collective names. No per-file claim should be added without evidence; decision belongs to the owner.

**F09 - tlania-asterisk: copyright completeness is not established.** `debian/copyright` lists gsm,
ilbc, pjproject, sounds and MOH. In the 24.0.0 tarball (2271 entries) there are further licensed
paths not listed: `addons/ooh323c/COPYING` (its own GPL-2 text), `codecs/ilbc/LICENSE_ADDENDUM`
(Google patent statement), `main/md5.c:1-3` (public domain), `codecs/gsm/COPYRIGHT`. `third-party/jansson`
and `libjwt` are downloaded at build, not bundled (`debian/rules:60`, `--with-jansson-bundled=no`).
Whether `ooh323c` is built or shipped: not verified. A full scan of the tarball is pending.

**F10 - Licence names are SPDX-style, not DEP-5 short names.** Paragraphs use `GPL-2.0-only`,
`LGPL-2.1-or-later`, `AND`/`and`, `with ... exception` (including the project-specific
`GPL-2.0-only with Asterisk-linking-protocols exception`, `tlania-asterisk/debian/copyright:18`), and
`Expat or GPL-2.0-only`. DEP-5 1.0 short names are `GPL-2`, `GPL-2+`, `Expat`, etc. Acceptance by
Debian tooling is unverified (no lintian/cme here). Not a legal defect; matters for Debian archive
submission and automatic tooling. The hello package uses `GPL-2+`.

**F11 - Images, fonts and audio are covered by the code licence.** Counts of tracked media under a
code-licence stanza, by extension, before any provenance review: framework 1196 images under
`GPL-2.0-only and GPL-3.0-or-later` (plus 330 under Expat, 12 under LGPL-2.1-or-later, 4 audio),
system 189, reports 96, security 96, email_admin 66, pbx 64 images + 40 under LGPL-3.0-or-later + 3
audio, agenda 44, control-panel 28, endpointconfig2 32 images + 3 binaries + 1 audio, tlaniaPBX 104
images + 108 audio, release 20 (branding, described as original Tlania artwork,
`tlania-release/src/branding-README.md:3-4`), asterisk 2, others 2-10. No licence is inferred for these here; licence per file: NOASSERTION until provenance is recorded. The
Font Awesome Free adaptation (CC BY 4.0, `tlania-distro/README.md:204`) is documented in
`tlania-distro` only, not in any package `debian/copyright`.

### Low

**F12 - hello package identity.** `tlania-distro/docker/deb-build/hello/debian/control:3` and
`changelog` trailer use `Tlania Project <packages@tlania.invalid>`, not the official maintainer;
`copyright:1-5` has no `Upstream-Contact` or `Source`, holder "2026 Tlania Project". Test-only
package (not part of the distribution) so low impact, but the data differs from S11.

**F13 - Residual typo email outside `debian/`.** `taniapbx@gmail.com` remains in
`tlaniaPBX/tests/upgrade/deb_upgrade_test.sh:72` and 8 files of `tlania-distro` (for example
`docs/release/audit-0.1.0-alpha.3.md:19,170`, `tests/release/rewrite_history_test.sh:40`). Git author
metadata in history also carries the typo (e.g. `tlania-framework` commit `e6da3db`); the latest
commit uses the correct address. Changelog trailers are correct.

**F14 - control Homepage/Vcs gaps.** `tlania-framework/debian/control:10` and `tlania-config_helpers`
have no `Vcs-*` fields; `tlania-release/debian/control:8` points `Homepage` at tlania-distro while
`Vcs-*` point at tlania-release.

**F15 - Globs for orig tarballs.** `tlania-asterisk/debian/copyright:23-46` (`codecs/gsm/*`, `pjproject/*`,
`sounds-en/*`, `moh/*`) and `tlania-sounds-es-mx/debian/copyright:22` (tones, `silence/*`) match no
tracked file because the content lives in the orig tarballs (SHA-256 files in `sources/`). Expected,
but not checkable from the repository alone.

**F18 - Patch licence.** The only patch, `tlania-asterisk/debian/patches/reproducible-build-h.patch`,
has a DEP-3 header (`Author`, `Forwarded: not-needed`, `Last-Update`) but no licence line. It modifies
Asterisk `build_tools/make_build_h` (GPL-2.0-only upstream) and falls under the `debian/*` stanza
(`copyright:50-54`, GPL-2.0-only). No patch exists in any other repository (22 native/quilt trees checked).

## 5. Consistency check

- Maintainer in `control`, `Upstream-Contact`, every changelog trailer: identical and correct in 22
  repositories; no `Uploaders`.
- Source headers vs `debian/copyright`: see F03; header-less files are common (roughly half or more of the files in the small Issabel repos), so the stanza licence for them is inherited, not observed.
- `debian/copyright` vs `NOTICE`/`LICENSE`: same declarations except F07; `NOTICE` of tlania-sounds-es-mx
  carries no licence line.
- `debian/rules` removes only: Asterisk static-http demo files and build trees (`rules:44-50,110`),
  the firmware zip after unpacking (endpointconfig2 `rules:22`), the `phpqrcode/tools` directory
  (`tlania-pbx/debian/rules:18`) and the `farsi_rtl` theme (`tlania-framework/debian/rules:19`); the
  last one is described in NOTICE as original work. None strips licence files of the shipped content.
- Only `tlania-asterisk`, `geoip`, `packetbl`, `portknock`, `security` install `README.md` as
  documentation; no package installs `LICENSE`, `NOTICE` or `THIRD_PARTY.md`, so third-party notices
  reach users only through `debian/copyright`.

## 6. Recommended corrections (for the owner to decide; none applied)

1. Provenance first for F01/F02/F04/F11 media and firmware; until known, record `NOASSERTION`
   in a dedicated stanza (or remove the file) instead of the blanket code licence.
2. Add full licence text (AGPL-3.0, OFL-1.1, PHP-3.0, Bitstream-Vera) inline in
   `tlaniaPBX` and `tlania-framework` `debian/copyright` (F05).
3. Add the missing holder lines of F02 to the `tlaniaPBX` stanzas that own those files, and split
   header-licence deviations (F03) into explicit stanzas.
4. Align README/NOTICE/`debian/copyright` after the owner confirms the declaration for header-less
   files (F03, F06, F07); remove or justify "Nothing was relicensed" where the declaration is newer
   than the files.
5. Fix wording in `tlania-sounds-es-mx/debian/control` ("recorded" vs generated) and add the terms
   evidence to the repository (F04).
6. Complete the Asterisk tarball scan and add ooh323c/md5.c/ILBC addendum entries if shipped (F09).
7. Replace the residual typo email in tests/docs (F13); decide whether the hello package should use
   the official maintainer identity (F12).
8. Run `lintian` and `cme check dpkg-copyright` (or `licensecheck`) on the built sources to confirm F10.

## 7. Needs legal review

- Legal effect of declaring GPL-3.0-or-later for header-less or GPL-2-headed files (F03) and of the
  "Nothing was relicensed" statement.
- Redistribution rights of the phone firmware and binaries in endpointconfig2 (F01).
- Rights in the AI-generated voice set: service terms, voice likeness of the mascot, CC-BY-SA
  relation to the Asterisk prompt texts (F04).
- Per-file licence of images, fonts and audio in all repositories (F11), including the
  Font Awesome (CC BY 4.0) adaptation outside any package.
- Treatment of the Asterisk "linking protocols" exception as a licence name (F09, F10).
- Whether the collective holder lines of F08 are sufficient for the lineage Elastix, Issabel, Tlania.
- Header-less asset and code files: NOASSERTION until the owner or counsel decides.

Unverified references: Debian `common-licenses` content (memory); the Issabel upstream repository
names in the CSV (from T0 remotes; `control-panel` and `tlaniaPBX` mappings inferred); the vendor of
`P0S3-*` firmware; the ElevenLabs terms; DEP-5 acceptance of SPDX-style names by lintian.

