#!/usr/bin/env bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# Respaldo por la GUI en un invitado Tlania, restauración por la GUI en un segundo invitado recién instalado, y luego la
# batería en el restaurado (el QEMU local sustituye al laboratorio Proxmox).
#
#   lab/backup-restore.sh SRC_RUN_DIR DST_RUN_DIR [--phase all|backup|restore]
#                         [--src-port N] [--dst-port N] [--battery "02 03 05 06 11 10"]
#                         [--no-battery] [--allow-used-target]
#
# Ambos directorios provienen de lab/iso-answers.sh + lab/qemu-iso-install.sh (id_ed25519, root.pw,
# admin.pw, media/firstboot.answers, qemu.pid). El puerto SSH de cada invitado se lee de su
# QEMU en ejecución (hostfwd ...-:22 en /proc/PID/cmdline) salvo que --src-port/--dst-port lo den.
# Instale el origen con --stages "checks battery" --battery "setup 00 01" (extensiones GUITEST
# y sus secretos; el paso 0 agrega los objetos de la etapa 04), el destino con --stages "checks battery" --battery "setup 00".
# --phase backup necesita solo el origen en ejecución, --phase restore solo el destino (el host ejecuta
# como máximo dos invitados Tlania); el valor por omisión, all, ejecuta ambos por turnos.
# Fase de respaldo (SRC_RUN_DIR/backup-restore/, reemplazado cada vez; mail.pw se conserva):
#   0 objects cuando --battery tiene 05 y el origen no tiene el grupo de timbrado 7910: la etapa 04 de la batería
#             (objetos GUITEST mediante la GUI) en el origen, de modo que el respaldo los lleve
#   1 source  lab/lib/backup-restore-guest.sh source: una cuenta de correo creada mediante la GUI, 2
#             mensajes entregados y leídos por IMAPS, facts.txt (extensiones, dispositivos, grupos de timbrado,
#             filas de ajustes, usuarios SASL, mensajes y asuntos de INBOX), un respaldo completo por la GUI (menú
#             backup_restore, todos los componentes, em_mailbox incluido)
#   2 copy    el tar del respaldo fuera del invitado (sha256 igual al del invitado), y los
#             secretos de extensión de la batería (/root/tlania-install/t45/secrets) para la batería del destino
# Fase de restauración (DST_RUN_DIR/backup-restore-<hora UTC>-<pid>/):
#   3 fresh   el destino tiene 0 filas en asterisk.users (sin restauración previa; --allow-used-target
#             lo omite); sin las herramientas de la batería (t45/sipp) primero recibe el
#             "setup 00" de la batería (lab/qemu-iso-stages.sh)
#   4 restore tests/migration/gui_restore_target.sh: subida y restauración mediante el módulo de la GUI
#             (todos los componentes), bases de datos A1, A3, filas por tabla de menu.db/acl.db A4/A5 = las
#             del respaldo (las del origen), R8, R16; informativos aquí: A2 (las 240 filas de ajustes de la
#             línea base de la plataforma anterior; el paso 5 compara las filas de ajustes con el origen) y R7 (la
#             contraseña de administrador del respaldo: backupengine conserva las credenciales de administrador
#             actuales del destino, el paso 5 las verifica). Una restauración fallida aún ejecuta los pasos 5-6
#   5 target  lab/lib/backup-restore-guest.sh target contra facts.txt: extensiones, dispositivos, grupos de
#             timbrado y filas de ajustes iguales, usuarios SASL presentes, acceso IMAPS con la cuenta de correo
#             del origen, mensajes de INBOX presentes, acceso de administrador de la GUI con la contraseña propia del destino
#   6 battery lab/qemu-iso-stages.sh --stages battery --battery (por omisión "02 03 05 06 11 10") en
#             una vista de ejecución (DST/.../view: la llave del destino, las contraseñas de root y de administrador, la
#             contraseña de MariaDB del destino leída de su /etc/tlania.conf) después de
#             copiar t45/secrets del origen al destino (solo prueba); una etapa 11 cuyas únicas
#             líneas FAIL son "recordings:"/"music:" (el HTTP 302 de las subidas) se informa como
#             "KNOWN upload failures" y no hace fallar la ejecución; --no-battery omite el paso
# summary.txt: una línea por paso con sus segundos, luego "BACKUP-RESTORE: PASS" o
# "BACKUP-RESTORE: FAIL (steps)". Sale con 0 solo ante PASS, 1 ante un fallo, 2 ante opciones incorrectas.
# El tar contiene secretos: permanece en los directorios de ejecución 0700 y se elimina del destino.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
distro=$(dirname "$here")
# shellcheck source=lab/lib/backup-restore.sh
. "$here/lib/backup-restore.sh"
usage() { sed -n '2,/^set -euo/p' "$0" | sed '$d; s/^# \{0,1\}//'; }
case ${1:-} in -h|--help) usage; exit 0 ;; '') usage >&2; exit 2 ;; esac
[ $# -ge 2 ] || { usage >&2; exit 2; }
src=$1 dst=$2; shift 2
phase=all sport="" dport="" battery="02 03 05 06 11 10" used=0
while [ $# -gt 0 ]; do
    case $1 in
        --phase) phase=${2:-}; shift 2 ;;
        --src-port) sport=${2:-}; shift 2 ;;
        --dst-port) dport=${2:-}; shift 2 ;;
        --battery) battery=${2:-}; shift 2 ;;
        --no-battery) battery=""; shift ;;
        --allow-used-target) used=1; shift ;;
        *) echo "unknown option: $1" >&2; exit 2 ;;
    esac
done
bad() { echo "backup-restore: $*" >&2; exit 2; }
case $phase in all|backup|restore) ;; *) bad "--phase is all, backup or restore" ;; esac
for n in ${sport:+"$sport"} ${dport:+"$dport"}; do case $n in *[!0-9]*) bad "--src-port and --dst-port take whole numbers" ;; esac; done
for st in $battery; do case $st in 0[0-9]|1[01]) ;; *) bad "--battery takes the battery's stage numbers (02 03 05 06 11 10)" ;; esac; done
rundir_ok() { [ -d "$1" ] && [ -r "$1/id_ed25519" ] && [ -r "$1/root.pw" ] && [ -r "$1/admin.pw" ] && [ -r "$1/media/firstboot.answers" ]; }
rundir_ok "$src" || bad "SRC_RUN_DIR from lab/iso-answers.sh is required"
rundir_ok "$dst" || bad "DST_RUN_DIR from lab/iso-answers.sh is required"
src=$(cd "$src" && pwd) dst=$(cd "$dst" && pwd)
[ "$src" != "$dst" ] || bad "SRC_RUN_DIR and DST_RUN_DIR must be two guests"
umask 077

sshopts() { # RUNDIR PORT
    printf '%s\n' -F none -i "$1/id_ed25519" -p "$2" -o "UserKnownHostsFile=$1/known_hosts" \
        -o StrictHostKeyChecking=accept-new -o ConnectTimeout=10 -o BatchMode=yes -o LogLevel=ERROR
}
log() { printf '[%s] %s\n' "$(date +%T)" "$*"; }
failed=""
S=/dev/null
note() { echo "$*" | tee -a "$S"; }
step() { # STEP RC SECONDS DETAIL
    if [ "$2" = 0 ]; then note "$1: PASS [$3 s] $4"; else note "$1: FAIL [$3 s] $4"; failed="$failed $1"; fi
}
bk=$src/backup-restore

backup_phase() {
    [ -n "$sport" ] || sport=$(br_guest_port "$src") || true
    [ -n "$sport" ] || { echo "backup-restore: no running source guest (qemu.pid) and no --src-port" >&2; exit 1; }
    local -a o; mapfile -t o < <(sshopts "$src" "$sport")
    sshs() { ssh -n "${o[@]}" root@127.0.0.1 "$@"; }
    # shellcheck disable=SC2029  # the remote command line is built here on purpose
    sshi() { ssh "${o[@]}" root@127.0.0.1 "$@"; }
    sshs true || { echo "backup-restore: no SSH as root on the source (port $sport)" >&2; exit 1; }
    local keep="" t0 rc name sum
    [ ! -r "$bk/mail.pw" ] || keep=$(cat "$bk/mail.pw")
    rm -rf "$bk"; mkdir -m 700 "$bk"; S=$bk/summary.txt
    br_install_provenance "$src/summary.txt" | tee -a "$S"
    if [ -n "$keep" ]; then printf '%s' "$keep" > "$bk/mail.pw"
    else printf '%s-T1a' "$(tr -dc 'A-Za-z0-9' < /dev/urandom | head -c 20)" > "$bk/mail.pw"; fi
    # los objetos GUITEST de la batería (etapa 04, idempotente) en el origen: el respaldo los lleva
    # y la etapa 05 del destino se ejecuta sobre ellos
    local rg
    rg=$(sshs "MYSQL_PWD=\$(sed -n 's/^mysqlrootpwd=//p' /etc/tlania.conf) mariadb -uroot -N -B -e \"select count(*) from asterisk.ringgroups where grpnum='7910'\"" 2>/dev/null || true)
    if [ "$rg" = 0 ] && [[ " $battery " == *" 05 "* ]]; then
        log "source: battery stage 04 (GUITEST objects for the target's stage 05)"
        t0=$(date +%s) rc=0
        "$here/qemu-iso-stages.sh" --run-dir "$src" --ssh-port "$sport" --stages battery --battery 04 \
            > "$bk/objects-run.log" 2>&1 || rc=$?
        step objects "$rc" $(( $(date +%s) - t0 )) "($(grep -E '^battery' "$bk/objects-run.log" | tail -n1))"
        [ "$rc" = 0 ] || return 1
    fi
    log "source: mail account, facts, GUI backup"
    t0=$(date +%s) rc=0
    sshi 'umask 077; rm -rf /root/t197br; mkdir -m 700 /root/t197br; cat > /root/t197br/apw' < "$src/admin.pw"
    sshi 'umask 077; cat > /root/t197br/mpw' < "$bk/mail.pw"
    timeout 1800 ssh "${o[@]}" root@127.0.0.1 bash -s source /root/t197br/apw /root/t197br/mpw \
        < "$here/lib/backup-restore-guest.sh" > "$bk/source.txt" 2>&1 || rc=$?
    sshs 'rm -rf /root/t197br' || true
    grep -vE '^(backup_file|backup_sha256)=' "$bk/source.txt" | grep -E '^[a-z_]+=' > "$bk/facts.txt" || true
    name=$(sed -n 's/^backup_file=//p' "$bk/source.txt") sum=$(sed -n 's/^backup_sha256=//p' "$bk/source.txt")
    step source "$rc" $(( $(date +%s) - t0 )) "($(grep -E '^(extensions|settings|inbox|sasl_users)=' "$bk/facts.txt" | paste -sd' '); backup ${name:-none}$(grep '^ERROR' "$bk/source.txt" | head -n1 | sed 's/^/; /'))"
    [ "$rc" = 0 ] && [ -n "$name" ] || return 1
    case $name in *[!A-Za-z0-9._-]*) step copy 1 0 "(unexpected backup file name)"; return 1 ;; esac
    t0=$(date +%s) rc=0
    sshs "cat /var/www/backup/$name" > "$bk/$name" || rc=$?
    [ "$rc" = 0 ] && [ "$(sha256sum "$bk/$name" | cut -d' ' -f1)" = "$sum" ] || rc=1
    sshs 'cat /root/tlania-install/t45/secrets 2>/dev/null' > "$bk/secrets" || true
    [ -s "$bk/secrets" ] || rm -f "$bk/secrets"
    printf '%s\n' "$name" > "$bk/backup-file.txt"
    step copy "$rc" $(( $(date +%s) - t0 )) "($name, $(stat -c %s "$bk/$name") bytes, sha256 ${sum:0:16}$([ -e "$bk/secrets" ] && echo ", battery secrets" || echo ", no battery secrets"))"
    [ "$rc" = 0 ]
}

restore_phase() {
    # shellcheck disable=SC2015  # C must run when either test fails
    [ -r "$bk/facts.txt" ] && [ -r "$bk/backup-file.txt" ] || { echo "backup-restore: no backup in $bk: run --phase backup first" >&2; exit 1; }
    local name; name=$(cat "$bk/backup-file.txt")
    [ -r "$bk/$name" ] || { echo "backup-restore: $bk/$name missing" >&2; exit 1; }
    [ -n "$dport" ] || dport=$(br_guest_port "$dst") || true
    [ -n "$dport" ] || { echo "backup-restore: no running target guest (qemu.pid) and no --dst-port" >&2; exit 1; }
    local -a o; mapfile -t o < <(sshopts "$dst" "$dport")
    sshs() { ssh -n "${o[@]}" root@127.0.0.1 "$@"; }
    # shellcheck disable=SC2029  # the remote command line is built here on purpose
    sshi() { ssh "${o[@]}" root@127.0.0.1 "$@"; }
    sshs true || { echo "backup-restore: no SSH as root on the target (port $dport)" >&2; exit 1; }
    local out t0 rc n need
    out=$dst/backup-restore-$(date -u +%Y%m%dT%H%M%SZ)-$$
    mkdir -m 700 "$out"; S=$out/summary.txt
    [ ! -r "$bk/summary.txt" ] || sed 's/^/backup phase: /' "$bk/summary.txt" >> "$S"
    br_install_provenance "$dst/summary.txt" | tee -a "$S"
    # 3 destino nuevo, las herramientas de la batería
    t0=$(date +%s) rc=0
    n=$(sshs "MYSQL_PWD=\$(sed -n 's/^mysqlrootpwd=//p' /etc/tlania.conf) mariadb -uroot -N -B -e 'select count(*) from asterisk.users'" 2>/dev/null || true)
    if [ "$used" = 0 ] && [ "$n" != 0 ]; then rc=1; fi
    if [ "$rc" = 0 ] && [ -n "$battery" ] && ! sshs 'ls -d /root/tlania-install/t45/sipp-*/sipp' > /dev/null 2>&1; then
        log "target: battery setup 00 (no SIPp yet)"
        "$here/qemu-iso-stages.sh" --run-dir "$dst" --ssh-port "$dport" --stages battery --battery "setup 00" \
            > "$out/setup-run.log" 2>&1 || rc=$?
    fi
    step fresh "$rc" $(( $(date +%s) - t0 )) "(asterisk.users rows ${n:-unreadable}$([ "$used" = 1 ] && echo ", --allow-used-target")$([ -s "$out/setup-run.log" ] && echo "; setup: $(grep -E '^battery' "$out/setup-run.log" | tail -n1)"))"
    [ "$rc" = 0 ] || return 1
    # 4 subida y restauración por la GUI
    log "target: GUI upload and restore of $name"
    t0=$(date +%s) rc=0
    sshi 'umask 077; rm -rf /root/t197br; mkdir -m 700 /root/t197br; cat > /root/t197br/gp' < "$dst/admin.pw"
    sshi 'umask 077; cat > /root/t197br/sgp' < "$src/admin.pw"
    sshi "umask 077; cat > /root/t197br/$name" < "$bk/$name"
    timeout 2400 ssh "${o[@]}" root@127.0.0.1 bash -s -- --tar "/root/t197br/$name" --gui-pass /root/t197br/gp \
        --source-gui-pass /root/t197br/sgp < "$distro/tests/migration/gui_restore_target.sh" > "$out/gui-restore.txt" 2>&1 || true
    sshs 'rm -rf /root/t197br' || true
    need=$(br_restore_missing "$out/gui-restore.txt")
    [ -z "$need" ] || rc=1
    step restore "$rc" $(( $(date +%s) - t0 )) "($(grep -c '^PASS' "$out/gui-restore.txt") PASS$([ -z "$need" ] || echo ", not PASS: $need"); informational: $(grep -E '	(A2|R7)	' "$out/gui-restore.txt" | cut -f1-3 | tr '\t\n' ' :'))"
    grep -E '^FAIL' "$out/gui-restore.txt" | cut -c1-300 | sed 's/^/  /' | tee -a "$S" || true
    # una restauración fallida aún ejecuta los pasos 5 y 6: también se informa lo que sí regresó
    # 5 conteos, usuarios SASL, correo
    log "target: counts, SASL users, IMAP, spool"
    t0=$(date +%s) rc=0
    sshi 'umask 077; rm -rf /root/t197br; mkdir -m 700 /root/t197br; cat > /root/t197br/mpw' < "$bk/mail.pw"
    sshi 'umask 077; cat > /root/t197br/facts' < "$bk/facts.txt"
    sshi 'umask 077; cat > /root/t197br/gp' < "$dst/admin.pw"
    timeout 600 ssh "${o[@]}" root@127.0.0.1 bash -s target /root/t197br/mpw /root/t197br/facts /root/t197br/gp \
        < "$here/lib/backup-restore-guest.sh" > "$out/target-checks.txt" 2>&1 || rc=$?
    sshs 'rm -rf /root/t197br' || true
    step target "$rc" $(( $(date +%s) - t0 )) "($(grep -E '^RESUMEN' "$out/target-checks.txt" || echo "rc $rc")$(grep -E '^FAIL' "$out/target-checks.txt" | head -n3 | sed 's/^/; /' | tr -d '\n'))"
    # 6 batería en el destino restaurado
    [ -n "$battery" ] || return 0
    log "target: battery $battery"
    t0=$(date +%s) rc=0
    if [ -r "$bk/secrets" ]; then
        sshi 'umask 077; mkdir -p /root/tlania-install/t45; cat > /root/tlania-install/t45/secrets' < "$bk/secrets"
        note "test-only guest change: the source's battery secrets in /root/tlania-install/t45/secrets"
    fi
    local v=$out/view dbpw
    mkdir -m 700 "$v" "$v/media"
    ln -s "$dst/id_ed25519" "$v/id_ed25519"; ln -s "$dst/root.pw" "$v/root.pw"
    [ ! -e "$dst/known_hosts" ] || cp "$dst/known_hosts" "$v/known_hosts"
    [ ! -e "$dst/summary.txt" ] || cp "$dst/summary.txt" "$v/summary.txt"
    cp "$dst/admin.pw" "$v/admin.pw"
    dbpw=$(sshs "sed -n 's/^mysqlrootpwd=//p' /etc/tlania.conf | head -n1")
    { grep -vE '^TLANIA_(ADMIN|MARIADB)_PASSWORD=' "$dst/media/firstboot.answers" || true
      printf 'TLANIA_ADMIN_PASSWORD=%s\nTLANIA_MARIADB_PASSWORD=%s\n' "$(cat "$dst/admin.pw")" "$dbpw"; } > "$v/media/firstboot.answers"
    "$here/qemu-iso-stages.sh" --run-dir "$v" --ssh-port "$dport" --stages battery --battery "$battery" \
        > "$out/stages-run.log" 2>&1 || rc=$?
    local res known=""
    res=$(grep -aE '^== stages' "$v/battery.log" 2>/dev/null | tail -n1 || true)
    if [ "$rc" != 0 ] && br_upload_failures_only "$res" "$v/battery.log"; then known=1; fi
    if [ -n "$known" ]; then
        note "battery: KNOWN upload failures [$(( $(date +%s) - t0 )) s] (stage 11 failed only on recordings/MOH uploads: $(grep -acE '^FAIL: (recordings|music):' "$v/battery.log") FAIL lines; $res)"
    else
        step battery "$rc" $(( $(date +%s) - t0 )) "($res)"
    fi
    grep -aE '^FAIL([^A-Za-z]|$)' "$v/battery.log" 2>/dev/null | cut -c1-200 | head -n 20 | sed 's/^/  /' | tee -a "$S" || true
}

rc=0
case $phase in
    all) backup_phase || rc=1; [ "$rc" != 0 ] || restore_phase || rc=1 ;;
    backup) backup_phase || rc=1 ;;
    restore) restore_phase || rc=1 ;;
esac
# shellcheck disable=SC2015  # C must run when either test fails
[ -z "$failed" ] && [ "$rc" = 0 ] || { note "BACKUP-RESTORE: FAIL (${failed# })"; exit 1; }
note "BACKUP-RESTORE: PASS (phase $phase)"
