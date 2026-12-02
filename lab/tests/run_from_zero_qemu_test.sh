#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# shellcheck disable=SC2015,SC2016  # ok/bad always return 0; literal $ in fake scripts
# lab/run-from-zero-qemu.sh (constructor sobre QEMU) contra un sustituto de lab/qemu-builder.sh
# cuyo "ssh" ejecuta el comando del invitado en esta máquina (árbol de trabajo redirigido a un
# directorio temporal): la etiqueta se clona aquí y solo ese clon llega al invitado, donde el
# lab/from-zero.sh real ejecuta etapas falsas; los pasos se ejecutan en orden (clone, revert + start, guest,
# results, stop); el token solo viaja por el stdin de ssh; --to-stage 2 se detiene tras el bootstrap
# con run.status partial; una etapa fallida sale con 1 nombrando el paso y aun así descarga los
# resultados y detiene el constructor. Sin QEMU, sin red.
set -u
# shellcheck source=lab/tests/lib.sh
. "$(dirname "$0")/lib.sh"

W=$(mktemp -d)
trap 'rm -rf "$W"' EXIT
export FAKE_LOG=$W/calls.log W
TAG=tlania-0.1.0-alpha.3-rc1
TOKEN='TOKEN-SECRET-XYZ'

# un repositorio tlania-distro con el from-zero.sh real y etapas falsas, con etiqueta
R=$W/repo
mkdir -p "$R/lab/lib"
cp "$LAB_TOP/lab/from-zero.sh" "$R/lab/from-zero.sh"
cat > "$R/lab/lib/from-zero-stages.sh" <<'EOF'
for s in preflight bootstrap clone fetch build repo seam iso report; do
    eval "fz_stage_$s() { echo 'fake stage $s'; touch \"\$FZ_RUN/$s.ran\"; [ \"\${FAKE_FAIL:-}\" != $s ]; }"
done
EOF
git -C "$R" init -q
git -C "$R" add -A
git -C "$R" -c user.name=t -c user.email=t@example.invalid commit -q -m fixture
git -C "$R" tag "$TAG"
echo later > "$R/later"
git -C "$R" add later
git -C "$R" -c user.name=t -c user.email=t@example.invalid commit -q -m after-the-tag

# constructor sustituto: registra su argv; "ssh" conserva su stdin y ejecuta el comando aquí
cat > "$W/builder.sh" <<'EOF'
#!/bin/bash
printf 'builder %s\n' "$*" >> "$FAKE_LOG"
[ "$1" = ssh ] || exit "${FAKE_BUILDER_RC:-0}"
n=$(ls "$W"/ssh-stdin-* 2>/dev/null | wc -l)
cmd=${2//\/srv\/tlania-from-zero/$W/srv}
tee "$W/ssh-stdin-$n" | bash -c "$cmd"
EOF
chmod +x "$W/builder.sh"
export TLANIA_FZ_QEMU_BUILDER=$W/builder.sh

reset() { : > "$FAKE_LOG"; rm -rf "$W"/ssh-stdin-* "$W/srv"; }
rfq() { bash "$LAB_TOP/lab/run-from-zero-qemu.sh" --repo "$R" "$@"; }

# 1. uso y ejecución en seco
rfq > /dev/null 2>&1 < /dev/null; [ $? -eq 2 ] && ok "no --tag: exit 2" || bad "no --tag"
rfq --tag "$TAG" --to-stage 9 > /dev/null 2>&1 < /dev/null; [ $? -eq 2 ] && ok "--to-stage 9: exit 2" || bad "--to-stage 9"
reset
rfq --tag "$TAG" --dry-run > "$W/d.out" 2>&1 < /dev/null
rc=$?
[ "$rc" -eq 0 ] && [ ! -s "$FAKE_LOG" ] && [ "$(sed -n 's/^[0-9] //p' "$W/d.out" | tr '\n' ' ')" = "clone rollback guest results stop " ] &&
    ok "--dry-run: exit 0, steps listed, no builder call" || bad "--dry-run (rc=$rc)"

# 2. ejecución completa con el token
reset
printf '%s\n' "$TOKEN" | rfq --tag "$TAG" --out "$W/o1" --token-stdin > "$W/1.out" 2>&1
rc=$?
[ "$rc" -eq 0 ] && ok "full run exits 0" || bad "full run (rc=$rc: $(tail -3 "$W/1.out"))"
[ "$(tail -n +2 "$W/o1/run-timings.tsv" | cut -f1 | tr '\n' ' ')" = "clone rollback guest results stop " ] &&
    ok "run-timings.tsv: clone rollback guest results stop" || bad "steps: $(cut -f1 "$W/o1/run-timings.tsv" | tr '\n' ' ')"
[ "$(cut -d' ' -f2 "$FAKE_LOG" | tr '\n' ' ')" = "revert start ssh ssh stop " ] &&
    ok "builder: revert, start, ssh (guest), ssh (results), stop" || bad "builder calls: $(cut -d' ' -f2 "$FAKE_LOG" | tr '\n' ' ')"
[ "$(cat "$W/o1/run.status" 2>/dev/null)" = complete ] && [ "$(tail -n +2 "$W/o1/timings.tsv" | wc -l)" -eq 9 ] &&
    ok "guest results fetched: run.status complete, 9 stage timings" || bad "results: $(cat "$W/o1/run.status" 2>/dev/null)"
[ "$(git -C "$W/srv/src/tlania-distro" rev-parse HEAD 2>/dev/null)" = "$(git -C "$R" rev-parse "$TAG")" ] && [ ! -e "$W/srv/src/tlania-distro/later" ] &&
    ok "the guest got the clone at the tag (not the branch tip)" || bad "guest clone"
[ "$(cd "$W/srv" && find . -mindepth 1 -maxdepth 2 ! -path './run/*' | sort | tr '\n' ' ')" = "./run ./src ./src/tlania-distro " ] &&
    ok "nothing else reached the guest work tree" || bad "guest tree: $(cd "$W/srv" && find . -mindepth 1 -maxdepth 2 | tr '\n' ' ')"
[ "$(head -1 "$W/ssh-stdin-0")" = "$TOKEN" ] && ok "token: first line of the guest ssh stdin" || bad "token not on the guest stdin"
! grep -q "$TOKEN" "$FAKE_LOG" "$W/o1/run-from-zero.log" "$W/1.out" "$W/o1/from-zero.log" &&
    ok "token in no argv, log or result" || bad "token leaked"

# 3. --to-stage 2: preflight + bootstrap, luego una parada que no ejecuta nada
reset
rfq --tag "$TAG" --out "$W/o2" --to-stage 2 > "$W/2.out" 2>&1 < /dev/null
rc=$?
[ "$rc" -eq 0 ] && ok "--to-stage 2 exits 0" || bad "--to-stage 2 (rc=$rc: $(tail -3 "$W/2.out"))"
[ "$(cat "$W/o2/run.status" 2>/dev/null)" = "partial (to-stage 2)" ] && ok "run.status: partial (to-stage 2)" || bad "run.status: $(cat "$W/o2/run.status" 2>/dev/null)"
[ "$(tail -n +2 "$W/o2/timings.tsv" | cut -f1 | tr '\n' ' ')" = "preflight bootstrap " ] && ok "timings: preflight bootstrap only" || bad "timings: $(cat "$W/o2/timings.tsv")"
# shellcheck disable=SC2012  # marker names are fixed words; ls gives them sorted on one line
[ "$(cd "$W/o2" && ls ./*.ran | tr '\n' ' ')" = "./bootstrap.ran ./preflight.ran " ] && ok "no stage after 2 ran" || bad "stages ran: $(cd "$W/o2" && ls ./*.ran)"
grep -q 'stopped after stage 2 as asked' "$W/o2/from-zero.log" && ok "from-zero.log says the run stopped after stage 2" || bad "stop note"
[ ! -e /dev/shm/tlania-fz-to-stage.sh ] && ok "the stage shim is removed" || bad "shim left in /dev/shm"

# 4. una etapa fallida
reset
FAKE_FAIL=build rfq --tag "$TAG" --out "$W/o3" > "$W/3.out" 2>&1 < /dev/null
rc=$?
[ "$rc" -eq 1 ] && grep -q 'FAILED at step guest' "$W/3.out" && ok "failing stage: exit 1, step guest named" || bad "failing stage (rc=$rc)"
[ "$(cat "$W/o3/run.status" 2>/dev/null)" = "failed 5 build" ] && ok "results fetched after the failure (failed 5 build)" || bad "results after failure"
tail -1 "$FAKE_LOG" | grep -q '^builder stop' && ok "the builder is stopped after a failure" || bad "no stop after failure"

# 5. una etiqueta que el repositorio no tiene: sin llamada al constructor
reset
rfq --tag tlania-9.9.9-rc9 --out "$W/o4" > "$W/4.out" 2>&1 < /dev/null
rc=$?
[ "$rc" -eq 1 ] && [ ! -s "$FAKE_LOG" ] && grep -q 'FAILED at step clone' "$W/4.out" && ok "unknown tag: exit 1 at clone, builder untouched" || bad "unknown tag (rc=$rc)"

# 6. un constructor que no revierte: el invitado nunca se ejecuta
reset
FAKE_BUILDER_RC=1 rfq --tag "$TAG" --out "$W/o5" > "$W/5.out" 2>&1 < /dev/null
rc=$?
[ "$rc" -eq 1 ] && ! grep -q '^builder ssh' "$FAKE_LOG" && grep -q 'FAILED at step rollback' "$W/5.out" && ok "failed revert: exit 1, no guest command" || bad "failed revert (rc=$rc)"

grep -q '^: > /run/tlania-throwaway-builder' "$LAB_TOP/lab/run-from-zero-qemu.sh" &&
    ok "the guest payload marks the reverted builder as throwaway (/run/tlania-throwaway-builder)" ||
    bad "the guest payload does not mark the reverted builder as throwaway"

summary
