#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# shellcheck disable=SC2015,SC2016  # ok/bad always return 0; literal $ in stand-in scripts and greps
# soak_test.sh: el arnés de soak y resiliencia (lab/soak.sh, lab/resilience.sh,
# lab/lib/soak.sh, lab/lib/soak-sample.sh) con sustitutos, sin invitado.
#   bash tests/install/soak_test.sh
# 1. soak.sh y resilience.sh imprimen su uso con --help; soak.sh rechaza, antes de cualquier SSH, un
#    llamante que no es una extensión GUITEST (7904, 1000), un número que sale de la PBX (5550100)
#    y un directorio de ejecución faltante;
# 2. --print-rule: los valores por omisión de 24 h son la regla (280 muestras, horas 2-8 contra las
#    últimas 6 h, 10 %, 0 llamadas fallidas, logrotate requerido), un smoke de 30 min los escala (6 muestras);
# 3. formato de muestreo: soak-sample.sh con sustitutos de ps, asterisk, journalctl, systemctl, nft y
#    fail2ban-client imprime una fila de 17 campos separados por tabulador en el orden de SOAK_COLUMNS: RSS
#    suma por proceso (una consola "asterisk -rx" no se cuenta), el último
#    SuccessfulCall(C)/FailedCall(C) de SIPp, nuevos fatales de PHP sobre la base, denegaciones de AppArmor; un
#    fail2ban faltante da NA, un archivo de estadísticas de SIPp faltante da 0 llamadas;
# 4. regla de aprobación: soak_eval sobre TSV de fixture generados pasa una ejecución plana y falla, nombrando el
#    elemento, un crecimiento de RSS sobre la tolerancia (y pasa un crecimiento menor), una llamada fallida, un
#    conjunto de reglas nft cambiado, una unidad fallida, un hecho logrotate faltante cuando se requiere; 279 muestras fallan
#    y 280 pasan la regla >= 280; una fila sin 17 campos, un TSV sin el encabezado y una regla
#    sin llave son errores (exit 2), nunca un veredicto; soak_rule_write rechaza una llave faltante;
# 5. soak.sh de extremo a extremo con un ssh sustituto (2 s, intervalo de 1 s): rule.txt existe antes de que
#    inicie el generador, soak.tsv recibe el encabezado y 3 filas, result.txt termina en "SOAK: PASS";
# 6. QMP: qmp_exec envía qmp_capabilities y luego system_reset a UNIX-CONNECT:<socket>, exit 0 con
#    "return", 1 con una respuesta "error", 2 con un nombre de comando incorrecto o un socket faltante;
#    resilience.sh --resets 1 con ssh y socat sustitutos llama system_reset en DIR/qmp.sock,
#    ve el nuevo boot id y termina en "RESILIENCE: PASS"; un invitado ocupado (llamadas activas) nunca se reinicia.
# Necesita bash, python3 (un archivo de socket UNIX real). Sin root, sin red, sin QEMU.
set -u
d=$(cd "$(dirname "$0")/../.." && pwd)
pass=0 failed=0
ok()  { pass=$((pass + 1)); echo "ok   - $*"; }
bad() { failed=$((failed + 1)); echo "FAIL - $*"; }
t=$(mktemp -d); trap 'rm -rf "$t"' EXIT
# shellcheck source=lab/lib/soak.sh
. "$d/lab/lib/soak.sh"

# 1. uso y rechazos
for s in lab/soak.sh lab/resilience.sh; do
    if out=$(bash "$d/$s" --help 2>&1) && [ -n "$out" ]; then ok "$s --help"; else bad "$s --help"; fi
done
mkdir -m 700 "$t/run" "$t/run/media"
: > "$t/run/id_ed25519"; : > "$t/run/root.pw"; : > "$t/run/admin.pw"; : > "$t/run/media/firstboot.answers"
mkdir "$t/nossh"; printf '#!/bin/sh\necho called >> %s/ssh-called\nexit 1\n' "$t" > "$t/nossh/ssh"; chmod +x "$t/nossh/ssh"
refuse() { # LABEL PATTERN args...
    local l=$1 pat=$2 out rc; shift 2
    out=$(PATH="$t/nossh:$PATH" bash "$d/lab/soak.sh" "$@" 2>&1); rc=$?
    if [ "$rc" = 2 ] && grep -q -- "$pat" <<< "$out" && [ ! -e "$t/ssh-called" ]; then ok "$l"
    else bad "$l (rc $rc: $out)"; fi
}
refuse "soak: caller 7904 refused" "GUITEST" --run-dir "$t/run" --ssh-port 1 --caller 7904
refuse "soak: caller 1000 refused" "GUITEST" --run-dir "$t/run" --ssh-port 1 --caller 1000
refuse "soak: outside number refused" "no trunk" --run-dir "$t/run" --ssh-port 1 --dial 5550100
refuse "soak: missing run dir" "run-dir" --run-dir "$t/none" --ssh-port 1
refuse "soak: guest run without --ssh-port refused" "ssh-port" --run-dir "$t/run"
refuse "soak: non-numeric --ssh-port refused" "ssh-port" --run-dir "$t/run" --ssh-port x

# 2. la regla impresa
rule24=$(bash "$d/lab/soak.sh" --run-dir "$t/run" --ssh-port 1 --print-rule 2>&1)
for kv in min_samples=280 baseline_from=7200 baseline_to=28800 final_window=21600 rss_tolerance_pct=10 \
          max_failed_calls=0 min_ok_calls=7776 max_aa_denials=0 nft_stable=1 logrotate_required=1; do
    grep -qx "$kv" <<< "$rule24" && ok "24 h rule: $kv" || bad "24 h rule: $kv missing ($rule24)"
done
rule30=$(bash "$d/lab/soak.sh" --run-dir "$t/run" --ssh-port 1 --duration 1800 --print-rule 2>&1)
for kv in min_samples=6 baseline_from=150 baseline_to=600 final_window=450 logrotate_required=0; do
    grep -qx "$kv" <<< "$rule30" && ok "30 min rule: $kv" || bad "30 min rule: $kv missing ($rule30)"
done
# --print-rule no necesita opción de invitado: la misma regla (las líneas de comentario llevan la hora) sin --run-dir y --ssh-port
keys() { grep -v '^#' <<< "$1"; }
rulebare=$(PATH="$t/nossh:$PATH" bash "$d/lab/soak.sh" --print-rule 2>&1); rc=$?
[ "$rc" = 0 ] && [ "$(keys "$rulebare")" = "$(keys "$rule24")" ] && [ -n "$(keys "$rule24")" ] && ok "--print-rule alone: rc 0, same rule" ||
    bad "--print-rule alone (rc $rc: $rulebare)"
rulebare30=$(PATH="$t/nossh:$PATH" bash "$d/lab/soak.sh" --duration 1800 --print-rule 2>&1); rc=$?
[ "$rc" = 0 ] && [ "$(keys "$rulebare30")" = "$(keys "$rule30")" ] && [ -n "$(keys "$rule30")" ] && ok "--print-rule --duration 1800 alone: same rule" ||
    bad "--print-rule --duration 1800 alone (rc $rc: $rulebare30)"
[ ! -e "$t/ssh-called" ] && ok "--print-rule contacts no guest" || bad "--print-rule called ssh"

# 3. formato de muestreo
st=$t/stubs; mkdir -p "$st" "$t/proc"
printf '0.42 0.30 0.20 1/300 1234\n' > "$t/proc/loadavg"
printf 'MemTotal:        4000000 kB\nMemAvailable:    2500000 kB\n' > "$t/proc/meminfo"
cat > "$st/ps" <<'EOF'
#!/bin/sh
printf '%s\n' 'asterisk 100000 /usr/sbin/asterisk -f -U asterisk' 'asterisk 9000 asterisk -rx core show channels' \
  'mariadbd 200000 /usr/sbin/mariadbd' 'php-fpm8.4 30000 php-fpm: master process' 'php-fpm8.4 20000 php-fpm: pool tlania' \
  'apache2 15000 /usr/sbin/apache2 -k start' 'apache2 5000 /usr/sbin/apache2 -k start' 'sshd 7000 sshd'
EOF
cat > "$st/asterisk" <<'EOF'
#!/bin/sh
printf '0 active channels\n1 active call\n12 calls processed\n'
EOF
cat > "$st/journalctl" <<'EOF'
#!/bin/sh
case " $* " in
  *" -k "*) printf '%s\n' 'audit: apparmor="DENIED" operation="open"' 'kernel: other' 'audit: apparmor="DENIED" x' ;;
  *) printf 'err one\nerr two\nerr three\n' ;;
esac
EOF
printf '#!/bin/sh\n[ "$1" = list-units ] && exit 0\nexit 1\n' > "$st/systemctl"
printf '#!/bin/sh\necho "table inet filter { }"\n' > "$st/nft"
cat > "$st/fail2ban-client" <<'EOF'
#!/bin/sh
if [ $# = 1 ]; then printf 'Status\n|- Number of jail:\t2\n`- Jail list:\tsshd, asterisk\n'
else printf 'Status for the jail: %s\n   |- Currently banned:\t%s\n' "$2" "$([ "$2" = sshd ] && echo 2 || echo 1)"; fi
EOF
chmod +x "$st"/*
printf 'StartTime;LastResetTime;SuccessfulCall(P);SuccessfulCall(C);FailedCall(P);FailedCall(C)\n' > "$t/stat.csv"
printf 'a;b;3;3;0;0\na;b;2;41;1;1\n' >> "$t/stat.csv"
printf 'PHP Fatal error: one\nPHP Fatal error: two\nPHP Warning: x\nPHP Fatal error: three\n' > "$t/web.log"
row=$(PATH="$st:$PATH" SOAK_PROC=$t/proc SOAK_WEBLOGS=$t/web.log bash "$d/lab/lib/soak-sample.sh" 1700000000 "$t/stat.csv" 1)
nf=$(awk -F'\t' '{print NF}' <<< "$row")
[ "$nf" = 17 ] && [ "$(soak_header | awk -F'\t' '{print NF}')" = 17 ] && ok "sample: 17 fields, as the header" || bad "sample fields $nf: $row"
want="asterisk_rss_kb=100000 mariadbd_rss_kb=200000 phpfpm_rss_kb=50000 apache2_rss_kb=20000 load1=0.42 mem_avail_kb=2500000 active_calls=1 ok_calls=41 failed_calls=1 journal_err=3 failed_units=0 f2b_banned=3 aa_denials=2 php_fatal=2"
got=$(paste <(soak_header | tr '\t' '\n') <(tr '\t' '\n' <<< "$row") | awk -F'\t' '{print $1 "=" $2}')
for kv in $want; do grep -qx "$kv" <<< "$got" && ok "sample $kv" || bad "sample $kv ($(tr '\n' ' ' <<< "$got"))"; done
grep -qE '^nft_hash=[0-9a-f]{16}$' <<< "$got" && ok "sample nft_hash is 16 hex digits" || bad "sample nft_hash ($got)"
grep -qE '^epoch=[0-9]+$' <<< "$got" && grep -qE '^ts=[0-9-]+T[0-9:]+Z$' <<< "$got" && ok "sample ts and epoch" || bad "sample ts/epoch"
rm "$st/fail2ban-client"
row2=$(PATH="$st:$PATH" SOAK_PROC=$t/proc SOAK_WEBLOGS=$t/web.log bash "$d/lab/lib/soak-sample.sh" 1700000000 "$t/none.csv" 0)
got2=$(paste <(soak_header | tr '\t' '\n') <(tr '\t' '\n' <<< "$row2") | awk -F'\t' '{print $1 "=" $2}')
{ grep -qx f2b_banned=NA <<< "$got2" && grep -qx ok_calls=0 <<< "$got2" && grep -qx failed_calls=0 <<< "$got2" &&
  [ "$(awk -F'\t' '{print NF}' <<< "$row2")" = 17 ]; } && ok "sample: no fail2ban = NA, no stat file = 0 calls, still 17 fields" || bad "sample degraded: $row2"

# 4. regla de aprobación sobre fixtures generados
mkrule() { # FILE [KEY=VALUE overrides]
    local f=$1; shift
    soak_rule_write "$f" min_samples=280 baseline_from=7200 baseline_to=28800 final_window=21600 rss_tolerance_pct=10 \
        max_failed_calls=0 min_ok_calls=7776 max_failed_units=0 max_aa_denials=0 max_php_fatal=0 nft_stable=1 \
        logrotate_required=0 "$@"
}
mktsv() { # FILE ROWS [awk overrides on the last row / per row via GROW, FAILCALL, NFT, UNIT]
    soak_header > "$1"
    awk -v n="$2" -v grow="${GROW:-0}" -v failcall="${FAILCALL:-0}" -v nft="${NFT:-}" -v unit="${UNIT:-0}" 'BEGIN {
        for (i = 0; i < n; i++) {
            e = 1800000000 + i * 300
            ast = 100000 + (i * 300 >= 64800 ? grow : 0)
            h = (nft != "" && i == n - 1) ? nft : "0123456789abcdef"
            u = (unit && i == int(n / 2)) ? 1 : 0
            printf "2027-01-01T00:00:00Z\t%d\t%d\t200000\t50000\t20000\t0.10\t2500000\t0\t%d\t%d\t0\t%d\t%s\t0\t0\t0\n",
                e, ast, i * 30, (i == n - 1 ? failcall : 0), u, h
        } }' >> "$1"
}
mkrule "$t/rule"
ev() { soak_eval "$@" > "$t/ev.out" 2>&1; echo $?; }
mktsv "$t/flat.tsv" 288
[ "$(ev "$t/rule" "$t/flat.tsv")" = 0 ] && grep -q '^SOAK: PASS (288 samples over 86100 s)' "$t/ev.out" && ok "flat 24 h run passes" || bad "flat run: $(cat "$t/ev.out")"
GROW=15000 mktsv "$t/grow.tsv" 288
[ "$(ev "$t/rule" "$t/grow.tsv")" = 1 ] && grep -q '^rule asterisk_rss: FAIL' "$t/ev.out" && grep -q '^SOAK: FAIL (asterisk_rss)' "$t/ev.out" &&
    ok "asterisk RSS +15 % in the last 6 h fails" || bad "growth: $(cat "$t/ev.out")"
GROW=9000 mktsv "$t/grow9.tsv" 288
[ "$(ev "$t/rule" "$t/grow9.tsv")" = 0 ] && ok "asterisk RSS +9 % passes (tolerance 10 %)" || bad "growth 9: $(cat "$t/ev.out")"
mktsv "$t/s279.tsv" 279; mktsv "$t/s280.tsv" 280
[ "$(ev "$t/rule" "$t/s279.tsv")" = 1 ] && grep -q '^rule samples: FAIL (279 samples, need >= 280)' "$t/ev.out" && ok "279 samples fail" || bad "279: $(cat "$t/ev.out")"
[ "$(ev "$t/rule" "$t/s280.tsv")" = 0 ] && ok "280 samples pass" || bad "280: $(cat "$t/ev.out")"
FAILCALL=1 mktsv "$t/fc.tsv" 288
[ "$(ev "$t/rule" "$t/fc.tsv")" = 1 ] && grep -q 'SOAK: FAIL (failed_calls)' "$t/ev.out" && ok "one failed SIPp call fails" || bad "failed call: $(cat "$t/ev.out")"
NFT=fedcba9876543210 mktsv "$t/nft.tsv" 288
[ "$(ev "$t/rule" "$t/nft.tsv")" = 1 ] && grep -q 'SOAK: FAIL (nft_stable)' "$t/ev.out" && ok "changed nft ruleset fails" || bad "nft: $(cat "$t/ev.out")"
UNIT=1 mktsv "$t/unit.tsv" 288
[ "$(ev "$t/rule" "$t/unit.tsv")" = 1 ] && grep -q 'SOAK: FAIL (failed_units)' "$t/ev.out" && ok "a failed unit at one sample fails" || bad "unit: $(cat "$t/ev.out")"
mkrule "$t/rule-lr" logrotate_required=1
[ "$(ev "$t/rule-lr" "$t/flat.tsv")" = 1 ] && grep -q 'SOAK: FAIL (logrotate)' "$t/ev.out" && ok "logrotate required, no fact: fails" || bad "logrotate: $(cat "$t/ev.out")"
echo logrotate_ran=1 > "$t/facts"
[ "$(ev "$t/rule-lr" "$t/flat.tsv" "$t/facts")" = 0 ] && ok "logrotate required, ran: passes" || bad "logrotate ran: $(cat "$t/ev.out")"
printf 'final_ok_calls=8000\nfinal_failed_calls=0\n' > "$t/facts-calls"
FAILCALL=1 mktsv "$t/fc2.tsv" 288
[ "$(ev "$t/rule" "$t/fc2.tsv" "$t/facts-calls")" = 0 ] && grep -q '^rule ok_calls: PASS (8000, min 7776)' "$t/ev.out" &&
    ok "SIPp final counts in FACTS win over the last periodic dump" || bad "final counts: $(cat "$t/ev.out")"
printf 'final_ok_calls=7000\nfinal_failed_calls=2\n' > "$t/facts-calls"
[ "$(ev "$t/rule" "$t/flat.tsv" "$t/facts-calls")" = 1 ] && grep -q 'SOAK: FAIL (failed_calls ok_calls)' "$t/ev.out" &&
    ok "SIPp final counts: 2 failed and too few calls fail" || bad "final counts fail: $(cat "$t/ev.out")"
{ cat "$t/flat.tsv"; printf 'x\ty\n'; } > "$t/short.tsv"
[ "$(ev "$t/rule" "$t/short.tsv")" = 2 ] && ok "row without 17 fields: exit 2" || bad "short row: $(cat "$t/ev.out")"
tail -n +2 "$t/flat.tsv" > "$t/nohead.tsv"
[ "$(ev "$t/rule" "$t/nohead.tsv")" = 2 ] && ok "TSV without header: exit 2" || bad "no header: $(cat "$t/ev.out")"
grep -v '^nft_stable=' "$t/rule" > "$t/rule-nokey"
[ "$(ev "$t/rule-nokey" "$t/flat.tsv")" = 2 ] && ok "rule without a key: exit 2" || bad "rule key: $(cat "$t/ev.out")"
rc=0; soak_rule_write "$t/r2" min_samples=1 2>/dev/null || rc=$?
[ "$rc" = 2 ] && [ ! -e "$t/r2" ] && ok "soak_rule_write refuses a missing key" || bad "soak_rule_write rc $rc"

# 5. soak.sh de extremo a extremo con un ssh sustituto
fs=$t/fake; mkdir -p "$fs"
cat > "$fs/ssh" <<'EOF'
#!/bin/bash
while [ $# -gt 0 ]; do a=$1; shift; [ "$a" = root@127.0.0.1 ] && break; done
cmd="$*"; echo "$cmd" >> "$FAKE_LOG"
case $cmd in
    *"-stf "*"-bg "*) if ls "$FAKE_RUN"/soak-*/rule.txt >/dev/null 2>&1; then echo GEN-AFTER-RULE >> "$FAKE_LOG"; else echo GEN-BEFORE-RULE >> "$FAKE_LOG"; fi ;;
    "bash -s"*) cat > /dev/null
        printf '2027-01-01T00:00:00Z\t%s\t100000\t200000\t50000\t20000\t0.10\t2500000\t0\t2\t0\t0\t0\t0123456789abcdef\t0\t0\t0\n' "$(date +%s)" ;;
    "date +%s") date +%s ;;
    *"PHP Fatal"*) echo 0 ;;
esac
exit 0
EOF
chmod +x "$fs/ssh"
rm -f "$t/ssh-called"
out=$(PATH="$fs:$PATH" FAKE_LOG=$t/fake.log FAKE_RUN=$t/run timeout 60 bash "$d/lab/soak.sh" --run-dir "$t/run" --ssh-port 1 \
    --no-provision --duration 2 --interval 1 --period 1000 --baseline 0-2 --final-window 1 2>&1); rc=$?
# shellcheck disable=SC2012  # one run directory the harness names
sd=$(ls -d "$t/run"/soak-* 2>/dev/null | head -1)
grep -qx GEN-AFTER-RULE "$t/fake.log" && ! grep -q GEN-BEFORE-RULE "$t/fake.log" && ok "soak.sh: rule.txt written before the generator" || bad "rule order: $(cat "$t/fake.log")"
[ "$rc" = 0 ] && [ "$(wc -l < "$sd/soak.tsv")" = 4 ] && tail -1 "$sd/result.txt" | grep -q '^SOAK: PASS' && ok "soak.sh: 3 samples, SOAK: PASS" ||
    bad "soak.sh rc $rc: $out"
grep -q 'soak_gen.pid' "$t/fake.log" && grep -q '! grep -qa soak_stat /proc/$p/cmdline 2>/dev/null || { kill $p' "$t/fake.log" &&
    grep -q "grep '^PJSIP/7903-'" "$t/fake.log" && grep -q 'channel request hangup' "$t/fake.log" &&
    ok "soak.sh stops the generator by its PID, only while it is SIPp, and hangs up calls of the caller left open" || bad "generator not stopped: $(cat "$t/fake.log")"
grep -q -- "-s '\*43' -key caller 7903" "$t/fake.log" && ok "soak.sh: GUITEST 7903 dials *43" || bad "generator args: $(grep -- -stf "$t/fake.log")"

# 6. QMP
mksock() { python3 -c 'import socket, sys; socket.socket(socket.AF_UNIX).bind(sys.argv[1])' "$1"; }
mksock "$t/qmp.sock"
qs=$t/qs; mkdir -p "$qs"
cat > "$qs/socat" <<'EOF'
#!/bin/bash
echo "$*" > "$QMP_ARGS"; cat > "$QMP_IN"
printf '{"QMP": {"version": {}}}\n{"return": {}}\n'
if [ -n "${QMP_ERROR:-}" ]; then printf '{"error": {"class": "GenericError"}}\n'
else printf '{"return": {}}\n'; [ -z "${QMP_BOOT:-}" ] || echo new-boot > "$QMP_BOOT"; fi
EOF
chmod +x "$qs/socat"
rc=0; PATH="$qs:$PATH" QMP_ARGS=$t/qargs QMP_IN=$t/qin qmp_exec "$t/qmp.sock" system_reset 2>/dev/null || rc=$?
[ "$rc" = 0 ] && grep -q "UNIX-CONNECT:$t/qmp.sock" "$t/qargs" &&
    [ "$(grep -o '"execute":"[a-z_]*"' "$t/qin" | tr '\n' ' ')" = '"execute":"qmp_capabilities" "execute":"system_reset" ' ] &&
    ok "qmp_exec: capabilities then system_reset on the socket" || bad "qmp_exec rc $rc: $(cat "$t/qargs" "$t/qin" 2>&1)"
rc=0; PATH="$qs:$PATH" QMP_ARGS=$t/qargs QMP_IN=$t/qin QMP_ERROR=1 qmp_exec "$t/qmp.sock" system_reset 2>/dev/null || rc=$?
[ "$rc" = 1 ] && ok "qmp_exec: error reply = exit 1" || bad "qmp_exec error rc $rc"
rc=0; qmp_exec "$t/qmp.sock" 'system_reset"}' 2>/dev/null || rc=$?; r2=0; qmp_exec "$t/none.sock" system_reset 2>/dev/null || r2=$?
[ "$rc" = 2 ] && [ "$r2" = 2 ] && ok "qmp_exec: bad name or no socket = exit 2" || bad "qmp_exec refusals $rc $r2"
mksock "$t/run/qmp.sock"
echo old-boot > "$t/boot"
cat > "$fs/ssh" <<'EOF'
#!/bin/bash
nostdin=0
while [ $# -gt 0 ]; do a=$1; shift; [ "$a" = -n ] && nostdin=1; [ "$a" = root@127.0.0.1 ] && break; done
cmd="$*"; echo "$cmd" >> "$FAKE_LOG"
[ "$nostdin" = 1 ] || cat > "$FAKE_LOG.stdin"
case $cmd in
    *"core show channels count"*) printf '0 active channels\n%s active calls\n' "${FAKE_CALLS:-0}" ;;
    *boot_id*) cat "$FAKE_BOOT" ;;
    "bash -s"*) echo "RESUMEN: PASS=5 FAIL=0" ;;
esac
exit 0
EOF
: > "$t/fake.log"
out=$(PATH="$fs:$qs:$PATH" FAKE_LOG=$t/fake.log FAKE_BOOT=$t/boot QMP_BOOT=$t/boot QMP_ARGS=$t/qargs QMP_IN=$t/qin \
    timeout 60 bash "$d/lab/resilience.sh" --run-dir "$t/run" --ssh-port 1 --reboots 0 --resets 1 --no-battery --boot-timeout 20 2>&1); rc=$?
[ "$rc" = 0 ] && grep -q '^RESILIENCE: PASS (1 events: reset-1)' <<< "$out" && grep -q '"execute":"system_reset"' "$t/qin" &&
    grep -q "UNIX-CONNECT:$t/run/qmp.sock" "$t/qargs" && ok "resilience.sh: QMP system_reset, new boot id, PASS" || bad "resilience rc $rc: $out"
echo old-boot > "$t/boot"; rm -f "$t/qin"
out=$(PATH="$fs:$qs:$PATH" FAKE_LOG=$t/fake.log FAKE_BOOT=$t/boot FAKE_CALLS=2 QMP_BOOT=$t/boot QMP_ARGS=$t/qargs QMP_IN=$t/qin \
    timeout 60 bash "$d/lab/resilience.sh" --run-dir "$t/run" --ssh-port 1 --reboots 0 --resets 1 --no-battery --boot-timeout 20 2>&1); rc=$?
[ "$rc" = 1 ] && [ ! -e "$t/qin" ] && grep -q 'reset-1 idle: FAIL (active calls: 2)' <<< "$out" && ok "resilience.sh: busy guest is not reset" || bad "busy: rc $rc $out"

echo "RESUMEN: PASS=$pass FAIL=$failed"
[ "$failed" = 0 ]
