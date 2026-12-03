#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# shellcheck disable=SC2015,SC2016,SC2317,SC2329  # ok/bad always return 0; literal patterns; stubs called by the cut block (SC2317 on shellcheck 0.10, SC2329 on 0.11+)
# lab/pve-iso-install.sh --offline-apt "PKG..." (la fila sin conexión como un solo comando): tras el
# primer arranque y ANTES de que suba el enlace de la NIC, las verificaciones del invitado se ejecutan mediante el agente de invitado
# (sin red en absoluto: el script entra como stdin del exec del agente, la contraseña de administrador como
# stdin de su propio exec, nunca en una línea de comandos) y cada PKG se instala con apt-get
# desde los pools del medio; los resultados quedan en DIR/offline.txt, que el resumen repite,
# y un resultado sin conexión en rojo omite las etapas y el snapshot. El bloque entre los
# marcadores "offline begin/end" se recorta del script y se ejecuta con un agent_sh sustituido; las
# verificaciones de opciones ejecutan el propio script antes de que lea cualquier entorno de laboratorio. No ejecuta ninguna herramienta de red.
set -u
# shellcheck source=lab/tests/lib.sh
. "$(dirname "$0")/lib.sh"

script=$LAB_TOP/lab/pve-iso-install.sh
W=$(mktemp -d)
trap 'rm -rf "$W"' EXIT

# --- verificaciones de opciones (fallan antes de lab_init: TLANIA_LAB sin definir, sin red) -----------------------
mkdir -p "$W/rd"; : > "$W/rd/admin.pw"; : > "$W/rd/id_ed25519"
opt() { env -u TLANIA_LAB -u TLANIA_PVE_ENV bash "$script" 203 --run-dir "$W/rd" --iso i:iso/a.iso --answers i:iso/b.iso "$@" 2>&1; }
out=$(opt --offline-apt 'zerofree;reboot'); rc=$?
[ "$rc" != 0 ] && grep -q 'package name' <<<"$out" && ok "--offline-apt rejects a bad package name" || bad "--offline-apt rejects a bad package name (rc $rc: $out)"
out=$(opt --offline-apt ''); rc=$?
[ "$rc" != 0 ] && grep -q 'package name' <<<"$out" && ok "--offline-apt rejects an empty list" || bad "--offline-apt rejects an empty list (rc $rc: $out)"
out=$(opt --offline-apt 'zerofree tlania-asterisk-dev' --snapshot installed); rc=$?
grep -q 'unknown option\|package name' <<<"$out" && bad "valid --offline-apt accepted ($out)" || ok "valid --offline-apt accepted (then stops at the lab environment)"

# --- orden: el bloque sin conexión se ejecuta antes de que suba el enlace -----------------------------------
ob=$(grep -n '^# offline begin' "$script" | cut -d: -f1)
oe=$(grep -n '^# offline end' "$script" | cut -d: -f1)
up=$(grep -n "sed 's/,link_down=1//'" "$script" | cut -d: -f1)
fb=$(grep -n 'stamp firstboot-end' "$script" | cut -d: -f1)
[ -n "$ob" ] && [ -n "$oe" ] && [ -n "$up" ] && [ -n "$fb" ] && [ "$fb" -lt "$ob" ] && [ "$oe" -lt "$up" ] &&
    ok "offline block sits between the first boot and the link-up" || bad "offline block sits between the first boot and the link-up (fb=$fb begin=$ob end=$oe up=$up)"

sed -n '/^# offline begin/,/^# offline end/p' "$script" > "$W/block.sh"

# run_block NAME CHECKS_RC APT_RC PKGS: ejecuta el bloque con un agent_sh sustituido; cada llamada queda
# en $W/NAME/calls como "agent <cmd> <<stdin-file"; imprime el código de salida y el ocrc que dejó
run_block() {
    local d=$W/$1
    mkdir -p "$d/run" "$d/here/../iso/lib"
    : > "$d/calls"; printf 'secret-pw\n' > "$d/run/admin.pw"
    (
        set -euo pipefail
        # shellcheck disable=SC2034  # used by the block
        vmid=203 fw=uefi row=host run=$d/run here=$d/here offline_pkgs=$4 ocrc=0
        stamp() { echo "stamp $*" >> "$d/calls"; }
        lab_log() { :; }
        agent_sh() {
            echo "agent $1 <<${2:-}" >> "$d/calls"
            case $1 in
                'bash -s '*) echo "RESUMEN: PASS=44 FAIL=$CHK"; return "$CHK" ;;
                *apt-get*) echo "apt said"; return "$APT" ;;
            esac
            return 0
        }
        CHK=$2 APT=$3
        # shellcheck source=/dev/null
        . "$W/block.sh"
        echo "ocrc=$ocrc" >> "$d/calls"
    ) >/dev/null 2>&1
    echo $?
}

# verde: verificaciones 0, apt 0, dos paquetes
rc=$(run_block g 0 0 "zerofree tlania-asterisk-dev"); c=$W/g/calls; o=$W/g/run/offline.txt
[ "$rc" = 0 ] && ok "green: block exits 0" || bad "green: block exits 0 (rc $rc)"
grep -q 'secret-pw' "$c" && bad "green: the password never appears in an agent command" || ok "green: the password never appears in an agent command"
grep -Eq "^agent .*cat > /root/t175-admin.pw.* <<$W/g/run/admin.pw$" "$c" && ok "green: password written from the run file as stdin" || bad "green: password written from the run file as stdin ($(cat "$c"))"
grep -Eq "^agent bash -s /root/t175-admin.pw host uefi <<$W/g/here/\.\./iso/lib/guest-checks\.sh$" "$c" && ok "green: guest checks go in as stdin with pwfile, row and firmware" || bad "green: guest checks go in as stdin with pwfile, row and firmware ($(cat "$c"))"
grep -Eq '^agent .*apt-get .*install .*zerofree' "$c" && grep -Eq '^agent .*apt-get .*install .*tlania-asterisk-dev' "$c" && ok "green: apt-get install of each package" || bad "green: apt-get install of each package ($(cat "$c"))"
grep -Eq '^agent .*rm -f /root/t175-admin.pw' "$c" && ok "green: password file removed from the guest" || bad "green: password file removed from the guest"
grep -qx 'RESUMEN: PASS=44 FAIL=0' "$W/g/run/checks-offline.txt" 2>/dev/null && ok "green: checks output saved in checks-offline.txt" || bad "green: checks output saved in checks-offline.txt"
grep -qx 'offline checks RESUMEN: PASS=44 FAIL=0 rc=0' "$o" 2>/dev/null && ok "green: offline.txt has the checks line" || bad "green: offline.txt has the checks line ($(cat "$o" 2>/dev/null))"
grep -qx 'offline apt-get install zerofree rc=0' "$o" && grep -qx 'offline apt-get install tlania-asterisk-dev rc=0' "$o" && ok "green: offline.txt has one apt line per package" || bad "green: offline.txt has one apt line per package"
grep -qx 'ocrc=0' "$c" && ok "green: ocrc=0" || bad "green: ocrc=0 ($(cat "$c"))"

# verificaciones en rojo
rc=$(run_block k 1 0 "zerofree"); c=$W/k/calls; o=$W/k/run/offline.txt
[ "$rc" = 0 ] && ok "red checks: block completes" || bad "red checks: block completes (rc $rc)"
grep -qx 'offline checks RESUMEN: PASS=44 FAIL=1 rc=1' "$o" 2>/dev/null && ok "red checks: offline.txt has rc=1" || bad "red checks: offline.txt has rc=1 ($(cat "$o" 2>/dev/null))"
grep -qx 'ocrc=1' "$c" && ok "red checks: ocrc=1" || bad "red checks: ocrc=1"

# apt en rojo
rc=$(run_block a 0 100 "zerofree"); c=$W/a/calls; o=$W/a/run/offline.txt
[ "$rc" = 0 ] && ok "red apt: block completes" || bad "red apt: block completes (rc $rc)"
grep -qx 'offline apt-get install zerofree rc=100' "$o" 2>/dev/null && ok "red apt: offline.txt has rc=100" || bad "red apt: offline.txt has rc=100"
grep -qx 'ocrc=1' "$c" && ok "red apt: ocrc=1" || bad "red apt: ocrc=1"

# sin opción: ninguna llamada al agente, sin offline.txt
rc=$(run_block n 0 0 ""); c=$W/n/calls
[ "$rc" = 0 ] && ! grep -q '^agent' "$c" && [ ! -e "$W/n/run/offline.txt" ] && ok "no option: block is a no-op" || bad "no option: block is a no-op (rc $rc: $(cat "$c"))"

# --- el resumen repite offline.txt; la compuerta post-checks respeta ocrc -------------------------
sed -n '/stamp "checks-end/,/} > "\$run\/summary.txt"/p' "$script" | sed 1d > "$W/sum.sh"
r=$W/sum; mkdir -p "$r"
printf 'RESUMEN: PASS=2 FAIL=0\n' > "$r/checks.txt"; printf 'a\t1\n' > "$r/dpkg-query.txt"
printf 'x 100 a\nx 200 b\n' > "$r/timings.txt"; printf 'offline checks RESUMEN: PASS=44 FAIL=0 rc=0\n' > "$r/offline.txt"
# shellcheck disable=SC2034,SC1091  # read by the sum block, cut out of the script at run time
( set -euo pipefail; vmid=203 fw=uefi cpu=host crc=0 ocrc=0 run=$r T=$r/timings.txt; . "$W/sum.sh" ) >/dev/null 2>&1
grep -qx 'offline checks RESUMEN: PASS=44 FAIL=0 rc=0' "$r/summary.txt" 2>/dev/null && ok "summary repeats offline.txt" || bad "summary repeats offline.txt"
printf 'offline apt-get install zerofree rc=100\n' > "$r/offline.txt"
# shellcheck disable=SC2034,SC1091  # read by the sum block, cut out of the script at run time
( set -euo pipefail; vmid=203 fw=uefi cpu=host crc=0 ocrc=1 run=$r T=$r/timings.txt; . "$W/sum.sh" ) >/dev/null 2>&1
grep -qx 'result RED' "$r/summary.txt" 2>/dev/null && ok "red offline result: summary says result RED" || bad "red offline result: summary says result RED ($(cat "$r/summary.txt" 2>/dev/null))"

sed -n '/^# post-checks begin/,/^# post-checks end/p' "$script" > "$W/post.sh"
p=$W/post; mkdir -p "$p/run"; : > "$p/calls"; echo "vmid 203" > "$p/run/summary.txt"
# shellcheck disable=SC2034,SC1091  # read by the post-checks block, cut out of the script at run time
(
    set -euo pipefail
    vmid=203 ip=guest-addr fw=uefi cpu=host iso=i:iso/x.iso run=$p/run here=$p base=/nodes/n/qemu/203 crc=0 ocrc=1 stages=pages snapname=installed
    stamp() { echo "stamp $*" >> "$p/calls"; }
    lab_log() { :; }
    lab_task() { echo "task $*" >> "$p/calls"; }
    lab_wait_status() { echo "wait $*" >> "$p/calls"; }
    ssh() { echo "ssh $*" >> "$p/calls"; }
    . "$W/post.sh"
) >/dev/null 2>&1
grep -q 'snapshot\|shutdown\|^ssh' "$p/calls" && bad "red offline result: no stages, no snapshot" || ok "red offline result: no stages, no snapshot"
grep -q '^snapshot skipped (offline' "$p/run/summary.txt" && ok "red offline result: summary says why the snapshot was skipped" || bad "red offline result: summary says why the snapshot was skipped ($(cat "$p/run/summary.txt"))"

summary
