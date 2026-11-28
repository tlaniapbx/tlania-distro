<!--
Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>

SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->

# License-compliance gate (CI)

`.github/workflows/license-compliance.yml` blocks **new** license and copyright debt. It does not
try to fix the debt that already exists: that is the job of the header audit
(`tools/license-audit/`) and of the incident register.

## How it works

The job runs read-only (`permissions: contents: read`, no secret, `persist-credentials: false`) in the
same pinned `debian:13` container as `distro.yml`, on pull requests, on pushes to `main` and the
`chore/ feat/ fix/ docs/` branches, and on manual dispatch. It never pushes and never writes to the
checkout. Steps:

1. `reuse lint` (`reuse==6.3.0`, installed from PyPI into a throwaway virtualenv). **Informational**:
   its output is printed, its exit code does not fail the job, because the repository still has
   files without a header.
2. The tool's own tests (`python3 -m pytest tools/license-audit/tests`).
3. `python3 -I tools/license-audit/ci/check.py`, the gate. Exit 0 = nothing new, 1 = new
   violations, 2 = usage or git error.

### Rules of `check.py`

Tree rules compare the HEAD tree with `tools/license-audit/ci/baseline.json` (accepted debt):

| Rule | Violation |
|---|---|
| d | tracked file with no `SPDX-License-Identifier` in a leading comment, not covered by a `<file>.license` sidecar, `REUSE.toml` annotation or `.reuse/dep5` |
| e | the misspelled address (`tania` + `pbx@gmail.com`, missing the `l`) in a tracked file outside the allowlist |
| f | the Tlania copyright/SPDX line, or an identical SPDX line, repeated in one header |

Diff rules compare `git merge-base <base> HEAD` with HEAD (`--base`; PRs use `origin/<base branch>`,
pushes use the previous tip) and are **never** absorbed by the baseline:

| Rule | Violation |
|---|---|
| a | a file whose base version had an SPDX identifier in a leading comment has none now |
| b | a removed line that is a copyright or license notice (`Copyright`, `(C)`, `SPDX-*`, "This program is free software", "Licensed under", GNU license sentences, ...) and is not re-added unchanged in the same file |
| c | a base SPDX identifier is gone from the file (for example `GPL-2.0-only` -> `MIT`); adding an identifier next to the original is fine |
| e | the misspelled address in an added line outside the allowlist |

Allowlist for rule e (files that talk about the wrong address on purpose): `tools/license-audit/**`,
`tools/rewrite-history.sh`, `tests/release/rewrite_history_test.sh`, `docs/legal/**`,
`docs/release/**`, `odd/**`.

Without a usable base (manual dispatch, first push of a branch) only the tree rules run and the log
says so.

### Baseline

`baseline.json` lists the tree violations accepted on the day it was written (keys `rule|path`). A
violation not in the list fails the job. Entries that no longer apply are reported ("shrink with
`--update-baseline`") but do not fail. Only a person runs `--update-baseline`, locally, and reviews
the diff of `baseline.json` in the PR: it must only shrink, never grow, except for a documented
decision.

```
python3 -I tools/license-audit/ci/check.py --base origin/main      # what CI does
python3 -I tools/license-audit/ci/check.py --update-baseline       # rewrite the baseline from HEAD
```

## Adopting it in the other repositories (follow-up, not done here)

For each repository, in its own branch and PR:

1. Copy `tools/license-audit/ci/` (script) and the workflow; point the workflow at the repository's
   own container/pins and keep `fetch-depth: 0` and read-only permissions. Reuse the same action SHA pin
   style as the repository's other workflows.
2. Run the audit (`audit.py`) first so headers exist where the rules allow it, then run
   `check.py --update-baseline` once to record the remaining debt, and commit `baseline.json` (with its
   `.license` sidecar).
3. Adjust the rule e allowlist in `check.py` if the repository has history-rewrite tooling.
4. Keep one canonical copy of `check.py` (this repository) and sync the others, as the el10 CI files
   are synced across forks.

## Raising the bar

- Shrink the baseline in every PR that adds a header or sidecar to a listed file: rerun
  `--update-baseline` and commit the smaller file.
- When `reuse lint` is clean for a repository, remove its `|| echo` fallback so it blocks.
- When the baseline is empty, rule d protects every file. Add stricter rules later (for example require
  `SPDX-FileCopyrightText`), each with a test.

A "leading comment" is any of the first 80 lines that starts with a comment leader (`#`, `//`,
`/*`, `*`, `--`, `;`, `<!--`, `{*`, `%`, `REM`), plus every line inside a multi-line `<!-- ... -->`
block, the header layout of Markdown, HTML and XML files.

## What it does NOT guarantee

- It reads headers only. It does not detect code copied from another project, wrong provenance, or a
  header that says the wrong thing; a file whose header was already wrong is invisible to it.
- A file with no header is baselined debt, not a decision about its license (it is not licensed by
  the gate passing).
- A leading comment with an SPDX tag is trusted as written; the tag is not compared with the text of
  the notice.
- Rule b is textual: a removed notice that is reworded and re-added with other text passes only if the
  line is identical; a rename with heavy edits can hide a change from git's rename detection.
- Not a legal certification. `reuse lint` and `check.py` pass or fail mechanical conditions; a person
  decides compliance. PyPI installation of `reuse` is pinned by version, not by hash.

## Troubleshooting (found by running the workflow steps in a clean `debian:13` container)

- `reuse lint` needs the `file` package (or the `charset-normalizer` extra) to detect encodings. Without it the tool crashes with `NoEncodingModuleError`; the job installs `file` and the step fails if the report has no `# SUMMARY` section, so a crash cannot pass as "informational debt".
- A job that ends with "The job was not started because recent account payments have failed or your spending limit needs to be increased" never ran any step: it is a GitHub billing or spending-limit matter of the account, not a result of this gate. Until it is fixed, run the same steps locally or in a container as described above.

