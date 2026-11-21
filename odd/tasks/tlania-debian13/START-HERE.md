# START HERE — resume the Tlania (Debian 13) work in a new session

## 1. What to read, in this order
1. `tlania-distro/odd/tasks/tlania-debian13.md` — the index: specs S1-S17, acceptance A1-A9, inherited work, decisions D22-D48, progress board, "Needs the user", risk register, Log. Read until `## Log`, then the last log entries and the "Resume point".
2. The phase file of the first phase whose Status is not `done` on the board: `tlania-distro/odd/tasks/tlania-debian13/phase-NN-*.md`.
3. `/home/desarrollo/github/Tlania/CLAUDE.md` (workspace rules), `tlania-distro/docs/proxmox-lab.md` and `/home/desarrollo/github/proxmox/CLAUDE.md` (lab rules, before any lab call).
4. Facts: `tlania-distro/docs/debian/research-2026-11-21.md`, `docs/debian/el-assumptions-inventory.md`, `docs/debian/spikes/*.md`.
Resume rule: the first unchecked `- [ ]` box of the first unfinished task is where to continue. Reconcile with reality first (git state of the repos, what exists in the lab) before trusting a checkbox. `tlania-distro/odd/tasks/tlania-distro.md` and its `tlania-distro/` folder are history (AlmaLinux 10 line).

## 2. Paths
| What | Path |
|---|---|
| Workspace (22 repos) | `/home/desarrollo/github/Tlania/` |
| Plan index / phase files | `tlania-distro/odd/tasks/tlania-debian13.md` / `tlania-distro/odd/tasks/tlania-debian13/` |
| Board regeneration | `python3 -I tlania-distro/tools/plan-board.py` (run from `tlania-distro/odd/tasks/`) |
| Plan backup copy (refresh after each phase) | `/home/desarrollo/tlania-lab/plan-backup/` |
| Lab workspace (docs, recipes, hard rules) | `/home/desarrollo/github/proxmox/` |
| Lab state of this work (guest addresses, keys; never in a repo) | `/home/desarrollo/tlania-lab/d13/lab-guests.env`, `/home/desarrollo/tlania-lab/keys/lab/` |
| Shared briefs for subagents | `/home/desarrollo/tlania-lab/d13/` |
| Docker stacks (need `sudo docker`) | `tlania-distro/docker/` (`deb-build/`, `base-deb13/`; the EL images are the frozen line) |
| Old Issabel workspace (frozen archive) | `/home/desarrollo/github/PBX/` |

## 3. Branches and tags
- Work branch: `debian13` in the 19 component repos, tlania-asterisk and tlania-release; tlania-distro on `main`.
- `main` of the code repos holds the renamed code (fast-forwarded 2026-11-21, D48) and receives `debian13` at each checkpoint (`deb13-ported`, `deb13-packaged`, rc).
- Archive labels, not work lines: `el10-final`, `el10-bridge-final`, `main-before-rename`, `pre-rename`, `pre-rename-packaged`.

## 4. Access
- GitHub: account `tlaniapbx`, token in env `GITHUB_API_KEY` (not `GH_TOKEN`); push through the one-shot credential helper (command in `Tlania/CLAUDE.md`); `fetch` needs the same helper (private repos).
- Lab: `source ~/tlania-lab/pve.env` → `pve_auth_header` (API token) and `pve_ssh "<cmd>"`. Test VMIDs 200–249 only; never VMs 100–199 or CTs 9000–9001; only one agent at a time creates or destroys lab guests, with VMIDs assigned by the parent.
- Never: the production PBX and the gateway (addresses in the lab rules); the former reference VM is retired and nothing points at it; a PSTN call only with the user's number and OK.
- Secrets never in argv, a repo or a log.

## 5. How to run it (ODD + subagents, D39)
- The parent orchestrates, owns git pushes, the board and the lab assignment. Parallel subagents for independent units: spike workers, writers per repo group, build/install workers, planners; each prompt carries the spec reference, "read the index until `## Log`", `## Allowed edit surfaces`, the invariants, the test-first policy and runner, `## Verification` commands and the Key Learnings closing block.
- Shared files have one owner (CI skeleton, packaging guide, platform layer); one seam check after each parallel batch.
- After each task: tick the boxes with an evidence line, regenerate the board, append a Log line; after each work-unit commit run `gentle-ai review assess` (escalations and verifiers listed in the index).
- Commits: Conventional Commits, author Evert, no AI attribution lines. English for code and developer docs, Spanish for READMEs and the manual.

## 6. Where the run must stop
| Point | Why |
|---|---|
| T20.5 | which git refs become public (history holds lab addresses) — the user decides per ref |
| T20.6 (U7) | making the repositories public needs the user's explicit go |
| T19.4 | any PSTN test needs the user's number and OK (default: none) |
| Disclosure to IssabelFoundation of the pbxapi bypass | outward-facing, awaiting the user's OK |
Everything else continues without asking (decide, log and apply).
