# T19.8 verifier handoff: Tlania 0.1.0-alpha.3-rc1

This file is the brief for the T19.8 independent verifier of the release candidate
(`odd/tasks/tlania-debian13/phase-19-validation.md`, T19.8). The orchestrator fills the
evidence root while the rc rows run. When every row has finished, it launches the verifier
with the prompt in section 1 and nothing else. The verifier never touches the lab, a guest,
a remote or a published ref. It reads local copies and runs the probes below.

Names follow D-L182: tags `tlania-0.1.0-alpha.3-rcN` and `v0.1.0-alpha.3`, ISO
`tlania-0.1.0-alpha.3-amd64.iso`. No address, host name or personal name appears here.
`<home>` is the lab data directory (`$TLANIA_LAB`), which lives outside every repository.

## 1. Launch prompt (copy as is, after filling the three `<...>` values)

```text
You are the independent verifier of T19.8 (Tlania 0.1.0-alpha.3-rc1). Read-only: you never
start, stop, revert or contact a lab VM, a QEMU guest, the Proxmox API, GitHub or any remote,
and you never edit a repository. You may create scratch files only under a `mktemp -d`
directory that you report at the end.

Read, in this order and in full:
  1. tlania-distro/odd/tasks/tlania-debian13.md up to `## Log` (the specs S#, decisions,
     board), then Log entries L163-L<last> (D-L163, D-L181, D-L182 and the rc run lines).
  2. tlania-distro/odd/tasks/tlania-debian13/phase-19-validation.md (every task, every
     "Verificar" line, "Números esperados").
  3. tlania-distro/docs/release/verify-rc-handoff.md (this file): the base range, the probe
     forms, the evidence root layout, the scoring rule.

Base range: el10-final..tlania-0.1.0-alpha.3-rc1 in every repository of lab/rc-commits.tsv
plus tlania-distro (local clones under <workspace>; see section 2 for the repository without
el10-final).
Evidence root (read-only): <evidence-root>    e.g. <home>/d13/runs/rc1
Expected export digest of T18.5: <sha256>      (also in <evidence-root>/t19.5/expected-export-digest.txt)

Do this:
  a. Run `tools/release/rc-evidence.sh <evidence-root>` from tlania-distro at the rc tag and
     keep its output. It is a summary only: confirm every row with the probe forms of
     section 3 against the raw files. Never trust a PASS line you did not re-derive.
  b. For each S# of the index (S1-S17 and A1-A9 where phase 19 is the evidence) and each
     Verify line of phase 19, give one verdict: PASS, FAIL (with the reproduced evidence:
     command, file, line) or UNPROVEN (the evidence is missing; name the file).
  c. Classify each finding: BLOCKER (rc cannot become v0.1.0-alpha.3), MAJOR, MINOR. Only
     findings caused by the rc content or its evidence block. Pre-existing ones and limits
     already written in docs/release/known-limits-0.1.0-alpha.3.md are follow-ups.
  d. Return every probe you ran that is not already listed in section 6 as a regression-test
     candidate: the exact command, its expected output, and the repository that should own it.
  e. Report the scratch paths you created. Do not delete anything.

Return: the verdict table (S# / Verify line -> PASS|FAIL|UNPROVEN, evidence), the findings by
class, the new probes, the scratch paths, then a `## Key Learnings` block (1-5 numbered
factual sentences).
```

## 2. Base range

- Range: `el10-final..tlania-0.1.0-alpha.3-rc1`. This is the wording of T19.8 box 2 with the
  D-L182 rc name. The first gentle-ai review boundary on `debian13` was `el10-final` too (index,
  "gentle-ai and verification").
- Repositories: the 22 rows of `lab/rc-commits.tsv` (21 code repositories and tlania-release)
  plus tlania-distro, whose own tag is placed after `lab/rc-commits.tsv` is committed (T19.1).
- `tlania-sounds-es-mx` has no `el10-final` tag (its `main` was created at T19.1, D-L136).
  Its range is the whole history up to the rc tag: `git log tlania-0.1.0-alpha.3-rc1`.
- The history rewrite (L169, L176) also rewrote `el10-final`. SHAs quoted in Log entries before
  L176 refer to the old history and do not resolve in the current clones. The tags do.
- Read-only probe of the range in every clone (no network):

  ```sh
  for r in $(awk -F'\t' 'NR>1 && $1 !~ /^#/ {print $1}' lab/rc-commits.tsv) tlania-distro; do
      b=$(git -C ../$r rev-parse -q --verify 'refs/tags/el10-final^{commit}' || echo ROOT)
      t=$(git -C ../$r rev-parse -q --verify 'refs/tags/tlania-0.1.0-alpha.3-rc1^{commit}')
      printf '%s\t%s\t%s\t%s\n' "$r" "${b:0:12}" "${t:0:12}" \
          "$([ "$b" = ROOT ] && git -C ../$r rev-list --count "$t" || git -C ../$r rev-list --count "$b..$t")"
  done
  ```

  Expected: 23 rows. Every rc commit equals `lab/rc-commits.tsv` (tlania-distro excepted).
  ROOT appears only for tlania-sounds-es-mx.

## 3. Probe forms, one per phase-19 Verify line

Each row gives what is run, where it runs, the file that holds the summary line, and the
expected output. The checker (section 5) reads the same files. "ROOT" is the evidence root.

| Verify line | Probe (what, where) | Summary file(s) | Expected |
|---|---|---|---|
| **T19.1** "un comando (`git ls-remote --tags` sobre los 22 remotos + `gh run list --branch main --limit 1`) imprime 22 filas con la misma etiqueta, el commit de `lab/rc-commits.tsv` y una conclusión en verde" | The orchestrator runs the probe below on the dev machine (network) and saves its output. The verifier reads only the saved file and the copy of `lab/rc-commits.tsv` taken at the rc tag. | `ROOT/t19.1/verify.tsv`, `ROOT/t19.1/rc-commits.tsv` | 22 data rows. Each row has tag = `tlania-0.1.0-alpha.3-rc1`, the commit equal to its `rc-commits.tsv` row, and conclusion `success`. |
| **T19.1b** "la ejecución repetida una vez más desde `clean` da el mismo resultado (dos veces en verde): mismo `sources.tsv`, misma lista de paquetes, `compare-rc.sh` sale con 0 las dos veces" | Two from-zero runs from the snapshot `clean`: lab `lab/run-from-zero.sh --tag tlania-0.1.0-alpha.3-rc1 --out ROOT/t19.1b/run-N --token-stdin` (VM 220), or QEMU `lab/run-from-zero-qemu.sh --tag ... --out ROOT/t19.1b/run-N`. Then, on the dev machine: `lab/compare-rc.sh ROOT/t19.1b/run-N/build <rc staging pool> docs/release/from-zero-rc1.md > ROOT/t19.1b/run-N/compare-rc.tsv; echo $? > ROOT/t19.1b/run-N/compare-rc.rc` | `run-N/run.status`, `run-N/sources.tsv`, `run-N/compare-rc.tsv`, `run-N/compare-rc.rc` (also `timings.tsv`, `dns-names.txt`, `iso/SHA256SUMS`, `iso/packages.tsv`) | `run.status` = `complete` twice (never `partial`). `cmp run-1/sources.tsv run-2/sources.tsv` is equal. Columns 1-3 of both `compare-rc.tsv` are equal. Every `result` is `same` or `explained`. `compare-rc.rc` = 0 twice. |
| **T19.2a** "`vm.sh setup 00 01 02 03 04 05 06 11 10 09` contra la base de docker o un invitado de QEMU imprime cada línea de resumen con FAIL=0" | Already evidenced at L123 on alpha.2. For the rc it is re-read from the T19.2 passes, which run the same battery. | `ROOT/t19.2/<vm>/pass-N/stages.txt` (battery line) and `battery.log` | `battery (setup 00 01 02 03 04 05 06 11 10 09): PASS (... == stages ...: setup=0 00=0 ... 09=0)`. Per-stage lines in `battery.log`: 02 5/0, 03 3/0, 04 2/0, 05 `PASS=28 FAIL=0 SKIP=0`, 06 13/0, 11 `== T6 RESULT: PASS=186 FAIL=0 SKIP=0`, 10 0 denials and 0 failed units, 09 no GUITEST left. |
| **T19.2** "ambas VM muestran cada línea de resumen esperada con FAIL=0 dos veces seguidas desde el snapshot `installed`" | VM 200 (attended, UEFI) and VM 202 (unattended, BIOS). Install with `lab/pve-iso-install.sh VMID --run-dir R --iso VOLID --answers VOLID --firmware F --snapshot installed`, then twice `lab/pve-battery.sh VMID --run-dir R --suites "pages funca funcb battery"` (rollback to `installed`, loopback tunnel, `qemu-iso-stages.sh`; it writes `R/pass-1/`, `R/pass-2/`). R is then copied to `ROOT/t19.2/vmVMID/`. The battery's `setup` installs from the Tlania repository, so the rc suite must be reachable from the guest (a pass whose `battery.log` starts with apt `no tiene un fichero de Publicación` / `has no Release file` shows `setup=100` and `127` for every stage). | `ROOT/t19.2/vm200/pass-{1,2}/stages.txt`, `ROOT/t19.2/vm202/pass-{1,2}/stages.txt`, each pass's `pages.log`, `funca.log`, `funcb.log`, `battery.log` | Every pass has `pages: PASS (RESUMEN: PASS=84 FAIL=0)`, `func-a: PASS (RESUMEN: PASS=363 FAIL=0 SKIP=0)` (363, not the plan's 361: see "Expected numbers" below; `ROOT/expected.env` carries `FUNCA=363`), `func-b: PASS (RESUMEN: PASS=459 FAIL=0)`, and the battery line as in T19.2a. A different count is accepted only with its reason in `docs/baseline/deb13/battery-lab-rc1.md` and the value in `ROOT/expected.env`. |
| **T19.2d** box "Verificaciones diferidas heredadas de la Fase 3" (News offline T3.3, module pages 160/160 T3.2, sipsettings T3.6, GeoIP map offline T3.8, SOAP T3.11) | On at least one of VM 200 / VM 202: `lab/pve-deferred-checks.sh VMID --run-dir R` (rollback to `installed`, guest program as root: module pages, News applet and GeoIP map with the guest's new outgoing connections dropped by the temporary nftables table `inet guitest_offline`, sipsettings read-only, SOAP calls to a non-existent operation; never PSTN, never a configuration write). It writes `R/deferred-N/summary` and `guest.log`; `R/deferred-N/summary` is copied to `ROOT/t19.2/vmVMID/deferred.txt`. | `ROOT/t19.2/<vm>/deferred.txt`, `R/deferred-N/guest.log` | First line `vmid N snapshot installed checks modules news sipsettings geoip soap`; `modules: PASS (RESUMEN: PASS=160 FAIL=0)` (another count only with its reason and `MODULES=` in `ROOT/expected.env`), `news: PASS (network blocked ...; applet HTTP 200 status ... in s s)` (limit 10 s), `sipsettings: PASS (...settings unchanged)`, `geoip: PASS (network blocked; ...)`, `soap: PASS (RESUMEN: PASS=n FAIL=0)` (3 per `scenarios/soap.php`), last line `DEFERRED: PASS (5/5)`. |
| **T19.3** "existen los tres archivos de resultados y cada uno nombra su VMID y su snapshot" | Offline install on VM 203 (`pve-iso-install.sh 203 ... --snapshot installed`, link down from creation). Egress capture during the battery (T3.13 method, with a control query). `apt upgrade` from staging on the installed VM. | `ROOT/t19.3/offline.txt` (copy of that run's `summary.txt`, not of the run's own `offline.txt`, which names no VMID or snapshot), `ROOT/t19.3/egress.txt`, `ROOT/t19.3/upgrade.txt` (also `docs/baseline/deb13/egress-lab-rc1.md`) | Three files, each with a line `vmid N` (200-249) and a line `snapshot NAME`. `snapshot skipped (...)`, which `pve-iso-install.sh` writes when a red result left the guest running, names no snapshot. Content per box: offline `RESUMEN: PASS=n FAIL=0`; egress names only Debian mirrors and the Tlania repository, plus the control query; upgrade (`lab/pve-apt-upgrade.sh VMID --run-dir R --package PKG --version V --suite-url URL` or `--local-repo REPO [--keyring FILE]`, result `R/upgrade-VMID-SNAPSHOT.txt` copied to `ROOT/t19.3/upgrade.txt`) has `version`, `conffile`, `trigger`, `services`, `data` (sha256 before/after of the MariaDB dump of the Tlania databases, `/var/www/db/*.db` and `*_custom.conf`), `second-upgrade` and `source-removed` PASS, the quick subset `pages` and `battery (setup 02 03)` PASS, last line `UPGRADE: PASS`. |
| **T19.4** "la línea de resultado y las salidas de sus comandos están en `docs/debian/spikes.md` (seguimiento de S-DAHDI) y el mapeo sigue asignado a exactamente una VM" | Not gating (D33). The S-DAHDI follow-up lives in `docs/debian/spikes/S-DAHDI.md`; there is no `spikes.md` index (L136). Mapping count: read-only `GET /cluster/mapping/pci` by the orchestrator, saved. | `ROOT/t19.4/result.txt` (`result: ...`, `mapping-vms: N`), `docs/debian/spikes/S-DAHDI.md` | `result:` is one of the two release-note wordings, and `mapping-vms: 1`. When the passthrough is still blocked (RMRR), the expected result is "sin DAHDI en 0.1.0 alpha", listed in the known limits. |
| **T19.5** "el sha256 del tarball de exportación es el producido en T18.5" | QEMU or lab: `lab/qemu-migrate.sh --run-dir ROOT/t19.5 --iso ISO --rehearsal <T18.5 result dir> --export-digest <sha256>` | `ROOT/t19.5/t195-summary.txt`, `ROOT/t19.5/expected-export-digest.txt` (also `mig/summary.txt`, `mig/assert.txt`) | `PASS export-identity: sha256(SHA256SUMS)=<digest>, every file verified`, where the digest equals the T18.5 digest. Then `PASS R1`..`PASS R18`, `PASS pages: 84/0`, the battery `00 02 03 05 06 11 10` PASS, and a last line `result GREEN`. |
| **T19.6** "la tabla distingue las filas de hardware real (laboratorio) de las filas emuladas (QEMU local, T17.5) y ninguna fila se copia de otra" | Lab rows: `pve-iso-install.sh 206..208 --cpu host|Nehalem|qemu64 --stages "pages battery"` plus the real v2 row (VM 202 `--cpu host`, L183). QEMU rows: `qemu-iso-install.sh --cpu qemu64|Nehalem|host`. | `ROOT/t19.6/<row>/summary.txt`, `checks.txt`, `stages.txt`; the table in `docs/installer/results.md` | A lab `summary.txt` starts with `vmid N firmware F cpu C`; a QEMU one starts with `local qemu firmware F cpu C`. All rows show `result GREEN`. `checks.txt` has `CPU row v1` (qemu64) or `CPU row v2` (Nehalem); a `--cpu host` row (also the real v2 machine) has no `CPU row` line, only `INFO: ld.so levels: ...` (pve-iso-install.sh: qemu64/kvm64 v1, Nehalem* v2, other host). Its sha256 is distinct per row. Each table row of `results.md` points at one run directory. There are 0 `invalid opcode` lines. |
| **T19.7** "`soak.tsv` tiene ≥ 280 muestras y la regla de aprobación se evalúa como verdadera con un script, no a ojo" | `lab/soak.sh --run-dir ROOT/t19.7 --ssh-port N` (24 h, defaults). Also in the same run directory: `lab/resilience.sh` and `lab/backup-restore.sh SRC ROOT/t19.7`. | `ROOT/t19.7/soak-<UTC>-<pid>/rule.txt` (written before the generator), `soak.tsv`, `facts.txt` and `result.txt` (both written only when the 24 h end); `ROOT/t19.7/resilience-<UTC>-<pid>/summary.txt`; `ROOT/t19.7/backup-restore-<UTC>-<pid>/summary.txt` (from the backup-restore DST run directory). The newest directory of each kind is judged. | At least 281 lines in `soak.tsv` (header + 280). `min_samples=280` or more. `result.txt` ends `SOAK: PASS (n samples over s s)`. Re-run: `bash -c '. lab/lib/soak.sh; soak_eval rule.txt soak.tsv facts.txt'` exits 0. Box evidence: the last `RESILIENCE:` line is `RESILIENCE: PASS`; the last unprefixed `BACKUP-RESTORE:` line is `BACKUP-RESTORE: PASS (phase restore)` or `(phase all)` (the copied backup-phase lines start with `backup phase: `). |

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
registrados para cada diferencia". Recorded difference:

| Count | Plan | rc | Reason |
|---|---|---|---|
| func-a | 361 | 363 | The suite `docker/tests/gui_functional_a.sh` gained two checks after 361 was recorded (L51, T15.5 docker stack, 2026-11-22). (1) `312a7bf` (FX-25/26/27, 2026-11-22): `check "betachannel: repository files found" test -n "$REPOS"` (line 536), so the unchanged-repository check can no longer pass on an empty file list; Debian's `/etc/apt/sources.list` joined that list. ISO round 2 counted 362 (L84). (2) `0df2dff` (FX-84, 2026-11-23): the GUI restore runs detached, so the single `restore complete` check became `restore started (page polls restore_status)` plus `restore complete (restore_status state ok)` from `restore_wait` (lines 580-581). Every run since ISO round 3 (L111) counts 363/0/0. No check was removed or skipped. |

So `ROOT/expected.env` holds `FUNCA=363` (PAGES and FUNCB keep their defaults 84 and 459).
`tools/release/rc-evidence.sh` defaults to 361 and points to
`docs/baseline/deb13/battery-lab-rc1.md` for the reason; until that file exists, this table is
the written reason.

## 4. Evidence root layout

The orchestrator copies (or symbolically links) every finished run directory to its place under `ROOT`, normally
`<home>/d13/runs/rc1/` (0700, outside every repository). A copy is taken after the row ends,
and a row that is run again replaces its directory. Run directories hold secrets (root.pw,
admin.pw, mariadb.pw, the run SSH key, backup tars). The verifier reads summaries and logs and
must never print a secret file.

```text
ROOT/
  expected.env                 optional: PAGES= FUNCA= FUNCB= MODULES= (only with a reason in battery-lab-rc1.md);
                               TESTS_REF=<rc tag> (every suite must come from that tag, section 5)
  t19.1/verify.tsv             probe output (section 3)
  t19.1/rc-commits.tsv         lab/rc-commits.tsv at the rc tag
  t19.1b/run-1/  run-2/        run-from-zero[-qemu].sh --out: run-timings.tsv, run-from-zero.log,
                               and the guest results unpacked: from-zero.log, timings.tsv,
                               run.status, sources.tsv, build-env.txt, cpu-levels.txt,
                               dns-names.txt, build/, iso/ (SHA256SUMS, packages.tsv; ISO kept
                               out of run.tar), plus compare-rc.tsv and compare-rc.rc
  t19.2/vm200/pass-1/ pass-2/  qemu-iso-stages.sh run directories: stages.txt, pages.log,
  t19.2/vm202/pass-1/ pass-2/  funca.log, funcb.log, battery.log, pages/ funca/ funcb/ (report.txt)
  t19.2/vm200/deferred.txt     pve-deferred-checks.sh R/deferred-N/summary (>= 1 VM)
  t19.2/vm200/install/ ...     optional: the pve-iso-install.sh run directory (summary.txt,
                               checks.txt, timings.txt, dpkg-query.txt, units-enabled.txt)
  t19.3/offline.txt            summary.txt of the VM 203 offline install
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

- It reads only files under ROOT and `lab/lib/soak.sh`. It uses no network and no guest.
- MISSING means an input file is absent. FAIL means the file is present but wrong.
- Exit 0 when every gating row is PASS, 1 otherwise, 2 on bad usage.
- T19.4 is printed but never gates (D33).
- T19.7 re-runs `soak_eval` on the saved rule, TSV and facts instead of trusting `result.txt`.
  It also refuses a rule with `min_samples` below 280, and needs `RESILIENCE: PASS` and
  `BACKUP-RESTORE: PASS` in the newest `resilience-*` and `backup-restore-*` summaries.
- Run directories under ROOT may be copies or symbolic links; both are read alike.
- With `TESTS_REF=<rc tag>` in `ROOT/expected.env`, every pass `stages.txt` (T19.2a, T19.2),
  every `deferred.txt` (T19.2d), `egress.txt` and `upgrade.txt` (T19.3) needs a `tests-ref` line
  naming that tag, and each commit it names for tlaniaPBX, tlania-distro or tlania-security must
  equal that repository's row in `t19.1/rc-commits.tsv` (when the row exists). The lab scripts
  record the line; pass `--tests-ref <rc tag>` (or `TLANIA_TESTS_REF=<rc tag>`) to
  `lab/pve-battery.sh`, `lab/pve-iso-install.sh --stages`, `lab/pve-egress.sh`,
  `lab/pve-deferred-checks.sh` and `lab/pve-apt-upgrade.sh`. Without it the suites come from
  tlania-distro `HEAD` and tlaniaPBX `debian13`, and the line says so.
- Test: `bash tests/release/rc_evidence_test.sh` (fixture run directories, no network).

The checker is a summary for the orchestrator. The verifier still re-derives each row from
the raw files (prompt step a).

## 6. Scoring rule

- One verdict per S# and per Verify line: PASS, FAIL (reproduced, with command and output) or
  UNPROVEN (evidence missing).
- Blocking: only BLOCKER findings caused by the rc content or its evidence. A Verify line that
  is FAIL or UNPROVEN on a gating row blocks the exit gate. T19.4 does not gate (D33).
- One correction batch fixes every reported BLOCKER. Then one recheck covers only those
  blockers, never a new full sweep. A second correction runs only when the recheck shows the
  same blocker still failing. A new finding never earns one. Blockers still open after that
  go to the user as one "Needs your decision" result.
- Any change after rc1 means rc2. The affected rows run again (chosen by what the change
  touches), and T19.1b always runs again because its input changed (T19.8 box 4). The rc1
  tags and its staging snapshot are deleted, never reused (phase 19, "Reversión").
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

## 8. Open points before launch

- T19.2 "dos veces seguidas desde el snapshot `installed`" on the lab: `lab/pve-battery.sh`
  does one pass (rollback to `installed`, tunnel on `127.0.0.1:28000+VMID`,
  `qemu-iso-stages.sh --run-dir R/pass-N`); run it twice per VM (section 3).
- The T18.5 export digest is not quoted in the plan. The orchestrator writes it to
  `ROOT/t19.5/expected-export-digest.txt` from the T18.5 result directory before the run.
- T19.3 `egress.txt` comes from `lab/pve-egress.sh` and `upgrade.txt` from `lab/pve-apt-upgrade.sh`;
  both write `vmid N` and `snapshot NAME`. The upgrade needs a staging suite (or a local lab
  repository) holding one rebuilt package at a higher version than the rc.
  `lab/make-upgrade-repo.sh --out DIR --pool <rc pool>` (default package `tlania-agenda`: small,
  arch-all, its files under `/var/www/html` activate the framework trigger the `trigger` check
  counts) rebuilds it as `VERSION+rc1.upg1` into `DIR/repo`, signed by a throwaway lab key
  (`DIR/keyring.pgp`; the private half is deleted), and prints the arguments to pass on:
  `--local-repo DIR/repo --keyring DIR/keyring.pgp --package PKG --version VERSION+rc1.upg1`.
  Test: `bash lab/tests/make_upgrade_repo_test.sh` (offline; apt reads the repository when present).
- Module pages "160/160" (T3.2): the plan's number comes from the earlier reference VM; the
  deferred `modules` check counts every `menu.db` page plus every `config.php?display=` page of
  the enabled tlaniaPBX modules. A different count on the rc needs its reason recorded and
  `MODULES=` in `ROOT/expected.env`, as for the other counts.
