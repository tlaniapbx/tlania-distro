#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# vm_pin_test.sh: autoprueba de vm_pin.sh (R11) con una CLI de Asterisk sustituta, un spool de buzón de voz falso
# y un registro completo falso; sin Asterisk, sin red, sin root.
set -u
LC_ALL=C; export LC_ALL
HERE=$(cd "$(dirname "$0")" && pwd)
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
pass=0 fail=0
ok() { echo "PASS: $1"; pass=$((pass + 1)); }
ko() { echo "FAIL: $1"; fail=$((fail + 1)); }

SP=$T/spool; LOG=$T/full
mkdir -p "$SP/default/7902/Old" "$SP/default/7902/INBOX" "$T/bin"
: > "$SP/default/7902/Old/msg0000.txt"; : > "$SP/default/7902/Old/msg0000.gsm"
printf '79022\n' > "$T/pin"; chmod 600 "$T/pin"
# sustituto: registra su argv; PLAY selecciona lo que la "llamada" escribe en el registro
cat > "$T/bin/asterisk" <<'EOF'
#!/bin/bash
printf '%s\n' "$*" >> "$STUB_ARGS"
case ${PLAY:-} in
    '') ;;
    bad) echo "[x] VERBOSE[1] -- <Local/*97@from-internal-0001;2> Playing 'vm-incorrect.gsm' (language 'es')" >> "$AST_LOG" ;;
    *) echo "[x] VERBOSE[1] -- <Local/*97@from-internal-0001;2> Playing '$VM_SPOOL/default/7902/$PLAY.gsm' (language 'es')" >> "$AST_LOG" ;;
esac
[ "${STUB_RC:-0}" = 0 ]
EOF
chmod 755 "$T/bin/asterisk"
run() { # PLAY [args...]
    local play=$1; shift
    : > "$T/args"; echo "[x] old line $SP/default/7902/Old/msg0000 before the call" > "$LOG"
    PLAY=$play STUB_ARGS=$T/args ASTERISK=$T/bin/asterisk VM_SPOOL=$SP AST_LOG=$LOG VM_PIN_WAIT=2 \
        bash "$HERE/vm_pin.sh" "$@" > "$T/out" 2>&1
}

run Old/msg0000 7902 "$T/pin"; rc=$?
if [ $rc = 0 ] && grep -q $'^vm_pin\tok\t.*played imported Old/msg0000' "$T/out"; then ok "imported message played with the PIN: rc 0"; else ko "imported message played: rc $rc $(cat "$T/out")"; fi
if grep -q 'channel originate Local/\*97@from-internal/n application SendDTMF .*7902#.*79022#.*1' "$T/args"; then ok "dials *97 and sends mailbox, PIN and 1 as DTMF"; else ko "originate line: $(cat "$T/args")"; fi

run "" 7902 "$T/pin"; rc=$?
if [ $rc = 1 ] && grep -q 'no message of mailbox 7902 played' "$T/out"; then ok "nothing played (log line from before the call ignored): rc 1"; else ko "nothing played: rc $rc $(cat "$T/out")"; fi

run bad 7902 "$T/pin"; rc=$?
if [ $rc = 1 ] && grep -q 'incorrect-PIN/error lines: 1' "$T/out"; then ok "wrong PIN prompt reported: rc 1"; else ko "wrong PIN: rc $rc $(cat "$T/out")"; fi

run INBOX/msg0001 7902 "$T/pin"; rc=$?
if [ $rc = 1 ] && grep -q 'not one of the 1 message(s) present before the call' "$T/out"; then ok "a message that was not imported does not count: rc 1"; else ko "new message: rc $rc $(cat "$T/out")"; fi

STUB_RC=1 run Old/msg0000 7902 "$T/pin"; rc=$?
if [ $rc = 1 ] && grep -q 'channel originate failed' "$T/out"; then ok "originate failure: rc 1"; else ko "originate failure: rc $rc $(cat "$T/out")"; fi

mv "$SP/default/7902/Old/msg0000.txt" "$T/keep.txt"
run Old/msg0000 7902 "$T/pin"; rc=$?
if [ $rc = 1 ] && grep -q 'has no message before the call' "$T/out" && [ ! -s "$T/args" ]; then ok "empty mailbox: rc 1, no call"; else ko "empty mailbox: rc $rc $(cat "$T/out")"; fi
mv "$T/keep.txt" "$SP/default/7902/Old/msg0000.txt"

printf 'x\n' > "$T/badpin"
run Old/msg0000 7902 "$T/badpin"; rc=$?
if [ $rc = 1 ] && grep -q 'no numeric PIN' "$T/out" && [ ! -s "$T/args" ]; then ok "non-numeric PIN: rc 1, no call"; else ko "non-numeric PIN: rc $rc $(cat "$T/out")"; fi

run Old/msg0000 79x2 "$T/pin"; rc=$?
if [ $rc = 2 ]; then ok "non-numeric mailbox: usage rc 2"; else ko "non-numeric mailbox: rc $rc"; fi
run Old/msg0000 7902 "$T/missing"; rc=$?
if [ $rc = 2 ]; then ok "unreadable PINFILE: usage rc 2"; else ko "unreadable PINFILE: rc $rc"; fi
if ! grep -q 79022 "$T/out"; then ok "the PIN is never printed"; else ko "PIN printed: $(cat "$T/out")"; fi

echo "vm_pin_test: $pass passed, $fail failed"
[ "$fail" = 0 ]
