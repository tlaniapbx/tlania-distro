# License policy

Not legal advice. Operational rule for assigning and preserving licenses.

## 1. Decision rule (decision S19)

Confirmed decision S19 (the maintainer delegated the choice: "decide cual es lo mas adecuado para cabecera"). Rationale: the per-file notice is the grant (GPL section 9 and the REUSE convention); a repository-level label cannot widen or narrow a grant the copyright holder wrote in the file. The text of each file's own header decides that file's license. LICENSE, NOTICE, README and
`debian/copyright` labels never override a header.

| File header says | SPDX to record | Class |
|---|---|---|
| "version 2 ... or (at your option) any later version" | `GPL-2.0-or-later` | B/C by origin |
| "version 2" with no later clause (e.g. Issabel "GPL Version 2 ... may not use this file except in compliance") | `GPL-2.0-only` | B |
| "version 3 ... or later" | `GPL-3.0-or-later` | B/C |
| Other explicit license (LGPL, AGPL, MIT, BSD, OFL, CC) | that license, verbatim identifier | per file |
| No header or no license statement | none assigned | L (unknown) |
| Header contradicts LICENSE/NOTICE/README or another header in the same unit | none assigned | M (incident) |

Notes:
- Class L and M files get no automatic license. They go to the incident register with evidence (path:line).
- A repository-level label (for example NOTICE "GPL-2.0-only") is evidence for the register, not for the header.
- Media files (images, audio, fonts) never receive a GPL license automatically; use the license stated by their source or record an incident.

## 2. Never

- Convert a license (GPL-2.0-only to GPL-3.0-only, `-only` to `-or-later`, or any original license to another) without authorization and a documented legal basis.
- Invent a license or an SPDX identifier for text that does not state one.
- Strip license exceptions (for example the Asterisk linking/protocols exception).
- Use a README/NOTICE label to rewrite a header.

## 3. New Tlania files and GPL-3.0-or-later

New independent Tlania files (category C) may carry `GPL-3.0-or-later` only when all hold:
- the file is original work, not derived from an existing file;
- it is not part of, and does not link into, a combined work whose governing license is `GPL-2.0-only` (GPL-2.0-only is not compatible with GPL-3.0-or-later inside one combined work);
- the decision is recorded in the compatibility matrix.

Otherwise use a license compatible with the combined work and document the decision. In a `GPL-2.0-only` combined work, new files stay `GPL-2.0-only` (or `GPL-2.0-or-later` where the surrounding files allow it).

## 4. Preservation duties

- Keep every repository's `LICENSE`/`COPYING`, `NOTICE`, `THIRD_PARTY.md` and `debian/copyright`; reconcile them, never recreate or replace them.
- Keep the full original header block in every inherited file, including warranty disclaimers.
- Keep per-module LICENSE files (for example the AGPL modules in tlaniaPBX).
- Keep license texts of vendored third-party code with that code.
- When distributing binaries (packages, ISO), the corresponding source and license texts must be available; see the distribution audit.

## 5. Incidents

Contradictions, unknown licenses and missing texts are recorded, not fixed silently. Each entry: repository, path:line, evidence, classes involved, proposed action, decision owner.
