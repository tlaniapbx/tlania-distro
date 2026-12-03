#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# load_source.sh: carga el origen de prueba (b) con datos y escribe expected.env, los valores que
# assert_import.sh verifica en el destino Tlania tras la importación.
#
#   load_source.sh --out DIR [--dry-run]
#
# Los datos se crean mediante las rutas GUI/API que la batería real-server ya usa
# (tlaniaPBX/tests/real-server: 01_extensions.sh extensiones, 04_objects.sh grupo de timbrado, cola,
# IVR, anuncio, ruta entrante..., 03_call_cdr_recording.sh una llamada con CDR y grabación,
# 05_telephony.sh "vm cf dnd" un mensaje de buzón de voz y entradas astdb de desvío/DND).
# Lo que la batería no crea (un buzón con mensajes, una regla de firewall personalizada y una entrada de
# whitelist, un usuario de port-knock, un segundo usuario de GUI con menús restringidos, una grabación
# personalizada de IVR, una entrada ignoreip de fail2ban) viene de LOAD_EXTRA, un script local que el operador
# del laboratorio escribe para el invitado (se ejecuta como root en el origen; no es parte del repositorio porque
# contiene decisiones del laboratorio). El 09_cleanup.sh de la batería nunca se ejecuta aquí.
#
# Entorno: SRC, SRCUSER, SRC_SSHPASS_FILE (o SSHPASS_FILE) como rehearse.sh; BATTERY (vm.sh;
# por omisión el clon de tlaniaPBX junto a este repositorio); LOAD_STAGES (por omisión "setup 00 01 04 03 05");
# T05 (por omisión "vm cf dnd ivr"); LOAD_EXTRA (script local opcional); SOURCE_TZ (zona horaria IANA
# opcional fijada en el origen antes de cargar, normalmente la del destino: las filas CDR conservan la hora local).
# Parámetros copiados a expected.env (no secretos; la sonda los usa): FW_RULE_PORT,
# FW_WHITELIST_IP, F2B_IGNOREIP, GUI_USER2, GUI_USER2_ALLOWED_MENU, GUI_USER2_FORBIDDEN_MENU,
# IVR_SOUND (nombre de archivo de la grabación del IVR, para R10).
# Los secretos (GUI_ADMIN_PASSWORD, GUI_USER2_PASSWORD) van en DIR/secrets.env (0600), escrito por el
# operador; este script solo verifica su modo. Cuentas IMAP para los snapshots: IMAP_ACCOUNTS.
set -u
LC_ALL=C; export LC_ALL
# shellcheck source=tests/migration/lib.sh
. "$(dirname "$0")/lib.sh"
umask 077
OUT=""
while [ $# -gt 0 ]; do
    case $1 in
        --out) OUT=${2:-}; shift 2 || exit 2 ;;
        --dry-run) DRY_RUN=1; shift ;;
        *) sed -n '2,25p' "$0" | sed 's/^# \{0,1\}//' >&2; exit 2 ;;
    esac
done
[ -n "$OUT" ] || mig_die "--out DIR is required"
mig_host_init source
mig_check_vmids
BATTERY=${BATTERY:-$MIG_WS/tlaniaPBX/tests/real-server/vm.sh}
[ -x "$BATTERY" ] || [ "$DRY_RUN" = 1 ] || mig_die "battery not found: $BATTERY (set BATTERY)"
[ "$DRY_RUN" = 1 ] || mkdir -p "$OUT/log" || mig_die "cannot create $OUT"

if [ -n "${SOURCE_TZ:-}" ]; then
    printf '%s' "$SOURCE_TZ" | grep -Eqx '[A-Za-z0-9_+-]+(/[A-Za-z0-9_+-]+)*' || mig_die "invalid SOURCE_TZ: $SOURCE_TZ"
    # Asterisk lee la zona al iniciar: se reinicia para que las filas CDR de la carga usen la nueva zona
    mig_root source "set the source timezone (SOURCE_TZ)" "timedatectl set-timezone $SOURCE_TZ && systemctl try-restart asterisk" ||
        mig_die "cannot set the source timezone to $SOURCE_TZ"
fi
for s in ${LOAD_STAGES:-setup 00 01 04 03 05}; do
    case $s in 09) mig_die "stage 09 (cleanup) would delete the loaded data" ;; esac
    if [ "$DRY_RUN" = 1 ]; then echo "DRY [local] battery stage $s on the source${T05:+ (T05=$T05)}"; continue; fi
    # la contraseña llega a vm.sh solo por el entorno; SSHPASS_FILE se limpia (puede nombrar el del destino)
    VM=$MIG_S_HOST VMUSER=$MIG_S_USER SSHPASS=$MIG_S_PASS SSHPASS_FILE='' VMPORT=$MIG_S_PORT VMSSHOPTS=$MIG_S_OPTS T05=${T05:-vm cf dnd ivr} \
        "$BATTERY" "$s" > "$OUT/log/load-$s.log" 2>&1 || mig_die "battery stage $s failed on the source (log: $OUT/log/load-$s.log)"
done

if [ -n "${LOAD_EXTRA:-}" ]; then
    [ -r "$LOAD_EXTRA" ] || mig_die "LOAD_EXTRA not readable: $LOAD_EXTRA"
    mig_local "stage LOAD_EXTRA" mkdir -p "$OUT/.extra"
    mig_local "stage LOAD_EXTRA" cp "$LOAD_EXTRA" "$OUT/.extra/load-extra.sh"
    mig_put source "$OUT/.extra" "$RWORK/extra"
    mig_root source "lab seeds of LOAD_EXTRA" "bash $RWORK/extra/load-extra.sh; rc=\$?; rm -rf $RWORK/extra; exit \$rc" || mig_die "LOAD_EXTRA failed on the source"
    mig_local "clean" rm -rf "$OUT/.extra"
else
    echo "note: LOAD_EXTRA not set: mailbox, firewall rule, port-knock user, second GUI user and IVR recording are not seeded (R7, R10, R13, R14 will fail)"
fi

# primero los parámetros, luego los hechos del origen
params=$OUT/.params.env
if [ "$DRY_RUN" = 1 ]; then
    echo "DRY [local] write the parameters (FW_RULE_PORT ... IVR_SOUND) to $OUT/expected.env"
else
    : > "$params"
    for k in FW_RULE_PORT FW_WHITELIST_IP F2B_IGNOREIP GUI_USER2 GUI_USER2_ALLOWED_MENU GUI_USER2_FORBIDDEN_MENU IVR_SOUND; do
        printf '%s=%s\n' "$k" "${!k:-}" >> "$params"
    done
fi
mig_local "stage probe" mkdir -p "$OUT/.probe"
mig_local "stage probe" cp "$MIG_HERE/probe.sh" "$OUT/.probe/"
[ "$DRY_RUN" = 1 ] || cp "$params" "$OUT/.probe/params.env"
mig_put source "$OUT/.probe" "$RWORK/probe"
if [ "$DRY_RUN" = 1 ]; then
    mig_root source "probe.sh facts of the loaded source" "bash $RWORK/probe/probe.sh --out $RWORK/probe/facts.env --params $RWORK/probe/params.env; cat $RWORK/probe/facts.env; rm -rf $RWORK/probe"
    echo "DRY [local] append the facts to $OUT/expected.env"
else
    mig_root source "probe.sh facts of the loaded source" "bash $RWORK/probe/probe.sh --out $RWORK/probe/facts.env --params $RWORK/probe/params.env > /dev/null && cat $RWORK/probe/facts.env; rc=\$?; rm -rf $RWORK/probe; exit \$rc" > "$OUT/.facts.env" ||
        mig_die "probe failed on the source"
    cat "$params" "$OUT/.facts.env" > "$OUT/expected.env"
    rm -f "$params" "$OUT/.facts.env"
fi
mig_local "clean" rm -rf "$OUT/.probe"
if [ -f "$OUT/secrets.env" ]; then
    [ "$(stat -c %a "$OUT/secrets.env")" = 600 ] || mig_die "$OUT/secrets.env must be mode 0600"
else
    echo "note: $OUT/secrets.env not found (GUI_ADMIN_PASSWORD, GUI_USER2_PASSWORD): R7 cannot pass without it"
fi
echo "load_source: expected values in $OUT/expected.env"
