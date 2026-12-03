#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# shellcheck disable=SC2015,SC2012  # ok/bad always return 0; ls lists only run directories the harness names
# resilience_battery_log_test.sh: lab/resilience.sh conserva la evidencia de batería de cada evento.
# lab/qemu-iso-stages.sh vuelve a escribir DIR/battery.log en cada ejecución, así que sin una copia el detalle
# del fallo de batería de un evento anterior se pierde con el siguiente evento. Se verifica con sustitutos de
# ssh y qemu-iso-stages.sh (dos reinicios, sin invitado):
#   1. cada directorio de evento contiene su propio battery.log (el de reboot-1 no es el de reboot-2)
#   2. la línea de resumen de una batería fallida nombra sus primeras líneas FAIL de ese registro
# Necesita bash. Sin root, sin red, sin QEMU.
set -u
d=$(cd "$(dirname "$0")/../.." && pwd)
pass=0 failed=0
ok()  { pass=$((pass + 1)); echo "ok   - $*"; }
bad() { failed=$((failed + 1)); echo "FAIL - $*"; }
t=$(mktemp -d); trap 'rm -rf "$t"' EXIT

# una copia del arnés, con un sustituto del ejecutor de batería junto a resilience.sh
mkdir -p "$t/tree/lab/lib" "$t/tree/iso/lib" "$t/fake"
cp "$d/lab/resilience.sh" "$t/tree/lab/"
cp "$d/lab/lib/soak.sh" "$d/lab/lib/resilience-checks.sh" "$t/tree/lab/lib/"
cp "$d/iso/lib/guest-checks.sh" "$t/tree/iso/lib/"
cat > "$t/tree/lab/qemu-iso-stages.sh" <<'EOF'
#!/bin/bash
# sustituto: --run-dir DIR ...; escribe DIR/battery.log como el ejecutor real, un marcador por llamada
while [ $# -gt 0 ]; do [ "$1" = --run-dir ] && dir=$2; shift; done
n=$(( $(cat "$dir/battery-calls" 2>/dev/null || echo 0) + 1 )); echo "$n" > "$dir/battery-calls"
printf 'PASS: something\nFAIL: marker call %s\n' "$n" > "$dir/battery.log"
echo "battery (11): FAIL rc=1 (== T6 RESULT: PASS=1 FAIL=1 SKIP=0 ==) [1s]"
exit 1
EOF
chmod +x "$t/tree/lab/qemu-iso-stages.sh"
cat > "$t/fake/ssh" <<'EOF'
#!/bin/bash
nostdin=0
while [ $# -gt 0 ]; do a=$1; shift; [ "$a" = -n ] && nostdin=1; [ "$a" = root@127.0.0.1 ] && break; done
cmd="$*"
[ "$nostdin" = 1 ] || cat > /dev/null
case $cmd in
    *"core show channels count"*) printf '0 active channels\n0 active calls\n' ;;
    *boot_id*) cat "$FAKE_BOOT" ;;
    *"systemctl reboot"*) echo "boot-$RANDOM-$$" > "$FAKE_BOOT" ;;
    "bash -s"*) echo "RESUMEN: PASS=5 FAIL=0" ;;
esac
exit 0
EOF
chmod +x "$t/fake/ssh"
mkdir -m 700 "$t/run"
: > "$t/run/id_ed25519"; : > "$t/run/root.pw"; : > "$t/run/admin.pw"
echo first-boot > "$t/boot"

out=$(PATH="$t/fake:$PATH" FAKE_BOOT=$t/boot \
    timeout 60 bash "$t/tree/lab/resilience.sh" --run-dir "$t/run" --ssh-port 1 --reboots 2 --resets 0 \
    --battery 11 --boot-timeout 20 2>&1); rc=$?
res=$(ls -d "$t/run"/resilience-* 2>/dev/null | head -1)
[ "$rc" = 1 ] && grep -q '^RESILIENCE: FAIL (reboot-1/battery-11 reboot-2/battery-11)' <<< "$out" &&
    ok "two failing battery runs: RESILIENCE: FAIL" || bad "rc $rc: $out"

# 1. cada evento conserva su propio battery.log
if [ -n "$res" ] && grep -qx 'FAIL: marker call 1' "$res/reboot-1/battery.log" 2>/dev/null &&
   grep -qx 'FAIL: marker call 2' "$res/reboot-2/battery.log" 2>/dev/null; then
    ok "each event directory keeps its own battery.log"
else bad "battery.log per event: $(ls "$res"/reboot-* 2>&1 | tr '\n' ' ')"; fi

# 2. el resumen nombra las líneas de batería que fallan
if grep -q '^reboot-1 battery-11: FAIL .*FAIL: marker call 1' "$res/summary.txt" 2>/dev/null &&
   grep -q '^reboot-2 battery-11: FAIL .*FAIL: marker call 2' "$res/summary.txt" 2>/dev/null; then
    ok "summary names each event's first battery FAIL lines"
else bad "summary: $(cat "$res/summary.txt" 2>&1)"; fi

echo "RESUMEN: PASS=$pass FAIL=$failed"
[ "$failed" = 0 ]
