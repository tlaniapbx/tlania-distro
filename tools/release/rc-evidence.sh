#!/usr/bin/env bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# rc-evidence.sh: one line per phase-19 "Verificar" line of the release candidate, read from the
# run directories the rc rows left behind (T19.8 verifier handoff,
# docs/release/verify-rc-handoff.md). Reads local files only: no network, no guest, no lab.
#
#   tools/release/rc-evidence.sh ROOT [--tag TAG]
#
# ROOT is the evidence root of the rc (layout in docs/release/verify-rc-handoff.md):
#   t19.1/verify.tsv, t19.1/rc-commits.tsv      T19.1   22 rows, same tag, rc-commits commit, CI success
#   t19.1b/run-1/, t19.1b/run-2/                T19.1b  from-zero results: run.status complete,
#                                                       same sources.tsv and package list,
#                                                       compare-rc.tsv/compare-rc.rc clean twice
#   t19.1b/iso-installed.txt                    T19.1b  its "sha256 H" is in the iso/lab-only-SHA256SUMS
#                                                       of exactly one run (the ISO the rows installed)
#   t19.2/<vm>/pass-N/ (N = 1, 2, ...)          T19.2a  battery "setup 00 01 02 03 04 05 06 11 10 09" green
#                                               T19.2   >= 2 VMs; per VM the two highest-numbered pass-N,
#                                                       consecutive (N-1, N), both: pages, func-a, func-b,
#                                                       battery PASS with FAIL=0 and the expected counts,
#                                                       battery.log per stage (02 03 04 05 06 11 10) at
#                                                       the expected counts and no 09 leftover
#                                                       (a red attempt kept as red-pass-N-<why>/ is ignored;
#                                                       every directory but pass-N, install and deferred*
#                                                       must be named in t19.2/<vm>/NOTE.txt)
#   t19.2/<vm>/deferred.txt                     T19.2d  box "Verificaciones diferidas heredadas de la Fase 3":
#                                                       >= 1 summary of lab/pve-deferred-checks.sh, each
#                                                       "vmid N" (200-249) "snapshot installed", the five
#                                                       checks PASS, modules = MODULES, "DEFERRED: PASS"
#   t19.3/offline.txt, egress.txt, upgrade.txt  T19.3   each names "vmid N" (200-249) and "snapshot NAME";
#                                                       upgrade.txt (lab/pve-apt-upgrade.sh) ends "UPGRADE: PASS"
#   t19.4/result.txt                            T19.4   "result: ..." and "mapping-vms: 1" (non-gating, D33)
#   t19.5/t195-summary.txt, expected-export-digest.txt
#                                               T19.5   PASS export-identity with that digest, result GREEN
#   t19.6/<row>/summary.txt, checks.txt         T19.6   >= 1 lab row ("vmid ..."), >= 1 local QEMU row,
#                                                       every row GREEN, no two rows with the same checks.txt,
#                                                       no "invalid opcode" line in a row's files other than
#                                                       the check's "PASS: no 'invalid opcode' ..." line
#   t19.7/soak-<UTC>-<pid>/ (the newest)        T19.7   >= 280 samples, rule min_samples >= 280, result.txt
#                                                       "SOAK: PASS" and soak_eval (lab/lib/soak.sh) re-run PASS;
#   t19.7/resilience-<UTC>-<pid>/summary.txt,           box evidence, newest directory of each:
#   t19.7/backup-restore-<UTC>-<pid>/summary.txt        "RESILIENCE: PASS", "BACKUP-RESTORE: PASS"
# Run directories may be copies or symbolic links to the original run directories.
# Expected counts: ROOT/expected.env may set PAGES, FUNCA, FUNCB (defaults 84, 363, 459, the
# "Números esperados" table) and MODULES (default 160, the module pages of T3.2); func A is 363 since FX-25/27 and FX-84 (reason in docs/release/verify-rc-handoff.md,
# "Expected numbers"); any other difference needs its written reason there. The battery.log stage
# counts are STAGE02=5/0 STAGE03=3/0 STAGE04=2/0 STAGE05=28/0/0 STAGE06=13/0 STAGE11=187/0/1
# STAGE10=4/0 (PASS/FAIL[/SKIP]; SKIP is judged only when given), also overridable there.
# ROOT/expected.env may also set TESTS_REF (the rc tag): then every run that took suites from git
# (t19.2 pass stages.txt, t19.2 deferred.txt, t19.3 egress.txt and upgrade.txt) must carry a
# "tests-ref TESTS_REF ..." line (lab/qemu-iso-stages.sh --tests-ref, lab/pve-deferred-checks.sh
# --tests-ref), and each commit it names for tlaniaPBX, tlania-distro or tlania-security must be
# that repository's commit in t19.1/rc-commits.tsv when that file has a row for it; T19.2a counts
# only passes that satisfy it. Without TESTS_REF those lines are not judged.
# Output: "T19.x: PASS|FAIL|MISSING (detail)" per Verify line (and the T19.2d box) in plan order, then
# "RC-EVIDENCE: PASS" or "RC-EVIDENCE: FAIL (rows)". MISSING = an input file is absent; FAIL =
# present and wrong. Exit 0 when every gating row is PASS (T19.4 never gates), 1 otherwise,
# 2 usage.
set -uo pipefail
here=$(cd "$(dirname "$0")" && pwd)
distro=$(cd "$here/../.." && pwd)
usage() { sed -n '2,56p' "$0" | sed 's/^# \{0,1\}//'; }
root="" tag=tlania-0.1.0-alpha.3-rc1
while [ $# -gt 0 ]; do
    case $1 in
        -h|--help) usage; exit 0 ;;
        --tag) [ $# -ge 2 ] || { usage >&2; exit 2; }; tag=$2; shift 2 ;;
        -*) echo "rc-evidence: unknown option $1" >&2; exit 2 ;;
        *) [ -z "$root" ] || { echo "rc-evidence: one ROOT only" >&2; exit 2; }; root=$1; shift ;;
    esac
done
[ -n "$root" ] || { usage >&2; exit 2; }
[ -d "$root" ] || { echo "rc-evidence: $root is not a directory" >&2; exit 2; }

PAGES=84 FUNCA=363 FUNCB=459 MODULES=160 TESTS_REF=""
# shellcheck disable=SC2034  # read through ${!w} in battery_bad
STAGE02=5/0 STAGE03=3/0 STAGE04=2/0 STAGE05=28/0/0 STAGE06=13/0 STAGE11=187/0/1 STAGE10=4/0
if [ -f "$root/expected.env" ]; then
    while IFS='=' read -r k v; do
        case $k in
            PAGES|FUNCA|FUNCB|MODULES) [[ $v =~ ^[0-9]+$ ]] && printf -v "$k" '%s' "$v" ;;
            STAGE02|STAGE03|STAGE04|STAGE05|STAGE06|STAGE11|STAGE10)
                [[ $v =~ ^[0-9]+/[0-9]+(/[0-9]+)?$ ]] ||
                    { echo "rc-evidence: expected.env: bad $k '$v' (PASS/FAIL[/SKIP])" >&2; exit 2; }
                printf -v "$k" '%s' "$v" ;;
            TESTS_REF)
                { [[ $v =~ ^[A-Za-z0-9][A-Za-z0-9._/+-]*$ ]] && [[ $v != *..* ]]; } ||
                    { echo "rc-evidence: expected.env: bad TESTS_REF '$v'" >&2; exit 2; }
                TESTS_REF=$v ;;
        esac
    done < "$root/expected.env"
fi
# tests_ref_bad FILE LABEL: empty when TESTS_REF is unset or FILE's last tests-ref line names it
# (and, per repository with a row in t19.1/rc-commits.tsv, that row's commit); else the problem
tests_ref_bad() {
    local l ref repo want got c=$root/t19.1/rc-commits.tsv bad=""
    [ -n "$TESTS_REF" ] || return 0
    l=$(grep -a '^tests-ref ' "$1" 2>/dev/null | tail -n1)
    [ -n "$l" ] || { echo "$2 names no tests-ref"; return; }
    ref=$(awk '{ print $2 }' <<<"$l")
    [ "$ref" = "$TESTS_REF" ] || { echo "$2 tests-ref $ref, expected $TESTS_REF"; return; }
    [ -f "$c" ] || return 0
    for repo in tlania-distro tlaniaPBX tlania-security; do
        want=$(awk -F'\t' -v r="$repo" '$1 == r { print $3; exit }' "$c")
        [ -n "$want" ] || continue
        got=$(awk -v r="$repo" '{ for (i = 3; i < NF; i++) if ($i == r) { print $(i + 1); exit } }' <<<"$l")
        # a repository the line does not name (deferred.txt names tlania-distro only) is not judged
        [ -z "$got" ] || [ "$got" = "$want" ] || bad="$bad$2 $repo ${got:0:12}, rc-commits ${want:0:12}; "
    done
    [ -z "$bad" ] || echo "${bad%; }"
}
BATTERY="setup 00 01 02 03 04 05 06 11 10 09"
failed_rows=""
# verdict ROW STATUS DETAIL [nongating]
verdict() {
    if [ "${4:-}" = nongating ]; then echo "$1: $2 ($3; non-gating, D33)"; return; fi
    echo "$1: $2 ($3)"
    [ "$2" = PASS ] || failed_rows="$failed_rows${failed_rows:+, }$1"
}

# --- T19.1 ------------------------------------------------------------------------------------
row_t191() {
    local v=$root/t19.1/verify.tsv c=$root/t19.1/rc-commits.tsv bad n
    # shellcheck disable=SC2015  # C must run when either test fails
    [ -f "$v" ] && [ -f "$c" ] || { verdict T19.1 MISSING "t19.1/verify.tsv or t19.1/rc-commits.tsv"; return; }
    n=$(awk -F'\t' 'NR > 1 && $1 != "" && $1 !~ /^#/' "$v" | wc -l)
    bad=$(awk -F'\t' -v tag="$tag" '
        FNR == 1 { next }
        FILENAME == ARGV[1] { if ($1 != "" && $1 !~ /^#/) want[$1] = $3; next }
        $1 == "" || $1 ~ /^#/ { next }
        { seen[$1] = 1
          if ($2 != tag) printf "%s tag %s; ", $1, $2
          else if (!($1 in want)) printf "%s not in rc-commits.tsv; ", $1
          else if ($3 != want[$1]) printf "%s at %s, rc-commits %s; ", $1, substr($3, 1, 12), substr(want[$1], 1, 12)
          if ($4 != "success") printf "%s CI %s; ", $1, ($4 == "" ? "none" : $4) }
        END { for (r in want) if (!(r in seen)) printf "%s absent; ", r }' "$c" "$v")
    if [ "$n" != 22 ]; then verdict T19.1 FAIL "$n rows, 22 expected${bad:+; ${bad%; }}"
    elif [ -n "$bad" ]; then verdict T19.1 FAIL "${bad%; }"
    else verdict T19.1 PASS "22 repositories at $tag = lab/rc-commits.tsv, CI success"; fi
}

# --- T19.1b -----------------------------------------------------------------------------------
row_t191b() {
    local b=$root/t19.1b r f bad="" iso in n=0
    [ -f "$b/iso-installed.txt" ] || { verdict T19.1b MISSING "t19.1b/iso-installed.txt"; return; }
    for r in run-1 run-2; do
        for f in run.status sources.tsv compare-rc.tsv compare-rc.rc; do
            [ -f "$b/$r/$f" ] || { verdict T19.1b MISSING "t19.1b/$r/$f"; return; }
        done
    done
    for r in run-1 run-2; do
        [ "$(head -n1 "$b/$r/run.status")" = complete ] || bad="$bad$r run.status $(head -n1 "$b/$r/run.status"); "
        [ "$(tr -d '[:space:]' < "$b/$r/compare-rc.rc")" = 0 ] || bad="$bad$r compare-rc.sh exit $(tr -d '[:space:]' < "$b/$r/compare-rc.rc"); "
        f=$(awk -F'\t' 'NR > 1 && $5 != "same" && $5 != "explained" { printf "%s %s, ", $1, $5 }' "$b/$r/compare-rc.tsv")
        [ -z "$f" ] || bad="$bad$r compare-rc ${f%, }; "
        [ "$(awk 'NR > 1' "$b/$r/compare-rc.tsv" | wc -l)" -gt 0 ] || bad="$bad$r compare-rc.tsv has no package; "
    done
    cmp -s "$b/run-1/sources.tsv" "$b/run-2/sources.tsv" || bad="${bad}sources.tsv differ between runs; "
    # the ISO the rc rows installed is the ISO of exactly one of the two runs
    iso=$(awk '$1 == "sha256" { print $2; exit }' "$b/iso-installed.txt") in=""
    if [ -z "$iso" ]; then bad="${bad}iso-installed.txt names no sha256; "
    else
        for r in run-1 run-2; do
            awk -v h="$iso" '$1 == h { f = 1 } END { exit !f }' "$b/$r/iso/lab-only-SHA256SUMS" 2>/dev/null && in="$in $r" n=$((n + 1))
        done
        [ "$n" -eq 1 ] || bad="${bad}installed ISO ${iso:0:12} in $n runs' iso/lab-only-SHA256SUMS, exactly 1 expected; "
    fi
    cmp -s <(cut -f1-3 "$b/run-1/compare-rc.tsv") <(cut -f1-3 "$b/run-2/compare-rc.tsv") ||
        bad="${bad}package list differs between runs; "
    if [ -n "$bad" ]; then verdict T19.1b FAIL "${bad%; }"
    else verdict T19.1b PASS "two complete runs, same sources.tsv and package list, compare-rc.sh 0 twice; installed ISO ${iso:0:12} =${in}"; fi
}

# --- T19.2 / T19.2a ---------------------------------------------------------------------------
# suite_line FILE NAME: the stages.txt line of a suite
suite_line() { grep -aE "^$2: " "$1" | tail -n1; }
# count LINE: PASS=n of its RESUMEN; fails0 LINE: true when it says FAIL=0 and is a PASS line
count() { sed -nE 's/.*RESUMEN: PASS=([0-9]+).*/\1/p' <<<"$1"; }
green() { [[ $1 == *": PASS ("* ]] && [[ $1 == *"FAIL=0"* ]]; }
battery_ok() { # STAGES_FILE: the full battery in the plan's order, PASS, every stage 0
    local l
    l=$(grep -aF "battery ($BATTERY): " "$1" | tail -n1)
    [[ $l == "battery ($BATTERY): PASS ("* ]] && ! grep -qE '(setup|[0-9]{2})=[1-9]' <<<"$l"
}
# battery_bad BATTERY_LOG [LABEL]: empty when every stage summary of vm.sh's battery.log has the
# expected counts and 09 left nothing; else the problems. Stages 02 03 04 05 06 10 print
# "RESUMEN PASS=p FAIL=f SKIP=s" in run order, 11 prints "== T6 RESULT: PASS=p FAIL=f SKIP=s",
# 09 lists its leftovers after "== leftovers (must be empty):" (only the outrt count "0")
battery_bad() {
    local f=$1 L=${2:+$2 } i st w got bad="" left
    local -a sums
    mapfile -t sums < <(sed -nE 's|^RESUMEN PASS=([0-9]+) FAIL=([0-9]+) SKIP=([0-9]+)$|\1/\2/\3|p' "$f")
    i=0
    for st in 02 03 04 05 06 11 10; do
        w=STAGE$st w=${!w}
        if [ "$st" = 11 ]; then
            got=$(sed -nE 's|^== T6 RESULT: PASS=([0-9]+) FAIL=([0-9]+) SKIP=([0-9]+)$|\1/\2/\3|p' "$f" | tail -n1)
        else got=${sums[$i]:-} i=$((i + 1)); fi
        # judge SKIP only when the expected value names it
        [[ $w == */*/* ]] || got=${got%/*}
        if [ -z "$got" ]; then bad="$bad${L}battery $st absent; "
        elif [ "$got" != "$w" ]; then bad="$bad${L}battery $st $got, expected $w; "; fi
    done
    [ "${#sums[@]}" -le 6 ] || bad="$bad${L}battery ${#sums[@]} RESUMEN lines, 6 expected; "
    if ! grep -qx '== leftovers (must be empty):' "$f"; then bad="$bad${L}battery 09 leftovers list absent; "
    else
        left=$(awk '/^== leftovers \(must be empty\):$/ { p = 1; next } p && /^== / { p = 0 } p && NF && $0 != "0"' "$f")
        [ -z "$left" ] || bad="$bad${L}battery 09 leftovers $(wc -l <<<"$left"): $(head -n1 <<<"$left" | tr '\t' ' ' | cut -c1-60); "
    fi
    [ -z "$bad" ] || echo "${bad%; }"
}
passes() { # the pass directories under t19.2, one per line
    find -L "$root/t19.2" -mindepth 2 -maxdepth 2 -type d -name 'pass-*' 2>/dev/null | sort
}
row_t192a() {
    local p n=0
    # shellcheck disable=SC2015  # C must run when either test fails
    [ -d "$root/t19.2" ] && [ -n "$(passes)" ] || { verdict T19.2a MISSING "no t19.2/<vm>/pass-N"; return; }
    while IFS= read -r p; do
        [ -f "$p/stages.txt" ] && battery_ok "$p/stages.txt" && [ -z "$(tests_ref_bad "$p/stages.txt" x)" ] &&
            [ -f "$p/battery.log" ] && [ -z "$(battery_bad "$p/battery.log")" ] && n=$((n + 1))
    done < <(passes)
    if [ "$n" -gt 0 ]; then verdict T19.2a PASS "battery '$BATTERY' green in $n pass(es)${TESTS_REF:+ from $TESTS_REF}"
    else verdict T19.2a FAIL "no pass with the battery '$BATTERY' green${TESTS_REF:+ from $TESTS_REF}"; fi
}
# last_two VMDIR: "A B", the two highest N of VMDIR/pass-N (N an integer; other names such as
# red-pass-2-<reason>/ are kept red attempts and ignored), or fewer numbers when there are fewer
last_two() {
    find -L "$1" -mindepth 1 -maxdepth 1 -type d -name 'pass-*' 2>/dev/null |
        sed -nE 's|.*/pass-([0-9]+)$|\1|p' | sort -n | tail -n2 | tr '\n' ' ' | sed 's/ $//'
}
row_t192() {
    local vm v p f l c k s t a b bad="" nvm=0 rel used="" sel
    [ -d "$root/t19.2" ] || { verdict T19.2 MISSING "no t19.2"; return; }
    for vm in "$root"/t19.2/*/; do
        [ -d "$vm" ] || continue
        nvm=$((nvm + 1)) v=$(basename "$vm") sel=$(last_two "$vm")
        read -r a b <<<"$sel"
        [ -n "${b:-}" ] || { verdict T19.2 MISSING "t19.2/$v has ${a:+only pass-$a}${a:-no pass-N}, two consecutive passes needed"; return; }
        for p in "pass-$a" "pass-$b"; do
            for f in stages.txt battery.log; do
                [ -f "$vm$p/$f" ] || { verdict T19.2 MISSING "t19.2/$v/$p/$f"; return; }
            done
        done
    done
    [ "$nvm" -gt 0 ] || { verdict T19.2 MISSING "no t19.2/<vm>"; return; }
    # "dos veces seguidas": per VM the two highest-numbered pass-N, consecutive and both green
    for vm in "$root"/t19.2/*/; do
        v=$(basename "$vm")
        read -r a b <<<"$(last_two "$vm")"
        used="$used${used:+; }$v passes $((10#$a)),$((10#$b))"
        [ $((10#$b)) -eq $((10#$a + 1)) ] || bad="$bad$v passes $((10#$a)),$((10#$b)) not consecutive; "
        for p in "pass-$a" "pass-$b"; do
            f=$vm$p/stages.txt rel=$v/$p
            for s in pages:PAGES func-a:FUNCA func-b:FUNCB; do
                l=$(suite_line "$f" "${s%%:*}")
                c=$(count "$l") k=${s#*:}
                if [ -z "$l" ]; then bad="$bad$rel ${s%%:*} absent; "
                elif ! green "$l"; then bad="$bad$rel ${s%%:*} red; "
                elif [ "$c" != "${!k}" ]; then bad="$bad$rel ${s%%:*} $c, expected ${!k}; "
                fi
            done
            battery_ok "$f" || bad="$bad$rel battery red or not '$BATTERY'; "
            t=$(battery_bad "$vm$p/battery.log" "$rel"); [ -z "$t" ] || bad="$bad$t; "
            t=$(tests_ref_bad "$f" "$rel"); [ -z "$t" ] || bad="$bad$t; "
        done
    done
    # a kept attempt (red-pass-N-<why>/ ...) is evidence too: NOTE.txt says why it is not counted
    for vm in "$root"/t19.2/*/; do
        v=$(basename "$vm")
        for p in "$vm"*/; do
            [ -d "$p" ] || continue
            p=$(basename "$p")
            [[ $p =~ ^pass-[0-9]+$ || $p == install || $p == deferred* ]] && continue
            tr -s ' \t()`"'"'"',;:/' '\n' < "$vm/NOTE.txt" 2>/dev/null | grep -qxF "$p" ||
                bad="$bad$v/$p not explained in NOTE.txt; "
        done
    done
    [ "$nvm" -ge 2 ] || bad="${bad}$nvm VM, 2 expected (attended and unattended); "
    if [ -n "$bad" ]; then verdict T19.2 FAIL "${bad%; } [$used]"
    else verdict T19.2 PASS "$nvm VMs x 2 consecutive passes ($used): pages $PAGES, func-a $FUNCA, func-b $FUNCB, battery, FAIL=0${TESTS_REF:+, every suite from $TESTS_REF}"; fi
}

# --- T19.2d: the deferred Phase 3 checks (lab/pve-deferred-checks.sh summary per VM) ------------
row_t192d() {
    local f vm v c l t bad="" n=0
    for f in "$root"/t19.2/*/deferred.txt; do
        [ -f "$f" ] || continue
        n=$((n + 1)) vm=$(basename "$(dirname "$f")")
        v=$(sed -nE '1s/^vmid ([0-9]+) .*/\1/p' "$f")
        if [ -z "$v" ]; then bad="$bad$vm names no VMID; "
        elif [ "$v" -lt 200 ] || [ "$v" -gt 249 ]; then bad="$bad$vm VMID $v outside 200-249; "; fi
        head -n1 "$f" | grep -qE '^vmid [0-9]+ snapshot installed ' || bad="$bad$vm not run from the snapshot installed; "
        for c in modules news sipsettings geoip soap; do
            l=$(grep -aE "^$c: " "$f" | tail -n1)
            if [ -z "$l" ]; then bad="$bad$vm $c absent; "
            elif [[ $l != "$c: PASS ("* ]]; then bad="$bad$vm $l; "; fi
        done
        c=$(sed -nE 's/^modules: PASS \(RESUMEN: PASS=([0-9]+) FAIL=0\)$/\1/p' "$f" | tail -n1)
        [ -z "$c" ] || [ "$c" = "$MODULES" ] || bad="$bad$vm modules $c, expected $MODULES; "
        l=$(grep -a '^DEFERRED: ' "$f" | tail -n1)
        [[ $l == "DEFERRED: PASS"* ]] || bad="$bad$vm ${l:-has no DEFERRED line}; "
        t=$(tests_ref_bad "$f" "$vm"); [ -z "$t" ] || bad="$bad$t; "
    done
    [ "$n" -gt 0 ] || { verdict T19.2d MISSING "no t19.2/<vm>/deferred.txt"; return; }
    if [ -n "$bad" ]; then verdict T19.2d FAIL "${bad%; }"
    else verdict T19.2d PASS "$n VM(s): modules $MODULES, news, sipsettings, geoip, soap PASS from the snapshot installed"; fi
}

# --- T19.3 ------------------------------------------------------------------------------------
row_t193() {
    local f v l t bad=""
    for f in offline egress upgrade; do
        [ -f "$root/t19.3/$f.txt" ] || { verdict T19.3 MISSING "t19.3/$f.txt"; return; }
    done
    for f in offline egress upgrade; do
        v=$(sed -nE 's/^vmid ([0-9]+)( .*)?$/\1/p' "$root/t19.3/$f.txt" | head -n1)
        if [ -z "$v" ]; then bad="$bad$f.txt names no VMID; "
        elif [ "$v" -lt 200 ] || [ "$v" -gt 249 ]; then bad="$bad$f.txt VMID $v outside 200-249; "; fi
        # pve-iso-install.sh writes "snapshot skipped (reason)" when it took none
        grep -E '^snapshot [A-Za-z0-9_-]+' "$root/t19.3/$f.txt" | grep -qv '^snapshot skipped' ||
            bad="$bad$f.txt names no snapshot; "
    done
    for f in egress upgrade; do
        t=$(tests_ref_bad "$root/t19.3/$f.txt" "$f.txt"); [ -z "$t" ] || bad="$bad$t; "
    done
    l=$(grep -a '^UPGRADE: ' "$root/t19.3/upgrade.txt" | tail -n1)
    [[ $l == "UPGRADE: PASS"* ]] || bad="${bad}upgrade.txt ${l:-has no UPGRADE line}; "
    if [ -n "$bad" ]; then verdict T19.3 FAIL "${bad%; }"
    else verdict T19.3 PASS "offline.txt, egress.txt, upgrade.txt each name a VMID and a snapshot; UPGRADE: PASS"; fi
}

# --- T19.4 (non-gating) -----------------------------------------------------------------------
row_t194() {
    local f=$root/t19.4/result.txt r m
    [ -f "$f" ] || { verdict T19.4 MISSING "t19.4/result.txt" nongating; return; }
    r=$(sed -n 's/^result: //p' "$f" | head -n1); m=$(sed -n 's/^mapping-vms: //p' "$f" | head -n1)
    if [ -n "$r" ] && [ "$m" = 1 ]; then verdict T19.4 PASS "result: $r; mapping on 1 VM" nongating
    else verdict T19.4 FAIL "result '${r:-none}', mapping-vms '${m:-none}' (1 expected)" nongating; fi
}

# --- T19.5 ------------------------------------------------------------------------------------
row_t195() {
    local s=$root/t19.5/t195-summary.txt e=$root/t19.5/expected-export-digest.txt want got bad=""
    # shellcheck disable=SC2015  # C must run when either test fails
    [ -f "$s" ] && [ -f "$e" ] || { verdict T19.5 MISSING "t19.5/t195-summary.txt or t19.5/expected-export-digest.txt"; return; }
    want=$(grep -oE '[0-9a-f]{64}' "$e" | head -n1)
    got=$(sed -nE 's/^PASS export-identity: sha256\(SHA256SUMS\)=([0-9a-f]{64}).*/\1/p' "$s" | head -n1)
    [ -n "$want" ] || bad="${bad}no digest in expected-export-digest.txt; "
    if [ -z "$got" ]; then bad="${bad}no PASS export-identity line; "
    elif [ "$got" != "$want" ]; then bad="${bad}export digest ${got:0:12}, T18.5 ${want:0:12}; "; fi
    [ "$(tail -n1 "$s")" = "result GREEN" ] || bad="${bad}rehearsal $(tail -n1 "$s"); "
    if [ -n "$bad" ]; then verdict T19.5 FAIL "${bad%; }"
    else verdict T19.5 PASS "export digest ${got:0:12}... = T18.5, result GREEN"; fi
}

# --- T19.6 ------------------------------------------------------------------------------------
row_t196() {
    local r first lab=0 qemu=0 n=0 bad="" dup op
    [ -d "$root/t19.6" ] || { verdict T19.6 MISSING "no t19.6"; return; }
    for r in "$root"/t19.6/*/; do
        [ -d "$r" ] || continue
        # shellcheck disable=SC2015  # C must run when either test fails
        [ -f "$r/summary.txt" ] && [ -f "$r/checks.txt" ] || { verdict T19.6 MISSING "t19.6/$(basename "$r")/summary.txt or checks.txt"; return; }
        n=$((n + 1))
        first=$(head -n1 "$r/summary.txt")
        case $first in vmid\ *) lab=$((lab + 1)) ;; local\ qemu\ *) qemu=$((qemu + 1)) ;;
            *) bad="$bad$(basename "$r") neither lab nor local QEMU ($first); " ;; esac
        grep -qx 'result GREEN' "$r/summary.txt" || bad="$bad$(basename "$r") not GREEN; "
        # a CPU-level trap anywhere in the row; the guest check's own PASS line names it too
        op=$(grep -rIh 'invalid opcode' "$r" 2>/dev/null | grep -v "^PASS: no 'invalid opcode'" | head -n1)
        [ -z "$op" ] || bad="$bad$(basename "$r") 'invalid opcode': $(cut -c1-80 <<<"$op"); "
    done
    [ "$n" -gt 0 ] || { verdict T19.6 MISSING "no t19.6/<row>"; return; }
    [ "$lab" -gt 0 ] || bad="${bad}no real-hardware (lab) row; "
    [ "$qemu" -gt 0 ] || bad="${bad}no emulated (local QEMU) row; "
    dup=$(for r in "$root"/t19.6/*/; do printf '%s %s\n' "$(sha256sum < "$r/checks.txt" | cut -c1-64)" "$(basename "$r")"; done |
        sort | awk '$1 == p { printf "%s=%s ", q, $2 } { p = $1; q = $2 }')
    [ -z "$dup" ] || bad="${bad}copied checks.txt: ${dup% }; "
    if [ -n "$bad" ]; then verdict T19.6 FAIL "${bad%; }"
    else verdict T19.6 PASS "$lab lab row(s), $qemu QEMU row(s), all GREEN, no copied row"; fi
}

# --- T19.7 ------------------------------------------------------------------------------------
newest() { # DIR PREFIX: the newest DIR/PREFIX-<UTC>[-<pid>] directory (copy or symlink)
    find -L "$1" -mindepth 1 -maxdepth 1 -type d -name "$2-*" 2>/dev/null | sort | tail -n1
}
row_t197() {
    local s f n ms bad="" ev rs br l
    s=$(newest "$root/t19.7" soak)
    [ -n "$s" ] || { verdict T19.7 MISSING "no t19.7/soak-<time>"; return; }
    for f in rule.txt soak.tsv facts.txt result.txt; do
        [ -f "$s/$f" ] || { verdict T19.7 MISSING "t19.7/$(basename "$s")/$f"; return; }
    done
    rs=$(newest "$root/t19.7" resilience) br=$(newest "$root/t19.7" backup-restore)
    # shellcheck disable=SC2015  # C must run when either test fails
    [ -n "$rs" ] && [ -f "$rs/summary.txt" ] || { verdict T19.7 MISSING "no t19.7/resilience-<time>/summary.txt"; return; }
    # shellcheck disable=SC2015  # C must run when either test fails
    [ -n "$br" ] && [ -f "$br/summary.txt" ] || { verdict T19.7 MISSING "no t19.7/backup-restore-<time>/summary.txt"; return; }
    n=$(( $(wc -l < "$s/soak.tsv") - 1 ))
    ms=$(sed -nE 's/^min_samples=([0-9]+)$/\1/p' "$s/rule.txt" | head -n1)
    [ "$n" -ge 280 ] || bad="$bad$n samples, >= 280 needed; "
    [ "${ms:-0}" -ge 280 ] || bad="${bad}rule min_samples ${ms:-none}, >= 280 needed; "
    grep -q '^SOAK: PASS' "$s/result.txt" || bad="${bad}result.txt $(grep -m1 '^SOAK:' "$s/result.txt" || echo 'has no SOAK line'); "
    # shellcheck source=lab/lib/soak.sh
    ev=$( . "$distro/lab/lib/soak.sh" && soak_eval "$s/rule.txt" "$s/soak.tsv" "$s/facts.txt" 2>&1 | tail -n1)
    [[ $ev == "SOAK: PASS"* ]] || bad="${bad}soak_eval re-run: $ev; "
    # the last unprefixed verdict line ("backup phase: ..." lines are the copied backup summary)
    l=$(grep -a '^RESILIENCE: ' "$rs/summary.txt" | tail -n1)
    [[ $l == "RESILIENCE: PASS"* ]] || bad="$bad$(basename "$rs") ${l:-has no RESILIENCE line}; "
    l=$(grep -a '^BACKUP-RESTORE: ' "$br/summary.txt" | tail -n1)
    [[ $l == "BACKUP-RESTORE: PASS"* ]] || bad="$bad$(basename "$br") ${l:-has no BACKUP-RESTORE line}; "
    if [ -n "$bad" ]; then verdict T19.7 FAIL "$(basename "$s"): ${bad%; }"
    else verdict T19.7 PASS "$(basename "$s"): $n samples, rule re-evaluated by soak_eval: ${ev#SOAK: }; RESILIENCE: PASS, BACKUP-RESTORE: PASS"; fi
}

row_t191; row_t191b; row_t192a; row_t192; row_t192d; row_t193; row_t194; row_t195; row_t196; row_t197
if [ -z "$failed_rows" ]; then echo "RC-EVIDENCE: PASS"; exit 0; fi
echo "RC-EVIDENCE: FAIL ($failed_rows)"
exit 1
