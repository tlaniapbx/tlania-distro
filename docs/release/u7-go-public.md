# U7 decision package: make the Tlania repositories public (T20.6)

Input for the single blocking question U7 of `odd/tasks/tlania-debian13/phase-20-publication.md`
(T20.6, "La presentación es una única pregunta bloqueante (U7)"). It gathers the 23 repositories, the
refs each one would expose, the open audit findings with a proposed disposition, what cannot be undone,
the switch order and the exact calls `lab/go-public.sh` would make.

State: 2026-11-23, plan Log up to L178. Sources: `docs/release/audit-0.1.0-alpha.3.md` (the audit,
"O1"-"O5"), `docs/release/go-public.md`, `lab/go-public.sh --plan` (read-only, run for this page),
`git ls-remote` of every `tlaniapbx` repository (read-only, run for this page). Nothing on GitHub was
changed to write it. The owner's personal name and addresses are never written here; the text says
"the owner's personal name".

## The question

> U7: may the 23 repositories listed below be made public, in the order of "Switch order", with the
> ref set and dispositions chosen in "Decisions"?

With C4 fixed in the tooling, `lab/go-public.sh --apply` also creates `tlaniapbx/tlania-repo` (public,
empty, the 24th repository) right after tlania-distro; that creation waits for this same answer.

Answering U7 authorizes T20.6 only. It does not authorize T20.7 (signed tags, publication of the suite
and the ISO), the pbxapi communication to IssabelFoundation (asked separately, as the box requires) or
any history rewrite. Recommended answer: **yes, with the defaults of every decision below, executed
only after the preconditions are met**.

## Preconditions (not met today)

These come from the plan and must hold before the first write of `--apply`. U7 can be answered now;
execution waits for them.

| # | Precondition | Source | State 2026-11-23 |
|---|---|---|---|
| P1 | T20.5b and T20.5c verify boxes: scan re-run on the tips after the placeholders → 0 matches outside the allow list | T20.5b/c | open: placeholders pushed after the audit (L178), re-scan not recorded; O4 allow-list rows not written |
| P2 | Independent read-only verifier re-runs the T20.5 scans from the report's commands **before** U7 is presented | phase file line 33, D47 | not run |
| P3 | Freeze: no push between the audited commits and the switch; `git ls-remote` equal to the approved ref list | T20.6 first box | see "Contradictions" C5: the audit records no per-ref SHAs and two mains moved after it. Proposed baseline: the snapshot in "Repositories and refs" |
| P4 | Actions runs and artifacts archived and purged (`--purge-actions`) | L161 (FX-82), T20.5a | archive in progress; nothing deleted. The only blocker `--check` reports today |
| P5 | rc1 cut, if it is to be part of the frozen ref set | L178 | not cut (no `rc` tag on any remote) |
| P6 | Release asset names of tlania-sounds-es-mx `v1.0.0` checked (O5) | audit | done for this page: see O5 below |

## Repositories and refs

Snapshot of `git ls-remote https://github.com/tlaniapbx/<repo>` (authenticated, read-only), taken
2026-11-23 for this page. `HEAD` points at `main` everywhere; there are no `refs/pull/*`. "Digest" is
the first 12 hex digits of `git ls-remote <url> | sort | sha256sum`: the freeze check (P3) compares
the same command right before the switch. The full outputs are kept outside every repository.

Ref sets:

- **Set A (12 refs)**: branches `main`, `debian13`, `tlania`, `issabel-bridge`; tags `deb13-packaged`,
  `deb13-ported`, `el10-final`, `el10-bridge-final`, `main-before-debian13`, `main-before-rename`,
  `pre-rename`, `pre-rename-packaged`.
- **Set B (10 refs)**: set A without `issabel-bridge` and `el10-bridge-final`.
- **Set C (7 refs)**: `main`, `debian13`; tags `deb13-packaged`, `el10-final`, `main-before-debian13`,
  `pre-rename`, `pre-rename-packaged`.
- **sounds (4 refs)**: `main`, `debian13`; tags `deb13-packaged`, `v1.0.0` (plus one GitHub release).
- **distro (5 refs)**: branches `main`, `bridge-tests`; tags `deb13-packaged`, `el10-final`,
  `el10-bridge-final`.

| # | Repository | Ref set | Refs | `main` | Digest | Audit findings in its refs |
|---|---|---|---|---|---|---|
| 1 | tlania-framework | A | 12 | 2472656f22 | 64c60c15da91 | D1, F classes |
| 2 | tlania-email_admin | A | 12 | 3c105f7fdb | 4ad64c251b0b | D1, F classes |
| 3 | tlania-firstboot | A | 12 | 9911469865 | 550c9d50400d | D1 |
| 4 | tlania-config_helpers | B | 10 | ee6623be5f | 92c838aa21ab | D1, F classes |
| 5 | tlaniaPBX | B | 10 | e541469fe8 | 0ffedb33e703 | D1, F classes; L1/L3/L4 in the 8 non-active refs and in history (O2) |
| 6 | tlania-pbx | A | 12 | b9b034d9d3 | d2dd9c759d0d | D1, F5 |
| 7 | tlania-system | A | 12 | 7bd68832b5 | d34732344986 | D1, F classes |
| 8 | tlania-security | A | 12 | ea836d7a17 | 14a710c852cf | D1, F classes; L1 (1 test value) in the 8 EL refs and in history (O2) |
| 9 | tlania-reports | A | 12 | b9a5acfe8c | 0c1a7f73e8e0 | D1, F classes |
| 10 | tlania-agenda | A | 12 | e435f87516 | d28746bc3fdc | D1, F5 |
| 11 | tlania-endpointconfig2 | A | 12 | cd8a102aef | 429a9a8f9c8a | D1, F classes |
| 12 | tlania-my_extension | A | 12 | c44f5eab0e | 5b85b5ff07e2 | D1, F5 |
| 13 | tlania-extras | A | 12 | ea5f4bb35f | 8b08bcf05d93 | D1, F5 |
| 14 | tlania-storage | A | 12 | 06d6f8e101 | 196c8659ef8e | D1, F5 |
| 15 | tlania-geoip | A | 12 | bef7bb73dc | 9bf858ee78ba | D1, F classes |
| 16 | tlania-packetbl | A | 12 | 5d884624dc | 38f090e92c3a | D1, F6 |
| 17 | tlania-portknock | B | 10 | 61c5055b38 | 11fce48ddb89 | D1 |
| 18 | tlania-prosody-auth | B | 10 | d84c8bcfb7 | 6f391993a4df | D1, F classes |
| 19 | tlania-control-panel | A | 12 | 51aec18eb2 | 94fceac1eb2b | D1, F5 |
| 20 | tlania-sounds-es-mx | sounds | 4 | 9313b98200 | 55b1ddd7fb54 | D1; release assets (O5) |
| 21 | tlania-asterisk | C | 7 | 6b63cef465 | b0a319997259 | D1, F4 |
| 22 | tlania-release | C | 7 | f4513bac5f | c5176bdaef9b | D1, F classes |
| 23 | tlania-distro | distro | 5 | e753ce5b68 | 7169a954dd79 | D1, F classes; L1-L4 in the 4 non-`main` refs and in history (O2); L5 (O3) |
| | **Total** | | **243** | | | |

The numbering is the switch order of `lab/go-public.sh` (see "Switch order").

### What the history exposes regardless of refs

Checked for this page on the local clones (their refs equal the remote snapshot): in tlania-distro,
tlaniaPBX and tlania-security every frozen tag and branch is an **ancestor of `main`**, except
`bridge-tests` / `el10-bridge-final` (tlania-distro) and `issabel-bridge` / `el10-bridge-final`
(tlania-security), each 1 commit off `main`. A scan of those three bridge-only commits (diff and
message) with `tools/audit-personal-data.sh` and the out-of-repo terms finds only `PERSON` (D1) and no
lab value.

Consequence: every lab value of the frozen refs (L1-L4) is also in the history of `main`, which goes
public anyway. Placeholders on the tips (done in L178) change only what a reader sees on the current
tree; deleting a frozen ref hides **no** lab value. Only a history rewrite of `main` would remove
them.

## Decisions

Each decision has options, a recommended default and the consequence of each. The defaults together
are the recommended answer to U7.

### O1: the owner's personal name as the public project identity

The owner's personal name is the author, committer and tagger of every project commit and of the 162
annotated tags in all 23 repositories, and it is in `debian/changelog`, `debian/copyright`, `NOTICE`,
`README.md`, `LEGAL.md`, `*.spec` and 19 commit messages. Placeholders cannot remove it.

| Option | Consequence |
|---|---|
| **a. Confirm it as the public identity (default)** | Nothing to change. The name becomes public, permanently, in git metadata, changelogs, package metadata of every `.deb` and in search indexes. This matches the rewrite rule "owner only as the project identity" (L159) |
| b. Replace it by a project identity (for example "Tlania Project") | One more rewrite of all 23 repositories (repeat of L159-L177: dry run on mirrors, verification, leased force-push, re-clone), new SHAs everywhere, new package changelog entries, rc ISO rebuilt; must happen **before** the switch, it is impossible after |

Recommended: **a**, unless the owner does not want the name public; in that case **b** now, never later.

### O2: lab data in tips, frozen refs and history

O2a, placeholders on the active tips: **done** (L178: tlania-distro `main`, tlaniaPBX `main`/`debian13`;
mapping kept outside every repository). Open: the re-scan of P1.

O2b, the frozen refs that still carry private RFC 1918 lab addresses, host names, the lab directory
name, home paths, VMIDs or a captured MAC in their tips:

- tlania-distro: `deb13-packaged`, `el10-final`, `el10-bridge-final`, `bridge-tests`;
- tlaniaPBX: `tlania`, `deb13-packaged`, `deb13-ported`, `el10-final`, `main-before-debian13`,
  `main-before-rename`, `pre-rename`, `pre-rename-packaged`;
- tlania-security: the 8 EL refs `tlania`, `el10-final`, `main-before-debian13`, `issabel-bridge`,
  `el10-bridge-final`, `main-before-rename`, `pre-rename`, `pre-rename-packaged` (1 test value).

None of them carries a credential or personal data other than D1 (T20.5a gitleaks clean; audit 0
P1/P2/P3). The lab is retired (D48) and the addresses are private ranges not routable from outside.

| Option | Consequence |
|---|---|
| **a. Publish them with a written reason (default)** | Reason recorded in T20.5c: private RFC 1918 addresses and names of a retired, non-routable lab; no credentials; the same values are in `main`'s history anyway. The EL and pre-rename history stays citable (the plan quotes these tags) |
| b. Keep them private: keep a local mirror, then delete those refs from the remote before the switch | Hides no lab value (they are all reachable from `main`, see above), breaks every plan and doc reference to these tags, and changes the approved ref list (the freeze baseline must be retaken). Commits that become unreachable can stay readable by SHA on GitHub until its garbage collection |
| c. Rewrite the history of `main` in the three repositories to placeholder the values | Removes the values; costs another rewrite (as O1b, limited to three repositories), new SHAs, re-tag, rc rebuild |

Recommended: **a**. Option b gives no privacy benefit; c only if the lab addresses must not be public.

### O3: one lab address in a tlania-distro commit message

The `<lab-host>` address is in the body of the commit "docs: integrate the Proxmox test lab into the
plan", reachable from `main`, `deb13-packaged` and `el10-final`.

| Option | Consequence |
|---|---|
| **a. Accept it (default)** | A private address of the retired lab host, the same class as O2a; no change |
| b. Rewrite tlania-distro once more | New SHAs for tlania-distro only (the code repos are untouched), re-verification as L177 |

Recommended: **a** (consistent with O2a).

### O3b: lab values that exist only in history (L186)

The refreshed audit of 2026-11-27 found four more classes of value that no longer exist on any tip
(O2a removed them) but are still in the pre-placeholder history of tlania-distro and tlaniaPBX, hence
reachable from `main`. Values are not written here; the audit lists them by repository and commit.

| Class | Placeholder | What it is | Risk |
|---|---|---|---|
| Lab home path | `<home>` | a path under a personal directory | reveals a local user name and layout |
| Lab API token ID | `<lab-token-id>` | the identifier of a lab API token, not its secret | an identifier alone grants nothing; the secret is stored only outside every repository |
| Reference VM MAC | `<reference-vm-mac>` | the entity MAC of the retired reference VM | identifies a retired guest |
| Lab phone MAC | `<phone-mac>` | the MAC of a lab phone | identifies one device |

| Option | Consequence |
|---|---|
| **a. Accept them, with a written reason (default, same as O2b and O3)** | The lab is retired (D48), the values are private-range or identifier-only, no credential is exposed (T20.5a gitleaks clean). Add them to the O2/O3 disposition rows. |
| b. Rewrite the history of tlania-distro and tlaniaPBX | Removes them; new SHAs, re-tag and rc rebuild, as O1b limited to two repositories |

Recommended: **a**, and revoke the lab API token whose ID appears (it is retired with the lab) so the
identifier cannot be used for anything. The revocation is a user action in the lab host; it is not
done here.

### O4: allow-list rows for the F1-F6 classes

Write the reviewed F1-F6 rows into the out-of-repo allow list so the T20.5b verify box ("0
unreviewed matches per repository") holds on a re-run. No option worth choosing against it: **do it**
(it is part of P1). Without it the verify box cannot be checked.

### O5: other GitHub content

| Item | Proposal | Consequence |
|---|---|---|
| The extra private repository in the account (not one of the 23) | **Stays private** (default; no option). `lab/go-public.sh` only writes to its built-in list (D19) | none |
| tlania-sounds-es-mx release `v1.0.0` (8 tarballs + `SHA256SUMS`) | Names checked for this page: clean. The two GSM tarballs were opened: their tar entries carry the development machine's local account name as owner and group (the value the audit replaces by `<home>` in paths), not the owner's personal name. **Default: accept** (a generic local account name) | Re-packing with `--owner=0 --group=0` changes the checksums in `sources/tlania-sounds-es-mx.sha256`, so a new package revision and an rc rebuild. The other 6 tarballs were not opened (same build, presumably the same owner field) |
| Issues tab (enabled, 0 items) | **Keep enabled** (default): the Debian derivatives guidelines cited by D23 expect an own bug tracker | Disabling hides the only public bug channel |
| Old personal fork remotes of the PBX workspace (hold the pre-rewrite history) | **Stay private** (default; T20.6 last verify box) | Making them public would publish the data the rewrite removed |

### O6: GitHub Actions runs and artifacts of the private period

Decided in L161 (FX-82): archive everything privately, then delete it from GitHub right before the
switch. State now: `--check` lists 420 runs and 340 artifacts across the 23 repositories (tlania-distro
alone 55 runs; CI keeps adding them); the private archive's `MANIFEST.tsv` holds 385 run logs and 303
artifacts and an archive worker is still completing it. Most of them predate the rewrite: logs and
`.deb` artifacts carry the pre-rewrite history and the old maintainer address. No option to choose:
`--purge-actions` re-lists, archives what is missing, refuses on any unarchived id, then deletes.

### O7: protections that a free account only allows once public

On a free account the API refuses branch protection and secret scanning on private repositories
(HTTP 403, `security_and_analysis: null`, measured 2026-11-23, L168). Actions default permissions are
already `contents: read` on all 23.

| Option | Consequence |
|---|---|
| **a. Per repository: switch, then immediately enable secret scanning, push protection and `main` protection, read back, then the next repository (default; what `--apply` does)** | Each repository is public without push protection for the seconds between two API calls; the freeze means nothing is pushed in that window |
| b. Pay for GitHub Pro for the switch to set them while private | Matches the box text literally; costs a subscription for one operation |

Recommended: **a**. The protection body is: no force push, no deletion, admins included, no required
checks or reviews; only `main` is protected (`debian13` is not).

### O8: deploy keys and `*_DEPLOY_KEY` secrets

8 deploy keys (title `ci-sibling-readonly`, in framework, email_admin, config_helpers, tlaniaPBX, pbx,
system, reports, agenda) and 168 secrets (the same 8 `TLANIA_*_DEPLOY_KEY` names in 21 repositories;
none in tlania-sounds-es-mx or tlania-distro). **Default: delete all of them after the last repository
is public** (`--apply` step 3). The CI then clones the siblings over HTTPS (`sibling` function in
`.github/workflows/deb13.yml`, its fallback when the key is empty). Deleting them earlier breaks CI
while some siblings are still private.

## Decisions taken (2026-11-30)

Taken by the orchestrator under the user's instruction "arregla los problemas y toma decisiones hasta acabar", always the recommended
default and always reversible until the switch. Taking a decision is not executing the switch: nothing in this table makes a repository
public, deletes a run, a key or a secret, or touches a remote ref. `lab/go-public.sh --apply` (T20.6, U7) still needs the user's explicit
authorization at that moment.

| Decision | Chosen | Why | Done now |
|---|---|---|---|
| O1 public identity | **a**, keep the owner's name | S4 asks for it verbatim ("Pon que la hizo ... Garrido"); the name is the credit of the modernization | nothing to change |
| O2a placeholders on the tips | done (L178) | | re-scan below |
| O2b frozen refs | **a**, publish with the written reason of O2b | private RFC 1918 addresses and names of a retired, non-routable lab; no credential; the same values are in `main` history | recorded here |
| O3 one address in a commit message | **a**, accept | same class as O2a | recorded |
| O3b history-only lab values | **a**, accept; the owner revokes the retired lab API token | identifier alone grants nothing | the revocation is a user action in the lab host |
| O4 allow list | **applied** | the reviewed F1-F6 rows | out-of-repo file `audit-allow.txt` 89 -> 3410 rows (backup kept), including two fake commands of `lab/tests/pve_egress_test.sh` (`PVE`) |
| `LAB-DIR` (25 lines in tlania-distro) | **narrow the term, do not rename** | the name of the lab data directory carries no user name (a user path is the separate `HOME` class); renaming would change lab-only artifact and host names used by the lab scripts and the preseed. The scanner never applies allow rows to hits of the terms file (only to its generic patterns), so an allow row cannot accept them: the term now matches only a personal path to the directory (`/home/<user>/<dir>`) | out-of-repo `audit-terms.txt` edited (backup kept); the tips of tlania-distro show `LAB-DIR` 0 |
| `EMAIL` and `PERSON` in tips | **accept as attribution, do not allow by class** | they are copyright holders, authors and translators of upstream files whose license requires keeping them (S5), already public upstream, plus the project identity (O1); a class-wide allow row would hide a new private address | documented, the counts stay visible in every audit run |
| O5 other GitHub content | defaults: extra private repository stays private, sounds release clean, issues tab on, old personal forks stay private | | applied at T20.6 |
| O6 Actions runs and artifacts | the L161 decision stands: archive privately, then purge right before the switch | | applied at T20.6 (`--purge-actions`, destructive) |
| O7 protections | **a** per repository: switch, then secret scanning, push protection and `main` protection, read back | | applied at T20.6 |
| O8 deploy keys and secrets | **default**: delete all after the last repository is public | | applied at T20.6 (destructive) |

Re-scan of the active tips with the gate of T20.5 (`tools/active-tip-gate.sh`, classes `LAB-IP LAB-HOST PVE HOME`) over the 23 `official/main`
refs and the allow list now in force: `LAB-IP=0 LAB-HOST=0 PVE=0` everywhere; `HOME=1` only in tlania-distro, the line of the plan Log
corrected in this branch, after which the gate passes (`GATE PASS`). The classes that are not gate classes stay informative: `PERSON` and
`EMAIL` (attribution, see above), `PHONE`, `CRED` and `MAC` (counts per repository in the audit of 2026-11-30: PHONE 0 on every tip except
tlania-distro 4 and tlania-system 1, CRED 1 in tlania-system) were reviewed by hand on 2026-11-30 and are false positives: long numbers in the plan Log and in a CSV, an octal file mode in `backupengine` and the path of a fake secret file in a test.

## What cannot be undone

- **Copies made while public.** Anyone can clone, fork or mirror during the public period. Turning a
  repository private again does not reach those copies; GitHub keeps public forks public in a separate
  network when the parent goes private.
- **Indexing and archives.** Search engines, GitHub code search, the public event stream and archivers
  (for example Software Heritage) can record contents and metadata, including the O1 identity, within
  hours.
- **Package metadata.** Once T20.7 publishes the suite and the ISO, every `.deb` changelog carries the
  O1 identity; that is outside T20.6 but follows from it.
- **History decisions.** After the switch, O1b, O2c and O3b are no longer useful: a rewrite then only
  changes the canonical repositories, not the copies.
- Reversible: visibility itself, the protections, the Actions settings. The Actions purge is
  irreversible on GitHub but kept in the private archive.

## Switch order

The box: tlania-framework and tlania-email_admin (siblings other CI runs read) → the other components
→ tlania-asterisk, tlania-release → tlania-distro → `tlania-repo` and the T16.2 hosting; never the
repository D19 forbids. `lab/go-public.sh` follows it with the other components in
`repo/components.list` order (rows 3-20 of the table above, 18 repositories including
tlania-sounds-es-mx). Then `tlania-repo` as its own step (C4, fixed in the tooling): created public
and empty when missing, secret scanning and push protection right away, GitHub Pages from `main` `/`
(the branch release.yml's deploy pushes to) and the protection on `main` once the first release deploy
created `main` (a re-run of `--apply` after that deploy).

## Commands

Read-only, run for this page (token only in `GH_TOKEN` of each `gh` call; never in argv or output):

```sh
lab/go-public.sh --plan --token-file <token-file>
```

Result: `check: BLOCKED`, one blocker per repository, all the same: "Actions not purged". Everything
else is ready: all 23 private, default branch `main`, `main` present, workflow permissions `read`;
branch protection, secret scanning and push protection `n/a` (private repository of a free account).

The sequence after U7 and the preconditions (not run; each has its own typed gate):

```sh
lab/go-public.sh --check --token-file <token-file>                       # fresh, GET only
lab/go-public.sh --purge-actions --token-file <token-file> --i-understand # types "delete R runs and A artifacts in N repositories"
lab/go-public.sh --apply --token-file <token-file> --i-understand         # types "make 24 repositories public"
```

What `--apply` would call, from the `--plan` output (repository `r` in the switch order; ids
elided):

```text
# 1. while private: workflow permissions already read on all 23 (no call)
# 2. per repository, in order, each read back before the next (23 x):
gh api -X PATCH repos/tlaniapbx/<r> -f visibility=public
gh api -X PATCH repos/tlaniapbx/<r> --input security.json      # secret scanning + push protection
gh api -X PUT repos/tlaniapbx/<r>/branches/main/protection --input protection.json
gh api repos/tlaniapbx/<r>
gh api repos/tlaniapbx/<r>/branches/main/protection
# 2b. tlania-repo, after tlania-distro (missing → will be created; nothing before U7):
gh api -X POST user/repos -f name=tlania-repo -F private=false -F auto_init=false
gh api repos/tlaniapbx/tlania-repo                              # owner tlaniapbx, not a fork, public
gh api -X PATCH repos/tlaniapbx/tlania-repo --input security.json
#    once main exists (first release deploy, first_release: true), on a re-run of --apply:
gh api -X POST repos/tlaniapbx/tlania-repo/pages --input pages.json   # {"source":{"branch":"main","path":"/"}}
gh api -X PUT repos/tlaniapbx/tlania-repo/branches/main/protection --input protection.json
# 3. after all are public: 8 x
gh api -X DELETE repos/tlaniapbx/<r>/keys/<id>                 # ci-sibling-readonly
#    and 168 x
gh api -X DELETE repos/tlaniapbx/<r>/actions/secrets/TLANIA_<NAME>_DEPLOY_KEY
# 4. per repository, anonymous:
git -c credential.helper= clone -q --depth 1 https://github.com/tlaniapbx/<r> <tmp>/<r>
curl -q -s -o /dev/null -w '%{http_code}' https://github.com/tlaniapbx/<r>   # 200
```

Request bodies: `workflow.json` `{"default_workflow_permissions":"read","can_approve_pull_request_reviews":false}`;
`security.json` enables `secret_scanning` and `secret_scanning_push_protection`; `protection.json`
`{"required_status_checks":null,"enforce_admins":true,"required_pull_request_reviews":null,"restrictions":null,"allow_force_pushes":false,"allow_deletions":false}`.

Not covered by the tool, done separately in T20.6: a new CI run on `main` green in every repository,
HTTP 200 on the published `InRelease` (tlania-repo is created and gets Pages through the tool, C4), and the
check that the old personal fork remotes are still private.

## Contradictions between the plan and the tooling

| # | Plan text | Reality | Proposed fix |
|---|---|---|---|
| C1 | T20.6: "Antes del cambio, por repositorio: escaneo de secretos y protección de push habilitados; protección de rama en `main`" | Impossible on a free account while private (HTTP 403); `--apply` sets them right after each switch (go-public.md, L168) | Amend the box to the O7a order, or choose O7b |
| C2 | T20.6: "los dos secretos de claves de despliegue" | 8 secret names in 21 repositories (168), plus 8 deploy keys | Amend the box: 8 names |
| C3 | T20.6: "→ los otros 17 componentes →" | 18 (tlania-sounds-es-mx is the 18th; 2 + 18 + 2 + 1 = 23) | Amend the box: 18 |
| C4 | T20.6: "→ `tlania-repo` y el alojamiento de T16.2" | `tlaniapbx/tlania-repo` does not exist on GitHub (API 404) and `lab/go-public.sh` does not handle it | Add a separate step: create it public (or choose the D36 alternative) after tlania-distro. **Fixed in the tooling (2026-11-27)**: step 2b of `lab/go-public.sh` (see `go-public.md`); the creation itself still waits for U7 |
| C5 | T20.6: "`git ls-remote` de cada repositorio igual a los SHA del informe de auditoría" | The audit report lists no per-ref SHAs, and `main` of tlania-distro and tlaniaPBX moved after it (placeholders and the license report, L178) | Re-scan the moved tips (P1), take this page's snapshot as the approved list, compare digests right before `--apply` |
| C6 | Phase file line 33: the T20.5 verifier runs "antes de la presentación de U7" | Not run; T20.5b/c/d boxes open | Run it (P2) before the answer is acted on |
| C7 | go-public.md "Bloqueos que muestra `--check` hoy": default branch `debian13`, sounds without `main` | Stale: all 23 now have default branch `main` (L174); the only blocker is the Actions purge | Update that section |
| C8 | T20.5c: the ref decision covers "las etiquetas de la rc" | No rc tag exists yet (P5); cutting rc1 after the freeze snapshot breaks P3 | Cut rc1 first, then take the freeze snapshot |

Status (L179, 2026-11-23): C1, C2, C3, C5 amended in the T20.6 boxes of the phase file; C7 updated in
`go-public.md` from a fresh `--plan` (only blocker: the Actions purge, 422 runs and 340 artifacts); C4
recorded as an open T20.6/T20.7 box (nothing created). 2026-11-27: C4 fixed in the tooling —
`lab/go-public.sh` handles `tlania-repo` as its own step after tlania-distro (`--check`/`--plan` show
"missing → will be created"; `--apply` creates it only behind the U7 gate and the typed "make 24
repositories public"); tested only against the fake `gh`, nothing created on GitHub. Creation still
waits for U7. C6 and C8 remain open.
