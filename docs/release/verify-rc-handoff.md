# T19.8 verifier handoff: Tlania 0.1.0-alpha.3-rc2

This file is the brief for the T19.8 independent verifier of the release candidate
(`odd/tasks/tlania-debian13/phase-19-validation.md`, T19.8). The orchestrator fills the
evidence root while the rc rows run. When every row has finished, it launches the verifier
with the prompt in section 1 and nothing else. The verifier never touches the lab, a guest,
a remote or a published ref. It reads local copies and runs the probes below.

Names follow D-L182: tags `tlania-0.1.0-alpha.3-rcN` and `v0.1.0-alpha.3`, ISO
`tlania-0.1.0-alpha.3-amd64.iso`. No address, host name or personal name appears here.
`<home>` is the lab data directory (`$TLANIA_LAB`), which lives outside every repository.

## 0. The release candidate under verification: rc2

rc1 (`tlania-0.1.0-alpha.3-rc1`, tlania-distro 714e233, L191) is superseded. Its rows found
three product defects whose fixes change packages, so by T19.8 box 4 the candidate is rc2 and
every affected row runs again on it. rc1 evidence (`<home>/d13/runs/rc1/`) is history, never
rc2 evidence.

| Item | rc2 |
|---|---|
| Tag | `tlania-0.1.0-alpha.3-rc2` (annotated) in the 22 repositories of `lab/rc-commits.tsv` and in tlania-distro |
| tlania-distro commit | `a43b0f7` ("release: rc commits for tlania-0.1.0-alpha.3-rc2"), which holds `lab/rc-commits.tsv` for rc2 |
| Changes since rc1 | rc1 plus tlania-framework 5.0.0.55 (FX-127), tlaniaPBX 2.12.0.48 (FX-131: 2.12.0.47 and its follow-up 2.12.0.48), tlania-pbx 5.0.0.26 (FX-132), tlania-email_admin 5.0.0.38 (FX-133: 5.0.0.37 and its follow-up 5.0.0.38). The other 18 rows of `lab/rc-commits.tsv` are the rc1 commits. |
| Evidence root (ROOT) | `<home>/d13/runs/rc2/` (0700, outside every repository) |
| Base range | `el10-final..tlania-0.1.0-alpha.3-rc2` (section 2) |
| From-zero runner | the local QEMU builder (`lab/run-from-zero-qemu.sh`), not lab VM 220: VM 220 has a 60G disk and stage 1 needs 80 GB free (D-L191 e, L191). The guest program is the same `lab/from-zero.sh`, from the same clone of the tag. |

What changed after rc1 and the rows it touches (T19.8 box 4; T19.1b always runs again because
its input changed):

| Fix | Package | What it touches | Rows that run again |
|---|---|---|---|
| FX-127 | tlania-framework 5.0.0.55 | `tlania-dbprocess`, `tlania-menumerge`, `tlania-menuremove` (run at every package install, upgrade and removal, and by the import) never create databases | every install row (T19.2, T19.3, T19.6), the upgrade (T19.3), the migration import (T19.5), T19.1b |
| FX-131 | tlaniaPBX 2.12.0.47-2.12.0.48 | null device/user lists on a fresh install: restart page, accountcodepreserve on every reload, daynight, queues, User Management, Digium phones, dashboard, PIN sets | T19.2d (module pages), T19.2 pages and func A/B |
| FX-132 | tlania-pbx 5.0.0.26 | `SOAP_Voicemail` PHP 8 fatal (every voicemail SOAP call HTTP 500) | T19.2d (`soap`) |
| FX-133 | tlania-email_admin 5.0.0.37-5.0.0.38 | a Roundcube update after the install no longer breaks dpkg (`roundcube-core` postinst exit 1) | T19.3 upgrade; every install row (the webmail configuration runs at install) |

## 1. Launch prompt (copy as is, after filling the three `<...>` values)

```text
You are the independent verifier of T19.8 (Tlania 0.1.0-alpha.3-rc2). Read-only: you never
start, stop, revert or contact a lab VM, a QEMU guest, the Proxmox API, GitHub or any remote,
you never edit a repository and you never change a checkout (no git checkout, switch or
worktree). You may create scratch files only under a `mktemp -d` directory that you report at
the end.

Read, in this order and in full:
  1. tlania-distro/odd/tasks/tlania-debian13.md up to `## Log` (the specs S#, decisions,
     board), then Log entries L163-L<last> (D-L163, D-L181, D-L182, D-L190, D-L191 and the rc
     run lines).
  2. tlania-distro/odd/tasks/tlania-debian13/phase-19-validation.md (every task, every
     "Verificar" line, "Números esperados").
  3. tlania-distro/docs/release/verify-rc-handoff.md (this file): the rc2 facts (section 0),
     the base range, the probe forms, the evidence root layout, the accepted deviations
     (section 5a), the exact commands (section 5b), the scoring rule.

Base range: el10-final..tlania-0.1.0-alpha.3-rc2 in every repository of lab/rc-commits.tsv
plus tlania-distro (local clones under <workspace>; see section 2 for the repository without
el10-final).
Evidence root (read-only): <evidence-root>    e.g. <home>/d13/runs/rc2
Expected export digest of T18.5: <sha256>      (also in <evidence-root>/t19.5/expected-export-digest.txt)

Do this:
  a. Run the commands of section 5b, in order, and keep their output. The checker
     (`tools/release/rc-evidence.sh`, taken from the rc2 tag, always with
     `--tag tlania-0.1.0-alpha.3-rc2`: its default is still the rc1 tag) is a summary only:
     confirm every row with the probe forms of section 3 against the raw files. Never trust a
     PASS line you did not re-derive.
  b. For each S# of the index (S1-S17 and A1-A9 where phase 19 is the evidence) and each
     Verify line of phase 19, give one verdict: PASS, FAIL (with the reproduced evidence:
     command, file, line) or UNPROVEN (the evidence is missing; name the file).
  c. Judge each deviation of section 5a by its accept/reject rule. An accepted deviation is
     reported as PASS with the deviation named; a rejected one is FAIL or UNPROVEN.
  d. Classify each finding: BLOCKER (rc cannot become v0.1.0-alpha.3), MAJOR, MINOR. Only
     findings caused by the rc content or its evidence block. Pre-existing ones and limits
     already written in docs/release/known-limits-0.1.0-alpha.3.md are follow-ups.
  e. Return every probe you ran that is not already listed in section 7 as a regression-test
     candidate: the exact command, its expected output, and the repository that should own it.
  f. Report the scratch paths you created. Do not delete anything.

Return: the verdict table (S# / Verify line -> PASS|FAIL|UNPROVEN, evidence), the deviations
with accepted/rejected, the findings by class, the new probes, the scratch paths, then a
`## Key Learnings` block (1-5 numbered factual sentences).
```

## 2. Base range

- Range: `el10-final..tlania-0.1.0-alpha.3-rc2`. This is the wording of T19.8 box 2 with the
  D-L182 rc name of the current candidate. The first gentle-ai review boundary on `debian13`
  was `el10-final` too (index, "gentle-ai and verification").
- Repositories: the 22 rows of `lab/rc-commits.tsv` (21 code repositories and tlania-release)
  plus tlania-distro, whose own tag is placed after `lab/rc-commits.tsv` is committed (T19.1;
  for rc2 the tag is on a43b0f7).
- `tlania-sounds-es-mx` has no `el10-final` tag (its `main` was created at T19.1, D-L136).
  Its range is the whole history up to the rc tag: `git log tlania-0.1.0-alpha.3-rc2`.
- The history rewrite (L169, L176) also rewrote `el10-final`. SHAs quoted in Log entries before
  L176 refer to the old history and do not resolve in the current clones. The tags do.
- Read-only probe of the range in every clone (no network), run from tlania-distro:

  ```sh
  T=tlania-0.1.0-alpha.3-rc2
  for r in $(git show "$T:lab/rc-commits.tsv" | awk -F'\t' 'NR>1 && $1 !~ /^#/ {print $1}') tlania-distro; do
      b=$(git -C ../$r rev-parse -q --verify 'refs/tags/el10-final^{commit}' || echo ROOT)
      t=$(git -C ../$r rev-parse -q --verify "refs/tags/$T^{commit}")
      printf '%s\t%s\t%s\t%s\n' "$r" "${b:0:12}" "${t:0:12}" \
          "$([ "$b" = ROOT ] && git -C ../$r rev-list --count "$t" || git -C ../$r rev-list --count "$b..$t")"
  done
  ```

  Expected: 23 rows. Every rc commit equals its row of `lab/rc-commits.tsv` at the rc2 tag
  (tlania-distro excepted, whose tag commit is a43b0f7). ROOT appears only for
  tlania-sounds-es-mx.
- rc1 → rc2 delta, for the four changed repositories only (every other row must print 0):

  ```sh
  for r in $(git show tlania-0.1.0-alpha.3-rc2:lab/rc-commits.tsv | awk -F'\t' 'NR>1 && $1 !~ /^#/ {print $1}'); do
      printf '%s\t%s\n' "$r" "$(git -C ../$r rev-list --count tlania-0.1.0-alpha.3-rc1..tlania-0.1.0-alpha.3-rc2)"
  done
  ```

  Expected: non-zero only for tlania-framework, tlaniaPBX, tlania-pbx and tlania-email_admin.

## 3. Probe forms, one per phase-19 Verify line

Each row gives what is run, where it runs, the file that holds the summary line, and the
expected output. The checker (section 5) reads the same files. "ROOT" is the evidence root.
VMIDs are assigned by the orchestrator per row (D39, 200-249); on rc1 the two T19.2 VMs were
202 (BIOS) and 209 (UEFI; VM 200 keeps the only TDM410 mapping, D-L190 a). The checker does
not require particular VMIDs, only two VMs for T19.2 and 200-249 where it reads a VMID.

| Verify line | Probe (what, where) | Summary file(s) | Expected |
|---|---|---|---|
| **T19.1** "un comando (`git ls-remote --tags` sobre los 22 remotos + `gh run list --branch main --limit 1`) imprime 22 filas con la misma etiqueta, el commit de `lab/rc-commits.tsv` y una conclusión en verde" | The orchestrator runs the probe below on the dev machine (network) and saves its output. The verifier reads only the saved file and the copy of `lab/rc-commits.tsv` taken at the rc tag. | `ROOT/t19.1/verify.tsv`, `ROOT/t19.1/rc-commits.tsv` | 22 data rows. Each row has tag = `tlania-0.1.0-alpha.3-rc2`, the commit equal to its `rc-commits.tsv` row, and conclusion `success`. While GitHub Actions is blocked (section 5a, D1) the conclusion column cannot be `success` everywhere. |
| **T19.1b** "la ejecución repetida una vez más desde `clean` da el mismo resultado (dos veces en verde): mismo `sources.tsv`, misma lista de paquetes, `compare-rc.sh` sale con 0 las dos veces" | Two from-zero runs from the snapshot `clean` of the local QEMU builder (D-L191 e): `lab/run-from-zero-qemu.sh --tag tlania-0.1.0-alpha.3-rc2 --out ROOT/t19.1b/run-N --fetch-iso [--token-stdin]`. Then, on the dev machine: `lab/compare-rc.sh ROOT/t19.1b/run-N/build <rc staging pool> docs/release/from-zero-rc2.md > ROOT/t19.1b/run-N/compare-rc.tsv; echo $? > ROOT/t19.1b/run-N/compare-rc.rc`. The `<rc staging pool>` is the CI-built pool of the T16.3 workflow, unavailable while Actions is blocked (D1). | `run-N/run.status`, `run-N/sources.tsv`, `run-N/compare-rc.tsv`, `run-N/compare-rc.rc` (also `timings.tsv`, `dns-names.txt`, `iso/lab-only-SHA256SUMS`, `iso/lab-only-packages.tsv`) | `run.status` = `complete` twice (never `partial`). `cmp run-1/sources.tsv run-2/sources.tsv` is equal. Columns 1-3 of both `compare-rc.tsv` are equal. Every `result` is `same` or `explained`. `compare-rc.rc` = 0 twice. Without the CI pool, the package-list part is re-derived from `iso/lab-only-packages.tsv` of both runs (section 5b, step 4). |
| **T19.2a** "`vm.sh setup 00 01 02 03 04 05 06 11 10 09` contra la base de docker o un invitado de QEMU imprime cada línea de resumen con FAIL=0" | Already evidenced at L123 on alpha.2. For the rc it is re-read from the T19.2 passes, which run the same battery. | `ROOT/t19.2/<vm>/pass-N/stages.txt` (battery line) and `battery.log` | `battery (setup 00 01 02 03 04 05 06 11 10 09): PASS (... == stages ...: setup=0 00=0 ... 09=0)`. Per-stage lines in `battery.log`: 02 5/0, 03 3/0, 04 2/0, 05 `PASS=28 FAIL=0 SKIP=0`, 06 13/0, 11 `== T6 RESULT: PASS=187 FAIL=0 SKIP=1` (plan 186/0/0: tlaniaPBX `d5fdc486` adds the web-server error-log check, +1 PASS; `d5970f88` (FX-47) checks `control_panel: live data shows trunk2` only where trunk `trunk2` exists, which no stage creates, so it is a SKIP, −1 PASS +1 SKIP; `c0d20141` (FX-84) splits the restore check into started + complete, +1 PASS; 186 + 1 − 1 + 1 = 187, no FAIL; reasons in `docs/baseline/deb13/battery-lab-rc2.md`), 10 0 denials and 0 failed units, 09 no GUITEST left. |
| **T19.2** "ambas VM muestran cada línea de resumen esperada con FAIL=0 dos veces seguidas desde el snapshot `installed`" | Two VMs, one attended and UEFI, one unattended and BIOS, both installed from the rc2 from-zero ISO. Install with `lab/pve-iso-install.sh VMID --run-dir R --iso VOLID --answers VOLID --firmware F --snapshot installed`, then twice `lab/pve-battery.sh VMID --run-dir R --suites "pages funca funcb battery" --tests-ref tlania-0.1.0-alpha.3-rc2` (rollback to `installed`, loopback tunnel, `qemu-iso-stages.sh`; it writes `R/pass-1/`, `R/pass-2/`). R is then copied to `ROOT/t19.2/vmVMID/`. The battery's `setup` installs from the Tlania repository, so the rc suite must be reachable from the guest (a pass whose `battery.log` starts with apt `no tiene un fichero de Publicación` / `has no Release file` shows `setup=100` and `127` for every stage). | `ROOT/t19.2/vm<A>/pass-{1,2}/stages.txt`, `ROOT/t19.2/vm<B>/pass-{1,2}/stages.txt`, each pass's `pages.log`, `funca.log`, `funcb.log`, `battery.log` | Every pass has `pages: PASS (RESUMEN: PASS=84 FAIL=0)`, `func-a: PASS (RESUMEN: PASS=363 FAIL=0 SKIP=0)` (363, not the plan's 361: see "Expected numbers" below), `func-b: PASS (RESUMEN: PASS=459 FAIL=0)`, the battery line as in T19.2a, and a first line `tests-ref tlania-0.1.0-alpha.3-rc2 tlania-distro a43b0f7... tlaniaPBX b8e185da... tlania-security 9170da37...`. |
| **T19.2d** box "Verificaciones diferidas heredadas de la Fase 3" (News offline T3.3, module pages 160/160 T3.2, sipsettings T3.6, GeoIP map offline T3.8, SOAP T3.11) | On at least one of the two T19.2 VMs: `lab/pve-deferred-checks.sh VMID --run-dir R --tests-ref tlania-0.1.0-alpha.3-rc2` (rollback to `installed`, guest program as root: module pages, News applet and GeoIP map with the guest's new outgoing connections dropped by the temporary nftables table `inet guitest_offline`, sipsettings and pjsipsettings read-only (FX-134), SOAP calls to a non-existent operation; never PSTN, never a configuration write). It writes `R/deferred-N/summary` and `guest.log`; `R/deferred-N/summary` is copied to `ROOT/t19.2/vmVMID/deferred.txt`. | `ROOT/t19.2/<vm>/deferred.txt`, `R/deferred-N/guest.log` | First line `vmid N snapshot installed checks modules news sipsettings geoip soap`; `modules: PASS (RESUMEN: PASS=166 FAIL=0)` (166, not 160: see "Expected numbers"; `MODULES=166` in `ROOT/expected.env`), `news: PASS (network blocked ...; applet HTTP 200 status ... in s s)` (limit 10 s), `sipsettings: PASS (...settings unchanged)`, `geoip: PASS (network blocked; ...)`, `soap: PASS (RESUMEN: PASS=n FAIL=0)` (rc1 counted 15 calls, 3 of them voicemail, FX-132), last line `DEFERRED: PASS (5/5)`. |
| **T19.3** "existen los tres archivos de resultados y cada uno nombra su VMID y su snapshot" | Offline install (`pve-iso-install.sh VMID ... --snapshot installed`, link down from creation). Egress capture during the battery (`lab/pve-egress.sh ... --tests-ref tlania-0.1.0-alpha.3-rc2`, T3.13 method, with a control query). `apt upgrade` on an installed VM from a local lab repository (section 5a, D3): `lab/make-upgrade-repo.sh --out DIR --pool <rc2 pool> --suffix +rc2.upg`, then `lab/pve-apt-upgrade.sh VMID --run-dir R --local-repo DIR/repo --keyring DIR/keyring.pgp --package PKG --version VERSION+rc2.upg1 --tests-ref tlania-0.1.0-alpha.3-rc2`. | `ROOT/t19.3/offline.txt` (copy of that run's `summary.txt`, not of the run's own `offline.txt`, which names no VMID or snapshot), `ROOT/t19.3/egress.txt`, `ROOT/t19.3/upgrade.txt` (also `docs/baseline/deb13/egress-lab-rc2.md`) | Three files, each with a line `vmid N` (200-249) and a line `snapshot NAME`. `snapshot skipped (...)`, which `pve-iso-install.sh` writes when a red result left the guest running, names no snapshot. Content per box: offline `RESUMEN: PASS=n FAIL=0`; egress names only Debian mirrors and the Tlania repository, plus the control query; upgrade has `version`, `conffile`, `trigger`, `services`, `data` (sha256 before/after of the MariaDB dump of the Tlania databases, `/var/www/db/*.db` and `*_custom.conf`; volatile caches per D2), `second-upgrade` and `source-removed` PASS, the quick subset `pages` and `battery (setup 00 01 02 03)` PASS, last line `UPGRADE: PASS`. |
| **T19.4** "la línea de resultado y las salidas de sus comandos están en `docs/debian/spikes.md` (seguimiento de S-DAHDI) y el mapeo sigue asignado a exactamente una VM" | Not gating (D33; section 5a, D4). The S-DAHDI follow-up lives in `docs/debian/spikes/S-DAHDI.md`; there is no `spikes.md` index (L136). Mapping count: read-only `GET /cluster/mapping/pci` by the orchestrator, saved. | `ROOT/t19.4/result.txt` (`result: ...`, `mapping-vms: N`), `docs/debian/spikes/S-DAHDI.md` | `result:` is one of the two release-note wordings, and `mapping-vms: 1`. While the passthrough is blocked (RMRR), the expected result is "sin DAHDI en 0.1.0 alpha", listed in the known limits (K1). |
| **T19.5** "el sha256 del tarball de exportación es el producido en T18.5" | QEMU or lab: `lab/qemu-migrate.sh --run-dir ROOT/t19.5 --iso ISO --rehearsal <T18.5 result dir> --export-digest <sha256>`, ISO = the rc2 from-zero ISO | `ROOT/t19.5/t195-summary.txt`, `ROOT/t19.5/expected-export-digest.txt` (also `mig/summary.txt`, `mig/assert.txt`) | `PASS export-identity: sha256(SHA256SUMS)=<digest>, every file verified`, where the digest equals the T18.5 digest (rc1: `f67c6380ab2a...`). Then `PASS R1`..`PASS R18`, `PASS pages: 84/0`, the battery `00 02 03 05 06 11 10` PASS, and a last line `result GREEN`. |
| **T19.6** "la tabla distingue las filas de hardware real (laboratorio) de las filas emuladas (QEMU local, T17.5) y ninguna fila se copia de otra" | Lab rows: `pve-iso-install.sh VMID --cpu host|Nehalem|qemu64 --stages "pages battery" --tests-ref tlania-0.1.0-alpha.3-rc2` plus the real v2 row (`--cpu host`, L183). QEMU rows: `qemu-iso-install.sh --cpu qemu64|Nehalem|host`. | `ROOT/t19.6/<row>/summary.txt`, `checks.txt`, `stages.txt`; the table in `docs/installer/results.md` | A lab `summary.txt` starts with `vmid N firmware F cpu C`; a QEMU one starts with `local qemu firmware F cpu C`. All rows show `result GREEN`. `checks.txt` has `CPU row v1` (qemu64) or `CPU row v2` (Nehalem); a `--cpu host` row (also the real v2 machine) has no `CPU row` line, only `INFO: ld.so levels: ...` (pve-iso-install.sh: qemu64/kvm64 v1, Nehalem* v2, other host). Its sha256 is distinct per row. Each table row of `results.md` points at one run directory. There are 0 `invalid opcode` lines other than the check line `PASS: no 'invalid opcode' trap`. |
| **T19.7** "`soak.tsv` tiene ≥ 280 muestras y la regla de aprobación se evalúa como verdadera con un script, no a ojo" | `lab/soak.sh --run-dir ROOT/t19.7 --ssh-port N` (24 h, defaults; generator on the guest, section 5a, D5). Also in the same run directory: `lab/resilience.sh` and `lab/backup-restore.sh SRC ROOT/t19.7`. | `ROOT/t19.7/soak-<UTC>-<pid>/rule.txt` (written before the generator), `soak.tsv`, `facts.txt` and `result.txt` (both written only when the 24 h end); `ROOT/t19.7/resilience-<UTC>-<pid>/summary.txt`; `ROOT/t19.7/backup-restore-<UTC>-<pid>/summary.txt` (from the backup-restore DST run directory). The newest directory of each kind is judged. | At least 281 lines in `soak.tsv` (header + 280). `min_samples=280` or more. `result.txt` ends `SOAK: PASS (n samples over s s)`. Re-run: `bash -c '. lab/lib/soak.sh; soak_eval rule.txt soak.tsv facts.txt'` exits 0. Box evidence: the last `RESILIENCE:` line is `RESILIENCE: PASS`; the last unprefixed `BACKUP-RESTORE:` line is `BACKUP-RESTORE: PASS (phase restore)` or `(phase all)` (the copied backup-phase lines start with `backup phase: `). |

T19.1 probe (orchestrator, dev machine, network; output saved, never run by the verifier):

```sh
{ printf 'repo\ttag\tcommit\tconclusion\n'
  awk -F'\t' 'NR>1 && $1 !~ /^#/ {print $1"\t"$2}' lab/rc-commits.tsv |
  while IFS=$'\t' read -r repo tag; do
      c=$(timeout 60 git ls-remote --tags "https://github.com/tlaniapbx/$repo.git" "refs/tags/$tag^{}" | cut -f1)
      [ -n "$c" ] || c=$(timeout 60 git ls-remote --tags "https://github.com/tlaniapbx/$repo.git" "refs/tags/$tag" | cut -f1)
      k=$(timeout 60 gh run list -R "tlaniapbx/$repo" --branch main --limit 1 --json conclusion -q '.[0].conclusion')
      printf '%s\t%s\t%s\t%s\n' "$repo" "$tag" "$c" "$k"
  done; } > ROOT/t19.1/verify.tsv
cp lab/rc-commits.tsv ROOT/t19.1/rc-commits.tsv
```

`^{}` peels the annotated tag to its commit, which is the value `lab/rc-commits.tsv` records.

### Expected numbers

The T19.2 box (S7 as modified) names pages 84, func A 361, func B 459, "o los motivos
registrados para cada diferencia"; the T19.2d box names module pages 160/160 (T3.2). Recorded
differences:

| Count | Plan | rc | Reason |
|---|---|---|---|
| func-a | 361 | 363 | The suite `docker/tests/gui_functional_a.sh` gained two checks after 361 was recorded (L51, T15.5 docker stack, 2026-11-22). (1) `312a7bf` (FX-25/26/27, 2026-11-22): `check "betachannel: repository files found" test -n "$REPOS"` (line 536), so the unchanged-repository check can no longer pass on an empty file list; Debian's `/etc/apt/sources.list` joined that list. ISO round 2 counted 362 (L84). (2) `0df2dff` (FX-84, 2026-11-23): the GUI restore runs detached, so the single `restore complete` check became `restore started (page polls restore_status)` plus `restore complete (restore_status state ok)` from `restore_wait` (lines 580-581). Every run since ISO round 3 (L111) counts 363/0/0. No check was removed or skipped. |
| modules (T19.2d) | 160 | 166 | 160 was counted on the retired reference VM (EL10, T3.2). The deferred `modules` check counts every `menu.db` page plus every `config.php?display=` page of the enabled tlaniaPBX modules of a fresh Tlania: rc1 counted 166 pages (164 PASS + 2 FAIL, the two FAILs being FX-131), D-L191 d (L191). On rc2, with FX-131 fixed, the expected line is `PASS=166 FAIL=0`. A count other than 166 is a FAIL until its own reason is written here. |

So `ROOT/expected.env` holds exactly (comment lines are ignored by the checker):

```text
TESTS_REF=tlania-0.1.0-alpha.3-rc2
FUNCA=363
# MODULES=166: the T19.2d module page count on rc1 is 164 PASS + 2 FAIL = 166; 160 was the old reference-VM number (D-L191 d, L191)
MODULES=166
```

PAGES and FUNCB keep their defaults 84 and 459. `tools/release/rc-evidence.sh` defaults to
FUNCA 363 and MODULES 160, so `MODULES=166` must be in the file. `docs/baseline/deb13/battery-lab-rc2.md`
(the T19.2 box 5 results file; the plan names it `battery-lab-rc1.md`) repeats these reasons
when it is written; until then this table is the written reason.

## 4. Evidence root layout

The orchestrator copies (or symbolically links) every finished run directory to its place under `ROOT`, normally
`<home>/d13/runs/rc2/` (0700, outside every repository). A copy is taken after the row ends,
and a row that is run again replaces its directory. Run directories hold secrets (root.pw,
admin.pw, mariadb.pw, the run SSH key, backup tars). The verifier reads summaries and logs and
must never print a secret file.

```text
ROOT/
  expected.env                 PAGES= FUNCA= FUNCB= MODULES= (only with a reason in section 3,
                               "Expected numbers"); TESTS_REF=<rc tag> (section 5). rc2: section 3
  t19.1/verify.tsv             probe output (section 3)
  t19.1/rc-commits.tsv         lab/rc-commits.tsv at the rc tag
  t19.1/tlania-distro-tag.txt  the tlania-distro tag and its commit (a43b0f7 for rc2)
  t19.1/ci-detail.tsv          optional: per repository, the CI run behind the conclusion column
  t19.1b/run-1/  run-2/        run-from-zero-qemu.sh --out: run-timings.tsv, run-from-zero.log,
                               and the guest results unpacked: from-zero.log, timings.tsv,
                               run.status, sources.tsv, build-env.txt, cpu-levels.txt,
                               dns-names.txt, build/, iso/ (lab-only-SHA256SUMS,
                               lab-only-packages.tsv, lab-only-SOURCES.md; with --fetch-iso the
                               ISO itself next to run.tar), plus compare-rc.tsv and compare-rc.rc
                               when the CI pool exists
  t19.1b/iso-installed.txt     the sha256 of the ISO the lab rows installed, read after the
                               upload (lab_iso_upload); it must be a line of a run's
                               iso/lab-only-SHA256SUMS (not read by the checker)
  t19.2/vm<A>/pass-1/ pass-2/  qemu-iso-stages.sh run directories: stages.txt, pages.log,
  t19.2/vm<B>/pass-1/ pass-2/  funca.log, funcb.log, battery.log, pages/ funca/ funcb/ (report.txt);
                               more passes (pass-3/ ...) may follow: the checker reads the last two
  t19.2/vm<A>/deferred.txt     pve-deferred-checks.sh R/deferred-N/summary (>= 1 VM)
  t19.2/vm<A>/install/ ...     optional: the pve-iso-install.sh run directory (summary.txt,
                               checks.txt, timings.txt, dpkg-query.txt, units-enabled.txt)
  t19.3/offline.txt            summary.txt of the offline install
  t19.3/egress.txt             vmid, snapshot, control query, names queried
  t19.3/upgrade.txt            pve-apt-upgrade.sh R/upgrade-VMID-SNAPSHOT.txt
  t19.4/result.txt             result: <wording>; mapping-vms: N
  t19.5/                       qemu-migrate.sh --run-dir: t195-summary.txt, guest/, mig/, post/
  t19.5/expected-export-digest.txt   the T18.5 export digest
  t19.6/<row>/                 one install run directory per CPU row (lab: vmid first line;
                               QEMU: "local qemu" first line): summary.txt, checks.txt, stages.txt
  t19.7/                       soak-<UTC>-<pid>/ (rule.txt, soak.tsv, facts.txt, result.txt,
                               soak.log), resilience-<UTC>-<pid>/summary.txt,
                               backup-restore-<UTC>-<pid>/summary.txt; each copied (or linked)
                               from the run directory that holds it: the soak guest's, the
                               resilience guest's, the backup-restore DST
```

A directory whose name ends in `-interrupted`, `-red-...-diag` or `.attemptN-...` is kept for
the record and is not evidence; the checker's "newest" rule for T19.7 sorts by name, so such a
directory must not sort after the run being judged.

Summary lines by script:

| Script | File | Line(s) the probes read |
|---|---|---|
| `lab/qemu-iso-install.sh` | `RUN/summary.txt` | `local qemu firmware F cpu C`, `checks: RESUMEN: PASS=n FAIL=0`, `inventory (...): RESUMEN ...`, the `stages.txt` lines, `result GREEN|RED` (F8: `failure class: harness/firmware`) |
| `lab/pve-iso-install.sh` | `RUN/summary.txt` (+ `RUN/stages.txt`) | `vmid N firmware F cpu C`, `RESUMEN: PASS=n FAIL=0`, `result GREEN|RED` (written before the stages), `stages S rc=N`, `snapshot NAME (powered off)` or `snapshot skipped (...)` |
| `lab/qemu-iso-stages.sh` | `RUN/stages.txt` | `tests-ref REF tlania-distro SHA tlaniaPBX SHA tlania-security SHA|none` (first line of each run: the revision of the suites, `--tests-ref`), `pages: PASS|FAIL ... (RESUMEN: ...) [s]`, `func-a: ...`, `func-b: ...`, `battery (STAGES): PASS|FAIL ... (== stages ...: setup=0 ...) [s]` |
| `lab/qemu-migrate.sh` | `RUN/t195-summary.txt` | `PASS|FAIL export-identity: ...`, `PASS|FAIL R1..R18`, `PASS pages: 84/0`, `PASS battery 00 02 03 05 06 11 10: ...`, last line `result GREEN|RED` |
| `lab/pve-deferred-checks.sh` | `RUN/deferred-N/summary` | `vmid N snapshot S checks ...`, `tests-ref REF tlania-distro SHA` (REF `worktree` without `--tests-ref`), one `NAME: PASS|FAIL (detail)` per check, `DEFERRED: PASS (n/n)|FAIL (...)` |
| `lab/pve-apt-upgrade.sh` | `RUN/upgrade-VMID-SNAPSHOT.txt` | `vmid N`, `snapshot NAME`, `source staging|local suite S package P V`, the `tests-ref` line, one `NAME: PASS|FAIL (detail)` per check, the `stages.txt` lines, `UPGRADE: PASS|FAIL (...)` |
| `lab/backup-restore.sh` | `DST/backup-restore-<UTC>-<pid>/summary.txt` | one line per step, `BACKUP-RESTORE: PASS|FAIL (steps)` |
| `lab/soak.sh` | `RUN/soak-<UTC>/result.txt` | `rule <item>: PASS|FAIL`, `SOAK: PASS (n samples over s s)` |
| `lab/resilience.sh` | `RUN/resilience-<UTC>/summary.txt` | one line per event and step, `RESILIENCE: PASS|FAIL (...)` |
| `lab/run-from-zero.sh`, `lab/run-from-zero-qemu.sh` | `OUT/run.status`, `OUT/run-timings.tsv`, `OUT/timings.tsv` | `complete` / `partial ...` / `failed N NAME`; `step<TAB>seconds` |
| `lab/compare-rc.sh` | stdout saved as `compare-rc.tsv`, exit code as `compare-rc.rc` | `package arch version_from_zero version_rc result`; result `same|explained|differs|version|only-*` |

## 5. Checker

`tools/release/rc-evidence.sh ROOT [--tag TAG]` prints one line per phase-19 Verify line, in
plan order (`T19.1 T19.1b T19.2a T19.2 T19.2d T19.3 T19.4 T19.5 T19.6 T19.7`; T19.2d is the
T19.2 box of the deferred Phase 3 checks). Each line is
`T19.x: PASS|FAIL|MISSING (detail)`, and the last line is `RC-EVIDENCE: PASS|FAIL (rows)`.

- `--tag` defaults to `tlania-0.1.0-alpha.3-rc1`. For rc2 always pass
  `--tag tlania-0.1.0-alpha.3-rc2`; without it the T19.1 row fails every row on the tag column.
- The T19.2 row needs the checker of `3c44ec3` (after the rc2 tag). The checker at the tag
  only reads `pass-1/` and `pass-2/`, so it reports vm202 (green passes 3,4; its red second
  attempt is kept as `red-pass-2-queue-7920/`) as MISSING. Every other row is judged with the
  checker at the tag (section 5b, step 2b).
- It reads only files under ROOT and `lab/lib/soak.sh`. It uses no network and no guest.
- MISSING means an input file is absent. FAIL means the file is present but wrong.
- Exit 0 when every gating row is PASS, 1 otherwise, 2 on bad usage.
- T19.4 is printed but never gates (D33).
- T19.7 re-runs `soak_eval` on the saved rule, TSV and facts instead of trusting `result.txt`.
  It also refuses a rule with `min_samples` below 280, and needs `RESILIENCE: PASS` and
  `BACKUP-RESTORE: PASS` in the newest `resilience-*` and `backup-restore-*` summaries.
- T19.2 ("dos veces seguidas") reads, per VM, the two highest-numbered `pass-N/` directories
  (N an integer): they must be consecutive (N-1, N) and both green with every expected summary
  line and FAIL=0 (and, with `TESTS_REF`, from the rc tag). A red pass in between is allowed;
  a red attempt kept under another name (`red-pass-2-<why>/`, with its `NOTE.txt`) is ignored.
  The line names the passes it used, e.g. `vm202 passes 3,4`. Fewer than two `pass-N` on a VM
  is MISSING.
- Run directories under ROOT may be copies or symbolic links; both are read alike.
- With `TESTS_REF=<rc tag>` in `ROOT/expected.env`, every pass `stages.txt` (T19.2a, T19.2),
  every `deferred.txt` (T19.2d), `egress.txt` and `upgrade.txt` (T19.3) needs a `tests-ref` line
  naming that tag, and each commit it names for tlaniaPBX, tlania-distro or tlania-security must
  equal that repository's row in `t19.1/rc-commits.tsv` (when the row exists; tlania-distro has
  no row, so its commit is checked by the verifier against a43b0f7, section 5b). The lab scripts
  record the line; pass `--tests-ref <rc tag>` (or `TLANIA_TESTS_REF=<rc tag>`) to
  `lab/pve-battery.sh`, `lab/pve-iso-install.sh --stages`, `lab/pve-egress.sh`,
  `lab/pve-deferred-checks.sh` and `lab/pve-apt-upgrade.sh`. Without it the suites come from
  tlania-distro `HEAD` and tlaniaPBX `debian13`, and the line says so.
- Test: `bash tests/release/rc_evidence_test.sh` (fixture run directories, no network).

The checker is a summary for the orchestrator. The verifier still re-derives each row from
the raw files (prompt step a).

### 5a. Known deviations: accept or reject

Each deviation was decided before the rc2 rows ran and is written in the plan or the known
limits. The verifier applies the rule; it does not re-decide the deviation.

| # | Deviation | Decided by | Accept when | Reject when |
|---|---|---|---|---|
| D1 | **GitHub Actions is blocked by the account billing problem** (L189, L191). Blocked parts: T19.1 box "Paquetes de la rc publicados en un snapshot de staging de aptly de `tlania-13-testing` por el flujo de trabajo de T16.3 ... ambas sumas de verificación registradas" (the T16.3 `release.yml` workflow never ran: no staging snapshot, no CI-built pool, no staging checksum); the conclusion column of the T19.1 Verify line (`gh run list --branch main --limit 1`: on rc1 15 of 22 rows `failure`, `rc1/t19.1/verify.tsv`); T19.1b box "Comprobación de reproducibilidad `lab/compare-rc.sh` ... igual a los de la rc construida por CI" and the `compare-rc.sh sale con 0 las dos veces` clause of the T19.1b Verify line (no CI-built rc pool to compare against). | not a decision: an external block | never as PASS. Report T19.1 and T19.1b as UNPROVEN (blocked on Actions), naming the missing input. The tag and commit columns of `verify.tsv` and the two from-zero runs are still judged and reported separately. | a row whose CI conclusion is present and `failure` for a reason other than the billing block (`ROOT/t19.1/ci-detail.tsv` names the run): that is FAIL. |
| D2 | **T19.3 data check skips two volatile caches** (D-L191 c): `samples.db` (written by the framework sampler every 5 minutes) and the MariaDB table `asterisk.module_xml` (stamped with `time()`), as `tests/migration/source_unchanged.sh` does. | orchestrator, D-L191 c (L191) | the `data:` line of `upgrade.txt` names exactly `volatile, not compared: mariadb:asterisk.module_xml samples.db` and nothing else (rc1 form: `data: PASS (mariadb dump (N tables), N sqlite databases, N *_custom.conf unchanged; volatile, not compared: mariadb:asterisk.module_xml samples.db)`). | any other file, table or database is skipped, or the line does not name the skipped items. |
| D3 | **T19.3 upgrade source**: the box says "desde la suite testing de staging"; with no staging suite (D1), the rebuilt package comes from a local lab repository built by `lab/make-upgrade-repo.sh` from the rc2 pool and signed by a throwaway lab key (`--local-repo`). | follows from D1; tool documented in section 8 (L190) | `upgrade.txt` has `source local suite tlania-13-testing package PKG V` with V higher than the rc2 version of PKG, and every check line PASS. | `source staging` is claimed without a staging snapshot, or V is not higher than the rc2 version. |
| D4 | **T19.4 does not gate** (D33): the TDM410 cannot be passed through (RMRR failure of the host BIOS); result "sin DAHDI en 0.1.0 alpha". | D33; L184 | `T19.4` is reported with its real status and the wording is "sin DAHDI en 0.1.0 alpha" in `result.txt` and K1. | the release notes or the manual claim a tested DAHDI card. |
| D5 | **T19.7 soak generator on the guest** (D-L191 a, K30): T19.7 asks for the SIPp generator "en su propia VM/CT"; after a host reboot killed the first rc1 soak, the user chose to run SIPp on the target guest itself ("Reiniciar ya, generador en el invitado (Recommended)"). | user, D-L191 a (L191) | `rule.txt` was written before the generator started, `soak_eval` re-run passes, K30 is in `known-limits-0.1.0-alpha.3.md`, and the soak ran on a system installed from the rc2 ISO (or a written row-selection reason in the Log says why an rc1 soak stands for rc2, T19.8 box 4). The box "Generador en su propia VM/CT" is then reported as accepted deviation, not PASS. | the soak ran on an rc1 install with no written row-selection reason (then T19.7 is UNPROVEN for rc2), or the known limit is missing. |
| D6 | **T19.1b ran on the local QEMU builder**, not on lab VM 220 (D-L191 e): 60G disk, stage 1 needs 80 GB free. | orchestrator, D-L191 e (L191) | both `run.status` are `complete`, `run-from-zero.log` shows the `clone`, `rollback` (snapshot `clean`), `guest` steps of `run-from-zero-qemu.sh`, and the clone is at a43b0f7. The T19.1b box "La ISO va del constructor al almacenamiento de ISO del laboratorio" is judged on `t19.1b/iso-installed.txt`. | a run is `partial`, used `--from-stage`, or its clone is not at the rc2 tag. |

### 5b. Exact commands the verifier runs

All from the local clone of tlania-distro (`<workspace>/tlania-distro`), read-only; `S` is the
verifier's `mktemp -d` scratch directory, `ROOT` the evidence root. No command contacts a
remote or a guest.

```sh
T=tlania-0.1.0-alpha.3-rc2; S=$(mktemp -d); ROOT=<home>/d13/runs/rc2
# 1. the rc2 tag and the tools at that tag, without changing the checkout
git rev-parse "$T^{commit}"                                   # a43b0f7b8d11...
git archive "$T" | tar -x -C "$S" && mkdir -p "$S/out"
bash "$S/tests/release/rc_evidence_test.sh" > "$S/out/rc_evidence_test.txt"; echo "rc=$?"
# 2. the checker, always with the rc2 tag
bash "$S/tools/release/rc-evidence.sh" "$ROOT" --tag "$T" | tee "$S/out/rc-evidence.txt"; echo "rc=${PIPESTATUS[0]}"
cat "$ROOT/expected.env"                                      # section 3, "Expected numbers"
# 2b. the T19.2 row only, with the checker of 3c44ec3 (post-tag; the tag's checker reads only pass-1/pass-2)
C=$(mktemp -d); git archive 3c44ec3 | tar -x -C "$C"
bash "$C/tools/release/rc-evidence.sh" "$ROOT" --tag "$T" | grep '^T19\.2: '  # T19.2: PASS (vm202 passes 3,4; vm209 passes 1,2)
# 3. base range and rc1 -> rc2 delta: the two loops of section 2
# 4. T19.1b re-derived (two runs; the package list without the CI pool, D1)
cat "$ROOT"/t19.1b/run-{1,2}/run.status
cmp "$ROOT/t19.1b/run-1/sources.tsv" "$ROOT/t19.1b/run-2/sources.tsv" && echo same-sources
diff <(git show "$T:lab/rc-commits.tsv" | awk -F'\t' 'NR>1 && $1 !~ /^#/ {print $1"\t"$3}' | sort) \
     <(cut -f1,2 "$ROOT/t19.1b/run-1/sources.tsv" | sort) && echo sources=rc-commits
diff <(grep -v '^#' "$ROOT/t19.1b/run-1/iso/lab-only-packages.tsv") \
     <(grep -v '^#' "$ROOT/t19.1b/run-2/iso/lab-only-packages.tsv") && echo same-packages
h=$(awk '$1=="sha256"{print $2}' "$ROOT/t19.1b/iso-installed.txt"); test -n "$h" && echo "installed $h"
grep -lF "$h" "$ROOT"/t19.1b/run-*/iso/lab-only-SHA256SUMS     # exactly one file: run-1 (the uploaded ISO)
# 5. every suite from the rc2 tag (also the tlania-distro commit, which rc-commits.tsv lacks)
grep -h '^tests-ref ' "$ROOT"/t19.2/*/pass-*/stages.txt "$ROOT"/t19.2/*/deferred.txt \
    "$ROOT"/t19.3/egress.txt "$ROOT"/t19.3/upgrade.txt | sort | uniq -c
# 6. T19.2d and T19.3 lines the deviations name (D2, D3)
grep -h '^modules: \|^soap: \|^DEFERRED: ' "$ROOT"/t19.2/*/deferred.txt
grep -h '^source \|^data: \|^UPGRADE: ' "$ROOT/t19.3/upgrade.txt"
# 7. T19.7 rule re-evaluated (newest soak directory; D5)
s=$(find -L "$ROOT/t19.7" -mindepth 1 -maxdepth 1 -type d -name 'soak-*' | sort | tail -n1)
bash -c '. "$1/lab/lib/soak.sh"; soak_eval "$2/rule.txt" "$2/soak.tsv" "$2/facts.txt"' _ "$S" "$s"; echo "rc=$?"
# 8. T19.6: no copied row, 0 invalid opcode
sha256sum "$ROOT"/t19.6/*/checks.txt | sort | uniq -w64 -d
grep -rn 'invalid opcode' "$ROOT/t19.6" | grep -vF "PASS: no 'invalid opcode' trap" || echo no-invalid-opcode
```

`tlania-distro` in every `tests-ref` line must be `a43b0f7b8d1110c20b3a80fbdf4054ab1e62a0dc`;
tlaniaPBX `b8e185da048c...`, tlania-security `9170da37cfeb...` (their rows in
`lab/rc-commits.tsv` at the rc2 tag).

## 6. Scoring rule

- One verdict per S# and per Verify line: PASS, FAIL (reproduced, with command and output) or
  UNPROVEN (evidence missing). An accepted deviation of section 5a is reported with its number.
- Blocking: only BLOCKER findings caused by the rc content or its evidence. A Verify line that
  is FAIL or UNPROVEN on a gating row blocks the exit gate. T19.4 does not gate (D33). The rows
  blocked on Actions (D1) keep the exit gate open until Actions runs or the user decides
  otherwise; the verifier reports them, it does not waive them.
- One correction batch fixes every reported BLOCKER. Then one recheck covers only those
  blockers, never a new full sweep. A second correction runs only when the recheck shows the
  same blocker still failing. A new finding never earns one. Blockers still open after that
  go to the user as one "Needs your decision" result.
- Any change after rc2 means rc3. The affected rows run again (chosen by what the change
  touches), and T19.1b always runs again because its input changed (T19.8 box 4). An rc tag
  and its staging snapshot are deleted, never reused for different content (phase 19,
  "Reversión").
- Returned probes become regression tests in the repository that owns the behavior (T19.8
  box 3), RED first.

## 7. Earlier verifier probes that are already tests

The verifier does not need to re-propose these. It may run them read-only as part of a probe.
Commit SHAs before L176 refer to the pre-rewrite history.

| Source (Log) | Probes | Now pinned by |
|---|---|---|
| L25, L27 Phase 14 verifier (F1-F10) | platform-file symlink swap as root, CR line endings, unsafe file in `pkg()`/`has()`, betachannel apt `StringToBool` spellings, folded `Enabled:`, multi-suite stanza | regression tests in tlania-config_helpers (root tests in `.github/ci/asroot`), tlania-system, tlania-endpointconfig2, tlania-framework (L27) |
| L34, L43, L45 T15.2 verifier and blocker recheck (F1, F2, F7) | asterisk-planted symlinks under templates_c and /var/www/db, secrets in argv (ps sampling) | tlania-framework `tests/deb_root_safety_test.sh`, `tests/deb_trigger_lifecycle_test.sh` (root probes 41/0, L43) |
| L36, L41 T18.6 verifier (F1-F6) | hostile export members, untrusted dumps, restore safety | tlania-framework `tests/tlania_import_test.sh`, `tests/tlania_export_test.sh`, `tests/migration_statements_test.sh`; tlania-system `tests/restore_safety_test.php`, `tests/backupengine_fixes_test.php`, `tests/email_restore_test.php` (L41) |
| L139 T18.6 verifier (FX-102, FX-103) | `LOAD DATA LOCAL INFILE` from an untrusted dump; empty `acl.db` imported with rc 0 | tlania-system 5.0.0.37 test (RED rows=1 → GREEN rows=0, ERROR 4166); tlania-framework 5.0.0.45/5.0.0.46 import test |
| L62, L71 Phase 16 verifier (FX-37, FX-38, FX-42) | tampered InRelease, Packages hash mismatch without re-signing, foreign keyring, tag resolution through `git/ref/tags/`, failing `ls-remote` fails closed, empty tree on a later release | `repo/tests/client_test.sh`, `repo/tests/publish_test.sh`, `repo/tests/workflow_test.sh` |
| L100, L104 FX-74/FX-85 verifier | planted symlinks to `/etc/shadow` in every dpkg path of tlania-asterisk | tlania-asterisk `tests/deb_lifecycle_test.sh`, `tests/postinst_statoverride_test.sh` (L104) |
| L120 T19.1b `--lab-key` verifier | release key material accepted as LAB ONLY key (fingerprint, uid, keygrip) | `iso/tests/lab_key_test.sh` (52/0), `tests/release/lab_key_guard_test.sh` |
| L151 QEMU harness verifier (B1, B2) | unknown `TLANIA_GUEST_CHECKS` passing with zero checks; serial F8 match ignoring a written disk | `tests/install/qemu_harness_test.sh`, `tests/install/guest_checks_mode_test.sh` |
| L155 switch-main verifier | stale rollback tag, new-main repo never tagged, compare-and-swap push | `tests/release/switch_main_test.sh` (53/0) |
| L169-L173 go-public verifier (B1, B2) | unarchived purge, failed read-back GET | `tests/release/go_public_test.sh` |
| L180 T20.5 verifier (probes 1-4) | lab address on an active tip, every-object scan incl. commit/tag messages, freeze digest, license table | `tests/release/active_tip_gate_test.sh`, `tests/release/audit_objects_test.sh`, `tests/release/freeze_check_test.sh`, `tools/legal/licenses_table_test.sh` |
| L190 privileged-helper sweep (FX-123..FX-129), L191 rc1 rows (FX-131, FX-132, FX-133) | root jobs creating empty root-owned SQLite files; backup tar directory-swap race; null device/user lists on a fresh install; SOAP_Voicemail fatal; Roundcube update breaking dpkg | tlania-framework `tests/deb_module_sync_test.sh`, `tests/sampler_cron_test.sh`, `tests/dbprocess_asteriskuser_test.sh`, `tests/menu_tools_no_create_test.sh`; tlania-system `tests/backup_privesc_root_test.sh` (root, race); tlania-email_admin `tests/e2_email_db_nocreate_test.php`, `tests/e1_webmail_config_test.sh`, `tests/lab/roundcube_onerun_upgrade_lab.sh`; tlaniaPBX `tests/null_device_list_test.php`; tlania-pbx `tests/soap_voicemail_test.php` |

## 8. Open points before launch

- T19.2 "dos veces seguidas desde el snapshot `installed`" on the lab: `lab/pve-battery.sh`
  does one pass (rollback to `installed`, tunnel on `127.0.0.1:28000+VMID`,
  `qemu-iso-stages.sh --run-dir R/pass-N`); run it twice per VM (section 3).
- The T18.5 export digest is not quoted in the plan. The orchestrator writes it to
  `ROOT/t19.5/expected-export-digest.txt` from the T18.5 result directory before the run (the
  rc1 value, `f67c6380ab2a...`, is the same T18.5 digest).
- T19.3 `egress.txt` comes from `lab/pve-egress.sh` and `upgrade.txt` from `lab/pve-apt-upgrade.sh`;
  both write `vmid N` and `snapshot NAME`. The upgrade needs one rebuilt package at a higher
  version than the rc (D3): `lab/make-upgrade-repo.sh --out DIR --pool <rc2 pool> --suffix +rc2.upg`
  (default package `tlania-agenda`: small, arch-all, its files under `/var/www/html` activate
  the framework trigger the `trigger` check counts; the default suffix is `+rc1.upg`) rebuilds
  it as `VERSION+rc2.upg1` into `DIR/repo`, signed by a throwaway lab key (`DIR/keyring.pgp`;
  the private half is deleted), and prints the arguments to pass on:
  `--local-repo DIR/repo --keyring DIR/keyring.pgp --package PKG --version VERSION+rc2.upg1`.
  Test: `bash lab/tests/make_upgrade_repo_test.sh` (offline; apt reads the repository when present).
- T19.7 on rc2 (D5): the restarted rc1 soak (soak-rc1b) runs on an rc1 install. tlania-framework
  5.0.0.55 (FX-127) is installed on every system, so rc2 changes what the soak runs on. Before
  launch the orchestrator either runs a 24 h soak on an rc2 install or writes, in the Log, the
  row-selection reason why the rc1 soak stands for rc2 (T19.8 box 4). Without one of the two,
  T19.7 is UNPROVEN for rc2.
- `t19.1b/iso-installed.txt` (section 4): `pve-iso-install.sh` logs no volume ID (L190), so the
  link between the from-zero ISO and the installed one is the sha256 the upload verified; the
  orchestrator writes it when the ISO is uploaded.
- Results files the plan names for rc1: `docs/baseline/deb13/battery-lab-rc1.md` (T19.2 box 5)
  and `docs/baseline/deb13/egress-lab-rc1.md` (T19.3 box 3) do not exist yet; for rc2 they are
  written as `battery-lab-rc2.md` and `egress-lab-rc2.md`, and `docs/release/from-zero-rc2.md`
  (the `compare-rc.sh` explanations) once the CI pool exists (D1).
