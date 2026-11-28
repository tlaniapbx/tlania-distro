#!/usr/bin/env bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# Soak a Tlania guest installed by lab/qemu-iso-install.sh with a low-rate SIPp call generator
# and sample it every few minutes (T19.7; local QEMU replaces the Proxmox lab, L163).
#
#   lab/soak.sh --run-dir DIR --ssh-port N [--duration S] [--interval S] [--period MS]
#               [--caller EXT] [--dial NUMBER] [--min-samples N] [--baseline FROM-TO]
#               [--final-window S] [--rss-tolerance PCT] [--logrotate yes|no] [--no-provision]
#               [--print-rule]
#
# DIR is the run directory of lab/iso-answers.sh + lab/qemu-iso-install.sh (id_ed25519, root.pw,
# media/firstboot.answers), the guest running with SSH on 127.0.0.1:N and a route out (install
# it with --stages "checks battery" --battery "setup 00 01": the battery's setup stage builds
# SIPp on the guest with apt-get). Steps:
#   1 provision  lab/qemu-iso-stages.sh --stages battery --battery "setup 00 01": the
#                real-server battery of tlaniaPBX builds SIPp (setup), checks the server (00)
#                and creates the GUITEST extensions 7901-7903, 7905-7907 through the GUI (01);
#                both are idempotent. --no-provision skips it (the guest must already have them)
#   2 rule       DIR/soak-<UTC time>/rule.txt, the approval rule, written BEFORE the generator
#                starts (lab/lib/soak.sh soak_rule_write; its keys and their meaning are there)
#   3 generator  SIPp on the guest itself, the battery's binary, scenario (uac_call.xml) and
#                digest credentials (lib.sh xmlfor): GUITEST --caller (default 7903) dials
#                --dial (default *43, the echo test) once every --period ms (default 10000), each
#                call answered, held 4 s and hung up; never a trunk, never the PSTN (PSTN=0)
#   4 samples    lab/lib/soak-sample.sh every --interval s (default 300), the first at once, into
#                soak.tsv (columns: SOAK_COLUMNS in lab/lib/soak.sh); a sample that cannot be
#                taken (SSH down) is logged in soak.log and missing from soak.tsv
#   5 verdict    after --duration s (default 86400): the generator is stopped, facts.txt
#                (logrotate_ran) written, soak_eval prints one line per rule item and
#                "SOAK: PASS ..." or "SOAK: FAIL (...)" into result.txt
# Rule defaults scale with --duration so a short smoke uses the same proportions as the 24 h
# run: baseline from duration/12 to duration/3 (hours 2-8 of 24), final window duration/4
# (the last 6 h), samples duration/interval minus 1/36 of it (280 of 288 at 24 h / 5 min),
# tolerance 10 %, failed calls 0, successful calls >= 90 % of duration/period, failed units 0,
# AppArmor denials 0, new PHP fatal errors 0, nft ruleset unchanged, logrotate required when
# --duration >= 86400 (--logrotate yes|no overrides).
# --print-rule prints the rule a run with these options would write and exits, contacting no guest
# (--run-dir and --ssh-port are not needed then).
# Why the generator runs on the guest: QEMU's user-mode NIC forwards single TCP ports, not SIP
# with RTP, and the host allows two Tlania guests at a time; on the guest SIPp reaches Asterisk on
# 127.0.0.1:5060 exactly as the battery does. Its own RSS is not counted (only asterisk,
# mariadbd, php-fpm and apache2 are).
# Exit 0 on SOAK: PASS, 1 on FAIL or a broken run, 2 on bad options.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
# shellcheck source=lab/lib/soak.sh
. "$here/lib/soak.sh"
usage() { sed -n '2,/^set -euo/p' "$0" | sed '$d; s/^# \{0,1\}//'; }
[ $# -ge 1 ] || { usage >&2; exit 2; }
run="" port="" duration=86400 interval=300 period=10000 caller=7903 dial='*43' minsamples=""
baseline="" final="" tol=10 logrotate="" provision=1 printrule=0
while [ $# -gt 0 ]; do
    case $1 in
        -h|--help) usage; exit 0 ;;
        --run-dir) run=$2; shift 2 ;;
        --ssh-port) port=$2; shift 2 ;;
        --duration) duration=$2; shift 2 ;;
        --interval) interval=$2; shift 2 ;;
        --period) period=$2; shift 2 ;;
        --caller) caller=$2; shift 2 ;;
        --dial) dial=$2; shift 2 ;;
        --min-samples) minsamples=$2; shift 2 ;;
        --baseline) baseline=$2; shift 2 ;;
        --final-window) final=$2; shift 2 ;;
        --rss-tolerance) tol=$2; shift 2 ;;
        --logrotate) logrotate=$2; shift 2 ;;
        --no-provision) provision=0; shift ;;
        --print-rule) printrule=1; shift ;;
        *) echo "unknown option: $1" >&2; exit 2 ;;
    esac
done
bad() { echo "soak: $*" >&2; exit 2; }
# --print-rule contacts no guest, so it needs no --ssh-port (a given one is still checked)
portarg=("$port")
if [ "$printrule" = 1 ] && [ -z "$port" ]; then portarg=(); fi
for n in "${portarg[@]}" "$duration" "$interval" "$period" "$tol" ${minsamples:+"$minsamples"} ${final:+"$final"}; do
    case $n in ''|*[!0-9]*) bad "--ssh-port, --duration, --interval, --period, --rss-tolerance, --min-samples and --final-window take whole numbers" ;; esac
done
if ! { [ "$interval" -gt 0 ] && [ "$period" -gt 0 ] && [ "$duration" -ge "$interval" ]; }; then
    bad "--interval and --period must be > 0 and --duration >= --interval"
fi
# GUITEST extensions only (01_extensions.sh); 7904 is the lab's physical phone, never used
case $caller in 7901|7902|7903|7905|7907) ;; *) bad "--caller must be a GUITEST extension made by the battery: 7901 7902 7903 7905 7907" ;; esac
case $dial in ''|*[!0-9*#]*) bad "--dial takes digits, * and # only" ;; esac
# a number that leaves the PBX (outbound route, trunk) is refused: internal 79xx and feature codes only
case $dial in \**|79[0-9][0-9]) ;; *) bad "--dial must be a feature code (*NN) or a GUITEST extension (79NN): no trunk, no PSTN" ;; esac
[ "$dial" != 7904 ] || bad "--dial 7904 is the lab's physical phone"
if [ -n "$baseline" ]; then
    case $baseline in *[!0-9-]*|-*|*-|*-*-*|'') bad "--baseline FROM-TO in seconds" ;; *-*) ;; *) bad "--baseline FROM-TO in seconds" ;; esac
    bfrom=${baseline%-*} bto=${baseline#*-}
else
    bfrom=$((duration / 12)) bto=$((duration / 3))
fi
[ -n "$final" ] || final=$((duration / 4))
if [ -z "$minsamples" ]; then n=$((duration / interval)); minsamples=$((n - n / 36)); fi
case $logrotate in
    yes) lr=1 ;; no) lr=0 ;; '') lr=$([ "$duration" -ge 86400 ] && echo 1 || echo 0) ;; *) bad "--logrotate yes|no" ;;
esac
calls=$((duration * 1000 / period))
write_rule() { # FILE
    soak_rule_write "$1" min_samples="$minsamples" baseline_from="$bfrom" baseline_to="$bto" \
        final_window="$final" rss_tolerance_pct="$tol" max_failed_calls=0 min_ok_calls=$((calls * 9 / 10)) \
        max_failed_units=0 max_aa_denials=0 max_php_fatal=0 nft_stable=1 logrotate_required="$lr" || exit 2
}
if [ "$printrule" = 1 ]; then write_rule /dev/stdout; exit 0; fi
{ [ -d "$run" ] && [ -r "$run/id_ed25519" ] && [ -r "$run/root.pw" ] && [ -r "$run/media/firstboot.answers" ]; } ||
    bad "--run-dir DIR from lab/iso-answers.sh is required"
run=$(cd "$run" && pwd)
die() { echo "soak: $*" >&2; exit 1; }
log() { printf '[%s] %s\n' "$(date +%T)" "$*" | tee -a "$out/soak.log"; }
sshopts=(-F none -i "$run/id_ed25519" -p "$port" -o UserKnownHostsFile="$run/known_hosts"
      -o StrictHostKeyChecking=accept-new -o ConnectTimeout=10 -o BatchMode=yes -o LogLevel=ERROR)
sshc=(ssh "${sshopts[@]}" root@127.0.0.1)   # stdin to the guest
sshn=(ssh -n "${sshopts[@]}" root@127.0.0.1) # no stdin
"${sshn[@]}" true || die "no SSH as root on 127.0.0.1:$port"
out=$run/soak-$(date -u +%Y%m%dT%H%M%SZ)-$$
mkdir -m 700 "$out"
T45=/root/tlania-install/t45 W=/root/tlania-install/t45/w

# 1 provision
if [ "$provision" = 1 ]; then
    log "provision: battery setup 00 01 (SIPp, GUITEST extensions)"
    "$here/qemu-iso-stages.sh" --run-dir "$run" --ssh-port "$port" --stages battery --battery "setup 00 01" \
        > "$out/provision.log" 2>&1 || die "provisioning failed: $(tail -3 "$out/provision.log" | tr '\n' ' ')"
fi
"${sshn[@]}" "test -x $T45/sipp-3.7.3/sipp && grep -q '^$caller=' $T45/secrets && test -r $T45/xml/uac_call.xml" ||
    die "the guest has no battery SIPp, secret of $caller or uac_call.xml in $T45 (run without --no-provision)"

# 2 rule, before anything starts
write_rule "$out/rule.txt"
log "rule written: $out/rule.txt"
start=$("${sshn[@]}" 'date +%s')
fbase=$("${sshn[@]}" 'cat /var/log/tlania-php/error.log /var/log/php*-fpm.log /var/log/apache2/error.log /var/log/asterisk/tlaniapbx.log 2>/dev/null | grep -c "PHP Fatal" || true')
printf 'start_epoch=%s\nphp_fatal_base=%s\nduration=%s\ninterval=%s\nperiod_ms=%s\ncaller=%s\ndial=%s\ncalls=%s\n' \
    "$start" "$fbase" "$duration" "$interval" "$period" "$caller" "$dial" "$calls" > "$out/run.txt"

# 3 generator: one SIPp, -r 1 -rp PERIOD, -m CALLS, stats every 60 s into soak_stat.csv
# SIPp -bg exits non-zero even when it started: the child's PID from "Background mode - PID=[N]"
# goes to soak_gen.pid and must be a live SIPp writing soak_stat.csv
stop_gen() { # let SIPp end its last call (-m), kill that PID only while it is still the generator,
    # then hang up any call of --caller left open (a killed UAC never sends BYE and Echo() never ends)
    "${sshn[@]}" "p=\$(cat $W/soak_gen.pid 2>/dev/null) || p=0
        for i in \$(seq 1 30); do grep -qa soak_stat /proc/\$p/cmdline 2>/dev/null || break; sleep 1; done
        ! grep -qa soak_stat /proc/\$p/cmdline 2>/dev/null || { kill \$p; sleep 2; }
        for c in \$(asterisk -rx 'core show channels concise' | cut -d! -f1 | grep '^PJSIP/$caller-'); do
            asterisk -rx \"channel request hangup \$c\" > /dev/null; done; true" 2>/dev/null || true
}
trap 'stop_gen; log "interrupted"; exit 1' INT TERM HUP
"${sshn[@]}" "cd $T45 && . ./lib.sh && rm -f \$W/soak_stat.csv \$W/soak.err \$W/soak_gen.pid &&
    x=\$(xmlfor uac_call.xml $caller) && cd \$W || exit 1
    \$SIPP -sf \$x -i 127.0.0.1 -p 27590 -mp 32000 -s '$dial' -key caller $caller -r 1 -rp $period \
        -m $calls -timeout $((duration + 300))s -trace_stat -stf \$W/soak_stat.csv -fd 60 \
        -trace_err -error_file \$W/soak.err -bg \$PBX > \$W/soak_gen.log 2>&1
    p=\$(sed -n 's/.*Background mode - PID=\\[\\([0-9]*\\)\\].*/\\1/p' \$W/soak_gen.log) && [ -n \"\$p\" ] &&
        sleep 2 && grep -qa soak_stat /proc/\$p/cmdline && echo \$p > \$W/soak_gen.pid" ||
    die "the SIPp generator did not start: $("${sshn[@]}" "tail -3 $W/soak_gen.log" 2>&1 | tr '\n' ' ')"
log "generator: $caller dials $dial every ${period} ms, $calls calls"

# 4 samples
soak_header > "$out/soak.tsv"
i=0
while :; do
    if row=$(timeout 120 "${sshc[@]}" bash -s "$start" "$W/soak_stat.csv" "$fbase" < "$here/lib/soak-sample.sh" 2>>"$out/soak.log"); then
        printf '%s\n' "$row" >> "$out/soak.tsv"
    else
        log "sample $i: no sample (ssh rc $?)"
    fi
    i=$((i + 1))
    next=$((start + i * interval))
    [ "$next" -le $((start + duration)) ] || break
    now=$("${sshn[@]}" 'date +%s' 2>/dev/null || date +%s)
    [ "$next" -le "$now" ] || sleep $((next - now))
done

# 5 verdict
stop_gen
trap - INT TERM HUP
"${sshn[@]}" "cat $W/soak_stat.csv" > "$out/sipp-stat.csv" 2>/dev/null || true
"${sshn[@]}" "cat $W/soak.err" > "$out/sipp-errors.txt" 2>/dev/null || true
# SIPp's final counts (its last dump, written when it ended): facts.txt, judged instead of the last sample
awk -F';' 'NR == 1 { for (i = 1; i <= NF; i++) { if ($i == "SuccessfulCall(C)") s = i; if ($i == "FailedCall(C)") f = i } next }
    s && f { ok = $s; bad = $f } END { if (s && f) printf "final_ok_calls=%d\nfinal_failed_calls=%d\n", ok, bad }' \
    "$out/sipp-stat.csv" > "$out/facts-calls.txt" 2>/dev/null || true
# logrotate ran during the soak: the last start of logrotate.service (the daily timer) after START
lts=$("${sshn[@]}" 'systemctl show -p ExecMainStartTimestamp --value logrotate.service' 2>/dev/null || true)
lrep=0
case $lts in ''|n/a) ;; *[!A-Za-z0-9\ :+-]*) ;; *) lrep=$("${sshn[@]}" "date -d '$lts' +%s" 2>/dev/null || echo 0) ;; esac
echo "logrotate_ran=$([ "${lrep:-0}" -ge "$start" ] && echo 1 || echo 0)" > "$out/facts.txt"
echo "logrotate_last_start=${lts:-never}" >> "$out/facts.txt"
cat "$out/facts-calls.txt" >> "$out/facts.txt" 2>/dev/null || true
"${sshn[@]}" "grep -E 'ERROR|FATAL' /var/log/asterisk/tlaniapbx.log 2>/dev/null | tail -20" > "$out/tlaniapbx-errors.txt" || true
set +e
soak_eval "$out/rule.txt" "$out/soak.tsv" "$out/facts.txt" > "$out/result.txt" 2>&1
rc=$?
set -e
cat "$out/result.txt"
echo "run: $out"
[ "$rc" = 0 ]
