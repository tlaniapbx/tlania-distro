#!/usr/bin/env bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# Ensayo de migración en un invitado QEMU local (QEMU sustituye al laboratorio): el ensayo de migración repetido
# contra una instalación nueva de la ISO, a partir de la exportación registrada. Nunca se vuelve a
# contactar al origen (la exportación, el snapshot del origen, expected.env, secrets.env y el resultado R18
# se leen del directorio de resultados del ensayo), de modo que la ejecución prueba solo la importación en la nueva ISO.
#
#   lab/qemu-migrate.sh --run-dir RUN --iso FILE --rehearsal DIR --export-digest SHA256
#                       [--imap-accounts FILE] [--firmware bios|uefi] [--cpu TYPE]
#                       [--ssh-port N] [--https-port N] [--source-tz ZONE] [--pages N]
#                       [--battery-ref REF]
#                       [--steps "identity install snapshot migrate battery t195-battery report"]
#                       [--dry-run]
#
# RUN (0700) recibe guest/ (directorio de ejecución de lab/iso-answers.sh y el disco QEMU), mig/ (el
# directorio de resultados de rehearse.sh: copia de la exportación, snapshots, import-dry.out, import.out, compare.txt,
# battery.tsv, assert.txt, summary.txt), post/ (directorio de ejecución de qemu-iso-stages.sh de las baterías
# después de la importación, con la contraseña de administrador del origen) y t195-summary.txt, una línea PASS/FAIL
# por aserción y "result GREEN|RED".
# Pasos (por omisión: todos, en este orden; un paso lee lo que dejaron los anteriores en RUN):
#   identity  la exportación (DIR/export) está intacta y su identidad, sha256 de su SHA256SUMS
#             tras comprobar que SHA256SUMS lista exactamente sus archivos y que cada uno coincide
#             (lab/lib/migrate.sh), es igual a --export-digest
#   install   lab/iso-answers.sh + lab/qemu-iso-install.sh --stages "checks battery" --battery setup
#             (las herramientas de compilación de la batería se instalan antes del snapshot)
#   snapshot  el invitado se apaga, snapshot interno de qcow2 "installed" (qemu-img snapshot -c;
#             uefi: las variables OVMF copiadas a ovmf-vars.installed.fd), se arranca de nuevo con una
#             NIC en modo usuario (SSH y HTTPS solo en 127.0.0.1)
#   revert    (solo explícito) apaga, qemu-img snapshot -a installed, arranca: un nuevo intento desde
#             la instalación nueva sin instalar de nuevo
#   migrate   copia de los archivos de la exportación en mig/, identidad de la copia, misma zona horaria que el
#             origen (--source-tz, por omisión America/Mexico_City: calldate de CDR es hora local),
#             herramientas del arnés enviadas al destino, luego tests/migration/rehearse.sh
#             push snap-pre import-dry import snap-dst compare probe (etapas solo de destino: las
#             variables del origen nombran un host al que nunca se contacta)
#   battery   tests/migration/guitest_guard.sh (ningún nombre GUITEST de las baterías pertenece a
#             datos importados; las baterías no inician en otro caso), la batería R9-R16 de
#             rehearse.sh con los secretos de extensión y el PIN de buzón de voz del origen leídos de la
#             exportación (vm_pin, 02, 03, 05:ivr, mail, portknock, 11 -> mig/battery.tsv),
#             rehearse.sh assert report (R1-R18)
#   t195-battery  se detiene todo SIPp que la batería dejó en ejecución (sipp_stop_all de la etapa 09: el
#             UAS de las etapas 05/11 conserva sus puertos durante 1200 s y la etapa 02 entonces falla con
#             rc 254), luego la batería de pruebas de la migración: pages (--pages, por omisión 84, FAIL=0) y
#             las etapas de servidor real 02 03 05 06 11 10 (lab/qemu-iso-stages.sh) después de la etapa 00, cuya
#             marca de inicio es la ventana de la etapa 10 (denegaciones de AppArmor, unidades fallidas); se puede reejecutar
#   report    RUN/t195-summary.txt
# Nunca toca otro invitado; el único proceso QEMU que inicia o detiene es RUN/guest/qemu.pid.
# Entorno que se transmite: TLANIA_DISTRO_REPO, TLANIAPBX_REPO, TLANIA_SECURITY_REPO (fuentes
# de las baterías, desde refs de git), OVMF_DIR/OVMF_CODE (uefi), TLANIA_EXPORT_TEST (validación del manifiesto
# de rehearse.sh), DOCKER (iso-answers.sh).
# Sale con 0 solo cuando cada paso se ejecutó y el resultado es GREEN; 1 en otro caso; 2 uso incorrecto.
set -uo pipefail
here=$(cd "$(dirname "$0")" && pwd)
distro=$(dirname "$here")
mig=$distro/tests/migration
# shellcheck source=lab/lib/migrate.sh
. "$here/lib/migrate.sh"
usage() { sed -n '2,/^set -uo/p' "$0" | sed '$d; s/^# \{0,1\}//'; }
[ $# -ge 1 ] || { usage >&2; exit 2; }
run="" iso="" reh="" digest="" imap="" fw=bios cpu=host sport=22951 hport=22952 tz=America/Mexico_City
pages=84 bref=debian13 steps="identity install snapshot migrate battery t195-battery report" dry=0
while [ $# -gt 0 ]; do
    case $1 in
        -h|--help) usage; exit 0 ;;
        --run-dir) run=${2:-}; shift 2 ;;
        --iso) iso=${2:-}; shift 2 ;;
        --rehearsal) reh=${2:-}; shift 2 ;;
        --export-digest) digest=${2:-}; shift 2 ;;
        --imap-accounts) imap=${2:-}; shift 2 ;;
        --firmware) fw=${2:-}; shift 2 ;;
        --cpu) cpu=${2:-}; shift 2 ;;
        --ssh-port) sport=${2:-}; shift 2 ;;
        --https-port) hport=${2:-}; shift 2 ;;
        --source-tz) tz=${2:-}; shift 2 ;;
        --pages) pages=${2:-}; shift 2 ;;
        --battery-ref) bref=${2:-}; shift 2 ;;
        --steps) steps=${2:-}; shift 2 ;;
        --dry-run) dry=1; shift ;;
        *) echo "qemu-migrate: unknown option: $1" >&2; exit 2 ;;
    esac
done
die() { echo "qemu-migrate: $*" >&2; exit 2; }
fail() { echo "qemu-migrate: $*" >&2; exit 1; }
[ -n "$run" ] || die "--run-dir RUN is required"
for s in $steps; do case $s in identity|install|snapshot|revert|migrate|battery|t195-battery|report) ;; *) die "unknown step: $s" ;; esac; done
case $fw in bios|uefi) ;; *) die "--firmware bios|uefi" ;; esac
for n in "$sport" "$hport" "$pages"; do case $n in ''|*[!0-9]*) die "--ssh-port, --https-port and --pages take numbers" ;; esac; done
printf '%s' "$digest" | grep -qE '^[0-9a-f]{64}$' || die "--export-digest takes the 64-hex identity recorded for the rehearsal export"
# shellcheck disable=SC2015  # C must run when either test fails
[ -n "$reh" ] && [ -d "$reh/export" ] && [ -r "$reh/expected.env" ] && [ -r "$reh/secrets.env" ] && [ -d "$reh/snap-src" ] &&
    [ -r "$reh/unchanged.txt" ] || die "--rehearsal DIR must be a migration rehearsal result directory (export/, snap-src/, expected.env, secrets.env, unchanged.txt)"
[ -z "$imap" ] || [ -r "$imap" ] || die "--imap-accounts FILE is not readable"
case " $steps " in *" install "*) [ -r "$iso" ] || die "--iso FILE is required for the install step" ;; esac
G=$run/guest M=$run/mig P=$run/post
SUM=$run/t195-steps.txt
log() { printf '[%s] %s\n' "$(date +%T)" "$*"; }
note() { [ "$dry" = 1 ] || echo "$*" >> "$SUM"; echo "$*"; }
plan() { [ "$dry" = 1 ] && { echo "DRY $*"; return 0; }; return 1; }
gssh() { ssh -F none -i "$G/id_ed25519" -p "$sport" -o UserKnownHostsFile="$G/known_hosts" \
    -o StrictHostKeyChecking=accept-new -o ConnectTimeout=10 -o BatchMode=yes root@127.0.0.1 "$@"; }
# entorno de destino de las etapas de rehearse.sh: usuario "usuario" (sudo) con root.pw, como lo usan las
# baterías; las variables del origen las exigen sus verificaciones de argumentos y nunca se usan
target_env() {
    local pwf=$G/root.pw pw=''
    [ "$dry" = 0 ] || { pwf='' pw=dry-run; }
    env VM=127.0.0.1 VMPORT="$sport" VMUSER=usuario SSHPASS_FILE="$pwf" SSHPASS="$pw" \
        VMSSHOPTS="-o StrictHostKeyChecking=accept-new -o UserKnownHostsFile=$G/known_hosts" \
        SRC=source-not-contacted.invalid SRCUSER=none SRC_SSHPASS=none SRC_SSHPASS_FILE='' \
        KEEP_EXPORT=1 ${imap:+IMAP_ACCOUNTS="$imap"} "$@"
}
qemu_boot() { # SERIALLOG: arranca el disco instalado (NIC en modo usuario sin restricción), espera SSH
    local fwa=() waited=0 code
    if [ "$fw" = uefi ]; then
        code=${OVMF_CODE:-${OVMF_DIR:-}/OVMF_CODE_4M.fd}
        [ -r "$code" ] || fail "uefi needs OVMF_CODE or OVMF_DIR (as lab/qemu-iso-install.sh)"
        fwa=(-drive "if=pflash,format=raw,unit=0,readonly=on,file=$code" -drive "if=pflash,format=raw,unit=1,file=$G/ovmf-vars.fd")
    fi
    qemu-system-x86_64 -name "tlania-$fw-$cpu" -machine q35,accel=kvm -cpu "$cpu" -smp 2 -m 4096 "${fwa[@]}" \
        -display none -vga std -qmp "unix:$G/qmp.sock,server=on,wait=off" \
        -drive "file=$G/disk.qcow2,if=virtio,format=qcow2,cache=unsafe,discard=unmap" -boot order=c \
        -daemonize -pidfile "$G/qemu.pid" \
        -nic "user,model=virtio-net-pci,restrict=off,hostfwd=tcp:127.0.0.1:$sport-:22,hostfwd=tcp:127.0.0.1:$hport-:443" \
        -serial "file:$1" || fail "QEMU did not start"
    until gssh true 2> /dev/null; do
        [ "$waited" -lt 900 ] || fail "no SSH after 900 s"
        sleep 10; waited=$((waited + 10))
    done
    # los servicios de un arranque normal (ya no hay marcas de primer arranque)
    # shellcheck disable=SC2016  # expanded by the guest shell
    gssh 'for i in $(seq 1 60); do s=$(systemctl is-system-running 2>/dev/null); case $s in running|degraded) break ;; esac; sleep 5; done; echo "system $s"'
}
qemu_off() { # apaga el invitado de esta ejecución (solo su propio pid)
    local pid
    pid=$(cat "$G/qemu.pid" 2> /dev/null) || return 0
    kill -0 "$pid" 2> /dev/null || return 0
    gssh 'systemctl poweroff' 2> /dev/null || true
    for _ in $(seq 1 90); do kill -0 "$pid" 2> /dev/null || return 0; sleep 2; done
    fail "the guest (pid $pid) did not power off"
}

st_identity() {
    plan "check the identity of $reh/export against $digest (lab/lib/migrate.sh t195_check_identity)" && return 0
    local l
    l=$(t195_check_identity "$reh/export" "$digest"); note "$l"
    [ "${l#PASS}" != "$l" ]
}
st_install() {
    plan "lab/iso-answers.sh $G --hostname t195; lab/qemu-iso-install.sh --run-dir $G --iso $iso --firmware $fw --cpu $cpu --ssh-port $sport --https-port $hport --stages 'checks battery' --battery setup" && return 0
    mkdir -p "$run" && chmod 700 "$run"
    [ ! -e "$G" ] || fail "$G exists: one install per run directory (use --steps without install, or revert)"
    "$here/iso-answers.sh" "$G" --hostname t195 > "$run/answers.log" 2>&1 || fail "iso-answers.sh failed ($run/answers.log)"
    "$here/qemu-iso-install.sh" --run-dir "$G" --iso "$iso" --firmware "$fw" --cpu "$cpu" --ssh-port "$sport" \
        --https-port "$hport" --stages "checks battery" --battery setup > "$run/install.log" 2>&1
    local rc=$?
    note "$([ "$rc" = 0 ] && echo PASS || echo FAIL) install: $(grep -E '^checks:' "$G/summary.txt" 2> /dev/null) $(grep -E '^battery' "$G/stages.txt" 2> /dev/null | tail -n1) rc=$rc"
    [ "$rc" = 0 ]
}
st_snapshot() {
    plan "power off $G, qemu-img snapshot -c installed $G/disk.qcow2, boot (unrestricted user NIC)" && return 0
    qemu_off
    qemu-img snapshot -c installed "$G/disk.qcow2" || fail "qemu-img snapshot -c installed failed"
    [ "$fw" = bios ] || cp "$G/ovmf-vars.fd" "$G/ovmf-vars.installed.fd"
    qemu-img snapshot -l "$G/disk.qcow2" > "$G/snapshots.txt"
    note "PASS snapshot: $(grep -c ' installed ' "$G/snapshots.txt") snapshot named installed in disk.qcow2"
    qemu_boot "$G/serial-migrate.log"
}
st_revert() {
    plan "power off, qemu-img snapshot -a installed $G/disk.qcow2, boot" && return 0
    qemu_off
    qemu-img snapshot -a installed "$G/disk.qcow2" || fail "qemu-img snapshot -a installed failed"
    [ "$fw" = bios ] || cp "$G/ovmf-vars.installed.fd" "$G/ovmf-vars.fd"
    note "reverted to snapshot installed"
    qemu_boot "$G/serial-revert-$(date +%s).log"
}
st_migrate() {
    local f
    if plan "copy $reh/{export,snap-src,expected.env,secrets.env,unchanged.txt,manifest.json,.export-bytes} to $M; identity of the copy; timezone of the target = $tz; push snapshot.sh source_unchanged.sh probe.sh path-map.tsv guitest_guard.sh to the target"; then
        target_env DRY_RUN=1 "$mig/rehearse.sh" --dry-run --out "$M" push snap-pre import-dry import snap-dst compare probe
        return 0
    fi
    [ ! -e "$M" ] || fail "$M exists: one import per fresh target (revert, then a new RUN)"
    mkdir -p "$M/log" && chmod 700 "$M" "$M/log"
    for f in export snap-src expected.env secrets.env unchanged.txt manifest.json .export-bytes; do
        [ -e "$reh/$f" ] || continue
        cp -a "$reh/$f" "$M/" || fail "cannot copy $reh/$f"
    done
    local l
    l=$(t195_check_identity "$M/export" "$digest"); note "${l/export-identity/export-identity (copy pushed)}"
    [ "${l#PASS}" != "$l" ] || return 1
    local ttz
    ttz=$(gssh "$MIG_TZ_CMD_T195")
    if [ "$ttz" = "$tz" ]; then note "PASS timezone: target $ttz = source $tz"; else note "FAIL timezone: target $ttz, source $tz (CDR calldate, L12)"; return 1; fi
    local d=$M/.push
    mkdir -p "$d"
    cp "$mig/snapshot.sh" "$mig/source_unchanged.sh" "$mig/probe.sh" "$mig/guitest_guard.sh" "$distro/docs/migration/path-map.tsv" "$d/"
    tar -C "$d" -cf - . | gssh 'umask 077; mkdir -p /var/tmp/tlania-rehearsal && tar --no-same-owner -C /var/tmp/tlania-rehearsal -xf - && chmod 0700 /var/tmp/tlania-rehearsal /var/tmp/tlania-rehearsal/*.sh' ||
        fail "cannot push the harness tools"
    rm -rf "$d"
    target_env "$mig/rehearse.sh" --out "$M" push snap-pre import-dry import snap-dst compare probe > "$M/log/rehearse-import.log" 2>&1
    local rc=$?
    note "$([ -s "$M/import-dry.out" ] && grep -q $'^STEP\t' "$M/import-dry.out" && echo PASS || echo FAIL) import-dry: report saved ($(grep -c $'^ITEM\t' "$M/import-dry.out" 2> /dev/null) items, $(grep -c $'^WARNING\t' "$M/import-dry.out" 2> /dev/null) warnings)"
    note "$(awk -F'\t' '$1 == "STEP" { n++; if ($3 == "done") d++ } END { if (n && d == n) printf "PASS"; else printf "FAIL"; printf " import: %d/%d steps done", d, n }' "$M/import.out" 2> /dev/null)"
    note "$(grep -cE '^FAIL' "$M/compare.txt" 2> /dev/null | sed 's/^0$/PASS compare: 0 FAIL/; t; s/^\(.*\)$/FAIL compare: \1 FAIL lines/')"
    [ "$rc" = 0 ] || note "rehearse.sh (import stages) rc=$rc: $(tail -n1 "$M/log/rehearse-import.log")"
    return 0
}
post_dir() { # RUN/post: un directorio de ejecución de qemu-iso-stages.sh cuyas respuestas llevan la contraseña de administrador del origen
    local apw
    apw=$(mig_kv GUI_ADMIN_PASSWORD "$M/secrets.env")
    [ -n "$apw" ] || fail "no GUI_ADMIN_PASSWORD in $M/secrets.env"
    mkdir -p "$P/media" && chmod 700 "$P" "$P/media"
    cp "$G/id_ed25519" "$G/root.pw" "$P/"
    [ ! -f "$G/known_hosts" ] || cp "$G/known_hosts" "$P/"
    (umask 077; t195_answers_admin "$G/media/firstboot.answers" "$apw" > "$P/media/firstboot.answers")
}
stages() { # STAGES BATTERY_STAGES
    "$here/qemu-iso-stages.sh" --run-dir "$P" --ssh-port "$sport" --stages "$1" ${2:+--battery "$2"} --battery-ref "$bref"
}
vmsh() { # STAGE T05 T11: vm.sh de tlaniaPBX de la fuente de la batería de RUN/post contra el invitado
    SSHPASS_FILE=$P/root.pw VM=tlania-guest VMUSER=usuario PSTN=0 PATH="$P/bin:$PATH" T05=$2 T11=$3 \
        "$P/battery-src/tests/real-server/vm.sh" "$1"
}
st_battery() {
    local box snd name stage t05 t11 rc
    if plan "guitest_guard.sh on the target; RUN/post with the source's admin password; qemu-iso-stages.sh --stages battery --battery setup; source extension secrets and voicemail PIN from the export; $(t195_battery_runs | awk '{printf "%s ", $1}')-> $M/battery.tsv; rehearse.sh assert report"; then
        target_env DRY_RUN=1 "$mig/rehearse.sh" --dry-run --out "$M" assert report
        return 0
    fi
    local g grc
    gssh 'bash /var/tmp/tlania-rehearsal/guitest_guard.sh' > "$M/guitest-guard.txt" 2>&1; grc=$?
    g=$(t195_guard_verdict "$M/guitest-guard.txt" "$grc"); note "$g"
    [ "${g#PASS}" != "$g" ] || { note "batteries not started: GUITEST collision"; return 1; }
    post_dir
    stages battery setup > "$M/log/battery-setup.log" 2>&1 || { note "FAIL battery setup ($M/log/battery-setup.log)"; return 1; }
    # los secretos de batería del origen, de la exportación (no se vuelve a contactar al origen)
    # shellcheck disable=SC2016  # expanded by the guest shell
    t195_ext_secrets "$M/export" | gssh 't=/root/tlania-install/t45/secrets; [ ! -f $t ] || [ -f $t.pre-import ] || cp -p $t $t.pre-import; umask 077; cat > $t'
    box=7902
    t195_vm_pin "$M/export" "$box" | gssh 'umask 077; cat > /root/t195-vmpin'
    : > "$M/battery.tsv"
    gssh "bash -s $box /root/t195-vmpin; rc=\$?; rm -f /root/t195-vmpin; exit \$rc" < "$mig/vm_pin.sh" > "$M/log/vm_pin.log" 2>&1
    printf 'vm_pin\t%s\n' "$?" >> "$M/battery.tsv"
    # 05:ivr ejecuta la etapa 05 solo con T05=ivr (t195_battery_runs de lab/lib/migrate.sh)
    while read -r name stage t05 t11; do
        [ "$t05" != - ] || t05=""
        [ "$t11" != - ] || t11=""
        vmsh "$stage" "$t05" "$t11" > "$M/log/battery-$name.log" 2>&1 < /dev/null
        rc=$?; printf '%s\t%s\n' "$name" "$rc" >> "$M/battery.tsv"
    done < <(t195_battery_runs)
    snd=$(mig_kv IVR_SOUND "$M/expected.env")
    [ -z "$snd" ] || printf 'ivr_sound_played\t%s\n' "$(gssh "grep -cF -- $(printf '%q' "$snd") /var/log/asterisk/full")" >> "$M/battery.tsv"
    target_env "$mig/rehearse.sh" --out "$M" assert report > "$M/log/rehearse-assert.log" 2>&1
    grep -E '^(PASS|FAIL|SKIP) R[0-9]+:' "$M/assert.txt" | while IFS= read -r l; do note "$l"; done
    return 0
}
st_t195_battery() {
    if plan "stop every SIPp of the battery on the target (sipp_stop_all of stage 09); qemu-iso-stages.sh --run-dir $P --stages 'pages battery' --battery '00 02 03 05 06 11 10'"; then
        return 0
    fi
    [ -r "$P/media/firstboot.answers" ] || post_dir
    # una reejecución reemplaza los veredictos del intento anterior
    sed -i -E '/^(PASS|FAIL) (pages|battery (00 )?02 03 05 06 11 10|t195-battery)[: ]/d' "$SUM"
    # sipp_stop_all de tests/real-server/lib.sh de tlaniaPBX: todo SIPp de la batería (UAC y el
    # UAS de uas_start, que conservan sus puertos durante -timeout 1200s)
    # (el patrón se queda en una variable: uno literal en esta línea de comandos coincide con el propio shell
    # remoto, al que pkill -f entonces mata)
    gssh "$T195_SIPP_STOP" ||
        { note "FAIL t195-battery: battery SIPp still running"; return 1; }
    : > "$P/stages.txt"
    stages "pages battery" "00 02 03 05 06 11 10" > "$M/log/t195-battery.log" 2>&1
    note "$(t195_pages_verdict "$P/stages.txt" "$pages")"
    local b
    b=$(t195_stage_line "$P/stages.txt" "battery")
    note "$(case $b in *": PASS "*) echo PASS ;; *) echo FAIL ;; esac) battery 00 02 03 05 06 11 10: ${b:-no battery line}"
    return 0
}
st_report() {
    plan "write $run/t195-summary.txt from $SUM" && return 0
    {
        echo "# migration rehearsal on a fresh ISO install $(date -u +%FT%TZ) ISO $(basename "${iso:-?}") firmware $fw cpu $cpu"
        echo "rehearsal: $reh (export identity $digest)"
        t195_install_provenance "$G/summary.txt"
        cat "$SUM" 2> /dev/null
        if [ -s "$SUM" ] && ! grep -q '^FAIL' "$SUM" && grep -q '^PASS pages' "$SUM" && grep -q '^PASS R18' "$SUM"; then echo "result GREEN"; else echo "result RED"; fi
    } > "$run/t195-summary.txt"
    cat "$run/t195-summary.txt"
    tail -n1 "$run/t195-summary.txt" | grep -q GREEN
}
mig_kv() { sed -n "s/^$1=//p" "$2" 2> /dev/null | tail -n1; }
# el comando de zona horaria de tests/migration/lib.sh (nunca timedatectl)
# shellcheck disable=SC2016  # expanded on the guest
MIG_TZ_CMD_T195='tz=$(readlink -f /etc/localtime 2>/dev/null | sed -n "s#.*/zoneinfo/##p"); [ -n "$tz" ] || tz=$(head -n1 /etc/timezone 2>/dev/null); echo "$tz"'

[ "$dry" = 1 ] || { mkdir -p "$run" && chmod 700 "$run"; case " $steps " in *" identity "*) : > "$SUM" ;; esac; }
rcall=0
for s in $steps; do
    log "step $s"
    "st_${s//-/_}" || { rcall=1; log "step $s failed"; [ "$s" = report ] || { case $s in identity|install|snapshot|revert) break ;; esac; }; }
done
[ "$dry" = 1 ] && exit 0
case " $steps " in *" report "*) ;; *) exit "$rcall" ;; esac
tail -n1 "$run/t195-summary.txt" 2> /dev/null | grep -q GREEN && [ "$rcall" = 0 ]
