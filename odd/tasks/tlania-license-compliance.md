# Tlania license, copyright and authorship compliance (23 repositories)
Objective: audit, regularize and standardize copyright, authorship and license headers across all 23 Tlania repositories without removing original notices or changing inherited licenses.
Branch: `chore/license-compliance` per repo (from `debian13`; `tlania-distro` from `main`). Delivery: `ask-on-risk`; local commits only, no push or merge without explicit authorization. Runner: each repo's own tests plus `tools/license-audit/tests`.

## Specs

- S1. User (verbatim): "Preservar todos los copyrights originales." / "Nunca elimines, ocultes, sustituyas o sobrescribas: Copyrights originales, Nombres de autores, Titulares de derechos, Avisos de licenciamiento, Exclusiones de garantía, Referencias de procedencia, Excepciones de licencia, Atribuciones a terceros."
- S2. User (verbatim): "Está prohibido cambiar automáticamente: GPL-2.0-only a GPL-3.0-only. ... Cualquier licencia original a otra licencia sin autorización o fundamento jurídico documentado." / "No inventes licencias."
- S3. User (verbatim): "No atribuyas a Evert Daniel Romero Garrido la autoría del código original de terceros."
- S4. User (verbatim): "Evert Daniel Romero Garrido <tlaniapbx@gmail.com>"; wrong address to replace in own files only: "taniapbx@gmail.com". Never touch original authors' emails or rewrite Git history.
- S5. Header model for inherited and modified files (category B): keep the full original block; add the Tlania modification block, `SPDX-FileCopyrightText` and `SPDX-License-Identifier` lines. No `YYYY-MM-DD` placeholders; dates come from verifiable Git history; no Tlania version in headers.
- S6. Header model for original Tlania files (category C): `SPDX-License-Identifier: GPL-3.0-or-later` only when compatible; otherwise a compatible license with the decision documented.
- S7. Classification A-M per tracked file (A inherited unmodified ... L unknown license, M contradictions). L and M get no automatic license; they go to an incident register.
- S8. Tool `tools/license-audit/` (Python 3): dry-run, patch generation, idempotent, JSON/CSV/SPDX export, no global text replacement; tokens-without-comments comparison before/after.
- S9. Per-language templates; preserve shebang, encoding, BOM, line endings, modes, symlinks, binaries; `.license` or `REUSE.toml` where comments are impossible.
- S10. Legal documentation per repo (LICENSE kept, `LICENSES/`, NOTICE, COPYRIGHT.md, LEGAL.md, PROVENANCE.md, `REUSE.toml`) without duplicating or replacing originals.
- S11. Debian audit (`debian/copyright` machine-readable, maintainer "Evert Daniel Romero Garrido <tlaniapbx@gmail.com>", originals kept), ISO inventory and source-distribution obligations, media audit (Font Awesome, `tlania-sounds-es-mx`, ElevenLabs): "No asignes automáticamente una licencia GPL a imágenes, audios, tipografías o recursos multimedia."
- S12. Compatibility matrix and risks (critical to informational); "No confundas un inventario técnicamente completo con una certificación jurídica de cumplimiento."
- S13. CI `.github/workflows/license-compliance.yml` with a debt baseline; pinned versions; blocks new incidents only.
- S14. Git: branch `chore/license-compliance`, commits by responsibility, never `push --force`, `reset --hard`, `clean -fd`, history rewrite; "No publiques cambios en GitHub sin autorización."
- S15. Deliverables: `tlania-distro/docs/legal/*` (13 files) and `tlania-distro/reports/license-audit/*` (12 files), final executive report in Spanish.
- S16. User (verbatim): "es para todos los repositorios" — scope is all 23: tlaniaPBX, tlania-framework, tlania-pbx, tlania-control-panel, tlania-my_extension, tlania-agenda, tlania-reports, tlania-security, tlania-geoip, tlania-packetbl, tlania-portknock, tlania-email_admin, tlania-prosody-auth, tlania-endpointconfig2, tlania-extras, tlania-storage, tlania-system, tlania-firstboot, tlania-config_helpers, tlania-asterisk, tlania-sounds-es-mx, tlania-release, tlania-distro (plus any extra Tlania repo found). Upstream and third-party repos are never modified.
- S18. User (verbatim): "el codigo no se modifica solo las cabeceras de el copyrigt" — only copyright/license header comments change; no code token may change. T11 enforces it by comparing tokens without comments before and after for every touched file; any difference is a regression to revert. Files whose format admits no comment get `.license` or `REUSE.toml` instead, never an edited body.
- S19. Decision delegated by the user (verbatim, L6): "decide cual es lo mas adecuado para cabecera". Decided: the text of each file's own header decides its SPDX identifier ("version 2 ... any later version" -> `GPL-2.0-or-later`; "version 2" with no later clause -> `GPL-2.0-only`; GPL-3, AGPL, LGPL, MIT, BSD, Apache read the same way). A file with no header is not assigned a license (class L/M, incident register); LICENSE, NOTICE, README and debian/copyright labels never override a header. Rationale: GPL section 9 and the REUSE rule that the per-file notice is the grant; a repo-level label cannot widen or narrow a grant the copyright holder wrote in the file. New original Tlania files use `GPL-3.0-or-later` only when no GPL-2.0-only code is in the same combined work, otherwise the license of that work.
- S17. Assumption (marked): commit messages are conventional commits with no AI attribution, per the user's global rules.

## Tasks

| ID | Specs | Route | Status | Evidence |
|---|---|---|---|---|
| T0 | S1, S2, S7, S16 | delegated: one read-only explorer (mapping trigger) | done | baseline tables in session scratchpad `t0-baseline.md`; findings in L5 |
| T1 | S1-S6 | inline | pending | |
| T2 | S7-S9 | inline | pending | |
| T3 | S5-S9 | inline | pending | |
| T4 | S1-S6, S9 | delegated: parallel writers, one repo each, disjoint surfaces | pending | |
| T5 | S10 | delegated with T4 | pending | |
| T6 | S11 | inline (Risk item 5) | pending | |
| T7 | S11 | explorer then inline | pending | |
| T8 | S11 | explorer then inline | pending | |
| T9 | S12 | inline | pending | |
| T10 | S13 | inline (Risk item 5) | pending | |
| T11 | S8, S9, S14 | independent verifier | pending | |
| T12 | S15 | inline | pending | |

## Log

- L1 (2026-11-28, user, verbatim request): "usa odd gentle ai para el plan" with the full prompt "MISIÓN: Auditoría, regularización y estandarización de licencias y copyright de Tlania PBX" (sections 1-26; stored by reference in the session, quoted in S1-S16).
- L2 (2026-11-28, user, verbatim): "es para todos los repositorios"
- L8 (2026-11-28, user, verbatim intent): the user supplied a GitHub personal access token in chat "para revisar y modificar lo que se necesite" and asked to document it. Documented without the secret value: it authenticates as `tlaniapbx` (admin on `tlaniapbx/<repo>`, rate limit 5000/h) and carries very broad scopes (including `admin:org`, `admin:enterprise`, `admin:repo_hook`, `admin:public_key`, `admin:ssh_signing_key`-class scopes). It is never written to a file, `.git/config` or any report; it may only be passed through a one-shot credential helper or `GH_TOKEN` for the authorized remote `official` (`tlaniapbx/<repo>`), branch `chore/license-compliance`, no force. Recommendation to the user: it was pasted in chat, so revoke it and issue a fine-grained token limited to repo contents of the 23 repos; the existing `~/tlania-lab/keys/tlaniapbx.token` already covers pushes.
- L7 (2026-11-28) T3/T9 input, corrects L5: the inherited Issabel/Elastix header reads "(GPL) Version 2 (the "License")" with no later-version clause (e.g. `tlania-agenda/modules/address_book/configs/default.conf.php:9-10`), so by S19 it is `GPL-2.0-only`, matching NOTICE:11-12. The "or later" counts in L5 came from other file families (tlaniaPBX, framework) and README boilerplate. README labels "GPLv2 o posterior" are the wrong side in agenda, control-panel, endpointconfig2, extras, my_extension, framework (fix README only, never headers). Register: `reports/license-audit/` unresolved-licenses.csv (47 rows), compatibility-issues.csv (14), license-inventory.csv (126). Critical: tlaniaPBX `digium_phones` (module.xml GPLv2, LICENSE GPLv3, 10 files AGPL, not in NOTICE AGPL list) and about 10 GPL-2.0-only files inside GPLv3/AGPL modules (review, not declared incompatible).
- L6 (2026-11-28, user, verbatim): "decide cual es lo mas adecuado para cabecera" -> S19 (header-text rule); T1 unblocked.
- L4 (2026-11-28, user, verbatim): "el codigo no se modifica solo las cabeceras de el copyrigt" -> S18.
- L5 (2026-11-28) T0 findings: all 23 repos accessible; every repo already has LICENSE, NOTICE, CONTRIBUTING.md and a DEP-5 `debian/copyright` (preserve and reconcile, do not recreate); none has REUSE.toml, LICENSES/ or COPYRIGHT*; one tracked file carries SPDX. Wrong email `taniapbx@gmail.com` is in README, debian/control, debian/copyright, debian/changelog of every repo (plus extras in asterisk, tlaniaPBX, distro) and is also the git identity: commits must use `-c user.email=tlaniapbx@gmail.com` (global config untouched). File headers say "or later" (tlaniaPBX 453 "any later version" vs 375 "either version 2"); "only" comes only from LICENSE/NOTICE/debian-copyright labels, so header text decides per file. Class-M contradictions: README vs NOTICE/LICENSE in agenda, control-panel, endpointconfig2, extras, my_extension, geoip, firstboot, portknock, prosody-auth, config_helpers; packetbl (LICENSE v3, COPYING v2); tlaniaPBX core/callforward; sounds-es-mx (GPLv2 LICENSE vs CC-BY-SA-3.0 parts). Extra Tlania repos outside the 23: `~/github/tlania-helpdesk` (Apache-2.0, no remote), `~/github/tlania` (origin Evertdan/tlania, root-owned, safe.directory needed) — not in scope until the user decides. History was already rewritten once with filter-repo (tlania-debian13.md L159); no upstream refs fetched, so no fork point offline.
- L3 (2026-11-28): Pre-exploration: the 23 repos are clean (22 on `debian13`, `tlania-distro` on `main`). Engram project resolves ambiguous from `~/github/PBX`; use cwd `~/github/Tlania`. Open caution: the Issabel header says "GPL Version 2" without "or later", so `GPL-2.0-only` is decided per file with evidence, otherwise category M.
