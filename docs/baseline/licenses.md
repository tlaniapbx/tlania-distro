# License inventory of the 22 components (T1.2, T20.5d)

Regenerated 2026-11-29 (T20.5d) from `official/main` of the 22 components (fetched the same day, exported with
`git archive`; after the T19.1 switch every component `main` has the same tree as its `debian13` tip). The 2026-11-23 table
was out of date in 20 rows because the SPDX header work added `GPL-2+` and `other` headers to files that had none. Tips read:
tlania-framework 3fba19916d, tlania-firstboot dd7865d612, tlania-config_helpers 771370cd07, tlaniaPBX 01b1d0ddf8, tlania-pbx 9e2bd68267, tlania-system 02211198fa, tlania-security b18a0fda26, tlania-email_admin c8161b51a6, tlania-reports aefa173d79, tlania-agenda d2a170c904, tlania-endpointconfig2 5d683aa62b, tlania-my_extension 6e431159fa, tlania-extras 34676fda2b, tlania-storage 29ac954022, tlania-geoip 932a66a1c2, tlania-packetbl b8bee298af, tlania-portknock 2948cb20f2, tlania-prosody-auth cc366985d2, tlania-control-panel 34ac5a51fa, tlania-asterisk bcf03726af, tlania-release 8f58840cdc, tlania-sounds-es-mx 33597a2e48.
Headers counted in first-party source (`.php .sh .py .pl .js .tpl .c .cpp .go .lua .agi`, excluding `libs/`, `vendor/`,
`pear/`, `smarty/`, `build/`, `debian/`) with `tools/legal/header_count.py <workspace-root>` (test:
`tools/legal/header_count_test.sh`); "Headers" gives the header forms found and the number of files read, files
without a header are the rest. `LICENSE-file` is the FreePBX-lineage line "License for all code of this module can be
found in the license file inside the module directory"; `other` is a non-GPL header (SPDX tag, MIT/BSD/Apache, mostly
vendored code inside first-party directories, each covered by THIRD_PARTY.md). The first count (T1.2, 2026-11-21) read the
AlmaLinux 10 forks by hand; differences are files added or rewritten since then (tests, Debian helpers) and the
"version 3 of the License, or later" form now counted as GPL-3+. Nothing is relicensed (S4, S9): this table only
records evidence and the SPDX expression each package must state.

Header forms found:
- **Elastix/Issabel header**: "The contents of this file are subject to the General Public License (GPL) Version 2 … http://www.opensource.org/licenses/gpl-license.php" (no "or later") → counted as GPL-2.
- **Issabel 4/5 header**: "GNU General Public License … either version 3 of the License, or (at your option) any later version" → GPL-3+.
- **issabelPBX** (FreePBX lineage): mostly "either version 2 … or any later version" → GPL-2+.

| Repo | LICENSE file on `main` (T1.2 state) | EL spec `License:` (`el10-final`) | Headers (files) | Upstream license | SPDX for the spec | debian/copyright | Notes |
|---|---|---|---|---|---|---|---|
| framework | GPL-3.0 text | GPL | GPL-2: 30, GPL-2+: 74, GPL-3+: 87, other: 10 (of 262 files) | IssabelFoundation/framework LICENSE GPLv3 | `GPL-2.0-only AND GPL-3.0-or-later` | `tlania-framework` · `GPL-2.0-only and GPL-3.0-or-later` | conflict documented (both texts kept) |
| firstboot | GPL-3.0 text (added; was none) | GPL | GPL-2+: 11 (of 13 files) | same family (no file upstream) | `GPL-3.0-or-later` | `tlania-firstboot` · `GPL-3.0-or-later` | add LICENSE (GPLv3, as the rest of the Issabel 5 repos) |
| config_helpers | GPL-3.0 | GPL | other: 10 (of 11 files) | GPLv3 | `GPL-3.0-or-later` | `tlania-config_helpers` · `GPL-3.0-or-later` | — |
| issabelPBX (tlaniaPBX) | GPL-3.0 | GPL | GPL-2: 8, GPL-2+: 19, GPL-3+: 4, AGPL-3: 11, AGPL-3+: 1, LGPL: 2, LICENSE-file: 108, other: 148 (of 766 files) | IssabelFoundation/issabelPBX GPLv3; FreePBX 2.x GPL-2+ | `GPL-2.0-or-later AND GPL-3.0-or-later AND AGPL-3.0-or-later AND AGPL-3.0-only` | `tlaniaPBX` · `GPL-2.0-or-later and GPL-3.0-or-later` | module headers keep FreePBX GPL-2+; AGPL modules: callforward, sipsettings, userman (AGPLv3+), iaxsettings, managersettings (AGPLv3); §13 met by the admin footer source link with the package version (T6.11, tlaniaPBX 5a31aee1); `debian/copyright` gives the five AGPL modules their own `Files:` paragraphs; `tgzassets/moh/*` (asterisk-moh-opsound-wav 2.03, byte-identical) is CC-BY-SA-3.0 in its own `Files:` paragraph (T20.5d) |
| pbx | GPL-3.0 | GPL | GPL-2: 23, GPL-2+: 19, other: 8 (of 82 files) | GPLv3 | `GPL-2.0-only AND GPL-3.0-or-later` | `tlania-pbx` · `GPL-2.0-only and GPL-3.0-or-later` | conflict documented; the FreePlay Music tracks `setup/asterisk/moh/fpm-*.wav` (licensed "for use in conjunction with the Asterisk software only") were removed by FX-98 (tlania-pbx 5.0.0.23); the three remaining tracks were added upstream in 2017 by the Issabel maintainer ("New and original moh") and are covered by `Files: *` |
| system | GPL-3.0 | GPL | GPL-2: 42, GPL-2+: 30, other: 7 (of 125 files) | GPLv3 | `GPL-2.0-only AND GPL-3.0-or-later` | `tlania-system` · `GPL-2.0-only and GPL-3.0-or-later` | conflict documented |
| security | GPL-3.0 | GPL | GPL-2: 27, GPL-2+: 32, other: 4 (of 97 files) | GPLv3 | `GPL-2.0-only AND GPL-3.0-or-later` | `tlania-security` · `GPL-2.0-only and GPL-3.0-or-later` | conflict documented |
| email_admin | GPL-3.0 | GPL | GPL-2: 21, GPL-2+: 34 (of 75 files) | GPLv3 | `GPL-2.0-only AND GPL-3.0-or-later` | `tlania-email_admin` · `GPL-2.0-only and GPL-3.0-or-later` | conflict documented |
| reports | GPL-3.0 | GPL | GPL-2: 25, GPL-2+: 19, other: 12 (of 88 files) | GPLv3 | `GPL-2.0-only AND GPL-3.0-or-later` | `tlania-reports` · `GPL-2.0-only and GPL-3.0-or-later` | conflict documented |
| agenda | GPL-2.0 text (added; was none) | GPL | GPL-2: 9, GPL-2+: 9 (of 33 files) | no file upstream | `GPL-2.0-only` | `tlania-agenda` · `GPL-2.0-only` | add LICENSE = GPLv2 text (what the headers declare) |
| endpointconfig2 | GPL-2.0 text (added; was none) | GPL | GPL-2: 11, GPL-2+: 25, other: 3 (of 87 files) | no file upstream | `GPL-2.0-only` | `tlania-endpointconfig2` · `GPL-2.0-only` | add GPLv2 text; vendored Ember (MIT) in THIRD_PARTY |
| my_extension | GPL-2.0 text (added; was none) | GPL | GPL-2: 4, GPL-2+: 9, other: 1 (of 18 files) | no file upstream | `GPL-2.0-only` | `tlania-my_extension` · `GPL-2.0-only` | add GPLv2 text |
| extras | GPL-2.0 text (added; was none) | GPL | GPL-2: 2, GPL-2+: 10 (of 15 files) | no file upstream | `GPL-2.0-only` | `tlania-extras` · `GPL-2.0-only` | add GPLv2 text |
| storage | GPL-3.0 | GPL | GPL-2: 2, GPL-2+: 9, other: 1 (of 15 files) | GPLv3 | `GPL-2.0-only AND GPL-3.0-or-later` | `tlania-storage` · `GPL-2.0-only and GPL-3.0-or-later` | conflict documented |
| geoip | GPL-2.0 text (added; was none) | GPLv2 | other: 6 (of 7 files) | geoip-api-c LGPL-2.1+ bundled | `GPL-2.0-or-later AND ISC` | `tlania-geoip` · `GPL-2.0-or-later` | GPLv2 text added; the GeoIP C library (LGPL-2.1-or-later) is no longer bundled (Debian `libgeoip`); the converter `setup/src/geoip-csv-to-dat.cpp` is ISC (header) and has its own `Files:` paragraph |
| packetbl | GPL-3.0 text + COPYING GPL-2.0 text (COPYING added) | GPL-2.0-or-later | GPL-2+: 2, other: 7 (of 11 files) | packetbl upstream GPL-2+ | `GPL-2.0-or-later` | `tlania-packetbl` · `GPL-2.0-or-later` | LICENSE file is GPLv3 while spec and headers say GPL-2+: add COPYING with GPLv2, keep the GPLv3 file, NOTICE explains |
| portknock | GPL-3.0 | GPL-3.0-or-later | other: 6 (of 8 files) | GPLv3 | `GPL-3.0-or-later` | `tlania-portknock` · `GPL-3.0-or-later` | — |
| prosody-auth | GPL-3.0 text (added; was none) | GPL | GPL-2+: 9 (of 12 files) | no file upstream | `GPL-3.0-or-later` | `tlania-prosody-auth` · `GPL-3.0-or-later` | add LICENSE (GPLv3; no header says otherwise) |
| panel-issabel5 | GPL-2.0 text (added; was none) | GPL | GPL-2: 3, GPL-2+: 17, other: 2 (of 26 files) | no file upstream | `GPL-2.0-only` | `tlania-control-panel` · `GPL-2.0-only` | add GPLv2 text; vendored Ember/Handlebars (MIT) in THIRD_PARTY |
| tlania-asterisk (new) | GPL-2.0 text (packaging) | — | none (of 8 files) | Asterisk `LICENSE`: GPL version 2 with the OpenSSL/OpenH323/UniMRCP/UW IMAP linking permission and the AMI/AGI/ARI statement | `GPL-2.0-only WITH Asterisk-linking-protocols-exception` | `tlania-asterisk` · `GPL-2.0-only with Asterisk-linking-protocols exception` (DEP-5 wording of the SPDX expression) | packaging only: the source is the unchanged upstream tarballs; pjproject GPL-2.0-or-later, GSM codec TU-Berlin-1.0, iLBC BSD-3-Clause, English sounds and music on hold CC-BY-SA-3.0, `debian/*` GPL-2.0-only, each in its own `Files:` paragraph |
| tlania-release (new) | GPL-3.0 text | — | other: 5 (of 6 files) | new Tlania code | `GPL-3.0-or-later` | `tlania-release` · `GPL-3.0-or-later` | original Tlania artwork under `src/branding/` under the same license |
| tlania-sounds-es-mx (new) | GPL-2.0 text (packaging) | — | none (of 7 files) | Spanish adaptation of the Asterisk prompt texts (CC-BY-SA-3.0) | `CC-BY-SA-3.0` | `tlania-sounds-es-mx` · `CC-BY-SA-3.0` | packaging only: the source is the release tarballs of the voice set; `debian/*` GPL-2.0-only in its own `Files:` paragraph |

Rule for repos without a LICENSE file: the license text the source headers declare (GPLv2 where headers say Version 2); where there are no headers at all (firstboot, prosody-auth) the family license of the Issabel 5 repos (GPLv3). No file is relicensed; the "or later" wording is never added where the header lacks it.

New repos (`tlania`, `tlania-release`, `tlania-asterisk`, `tlania-repo`): `tlania-asterisk` packages Asterisk under its own `GPL-2.0-only` (Asterisk is GPLv2 with the Digium/Sangoma exception text kept from the tarball); new Tlania code (release, renamer, build scripts) under `GPL-3.0-or-later`.

Applied (T1.2, T15): every repository has the LICENSE file above, and its `debian/copyright` (DEP-5) uses SPDX
identifiers (`Expat` is the DEP-5 name of MIT). The column "debian/copyright" names the repository and the license of
its `Files: *` paragraph; licenses of the expression kept in other paragraphs (AGPL modules, the geoip converter,
bundled Asterisk components) have their own `Files:` paragraphs. Coherence check (T20.3): every `Files: *` license
is in the SPDX expression, every license of the expression appears in a `Files:` paragraph, `NOTICE` states the same
expression, every path of `THIRD_PARTY.md` is covered by a `Files:` paragraph, and every short name is an SPDX
identifier with its license text.
Run it with `tools/legal/coherence.py <workspace-root>` (0 discrepancies expected; its test is `tools/legal/coherence_test.sh`).

## Regeneration (T20.5d, 2026-11-23, `official/main` tips)
Workspace: the 23 repositories fetched from `official` and exported with `git archive official/main` side by side
(header count, coherence); the source gate and gitleaks run on throw-away clones (`git clone --shared`) checked out at
the same SHAs, because both read git. The component clones were not edited.
- `tools/legal/coherence.py <workspace-root>`: `repos=22 thirdparty_paths=151 discrepancies=0` (exit 0);
  `tools/legal/coherence_test.sh`: ALL PASS.
- `tools/legal/header_count.py <workspace-root>`: `total repos=22 files=1739 GPL-2: 207, GPL-2+: 24, GPL-3+: 91,
  AGPL-3: 11, AGPL-3+: 1, LGPL: 2, LICENSE-file: 108, other: 70 none=1225` (exit 0; per-repo lines = the "Headers"
  column); `tools/legal/header_count_test.sh`: ALL PASS. Same counts as the `debian13` run (identical trees).
- Every `debian/copyright` `Files: *` license read on `main` equals the "debian/copyright" column; every repository has
  its LICENSE file (tlania-packetbl also COPYING); every row names its license.
- Source gate: `bash tests/no_issabel_test.sh <clone>` (each repository's own copy): `0 issabel hit(s) outside
  keep.txt`, exit 0, in all 20 renamed repositories. tlania-asterisk and tlania-release carry no copy (new
  repositories; the umbrella copy reports 5 and 3 hits there: the "derives from Issabel" attribution in
  `debian/copyright` and the tests that forbid `issabel` relations, all intended); tlania-distro is the umbrella that
  holds the rename inventory and is not a gate target.
- Secrets gate: `gitleaks git --redact -c .gitleaks.toml --log-opts=<main SHA> <clone>` (8.30.1; `.gitleaks.toml`
  byte-identical in the 23 repositories): exit 0, "no leaks found" in all 23 (commits scanned: agenda 95,
  asterisk 28, config_helpers 63, control-panel 61, distro 426, email_admin 116, endpointconfig2 142, extras 72,
  firstboot 182, framework 491, geoip 67, my_extension 75, packetbl 62, pbx 304, tlaniaPBX 1980, portknock 53,
  prosody-auth 56, release 29, reports 136, security 216, sounds-es-mx 15, storage 47, system 318).
- Package gate: last run on the `debian13` tips (20 packages built from source, 27 `.deb`, plus the prebuilt
  tlania-asterisk / tlania-sounds-es-mx set, 8 `.deb`): `rename/gate/no_issabel_deb.sh *.deb` → 0 hits; `lintian -L
  '>=info'`: no copyright tag at error or warning level. `main` has the same trees; not rebuilt here.
- Runtime gate (on the VM of T19.2): not part of this run.
- GitHub Actions, latest run on `main` (`gh run list --branch main --limit 1`), conclusion and head SHA, all at the
  `main` tip above: tlania-agenda success `e435f87516`, tlania-asterisk success `6b63cef465`, tlania-config_helpers
  success `ee6623be5f`, tlania-control-panel success `51aec18eb2`, tlania-email_admin success `3c105f7fdb`,
  tlania-endpointconfig2 success `cd8a102aef`, tlania-extras success `ea5f4bb35f`, tlania-firstboot success
  `9911469865`, tlania-framework success `2472656f22`, tlania-geoip success `bef7bb73dc`, tlania-my_extension success
  `c44f5eab0e`, tlania-packetbl success `5d884624dc`, tlania-pbx success `b9b034d9d3`, tlania-portknock success
  `61c5055b38`, tlania-prosody-auth success `d84c8bcfb7`, tlania-release success `f4513bac5f`, tlania-reports success
  `b9a5acfe8c`, tlania-security success `ea836d7a17`, tlania-sounds-es-mx success `9313b98200` (workflow_dispatch),
  tlania-storage success `06d6f8e101`, tlania-system success `7bd68832b5`, tlaniaPBX success `e541469fe8`
  (workflow "Deb13 build and tests"); tlania-distro **failure** `edabdfde94` (workflow "distro", run 45324642934, job `tests`: pass=50 fail=5 skip=3; failing `tests/migration/rehearse_test.sh` ("VMID outside the lab range: exit 2"), `repo/tests/{client,collect,publish,rotation}_test.sh` (signed fixture tree not built); open, not fixed here).

## Removed before publication (T6.11, 2026-11-21)
Non-free or unlicensed third-party code removed or replaced: Neon admin theme (Envato license, no redistribution with source), IRANSans (commercial font) → Vazirmatn (OFL-1.1), GSAP 1.9.3 (revocable no-charge license) → CSS transitions, amCharts 4 (linkware with a no-sale clause) → jsVectorMap 1.7.0 (MIT), jqueryTooltip.js (no license) → jQuery UI Tooltip (MIT). License texts added next to every vendored MIT/Apache component that lacked one.
