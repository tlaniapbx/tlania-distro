# License inventory of the 22 components (T1.2, T20.5d)

Regenerated 2026-11-23 (T20.5d) from the `debian13` branch tips of the 22 component repositories, not from
`main`: `main` of the component repositories is switched to `debian13` only by T19.1, so this inventory is re-run on
`main` after T19.1 (same commands, below). Tips read: tlania-agenda `8dd2ba8575`, tlania-asterisk `b4d669d594`, tlania-config_helpers `905b1a5397`, tlania-control-panel `1775b9622e`, tlania-email_admin `3e942291d1`, tlania-endpointconfig2 `c69625c0d6`, tlania-extras `d123a3b19b`, tlania-firstboot `0377a15271`, tlania-framework `e10afe8cef`, tlania-geoip `90b245e8f3`, tlania-my_extension `a1507876e4`, tlania-packetbl `d21a7b6484`, tlania-pbx `c084e0b4c8`, tlania-portknock `d4386504f1`, tlania-prosody-auth `dd9cfb25b5`, tlania-release `0363acd121`, tlania-reports `b045b2f69b`, tlania-security `7db5f0e168`, tlania-sounds-es-mx `f30e6437fb`, tlania-storage `d91098a33a`, tlania-system `bedfec6446`, tlaniaPBX `1a1c016999`.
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

| Repo | LICENSE file | Spec `License:` | Headers (files) | Upstream license | SPDX for the spec | debian/copyright | Notes |
|---|---|---|---|---|---|---|---|
| framework | GPL-3.0 text | GPL | GPL-2: 30, GPL-3+: 87, other: 10 (of 257 files) | IssabelFoundation/framework LICENSE GPLv3 | `GPL-2.0-only AND GPL-3.0-or-later` | `tlania-framework` · `GPL-2.0-only and GPL-3.0-or-later` | conflict documented (both texts kept) |
| firstboot | **none** | GPL | none (of 13 files) | same family (no file upstream) | `GPL-3.0-or-later` | `tlania-firstboot` · `GPL-3.0-or-later` | add LICENSE (GPLv3, as the rest of the Issabel 5 repos) |
| config_helpers | GPL-3.0 | GPL | none (of 11 files) | GPLv3 | `GPL-3.0-or-later` | `tlania-config_helpers` · `GPL-3.0-or-later` | — |
| issabelPBX (tlaniaPBX) | GPL-3.0 | GPL | GPL-2: 8, GPL-2+: 19, GPL-3+: 4, AGPL-3: 11, AGPL-3+: 1, LGPL: 2, LICENSE-file: 108, other: 22 (of 758 files) | IssabelFoundation/issabelPBX GPLv3; FreePBX 2.x GPL-2+ | `GPL-2.0-or-later AND GPL-3.0-or-later AND AGPL-3.0-or-later AND AGPL-3.0-only` | `tlaniaPBX` · `GPL-2.0-or-later and GPL-3.0-or-later` | module headers keep FreePBX GPL-2+; AGPL modules: callforward, sipsettings, userman (AGPLv3+), iaxsettings, managersettings (AGPLv3); §13 met by the admin footer source link with the package version (T6.11, tlaniaPBX 5a31aee1); `debian/copyright` gives the five AGPL modules their own `Files:` paragraphs; `tgzassets/moh/*` (asterisk-moh-opsound-wav 2.03, byte-identical) is CC-BY-SA-3.0 in its own `Files:` paragraph (T20.5d) |
| pbx | GPL-3.0 | GPL | GPL-2: 23, other: 8 (of 80 files) | GPLv3 | `GPL-2.0-only AND GPL-3.0-or-later` | `tlania-pbx` · `GPL-2.0-only and GPL-3.0-or-later` | conflict documented; **open (T20.5d)**: `setup/asterisk/moh/fpm-calm-river.wav`, `fpm-sunshine.wav`, `fpm-world-mix.wav` (added upstream 2017) are the FreePlay Music tracks that Asterisk shipped until 2009 "under license from Freeplay Music Corporation for use in conjunction with the Asterisk software only" and replaced by the opsound.org set; no license allows Tlania to redistribute them: remove them (decision pending), they are not covered by `Files: *` |
| system | GPL-3.0 | GPL | GPL-2: 42, GPL-2+: 2, other: 7 (of 121 files) | GPLv3 | `GPL-2.0-only AND GPL-3.0-or-later` | `tlania-system` · `GPL-2.0-only and GPL-3.0-or-later` | conflict documented |
| security | GPL-3.0 | GPL | GPL-2: 27, other: 4 (of 96 files) | GPLv3 | `GPL-2.0-only AND GPL-3.0-or-later` | `tlania-security` · `GPL-2.0-only and GPL-3.0-or-later` | conflict documented |
| email_admin | GPL-3.0 | GPL | GPL-2: 21 (of 71 files) | GPLv3 | `GPL-2.0-only AND GPL-3.0-or-later` | `tlania-email_admin` · `GPL-2.0-only and GPL-3.0-or-later` | conflict documented |
| reports | GPL-3.0 | GPL | GPL-2: 25, other: 12 (of 87 files) | GPLv3 | `GPL-2.0-only AND GPL-3.0-or-later` | `tlania-reports` · `GPL-2.0-only and GPL-3.0-or-later` | conflict documented |
| agenda | **none** | GPL | GPL-2: 9 (of 32 files) | no file upstream | `GPL-2.0-only` | `tlania-agenda` · `GPL-2.0-only` | add LICENSE = GPLv2 text (what the headers declare) |
| endpointconfig2 | **none** | GPL | GPL-2: 11, other: 3 (of 85 files) | no file upstream | `GPL-2.0-only` | `tlania-endpointconfig2` · `GPL-2.0-only` | add GPLv2 text; vendored Ember (MIT) in THIRD_PARTY |
| my_extension | **none** | GPL | GPL-2: 4, other: 1 (of 17 files) | no file upstream | `GPL-2.0-only` | `tlania-my_extension` · `GPL-2.0-only` | add GPLv2 text |
| extras | **none** | GPL | GPL-2: 2, GPL-2+: 1 (of 14 files) | no file upstream | `GPL-2.0-only` | `tlania-extras` · `GPL-2.0-only` | add GPLv2 text |
| storage | GPL-3.0 | GPL | GPL-2: 2, other: 1 (of 14 files) | GPLv3 | `GPL-2.0-only AND GPL-3.0-or-later` | `tlania-storage` · `GPL-2.0-only and GPL-3.0-or-later` | conflict documented |
| geoip | **none** | GPLv2 | none (of 7 files) | geoip-api-c LGPL-2.1+ bundled | `GPL-2.0-or-later AND ISC` | `tlania-geoip` · `GPL-2.0-or-later` | GPLv2 text added; the GeoIP C library (LGPL-2.1-or-later) is no longer bundled (Debian `libgeoip`); the converter `setup/src/geoip-csv-to-dat.cpp` is ISC (header) and has its own `Files:` paragraph |
| packetbl | GPL-3.0 | GPL-2.0-or-later | GPL-2+: 2 (of 11 files) | packetbl upstream GPL-2+ | `GPL-2.0-or-later` | `tlania-packetbl` · `GPL-2.0-or-later` | LICENSE file is GPLv3 while spec and headers say GPL-2+: add COPYING with GPLv2, keep the GPLv3 file, NOTICE explains |
| portknock | GPL-3.0 | GPL-3.0-or-later | none (of 8 files) | GPLv3 | `GPL-3.0-or-later` | `tlania-portknock` · `GPL-3.0-or-later` | — |
| prosody-auth | **none** | GPL | none (of 11 files) | no file upstream | `GPL-3.0-or-later` | `tlania-prosody-auth` · `GPL-3.0-or-later` | add LICENSE (GPLv3; no header says otherwise) |
| panel-issabel5 | **none** | GPL | GPL-2: 3, other: 2 (of 25 files) | no file upstream | `GPL-2.0-only` | `tlania-control-panel` · `GPL-2.0-only` | add GPLv2 text; vendored Ember/Handlebars (MIT) in THIRD_PARTY |
| tlania-asterisk (new) | GPL-2.0 text (packaging) | — | none (of 8 files) | Asterisk `LICENSE`: GPL version 2 with the OpenSSL/OpenH323/UniMRCP/UW IMAP linking permission and the AMI/AGI/ARI statement | `GPL-2.0-only WITH Asterisk-linking-protocols-exception` | `tlania-asterisk` · `GPL-2.0-only WITH Asterisk-linking-protocols-exception` | packaging only: the source is the unchanged upstream tarballs; pjproject GPL-2.0-or-later, GSM codec TU-Berlin-1.0, iLBC BSD-3-Clause, English sounds and music on hold CC-BY-SA-3.0, `debian/*` GPL-2.0-only, each in its own `Files:` paragraph |
| tlania-release (new) | GPL-3.0 text | — | none (of 6 files) | new Tlania code | `GPL-3.0-or-later` | `tlania-release` · `GPL-3.0-or-later` | original Tlania artwork under `src/branding/` under the same license |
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

## Regeneration (T20.5d, 2026-11-23, `debian13` tips)
Workspace: every component repository exported with `git archive debian13` side by side with tlania-distro.
- `tools/legal/coherence.py <workspace-root>`: `repos=22 thirdparty_paths=151 discrepancies=0` (exit 0), before and after the
  tlaniaPBX `tgzassets/moh/*` paragraph; `tools/legal/coherence_test.sh`: ALL PASS.
- `tools/legal/header_count.py <workspace-root>`: `total repos=22 files=1739 GPL-2: 207, GPL-2+: 24, GPL-3+: 91,
  AGPL-3: 11, AGPL-3+: 1, LGPL: 2, LICENSE-file: 108, other: 70 none=1225`; `tools/legal/header_count_test.sh`: ALL PASS.
- Source gate: `bash tests/no_issabel_test.sh <repo>` (each repository's own copy): exit 0 in the 20 renamed repositories
  (tlania-asterisk, tlania-release and tlania-distro carry no copy: new repositories and the umbrella).
- Package gate: the 20 packages built from source (`apt-get build-dep ./ && dpkg-buildpackage -us -uc -b` in
  `tlania/deb-build:13`, 27 `.deb`) and the prebuilt tlania-asterisk 24.0.0-11 / tlania-sounds-es-mx 24.0.0+1.0.0-2 set
  (8 `.deb`, shipped `copyright` byte-identical to the tip): `rename/gate/no_issabel_deb.sh *.deb` → 0 hits in 27 + 8
  packages; `lintian -L '>=info'` on the 35 `.deb`: no copyright tag at error or warning level.
- Runtime gate (on the VM of T19.2) and the `main` re-run: pending T19.1/T19.2.

## Removed before publication (T6.11, 2026-11-21)
Non-free or unlicensed third-party code removed or replaced: Neon admin theme (Envato license, no redistribution with source), IRANSans (commercial font) → Vazirmatn (OFL-1.1), GSAP 1.9.3 (revocable no-charge license) → CSS transitions, amCharts 4 (linkware with a no-sale clause) → jsVectorMap 1.7.0 (MIT), jqueryTooltip.js (no license) → jQuery UI Tooltip (MIT). License texts added next to every vendored MIT/Apache component that lacked one.
