#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# vm_pin.sh: R11 of the T18.5 rehearsal on the Tlania target, as root: dial the voicemail (*97)
# with the source's PIN and check that Asterisk plays a message that was imported (one that
# existed in the mailbox before the call), not a prompt only.
#
#   vm_pin.sh BOX PINFILE
#
# BOX      mailbox (default context), e.g. 7902 (the battery's second extension)
# PINFILE  0600 file whose first line is the source's voicemail PIN of BOX (never in argv)
#
# The call is a Local channel originated from the CLI: *97 without a caller ID asks for the
# mailbox (vm-login), then the password; the Local;1 side sends "BOX#", "PIN#" and "1" (listen)
# as DTMF and stays up a few seconds so the first message starts playing.
# Output: one line "vm_pin<TAB>ok|fail<TAB>detail"; exit 0 = an imported message was played.
# Overrides for the self-test (no Asterisk needed): ASTERISK (CLI binary), VM_SPOOL (voicemail
# spool), AST_LOG (Asterisk full log), VM_PIN_WAIT (seconds to wait for the call).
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

# messages that exist before the call: the imported ones (the battery has not run yet)
before=$(find "$SPOOL" -path '*/msg[0-9]*.txt' -type f 2> /dev/null | sed 's/\.txt$//' | sort)
[ -n "$before" ] || { printf 'vm_pin\tfail\tmailbox %s has no message before the call (import missing?)\n' "$box"; exit 1; }
[ -f "$LOG" ] || { printf 'vm_pin\tfail\tAsterisk log %s not found\n' "$LOG"; exit 1; }
mark=$(stat -c %s "$LOG")

# w = 0.5 s pause of SendDTMF; the trailing pauses keep the call up while the message plays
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
# the played file must be one of the messages that existed before the call (folder may change
# after listening: compare by the folder seen in the log, which is where it was when played)
if printf '%s\n' "$before" | grep -qxF "$played"; then
    printf 'vm_pin\tok\tmailbox %s with the source PIN: played imported %s (%s message(s) before the call)\n' "$box" "${played#"$SPOOL"/}" "$(printf '%s\n' "$before" | grep -c .)"
    exit 0
fi
printf 'vm_pin\tfail\tplayed %s, not one of the %s message(s) present before the call\n' "${played#"$SPOOL"/}" "$(printf '%s\n' "$before" | grep -c .)"
exit 1
