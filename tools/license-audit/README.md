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
