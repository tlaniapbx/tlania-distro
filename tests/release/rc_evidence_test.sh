#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# shellcheck disable=SC2015  # ok/bad return 0
# rc_evidence_test.sh: tools/release/rc-evidence.sh (entrega al verificador) contra directorios
# de ejecución de fixture construidos aquí; sin red, sin invitado, sin laboratorio. La estructura es la de
# docs/release/verify-rc-handoff.md "Evidence root layout".
#   bash tests/release/rc_evidence_test.sh
set -u
d=$(cd "$(dirname "$0")/../.." && pwd)
F=$d/tools/release/rc-evidence.sh
pass=0 failed=0
ok()  { pass=$((pass + 1)); echo "ok   - $*"; }
bad() { failed=$((failed + 1)); echo "FAIL - $*"; }

W=$(mktemp -d)
trap 'rm -rf "$W"' EXIT
TAG=tlania-0.1.0-alpha.3-rc1
DIGEST=$(printf 'export' | sha256sum | cut -c1-64)
BATTERY="setup 00 01 02 03 04 05 06 11 10 09"

# --- fixtures -----------------------------------------------------------------------------
t191() { # DIR: rc-commits.tsv (22 repos) y el verify.tsv que imprimiría su sonda
    mkdir -p "$1"
    { printf 'repo\ttag\tcommit\n'
      for i in $(seq -w 1 22); do printf 'tlania-r%s\t%s\t%040d\n' "$i" "$TAG" "$((10#$i))"; done
      printf '# version\ttlania-r01\t5.0.0.1\n'; } > "$1/rc-commits.tsv"
    { printf 'repo\ttag\tcommit\tconclusion\n'
      for i in $(seq -w 1 22); do printf 'tlania-r%s\t%s\t%040d\tsuccess\n' "$i" "$TAG" "$((10#$i))"; done; } > "$1/verify.tsv"
}
fzrun() { # DIR: un directorio de resultado from-zero con su salida de compare-rc
    mkdir -p "$1/iso"
    echo complete > "$1/run.status"
    printf 'tlania-distro\t%040d\n' 1 > "$1/sources.tsv"
    printf 'stage\tseconds\npreflight\t3\n' > "$1/timings.tsv"
    printf 'package\tarch\tversion_from_zero\tversion_rc\tresult\n' > "$1/compare-rc.tsv"
    printf 'tlania-framework\tall\t5.0.0.48\t5.0.0.48\tsame\n' >> "$1/compare-rc.tsv"
    printf 'tlania-archive-keyring\tall\t0.1.0~alpha3\t0.1.0~alpha3\texplained\n' >> "$1/compare-rc.tsv"
    echo 0 > "$1/compare-rc.rc"
    # cada ejecución from-zero compila su propia ISO (los bytes difieren entre ejecuciones: marcas de tiempo)
    printf '%s  tlania-0.1.0-alpha.3-lab-only-amd64.iso\n' "$(printf '%s' "$1" | sha256sum | cut -c1-64)" > "$1/iso/lab-only-SHA256SUMS"
}
isoinstalled() { # T19.1B-DIR RUN: iso-installed.txt que nombra la ISO de RUN, la que instalaron las filas rc
    printf 'iso tlania-0.1.0-alpha.3-rc2-lab-only-amd64.iso\nsha256 %s\n' "$(cut -c1-64 "$1/$2/iso/lab-only-SHA256SUMS")" > "$1/iso-installed.txt"
}
stagesrun() { # DIR [PAGES]: un directorio de ejecución de qemu-iso-stages.sh con toda suite en verde
    local p=${2:-84}
    mkdir -p "$1"
    { echo "GUI battery source: tlania-distro $TAG abc1234"
      echo "pages: PASS (RESUMEN: PASS=$p FAIL=0) [19s]"
      echo "func-a: PASS (RESUMEN: PASS=363 FAIL=0 SKIP=0) [300s]"
      echo "func-b: PASS (RESUMEN: PASS=459 FAIL=0) [400s]"
      echo "battery ($BATTERY): PASS (== stages (exit code; 0 = passed, 3 = Tlania not installed): setup=0 00=0 01=0 02=0 03=0 04=0 05=0 06=0 11=0 10=0 09=0) [900s]"
    } > "$1/stages.txt"
    batterylog "$1/battery.log"
}
batterylog() { # FILE: el battery.log de vm.sh: un resumen por etapa en orden de ejecución (02 03 04 05 06 11 10), restos de 09
    { echo "RESUMEN PASS=5 FAIL=0 SKIP=0"; echo "RESUMEN PASS=3 FAIL=0 SKIP=0"; echo "RESUMEN PASS=2 FAIL=0 SKIP=0"
      echo "RESUMEN PASS=28 FAIL=0 SKIP=0"; echo "== TLS listener: 1 on :5061"; echo "RESUMEN PASS=13 FAIL=0 SKIP=0"
      echo "== T6 RESULT: PASS=187 FAIL=0 SKIP=1"; echo "RESUMEN PASS=4 FAIL=0 SKIP=0"
      echo "== leftovers (must be empty):"; echo 0; echo "== preserved: trunk2  | DID 400  | test-echo 0 | route 9_outside 1"
      echo "== stages (exit code; 0 = passed, 3 = Tlania not installed): setup=0 00=0 01=0 02=0 03=0 04=0 05=0 06=0 11=0 10=0 09=0"
    } > "$1"
}
deferred() { # FILE [VMID] [MODULES]: el resumen de lab/pve-deferred-checks.sh, todo en verde
    { echo "vmid ${2:-200} snapshot installed checks modules news sipsettings geoip soap"
      echo "modules: PASS (RESUMEN: PASS=${3:-160} FAIL=0)"
      echo "news: PASS (network blocked (control failed); applet HTTP 200 status error in 3.1 s)"
      echo "sipsettings: PASS (HTTP 200; external IP field present; detect button disabled; settings unchanged)"
      echo "geoip: PASS (network blocked; map HTTP 200, homecountry HTTP 200 in 0.4 s; no external script)"
      echo "soap: PASS (RESUMEN: PASS=15 FAIL=0)"
      echo "DEFERRED: PASS (5/5)"; } > "$1"
}
installrow() { # DIR FIRST-LINE CHECKS-TEXT
    mkdir -p "$1"
    printf '%s\nRESUMEN: PASS=45 FAIL=0\nresult GREEN\n' "$2" > "$1/summary.txt"
    printf "PASS CPU row: %s\nPASS: no 'invalid opcode' trap in the kernel log\nRESUMEN: PASS=45 FAIL=0\n" "$3" > "$1/checks.txt"
}
soakdir() { # DIR SAMPLES [MIN_SAMPLES]
    local i ms=${3:-280}
    mkdir -p "$1"
    (   # shellcheck source=lab/lib/soak.sh
        . "$d/lab/lib/soak.sh"
        soak_rule_write "$1/rule.txt" min_samples="$ms" baseline_from=7200 baseline_to=28800 final_window=21600 \
            rss_tolerance_pct=10 max_failed_calls=0 min_ok_calls=7776 max_failed_units=0 max_aa_denials=0 \
            max_php_fatal=0 nft_stable=1 logrotate_required=1
        soak_header > "$1/soak.tsv"
        for i in $(seq 0 $(($2 - 1))); do
            printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n' \
                "t$i" $((1000 + i * 300)) 90000 200000 60000 30000 0.1 2000000 0 $((i * 30)) 0 0 0 h1 0 0 0
        done >> "$1/soak.tsv"
        printf 'logrotate_ran=1\nfinal_ok_calls=8600\nfinal_failed_calls=0\n' > "$1/facts.txt"
        soak_eval "$1/rule.txt" "$1/soak.tsv" "$1/facts.txt" > "$1/result.txt" 2>&1
    ) || true
}
resdir() { # DIR [RESULT]: un directorio de evento de resilience.sh (solo summary.txt)
    mkdir -p "$1"
    { echo "reboot-1 boot: PASS (18 s to SSH)"; echo "reset-1 checks: PASS (RESUMEN: PASS=28 FAIL=0; )"
      if [ "${2:-PASS}" = PASS ]; then echo "RESILIENCE: PASS (4 events: reboot-1 reboot-2 reboot-3 reset-1)"
      else echo "RESILIENCE: FAIL (reboot-1/battery-11)"; fi; } > "$1/summary.txt"
}
brdir() { # DIR [RESULT]: un directorio de restauración de backup-restore.sh; las líneas de la fase de respaldo llevan prefijo
    mkdir -p "$1"
    { echo "backup phase: source: PASS [10 s] (extensions=6)"
      echo "backup phase: BACKUP-RESTORE: PASS (phase backup)"
      echo "restore: PASS [55 s] (9 PASS)"
      if [ "${2:-PASS}" = PASS ]; then echo "BACKUP-RESTORE: PASS (phase restore)"
      else echo "BACKUP-RESTORE: FAIL (battery)"; fi; } > "$1/summary.txt"
}
mkgreen() { # ROOT: evidencia de cada línea Verify de la validación de release, todo en verde
    local r=$1
    t191 "$r/t19.1"
    fzrun "$r/t19.1b/run-1"; fzrun "$r/t19.1b/run-2"; isoinstalled "$r/t19.1b" run-1
    for vm in vm200 vm202; do stagesrun "$r/t19.2/$vm/pass-1"; stagesrun "$r/t19.2/$vm/pass-2"; done
    deferred "$r/t19.2/vm200/deferred.txt" 200
    mkdir -p "$r/t19.3"
    printf 'vmid 203 firmware bios cpu host\nRESUMEN: PASS=45 FAIL=0\nresult GREEN\nsnapshot installed (powered off)\n' > "$r/t19.3/offline.txt"
    printf 'vmid 203\nsnapshot installed\ncontrol query seen: yes\n' > "$r/t19.3/egress.txt"
    printf 'vmid 204\nsnapshot installed\nsource staging suite tlania-13-testing package tlania-framework 5.0.0.49\nversion: PASS (tlania-framework 5.0.0.48 -> 5.0.0.49)\nUPGRADE: PASS\n' > "$r/t19.3/upgrade.txt"
    mkdir -p "$r/t19.4"
    printf 'result: no DAHDI in 0.1.0 alpha\nmapping-vms: 1\n' > "$r/t19.4/result.txt"
    mkdir -p "$r/t19.5"
    { echo "# T19.5 run"; echo "PASS export-identity: sha256(SHA256SUMS)=$DIGEST, every file verified"
      echo "PASS pages: 84/0"; echo "PASS R18: report"; echo "result GREEN"; } > "$r/t19.5/t195-summary.txt"
    echo "$DIGEST" > "$r/t19.5/expected-export-digest.txt"
    installrow "$r/t19.6/lab-host" "vmid 202 firmware bios cpu host" "v2: x86-64-v2 supported, v3 not"
    installrow "$r/t19.6/lab-qemu64" "vmid 208 firmware uefi cpu qemu64" "v1: x86-64-v1 only"
    installrow "$r/t19.6/qemu-v1" "local qemu firmware bios cpu qemu64" "v1: x86-64-v1 only (tcg)"
    soakdir "$r/t19.7/soak-20261201T000000Z-4242" 288
    resdir "$r/t19.7/resilience-20261201T000000Z-4243"
    brdir "$r/t19.7/backup-restore-20261201T000000Z-4244"
}
run() { out=$(bash "$F" "$@" 2>&1); rc=$?; }
line() { grep -E "^$1: " <<<"$out"; }
is() { line "$1" | grep -qE "^$1: $2( |$)"; }
fresh() { rm -rf "$W/r"; mkgreen "$W/r"; }

# --- uso --------------------------------------------------------------------------------
[ -x "$F" ] || [ -f "$F" ] || { bad "tools/release/rc-evidence.sh exists"; echo "RESUMEN: PASS=$pass FAIL=$failed"; exit 1; }
run; [ $rc -eq 2 ] && ok "no argument: exit 2" || bad "no argument: rc=$rc"
run "$W/nope"; [ $rc -eq 2 ] && ok "a root that is not a directory: exit 2" || bad "not a dir: rc=$rc"
run --help; [ $rc -eq 0 ] && grep -q 'rc-evidence.sh' <<<"$out" && ok "--help" || bad "--help: rc=$rc"
grep -qE '^(set |here=)' <<<"$out" && bad "--help prints code after the header" || ok "--help prints the header only"

# --- todo en verde ----------------------------------------------------------------------
fresh
run "$W/r"
n=$(grep -cE '^T19\.[0-9a-z]+: PASS' <<<"$out")
[ $rc -eq 0 ] && [ "$n" = 10 ] && grep -q '^RC-EVIDENCE: PASS' <<<"$out" && ok "green fixtures: 10 PASS lines, exit 0" || bad "green: rc=$rc n=$n $out"
want="T19.1 T19.1b T19.2a T19.2 T19.2d T19.3 T19.4 T19.5 T19.6 T19.7"
got=$(grep -oE '^T19\.[0-9a-z]+' <<<"$out" | tr '\n' ' '); got=${got% }
[ "$got" = "$want" ] && ok "one line per Verify line, in plan order" || bad "order: $got"

# --- raíz vacía -------------------------------------------------------------------------
mkdir -p "$W/empty"
run "$W/empty"
n=$(grep -cE '^T19\.[0-9a-z]+: MISSING' <<<"$out")
[ $rc -eq 1 ] && [ "$n" = 10 ] && grep -q '^RC-EVIDENCE: FAIL' <<<"$out" && ok "empty root: 10 MISSING, exit 1" || bad "empty: rc=$rc n=$n $out"

# --- T19.4 no es bloqueante --------------------------------------------------------------
fresh; rm -rf "$W/r/t19.4"
run "$W/r"
[ $rc -eq 0 ] && is T19.4 MISSING && line T19.4 | grep -q 'non-gating' && ok "T19.4 missing: reported, exit still 0" || bad "T19.4 missing: rc=$rc $out"
fresh; echo 'mapping-vms: 2' > "$W/r/t19.4/result.txt"; echo 'result: x' >> "$W/r/t19.4/result.txt"
run "$W/r"; is T19.4 FAIL && [ $rc -eq 0 ] && ok "T19.4 mapping on two VMs: FAIL, non-gating" || bad "T19.4 two: rc=$rc $out"

# --- T19.1 --------------------------------------------------------------------------------
fresh; sed -i '5s/\t0\{38\}04\t/\t0000000000000000000000000000000000000099\t/' "$W/r/t19.1/verify.tsv"
run "$W/r"; [ $rc -eq 1 ] && is T19.1 FAIL && line T19.1 | grep -q tlania-r04 && ok "T19.1 a tag on another commit: FAIL naming the repo" || bad "T19.1 commit: rc=$rc $(line T19.1)"
fresh; sed -i '3s/success$/failure/' "$W/r/t19.1/verify.tsv"
run "$W/r"; is T19.1 FAIL && ok "T19.1 a red CI conclusion: FAIL" || bad "T19.1 ci: $(line T19.1)"
fresh; sed -i '$d' "$W/r/t19.1/verify.tsv"
run "$W/r"; is T19.1 FAIL && line T19.1 | grep -q '21' && ok "T19.1 21 rows: FAIL" || bad "T19.1 rows: $(line T19.1)"
fresh; sed -i "3s/$TAG/tlania-0.1.0-alpha.3-rc2/" "$W/r/t19.1/verify.tsv"
run "$W/r"; is T19.1 FAIL && ok "T19.1 another tag name: FAIL" || bad "T19.1 tag: $(line T19.1)"
fresh; rm "$W/r/t19.1/verify.tsv"
run "$W/r"; is T19.1 MISSING && ok "T19.1 no verify.tsv: MISSING" || bad "T19.1 missing: $(line T19.1)"

# --- T19.1b -------------------------------------------------------------------------------
fresh; printf 'tlania-distro\t%040d\n' 2 > "$W/r/t19.1b/run-2/sources.tsv"
run "$W/r"; [ $rc -eq 1 ] && is T19.1b FAIL && line T19.1b | grep -q sources.tsv && ok "T19.1b sources.tsv differ: FAIL" || bad "T19.1b sources: $(line T19.1b)"
fresh; sed -i 's/\tsame$/\tdiffers/' "$W/r/t19.1b/run-1/compare-rc.tsv"
run "$W/r"; is T19.1b FAIL && ok "T19.1b an unexplained byte difference: FAIL" || bad "T19.1b differs: $(line T19.1b)"
fresh; echo 1 > "$W/r/t19.1b/run-2/compare-rc.rc"
run "$W/r"; is T19.1b FAIL && ok "T19.1b compare-rc.sh exit 1: FAIL" || bad "T19.1b rc: $(line T19.1b)"
fresh; sed -i 's/5.0.0.48\t5.0.0.48/5.0.0.49\t5.0.0.49/' "$W/r/t19.1b/run-2/compare-rc.tsv"
run "$W/r"; is T19.1b FAIL && line T19.1b | grep -q 'package list' && ok "T19.1b package lists differ between runs: FAIL" || bad "T19.1b list: $(line T19.1b)"
fresh; echo 'partial (to-stage 5)' > "$W/r/t19.1b/run-1/run.status"
run "$W/r"; is T19.1b FAIL && ok "T19.1b a partial run: FAIL (not evidence)" || bad "T19.1b partial: $(line T19.1b)"
fresh; rm -rf "$W/r/t19.1b/run-2"
run "$W/r"; is T19.1b MISSING && ok "T19.1b only one run: MISSING" || bad "T19.1b one run: $(line T19.1b)"

# --- T19.2 / T19.2a -----------------------------------------------------------------------
fresh; stagesrun "$W/r/t19.2/vm202/pass-2" 83; sed -i 's/^pages: PASS (RESUMEN: PASS=83 FAIL=0)/pages: FAIL rc=1 (RESUMEN: PASS=83 FAIL=1)/' "$W/r/t19.2/vm202/pass-2/stages.txt"
run "$W/r"; [ $rc -eq 1 ] && is T19.2 FAIL && line T19.2 | grep -q 'vm202/pass-2' && ok "T19.2 a red second pass: FAIL naming it" || bad "T19.2 red: $(line T19.2)"
fresh; stagesrun "$W/r/t19.2/vm200/pass-1" 83
run "$W/r"; is T19.2 FAIL && line T19.2 | grep -q 'pages 83' && ok "T19.2 pages 83 with FAIL=0 but 84 expected: FAIL" || bad "T19.2 count: $(line T19.2)"
fresh; for p in vm200/pass-1 vm200/pass-2 vm202/pass-1 vm202/pass-2; do stagesrun "$W/r/t19.2/$p" 85; done; echo 'PAGES=85' > "$W/r/expected.env"
run "$W/r"; is T19.2 PASS && ok "T19.2 expected.env PAGES=85 (recorded reason): PASS" || bad "T19.2 override: $(line T19.2)"
fresh; rm -rf "$W/r/t19.2/vm202"
run "$W/r"; is T19.2 FAIL && line T19.2 | grep -q '1 VM' && ok "T19.2 one VM only: FAIL" || bad "T19.2 one vm: $(line T19.2)"
fresh; rm -rf "$W/r/t19.2/vm200/pass-2"
run "$W/r"; is T19.2 MISSING && ok "T19.2 a missing second pass: MISSING" || bad "T19.2 pass-2: $(line T19.2)"
fresh; sed -i 's/09=0) \[900s\]/09=1) [900s]/; s/^battery (\(.*\)): PASS/battery (\1): FAIL rc=1/' "$W/r/t19.2/vm200/pass-1/stages.txt"
run "$W/r"; is T19.2 FAIL && ok "T19.2 a red battery: FAIL" || bad "T19.2 battery: $(line T19.2)"
fresh; for p in vm200/pass-1 vm200/pass-2 vm202/pass-1 vm202/pass-2; do sed -i 's/^battery (setup 00 01 02 03 04 05 06 11 10 09)/battery (setup 00 02)/' "$W/r/t19.2/$p/stages.txt"; done
run "$W/r"; is T19.2a FAIL && ok "T19.2a the battery without the full stage order: FAIL" || bad "T19.2a order: $(line T19.2a)"
fresh; rm -rf "$W/r/t19.2"
run "$W/r"; is T19.2a MISSING && is T19.2 MISSING && ok "T19.2/T19.2a no t19.2: MISSING" || bad "T19.2 none: $(line T19.2a) $(line T19.2)"

# --- T19.2 "dos veces seguidas": los dos pass-N de número más alto, consecutivos y ambos en verde ---
# redpages DIR: pone el pass en rojo (pages FAIL=1)
redpages() { sed -i 's/^pages: PASS (RESUMEN: PASS=84 FAIL=0)/pages: FAIL rc=1 (RESUMEN: PASS=83 FAIL=1)/' "$1/stages.txt"; }
fresh
run "$W/r"; is T19.2 PASS && line T19.2 | grep -q 'vm200 passes 1,2' && line T19.2 | grep -q 'vm202 passes 1,2' &&
    ok "T19.2 (a) passes 1,2 green on each VM: PASS naming them" || bad "T19.2 (a): $(line T19.2)"
fresh; redpages "$W/r/t19.2/vm202/pass-2"
run "$W/r"; [ $rc -eq 1 ] && is T19.2 FAIL && line T19.2 | grep -q 'vm202/pass-2 pages red' &&
    ok "T19.2 (b) pass-1 green, pass-2 red: FAIL" || bad "T19.2 (b): rc=$rc $(line T19.2)"
fresh; mv "$W/r/t19.2/vm202/pass-2" "$W/r/t19.2/vm202/red-pass-2-queue"; redpages "$W/r/t19.2/vm202/red-pass-2-queue"
stagesrun "$W/r/t19.2/vm202/pass-3"; stagesrun "$W/r/t19.2/vm202/pass-4"
echo "red-pass-2-queue: RED, stage 05 only; renamed so it is not counted" > "$W/r/t19.2/vm202/NOTE.txt"
run "$W/r"; [ $rc -eq 0 ] && is T19.2 PASS && line T19.2 | grep -q 'vm202 passes 3,4' && line T19.2 | grep -q 'vm200 passes 1,2' &&
    ok "T19.2 (c) red pass renamed, passes 3,4 green: PASS naming 3,4" || bad "T19.2 (c): rc=$rc $(line T19.2)"
fresh; redpages "$W/r/t19.2/vm202/pass-2"; stagesrun "$W/r/t19.2/vm202/pass-3"; stagesrun "$W/r/t19.2/vm202/pass-4"
run "$W/r"; is T19.2 PASS && line T19.2 | grep -q 'vm202 passes 3,4' &&
    ok "T19.2 a red pass-2 kept in between, passes 3,4 green: PASS" || bad "T19.2 red between: $(line T19.2)"
fresh; rm -rf "$W/r/t19.2/vm202/pass-1" "$W/r/t19.2/vm202/pass-2"; stagesrun "$W/r/t19.2/vm202/pass-3"; stagesrun "$W/r/t19.2/vm202/pass-5"
run "$W/r"; [ $rc -eq 1 ] && is T19.2 FAIL && line T19.2 | grep -q 'vm202 passes 3,5 not consecutive' &&
    ok "T19.2 (d) passes 3 and 5 green, no 4: FAIL (not consecutive)" || bad "T19.2 (d): rc=$rc $(line T19.2)"
fresh; rm -rf "$W/r/t19.2/vm202/pass-2"
run "$W/r"; [ $rc -eq 1 ] && is T19.2 MISSING && line T19.2 | grep -q 'vm202' &&
    ok "T19.2 (e) only one pass on a VM: MISSING" || bad "T19.2 (e): rc=$rc $(line T19.2)"
fresh; redpages "$W/r/t19.2/vm202/pass-1"; stagesrun "$W/r/t19.2/vm202/pass-10"; stagesrun "$W/r/t19.2/vm202/pass-9"
run "$W/r"; is T19.2 PASS && line T19.2 | grep -q 'vm202 passes 9,10' &&
    ok "T19.2 pass numbers sort numerically (9,10 over 1,2)" || bad "T19.2 numeric: $(line T19.2)"

# --- T19.2 / T19.2a: conteos de battery.log por etapa ---------------------------------------
allpasses() { find "$W/r/t19.2" -mindepth 2 -maxdepth 2 -type d -name 'pass-*'; }
fresh
sed -i 's/^RESUMEN PASS=28 FAIL=0 SKIP=0$/RESUMEN PASS=27 FAIL=0 SKIP=0/' "$W/r/t19.2/vm202/pass-2/battery.log"
run "$W/r"; [ $rc -eq 1 ] && is T19.2 FAIL && line T19.2 | grep -q 'vm202/pass-2 battery 05 27/0/0, expected 28/0/0' && is T19.2a PASS &&
    ok "T19.2 stage 05 lost a check (27/0/0, FAIL=0, exit 0): FAIL naming the stage" || bad "T19.2 stage 05 count: rc=$rc $(line T19.2) $(line T19.2a)"
fresh; while IFS= read -r p; do sed -i 's/^RESUMEN PASS=5 FAIL=0 SKIP=0$/RESUMEN PASS=4 FAIL=0 SKIP=0/' "$p/battery.log"; done < <(allpasses)
run "$W/r"; [ $rc -eq 1 ] && is T19.2a FAIL && is T19.2 FAIL && line T19.2 | grep -q 'battery 02 4/0, expected 5/0' &&
    ok "T19.2a stage 02 4/0 in every pass: T19.2a and T19.2 FAIL" || bad "T19.2a stage 02: rc=$rc $(line T19.2a) $(line T19.2)"
fresh; sed -i 's/^== T6 RESULT: PASS=187 FAIL=0 SKIP=1$/== T6 RESULT: PASS=186 FAIL=0 SKIP=2/' "$W/r/t19.2/vm200/pass-1/battery.log"
run "$W/r"; is T19.2 FAIL && line T19.2 | grep -q 'vm200/pass-1 battery 11 186/0/2, expected 187/0/1' &&
    ok "T19.2 stage 11 a check turned SKIP: FAIL" || bad "T19.2 stage 11: $(line T19.2)"
fresh; sed -i '/^RESUMEN PASS=4 FAIL=0 SKIP=0$/d' "$W/r/t19.2/vm200/pass-2/battery.log"
run "$W/r"; is T19.2 FAIL && line T19.2 | grep -q 'vm200/pass-2 battery 10 absent' &&
    ok "T19.2 a stage summary missing from battery.log: FAIL" || bad "T19.2 stage absent: $(line T19.2)"
fresh; sed -i 's/^== leftovers (must be empty):$/&\nusers\t7901/' "$W/r/t19.2/vm202/pass-1/battery.log"
run "$W/r"; is T19.2 FAIL && line T19.2 | grep -q 'vm202/pass-1 battery 09 leftovers' &&
    ok "T19.2 a GUITEST leftover after 09: FAIL" || bad "T19.2 leftovers: $(line T19.2)"
fresh; rm "$W/r/t19.2/vm202/pass-1/battery.log"
run "$W/r"; is T19.2 MISSING && line T19.2 | grep -q 'vm202/pass-1/battery.log' && ok "T19.2 no battery.log: MISSING" || bad "T19.2 no battery.log: $(line T19.2)"
fresh; while IFS= read -r p; do sed -i 's/^RESUMEN PASS=28 FAIL=0 SKIP=0$/RESUMEN PASS=27 FAIL=0 SKIP=0/' "$p/battery.log"; done < <(allpasses)
printf '# one check removed, reason in the handoff\nSTAGE05=27/0/0\n' > "$W/r/expected.env"
run "$W/r"; [ $rc -eq 0 ] && is T19.2 PASS && is T19.2a PASS && ok "T19.2 expected.env STAGE05=27/0/0 (recorded reason): PASS" || bad "T19.2 STAGE05 override: rc=$rc $(line T19.2)"
fresh; echo 'STAGE05=28' > "$W/r/expected.env"
run "$W/r"; [ $rc -eq 2 ] && grep -q STAGE05 <<<"$out" && ok "a malformed STAGE05: exit 2" || bad "malformed STAGE05: rc=$rc $out"
# todo directorio junto a pass-N, install y deferred* es un intento conservado que NOTE.txt explica
fresh; mkdir -p "$W/r/t19.2/vm202/install" "$W/r/t19.2/vm202/deferred-1"
run "$W/r"; is T19.2 PASS && ok "T19.2 install/ and deferred-1/ need no NOTE.txt" || bad "T19.2 install dirs: $(line T19.2)"
fresh; stagesrun "$W/r/t19.2/vm202/red-pass-3-asterisk-not-up"
run "$W/r"; [ $rc -eq 1 ] && is T19.2 FAIL && line T19.2 | grep -q 'vm202/red-pass-3-asterisk-not-up not explained in NOTE.txt' &&
    ok "T19.2 a kept red attempt without NOTE.txt: FAIL" || bad "T19.2 no NOTE: rc=$rc $(line T19.2)"
fresh; stagesrun "$W/r/t19.2/vm202/red-pass-3-asterisk-not-up"; echo "other-dir: explained" > "$W/r/t19.2/vm202/NOTE.txt"
run "$W/r"; is T19.2 FAIL && line T19.2 | grep -q 'red-pass-3-asterisk-not-up not explained' &&
    ok "T19.2 a NOTE.txt that does not name the directory: FAIL" || bad "T19.2 NOTE other: $(line T19.2)"
fresh; stagesrun "$W/r/t19.2/vm202/red-pass-3-asterisk-not-up"; echo "  01:47 red-pass-3-asterisk-not-up  RED: lab tool race" > "$W/r/t19.2/vm202/NOTE.txt"
run "$W/r"; is T19.2 PASS && ok "T19.2 a kept red attempt named in NOTE.txt: PASS" || bad "T19.2 NOTE named: $(line T19.2)"

# --- T19.1b: la ISO instalada es la de una sola ejecución ---------------------------------
fresh; rm "$W/r/t19.1b/iso-installed.txt"
run "$W/r"; [ $rc -eq 1 ] && is T19.1b MISSING && line T19.1b | grep -q iso-installed.txt && ok "T19.1b no iso-installed.txt: MISSING" || bad "T19.1b no iso-installed: rc=$rc $(line T19.1b)"
fresh; printf 'sha256 %064d\n' 7 > "$W/r/t19.1b/iso-installed.txt"
run "$W/r"; [ $rc -eq 1 ] && is T19.1b FAIL && line T19.1b | grep -q 'installed ISO 000000000000 in 0 runs' &&
    ok "T19.1b installed ISO in no run's lab-only-SHA256SUMS: FAIL" || bad "T19.1b iso none: rc=$rc $(line T19.1b)"
fresh; cp "$W/r/t19.1b/run-1/iso/lab-only-SHA256SUMS" "$W/r/t19.1b/run-2/iso/lab-only-SHA256SUMS"
run "$W/r"; is T19.1b FAIL && line T19.1b | grep -q 'in 2 runs' && ok "T19.1b installed ISO listed by both runs: FAIL (exactly one)" || bad "T19.1b iso two: $(line T19.1b)"
fresh; isoinstalled "$W/r/t19.1b" run-2
run "$W/r"; is T19.1b PASS && line T19.1b | grep -q 'installed ISO .* = run-2' && ok "T19.1b installed ISO of run-2: PASS naming it" || bad "T19.1b iso run-2: $(line T19.1b)"
fresh; sed -i '/^sha256 /d' "$W/r/t19.1b/iso-installed.txt"
run "$W/r"; is T19.1b FAIL && line T19.1b | grep -q 'names no sha256' && ok "T19.1b iso-installed.txt without sha256: FAIL" || bad "T19.1b iso no sha: $(line T19.1b)"

# --- T19.2d (verificaciones diferidas diferidas, lab/pve-deferred-checks.sh) -----------------
fresh; rm "$W/r/t19.2/vm200/deferred.txt"
run "$W/r"; [ $rc -eq 1 ] && is T19.2d MISSING && ok "T19.2d no deferred.txt: MISSING" || bad "T19.2d missing: rc=$rc $(line T19.2d)"
fresh; sed -i 's/^news: PASS.*/news: FAIL (applet took 12.0 s, limit 10 s (hang))/; s/^DEFERRED: PASS.*/DEFERRED: FAIL (news)/' "$W/r/t19.2/vm200/deferred.txt"
run "$W/r"; [ $rc -eq 1 ] && is T19.2d FAIL && line T19.2d | grep -q news && ok "T19.2d a red check: FAIL naming it" || bad "T19.2d red: $(line T19.2d)"
fresh; sed -i '/^soap: /d' "$W/r/t19.2/vm200/deferred.txt"
run "$W/r"; is T19.2d FAIL && line T19.2d | grep -q soap && ok "T19.2d a check line absent (summary still PASS): FAIL" || bad "T19.2d absent: $(line T19.2d)"
fresh; deferred "$W/r/t19.2/vm200/deferred.txt" 200 84
run "$W/r"; is T19.2d FAIL && line T19.2d | grep -q 'modules 84, expected 160' && ok "T19.2d module pages 84 with 160 expected: FAIL" || bad "T19.2d count: $(line T19.2d)"
fresh; deferred "$W/r/t19.2/vm200/deferred.txt" 200 84; echo 'MODULES=84' > "$W/r/expected.env"
run "$W/r"; is T19.2d PASS && ok "T19.2d expected.env MODULES=84 (recorded reason): PASS" || bad "T19.2d override: $(line T19.2d)"
fresh; deferred "$W/r/t19.2/vm202/deferred.txt" 150
run "$W/r"; is T19.2d FAIL && line T19.2d | grep -q 'outside 200-249' && ok "T19.2d a VMID outside 200-249: FAIL" || bad "T19.2d vmid: $(line T19.2d)"
fresh; sed -i 's/^vmid 200 snapshot installed/vmid 200 snapshot none (no rollback)/' "$W/r/t19.2/vm200/deferred.txt"
run "$W/r"; is T19.2d FAIL && line T19.2d | grep -q snapshot && ok "T19.2d a run without the installed snapshot: FAIL" || bad "T19.2d snapshot: $(line T19.2d)"
fresh; deferred "$W/r/t19.2/vm202/deferred.txt" 202
run "$W/r"; is T19.2d PASS && line T19.2d | grep -q '2 VM' && is T19.2 PASS && ok "T19.2d both VMs green: PASS (T19.2 unaffected by the files)" || bad "T19.2d two: $(line T19.2d) $(line T19.2)"

# --- T19.3 --------------------------------------------------------------------------------
fresh; sed -i '/^UPGRADE: /d' "$W/r/t19.3/upgrade.txt"
run "$W/r"; [ $rc -eq 1 ] && is T19.3 FAIL && line T19.3 | grep -q 'UPGRADE' && ok "T19.3 upgrade.txt without UPGRADE: PASS: FAIL" || bad "T19.3 upgrade line: $(line T19.3)"
fresh; sed -i 's/^UPGRADE: PASS/UPGRADE: FAIL (data)/' "$W/r/t19.3/upgrade.txt"
run "$W/r"; is T19.3 FAIL && line T19.3 | grep -q 'UPGRADE: FAIL (data)' && ok "T19.3 a red upgrade: FAIL with its verdict" || bad "T19.3 upgrade red: $(line T19.3)"
fresh; sed -i '/^snapshot/d' "$W/r/t19.3/upgrade.txt"
run "$W/r"; is T19.3 FAIL && line T19.3 | grep -q upgrade.txt && ok "T19.3 a result file without its snapshot: FAIL" || bad "T19.3 snap: $(line T19.3)"
fresh; sed -i 's/^vmid 203$/vmid 150/' "$W/r/t19.3/egress.txt"
run "$W/r"; is T19.3 FAIL && ok "T19.3 a VMID outside 200-249: FAIL" || bad "T19.3 vmid: $(line T19.3)"
fresh; rm "$W/r/t19.3/egress.txt"
run "$W/r"; is T19.3 MISSING && ok "T19.3 a missing result file: MISSING" || bad "T19.3 missing: $(line T19.3)"

# --- T19.5 --------------------------------------------------------------------------------
fresh; printf 'other' | sha256sum | cut -c1-64 > "$W/r/t19.5/expected-export-digest.txt"
run "$W/r"; [ $rc -eq 1 ] && is T19.5 FAIL && ok "T19.5 another export digest: FAIL" || bad "T19.5 digest: $(line T19.5)"
fresh; sed -i 's/^result GREEN/result RED/' "$W/r/t19.5/t195-summary.txt"
run "$W/r"; is T19.5 FAIL && ok "T19.5 rehearsal RED: FAIL" || bad "T19.5 red: $(line T19.5)"
fresh; rm "$W/r/t19.5/expected-export-digest.txt"
run "$W/r"; is T19.5 MISSING && ok "T19.5 no expected digest: MISSING" || bad "T19.5 missing: $(line T19.5)"

# --- T19.6 --------------------------------------------------------------------------------
fresh; cp "$W/r/t19.6/lab-host/checks.txt" "$W/r/t19.6/qemu-v1/checks.txt"
run "$W/r"; is T19.6 FAIL && line T19.6 | grep -q copied && ok "T19.6 two rows with the same checks.txt: FAIL (copied)" || bad "T19.6 copy: $(line T19.6)"
fresh; rm -rf "$W/r/t19.6/lab-host" "$W/r/t19.6/lab-qemu64"
run "$W/r"; is T19.6 FAIL && line T19.6 | grep -q 'real-hardware' && ok "T19.6 no lab row: FAIL" || bad "T19.6 lab: $(line T19.6)"
fresh; sed -i 's/^result GREEN/result RED/' "$W/r/t19.6/qemu-v1/summary.txt"
run "$W/r"; is T19.6 FAIL && ok "T19.6 a RED row: FAIL" || bad "T19.6 red: $(line T19.6)"
# un trap de kernel "invalid opcode" en cualquier lugar de una fila, distinto de la línea PASS de la verificación
fresh; echo "[  12.3] traps: php-fpm[812] trap invalid opcode ip:7f0 sp:7ff error:0 in libc.so.6" >> "$W/r/t19.6/lab-qemu64/checks.txt"
run "$W/r"; [ $rc -eq 1 ] && is T19.6 FAIL && line T19.6 | grep -q "lab-qemu64 'invalid opcode'" &&
    ok "T19.6 an 'invalid opcode' trap line: FAIL" || bad "T19.6 opcode: rc=$rc $(line T19.6)"
fresh; echo "kernel: invalid opcode: 0000 [#1] PREEMPT SMP" > "$W/r/t19.6/qemu-v1/dmesg.txt"
run "$W/r"; is T19.6 FAIL && line T19.6 | grep -q "qemu-v1 'invalid opcode'" && ok "T19.6 a trap in another file of the row: FAIL" || bad "T19.6 opcode other file: $(line T19.6)"
fresh; sed -i "s/^PASS: no 'invalid opcode' trap in the kernel log$/FAIL: 'invalid opcode' trap in the kernel log/" "$W/r/t19.6/lab-host/checks.txt"
run "$W/r"; is T19.6 FAIL && ok "T19.6 the check's own FAIL line: FAIL" || bad "T19.6 opcode FAIL line: $(line T19.6)"

# --- T19.7 --------------------------------------------------------------------------------
fresh; rm -rf "$W/r/t19.7/soak-20261201T000000Z-4242"; soakdir "$W/r/t19.7/soak-20261201T000000Z-4242" 279
run "$W/r"; [ $rc -eq 1 ] && is T19.7 FAIL && line T19.7 | grep -q 279 && ok "T19.7 279 samples: FAIL" || bad "T19.7 279: $(line T19.7)"
fresh; sed -i '$s/\t0$/\t3/' "$W/r/t19.7/soak-20261201T000000Z-4242/soak.tsv"
run "$W/r"; is T19.7 FAIL && ok "T19.7 result.txt says PASS but the TSV fails the rule (re-evaluated): FAIL" || bad "T19.7 recompute: $(line T19.7)"
fresh; rm -rf "$W/r/t19.7/soak-20261201T000000Z-4242"; soakdir "$W/r/t19.7/soak-20261201T000000Z-4242" 288 10
run "$W/r"; is T19.7 FAIL && line T19.7 | grep -q min_samples && ok "T19.7 a rule with min_samples 10: FAIL" || bad "T19.7 rule: $(line T19.7)"
fresh; soakdir "$W/r/t19.7/soak-20261202T000000Z" 12 10
run "$W/r"; is T19.7 FAIL && line T19.7 | grep -q 'soak-20261202' && ok "T19.7 the newest soak directory is the one judged" || bad "T19.7 newest: $(line T19.7)"

# soak.sh, resilience.sh y backup-restore.sh nombran sus directorios <hora UTC>-<pid>
fresh; soakdir "$W/r/t19.7/soak-20261202T000000Z-99" 12 10
run "$W/r"; is T19.7 FAIL && line T19.7 | grep -q 'soak-20261202T000000Z-99' && ok "T19.7 soak-<UTC>-<pid>: the newest is judged" || bad "T19.7 pid name: $(line T19.7)"
# la evidencia de la casilla T19.7 de la entrega: RESILIENCE: PASS y BACKUP-RESTORE: PASS, el directorio más reciente
fresh; rm -rf "$W/r/t19.7"/resilience-*
run "$W/r"; [ $rc -eq 1 ] && is T19.7 MISSING && line T19.7 | grep -q resilience && ok "T19.7 no resilience run: MISSING" || bad "T19.7 no resilience: rc=$rc $(line T19.7)"
fresh; rm -rf "$W/r/t19.7"/backup-restore-*
run "$W/r"; [ $rc -eq 1 ] && is T19.7 MISSING && line T19.7 | grep -q backup-restore && ok "T19.7 no backup-restore run: MISSING" || bad "T19.7 no backup-restore: rc=$rc $(line T19.7)"
fresh; resdir "$W/r/t19.7/resilience-20261202T000000Z-1" FAIL
run "$W/r"; [ $rc -eq 1 ] && is T19.7 FAIL && line T19.7 | grep -q 'RESILIENCE: FAIL' && ok "T19.7 newest resilience run red: FAIL" || bad "T19.7 resilience red: rc=$rc $(line T19.7)"
fresh; resdir "$W/r/t19.7/resilience-20261130T000000Z-1" FAIL
run "$W/r"; is T19.7 PASS && ok "T19.7 an older red resilience run, newest green: PASS" || bad "T19.7 resilience older: $(line T19.7)"
fresh; brdir "$W/r/t19.7/backup-restore-20261201T000000Z-4244" FAIL
run "$W/r"; [ $rc -eq 1 ] && is T19.7 FAIL && line T19.7 | grep -q 'BACKUP-RESTORE: FAIL' && ok "T19.7 restore phase red (backup phase PASS): FAIL" || bad "T19.7 br red: rc=$rc $(line T19.7)"
fresh; sed -i '/^BACKUP-RESTORE:/d' "$W/r/t19.7/backup-restore-20261201T000000Z-4244/summary.txt"
run "$W/r"; is T19.7 FAIL && ok "T19.7 only the prefixed backup-phase PASS line: FAIL" || bad "T19.7 br backup only: $(line T19.7)"

# --- T19.3: un summary.txt de pve-iso-install.sh que omitió su snapshot no nombra ningún snapshot ----
fresh; sed -i 's/^snapshot installed (powered off)$/snapshot skipped (offline result red; guest left running)/' "$W/r/t19.3/offline.txt"
run "$W/r"; [ $rc -eq 1 ] && is T19.3 FAIL && line T19.3 | grep -q 'offline.txt names no snapshot' && ok "T19.3 'snapshot skipped (...)': FAIL" || bad "T19.3 skipped: rc=$rc $(line T19.3)"

# --- directorios de ejecución enlazados en la raíz (el orquestador puede usar symlink en lugar de copiar) --
fresh; mkdir -p "$W/ext"; rm -rf "$W/ext"/*
for p in vm200/pass-1 vm200/pass-2 vm202/pass-1 vm202/pass-2; do
    mv "$W/r/t19.2/$p" "$W/ext/${p/\//-}"; ln -s "$W/ext/${p/\//-}" "$W/r/t19.2/$p"
done
for x in "$W/r/t19.7"/*; do mv "$x" "$W/ext/"; ln -s "$W/ext/$(basename "$x")" "$x"; done
run "$W/r"; [ $rc -eq 0 ] && is T19.2a PASS && is T19.2 PASS && is T19.7 PASS && ok "symlinked pass and t19.7 directories: read like copies" || bad "symlinks: rc=$rc $(line T19.2a) $(line T19.7)"

# --- TESTS_REF en expected.env: cada batería provino de la etiqueta rc ---------------------------------
PBXSHA=$(printf '%040d' 4) DSHA=$(printf '%040d' 77)
# withrefs ROOT [REF]: tlania-r04 pasa a ser tlaniaPBX en t19.1, y toda ejecución que corrió suites
# lleva la línea que escribe lab/qemu-iso-stages.sh (deferred.txt: la de lab/pve-deferred-checks.sh)
withrefs() {
    local r=$1 ref=${2:-$TAG} f
    sed -i 's/^tlania-r04\t/tlaniaPBX\t/' "$r/t19.1/rc-commits.tsv" "$r/t19.1/verify.tsv"
    for f in "$r"/t19.2/*/pass-*/stages.txt "$r/t19.3/egress.txt" "$r/t19.3/upgrade.txt"; do
        sed -i "1i tests-ref $ref tlania-distro $DSHA tlaniaPBX $PBXSHA tlania-security none" "$f"
    done
    sed -i "1a tests-ref $ref tlania-distro $DSHA" "$r/t19.2/vm200/deferred.txt"
    echo "TESTS_REF=$TAG" >> "$r/expected.env"
}
fresh; withrefs "$W/r"
run "$W/r"; [ $rc -eq 0 ] && grep -q '^RC-EVIDENCE: PASS' <<<"$out" && line T19.2 | grep -q "from $TAG" &&
    ok "TESTS_REF: every run from the rc tag, tlaniaPBX at its rc-commits commit: PASS" || bad "TESTS_REF green: rc=$rc $out"
fresh; echo "TESTS_REF=$TAG" > "$W/r/expected.env"
run "$W/r"; [ $rc -eq 1 ] && is T19.2a FAIL && is T19.2 FAIL && is T19.2d FAIL && is T19.3 FAIL &&
    line T19.2 | grep -q 'pass-1 names no tests-ref' && line T19.3 | grep -q 'egress.txt names no tests-ref' &&
    ok "TESTS_REF: runs without a tests-ref line: FAIL on T19.2a, T19.2, T19.2d, T19.3" || bad "TESTS_REF no lines: rc=$rc $out"
fresh; withrefs "$W/r"; sed -i "s/^tests-ref $TAG /tests-ref gui=HEAD,battery=debian13 /" "$W/r/t19.2/vm202/pass-2/stages.txt"
run "$W/r"; [ $rc -eq 1 ] && is T19.2 FAIL && line T19.2 | grep -q "vm202/pass-2 tests-ref gui=HEAD,battery=debian13, expected $TAG" && is T19.2a PASS &&
    ok "TESTS_REF: one pass on the default sources: T19.2 FAIL naming it" || bad "TESTS_REF default pass: rc=$rc $(line T19.2) $(line T19.2a)"
fresh; withrefs "$W/r"; sed -i "s/ tlaniaPBX $PBXSHA / tlaniaPBX $(printf '%040d' 5) /" "$W/r/t19.2/vm200/pass-1/stages.txt"
run "$W/r"; [ $rc -eq 1 ] && is T19.2 FAIL && line T19.2 | grep -q 'vm200/pass-1 tlaniaPBX 000000000000, rc-commits 000000000000' &&
    ok "TESTS_REF: a battery commit other than rc-commits.tsv's tlaniaPBX: FAIL" || bad "TESTS_REF pbx sha: rc=$rc $(line T19.2)"
fresh; withrefs "$W/r"; sed -i "s/^tests-ref $TAG /tests-ref debian13 /" "$W/r/t19.3/upgrade.txt"
run "$W/r"; [ $rc -eq 1 ] && is T19.3 FAIL && line T19.3 | grep -q "upgrade.txt tests-ref debian13, expected $TAG" &&
    ok "TESTS_REF: upgrade.txt from another revision: T19.3 FAIL" || bad "TESTS_REF upgrade: rc=$rc $(line T19.3)"
fresh; withrefs "$W/r"; sed -i "2s/^tests-ref $TAG /tests-ref worktree /" "$W/r/t19.2/vm200/deferred.txt"
run "$W/r"; [ $rc -eq 1 ] && is T19.2d FAIL && line T19.2d | grep -q "vm200 tests-ref worktree, expected $TAG" &&
    ok "TESTS_REF: deferred checks from the working tree: T19.2d FAIL" || bad "TESTS_REF deferred: rc=$rc $(line T19.2d)"
fresh; withrefs "$W/r" gui=HEAD,battery=debian13; sed -i '/^TESTS_REF=/d' "$W/r/expected.env"
run "$W/r"; [ $rc -eq 0 ] && grep -q '^RC-EVIDENCE: PASS' <<<"$out" && ok "no TESTS_REF: tests-ref lines are not judged (unchanged)" || bad "no TESTS_REF: rc=$rc $out"
fresh; echo 'TESTS_REF=a..b' > "$W/r/expected.env"
run "$W/r"; [ $rc -eq 2 ] && grep -q 'TESTS_REF' <<<"$out" && ok "a malformed TESTS_REF: exit 2" || bad "malformed TESTS_REF: rc=$rc $out"

# --- higiene ------------------------------------------------------------------------------
if grep -nE '([0-9]{1,3}\.){3}[0-9]{1,3}' "$F" >/dev/null; then bad "no address literal in the script"; else ok "no address literal in the script"; fi
if command -v shellcheck >/dev/null; then
    # advertencias y errores, la compuerta de .github/ci/distro-tests.sh: el script protege con "A && B || C" a propósito (SC2015)
    shellcheck -x -S warning "$F" && ok "shellcheck clean" || bad "shellcheck"
fi
echo "RESUMEN: PASS=$pass FAIL=$failed"
[ "$failed" -eq 0 ]
