#!/usr/bin/env bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# Prueba de resistencia (soak) de un invitado Tlania instalado con lab/qemu-iso-install.sh con un generador de llamadas SIPp
# de baja tasa, muestreándolo cada pocos minutos (el QEMU local sustituye al laboratorio Proxmox).
#
#   lab/soak.sh --run-dir DIR --ssh-port N [--duration S] [--interval S] [--period MS]
#               [--caller EXT] [--dial NUMBER] [--min-samples N] [--baseline FROM-TO]
#               [--final-window S] [--rss-tolerance PCT] [--logrotate yes|no] [--no-provision]
#               [--print-rule]
#
# DIR es el directorio de ejecución de lab/iso-answers.sh + lab/qemu-iso-install.sh (id_ed25519, root.pw,
# media/firstboot.answers), con el invitado en ejecución con SSH en 127.0.0.1:N y una ruta hacia afuera (instálelo
# con --stages "checks battery" --battery "setup 00 01": la etapa setup de la batería compila
# SIPp en el invitado con apt-get). Pasos:
#   1 provision  lab/qemu-iso-stages.sh --stages battery --battery "setup 00 01": la
#                batería de servidor real de tlaniaPBX compila SIPp (setup), verifica el servidor (00)
#                y crea las extensiones GUITEST 7901-7903, 7905-7907 mediante la GUI (01);
#                ambas son idempotentes. --no-provision lo omite (el invitado ya debe tenerlas)
#   2 rule       DIR/soak-<hora UTC>/rule.txt, la regla de aprobación, escrita ANTES de que el generador
#                inicie (soak_rule_write de lab/lib/soak.sh; sus claves y su significado están allí)
#   3 generator  SIPp en el propio invitado, el binario, escenario (uac_call.xml) y
#                credenciales digest de la batería (xmlfor de lib.sh): GUITEST --caller (por omisión 7903) marca a
#                --dial (por omisión *43, la prueba de eco) una vez cada --period ms (por omisión 10000), cada
#                llamada contestada, mantenida 4 s y colgada; nunca un trunk, nunca la PSTN (PSTN=0)
#   4 samples    lab/lib/soak-sample.sh cada --interval s (por omisión 300), la primera de inmediato, en
#                soak.tsv (columnas: SOAK_COLUMNS en lab/lib/soak.sh); una muestra que no se puede
#                tomar (SSH caído) se registra en soak.log y falta en soak.tsv
#   5 verdict    tras --duration s (por omisión 86400): el generador se detiene, se escribe facts.txt
#                (logrotate_ran), soak_eval imprime una línea por elemento de la regla y
#                "SOAK: PASS ..." o "SOAK: FAIL (...)" en result.txt
# Los valores por omisión de la regla escalan con --duration, de modo que una prueba corta usa las mismas proporciones que la
# ejecución de 24 h: línea base de duration/12 a duration/3 (horas 2-8 de 24), ventana final duration/4
# (las últimas 6 h), muestras duration/interval menos 1/36 de ellas (280 de 288 a 24 h / 5 min),
# tolerancia 10 %, llamadas fallidas 0, llamadas exitosas >= 90 % de duration/period, unidades fallidas 0,
# denegaciones de AppArmor 0, nuevos errores fatales de PHP 0, conjunto de reglas nft sin cambios, logrotate requerido cuando
# --duration >= 86400 (--logrotate yes|no lo reemplaza).
# --print-rule imprime la regla que escribiría una ejecución con estas opciones y termina, sin contactar a ningún invitado
# (entonces no se necesitan --run-dir ni --ssh-port).
# Por qué el generador se ejecuta en el invitado: la NIC en modo usuario de QEMU redirige puertos TCP individuales, no SIP
# con RTP, y el host admite dos invitados Tlania a la vez; en el invitado SIPp llega a Asterisk en
# 127.0.0.1:5060 exactamente como lo hace la batería. Su propio RSS no se cuenta (solo asterisk,
# mariadbd, php-fpm y apache2).
# Sale con 0 ante SOAK: PASS, 1 ante FAIL o una ejecución rota, 2 ante opciones incorrectas.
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
# --print-rule no contacta a ningún invitado, así que no necesita --ssh-port (uno dado aún se verifica)
portarg=("$port")
if [ "$printrule" = 1 ] && [ -z "$port" ]; then portarg=(); fi
for n in "${portarg[@]}" "$duration" "$interval" "$period" "$tol" ${minsamples:+"$minsamples"} ${final:+"$final"}; do
    case $n in ''|*[!0-9]*) bad "--ssh-port, --duration, --interval, --period, --rss-tolerance, --min-samples and --final-window take whole numbers" ;; esac
done
if ! { [ "$interval" -gt 0 ] && [ "$period" -gt 0 ] && [ "$duration" -ge "$interval" ]; }; then
    bad "--interval and --period must be > 0 and --duration >= --interval"
fi
# solo extensiones GUITEST (01_extensions.sh); 7904 es el teléfono físico del laboratorio, nunca se usa
case $caller in 7901|7902|7903|7905|7907) ;; *) bad "--caller must be a GUITEST extension made by the battery: 7901 7902 7903 7905 7907" ;; esac
case $dial in ''|*[!0-9*#]*) bad "--dial takes digits, * and # only" ;; esac
# se rechaza un número que sale de la PBX (ruta de salida, trunk): solo 79xx internos y códigos de función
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
sshc=(ssh "${sshopts[@]}" root@127.0.0.1)   # stdin hacia el invitado
sshn=(ssh -n "${sshopts[@]}" root@127.0.0.1) # sin stdin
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

# 2 rule, antes de que inicie nada
write_rule "$out/rule.txt"
log "rule written: $out/rule.txt"
start=$("${sshn[@]}" 'date +%s')
fbase=$("${sshn[@]}" 'cat /var/log/tlania-php/error.log /var/log/php*-fpm.log /var/log/apache2/error.log /var/log/asterisk/tlaniapbx.log 2>/dev/null | grep -c "PHP Fatal" || true')
printf 'start_epoch=%s\nphp_fatal_base=%s\nduration=%s\ninterval=%s\nperiod_ms=%s\ncaller=%s\ndial=%s\ncalls=%s\n' \
    "$start" "$fbase" "$duration" "$interval" "$period" "$caller" "$dial" "$calls" > "$out/run.txt"

# 3 generator: un SIPp, -r 1 -rp PERIOD, -m CALLS, estadísticas cada 60 s en soak_stat.csv
# SIPp -bg sale con código distinto de cero incluso cuando arrancó: el PID del hijo de "Background mode - PID=[N]"
# va a soak_gen.pid y debe ser un SIPp vivo que escribe soak_stat.csv
stop_gen() { # deja que SIPp termine su última llamada (-m), mata ese PID solo mientras siga siendo el generador,
    # y luego cuelga cualquier llamada de --caller que haya quedado abierta (un UAC matado nunca envía BYE y Echo() nunca termina)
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
# las cuentas finales de SIPp (su último volcado, escrito al terminar): facts.txt, se juzgan en lugar de la última muestra
awk -F';' 'NR == 1 { for (i = 1; i <= NF; i++) { if ($i == "SuccessfulCall(C)") s = i; if ($i == "FailedCall(C)") f = i } next }
    s && f { ok = $s; bad = $f } END { if (s && f) printf "final_ok_calls=%d\nfinal_failed_calls=%d\n", ok, bad }' \
    "$out/sipp-stat.csv" > "$out/facts-calls.txt" 2>/dev/null || true
# logrotate se ejecutó durante la prueba: el último inicio de logrotate.service (el timer diario) después de START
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
