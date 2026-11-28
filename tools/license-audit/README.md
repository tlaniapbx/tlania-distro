# license-audit

Header-only license and copyright audit for the Tlania repositories. Python 3 standard library
(PyYAML optional, a YAML-subset parser is built in). Tests: `python3 -m pytest tools/license-audit/tests`.

```
python3 -I tools/license-audit/audit.py [--config FILE] [--patch-dir DIR] [--report-dir DIR]
                                         [--apply] [--allow-dirty] REPO [REPO ...]
```

Default is a dry-run: nothing is written inside a repository. `--patch-dir` writes one
`<repo>.patch` (git format, check with `git apply --check`); `--report-dir` writes `<repo>.json`,
`.csv` and `.spdx.json` (SPDX 2.3 inventory, not a legal certification). Output directories inside a
scanned repository are refused. `--apply` writes only eligible categories (B and C), refuses a repo
with uncommitted tracked changes, and never commits.

## Rules (the tool enforces them; tests pin each one)

- The text of a file's own header decides its license: "version 2 ... any later version" is
  `GPL-2.0-or-later`; "version 2" with no later clause is `GPL-2.0-only`; no text means class L (or M
  on conflict) and no license is assigned. Licenses are never converted.
- Original notices are never removed or rewritten. A change is a pure insertion of comment lines
  after the prologue (BOM, shebang, coding line, PHP open tag, XML declaration, doctype, `@charset`,
  Dockerfile directives, YAML directives, front matter). `validate.py` rejects anything else: bytes
  changed or moved, non-comment insertion, token difference after stripping comments (S18),
  duplicated header, mixed newlines, changed BOM.
- Dates come from git (author date of commits by the Tlania identity); with no verified dates the
  change is blocked, never filled with a placeholder. The Tlania version is not written.
- Formats with no safe comment syntax (json, unknown `*.conf`, ...) get a `.license` sidecar, and only
  when they are original Tlania files (C). Media are never assigned a license.
- Idempotent: a file that already carries the Tlania SPDX header is `already-compliant`.
- File mode is kept (in-place write), symlinks and submodules are never touched, binaries are skipped.

## Categories

A inherited unmodified, B inherited and modified (eligible), C original Tlania (eligible), D vendored,
E media/binary, F generated, G legal texts, H documentation, I data/symlink/empty, J Debian
packaging, K repository metadata, L unknown license or origin, M contradiction.
C needs: no notice in the file, only Tlania commits, the file added by Tlania, and a repository whose
history is trusted (`repos.<name>.trust_history`). The license of C files is `GPL-3.0-or-later` unless
the repository contains `GPL-2.0-only` code (then `blocked: needs-license-decision`), or set
`original_license` per repository.

## Decisions workflow (S20)

Header-less files that only Tlania ever committed are class C, but in a repo that holds
`GPL-2.0-only` code they stay `blocked: needs-license-decision`. A verdict file per repo unlocks them:

```
<DIR>/<repo-dir-name>.verdict.tsv      # TSV, header: path<TAB>verdict<TAB>evidence<TAB>upstream_path
```

`verdict` is `ORIGINAL`, `INHERITED` or `UNCLEAR` (case-insensitive; anything else is an error, exit 2).
Rules (without `--decisions` nothing changes):

- Only a file that is currently C, header-less and blocked by `needs-license-decision` is looked up, by exact path.
  `ORIGINAL` makes it eligible; `INHERITED` / `UNCLEAR` keep it blocked with reason `inherited-upstream` /
  `originality-unclear` (category L, reported, never patched). A path with no row stays blocked, a row for any
  other path is ignored (counted as `ignored-rows`), a path listed twice with different verdicts is `UNCLEAR`.
- The header is `templates/original_decided.txt`: the Tlania banner, `Based on Issabel 5` only for repos in
  `issabel_derived_repos`, `Copyright (C)` and `SPDX-FileCopyrightText` with the years of the first and last
  Tlania commit, the short notice of the license, and `SPDX-License-Identifier:` = config key
  `decided_original_license` (`GPL-2.0-or-later`; notice in `templates/notice-<id>.txt`, a license with no
  notice template blocks the file). That identifier is used only for files unlocked this way. Placement follows
  the usual per-language rules; the block stays contiguous and directly against any existing leading comment,
  so the `Based on Issabel 5` line sits in the first comment block (repo gate `no_issabel_check.py`).
  Formats without comments get a `.license` sidecar with the same identifier.
- `validate.py` checks the unlocked change like every other (pure comment insertion, token comparison S18,
  notices preserved, no duplicate header) and also that the inserted identifier equals the decided one.
- The second run finds the Tlania header and plans 0 changes.

```
python3 -I tools/license-audit/audit.py --decisions /path/to/verdicts --patch-dir /tmp/p REPO        # dry-run
python3 -I tools/license-audit/audit.py --decisions /path/to/verdicts --apply REPO                  # writes, never commits
```

Holder extraction: a `(c)` line counts as a copyright holder only when a year, or a capitalized name and a
year within 12 characters, follows it; `Copyright` and `©` lines are holders as before (a list item such as
`(c) commit count per ref unchanged; ...` is not).

## Modules

`audit.py` CLI and planning, `classify.py` categories, `provenance.py` git history (renames followed
with `-M`, `follow_history` is the `--follow` reference), `headers.py` detection and per-language
rendering (php js ts css scss c cpp java python bash perl sql lua html xml yaml ini apache nginx
systemd asterisk makefile dockerfile markdown debian smarty po), `validate.py` safety checks,
`report.py` JSON/CSV/SPDX, `config.py` + `config.yaml`, `templates/*.txt` header text.

## Limits

History was rewritten once before this audit; a file whose upstream history was squashed away looks
original. Review category C reasons before `--apply`. Debian files (J), docs (H) and legal texts (G)
are reported but not patched. Notices that are not comments (docstrings) go to L, not edited.
