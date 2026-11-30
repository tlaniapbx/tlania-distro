<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# T20.5 verifier handoff: final audits before the repositories go public

This file is the brief for the independent verifier of T20.5
(`odd/tasks/tlania-debian13/phase-20-publication.md`, T20.5d, Risk item 2: a missed value cannot be
taken back once the repositories are public). The orchestrator launches the verifier with the prompt in
section 1 and nothing else. The verifier is read-only: it never writes to a repository, never
pushes, never changes a visibility, never deletes a run, and never touches the lab. It works on fresh
clones made for the verification and reports counts and dispositions, not the audited values.

Specs: S4, S11, S14, S16. Source of the commands: `docs/release/audit-0.1.0-alpha.3.md`, section
"Method (repeatable)". No address, host name, token or personal name appears here; the term and
allow lists live outside every repository (`$AUDIT_DIR`).

## 0. What is verified and what is expected to fail today

| Check | Command family | Expected today |
|---|---|---|
| Tips and history of the 23 repositories contain no value from the term list | `tools/audit-personal-data.sh --rev`, `--history`, `--objects` | Fails until the open decisions below are applied |
| Commit and tag metadata carry only the project identity and upstream authors | `git log --all --format=...`, annotated tags | Waits for decision O1 (the identity that stays public) |
| Binary and captured content reviewed | `git log --all --diff-filter=A --name-only`, image blob scan | Re-listing needed after the latest commits |
| Captured directories reviewed file by file | `docs/baseline/**`, `docs/proxmox-lab.md` and the others in the audit report | Dispositions are still proposals |
| Outside-git side (runs, artifacts, releases, keys, secrets, hooks) | read-only `gh api` counters | 695 runs, 62 artifacts, 1 release, 8 deploy keys and 168 secrets on 2026-11-29 |
| Three license gates | `tools/legal/coherence.py`, `tools/legal/licenses_table_test.sh`, `rename/gate/no_issabel_test.sh` | Green on the branches that carry the fixes; green on `main` after the merges |
| Approved reference list equals the remote | `git ls-remote` against the list in `docs/release/u7-go-public.md` | Waits for the per-reference decision |

Open decisions that must be applied before a clean result is possible (all user-owned, see
`docs/release/u7-go-public.md`): O1 (identity), O4 (allow list, proposal not applied), the lab
directory name in tlania-distro (12 lines), the disposition of every reference that carries lab values,
and what of `odd/` is published. A verifier run before they are applied is useful only to confirm
the counts; it must say so and not report a pass.

## 1. Launch prompt (fill the three `<...>` values)

```
You are the independent verifier of T20.5 for Tlania 0.1.0 alpha.
Read docs/release/verify-t20.5-handoff.md in <tlania-distro clone> and follow it exactly.
Working directory for fresh clones: <scratch dir outside every repository>.
Audit files (terms, allow list): <$AUDIT_DIR>; read them only through the audit script, never print them.
Return: one verdict per check of section 0 (PASS, FAIL or BLOCKED-BY-DECISION), the observed counts,
and the exact command lines you ran. Do not print, quote or summarise any value that matches a term.
```

## 2. Rules for the verifier

- Fresh clones of the 23 repositories from the remote under test, made for this run. Do not reuse the
  orchestrator's clones.
- GitHub access is read-only `gh api` calls with a read-only credential supplied through the
  environment for the run. Never print the credential, never put it in an argument, never store it.
- The audit script prints counts per repository and a finding class; a finding is reviewed by
  disposition (allowed with a reason, replaced by a placeholder, or kept private), never copied into
  the report.
- Nothing in the report may contain a lab address, a host name, a path under a personal directory,
  a token, a phone number or a person's name. Use the placeholders `<lab-host>`, `<reference-vm>`,
  `<production-pbx>`, `<gateway>`, `<lab-vm-N>`, `<did>`, `<phone>`, `<home>`.
- If a command cannot run (missing tool, no access), report BLOCKED with the reason; do not infer a
  result.

## 3. Probe commands

Run from the workspace root, with `$AUDIT_DIR/audit-terms.txt` and `$AUDIT_DIR/audit-allow.txt`.

1. Refs: `git for-each-ref refs/heads refs/tags refs/remotes/origin` in each fresh clone. Deduplicate
   the tips by tree.
2. Tips: `tools/audit-personal-data.sh --rev <repo>/.git <tree> --terms ... --allow ... --label <repo>`
   for each distinct tree.
3. History: `tools/audit-personal-data.sh --history <repo>/.git --terms ... --allow ... --label <repo>`
   (every line added in `git log --all -p`).
4. Objects: `tools/audit-personal-data.sh --objects <repo>/.git --terms ... --label <repo>`
   (every stored object). Also write `git log --all --format='COMMIT %h%n%B'` and
   `git for-each-ref refs/tags --format='%(contents)'` to a scratch directory and scan it with `--tree`.
5. Without the allow list: repeat 2 and 3 for tlania-distro, tlaniaPBX, tlania-packetbl and
   tlania-security, to count every private-range address in the directories under review.
6. Origin: attribute each history finding to the author of the commit that added it; a value is "own"
   when no upstream commit added it.
7. Metadata: `git log --all --format='%an <%ae>%n%cn <%ce>' | sort -u` and the tagger of every annotated
   tag, matched against the terms. Report counts only.
8. Binaries: `git log --all --diff-filter=A --name-only` filtered by
   `png|jpg|jpeg|pcap|sql|tar|gz|tgz|db|sqlite|log|wav`, and every image blob in
   `git rev-list --all --objects` checked for metadata chunks (`tEXt|iTXt|zTXt|eXIf|XMP`), personal
   directory paths and term matches.
9. GitHub side (read-only): per repository `repos/{r}` (visibility, wiki, pages, homepage, forks),
   `actions/runs`, `actions/artifacts`, `issues?state=all`, `pulls?state=all`, `releases`, `keys`,
   `actions/secrets` (names only), `hooks`, `environments`. Scan the descriptions and the release body.
10. License gates: `python3 -I tools/legal/coherence.py <workspace>`, `bash tools/legal/licenses_table_test.sh`
    with `LICENSES_WORKSPACE=<workspace> LICENSES_REF=origin/main LICENSES_REQUIRE=1`, and
    `bash rename/gate/no_issabel_test.sh`.
11. Approved references: `git ls-remote <remote>` of each repository compared with the approved list in
    `docs/release/u7-go-public.md`.

## 4. Verdict and correction

- One verdict per check of section 0, with the commands and counts that support it.
- Blockers get one correction batch by the orchestrator that fixes every reported blocker, then one
  recheck limited to those blockers. A new finding after that is reported as a follow-up, not as a new
  full sweep. Blockers still open become one decision for the user.
- The probe forms that found something are added as regression tests in the responsible repository
  (RED first), and the report is attached to the Log of the plan index.
