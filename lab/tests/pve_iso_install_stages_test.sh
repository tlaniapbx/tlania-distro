#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# shellcheck disable=SC2015,SC2016,SC2317,SC2329  # ok/bad always return 0; literal patterns; stubs called by the cut block (SC2317 on shellcheck 0.10, SC2329 on 0.11+)
# lab/pve-iso-install.sh --stages LIST / --snapshot NAME (cada uno como un solo comando):
# tras las verificaciones del invitado, las suites de lab/qemu-iso-stages.sh se ejecutan por un túnel SSH en
# el loopback (ese script solo se conecta allí), luego el invitado se apaga y se toma el
# snapshot con el invitado apagado. Una verificación en rojo o una suite en rojo omite el snapshot y deja el
# invitado en ejecución para inspección. El bloque entre los marcadores "post-checks" se recorta
# del script y se ejecuta con llamadas de laboratorio sustituidas; las verificaciones de opciones ejecutan el propio script antes de
# que lea cualquier entorno de laboratorio. No ejecuta ninguna herramienta de red.
set -u
# shellcheck source=lab/tests/lib.sh
. "$(dirname "$0")/lib.sh"

script=$LAB_TOP/lab/pve-iso-install.sh
W=$(mktemp -d)
trap 'rm -rf "$W"' EXIT

# --- verificaciones de opciones (fallan antes de lab_init: TLANIA_LAB sin definir, sin red) -----------------------
mkdir -p "$W/rd"; : > "$W/rd/admin.pw"; : > "$W/rd/id_ed25519"
opt() { env -u TLANIA_LAB -u TLANIA_PVE_ENV bash "$script" 206 --run-dir "$W/rd" --iso i:iso/a.iso --answers i:iso/b.iso "$@" 2>&1; }
out=$(opt --stages "pages bogus"); rc=$?
[ "$rc" != 0 ] && grep -q 'unknown stage: bogus' <<<"$out" && ok "--stages rejects an unknown suite" || bad "--stages rejects an unknown suite (rc $rc: $out)"
out=$(opt --snapshot 'bad name'); rc=$?
[ "$rc" != 0 ] && grep -q 'snapshot name' <<<"$out" && ok "--snapshot rejects a bad name" || bad "--snapshot rejects a bad name (rc $rc: $out)"
out=$(opt --stages pages --tests-ref 'a..b'); rc=$?
[ "$rc" != 0 ] && grep -q 'tests-ref: bad revision' <<<"$out" && ok "--tests-ref rejects a malformed revision" || bad "--tests-ref rejects a malformed revision (rc $rc: $out)"
out=$(opt --stages "pages funca" --snapshot installed); rc=$?
grep -q 'unknown\|snapshot name' <<<"$out" && bad "valid --stages/--snapshot accepted ($out)" || ok "valid --stages/--snapshot accepted (then stops at the lab environment)"

# --- el bloque post-checks ---------------------------------------------------------------------
sed -n '/^# post-checks begin/,/^# post-checks end/p' "$script" > "$W/block.sh"
if [ -s "$W/block.sh" ]; then ok "post-checks block found in pve-iso-install.sh"; else bad "post-checks block found in pve-iso-install.sh"; fi

# run_block NAME CRC STAGES_RC STAGES SNAPNAME [SEED]: ejecuta (TESTS_REF en el entorno: --tests-ref) el bloque en un shell estricto con sustitutos;
# las llamadas quedan en $W/NAME/calls, el resumen en $W/NAME/run/summary.txt; imprime el código de salida.
# SEED (opcional) se agrega primero a summary.txt: las líneas que dejó allí un intento anterior.
run_block() {
    local d=$W/$1
    mkdir -p "$d/run" "$d/here" "$d/bin"
    : > "$d/calls"; echo "vmid 206" > "$d/run/summary.txt"
    [ -z "${6:-}" ] || printf '%s\n' "$6" >> "$d/run/summary.txt"
    # el sustituto registra sus argumentos y escribe la línea tests-ref que escribe el script real
    printf '#!/bin/sh\necho "stages $*" >> %q\nr=gui=HEAD,battery=debian13; [ "$7" = --tests-ref ] && r=$8\necho "tests-ref $r tlania-distro 1 tlaniaPBX 2 tlania-security none" >> %q\nexit %s\n' \
        "$d/calls" "$d/run/stages.txt" "$3" > "$d/here/qemu-iso-stages.sh"
    # el túnel: un ssh falso que registra sus argumentos y sigue vivo como ssh -N
    printf '#!/bin/sh\necho "ssh $*" >> %q\necho $$ > %q\nexec sleep 30\n' "$d/calls" "$d/tunnel.pid" > "$d/bin/ssh"
    chmod +x "$d/here/qemu-iso-stages.sh" "$d/bin/ssh"
    (
        set -euo pipefail
        PATH=$d/bin:$PATH
        # shellcheck disable=SC2034  # used by the block
        vmid=206 ip=guest-addr fw=uefi cpu=Nehalem iso=i:iso/x.iso run=$d/run here=$d/here base=/nodes/n/qemu/206 crc=$2 stages=$4 snapname=$5
        # shellcheck disable=SC2034  # used by the block
        [ -z "${TESTS_REF:-}" ] || { tests_ref=$TESTS_REF tests_ref_set=1; }
        stamp() { echo "stamp $*" >> "$d/calls"; }
        lab_log() { :; }
        lab_task() { echo "task $*" >> "$d/calls"; }
        lab_wait_status() { echo "wait $*" >> "$d/calls"; }
        # shellcheck source=/dev/null
        . "$W/block.sh"
    ) >/dev/null 2>&1
    echo $?
}

# ejecución en verde, pages + snapshot
rc=$(run_block g 0 0 "pages" installed); c=$W/g/calls; s=$W/g/run/summary.txt
[ "$rc" = 0 ] && ok "green: block exits 0" || bad "green: block exits 0 (rc $rc)"
grep -Eq '^ssh .*-N .*-L 127\.0\.0\.1:[0-9]+:127\.0\.0\.1:22 .*root@guest-addr' "$c" && ok "green: tunnel to the guest's port 22 on the loopback" || bad "green: tunnel to the guest's port 22 on the loopback ($(cat "$c"))"
grep -Eq '^ssh .*-i [^ ]*/run/id_ed25519 ' "$c" && ok "green: tunnel uses the run key" || bad "green: tunnel uses the run key"
port=$(sed -En 's/^ssh .*-L 127\.0\.0\.1:([0-9]+):.*/\1/p' "$c" | head -1)
grep -Eq "^stages --run-dir [^ ]*/run --ssh-port ${port:-X} --stages pages$" "$c" && ok "green: stages run on the tunnel port" || bad "green: stages run on the tunnel port ($(cat "$c"))"
tp=$(cat "$W/g/tunnel.pid" 2>/dev/null)
[ -n "$tp" ] && ! kill -0 "$tp" 2>/dev/null && ok "green: tunnel closed after the stages" || bad "green: tunnel closed after the stages (pid '$tp')"
grep -Eq '^task POST /nodes/n/qemu/206/status/shutdown' "$c" && ok "green: guest shut down" || bad "green: guest shut down"
grep -Eq '^wait 206 qemu stopped' "$c" && ok "green: waits for stopped" || bad "green: waits for stopped"
grep -Eq '^task POST /nodes/n/qemu/206/snapshot .*snapname=installed' "$c" && ok "green: snapshot installed taken" || bad "green: snapshot installed taken"
[ "$(grep -n shutdown "$c" | cut -d: -f1)" -lt "$(grep -n 'snapname=' "$c" | cut -d: -f1 || echo 0)" ] 2>/dev/null && ok "green: snapshot after the shutdown" || bad "green: snapshot after the shutdown"
grep -qx 'stages pages rc=0' "$s" && ok "green: summary has the stages result" || bad "green: summary has the stages result ($(cat "$s"))"
grep -qx 'snapshot installed (powered off)' "$s" && ok "green: summary names the snapshot" || bad "green: summary names the snapshot"
grep -qx 'tests-ref gui=HEAD,battery=debian13 tlania-distro 1 tlaniaPBX 2 tlania-security none' "$s" &&
    ok "green: summary records the default sources" || bad "green: summary records the default sources ($(cat "$s"))"

# --tests-ref: se pasa a las etapas, se registra en el resumen
rc=$(TESTS_REF=tlania-0.1.0-alpha.3-rc1 run_block t 0 0 "pages" installed); c=$W/t/calls; s=$W/t/run/summary.txt
grep -Eq '^stages --run-dir [^ ]*/run --ssh-port [0-9]+ --stages pages --tests-ref tlania-0.1.0-alpha.3-rc1$' "$c" &&
    ok "--tests-ref: passed to qemu-iso-stages.sh" || bad "--tests-ref passed ($(cat "$c"))"
[ "$(grep -c '^tests-ref ' "$s")" = 1 ] && grep -qx 'tests-ref tlania-0.1.0-alpha.3-rc1 tlania-distro 1 tlaniaPBX 2 tlania-security none' "$s" &&
    ok "--tests-ref: summary records the revision once" || bad "--tests-ref recorded ($(cat "$s"))"

# suite en rojo: sin snapshot, invitado dejado en ejecución
rc=$(run_block r 0 1 "pages" installed); c=$W/r/calls; s=$W/r/run/summary.txt
[ "$rc" = 0 ] && ok "red suite: block completes" || bad "red suite: block completes (rc $rc)"
grep -q 'snapshot\|shutdown' "$c" && bad "red suite: no shutdown, no snapshot" || ok "red suite: no shutdown, no snapshot"
grep -qx 'stages pages rc=1' "$s" && ok "red suite: summary has rc=1" || bad "red suite: summary has rc=1"
grep -q '^snapshot skipped' "$s" && ok "red suite: summary says snapshot skipped" || bad "red suite: summary says snapshot skipped"

# verificaciones en rojo: etapas no ejecutadas, sin snapshot
rc=$(run_block k 1 0 "pages" installed); c=$W/k/calls; s=$W/k/run/summary.txt
grep -q '^stages\|^ssh\|snapshot' "$c" && bad "red checks: no stages, no snapshot" || ok "red checks: no stages, no snapshot"
grep -q '^snapshot skipped' "$s" && ok "red checks: summary says snapshot skipped" || bad "red checks: summary says snapshot skipped"

# ninguna opción: el bloque no hace nada (comportamiento previo: invitado dejado en ejecución)
rc=$(run_block n 0 0 "" ""); c=$W/n/calls; s=$W/n/run/summary.txt
[ "$rc" = 0 ] && [ ! -s "$c" ] && [ "$(cat "$s")" = "vmid 206" ] && ok "no options: block is a no-op" || bad "no options: block is a no-op (rc $rc: $(cat "$c"))"

# ejecución reanudada: una etapa reintentada y su snapshot reemplazan las líneas del intento anterior
rc=$(run_block e 0 0 "pages" installed "$(printf 'result GREEN\nstages pages rc=2\nsnapshot skipped (stages red; guest left running)')"); s=$W/e/run/summary.txt
[ "$rc" = 0 ] && ok "resumed: block exits 0" || bad "resumed: block exits 0 (rc $rc)"
[ "$(grep -c '^stages ' "$s")" = 1 ] && grep -qx 'stages pages rc=0' "$s" && ok "resumed: one stages line, the retry's rc=0" || bad "resumed: one stages line, the retry's rc=0 ($(cat "$s"))"
[ "$(grep -c '^snapshot ' "$s")" = 1 ] && grep -qx 'snapshot installed (powered off)' "$s" && ok "resumed: one snapshot line, the retry's" || bad "resumed: one snapshot line, the retry's ($(cat "$s"))"
[ "$(head -2 "$s" | paste -sd'|')" = "vmid 206|result GREEN" ] && ok "resumed: earlier non-stage lines kept in order" || bad "resumed: earlier non-stage lines kept in order ($(cat "$s"))"
left=$(cd "$W/e/run" && for f in * .[!.]*; do [ -e "$f" ] && [ "$f" != stages.txt ] && echo "$f"; done)
[ "$left" = summary.txt ] && ok "resumed: no temporary file left in the run directory" || bad "resumed: no temporary file left ($(ls -A "$W/e/run"))"

# solo snapshot (sin etapas)
rc=$(run_block o 0 0 "" installed); c=$W/o/calls
grep -q '^ssh\|^stages' "$c" && bad "snapshot only: no tunnel, no stages" || ok "snapshot only: no tunnel, no stages"
grep -Eq 'snapname=installed' "$c" && ok "snapshot only: snapshot taken" || bad "snapshot only: snapshot taken"

summary
