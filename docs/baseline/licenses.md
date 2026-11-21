# License inventory of the 19 components (T1.2)

Read 2026-11-21 from `origin/main` (= `modernization`) of each fork. Headers counted in first-party source (`.php .sh .py .pl .js .tpl .c .go .lua .agi`, excluding `libs/`, `vendor/`, `pear/`, `smarty/`, `build/`). Nothing is relicensed (S4, S9): this table only records evidence and the SPDX expression each spec must state.

Header forms found:
- **Elastix/Issabel header**: "The contents of this file are subject to the General Public License (GPL) Version 2 … http://www.opensource.org/licenses/gpl-license.php" (no "or later") → counted as GPL-2.
- **Issabel 4/5 header**: "GNU General Public License … either version 3 of the License, or (at your option) any later version" → GPL-3+.
- **issabelPBX** (FreePBX lineage): mostly "either version 2 … or any later version" → GPL-2+.

| Repo | LICENSE file | Spec `License:` | Headers (files) | Upstream license | SPDX for the spec | Notes |
|---|---|---|---|---|---|---|
| framework | GPL-3.0 text | GPL | GPL-2: 32, GPL-3+: 88 | IssabelFoundation/framework LICENSE GPLv3 | `GPL-2.0-only AND GPL-3.0-or-later` | conflict documented (both texts kept) |
| firstboot | **none** | GPL | none | same family (no file upstream) | `GPL-3.0-or-later` | add LICENSE (GPLv3, as the rest of the Issabel 5 repos) |
| config_helpers | GPL-3.0 | GPL | none | GPLv3 | `GPL-3.0-or-later` | — |
| issabelPBX (tlaniaPBX) | GPL-3.0 | GPL | GPL-2(+): 23, GPL-3: 6 | IssabelFoundation/issabelPBX GPLv3; FreePBX 2.x GPL-2+ | `GPL-2.0-or-later AND GPL-3.0-or-later AND AGPL-3.0-or-later AND AGPL-3.0-only` | module headers keep FreePBX GPL-2+; AGPL modules: callforward, sipsettings, userman (AGPLv3+), iaxsettings, managersettings (AGPLv3); §13 met by the admin footer source link with the package version (T6.11, tlaniaPBX 5a31aee1) |
| pbx | GPL-3.0 | GPL | GPL-2: 23, GPL-3: 1 | GPLv3 | `GPL-2.0-only AND GPL-3.0-or-later` | conflict documented |
| system | GPL-3.0 | GPL | GPL-2: 42 | GPLv3 | `GPL-2.0-only AND GPL-3.0-or-later` | conflict documented |
| security | GPL-3.0 | GPL | GPL-2: 27 | GPLv3 | `GPL-2.0-only AND GPL-3.0-or-later` | conflict documented |
| email_admin | GPL-3.0 | GPL | GPL-2: 21 | GPLv3 | `GPL-2.0-only AND GPL-3.0-or-later` | conflict documented |
| reports | GPL-3.0 | GPL | GPL-2: 25, GPL-3: 1 | GPLv3 | `GPL-2.0-only AND GPL-3.0-or-later` | conflict documented |
| agenda | **none** | GPL | GPL-2: 9 | no file upstream | `GPL-2.0-only` | add LICENSE = GPLv2 text (what the headers declare) |
| endpointconfig2 | **none** | GPL | GPL-2: 11 | no file upstream | `GPL-2.0-only` | add GPLv2 text; vendored Ember (MIT) in THIRD_PARTY |
| my_extension | **none** | GPL | GPL-2: 4 | no file upstream | `GPL-2.0-only` | add GPLv2 text |
| extras | **none** | GPL | GPL-2: 3 | no file upstream | `GPL-2.0-only` | add GPLv2 text |
| storage | GPL-3.0 | GPL | GPL-2: 2 | GPLv3 | `GPL-2.0-only AND GPL-3.0-or-later` | conflict documented |
| geoip | **none** | GPLv2 | GPL-2+: 1 | geoip-api-c LGPL-2.1+ bundled | `GPL-2.0-or-later` (+ `LGPL-2.1-or-later` if geoip-api-c sources ship) | add GPLv2 text; check bundled library in T1.3 |
| packetbl | GPL-3.0 | GPL-2.0-or-later | GPL-2+: 2 | packetbl upstream GPL-2+ | `GPL-2.0-or-later` | LICENSE file is GPLv3 while spec and headers say GPL-2+: add COPYING with GPLv2, keep the GPLv3 file, NOTICE explains |
| portknock | GPL-3.0 | GPL-3.0-or-later | GPL-3: 1 | GPLv3 | `GPL-3.0-or-later` | — |
| prosody-auth | **none** | GPL | none | no file upstream | `GPL-3.0-or-later` | add LICENSE (GPLv3; no header says otherwise) |
| panel-issabel5 | **none** | GPL | GPL-2: 3 | no file upstream | `GPL-2.0-only` | add GPLv2 text; vendored Ember/Handlebars (MIT) in THIRD_PARTY |

Rule for repos without a LICENSE file: the license text the source headers declare (GPLv2 where headers say Version 2); where there are no headers at all (firstboot, prosody-auth) the family license of the Issabel 5 repos (GPLv3). No file is relicensed; the "or later" wording is never added where the header lacks it.

New repos (`tlania`, `tlania-release`, `tlania-asterisk`, `tlania-repo`): `tlania-asterisk` packages Asterisk under its own `GPL-2.0-only` (Asterisk is GPLv2 with the Digium/Sangoma exception text kept from the tarball); new Tlania code (release, renamer, build scripts) under `GPL-3.0-or-later`.

Pending in T1.2 (applied in the new repos after T1.4, in one commit per repo): add the LICENSE files above, normalize `License:` in every spec, run `rpmlint` (inside `almalinux:10`) for `invalid-license`.

## Removed before publication (T6.11, 2026-11-21)
Non-free or unlicensed third-party code removed or replaced: Neon admin theme (Envato license, no redistribution with source), IRANSans (commercial font) → Vazirmatn (OFL-1.1), GSAP 1.9.3 (revocable no-charge license) → CSS transitions, amCharts 4 (linkware with a no-sale clause) → jsVectorMap 1.7.0 (MIT), jqueryTooltip.js (no license) → jQuery UI Tooltip (MIT). License texts added next to every vendored MIT/Apache component that lacked one.
