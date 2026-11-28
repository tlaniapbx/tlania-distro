# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# shellcheck shell=bash
# lab/lib/soak.sh: the soak and resilience helpers of T19.7, sourced by lab/soak.sh,
# lab/resilience.sh and tests/install/soak_test.sh. No guest, no network here.
#
#   soak_rule_write FILE KEY=VALUE...   the approval rule, written BEFORE the run starts
#   soak_eval RULE TSV [FACTS]          evaluates the rule on soak.tsv; prints one line per rule
#                                       item and "SOAK: PASS ..." or "SOAK: FAIL (...)"; exit 0 on
#                                       PASS, 1 on FAIL, 2 on a malformed rule, TSV or facts file
#   qmp_exec SOCK COMMAND               one QMP command on QEMU's monitor socket (capabilities
#                                       negotiation first); exit 0 only on a "return" reply
#
# soak.tsv: a header line with SOAK_COLUMNS, then one row per sample (lab/lib/soak-sample.sh).
# Rule keys (all required):
#   min_samples         rows needed (T19.7: >= 280 for the 24 h run, 288 expected at 5 min)
#   baseline_from/_to   the baseline window, seconds after the first sample (24 h: 7200-28800,
#                       hours 2-8)
#   final_window        the final window, the last S seconds of the run (24 h: 21600, 6 h)
#   rss_tolerance_pct   per process: mean RSS of the final window <= baseline mean * (1 + pct/100)
#   max_failed_calls    SIPp FailedCall(C): final_failed_calls of FACTS (SIPp's last dump after
#                       it ended), else the last sample
#   min_ok_calls        SIPp SuccessfulCall(C), final_ok_calls of FACTS, else the last sample
#                       (the generator really ran)
#   max_failed_units    failed systemd units, at every sample
#   max_aa_denials      AppArmor denials since the start, at the last sample
#   max_php_fatal       new "PHP Fatal" lines in the web logs, at the last sample
#   nft_stable          1: the nft ruleset hash is the same at every sample
#   logrotate_required  1: FACTS must say logrotate_ran=1 (logrotate.service ran during the run)
# journal_err and f2b_banned are reported, not judged.
SOAK_COLUMNS="ts epoch asterisk_rss_kb mariadbd_rss_kb phpfpm_rss_kb apache2_rss_kb load1 mem_avail_kb active_calls ok_calls failed_calls journal_err failed_units nft_hash f2b_banned aa_denials php_fatal"
SOAK_RULE_KEYS="min_samples baseline_from baseline_to final_window rss_tolerance_pct max_failed_calls min_ok_calls max_failed_units max_aa_denials max_php_fatal nft_stable logrotate_required"

soak_header() { echo "$SOAK_COLUMNS" | tr ' ' '\t'; }

soak_rule_write() { # FILE KEY=VALUE...: every key of SOAK_RULE_KEYS, whole numbers only
    local f=$1 kv k v; shift
    local -A val=()
    for kv in "$@"; do
        k=${kv%%=*} v=${kv#*=}
        case " $SOAK_RULE_KEYS " in *" $k "*) ;; *) echo "soak_rule_write: unknown key $k" >&2; return 2 ;; esac
        case $v in ''|*[!0-9]*) echo "soak_rule_write: $k must be a whole number" >&2; return 2 ;; esac
        val[$k]=$v
    done
    for k in $SOAK_RULE_KEYS; do
        [ -n "${val[$k]:-}" ] || { echo "soak_rule_write: missing $k" >&2; return 2; }
    done
    [ "${val[baseline_from]}" -lt "${val[baseline_to]}" ] ||
        { echo "soak_rule_write: baseline_from must be below baseline_to" >&2; return 2; }
    {
        echo "# Tlania soak approval rule (T19.7), written $(date -u +%FT%TZ) before the run started."
        echo "# PASS only when all hold: at least ${val[min_samples]} samples in soak.tsv; for asterisk,"
        echo "# mariadbd, php-fpm and apache2 the mean RSS of the last ${val[final_window]} s is at most the mean"
        echo "# of seconds ${val[baseline_from]}-${val[baseline_to]} after the first sample + ${val[rss_tolerance_pct]} %;"
        echo "# SIPp failed calls <= ${val[max_failed_calls]} and successful calls >= ${val[min_ok_calls]};"
        echo "# failed units <= ${val[max_failed_units]} at every sample; AppArmor denials <= ${val[max_aa_denials]};"
        echo "# new PHP fatal errors <= ${val[max_php_fatal]}; nft ruleset unchanged (${val[nft_stable]});"
        echo "# logrotate ran during the run (${val[logrotate_required]}). Evaluated by lab/lib/soak.sh soak_eval."
        for k in $SOAK_RULE_KEYS; do echo "$k=${val[$k]}"; done
    } > "$f"
}

soak_eval() { # RULE TSV [FACTS]
    local rule=$1 tsv=$2 facts=${3:-/dev/null} k
    # shellcheck disable=SC2015  # the || branch runs only when a file is unreadable
    [ -r "$rule" ] && [ -r "$tsv" ] && [ -r "$facts" ] ||
        { echo "soak_eval: unreadable rule, TSV or facts file" >&2; return 2; }
    for k in $SOAK_RULE_KEYS; do
        grep -qE "^$k=[0-9]+$" "$rule" || { echo "soak_eval: rule key $k missing or not a number" >&2; return 2; }
    done
    [ "$(head -n1 "$tsv")" = "$(soak_header)" ] ||
        { echo "soak_eval: $tsv does not start with the soak.tsv header" >&2; return 2; }
    awk -F'\t' -v OFS=' ' '
        FILENAME == ARGV[1] { if ($0 ~ /^[a-z_]+=[0-9]+$/) { split($0, kv, "="); R[kv[1]] = kv[2] + 0 } next }
        FILENAME == ARGV[2] { if ($0 ~ /^[a-z_]+=/) { k = $0; sub(/=.*/, "", k); v = $0; sub(/^[^=]*=/, "", v); F[k] = v } next }
        FNR == 1 { for (i = 1; i <= NF; i++) C[$i] = i; next }
        NF != 17 { bad = 1; badline = FNR; next }
        {
            n++; for (i = 1; i <= NF; i++) V[n, i] = $i
            if (n == 1) t0 = $C["epoch"]
            E[n] = $C["epoch"] - t0
        }
        function num(x) { return x ~ /^[0-9]+(\.[0-9]+)?$/ }
        function item(name, ok, detail) {
            printf "rule %s: %s %s\n", name, (ok ? "PASS" : "FAIL"), detail
            if (!ok) failed = failed (failed ? " " : "") name
        }
        END {
            if (bad) { printf "soak_eval: line %d of the TSV does not have 17 fields\n", badline > "/dev/stderr"; exit 2 }
            item("samples", n >= R["min_samples"], sprintf("(%d samples, need >= %d)", n, R["min_samples"]))
            if (n == 0) { printf "SOAK: FAIL (%s)\n", failed; exit 1 }
            last = E[n]; split("asterisk_rss_kb mariadbd_rss_kb phpfpm_rss_kb apache2_rss_kb", P, " ")
            for (p = 1; p <= 4; p++) {
                c = C[P[p]]; bs = bn = fs = fn = 0; nonnum = 0
                for (i = 1; i <= n; i++) {
                    if (!num(V[i, c])) { nonnum = 1; continue }
                    if (E[i] >= R["baseline_from"] && E[i] < R["baseline_to"]) { bs += V[i, c]; bn++ }
                    if (E[i] >= last - R["final_window"]) { fs += V[i, c]; fn++ }
                }
                name = P[p]; sub(/_kb$/, "", name)
                if (nonnum || !bn || !fn) {
                    item(name, 0, sprintf("(no usable samples: baseline %d, final %d, non-numeric %d)", bn, fn, nonnum))
                    continue
                }
                lim = bs / bn * (1 + R["rss_tolerance_pct"] / 100)
                item(name, fs / fn <= lim, sprintf("(baseline mean %.0f kB over %d, final mean %.0f kB over %d, limit %.0f kB)", bs / bn, bn, fs / fn, fn, lim))
            }
            # the final counts of the generator (FACTS, after SIPp ended) win over the last periodic dump
            f = ("final_failed_calls" in F) ? F["final_failed_calls"] : V[n, C["failed_calls"]]
            o = ("final_ok_calls" in F) ? F["final_ok_calls"] : V[n, C["ok_calls"]]
            item("failed_calls", num(f) && f <= R["max_failed_calls"], sprintf("(%s, max %d)", f, R["max_failed_calls"]))
            item("ok_calls", num(o) && o >= R["min_ok_calls"], sprintf("(%s, min %d)", o, R["min_ok_calls"]))
            worst = 0; nu = 0
            for (i = 1; i <= n; i++) { u = V[i, C["failed_units"]]; if (!num(u)) nu = 1; else if (u > worst) worst = u }
            item("failed_units", !nu && worst <= R["max_failed_units"], sprintf("(worst %d%s, max %d)", worst, (nu ? ", NA seen" : ""), R["max_failed_units"]))
            a = V[n, C["aa_denials"]]
            item("aa_denials", num(a) && a <= R["max_aa_denials"], sprintf("(%s, max %d)", a, R["max_aa_denials"]))
            ph = V[n, C["php_fatal"]]
            item("php_fatal", num(ph) && ph <= R["max_php_fatal"], sprintf("(%s, max %d)", ph, R["max_php_fatal"]))
            if (R["nft_stable"]) {
                h = V[1, C["nft_hash"]]; same = (h != "NA")
                for (i = 2; i <= n; i++) if (V[i, C["nft_hash"]] != h) same = 0
                item("nft_stable", same, sprintf("(first %s, last %s)", h, V[n, C["nft_hash"]]))
            }
            if (R["logrotate_required"])
                item("logrotate", F["logrotate_ran"] == "1", sprintf("(logrotate_ran=%s)", (("logrotate_ran" in F) ? F["logrotate_ran"] : "unknown")))
            printf "info journal_err %s, f2b_banned first %s last %s, run %d s\n", V[n, C["journal_err"]], V[1, C["f2b_banned"]], V[n, C["f2b_banned"]], last
            if (failed) { printf "SOAK: FAIL (%s)\n", failed; exit 1 }
            printf "SOAK: PASS (%d samples over %d s)\n", n, last
        }' "$rule" "$facts" "$tsv"
}

qmp_exec() { # SOCK COMMAND: exit 0 only when QEMU answers the command with "return"
    local sock=$1 cmd=$2 reply
    [ -S "$sock" ] || { echo "qmp_exec: no QMP socket at $sock" >&2; return 2; }
    case $cmd in ''|*[!a-z_-]*) echo "qmp_exec: bad command name" >&2; return 2 ;; esac
    reply=$({ printf '{"execute":"qmp_capabilities"}\n{"execute":"%s"}\n' "$cmd"; sleep 1; } |
        timeout 15 socat -t 5 - "UNIX-CONNECT:$sock" 2>&1) || true
    # the greeting, then one "return" per command; an "error" reply is a failure
    if [ "$(grep -o '"return"' <<< "$reply" | wc -l)" -ge 2 ] && ! grep -q '"error"' <<< "$reply"; then
        return 0
    fi
    echo "qmp_exec: $cmd failed: $(tr -s '\n' ' ' <<< "$reply" | cut -c1-300)" >&2
    return 1
}
