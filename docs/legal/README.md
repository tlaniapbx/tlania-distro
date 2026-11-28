# Tlania legal policy set

Operational policies for license, copyright and provenance handling across the 23 Tlania repositories.
This set is an engineering control document. It is not legal advice and not a certification of legal
compliance; a technically complete inventory is not a legal opinion.

## Files

| File | Purpose |
|---|---|
| [LICENSE-POLICY.md](LICENSE-POLICY.md) | How the license of each file is decided, what is never done, preservation duties |
| [COPYRIGHT-POLICY.md](COPYRIGHT-POLICY.md) | Who is credited, how modifications are noticed, the Tlania credit rules |
| [HEADER-STANDARD.md](HEADER-STANDARD.md) | Exact header models and per-language examples; sidecar files |
| [PROVENANCE.md](PROVENANCE.md) | Where each repository comes from (upstream, branch, commit, license) |

## How to use

1. Before editing or adding a file, read LICENSE-POLICY (which license applies) and HEADER-STANDARD (what to write).
2. Credit decisions (who, which year) follow COPYRIGHT-POLICY.
3. When a file contradicts its repository labels, or has no header, do not decide: record it in the incident register (`reports/license-audit/`) and keep the file's text unchanged.
4. Changes to these policies need explicit maintainer approval.

## Hard rules (summary)

- Original copyrights, authors, license notices, warranty disclaimers and provenance references are never removed, hidden, replaced or overwritten.
- No license is converted, invented or assigned without authorization and documented legal basis.
- Only header comments change; no code token changes (headers are the only edits made by the audit).
- Third-party code is never attributed to Evert Daniel Romero Garrido.
- Publishing to GitHub requires explicit authorization.

## Decisions

The license rule is decision S19 in `odd/tasks/tlania-license-compliance.md` (confirmed). Any item still unresolved is recorded in the incident register, not assumed.
