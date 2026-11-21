# START HERE (HISTORY — plan v2, AlmaLinux 10 line). The current guide is `odd/tasks/tlania-debian13/START-HERE.md`.
**Plan v3 (2026-11-21): the base is Debian 13 "trixie" + Asterisk 24 LTS (D22). The active plan is `odd/tasks/tlania-debian13.md` (index) with its phases in `odd/tasks/tlania-debian13/`: read it until `## Log`, then its "Resume point". `odd/tasks/tlania-distro.md` is history. Phases 2, 7, 8, 9, 10 are superseded (EL10/RPM line, tag `el10-final`); sections below that mention the reference VM as a test target, RPM tools or the kickstart describe that old line — the VM <retired reference VM> is now untouchable and tests run in the Proxmox lab and local QEMU. Inputs: `docs/debian/research-2026-11-21.md`, `docs/debian/el-assumptions-inventory.md`.**
Plan approved 2026-11-20; run started 2026-11-20 (L8). Progress: see the board in the index and its last Log entries.

## 1. What to read, in this order
1. `/home/desarrollo/github/Tlania/tlania-distro/odd/tasks/tlania-distro.md` — index: Specs S1-S13, Decisions D1-D18, progress board, user-pending list U1-U7, Log (read until `## Log`, then the last log entries)
2. The phase file of the first phase whose Status is not `done` in the board: `/home/desarrollo/github/Tlania/tlania-distro/odd/tasks/tlania-distro/phase-NN-*.md`
3. `/home/desarrollo/github/Tlania/CLAUDE.md` (workspace rules; the old `PBX/CLAUDE.md` describes the archive) and memory `issabel-review-gotchas` (VM and lab gotchas)
Resume rule: the first unchecked `- [ ]` box of the first unfinished task is where to continue. Reconcile with reality first (git state of the repos, VM state) before trusting a checkbox.

## 2. Paths
| What | Path |
|---|---|
| Workspace (Tlania repos, branch `main`) | `/home/desarrollo/github/Tlania/` |
| Old Issabel workspace (frozen archive, forks `tlaniapbx/<repo>`) | `/home/desarrollo/github/PBX/` |
| Plan index / phase files | `Tlania/tlania-distro/odd/tasks/tlania-distro.md` / `Tlania/tlania-distro/odd/tasks/tlania-distro/` |
| Plan backup copy (refresh after each phase) | `/home/desarrollo/tlania-lab/plan-backup/` |
| Research docs / baseline | `Tlania/tlania-distro/docs/research/`, `Tlania/tlania-distro/docs/baseline/` |
| VM install procedure (source of Phase 2) | `PBX/issabelPBX/docs/modernization/install-el10/` |
| VM test harness | `Tlania/tlaniaPBX/tests/real-server/vm.sh` (`VM=<retired reference VM> PSTN=0`; stage order `setup 00 01 02 03 04 05 06 11 10 09`) |
| Docker test stack (needs `DOCKER="sudo docker"`) | `Tlania/tlania-distro/docker/` |
| PHP 8 lint | `PBX/tools/phpcs/` (vendor installed) or `Tlania/tlania-distro/tools/phpcs/` after `composer install` |
| Lab folder (backups, old RPMs, secrets file; outside every repo) | `/home/desarrollo/tlania-lab/` |
| Proxmox test lab (install-test VMs/CTs; docs + hard rules) | `/home/desarrollo/github/proxmox/` (integration doc: `tlania-distro/docs/proxmox-lab.md`) |
| New workspace (created in T1.5) | `/home/desarrollo/github/Tlania/` |
| Baseline output until T1.5 exists | `PBX/docs/baseline/vm-2026-11/` (moves to `Tlania/tlania-distro/docs/baseline/`) |
| Older feature docs for reference | `PBX/odd/tasks/real-server-validation.md`, `tlania-rebrand.md`, `issabelpbx-modernization.md` |

## 3. Access
- VM: `usuario@<retired reference VM>` (retired), sudo with the same password. Password file: `/home/desarrollo/tlania-lab/.sshpass` (mode 0600). Use `export SSHPASS=$(cat /home/desarrollo/tlania-lab/.sshpass)`; never in argv, never in a repo, never in a log.
- On the VM: `/root/issabel-install/` (sources, built RPMs, credentials of the install procedure, test scripts).
- GitHub: account `tlaniapbx`, token in env `GITHUB_API_KEY` (not `GH_TOKEN`, which is another account); push through the one-shot credential helper (memory `github-push-credential-helper`).
- Lab limits (never break): production PBX 172.16.20.1 and gateway GXW4104 172.16.20.160 config untouched; phone 172.16.20.180 ext 7904 never deleted; SELinux enforcing; firewall on; no `sshd stop`; a PSTN call only with the user's number and OK.
- Proxmox lab 192.168.100.200: source `~/tlania-lab/pve.env` → API via `pve_auth_header` (token `claude@pve!claude-code`; secret `~/tlania-lab/pve-api-token`, 0600) and SSH via `pve_ssh "<cmd>"`. Test VMIDs 200–249 only; never touch VMs 100–109 or CTs 9000–9001. Recipes: `/home/desarrollo/github/proxmox/docs/automation-recipes.md`.

## 4. Tools on the dev machine (checked 2026-11-20)
Present: `sshpass`, `gh`, `gentle-ai`, `qemu-system-x86_64`, OVMF (`/usr/share/edk2-ovmf/x64/OVMF_CODE.4m.fd`, `.secboot.4m.fd`), docker (sudo), PHP 8.3, 1.1 TB free in /home.
Missing locally: `gitleaks`, `git-filter-repo`, `rpmlint`, `createrepo_c`, `mkksiso`, `xorriso`. Run the RPM/ISO tools inside an `almalinux:10` container (`sudo docker run --privileged`), as CI does; get `gitleaks` and `git-filter-repo` as user-level binaries in `~/.local/bin` (no system package install without asking).

## 5. How to run it (ODD + subagents)
- The parent session orchestrates, owns git and the progress board, and writes inline unless a trigger holds. Planned delegations (each phase file names them):
  - Explorer (read-only): T5.1 inventory.
  - Parallel writers: T6.3 (W1-W8, disjoint repos, launched together in one message, each with `## Allowed edit surfaces`).
  - Per-action workers for long runs: batteries T0.7, T2.8, T7.10, T10.4; builds of the Asterisk RPM and the ISO.
  - Independent verifiers: T5.6, T7.11, T10.9.
  - Phases 2, 3, 4 and 5 are independent of each other after Phase 1: when the parent context is large, hand a whole phase to one bounded writer per phase (context backstop), each on its own repos; Phase 3 and 4 touch the same repos as Phase 2, so give them disjoint files or run them one after another.
- Every delegated prompt carries: the spec reference (`Spec: odd/tasks/tlania-distro/phase-NN-….md, T<n>, S#`), "read the index until `## Log`", allowed edit surfaces, the test-first policy and runner, `## Verification` commands, and the Key Learnings closing block. English for artifacts, Spanish for READMEs/manual.
- After each task: tick the boxes with an evidence line, update the Done column of the board, append a Log line. After each work-unit commit: `gentle-ai review assess --cwd <repo> --agent claude-code --base-ref <last reviewed boundary> --committed-only --json` (escalations listed in the index).
- Commits: conventional commits, no AI attribution lines (user rule). Branch first; push to the `tlaniapbx` repos is already the working convention; PRs are not used.
- At the end of each phase: check the exit gate, tag the checkpoint, refresh the backup copy, write a memory note.

## 6. Where the run must stop (cannot be automated away)
| Point | Why | Can be answered in advance |
|---|---|---|
| U4 before T0.6 ends and before T10.2 | hypervisor snapshot of the VM is made by the user | yes: "snapshot hecho" or "sigue sin snapshot, bastan los respaldos" |
| U5 at T8.2 | the user must receive the primary signing key | yes: tell where to leave it (e.g. `~/tlania-lab/keys/`, user moves it offline later) |
| U3 before T9.4 | Remi PHP 8.5 vs AppStream PHP 8.4 for the ISO | yes |
| (resolved) U6 base distro | decided 2026-11-21 (L23, D22): Debian 13 + Asterisk 24 LTS; plan v3 = phases 13-19 | — |
| U6 at T9.4 | ISO hosting if > 2 GiB | yes |
| T10.6 | PSTN call number and OK | yes, or "sin llamada PSTN" |
| T10.7 | second machine/VM for the fresh install | yes: QEMU on the dev machine is the default if none is given |
| U7 at T11.6 | making the repos public | must be explicit at that moment |
| T10.8 | 24 h soak | wall-clock wait |
Everything else continues without asking (memory `issabel-modernization-autonomy`: decide, log and apply). A blocked proof becomes one "Needs your decision" result, not a stop of unrelated work: keep going with the tasks that do not depend on it.

## 7. Kickoff prompt for the new session (paste as is, edit the answers)
```
Retoma la distro Tlania. Lee /home/desarrollo/github/PBX/odd/tasks/tlania-distro/START-HERE.md y sigue el plan aprobado desde la primera casilla sin marcar. Usa ODD y gentle-ai, subagentes donde el plan lo indica (en paralelo cuando sean independientes), actualiza las casillas, el tablero y la bitácora al terminar cada tarea, y no pares hasta terminar la fase 11; solo detente en los puntos de la sección 6 que no haya contestado aquí:
- Snapshot de la VM: <hecho / sigue sin snapshot>
- Clave de firma principal: déjala en <ruta>
- PHP de la ISO: <Remi 8.5 / AppStream 8.4>
- Hosting de la ISO si pasa de 2 GiB: <SourceForge / otro / decide tú>
- Llamada PSTN: <número y OK / sin llamada>
- Instalación limpia: <QEMU local / otra VM: datos>
```
