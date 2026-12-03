#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# rehearse.sh: el ensayo de migración como etapas con scripts: origen -> tlania-export -> transferencia ->
# tlania-import en un Tlania limpio -> comparación antes/después -> aserciones R1-R18.
#
#   rehearse.sh [--dry-run] [--out DIR] [STAGE...]
#
# El destino y las credenciales vienen solo del entorno (como tlaniaPBX/tests/real-server/vm.sh):
#   VM, VMUSER, SSHPASS_FILE (o SSHPASS), VMPORT, VMSSHOPTS          el destino Tlania
#   SRC, SRCUSER, SRC_SSHPASS_FILE (por omisión SSHPASS_FILE), SRCPORT, SRCSSHOPTS   el origen
#   VMID, SRC_VMID          ids de invitado de laboratorio opcionales; se rechazan fuera del rango del laboratorio (lab/lib.sh)
# Opcional:
#   TLANIA_EXPORT_BIN       tlania-export enviado al origen (por omisión: el clon de tlania-framework
#                           junto a este repositorio), como lo sería la descarga separada
#   TLANIA_IMPORT_BIN       un tlania-import local enviado al destino y usado en lugar del
#                           /usr/bin/tlania-import instalado (p. ej. tests/migration/stubs/tlania-import)
#   EXPORT_PASSPHRASE_FILE  cifra la exportación (--passphrase-file en ambos lados)
#   EXPORT_SKIP             elementos pasados a tlania-export --skip (separados por espacios)
#   IMPORT_OPTS             opciones extra de tlania-import (p. ej. --keep-admin-password)
#   EXPECTED, SECRETS       expected.env y secrets.env de load_source.sh (por omisión: DIR/)
#   IMAP_ACCOUNTS           archivo 0600 "address<TAB>password" para el inicio de sesión IMAP de los snapshots
#   BATTERY                 tlaniaPBX/tests/real-server/vm.sh (por omisión: el clon junto a este)
#   TLANIA_INSTALL_DIR      directorio de trabajo de la batería en ambos hosts (por omisión /root/tlania-install)
#   ROLLBACK_SECRETS        (rollback) archivo 0600 GUI_ADMIN_PASSWORD=<el propio del destino limpio>: el
#                           inicio de sesión de la GUI tras --rollback se une a rollback.txt (SKIP si no está definido)
#   ROLLBACK_TCMAINT=1      (rollback) encola un archivo de llamada tc-maint (schedtc.php) tras el fallo
#                           inyectado; el spool saliente y la cuarentena rollback-outgoing-*
#                           se listan en DIR/rollback-spool.out
#   VM_BOX                  buzón de R11 (por omisión 7902, la segunda extensión de la batería): su
#                           PIN de origen se lee del voicemail.conf del origen (vm_pin.sh)
#   KEEP_EXPORT=1           conserva la copia local de la exportación (contiene secretos; por omisión: se elimina
#                           tras el envío; el destino conserva su copia para tlania-import --dry-run)
#
# Etapas (por omisión: todas salvo load y rollback, en este orden):
#   check            herramientas locales, entorno, ambos hosts alcanzables, origen != destino, misma
#                    zona horaria en ambos (calldate del CDR es hora local; ALLOW_TZ_MISMATCH=1 solo advierte)
#   tools            envía snapshot.sh, source_unchanged.sh, probe.sh, path-map.tsv (y
#                    tlania-export al origen, TLANIA_IMPORT_BIN al destino)
#   snap-src         snapshot.sh en el origen -> DIR/snap-src (antes de la ventana de R18: su inicio de sesión
#                    IMAP puede actualizar el estado de Cyrus)
#   unchanged-before snapshot de source_unchanged.sh del origen (directorio de trabajo excluido)
#   export           tlania-export --output en el origen (cronometrado), sha256sum -c
#   unchanged-after  segundo snapshot, comparación -> DIR/unchanged.txt (R18)
#   fetch            exportación y snapshots a DIR (cronometrado); exportación validada con
#                    tlania-framework tests/tlania_export_test.sh --validate
#   push             exportación al destino (cronometrado), sha256sum -c allí
#   snap-pre         snapshot.sh --system + probe.sh en el destino antes de la importación
#   import-dry       tlania-import --dry-run -> DIR/import-dry.out
#   import           tlania-import (cronometrado) -> DIR/import.out
#   rollback         en lugar de import: TLANIA_IMPORT_FAIL_AT=sqlite, --rollback, snapshot,
#                    compare --exact con snap-pre y el inicio de sesión de la GUI del destino limpio
#                    (ROLLBACK_SECRETS) -> DIR/rollback.txt, luego una importación completa
#   snap-dst         snapshot.sh --system en el destino -> DIR/snap-dst
#   compare          compare.sh snap-src snap-dst -> DIR/compare.txt
#   probe            probe.sh en el destino -> DIR/facts.env
#   battery          R11 (vm_pin.sh: *97 con el PIN de origen reproduce un mensaje importado), luego
#                    las etapas de la batería tlaniaPBX en el destino -> DIR/battery.tsv
#   assert           assert_import.sh EXPECTED DIR -> DIR/assert.txt
#   report           DIR/summary.txt: tiempos y tamaños por paso, líneas de veredicto
#   load             (explícito) load_source.sh en el origen: datos + expected.env
# --dry-run imprime cada acción ("DRY ...") sin ejecutar nada remoto ni local; sin red.
# Exit: 0 toda etapa se ejecutó y todo veredicto pasó; 1 una etapa falló (nombrada) o un archivo de veredicto
# (unchanged.txt, compare.txt, rollback.txt, assert.txt) contiene un FAIL; 2 error de uso o de entorno.
# shellcheck disable=SC2317  # the st_* functions (and the helpers only they call) run through "st_${s//-/_}"
set -u
LC_ALL=C; export LC_ALL
# shellcheck source=tests/migration/lib.sh
. "$(dirname "$0")/lib.sh"
umask 077

usage() { sed -n '2,59p' "$0" | sed 's/^# \{0,1\}//' >&2; exit 2; }
OUT=""
while [ $# -gt 0 ]; do
    case $1 in
        --dry-run) DRY_RUN=1; shift ;;
        --out) OUT=${2:-}; shift 2 || usage ;;
        -h|--help) usage ;;
        -*) echo "rehearse.sh: unknown option: $1" >&2; usage ;;
        *) break ;;
    esac
done
ALL="check tools snap-src unchanged-before export unchanged-after fetch push snap-pre import-dry import snap-dst compare probe battery assert report"
STAGES=${*:-$ALL}
for s in $STAGES; do
    case " $ALL rollback load " in *" $s "*) ;; *) echo "rehearse.sh: unknown stage: $s" >&2; exit 2 ;; esac
done

mig_host_init target
mig_host_init source
mig_check_vmids
[ "$MIG_T_HOST" != "$MIG_S_HOST" ] || mig_die "SRC and VM name the same host: the import must never run on the source"
if [ -z "$OUT" ]; then
    if [ "$DRY_RUN" = 1 ]; then OUT=${TMPDIR:-/tmp}/tlania-rehearsal.DRY; else OUT=$(mktemp -d "${TMPDIR:-/tmp}/tlania-rehearsal.XXXXXX"); fi
fi
[ "$DRY_RUN" = 1 ] || mkdir -p "$OUT/log" || mig_die "cannot create $OUT"
EXPORT_BIN=${TLANIA_EXPORT_BIN:-$MIG_WS/tlania-framework/additionals/usr/bin/tlania-export}
EXPORT_TEST=${TLANIA_EXPORT_TEST:-$MIG_WS/tlania-framework/tests/tlania_export_test.sh}
IMPORT_BIN=${TLANIA_IMPORT_BIN:-}
IMPORT=/usr/bin/tlania-import
[ -z "$IMPORT_BIN" ] || IMPORT=$RWORK/tlania-import
BATTERY=${BATTERY:-$MIG_WS/tlaniaPBX/tests/real-server/vm.sh}
TID=${TLANIA_INSTALL_DIR:-/root/tlania-install}
VM_BOX=${VM_BOX:-7902}
case $VM_BOX in ''|*[!0-9]*) mig_die "VM_BOX must be a mailbox number" ;; esac
EXPECTED=${EXPECTED:-$OUT/expected.env}
SECRETS=${SECRETS:-$OUT/secrets.env}
PASSF=${EXPORT_PASSPHRASE_FILE:-}
MAP=$MIG_REPO/docs/migration/path-map.tsv
EXP=$RWORK/export
q=mig_q

timed_start() { T0=$(date +%s); }
timed_end() { # step bytes
    [ "$DRY_RUN" = 1 ] && return 0
    printf '%s\t%s\t%s\n' "$1" "$(($(date +%s) - T0))" "${2:--}" >> "$OUT/timings.tsv"
}
# los resultados de sondas KV remotas llegan a archivos locales; en dry-run solo se imprimen
capture() { # side description command localfile
    if [ "$DRY_RUN" = 1 ]; then mig_root "$1" "$2" "$3"; echo "DRY [local] save output to $4"; return 0; fi
    mig_root "$1" "$2" "$3" > "$4"
}

st_check() {
    local t
    for t in ssh sshpass tar sha256sum awk; do
        command -v "$t" > /dev/null || { [ "$DRY_RUN" = 1 ] && echo "DRY [local] note: $t not installed here"; } || mig_die "missing local tool: $t"
    done
    [ -r "$MAP" ] || mig_die "path map not found: $MAP"
    [ -z "$PASSF" ] || [ -r "$PASSF" ] || mig_die "EXPORT_PASSPHRASE_FILE not readable"
    mig_root source "identify the source" "id -u; . /etc/os-release; echo \"\$ID \$VERSION_ID\"; ls /etc/issabel.conf /etc/tlania.conf 2>/dev/null"
    mig_root target "identify the target" "id -u; . /etc/os-release; echo \"\$ID \$VERSION_ID\"; test -r /etc/tlania.conf"
    local stz ttz msg
    stz=$(mig_root source "timezone of the source" "$MIG_TZ_CMD")
    ttz=$(mig_root target "timezone of the target" "$MIG_TZ_CMD")
    [ "$DRY_RUN" = 1 ] && { printf '%s\n%s\n' "$stz" "$ttz"; return 0; }
    if ! msg=$(mig_tz_check "$stz" "$ttz"); then
        if [ "${ALLOW_TZ_MISMATCH:-0}" = 1 ]; then echo "WARNING: $msg"; else mig_die "$msg"; fi
    fi
}

st_tools() {
    local d=$OUT/.push-tools
    mig_local "stage tools" mkdir -p "$d"
    mig_local "copy harness" cp "$MIG_HERE/snapshot.sh" "$MIG_HERE/source_unchanged.sh" "$MIG_HERE/probe.sh" "$MAP" "$d/"
    mig_put target "$d" "$RWORK"
    if [ -n "$IMPORT_BIN" ]; then
        [ -r "$IMPORT_BIN" ] || mig_die "TLANIA_IMPORT_BIN not readable: $IMPORT_BIN"
        mig_local "stage tlania-import" cp "$IMPORT_BIN" "$d/tlania-import"
        mig_put target "$d" "$RWORK"
    fi
    [ -r "$EXPORT_BIN" ] || mig_die "tlania-export not found: $EXPORT_BIN (set TLANIA_EXPORT_BIN)"
    mig_local "stage tlania-export" cp "$EXPORT_BIN" "$d/tlania-export"
    mig_put source "$d" "$RWORK"
    mig_root source "make the tools executable" "chmod 0700 $RWORK $RWORK/*.sh $RWORK/tlania-export"
    mig_root target "make the tools executable" "chmod 0700 $RWORK $RWORK/*.sh; [ ! -f $RWORK/tlania-import ] || chmod 0700 $RWORK/tlania-import"
    mig_local "clean stage" rm -rf "$d"
}

st_unchanged_before() {
    mig_root source "snapshot of every file of the source (before)" "$RWORK/source_unchanged.sh snapshot $RWORK/unchanged-before.tsv --exclude $RWORK"
}

st_snap_src() {
    local imap=""
    if [ -n "${IMAP_ACCOUNTS:-}" ]; then
        mig_local "stage IMAP accounts" mkdir -p "$OUT/.imap"; mig_local "stage IMAP accounts" cp "$IMAP_ACCOUNTS" "$OUT/.imap/accounts"
        mig_put source "$OUT/.imap" "$RWORK/imap"; mig_local "clean stage" rm -rf "$OUT/.imap"; imap="--imap-accounts $RWORK/imap/accounts"
    fi
    mig_root source "snapshot of the migrated state (source)" "rm -rf $RWORK/snap-src; $RWORK/snapshot.sh --side source --map $RWORK/path-map.tsv --out $RWORK/snap-src $imap; rm -rf $RWORK/imap"
}

st_export() {
    local opts="" i
    [ -z "$PASSF" ] || { mig_local "stage passphrase" mkdir -p "$OUT/.pass"; mig_local "stage passphrase" cp "$PASSF" "$OUT/.pass/p"
        mig_put source "$OUT/.pass" "$RWORK/pass"; opts="--passphrase-file $RWORK/pass/p"; }
    for i in ${EXPORT_SKIP:-}; do opts="$opts --skip $($q "$i")"; done
    timed_start
    mig_root source "tlania-export (dry run, then the export)" "set -e; rm -rf $EXP $EXP.partial; $RWORK/tlania-export --output $EXP --dry-run $opts; $RWORK/tlania-export --output $EXP $opts; rm -rf $RWORK/pass"
    capture source "size of the export" "du -sb $EXP | cut -f1" "$OUT/.export-bytes"
    timed_end export "$(cat "$OUT/.export-bytes" 2> /dev/null)"
    [ -n "$PASSF" ] || mig_root source "check the export checksums" "cd $EXP && sha256sum -c --quiet SHA256SUMS"
}

st_unchanged_after() {
    mig_root source "snapshot of every file of the source (after)" "$RWORK/source_unchanged.sh snapshot $RWORK/unchanged-after.tsv --exclude $RWORK"
    capture source "compare before/after (R18)" "$RWORK/source_unchanged.sh compare $RWORK/unchanged-before.tsv $RWORK/unchanged-after.tsv" "$OUT/unchanged.txt" || VERDICT_FAIL=1
}

st_fetch() {
    timed_start
    mig_get source "$EXP" "$OUT/export"
    timed_end transfer-from-source "$(cat "$OUT/.export-bytes" 2> /dev/null)"
    mig_get source "$RWORK/snap-src" "$OUT/snap-src"
    local plain=$OUT/export
    if [ -n "$PASSF" ]; then
        plain=$OUT/export-plain
        mig_local "decrypt a local copy for the checks" sh -c "mkdir -p $($q "$plain") && gpg --batch --quiet --pinentry-mode loopback --passphrase-file $($q "$PASSF") -d $($q "$OUT")/export/*.tar.gpg | tar -C $($q "$plain") -xf -"
    fi
    mig_local "keep the manifest (no secrets)" cp "$plain/manifest.json" "$OUT/manifest.json"
    if [ -r "$EXPORT_TEST" ]; then
        mig_local "validate the export (manifest-v1)" bash "$EXPORT_TEST" --validate "$plain" "$MAP"
    else
        echo "note: $EXPORT_TEST not found: export not validated locally"
    fi
    [ "$plain" = "$OUT/export" ] || mig_local "remove the decrypted copy" rm -rf "$plain"
}

st_push() {
    timed_start
    mig_put target "$OUT/export" "$EXP"
    timed_end transfer-to-target "$(cat "$OUT/.export-bytes" 2> /dev/null)"
    [ -n "$PASSF" ] || mig_root target "check the export checksums" "cd $EXP && sha256sum -c --quiet SHA256SUMS"
    [ "${KEEP_EXPORT:-0}" = 1 ] || mig_local "delete the local copy of the export (secrets)" rm -rf "$OUT/export"
}

secrets_push() { # envía expected.env y secrets.env junto a probe.sh en el destino
    mig_local "stage probe inputs" mkdir -p "$OUT/.probe"
    if [ -r "$EXPECTED" ] || [ "$DRY_RUN" = 1 ]; then mig_local "stage expected.env" cp "$EXPECTED" "$OUT/.probe/params.env"; fi
    if [ -r "$SECRETS" ] || [ "$DRY_RUN" = 1 ]; then mig_local "stage secrets.env" cp "$SECRETS" "$OUT/.probe/secrets.env"; fi
    mig_put target "$OUT/.probe" "$RWORK/probe-in"
    mig_local "clean stage" rm -rf "$OUT/.probe"
}
probe_target() { # archivo local de salida
    secrets_push
    capture target "probe.sh facts" "touch $RWORK/probe-in/params.env $RWORK/probe-in/secrets.env; $RWORK/probe.sh --out $RWORK/facts.env --params $RWORK/probe-in/params.env --secrets $RWORK/probe-in/secrets.env > /dev/null; rm -rf $RWORK/probe-in; cat $RWORK/facts.env" "$1"
}

snap_target() { # name
    local imap=""
    # los mismos inicios de sesión IMAP que el snapshot de origen, para que mail-spool compare los conteos de mensajes
    if [ -n "${IMAP_ACCOUNTS:-}" ]; then
        mig_local "stage IMAP accounts" mkdir -p "$OUT/.imap"; mig_local "stage IMAP accounts" cp "$IMAP_ACCOUNTS" "$OUT/.imap/accounts"
        mig_put target "$OUT/.imap" "$RWORK/imap"; mig_local "clean stage" rm -rf "$OUT/.imap"; imap="--imap-accounts $RWORK/imap/accounts"
    fi
    mig_root target "snapshot of the target ($1)" "rm -rf $RWORK/$1; $RWORK/snapshot.sh --side target --system --map $RWORK/path-map.tsv --out $RWORK/$1 $imap; rm -rf $RWORK/imap"
    mig_get target "$RWORK/$1" "$OUT/$1"
}

import_src() { # ruta pasada a tlania-import
    if [ -n "$PASSF" ]; then echo "--passphrase-file $RWORK/pass/p $EXP/tlania-export-*.tar.gpg"; else echo "$EXP"; fi
}
pass_target() { [ -z "$PASSF" ] || { mig_local "stage passphrase" mkdir -p "$OUT/.pass"; mig_local "stage passphrase" cp "$PASSF" "$OUT/.pass/p"; mig_put target "$OUT/.pass" "$RWORK/pass"; }; }

st_snap_dst() { snap_target snap-dst; }
# primero la sonda: su inicio de sesión en la GUI escribe acl.db (historial acl_user_shortcut), que de otro modo diferiría
# entre snap-pre y snap-rollback (compare --exact) siempre que el destino acepte la contraseña
st_snap_pre() { probe_target "$OUT/facts-pre.env"; snap_target snap-pre; }
st_import_dry() {
    pass_target
    capture target "tlania-import --dry-run" "$IMPORT --dry-run ${IMPORT_OPTS:+$IMPORT_OPTS }$(import_src)" "$OUT/import-dry.out"
}
st_import() {
    pass_target
    timed_start
    capture target "tlania-import" "$IMPORT ${IMPORT_OPTS:+$IMPORT_OPTS }$(import_src); rc=\$?; rm -rf $RWORK/pass; exit \$rc" "$OUT/import.out"
    local rc=$?
    timed_end import "$(cat "$OUT/.export-bytes" 2> /dev/null)"
    return "$rc"
}
# tras --rollback el destino vuelve a ser el sistema limpio: su propia contraseña de admin (ROLLBACK_SECRETS,
# GUI_ADMIN_PASSWORD del destino limpio, 0600) debe abrir la GUI; el veredicto se une a rollback.txt
rollback_login() {
    local f=$OUT/facts-rollback.env v
    if [ -z "${ROLLBACK_SECRETS:-}" ]; then
        [ "$DRY_RUN" = 1 ] || echo "SKIP gui-login-after-rollback: ROLLBACK_SECRETS not set" >> "$OUT/rollback.txt"
        return 0
    fi
    [ -r "$ROLLBACK_SECRETS" ] || mig_die "ROLLBACK_SECRETS not readable"
    mig_local "stage the fresh target's GUI password" mkdir -p "$OUT/.rbs"
    mig_local "stage the fresh target's GUI password" cp "$ROLLBACK_SECRETS" "$OUT/.rbs/secrets.env"
    mig_put target "$OUT/.rbs" "$RWORK/rbs"
    mig_local "clean stage" rm -rf "$OUT/.rbs"
    capture target "probe.sh GUI login after the rollback" "$RWORK/probe.sh --out $RWORK/facts-rollback.env --secrets $RWORK/rbs/secrets.env > /dev/null; rm -rf $RWORK/rbs; cat $RWORK/facts-rollback.env" "$f"
    [ "$DRY_RUN" = 1 ] && { echo "DRY [local] rollback.txt: PASS|FAIL gui-login-after-rollback (gui_admin_login of $f)"; return 0; }
    v=$(mig_get_kv gui_admin_login "$f")
    if [ "$v" = ok ]; then echo "PASS gui-login-after-rollback: admin logs in with the fresh target's password" >> "$OUT/rollback.txt"; return 0; fi
    echo "FAIL gui-login-after-rollback: gui_admin_login=${v:-unknown}" >> "$OUT/rollback.txt"; return 1
}
st_rollback() {
    pass_target
    capture target "tlania-import with an injected failure at sqlite" "TLANIA_IMPORT_FAIL_AT=sqlite $IMPORT ${IMPORT_OPTS:+$IMPORT_OPTS }$(import_src); echo \"rc=\$?\"" "$OUT/import-fail.out"
    if [ "$DRY_RUN" != 1 ] && grep -q '^rc=0$' "$OUT/import-fail.out"; then
        echo "rollback: the injected failure did not fail the import" >&2; return 1
    fi
    # un archivo de llamada tc-maint encolado desde el estado importado no debe sobrevivir al rollback;
    # ROLLBACK_TCMAINT=1 encola uno (schedtc.php, como lo hace el dialplan de timeconditions) antes de él
    if [ "${ROLLBACK_TCMAINT:-0}" = 1 ]; then
        capture target "queue a tc-maint call file from the imported state" "runuser -u asterisk -- /var/lib/asterisk/bin/schedtc.php 60 /var/spool/asterisk/outgoing 0; echo \"schedtc rc=\$?\"; ls -l /var/spool/asterisk/outgoing" "$OUT/rollback-spool.out" || return 1
    fi
    capture target "tlania-import --rollback" "$IMPORT --rollback" "$OUT/rollback-run.out" || return 1
    local spool="echo '== /var/spool/asterisk/outgoing'; ls -l /var/spool/asterisk/outgoing; for d in /var/lib/tlania/import/report/rollback-outgoing-*; do [ -d \"\$d\" ] || continue; echo \"== \$d\"; stat -c '%a %U:%G %n' \"\$d\"; ls -l \"\$d\"; done"
    if [ "$DRY_RUN" = 1 ]; then mig_root target "outgoing spool and quarantine after the rollback" "$spool"
    else mig_root target "outgoing spool and quarantine after the rollback" "$spool" >> "$OUT/rollback-spool.out" 2>&1; fi
    snap_target snap-rollback
    mig_local "compare with the state before the import" sh -c "$($q "$MIG_HERE/compare.sh") --exact $($q "$OUT/snap-pre") $($q "$OUT/snap-rollback") > $($q "$OUT/rollback.txt")" || VERDICT_FAIL=1
    rollback_login || VERDICT_FAIL=1
    st_import
}

st_compare() {
    mig_local "resources removed by the import" sh -c "awk -F'\t' '\$1 == \"REMOVED\" { print \$2 }' $($q "$OUT/import.out") > $($q "$OUT/removed.txt")"
    mig_local "compare source and target" sh -c "$($q "$MIG_HERE/compare.sh") --removed $($q "$OUT/removed.txt") $($q "$OUT/snap-src") $($q "$OUT/snap-dst") > $($q "$OUT/compare.txt")" || VERDICT_FAIL=1
}

st_probe() { probe_target "$OUT/facts.env"; }

# bat_run STAGE T05 T11: vm.sh de la batería contra el destino; la contraseña le llega por
# el entorno (SSHPASS), nunca por argv; SSHPASS_FILE se limpia para que vm.sh no tome otra
bat_run() {
    VM=$MIG_T_HOST VMUSER=$MIG_T_USER VMPORT=$MIG_T_PORT VMSSHOPTS=$MIG_T_OPTS SSHPASS=$MIG_T_PASS SSHPASS_FILE='' \
        TLANIA_INSTALL_DIR=$TID T05=$2 T11=$3 "$BATTERY" "$1"
}

st_battery() {
    local run name stage t05 t11 rc
    [ -x "$BATTERY" ] || [ "$DRY_RUN" = 1 ] || mig_die "battery not found: $BATTERY (set BATTERY)"
    # la contraseña de admin importada y los secretos de extensiones son los del origen: la batería en el destino
    # usa el credentials.txt y t45/secrets del origen (copiados, los del destino se conservan como *.pre-import)
    # y la etapa 11 lee TLANIA_ADMIN_PW de test.env: se fija a la contraseña de admin del origen (el
    # resto de test.env, la contraseña de MariaDB del destino, se conserva; original en test.env.pre-import)
    mig_local "stage battery credentials" mkdir -p "$OUT/.bat"
    capture source "battery extension secrets of the source" "cat $TID/t45/secrets" "$OUT/.bat/secrets" || return 1
    capture source "battery GUI credentials of the source" "cat $TID/credentials.txt" "$OUT/.bat/credentials.txt" || return 1
    # R11: el PIN de buzón de voz de origen de VM_BOX (voicemail.conf), solo en un archivo 0600
    capture source "voicemail PIN of mailbox $VM_BOX (source)" "sed -n 's/^$VM_BOX *=> *\\([0-9]*\\),.*/\\1/p' /etc/asterisk/voicemail.conf | head -n1" "$OUT/.bat/vmpin" || return 1
    mig_local "stage vm_pin.sh" cp "$MIG_HERE/vm_pin.sh" "$OUT/.bat/vm_pin.sh"
    if [ "$DRY_RUN" = 1 ]; then echo "DRY [local] battery setup on the target (vm.sh setup; password in the environment, never in argv)"
    else bat_run setup "" "" > "$OUT/log/battery-setup.log" 2>&1 || { echo "battery setup failed (log/battery-setup.log)"; return 1; }; fi
    mig_put target "$OUT/.bat" "$RWORK/bat"
    mig_local "clean" rm -rf "$OUT/.bat"
    mig_root target "install the source battery credentials" "set -e; for f in $TID/credentials.txt $TID/t45/secrets; do [ ! -f \$f ] || [ -f \$f.pre-import ] || cp -p \$f \$f.pre-import; done; install -m600 $RWORK/bat/credentials.txt $TID/credentials.txt; install -m600 $RWORK/bat/secrets $TID/t45/secrets; if [ -f $TID/test.env ]; then [ -f $TID/test.env.pre-import ] || cp -p $TID/test.env $TID/test.env.pre-import; A=\$(sed -n 's/^TLANIA_ADMIN_PASSWORD=//p' $TID/credentials.txt) awk '/^TLANIA_ADMIN_PW=/ { print \"TLANIA_ADMIN_PW=\" ENVIRON[\"A\"]; next } { print }' $TID/test.env.pre-import > $TID/test.env; fi; mkdir -p -m700 $RWORK/vm_pin; install -m600 $RWORK/bat/vmpin $RWORK/bat/vm_pin.sh $RWORK/vm_pin/; rm -rf $RWORK/bat"
    [ "$DRY_RUN" = 1 ] || : > "$OUT/battery.tsv"
    # R11 primero, mientras el buzón contiene solo los mensajes importados (la etapa 05 deja nuevos)
    if [ "$DRY_RUN" = 1 ]; then
        mig_root target "R11 voicemail with the source PIN" "bash $RWORK/vm_pin/vm_pin.sh $VM_BOX $RWORK/vm_pin/vmpin"
        echo "DRY [local] battery.tsv vm_pin <rc>; detail -> log/vm_pin.log"
    else
        mig_root target "R11 voicemail with the source PIN" "bash $RWORK/vm_pin/vm_pin.sh $VM_BOX $RWORK/vm_pin/vmpin; rc=\$?; rm -rf $RWORK/vm_pin; exit \$rc" > "$OUT/log/vm_pin.log" 2>&1
        printf 'vm_pin\t%s\n' "$?" >> "$OUT/battery.tsv"
    fi
    # campos fijos STAGE:T05:T11 (el antiguo "*:*:*" tomaba "05:ivr:" por una ejecución T11: etapa 05 completa)
    for run in 02=02 03=03 05:ivr=05:ivr mail=11::mail portknock=11::xmpp_pk 11=11; do
        name=${run%%=*}
        IFS=: read -r stage t05 t11 <<< "${run#*=}"
        if [ "$DRY_RUN" = 1 ]; then echo "DRY [local] battery stage $stage${t05:+ T05=$t05}${t11:+ T11=$t11} on the target -> battery.tsv $name"; continue; fi
        bat_run "$stage" "$t05" "$t11" > "$OUT/log/battery-$name.log" 2>&1
        rc=$?; printf '%s\t%s\n' "$name" "$rc" >> "$OUT/battery.tsv"
    done
    local snd
    snd=$(mig_get_kv IVR_SOUND "$EXPECTED")
    if [ "$DRY_RUN" = 1 ]; then echo "DRY [target as root] count IVR playbacks of the imported recording (IVR_SOUND of expected.env) in /var/log/asterisk/full"; return 0; fi
    if [ -n "$snd" ]; then
        printf 'ivr_sound_played\t%s\n' "$(mig_root target "IVR playbacks" "grep -cF -- $($q "$snd") /var/log/asterisk/full")" >> "$OUT/battery.tsv"
    fi
}

st_assert() {
    mig_local "R1-R18" sh -c "$($q "$MIG_HERE/assert_import.sh") $($q "$EXPECTED") $($q "$OUT") > $($q "$OUT/assert.txt")" || VERDICT_FAIL=1
}

st_report() {
    if [ "$DRY_RUN" = 1 ]; then echo "DRY [local] write $OUT/summary.txt (timings.tsv, verdict lines of compare.txt, assert.txt, unchanged.txt)"; return 0; fi
    {
        echo "# T18.5 rehearsal $(date -u +%Y-%m-%dT%H:%M:%SZ)"
        echo "## timings (step, seconds, bytes)"; cat "$OUT/timings.tsv" 2> /dev/null
        for f in unchanged compare rollback assert; do
            [ -f "$OUT/$f.txt" ] && { echo "## $f"; grep -E '^(PASS|FAIL|SKIP|compare|assert_import|source_unchanged)' "$OUT/$f.txt"; }
        done
    } > "$OUT/summary.txt"
    cat "$OUT/summary.txt"
}

st_load() {
    mig_local "load the source (b)" env DRY_RUN="$DRY_RUN" "$MIG_HERE/load_source.sh" --out "$OUT"
}

echo "rehearse: stages: $STAGES; results in $OUT$([ "$DRY_RUN" = 1 ] && echo ' (dry run)')"
rcall=0 VERDICT_FAIL=0
for s in $STAGES; do
    echo "== $s"
    "st_${s//-/_}"; rc=$?
    if [ "$rc" != 0 ]; then echo "rehearse: stage $s failed (rc=$rc)"; rcall=1; break; fi
done
[ "$rcall" = 0 ] && [ "$VERDICT_FAIL" = 1 ] && { echo "rehearse: done, with FAIL verdicts (see compare.txt, assert.txt, unchanged.txt, rollback.txt)"; exit 1; }
[ "$rcall" = 0 ] && echo "rehearse: done"
exit $rcall
