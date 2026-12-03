#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# vm_pin.sh: R11 del ensayo de migración en el destino Tlania, como root: marca el buzón de voz (*97)
# con el PIN del origen y verifica que Asterisk reproduce un mensaje que fue importado (uno que
# existía en el buzón antes de la llamada), no solo un aviso.
#
#   vm_pin.sh BOX PINFILE
#
# BOX      buzón (contexto por omisión), p. ej. 7902 (la segunda extensión de la batería)
# PINFILE  archivo 0600 cuya primera línea es el PIN de buzón de voz de origen de BOX (nunca en argv)
#
# La llamada es un canal Local originado desde la CLI: *97 sin identificador de llamante pide el
# buzón (vm-login), luego la contraseña; el lado Local;1 envía "BOX#", "PIN#" y "1" (escuchar)
# como DTMF y se mantiene unos segundos para que el primer mensaje comience a reproducirse.
# Salida: una línea "vm_pin<TAB>ok|fail<TAB>detail"; exit 0 = se reprodujo un mensaje importado.
# Sustituciones para la autoprueba (sin Asterisk): ASTERISK (binario CLI), VM_SPOOL (spool de
# buzón de voz), AST_LOG (registro completo de Asterisk), VM_PIN_WAIT (segundos de espera de la llamada).
set -u
LC_ALL=C; export LC_ALL
box=${1:-} pinf=${2:-}
case $box in ''|*[!0-9]*) echo "usage: vm_pin.sh BOX PINFILE (BOX numeric)" >&2; exit 2 ;; esac
[ -r "$pinf" ] || { echo "vm_pin.sh: PINFILE not readable" >&2; exit 2; }
pin=$(head -n1 "$pinf" | tr -d '\r\n')
case $pin in ''|*[!0-9]*) printf 'vm_pin\tfail\tno numeric PIN for mailbox %s in PINFILE\n' "$box"; exit 1 ;; esac
AST=${ASTERISK:-asterisk}
SPOOL=${VM_SPOOL:-/var/spool/asterisk/voicemail}/default/$box
LOG=${AST_LOG:-/var/log/asterisk/full}
WAIT=${VM_PIN_WAIT:-25}

# mensajes que existen antes de la llamada: los importados (la batería aún no se ha ejecutado)
before=$(find "$SPOOL" -path '*/msg[0-9]*.txt' -type f 2> /dev/null | sed 's/\.txt$//' | sort)
[ -n "$before" ] || { printf 'vm_pin\tfail\tmailbox %s has no message before the call (import missing?)\n' "$box"; exit 1; }
[ -f "$LOG" ] || { printf 'vm_pin\tfail\tAsterisk log %s not found\n' "$LOG"; exit 1; }
mark=$(stat -c %s "$LOG")

# w = pausa de 0.5 s de SendDTMF; las pausas finales mantienen la llamada mientras se reproduce el mensaje
dtmf="wwwwww${box}#wwww${pin}#wwwwww1wwwwwwwwwwwwwwww"
"$AST" -rx "channel originate Local/*97@from-internal/n application SendDTMF $dtmf" > /dev/null 2>&1 ||
    { printf 'vm_pin\tfail\tasterisk -rx channel originate failed\n'; exit 1; }
slice() { tail -c +"$((mark + 1))" "$LOG" 2> /dev/null; }
played=""
for _ in $(seq 1 "$WAIT"); do
    played=$(slice | grep -oE "$SPOOL/(INBOX|Old|[A-Za-z]+)/msg[0-9]+" | head -n1)
    [ -n "$played" ] && break
    sleep 1
done
bad=$(slice | grep -cE 'vm-incorrect|Incorrect password|Unable to open|Couldn.t find mailbox')
if [ -z "$played" ]; then
    printf 'vm_pin\tfail\tno message of mailbox %s played within %ss (incorrect-PIN/error lines: %s)\n' "$box" "$WAIT" "$bad"; exit 1
fi
# el archivo reproducido debe ser uno de los mensajes que existían antes de la llamada (la carpeta puede cambiar
# tras escuchar: se compara por la carpeta vista en el registro, que es donde estaba al reproducirse)
if printf '%s\n' "$before" | grep -qxF "$played"; then
    printf 'vm_pin\tok\tmailbox %s with the source PIN: played imported %s (%s message(s) before the call)\n' "$box" "${played#"$SPOOL"/}" "$(printf '%s\n' "$before" | grep -c .)"
    exit 0
fi
printf 'vm_pin\tfail\tplayed %s, not one of the %s message(s) present before the call\n' "${played#"$SPOOL"/}" "$(printf '%s\n' "$before" | grep -c .)"
exit 1
