# Provenance

Not legal advice. Records where each Tlania repository comes from so the license chain can be traced.

## 1. What is recorded per repository

Upstream project and URL, upstream branch, fork-point commit, import date, original license (as stated by the upstream files), and the evidence (path:line or command). Unknown values are written `NOASSERTION`; they are never guessed.

Evidence rules:
- Fork point comes from `git merge-base` against the fetched upstream branch. No `upstream/*` refs are fetched locally, so fork points are currently not computable offline.
- History was rewritten once before this audit (filter-repo, project decision), so first-commit dates are indicative only.
- Import date: date of the first commit in the repository unless a better record exists.

## 2. Issabel-derived repositories (19)

Upstream is `https://github.com/IssabelFoundation/<upstream repo>`. Default upstream branch: `master`, except where noted in the maintainer notes. "First commit" is from local history.

| Tlania repo | Upstream repo | Upstream branch | Fork-point commit | First commit (local) | Original license (header text decides) |
|---|---|---|---|---|---|
| tlania-framework | framework | NOASSERTION | NOASSERTION | 2017-05-18 | per file; GPL-2.0-only / GPL-2.0-or-later / vendored LGPL-3.0+, MIT, OFL-1.1 |
| tlania-pbx | pbx | NOASSERTION | NOASSERTION | 2017-05-19 | per file |
| tlania-control-panel | panel-issabel5 | NOASSERTION | NOASSERTION | 2024-04-15 | per file |
| tlaniaPBX | issabelPBX | NOASSERTION | NOASSERTION | 2017-10-20 | per file; FreePBX 2.x lineage, 5 AGPL-3.0 modules |
| tlania-system | system | NOASSERTION | NOASSERTION | 2017-05-19 | per file |
| tlania-security | security | NOASSERTION | NOASSERTION | 2017-05-19 | per file |
| tlania-reports | reports | NOASSERTION | NOASSERTION | 2017-05-19 | per file |
| tlania-email_admin | email_admin | NOASSERTION | NOASSERTION | 2017-05-19 | per file |
| tlania-endpointconfig2 | endpointconfig2 | NOASSERTION | NOASSERTION | 2017-05-31 | per file |
| tlania-agenda | agenda | NOASSERTION | NOASSERTION | 2017-05-31 | per file |
| tlania-my_extension | my_extension | NOASSERTION | NOASSERTION | 2017-05-31 | per file |
| tlania-extras | extras | NOASSERTION | NOASSERTION | 2017-05-31 | per file |
| tlania-firstboot | firstboot | NOASSERTION | NOASSERTION | 2017-05-26 | per file; README/NOTICE contradiction (incident) |
| tlania-storage | storage | NOASSERTION | NOASSERTION | 2018-12-01 | per file |
| tlania-portknock | portknock | NOASSERTION | NOASSERTION | 2017-06-02 | per file; contradiction (incident) |
| tlania-prosody-auth | prosody-auth | NOASSERTION | NOASSERTION | 2018-07-06 | per file; contradiction (incident) |
| tlania-geoip | geoip | NOASSERTION | NOASSERTION | 2021-04-02 | per file; GPL-2.0-or-later and ISC parts |
| tlania-packetbl | packetbl | NOASSERTION | NOASSERTION | 2020-05-11 | sources "version 2 ... any later version"; LICENSE v3 vs COPYING v2 (incident) |
| tlania-config_helpers | config_helpers | NOASSERTION | NOASSERTION | 2023-10-09 | per file; contradiction (incident) |

Upstream branch values are NOASSERTION until refs are fetched; the CLAUDE.md workspace notes say upstream defaults are `master` (and `main` for config_helpers, panel-issabel5), to be verified with `git ls-remote` after authorization.

## 3. Tlania-origin repositories (4)

No upstream. All commits are by the Tlania author.

| Repo | Origin | Created | Notes |
|---|---|---|---|
| tlania-asterisk | Debian packaging of Asterisk (upstream Asterisk project, GPL-2.0-only with linking/protocols exception) | 2026-11-21 | Upstream source not vendored in history; record the Asterisk version and source URL in debian/copyright |
| tlania-distro | Tlania-original build, docs and tooling | 2026-11-21 | Mixed: contains vendored third-party test assets; see third-party inventory |
| tlania-release | Tlania-original release tooling | 2026-11-21 | debian/copyright GPL-3.0-or-later |
| tlania-sounds-es-mx | Sound prompts packaged by Tlania | 2026-11-22 | Mixed licenses (CC-BY-SA-3.0 and GPL-2.0-only per debian/copyright); media never auto-GPL; source of recordings to be recorded |

## 4. Maintenance

- When upstream refs are fetched (explicit authorization needed), fill branch and fork-point from `git merge-base` and replace NOASSERTION.
- Any later import of upstream code records a new row: project, branch, commit, date, license, files affected.
- Contradictions found while recording provenance go to the incident register; this file only states what is known.
