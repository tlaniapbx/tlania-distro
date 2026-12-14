#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# shellcheck disable=SC2015  # ok/bad return 0
# rc_evidence_test.sh: tools/release/rc-evidence.sh (entrega al verificador) contra directorios
# de ejecución de fixture construidos aquí; sin red, sin invitado, sin laboratorio. La estructura es la que
# describe el encabezado de rc-evidence.sh.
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
isoinstalled() { # FROM-ZERO-DIR RUN: iso-installed.txt que nombra la ISO de RUN, la que instalaron las filas rc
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
    { echo "# migration run"; echo "PASS export-identity: sha256(SHA256SUMS)=$DIGEST, every file verified"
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
n=$(grep -cE '^(rc-commits|from-zero|battery|vm-passes|deferred-checks|offline-egress-upgrade|mapping|migration|cpu-compat|soak): PASS' <<<"$out")
[ $rc -eq 0 ] && [ "$n" = 10 ] && grep -q '^RC-EVIDENCE: PASS' <<<"$out" && ok "green fixtures: 10 PASS lines, exit 0" || bad "green: rc=$rc n=$n $out"
want="rc-commits from-zero battery vm-passes deferred-checks offline-egress-upgrade mapping migration cpu-compat soak"
got=$(grep -oE '^(rc-commits|from-zero|battery|vm-passes|deferred-checks|offline-egress-upgrade|mapping|migration|cpu-compat|soak):' <<<"$out" | tr -d ':' | tr '\n' ' '); got=${got% }
[ "$got" = "$want" ] && ok "one line per Verify line, in a fixed order" || bad "order: $got"

# --- raíz vacía -------------------------------------------------------------------------
mkdir -p "$W/empty"
run "$W/empty"
n=$(grep -cE '^(rc-commits|from-zero|battery|vm-passes|deferred-checks|offline-egress-upgrade|mapping|migration|cpu-compat|soak): MISSING' <<<"$out")
[ $rc -eq 1 ] && [ "$n" = 10 ] && grep -q '^RC-EVIDENCE: FAIL' <<<"$out" && ok "empty root: 10 MISSING, exit 1" || bad "empty: rc=$rc n=$n $out"

# --- mapping no es bloqueante --------------------------------------------------------------
fresh; rm -rf "$W/r/t19.4"
run "$W/r"
[ $rc -eq 0 ] && is mapping MISSING && line mapping | grep -q 'non-gating' && ok "mapping missing: reported, exit still 0" || bad "mapping missing: rc=$rc $out"
fresh; echo 'mapping-vms: 2' > "$W/r/t19.4/result.txt"; echo 'result: x' >> "$W/r/t19.4/result.txt"
run "$W/r"; is mapping FAIL && [ $rc -eq 0 ] && ok "mapping mapping on two VMs: FAIL, non-gating" || bad "mapping two: rc=$rc $out"

# --- rc-commits --------------------------------------------------------------------------------
fresh; sed -i '5s/\t0\{38\}04\t/\t0000000000000000000000000000000000000099\t/' "$W/r/t19.1/verify.tsv"
run "$W/r"; [ $rc -eq 1 ] && is rc-commits FAIL && line rc-commits | grep -q tlania-r04 && ok "rc-commits a tag on another commit: FAIL naming the repo" || bad "rc-commits commit: rc=$rc $(line rc-commits)"
fresh; sed -i '3s/success$/failure/' "$W/r/t19.1/verify.tsv"
run "$W/r"; is rc-commits FAIL && ok "rc-commits a red CI conclusion: FAIL" || bad "rc-commits ci: $(line rc-commits)"
fresh; sed -i '$d' "$W/r/t19.1/verify.tsv"
run "$W/r"; is rc-commits FAIL && line rc-commits | grep -q '21' && ok "rc-commits 21 rows: FAIL" || bad "rc-commits rows: $(line rc-commits)"
fresh; sed -i "3s/$TAG/tlania-0.1.0-alpha.3-rc2/" "$W/r/t19.1/verify.tsv"
run "$W/r"; is rc-commits FAIL && ok "rc-commits another tag name: FAIL" || bad "rc-commits tag: $(line rc-commits)"
fresh; rm "$W/r/t19.1/verify.tsv"
run "$W/r"; is rc-commits MISSING && ok "rc-commits no verify.tsv: MISSING" || bad "rc-commits missing: $(line rc-commits)"

# --- from-zero -------------------------------------------------------------------------------
fresh; printf 'tlania-distro\t%040d\n' 2 > "$W/r/t19.1b/run-2/sources.tsv"
run "$W/r"; [ $rc -eq 1 ] && is from-zero FAIL && line from-zero | grep -q sources.tsv && ok "from-zero sources.tsv differ: FAIL" || bad "from-zero sources: $(line from-zero)"
fresh; sed -i 's/\tsame$/\tdiffers/' "$W/r/t19.1b/run-1/compare-rc.tsv"
run "$W/r"; is from-zero FAIL && ok "from-zero an unexplained byte difference: FAIL" || bad "from-zero differs: $(line from-zero)"
fresh; echo 1 > "$W/r/t19.1b/run-2/compare-rc.rc"
run "$W/r"; is from-zero FAIL && ok "from-zero compare-rc.sh exit 1: FAIL" || bad "from-zero rc: $(line from-zero)"
fresh; sed -i 's/5.0.0.48\t5.0.0.48/5.0.0.49\t5.0.0.49/' "$W/r/t19.1b/run-2/compare-rc.tsv"
run "$W/r"; is from-zero FAIL && line from-zero | grep -q 'package list' && ok "from-zero package lists differ between runs: FAIL" || bad "from-zero list: $(line from-zero)"
fresh; echo 'partial (to-stage 5)' > "$W/r/t19.1b/run-1/run.status"
run "$W/r"; is from-zero FAIL && ok "from-zero a partial run: FAIL (not evidence)" || bad "from-zero partial: $(line from-zero)"
fresh; rm -rf "$W/r/t19.1b/run-2"
run "$W/r"; is from-zero MISSING && ok "from-zero only one run: MISSING" || bad "from-zero one run: $(line from-zero)"

# --- vm-passes / battery -----------------------------------------------------------------------
fresh; stagesrun "$W/r/t19.2/vm202/pass-2" 83; sed -i 's/^pages: PASS (RESUMEN: PASS=83 FAIL=0)/pages: FAIL rc=1 (RESUMEN: PASS=83 FAIL=1)/' "$W/r/t19.2/vm202/pass-2/stages.txt"
run "$W/r"; [ $rc -eq 1 ] && is vm-passes FAIL && line vm-passes | grep -q 'vm202/pass-2' && ok "vm-passes a red second pass: FAIL naming it" || bad "vm-passes red: $(line vm-passes)"
fresh; stagesrun "$W/r/t19.2/vm200/pass-1" 83
run "$W/r"; is vm-passes FAIL && line vm-passes | grep -q 'pages 83' && ok "vm-passes pages 83 with FAIL=0 but 84 expected: FAIL" || bad "vm-passes count: $(line vm-passes)"
fresh; for p in vm200/pass-1 vm200/pass-2 vm202/pass-1 vm202/pass-2; do stagesrun "$W/r/t19.2/$p" 85; done; echo 'PAGES=85' > "$W/r/expected.env"
run "$W/r"; is vm-passes PASS && ok "vm-passes expected.env PAGES=85 (recorded reason): PASS" || bad "vm-passes override: $(line vm-passes)"
fresh; rm -rf "$W/r/t19.2/vm202"
run "$W/r"; is vm-passes FAIL && line vm-passes | grep -q '1 VM' && ok "vm-passes one VM only: FAIL" || bad "vm-passes one vm: $(line vm-passes)"
fresh; rm -rf "$W/r/t19.2/vm200/pass-2"
run "$W/r"; is vm-passes MISSING && ok "vm-passes a missing second pass: MISSING" || bad "vm-passes pass-2: $(line vm-passes)"
fresh; sed -i 's/09=0) \[900s\]/09=1) [900s]/; s/^battery (\(.*\)): PASS/battery (\1): FAIL rc=1/' "$W/r/t19.2/vm200/pass-1/stages.txt"
run "$W/r"; is vm-passes FAIL && ok "vm-passes a red battery: FAIL" || bad "vm-passes battery: $(line vm-passes)"
fresh; for p in vm200/pass-1 vm200/pass-2 vm202/pass-1 vm202/pass-2; do sed -i 's/^battery (setup 00 01 02 03 04 05 06 11 10 09)/battery (setup 00 02)/' "$W/r/t19.2/$p/stages.txt"; done
run "$W/r"; is battery FAIL && ok "battery the battery without the full stage order: FAIL" || bad "battery order: $(line battery)"
fresh; rm -rf "$W/r/t19.2"
run "$W/r"; is battery MISSING && is vm-passes MISSING && ok "vm-passes/battery no t19.2: MISSING" || bad "vm-passes none: $(line battery) $(line vm-passes)"

# --- vm-passes "dos veces seguidas": los dos pass-N de número más alto, consecutivos y ambos en verde ---
# redpages DIR: pone el pass en rojo (pages FAIL=1)
redpages() { sed -i 's/^pages: PASS (RESUMEN: PASS=84 FAIL=0)/pages: FAIL rc=1 (RESUMEN: PASS=83 FAIL=1)/' "$1/stages.txt"; }
fresh
run "$W/r"; is vm-passes PASS && line vm-passes | grep -q 'vm200 passes 1,2' && line vm-passes | grep -q 'vm202 passes 1,2' &&
    ok "vm-passes (a) passes 1,2 green on each VM: PASS naming them" || bad "vm-passes (a): $(line vm-passes)"
fresh; redpages "$W/r/t19.2/vm202/pass-2"
run "$W/r"; [ $rc -eq 1 ] && is vm-passes FAIL && line vm-passes | grep -q 'vm202/pass-2 pages red' &&
    ok "vm-passes (b) pass-1 green, pass-2 red: FAIL" || bad "vm-passes (b): rc=$rc $(line vm-passes)"
fresh; mv "$W/r/t19.2/vm202/pass-2" "$W/r/t19.2/vm202/red-pass-2-queue"; redpages "$W/r/t19.2/vm202/red-pass-2-queue"
stagesrun "$W/r/t19.2/vm202/pass-3"; stagesrun "$W/r/t19.2/vm202/pass-4"
echo "red-pass-2-queue: RED, stage 05 only; renamed so it is not counted" > "$W/r/t19.2/vm202/NOTE.txt"
run "$W/r"; [ $rc -eq 0 ] && is vm-passes PASS && line vm-passes | grep -q 'vm202 passes 3,4' && line vm-passes | grep -q 'vm200 passes 1,2' &&
    ok "vm-passes (c) red pass renamed, passes 3,4 green: PASS naming 3,4" || bad "vm-passes (c): rc=$rc $(line vm-passes)"
fresh; redpages "$W/r/t19.2/vm202/pass-2"; stagesrun "$W/r/t19.2/vm202/pass-3"; stagesrun "$W/r/t19.2/vm202/pass-4"
run "$W/r"; is vm-passes PASS && line vm-passes | grep -q 'vm202 passes 3,4' &&
    ok "vm-passes a red pass-2 kept in between, passes 3,4 green: PASS" || bad "vm-passes red between: $(line vm-passes)"
fresh; rm -rf "$W/r/t19.2/vm202/pass-1" "$W/r/t19.2/vm202/pass-2"; stagesrun "$W/r/t19.2/vm202/pass-3"; stagesrun "$W/r/t19.2/vm202/pass-5"
run "$W/r"; [ $rc -eq 1 ] && is vm-passes FAIL && line vm-passes | grep -q 'vm202 passes 3,5 not consecutive' &&
    ok "vm-passes (d) passes 3 and 5 green, no 4: FAIL (not consecutive)" || bad "vm-passes (d): rc=$rc $(line vm-passes)"
fresh; rm -rf "$W/r/t19.2/vm202/pass-2"
run "$W/r"; [ $rc -eq 1 ] && is vm-passes MISSING && line vm-passes | grep -q 'vm202' &&
    ok "vm-passes (e) only one pass on a VM: MISSING" || bad "vm-passes (e): rc=$rc $(line vm-passes)"
fresh; redpages "$W/r/t19.2/vm202/pass-1"; stagesrun "$W/r/t19.2/vm202/pass-10"; stagesrun "$W/r/t19.2/vm202/pass-9"
run "$W/r"; is vm-passes PASS && line vm-passes | grep -q 'vm202 passes 9,10' &&
    ok "vm-passes pass numbers sort numerically (9,10 over 1,2)" || bad "vm-passes numeric: $(line vm-passes)"

# --- vm-passes / battery: conteos de battery.log por etapa ---------------------------------------
allpasses() { find "$W/r/t19.2" -mindepth 2 -maxdepth 2 -type d -name 'pass-*'; }
fresh
sed -i 's/^RESUMEN PASS=28 FAIL=0 SKIP=0$/RESUMEN PASS=27 FAIL=0 SKIP=0/' "$W/r/t19.2/vm202/pass-2/battery.log"
run "$W/r"; [ $rc -eq 1 ] && is vm-passes FAIL && line vm-passes | grep -q 'vm202/pass-2 battery 05 27/0/0, expected 28/0/0' && is battery PASS &&
    ok "vm-passes stage 05 lost a check (27/0/0, FAIL=0, exit 0): FAIL naming the stage" || bad "vm-passes stage 05 count: rc=$rc $(line vm-passes) $(line battery)"
fresh; while IFS= read -r p; do sed -i 's/^RESUMEN PASS=5 FAIL=0 SKIP=0$/RESUMEN PASS=4 FAIL=0 SKIP=0/' "$p/battery.log"; done < <(allpasses)
run "$W/r"; [ $rc -eq 1 ] && is battery FAIL && is vm-passes FAIL && line vm-passes | grep -q 'battery 02 4/0, expected 5/0' &&
    ok "battery stage 02 4/0 in every pass: battery and vm-passes FAIL" || bad "battery stage 02: rc=$rc $(line battery) $(line vm-passes)"
fresh; sed -i 's/^== T6 RESULT: PASS=187 FAIL=0 SKIP=1$/== T6 RESULT: PASS=186 FAIL=0 SKIP=2/' "$W/r/t19.2/vm200/pass-1/battery.log"
run "$W/r"; is vm-passes FAIL && line vm-passes | grep -q 'vm200/pass-1 battery 11 186/0/2, expected 187/0/1' &&
    ok "vm-passes stage 11 a check turned SKIP: FAIL" || bad "vm-passes stage 11: $(line vm-passes)"
fresh; sed -i '/^RESUMEN PASS=4 FAIL=0 SKIP=0$/d' "$W/r/t19.2/vm200/pass-2/battery.log"
run "$W/r"; is vm-passes FAIL && line vm-passes | grep -q 'vm200/pass-2 battery 10 absent' &&
    ok "vm-passes a stage summary missing from battery.log: FAIL" || bad "vm-passes stage absent: $(line vm-passes)"
fresh; sed -i 's/^== leftovers (must be empty):$/&\nusers\t7901/' "$W/r/t19.2/vm202/pass-1/battery.log"
run "$W/r"; is vm-passes FAIL && line vm-passes | grep -q 'vm202/pass-1 battery 09 leftovers' &&
    ok "vm-passes a GUITEST leftover after 09: FAIL" || bad "vm-passes leftovers: $(line vm-passes)"
fresh; rm "$W/r/t19.2/vm202/pass-1/battery.log"
run "$W/r"; is vm-passes MISSING && line vm-passes | grep -q 'vm202/pass-1/battery.log' && ok "vm-passes no battery.log: MISSING" || bad "vm-passes no battery.log: $(line vm-passes)"
fresh; while IFS= read -r p; do sed -i 's/^RESUMEN PASS=28 FAIL=0 SKIP=0$/RESUMEN PASS=27 FAIL=0 SKIP=0/' "$p/battery.log"; done < <(allpasses)
printf '# one check removed, reason in the handoff\nSTAGE05=27/0/0\n' > "$W/r/expected.env"
run "$W/r"; [ $rc -eq 0 ] && is vm-passes PASS && is battery PASS && ok "vm-passes expected.env STAGE05=27/0/0 (recorded reason): PASS" || bad "vm-passes STAGE05 override: rc=$rc $(line vm-passes)"
fresh; echo 'STAGE05=28' > "$W/r/expected.env"
run "$W/r"; [ $rc -eq 2 ] && grep -q STAGE05 <<<"$out" && ok "a malformed STAGE05: exit 2" || bad "malformed STAGE05: rc=$rc $out"
# todo directorio junto a pass-N, install y deferred* es un intento conservado que NOTE.txt explica
fresh; mkdir -p "$W/r/t19.2/vm202/install" "$W/r/t19.2/vm202/deferred-1"
run "$W/r"; is vm-passes PASS && ok "vm-passes install/ and deferred-1/ need no NOTE.txt" || bad "vm-passes install dirs: $(line vm-passes)"
fresh; stagesrun "$W/r/t19.2/vm202/red-pass-3-asterisk-not-up"
run "$W/r"; [ $rc -eq 1 ] && is vm-passes FAIL && line vm-passes | grep -q 'vm202/red-pass-3-asterisk-not-up not explained in NOTE.txt' &&
    ok "vm-passes a kept red attempt without NOTE.txt: FAIL" || bad "vm-passes no NOTE: rc=$rc $(line vm-passes)"
fresh; stagesrun "$W/r/t19.2/vm202/red-pass-3-asterisk-not-up"; echo "other-dir: explained" > "$W/r/t19.2/vm202/NOTE.txt"
run "$W/r"; is vm-passes FAIL && line vm-passes | grep -q 'red-pass-3-asterisk-not-up not explained' &&
    ok "vm-passes a NOTE.txt that does not name the directory: FAIL" || bad "vm-passes NOTE other: $(line vm-passes)"
fresh; stagesrun "$W/r/t19.2/vm202/red-pass-3-asterisk-not-up"; echo "  01:47 red-pass-3-asterisk-not-up  RED: lab tool race" > "$W/r/t19.2/vm202/NOTE.txt"
run "$W/r"; is vm-passes PASS && ok "vm-passes a kept red attempt named in NOTE.txt: PASS" || bad "vm-passes NOTE named: $(line vm-passes)"

# --- from-zero: la ISO instalada es la de una sola ejecución ---------------------------------
fresh; rm "$W/r/t19.1b/iso-installed.txt"
run "$W/r"; [ $rc -eq 1 ] && is from-zero MISSING && line from-zero | grep -q iso-installed.txt && ok "from-zero no iso-installed.txt: MISSING" || bad "from-zero no iso-installed: rc=$rc $(line from-zero)"
fresh; printf 'sha256 %064d\n' 7 > "$W/r/t19.1b/iso-installed.txt"
run "$W/r"; [ $rc -eq 1 ] && is from-zero FAIL && line from-zero | grep -q 'installed ISO 000000000000 in 0 runs' &&
    ok "from-zero installed ISO in no run's lab-only-SHA256SUMS: FAIL" || bad "from-zero iso none: rc=$rc $(line from-zero)"
fresh; cp "$W/r/t19.1b/run-1/iso/lab-only-SHA256SUMS" "$W/r/t19.1b/run-2/iso/lab-only-SHA256SUMS"
run "$W/r"; is from-zero FAIL && line from-zero | grep -q 'in 2 runs' && ok "from-zero installed ISO listed by both runs: FAIL (exactly one)" || bad "from-zero iso two: $(line from-zero)"
fresh; isoinstalled "$W/r/t19.1b" run-2
run "$W/r"; is from-zero PASS && line from-zero | grep -q 'installed ISO .* = run-2' && ok "from-zero installed ISO of run-2: PASS naming it" || bad "from-zero iso run-2: $(line from-zero)"
fresh; sed -i '/^sha256 /d' "$W/r/t19.1b/iso-installed.txt"
run "$W/r"; is from-zero FAIL && line from-zero | grep -q 'names no sha256' && ok "from-zero iso-installed.txt without sha256: FAIL" || bad "from-zero iso no sha: $(line from-zero)"

# --- deferred-checks (verificaciones diferidas, lab/pve-deferred-checks.sh) -----------------
fresh; rm "$W/r/t19.2/vm200/deferred.txt"
run "$W/r"; [ $rc -eq 1 ] && is deferred-checks MISSING && ok "deferred-checks no deferred.txt: MISSING" || bad "deferred-checks missing: rc=$rc $(line deferred-checks)"
fresh; sed -i 's/^news: PASS.*/news: FAIL (applet took 12.0 s, limit 10 s (hang))/; s/^DEFERRED: PASS.*/DEFERRED: FAIL (news)/' "$W/r/t19.2/vm200/deferred.txt"
run "$W/r"; [ $rc -eq 1 ] && is deferred-checks FAIL && line deferred-checks | grep -q news && ok "deferred-checks a red check: FAIL naming it" || bad "deferred-checks red: $(line deferred-checks)"
fresh; sed -i '/^soap: /d' "$W/r/t19.2/vm200/deferred.txt"
run "$W/r"; is deferred-checks FAIL && line deferred-checks | grep -q soap && ok "deferred-checks a check line absent (summary still PASS): FAIL" || bad "deferred-checks absent: $(line deferred-checks)"
fresh; deferred "$W/r/t19.2/vm200/deferred.txt" 200 84
run "$W/r"; is deferred-checks FAIL && line deferred-checks | grep -q 'modules 84, expected 160' && ok "deferred-checks module pages 84 with 160 expected: FAIL" || bad "deferred-checks count: $(line deferred-checks)"
fresh; deferred "$W/r/t19.2/vm200/deferred.txt" 200 84; echo 'MODULES=84' > "$W/r/expected.env"
run "$W/r"; is deferred-checks PASS && ok "deferred-checks expected.env MODULES=84 (recorded reason): PASS" || bad "deferred-checks override: $(line deferred-checks)"
fresh; deferred "$W/r/t19.2/vm202/deferred.txt" 150
run "$W/r"; is deferred-checks FAIL && line deferred-checks | grep -q 'outside 200-249' && ok "deferred-checks a VMID outside 200-249: FAIL" || bad "deferred-checks vmid: $(line deferred-checks)"
fresh; sed -i 's/^vmid 200 snapshot installed/vmid 200 snapshot none (no rollback)/' "$W/r/t19.2/vm200/deferred.txt"
run "$W/r"; is deferred-checks FAIL && line deferred-checks | grep -q snapshot && ok "deferred-checks a run without the installed snapshot: FAIL" || bad "deferred-checks snapshot: $(line deferred-checks)"
fresh; deferred "$W/r/t19.2/vm202/deferred.txt" 202
run "$W/r"; is deferred-checks PASS && line deferred-checks | grep -q '2 VM' && is vm-passes PASS && ok "deferred-checks both VMs green: PASS (vm-passes unaffected by the files)" || bad "deferred-checks two: $(line deferred-checks) $(line vm-passes)"

# --- offline-egress-upgrade --------------------------------------------------------------------------------
fresh; sed -i '/^UPGRADE: /d' "$W/r/t19.3/upgrade.txt"
run "$W/r"; [ $rc -eq 1 ] && is offline-egress-upgrade FAIL && line offline-egress-upgrade | grep -q 'UPGRADE' && ok "offline-egress-upgrade upgrade.txt without UPGRADE: PASS: FAIL" || bad "offline-egress-upgrade upgrade line: $(line offline-egress-upgrade)"
fresh; sed -i 's/^UPGRADE: PASS/UPGRADE: FAIL (data)/' "$W/r/t19.3/upgrade.txt"
run "$W/r"; is offline-egress-upgrade FAIL && line offline-egress-upgrade | grep -q 'UPGRADE: FAIL (data)' && ok "offline-egress-upgrade a red upgrade: FAIL with its verdict" || bad "offline-egress-upgrade upgrade red: $(line offline-egress-upgrade)"
fresh; sed -i '/^snapshot/d' "$W/r/t19.3/upgrade.txt"
run "$W/r"; is offline-egress-upgrade FAIL && line offline-egress-upgrade | grep -q upgrade.txt && ok "offline-egress-upgrade a result file without its snapshot: FAIL" || bad "offline-egress-upgrade snap: $(line offline-egress-upgrade)"
fresh; sed -i 's/^vmid 203$/vmid 150/' "$W/r/t19.3/egress.txt"
run "$W/r"; is offline-egress-upgrade FAIL && ok "offline-egress-upgrade a VMID outside 200-249: FAIL" || bad "offline-egress-upgrade vmid: $(line offline-egress-upgrade)"
fresh; rm "$W/r/t19.3/egress.txt"
run "$W/r"; is offline-egress-upgrade MISSING && ok "offline-egress-upgrade a missing result file: MISSING" || bad "offline-egress-upgrade missing: $(line offline-egress-upgrade)"

# --- migration --------------------------------------------------------------------------------
fresh; printf 'other' | sha256sum | cut -c1-64 > "$W/r/t19.5/expected-export-digest.txt"
run "$W/r"; [ $rc -eq 1 ] && is migration FAIL && ok "migration another export digest: FAIL" || bad "migration digest: $(line migration)"
fresh; sed -i 's/^result GREEN/result RED/' "$W/r/t19.5/t195-summary.txt"
run "$W/r"; is migration FAIL && ok "migration rehearsal RED: FAIL" || bad "migration red: $(line migration)"
fresh; rm "$W/r/t19.5/expected-export-digest.txt"
run "$W/r"; is migration MISSING && ok "migration no expected digest: MISSING" || bad "migration missing: $(line migration)"

# --- cpu-compat --------------------------------------------------------------------------------
fresh; cp "$W/r/t19.6/lab-host/checks.txt" "$W/r/t19.6/qemu-v1/checks.txt"
run "$W/r"; is cpu-compat FAIL && line cpu-compat | grep -q copied && ok "cpu-compat two rows with the same checks.txt: FAIL (copied)" || bad "cpu-compat copy: $(line cpu-compat)"
fresh; rm -rf "$W/r/t19.6/lab-host" "$W/r/t19.6/lab-qemu64"
run "$W/r"; is cpu-compat FAIL && line cpu-compat | grep -q 'real-hardware' && ok "cpu-compat no lab row: FAIL" || bad "cpu-compat lab: $(line cpu-compat)"
fresh; sed -i 's/^result GREEN/result RED/' "$W/r/t19.6/qemu-v1/summary.txt"
run "$W/r"; is cpu-compat FAIL && ok "cpu-compat a RED row: FAIL" || bad "cpu-compat red: $(line cpu-compat)"
# un trap de kernel "invalid opcode" en cualquier lugar de una fila, distinto de la línea PASS de la verificación
fresh; echo "[  12.3] traps: php-fpm[812] trap invalid opcode ip:7f0 sp:7ff error:0 in libc.so.6" >> "$W/r/t19.6/lab-qemu64/checks.txt"
run "$W/r"; [ $rc -eq 1 ] && is cpu-compat FAIL && line cpu-compat | grep -q "lab-qemu64 'invalid opcode'" &&
    ok "cpu-compat an 'invalid opcode' trap line: FAIL" || bad "cpu-compat opcode: rc=$rc $(line cpu-compat)"
fresh; echo "kernel: invalid opcode: 0000 [#1] PREEMPT SMP" > "$W/r/t19.6/qemu-v1/dmesg.txt"
run "$W/r"; is cpu-compat FAIL && line cpu-compat | grep -q "qemu-v1 'invalid opcode'" && ok "cpu-compat a trap in another file of the row: FAIL" || bad "cpu-compat opcode other file: $(line cpu-compat)"
fresh; sed -i "s/^PASS: no 'invalid opcode' trap in the kernel log$/FAIL: 'invalid opcode' trap in the kernel log/" "$W/r/t19.6/lab-host/checks.txt"
run "$W/r"; is cpu-compat FAIL && ok "cpu-compat the check's own FAIL line: FAIL" || bad "cpu-compat opcode FAIL line: $(line cpu-compat)"

# --- soak --------------------------------------------------------------------------------
fresh; rm -rf "$W/r/t19.7/soak-20261201T000000Z-4242"; soakdir "$W/r/t19.7/soak-20261201T000000Z-4242" 279
run "$W/r"; [ $rc -eq 1 ] && is soak FAIL && line soak | grep -q 279 && ok "soak 279 samples: FAIL" || bad "soak 279: $(line soak)"
fresh; sed -i '$s/\t0$/\t3/' "$W/r/t19.7/soak-20261201T000000Z-4242/soak.tsv"
run "$W/r"; is soak FAIL && ok "soak result.txt says PASS but the TSV fails the rule (re-evaluated): FAIL" || bad "soak recompute: $(line soak)"
fresh; rm -rf "$W/r/t19.7/soak-20261201T000000Z-4242"; soakdir "$W/r/t19.7/soak-20261201T000000Z-4242" 288 10
run "$W/r"; is soak FAIL && line soak | grep -q min_samples && ok "soak a rule with min_samples 10: FAIL" || bad "soak rule: $(line soak)"
fresh; soakdir "$W/r/t19.7/soak-20261202T000000Z" 12 10
run "$W/r"; is soak FAIL && line soak | grep -q 'soak-20261202' && ok "soak the newest soak directory is the one judged" || bad "soak newest: $(line soak)"

# soak.sh, resilience.sh y backup-restore.sh nombran sus directorios <hora UTC>-<pid>
fresh; soakdir "$W/r/t19.7/soak-20261202T000000Z-99" 12 10
run "$W/r"; is soak FAIL && line soak | grep -q 'soak-20261202T000000Z-99' && ok "soak soak-<UTC>-<pid>: the newest is judged" || bad "soak pid name: $(line soak)"
# la evidencia de la casilla soak de la entrega: RESILIENCE: PASS y BACKUP-RESTORE: PASS, el directorio más reciente
fresh; rm -rf "$W/r/t19.7"/resilience-*
run "$W/r"; [ $rc -eq 1 ] && is soak MISSING && line soak | grep -q resilience && ok "soak no resilience run: MISSING" || bad "soak no resilience: rc=$rc $(line soak)"
fresh; rm -rf "$W/r/t19.7"/backup-restore-*
run "$W/r"; [ $rc -eq 1 ] && is soak MISSING && line soak | grep -q backup-restore && ok "soak no backup-restore run: MISSING" || bad "soak no backup-restore: rc=$rc $(line soak)"
fresh; resdir "$W/r/t19.7/resilience-20261202T000000Z-1" FAIL
run "$W/r"; [ $rc -eq 1 ] && is soak FAIL && line soak | grep -q 'RESILIENCE: FAIL' && ok "soak newest resilience run red: FAIL" || bad "soak resilience red: rc=$rc $(line soak)"
fresh; resdir "$W/r/t19.7/resilience-20261130T000000Z-1" FAIL
run "$W/r"; is soak PASS && ok "soak an older red resilience run, newest green: PASS" || bad "soak resilience older: $(line soak)"
fresh; brdir "$W/r/t19.7/backup-restore-20261201T000000Z-4244" FAIL
run "$W/r"; [ $rc -eq 1 ] && is soak FAIL && line soak | grep -q 'BACKUP-RESTORE: FAIL' && ok "soak restore phase red (backup phase PASS): FAIL" || bad "soak br red: rc=$rc $(line soak)"
fresh; sed -i '/^BACKUP-RESTORE:/d' "$W/r/t19.7/backup-restore-20261201T000000Z-4244/summary.txt"
run "$W/r"; is soak FAIL && ok "soak only the prefixed backup-phase PASS line: FAIL" || bad "soak br backup only: $(line soak)"

# --- offline-egress-upgrade: un summary.txt de pve-iso-install.sh que omitió su snapshot no nombra ningún snapshot ----
fresh; sed -i 's/^snapshot installed (powered off)$/snapshot skipped (offline result red; guest left running)/' "$W/r/t19.3/offline.txt"
run "$W/r"; [ $rc -eq 1 ] && is offline-egress-upgrade FAIL && line offline-egress-upgrade | grep -q 'offline.txt names no snapshot' && ok "offline-egress-upgrade 'snapshot skipped (...)': FAIL" || bad "offline-egress-upgrade skipped: rc=$rc $(line offline-egress-upgrade)"

# --- directorios de ejecución enlazados en la raíz (el orquestador puede usar symlink en lugar de copiar) --
fresh; mkdir -p "$W/ext"; rm -rf "$W/ext"/*
for p in vm200/pass-1 vm200/pass-2 vm202/pass-1 vm202/pass-2; do
    mv "$W/r/t19.2/$p" "$W/ext/${p/\//-}"; ln -s "$W/ext/${p/\//-}" "$W/r/t19.2/$p"
done
for x in "$W/r/t19.7"/*; do mv "$x" "$W/ext/"; ln -s "$W/ext/$(basename "$x")" "$x"; done
run "$W/r"; [ $rc -eq 0 ] && is battery PASS && is vm-passes PASS && is soak PASS && ok "symlinked pass and t19.7 directories: read like copies" || bad "symlinks: rc=$rc $(line battery) $(line soak)"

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
run "$W/r"; [ $rc -eq 0 ] && grep -q '^RC-EVIDENCE: PASS' <<<"$out" && line vm-passes | grep -q "from $TAG" &&
    ok "TESTS_REF: every run from the rc tag, tlaniaPBX at its rc-commits commit: PASS" || bad "TESTS_REF green: rc=$rc $out"
fresh; echo "TESTS_REF=$TAG" > "$W/r/expected.env"
run "$W/r"; [ $rc -eq 1 ] && is battery FAIL && is vm-passes FAIL && is deferred-checks FAIL && is offline-egress-upgrade FAIL &&
    line vm-passes | grep -q 'pass-1 names no tests-ref' && line offline-egress-upgrade | grep -q 'egress.txt names no tests-ref' &&
    ok "TESTS_REF: runs without a tests-ref line: FAIL on battery, vm-passes, deferred-checks, offline-egress-upgrade" || bad "TESTS_REF no lines: rc=$rc $out"
fresh; withrefs "$W/r"; sed -i "s/^tests-ref $TAG /tests-ref gui=HEAD,battery=debian13 /" "$W/r/t19.2/vm202/pass-2/stages.txt"
run "$W/r"; [ $rc -eq 1 ] && is vm-passes FAIL && line vm-passes | grep -q "vm202/pass-2 tests-ref gui=HEAD,battery=debian13, expected $TAG" && is battery PASS &&
    ok "TESTS_REF: one pass on the default sources: vm-passes FAIL naming it" || bad "TESTS_REF default pass: rc=$rc $(line vm-passes) $(line battery)"
fresh; withrefs "$W/r"; sed -i "s/ tlaniaPBX $PBXSHA / tlaniaPBX $(printf '%040d' 5) /" "$W/r/t19.2/vm200/pass-1/stages.txt"
run "$W/r"; [ $rc -eq 1 ] && is vm-passes FAIL && line vm-passes | grep -q 'vm200/pass-1 tlaniaPBX 000000000000, rc-commits 000000000000' &&
    ok "TESTS_REF: a battery commit other than rc-commits.tsv's tlaniaPBX: FAIL" || bad "TESTS_REF pbx sha: rc=$rc $(line vm-passes)"
fresh; withrefs "$W/r"; sed -i "s/^tests-ref $TAG /tests-ref debian13 /" "$W/r/t19.3/upgrade.txt"
run "$W/r"; [ $rc -eq 1 ] && is offline-egress-upgrade FAIL && line offline-egress-upgrade | grep -q "upgrade.txt tests-ref debian13, expected $TAG" &&
    ok "TESTS_REF: upgrade.txt from another revision: offline-egress-upgrade FAIL" || bad "TESTS_REF upgrade: rc=$rc $(line offline-egress-upgrade)"
fresh; withrefs "$W/r"; sed -i "2s/^tests-ref $TAG /tests-ref worktree /" "$W/r/t19.2/vm200/deferred.txt"
run "$W/r"; [ $rc -eq 1 ] && is deferred-checks FAIL && line deferred-checks | grep -q "vm200 tests-ref worktree, expected $TAG" &&
    ok "TESTS_REF: deferred checks from the working tree: deferred-checks FAIL" || bad "TESTS_REF deferred: rc=$rc $(line deferred-checks)"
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
