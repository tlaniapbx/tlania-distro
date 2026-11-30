# Pre-publication audit 0.1.0-alpha.3 on the rewritten history (T20.5)

Task T20.5 of `odd/tasks/tlania-debian13/phase-20-publication.md`, read-only pass on the history
rewritten on 2026-11-23 (L169, L176; independently verified in L171, L177). Date: 2026-11-23.
Scope: the 23 repositories of the `tlaniapbx` account (the 22 component clones and tlania-distro),
every branch and tag. It replaces the T20.5b tables of `audit-0.1.0-alpha.md`, which describe the
history before the rewrite; the gitleaks result of T20.5a in that report stays valid.

This report only counts and classifies. It applies no placeholder, deletes no ref, rewrites nothing
and changes no GitHub setting. No value appears in clear: findings are counted by category and by
the value id that `tools/audit-personal-data.sh` prints (first 10 hex digits of the SHA-256 of the
value); lab values are named by their placeholder.

## Summary

- **P1 / P2 / P3 (phones, institutional e-mail, personal login): 0** in every tip, in `git log --all -p`,
  in commit and tag messages and in commit, committer and tagger metadata of the 23 repositories.
  The `<person-org>` and `<person-login>` terms match nothing anywhere.
- **Project identity:** one identity, `<person> <taniapbx@gmail.com>`, is used for every commit, commit
  and tag the project made (1 of 42 distinct identities; 41 are upstream). Its name is the owner's
  personal name (term `<person>`). The same name is in `debian/changelog`, `debian/copyright`,
  `NOTICE`, `README.md`, `LEGAL.md` and `*.spec` of every repository, and in 19 commit-message lines.
  This is the planned public identity (D-L166 UID, rewrite rule "owner only as the project identity"),
  but nobody has confirmed it in writing: decision **O1**.
- **Lab data that is still there:** tlania-distro (all 5 refs), tlaniaPBX (all 10 refs) and
  tlania-security (EL refs only) hold lab addresses, host names, the lab directory, home paths and
  VMIDs in tips. They are in the history of every ref that contains them, plus one lab address in a
  tlania-distro commit message. These are the inputs to the placeholder decision (T20.5c, **O2/O3**).
  Nothing was applied.
- **Captured binaries:** no pcap, log, tar or dump from a real machine. Images the project added
  carry no metadata chunks and no term matches. The 4 project WAVs are synthetic fixtures (512-4096
  bytes). Everything else is upstream assets that are already public.
- **GitHub side:** 378 Actions runs and 335 artifacts are still stored, most of them from before the
  rewrite. The artifacts include `.deb`s whose changelog carries the old maintainer address. There are
  8 deploy keys and 168 deploy-key secrets (8 names × 21 repos). Issues, pull requests, wikis, Pages,
  webhooks, environments and forks: 0. One release (tlania-sounds-es-mx `v1.0.0`, 9 assets, body
  clean). One more private repository in the account is out of scope: it must stay private (**O5**).
- **Unreviewed after this pass: 0 classes.** Every finding falls in one of the disposition rows
  below. Item by item the script still prints them, because no allow-list entry was added in a
  read-only pass. To make the Verify box of T20.5b print 0, the allow-list rows of the dispositions
  have to be written first (**O4**).

## Method (repeatable)

Run from the workspace root with the two audit files kept outside every repository
(`$AUDIT_DIR/audit-terms.txt`, 12 terms in the categories LAB-DIR, LAB-HOST, LAB-IP and PERSON,
each with its placeholder; `$AUDIT_DIR/audit-allow.txt`, 88 IP_PRIVATE allow entries).

1. Refs: `git for-each-ref refs/heads refs/tags refs/remotes/official` per clone. The clones were
   re-made from the rewritten remotes (L169, L176); local heads equal `official/*`. The tips were
   deduplicated by tree: 3 to 7 distinct trees per repository, 129 in total.
2. Tips: `tools/audit-personal-data.sh --rev <repo>/.git <tree> --terms … --allow … --label <repo>`
   for each distinct tree.
3. History: `tools/audit-personal-data.sh --history <repo>/.git --terms … --allow … --label <repo>`
   (every added line of `git log --all -p`).
4. Commit and tag messages: `git log --all --format='COMMIT %h%n%B'` and
   `git for-each-ref refs/tags --format='%(contents)'` written to a scratch directory and scanned with
   `--tree`. The script's history mode does not read messages, so this step adds that coverage.
5. Without the allow list: the same as steps 2 and 3 for tlania-distro, tlaniaPBX, tlania-packetbl
   and tlania-security. This counts every RFC 1918 address in the directories under review,
   including the allow-listed ones.
6. Origin: each history finding is attributed to the author of the commit that added it
   (`taniapbx@` = project, anything else = upstream). A value counts as "own" when no upstream commit
   added it.
7. Metadata: `git log --all --format='%an <%ae>%n%cn <%ce>' | sort -u` and the tagger of every
   annotated tag, matched against the terms. Only counts are kept.
8. Binaries: `git log --all --diff-filter=A --name-only` filtered by
   `png|jpg|jpeg|pcap|sql|tar|gz|tgz|db|sqlite|log|wav`, attributed by author. Every image blob in
   `git rev-list --all --objects` is checked for metadata chunks (`tEXt|iTXt|zTXt|eXIf|XMP`),
   `/home/` paths and term matches.
9. GitHub: read-only `gh api` per repository: `repos/{r}` (visibility, wiki, pages, description),
   `actions/runs`, `actions/artifacts`, `issues?state=all`, `pulls?state=all`, `releases`, `keys`,
   `actions/secrets` (names only), `hooks`, `environments`. The descriptions and the release body
   were scanned with `--tree`.

## Per-repository result (distinct values)

`own` = value added only by project commits; `upstream` = value added by an upstream commit, which
upstream has already published. "Hist-only" = in the history but in no tip of the repository.

| Repository | Refs / trees | Tip `main` | All tips | Own | Upstream | History lines / distinct | Hist-only (own / upstream) |
|---|---|---|---|---|---|---|---|
| tlania-agenda | 12 / 6 | 9 | 10 | 1 | 9 | 35 / 11 | 1 (0 / 1) |
| tlania-asterisk | 7 / 3 | 2 | 3 | 3 | 0 | 18 / 3 | 0 |
| tlania-config_helpers | 10 / 5 | 3 | 3 | 3 | 0 | 20 / 3 | 0 |
| tlania-control-panel | 12 / 6 | 4 | 4 | 1 | 3 | 23 / 6 | 2 (0 / 2) |
| tlania-distro | 5 / 4 | 78 | 87 | 87 | 0 | 621 / 91 | 4 (4 / 0) |
| tlania-email_admin | 12 / 6 | 33 | 35 | 6 | 29 | 175 / 42 | 7 (0 / 7) |
| tlania-endpointconfig2 | 12 / 6 | 20 | 21 | 13 | 8 | 78 / 22 | 1 (0 / 1) |
| tlania-extras | 12 / 6 | 5 | 5 | 1 | 4 | 29 / 5 | 0 |
| tlania-firstboot | 12 / 6 | 1 | 1 | 1 | 0 | 19 / 1 | 0 |
| tlania-framework | 12 / 7 | 2519 | 2522 | 31 | 2491 | 14385 / 2526 | 4 (0 / 4) |
| tlania-geoip | 12 / 6 | 12 | 29 | 10 | 19 | 89 / 30 | 1 (0 / 1) |
| tlania-my_extension | 12 / 6 | 4 | 4 | 1 | 3 | 18 / 4 | 0 |
| tlania-packetbl | 12 / 6 | 10 | 10 | 1 | 9 | 25 / 10 | 0 |
| tlania-pbx | 12 / 6 | 43 | 43 | 1 | 42 | 175 / 53 | 10 (0 / 10) |
| tlaniaPBX | 10 / 5 | 186 | 192 | 54 | 138 | 1843 / 257 | 65 (0 / 65) |
| tlania-portknock | 10 / 5 | 1 | 1 | 1 | 0 | 13 / 1 | 0 |
| tlania-prosody-auth | 10 / 5 | 3 | 3 | 3 | 0 | 20 / 3 | 0 |
| tlania-release | 7 / 4 | 3 | 3 | 3 | 0 | 17 / 3 | 0 |
| tlania-reports | 12 / 6 | 47 | 47 | 9 | 38 | 144 / 56 | 9 (0 / 9) |
| tlania-security | 12 / 6 | 24 | 26 | 15 | 11 | 157 / 34 | 8 (0 / 8) |
| tlania-sounds-es-mx | 4 / 3 | 1 | 1 | 1 | 0 | 9 / 1 | 0 |
| tlania-storage | 12 / 6 | 3 | 3 | 1 | 2 | 17 / 3 | 0 |
| tlania-system | 12 / 6 | 42 | 43 | 22 | 21 | 286 / 50 | 7 (0 / 7) |

The "own" values are the `<person>` name (1 to 3 spellings per repository, D1) in 13 repositories,
plus:

| Repository | Own values other than the name (all tips) |
|---|---|
| tlania-distro | LAB-IP 8, LAB-HOST 6, PVE 3, LAB-DIR 1, HOME 1, PHONE 54, EMAIL 6, CRED 3, MAC 2 |
| tlaniaPBX | LAB-IP 5, HOME 2, PHONE 33, EMAIL 8, CRED 3, MAC 2 |
| tlania-security | LAB-IP 1 (EL refs only), PHONE 10, EMAIL 3 |
| tlania-framework | PHONE 16, EMAIL 12, CRED 1, MAC 1 |
| tlania-endpointconfig2 | CRED 7, MAC 4, EMAIL 1 |
| tlania-system | PHONE 9, MAC 7, EMAIL 5 |
| tlania-geoip | PHONE 9 |
| tlania-reports | PHONE 8 |
| tlania-email_admin | EMAIL 4, PHONE 1 |
| tlania-asterisk | EMAIL 1 |
| tlania-config_helpers, tlania-prosody-auth, tlania-release | PHONE 2 each |

The 4 own history-only values are all in tlania-distro: one CI URL with a token variable
(`.github/workflows/release.yml`), two form-test addresses (`docker/tests/gui_functional_a.sh`) and
one test count in `docs/manual/14-actualizaciones.md`. Classes F2 and F4: allowed.

Commit and tag messages (all repositories): PERSON 19 lines (D1), LAB-IP 1 (O3), EMAIL 2 (an
upstream-style test address in a tlaniaPBX message, F4), PHONE 6 outside the short-hash headers
(bug numbers, test counts, fixture DIDs: F1/F2).

## Phone-shaped values: hand review

Each own PHONE value was looked up in its blob and classified without printing it:

| Repository | Pattern / fixture | Non-phone context | Read by hand |
|---|---|---|---|
| tlania-distro | 2 | 8 | 44: GitHub run IDs, short commit SHAs, byte sizes and PIDs in `odd/**` evidence lines and in `docs/baseline/vm-2026-11/logrotate.txt`, one Launchpad bug number, one disk-size threshold. None is a phone. |
| tlaniaPBX | 12 | 15 | 6: an Argentine-format caller-ID fixture built from the digit pairs 11-22-33-44, the SIPp battery DID `00…`, a blacklist fixture, PEAR doc numbers, a GitHub noreply ID, commit SHAs in `CHANGELOG.md`. None is real. |
| tlania-framework | 12 | 2 | 2: TCPDF font table entries |
| tlania-security | 2 | 1 | 7: GeoNames IDs in the GeoIP CSV fixture, size limits in privileged helpers |
| tlania-system | 4 | 0 | 5: size and time limits, 2^32 boundaries in tests |
| tlania-geoip | 0 | 1 | 8: GeoNames IDs and network numbers in `tests/update_test.sh` |
| tlania-email_admin | 0 | 0 | 1: the 32-bit quota limit |
| tlania-reports, config_helpers, prosody-auth, release | 13 | 0 | 1: a PNG-size computation |

Result: 0 real phone numbers and 0 DIDs from a real line. This closes P1 by reading.

## Dispositions

| # | Class | Where | Disposition |
|---|---|---|---|
| D1 | `<person>` (owner's name) as maintainer, copyright holder and commit/tag identity | every repository: tips, history, metadata, 19 message lines | **O1**: public if the owner confirms it as the project identity; otherwise a further rewrite (the name cannot be removed by placeholders) |
| L1 | Lab addresses: `<production-pbx>`, `<gateway>`, `<phone>`, `<reference-vm>`, `<lab-vm-N>`, `<lab-host>` | tlania-distro (8 distinct), tlaniaPBX (5), tlania-security (1, EL refs) | **O2**: placeholders on the active tips (default of T20.5c); the frozen refs keep them unless they stay private |
| L2 | Lab host: names, the API token ID form, node paths and VMIDs (PVE) | tlania-distro `docs/proxmox-lab.md`, `lab/**`, `lab/tests/**`, `odd/**`, `docs/debian/spikes/**`, `tests/deb/lxc-seam.sh` | **O2**: `<lab-host>` on active tips. VMIDs 200-249 are harmless on their own |
| L3 | Lab directory name and `/home/<user>` paths (1 distinct value each) | tlania-distro scripts and docs in every group; tlaniaPBX `docs/modernization/README.md`, `TEST_RESULTS.md` | **O2**: `<home>` in docs; `$HOME` or a variable in scripts |
| L4 | MACs from captures: the Asterisk entity ID of the reference VM, the lab phone's MAC | tlania-distro `docs/baseline/vm-2026-11/`; tlaniaPBX `docs/modernization/install-el10/12-pruebas-modulos.md` | **O2**: placeholder |
| L5 | Lab address in a commit message (`<lab-host>`, commit "docs: integrate the Proxmox test lab into the plan") | tlania-distro history, reachable from `main`, `deb13-packaged`, `el10-final` | **O3**: cannot be changed without another rewrite; accept as a private address, or rewrite |
| F1 | Fixture phones, DIDs, MACs and test addresses (555, 00…, locally administered or `00:…` MACs, `192.168.1.x`/`10.x` in tests) | framework, tlaniaPBX, system, security, reports, geoip, endpointconfig2, config_helpers, prosody-auth, release | Allowed (fixture) |
| F2 | Numbers that are not phones: run IDs, SHAs, sizes, PIDs, iterations, GeoNames IDs, SDP `o=` fields, font tables | mostly tlania-distro `odd/**`, `docs/**`; tlania-framework | Allowed (pattern false positive) |
| F3 | Literal credentials in fixtures: the docker test stack's AMI secret (bound to 127.0.0.1), SIPp/web battery passwords, upstream defaults in endpointconfig2 `ami.py`/`Cisco.py`, a test secret in `deb_root_safety_test.sh`, a comment in `tlaniaPBX.spec` | tlania-distro `docker/**`, tlaniaPBX `tests/**`, endpointconfig2, framework | Allowed (test-only; gitleaks clean, T20.5a) |
| F4 | Third-party e-mail addresses: library authors (Smarty, TCPDF, PEAR, pjproject, liteuploader, dahdi patch authors), test addresses | framework, tlaniaPBX, endpointconfig2, asterisk, email_admin, system, security, distro | Allowed (already public / fictitious) |
| F5 | Upstream values (already published by IssabelFoundation and others): 2 491 in tlania-framework, mostly the 2017 chart sample data in `framework/setup/db/install/samples/1_schema.sql` | 18 repositories | Allowed |
| F6 | RFC 1918 addresses on the allow list (code defaults, documentation ranges, docker subnets) | without the allow list: tlania-distro `docker/` 10-11, `rename/` 9, `netinstall/` 1, `odd/` 1, `lab/` 1, `docs/installer/` 1 (EL refs); tlaniaPBX 27; security 14-15; packetbl 8 | Allowed (reviewed in the allow list) |

## Commit metadata

| Identity class | Distinct identities | Disposition |
|---|---|---|
| Project identity `<person> <taniapbx@gmail.com>` | 1 (in all 23 repositories: author, committer and tagger of the 162 annotated tags; 2 020 project commits out of 5 276) | D1 / **O1** |
| Upstream authors (IssabelFoundation and contributors, including GitHub web-merge identities, 272 noreply fields) | 41 | Allowed: published upstream |
| Owner's institutional address, owner's personal login | 0 | P2/P3 closed |

Distinct identities per repository (project + upstream): agenda 1+2, asterisk 1+0, config_helpers 1+3,
control-panel 1+2, distro 1+0, email_admin 1+5, endpointconfig2 1+7, extras 1+2, firstboot 1+6,
framework 1+16, geoip 1+4, my_extension 1+4, packetbl 1+4, pbx 1+13, tlaniaPBX 1+16, portknock 1+2,
prosody-auth 1+1, release 1+0, reports 1+11, security 1+9, sounds-es-mx 1+0, storage 1+1, system 1+18.

## Binary and captured content

| Class | Files added over all history | Added by the project | Disposition |
|---|---|---|---|
| png / jpg | 2 295 paths | tlania-distro and tlaniaPBX `docs/images/icons/` (12 each), tlania-release `src/branding/` (13), tlania-framework themes `tania*` (about 650 renamed copies of upstream images) | Allowed: own artwork with no metadata chunks; many upstream images carry metadata chunks (tEXt, iTXt, XMP), with 0 term and 0 `/home` matches in any image blob |
| sql | 143 | framework migrations (7) and test fixtures (4), system `tests/fixtures/issabel5/` (2), schema updates (endpointconfig2 2, security 2) | Allowed: text, scanned by the script with no own lab findings |
| wav | 42 | framework `tests/fixtures/export/**` (4, 512-4096 bytes, synthetic) | Allowed |
| db | 3 (upstream: `virtual.db`, `Thumbs.db`, `upgradefromfpbx.db`) | 0 | Allowed (upstream) |
| gz / tar | 1 (upstream PDO archive in tlaniaPBX) | 0 | Allowed (upstream) |
| pcap / log / sqlite | 0 | 0 | none |

Screenshots: none was added by the project, so there was nothing to review visually.

## File-by-file review of the captured directories (input to T20.5c)

Distinct values per ref. `IP` = RFC 1918 without the allow list (F6, all allowed); `LAB-IP` = lab
address terms; `HOST` = lab host names; `PVE` = token IDs, node paths and VMIDs; `HOME`/`LAB-DIR` =
home path and lab directory; `PHONE` = phone-shaped values after the built-in allow rules (all F1/F2
by the hand review); `MAC` = MACs after the built-in allow rules.

### tlania-distro

| Group | Ref | IP | LAB-IP | HOST | PVE | HOME | LAB-DIR | PHONE | MAC |
|---|---|---|---|---|---|---|---|---|---|
| `docs/baseline/vm-2026-11/` | `main`, `deb13-packaged` | 0 | 2 | 0 | 0 | 1 | 1 | 5 | 1 |
| | `el10-final`, `bridge-tests`, `el10-bridge-final` | 0 | 3 | 0 | 0 | 1 | 1 | 5 | 1 |
| `docs/baseline/static-analysis/` | all 5 refs | 0 | 0 | 0 | 0 | 1 | 1 | 1 | 0 |
| `docs/proxmox-lab.md` | `main`, `deb13-packaged` | 0 | 3 | 4 | 1 | 1 | 1 | 0 | 0 |
| | `el10-final` | 0 | 4 | 4 | 1 | 1 | 1 | 0 | 0 |
| `docs/installer/` (`almalinux-question.md` only on the EL refs) | `main` | 0 | 0 | 0 | 0 | 0 | 1 | 0 | 0 |
| | `deb13-packaged`, EL refs | 1 | 0 | 0 | 0 | 1 | 1 | 3 | 0 |
| `docs/research/` | all 5 refs | 0 | 0 | 0 | 0 | 0 | 0 | 1 | 0 |
| `docs/debian/` (spikes) | `main`, `deb13-packaged` | 0 | 1 | 1 | 0 | 1 | 1 | 0 | 0 |
| `docs/lab/` | `main` | 0 | 0 | 0 | 0 | 0 | 1 | 0 | 0 |
| `lab/` | `main` | 1 | 3 | 3 | 3 | 1 | 1 | 0 | 0 |
| | `deb13-packaged` | 0 | 3 | 2 | 0 | 1 | 1 | 1 | 0 |
| `odd/` | `main` | 1 | 6 | 1 | 1 | 1 | 1 | 38 | 0 |
| | `deb13-packaged` | 1 | 6 | 1 | 1 | 1 | 1 | 37 | 0 |
| | `el10-final` | 1 | 7 | 1 | 1 | 1 | 1 | 9 | 0 |
| | `bridge-tests`, `el10-bridge-final` | 1 | 6 | 0 | 0 | 1 | 1 | 9 | 0 |
| `docker/` | `main` | 10 | 0 | 0 | 0 | 0 | 0 | 1 | 1 |
| `iso/` | `main` | 0 | 0 | 0 | 0 | 0 | 1 | 0 | 0 |
| | other refs | 0 | 0 | 0 | 0 | 1 | 1 | 1-2 | 0 |
| `netinstall/` | all 5 refs | 1 | 0 | 0 | 0 | 0-1 | 1 | 0 | 0 |
| `rename/` | `main`, `deb13-packaged` | 9 | 2 | 0 | 0 | 1 | 1 | 1 | 0 |
| | EL refs | 9 | 3 | 0 | 0 | 1 | 1 | 1 | 0 |
| `tests/` | `main` | 0 | 0 | 2 | 0 | 0 | 1 | 2 | 0 |
| other (`docs/debian13-asterisk23-proposal.md`, `LEGAL.md`, …) | `main` | 0 | 1 | 1 | 0 | 1 | 1 | 1 | 0 |

History-only in these groups: 0 lab values (only the F2 count in `docs/manual/`).
Per ref, all files: `main` LAB-IP 7, LAB-HOST 5, PVE 3, LAB-DIR 1, HOME 1; `deb13-packaged` 7/4/1/1/1;
`el10-final` 8/4/1/1/1; `bridge-tests` and `el10-bridge-final` 7/0/0/1/1.

### tlaniaPBX

| Group | Ref | IP | LAB-IP | HOME | PHONE | MAC |
|---|---|---|---|---|---|---|
| `docs/modernization/` | `main`, `debian13`, `deb13-packaged`, `deb13-ported` | 5 | 4 | 1 | 10 | 1 |
| | `tlania`, `el10-final`, `main-before-debian13`, `main-before-rename`, `pre-rename`, `pre-rename-packaged` | 5 | 5 | 1 | 10 | 1 |
| `tests/real-server/` | Debian refs | 0 | 0 | 0 | 7 | 1 |
| | EL refs | 0 | 1 (`<reference-vm>` in `webrtc/run.sh`, `test.js`) | 0 | 7 | 1 |
| `tests/sipp/` | all 10 refs | 7 | 0 | 0 | 7 | 0 |
| other (`framework/tests/pjsip_trunk_auth_none_test.php` has `<gateway>`; dahdi patches) | all 10 refs | 15 | 1 | 1 | 48 | 0 |

History-only: 0 lab values. The 5 IP, 1 HOME and 19 PHONE values are upstream (`fw_fop`, `superfecta`
oauth example, `install_amp`, a `tts.po`).

### tlania-packetbl and tlania-security

| Repository | Ref | IP | LAB-IP | PHONE |
|---|---|---|---|---|
| tlania-packetbl | all 12 refs | 8 (allow list) | 0 | 0 |
| tlania-security | `main`, `debian13`, `deb13-packaged`, `deb13-ported` | 15 (allow list) | 0 | 11 |
| tlania-security | `tlania`, `el10-final`, `main-before-debian13`, `issabel-bridge`, `el10-bridge-final`, `main-before-rename`, `pre-rename`, `pre-rename-packaged` | 14 | 1 (`<reference-vm>`, `tests/fw_nft_test.php`) | 10-11 |

History-only: 7 IP values from an upstream commit (`modules/sec_fb_banned/index.php`).

### Proposed per-ref disposition (for the user's T20.5c decision; not applied)

| Repository | Ref | Tip | Proposal |
|---|---|---|---|
| tlania-distro | `main` | D1, L1 7, L2 5 + 3 PVE, L3, L4; L5 in the history | placeholders on the tip; L5 per O3 |
| tlania-distro | `deb13-packaged` | D1, L1 7, L2 4 + 1 PVE, L3, L4 | frozen tag: publish with a written reason, or keep private |
| tlania-distro | `el10-final`, `bridge-tests`, `el10-bridge-final` | D1, L1 7-8, L2 0-4, L3, L4 | frozen EL line: keep private, or publish with a reason |
| tlaniaPBX | `main`, `debian13` | D1, L1 4, L3, L4 | placeholders on both tips |
| tlaniaPBX | `deb13-packaged`, `deb13-ported` and the EL refs | D1, L1 4-5, L3, L4 | publish with a reason (private RFC 1918 addresses only) or keep the tags private |
| tlania-security | EL refs (8) | D1, L1 1 (test value) | publish with a reason; the Debian refs are already clean |
| the other 20 repositories | all refs | D1 and F classes only | publish as is, once O1 is answered |

## GitHub side (outside git)

All 23 repositories are private. None has a homepage, wiki, Pages site, webhook, environment or fork.
Each has its issues tab enabled with 0 issues and 0 pull requests (open or closed). The 23
descriptions (46-72 characters) scanned clean.

| Repository | Runs | Artifacts | Releases | Deploy keys | Actions secrets |
|---|---|---|---|---|---|
| tlania-agenda | 14 | 13 | 0 | 1 | 8 |
| tlania-asterisk | 14 | 11 | 0 | 0 | 8 |
| tlania-config_helpers | 16 | 16 | 0 | 1 | 8 |
| tlania-control-panel | 15 | 14 | 0 | 0 | 8 |
| tlania-distro | 15 | 0 | 0 | 0 | 0 |
| tlania-email_admin | 24 | 20 | 0 | 1 | 8 |
| tlania-endpointconfig2 | 15 | 15 | 0 | 0 | 8 |
| tlania-extras | 14 | 13 | 0 | 0 | 8 |
| tlania-firstboot | 16 | 15 | 0 | 0 | 8 |
| tlania-framework | 29 | 22 | 0 | 1 | 8 |
| tlania-geoip | 14 | 14 | 0 | 0 | 8 |
| tlania-my_extension | 14 | 13 | 0 | 0 | 8 |
| tlania-packetbl | 14 | 14 | 0 | 0 | 8 |
| tlania-pbx | 16 | 15 | 0 | 1 | 8 |
| tlaniaPBX | 27 | 26 | 0 | 1 | 8 |
| tlania-portknock | 14 | 14 | 0 | 0 | 8 |
| tlania-prosody-auth | 14 | 13 | 0 | 0 | 8 |
| tlania-release | 11 | 11 | 0 | 0 | 8 |
| tlania-reports | 14 | 13 | 0 | 1 | 8 |
| tlania-security | 16 | 16 | 0 | 0 | 8 |
| tlania-sounds-es-mx | 14 | 13 | 1 (`v1.0.0`, 9 assets) | 0 | 0 |
| tlania-storage | 14 | 13 | 0 | 0 | 8 |
| tlania-system | 24 | 21 | 0 | 1 | 8 |
| **Total** | **378** | **335** | **1** | **8** | **168** |

The secret names are the same 8 everywhere: `TLANIA_{AGENDA,CONFIG_HELPERS,EMAIL_ADMIN,FRAMEWORK,PBX,
REPORTS,SYSTEM,TLANIAPBX}_DEPLOY_KEY`. No signing or token secret is stored at repository level.

### Refresh 2026-11-29 (read-only counters through the API, same fields)

Counters only; no log, artifact or release body was opened. The 23 repositories are still private, with the wiki and Pages
disabled, no homepage, no fork and no webhook. The issues tab still holds 0 issues and 0 pull requests.

| Repository | Runs | Artifacts | Releases | Deploy keys | Actions secrets | Issues and PRs | Webhooks |
|---|---|---|---|---|---|---|---|
| tlania-agenda | 18 | 3 | 0 | 1 | 8 | 0 | 0 |
| tlania-asterisk | 16 | 2 | 0 | 0 | 8 | 0 | 0 |
| tlania-config_helpers | 18 | 3 | 0 | 1 | 8 | 0 | 0 |
| tlania-control-panel | 19 | 3 | 0 | 0 | 8 | 0 | 0 |
| tlania-distro | 158 | 0 | 0 | 0 | 0 | 0 | 0 |
| tlania-email_admin | 40 | 3 | 0 | 1 | 8 | 0 | 0 |
| tlania-endpointconfig2 | 21 | 3 | 0 | 0 | 8 | 0 | 0 |
| tlania-extras | 18 | 3 | 0 | 0 | 8 | 0 | 0 |
| tlania-firstboot | 28 | 3 | 0 | 0 | 8 | 0 | 0 |
| tlania-framework | 47 | 2 | 0 | 1 | 8 | 0 | 0 |
| tlania-geoip | 16 | 3 | 0 | 0 | 8 | 0 | 0 |
| tlania-my_extension | 18 | 3 | 0 | 0 | 8 | 0 | 0 |
| tlania-packetbl | 16 | 3 | 0 | 0 | 8 | 0 | 0 |
| tlania-pbx | 24 | 3 | 0 | 1 | 8 | 0 | 0 |
| tlania-portknock | 16 | 3 | 0 | 0 | 8 | 0 | 0 |
| tlania-prosody-auth | 18 | 3 | 0 | 0 | 8 | 0 | 0 |
| tlania-release | 17 | 2 | 0 | 0 | 8 | 0 | 0 |
| tlania-reports | 18 | 3 | 0 | 1 | 8 | 0 | 0 |
| tlania-security | 24 | 3 | 0 | 0 | 8 | 0 | 0 |
| tlania-sounds-es-mx | 16 | 2 | 1 | 0 | 0 | 0 | 0 |
| tlania-storage | 18 | 3 | 0 | 0 | 8 | 0 | 0 |
| tlania-system | 41 | 3 | 0 | 1 | 8 | 0 | 0 |
| tlaniaPBX | 70 | 3 | 0 | 1 | 8 | 0 | 0 |
| **Total** | **695** | **62** | **1** | **8** | **168** | **0** | **0** |

Differences with the 2026-11-23 table above:

- **Runs 378 → 695.** New runs after the rc1 and rc2 work. Many of them did not start: GitHub rejects the jobs because the account
  has no Actions minutes left (annotation: "recent account payments have failed or your spending limit needs to be increased").
  They still count as runs and must be purged with the rest before T20.6.
- **Artifacts 335 → 62.** Not explained by this pass. It is consistent with an earlier partial purge or with artifact retention, but
  neither was checked. Do not assume the remaining 62 are clean: they were not opened.
- **Releases, deploy keys and secrets are unchanged:** 1 release (`tlania-sounds-es-mx` `v1.0.0`), 8 deploy keys and 168 Actions
  secrets. Their disposition below still applies.


| Item | Disposition |
|---|---|
| Actions runs and artifacts | Delete before T20.6 with `lab/go-public.sh purge-actions`. Most predate the rewrite: their logs and built `.deb` artifacts carry the pre-rewrite history and the old maintainer address (P2). L167 archived 280 runs and 250 artifacts; 98 runs and 85 artifacts came after that archive and must be archived or listed again just before the purge. |
| Deploy keys (8) and `*_DEPLOY_KEY` secrets (168) | Remove at T20.6 (L168 plan); names only were read |
| Release tlania-sounds-es-mx `v1.0.0` | Body clean. The asset names were not opened in this pass: check them before the switch |
| Issues tab enabled, 0 items | Nothing to clean. Disable it or keep it as a public decision |
| One more private repository in the account | Out of scope. It must stay private and is not in the go-public list (O5) |

## Open decisions

1. **O1** Is `<person>` (the owner's personal name) the public identity? It is used in the commit,
   committer and tagger metadata of all 23 repositories, in `debian/changelog`, `debian/copyright`,
   `NOTICE`, `README.md`, `LEGAL.md`, `*.spec` and in 19 commit messages. Placeholders cannot remove it;
   only another rewrite can.
2. **O2** Placeholders on the active tips (tlania-distro `main`; tlaniaPBX `main`/`debian13`) for
   L1-L4, using the mapping kept outside every repository. For each frozen ref: publish with a reason
   or keep private (table above).
3. **O3** The `<lab-host>` address in the body of tlania-distro commit 5ab2920 (reachable from `main`,
   `deb13-packaged`, `el10-final`): accept it (an RFC 1918 address of the lab host) or rewrite
   again.
4. **O4** Write the allow-list rows for F1-F6 into `$AUDIT_DIR/audit-allow.txt` (outside every
   repository), so the Verify box of T20.5b ("0 unreviewed matches per repository") holds on a re-run.
   This pass did not change the file.
5. **O5** Keep the out-of-scope private repository private, and check the asset names of the
   tlania-sounds-es-mx release, before T20.6.
