#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# shellcheck disable=SC2015,SC2016  # ok/bad always return 0; literal $ and backticks in fixtures
# lab/run-from-zero.sh contra curl y ssh falsos: la protección de VMID rechaza antes de cualquier
# archivo de entorno o herramienta de red; los pasos se ejecutan en orden (etiqueta de propietario, rollback a "clean",
# inicio, agente, dirección, ejecución en el invitado, resultados, subida de la ISO con el sha256 verificado por Proxmox);
# el token solo viaja por el stdin de ssh; la dirección del invitado nunca se imprime; un paso fallido
# sale con 1 nombrándolo. No contacta a ningún host.
set -u
# shellcheck source=lab/tests/lib.sh
. "$(dirname "$0")/lib.sh"
if ! command -v jq >/dev/null; then
    bad "jq available (lab/lib/pve.sh parses the API answers with it)"
    summary
    exit 1
fi

W=$(mktemp -d)
trap 'rm -rf "$W"' EXIT
export FAKE_LOG=$W/calls.log
bin=$(fake_bin "$W")
PATH=$bin:$PATH
fake_env "$W/pve.env"
printf 'printf "env-sourced\\n" >> "$FAKE_LOG"\n' >> "$W/pve.env"
export TLANIA_PVE_ENV=$W/pve.env LAB_POLL_INTERVAL=0 TLANIA_LAB=$W/lab
doc4=$(printf '%d.%d.%d.%d' 198 51 100 7)
export FAKE_ADDR=$doc4
TOKEN='TOKEN-SECRET-XYZ'

# entorno del invitado de los scripts del laboratorio
touch "$W/key"
printf 'LAB_SSH_KEY=%s\nLAB_KNOWN_HOSTS=%s\n' "$W/key" "$W/known_hosts" > "$W/guests.env"
export TLANIA_LAB_GUESTS_ENV=$W/guests.env

# el directorio de resultados del invitado, servido por el ssh falso como un flujo tar
G=$W/guest-run
mkdir -p "$G/iso"
printf 'stage\tseconds\npreflight\t3\n' > "$G/timings.tsv"
echo complete > "$G/run.status"
printf 'iso-bytes\n' > "$W/the.iso"
ISO=tlania-0.1.0-alpha.3-lab-only-amd64.iso   # las ISO de from-zero son compilaciones LAB ONLY (--lab-key)
SUM=$(sha256sum < "$W/the.iso" | cut -d' ' -f1)
printf '%s  %s\n' "$SUM" "$ISO" > "$G/iso/lab-only-SHA256SUMS"
export G ISO W

# curl falso: responde las rutas de Proxmox que usa run-from-zero.sh
cat > "$bin/curl" <<'EOF'
#!/bin/bash
printf 'curl %s\n' "$*" >> "$FAKE_LOG"
url='' m=GET
prev=''
for a in "$@"; do
    case $a in https://*) url=$a ;; esac
    [ "$prev" = -X ] && m=$a
    prev=$a
done
u=${url#*/api2/json}
up() { printf '{"data":"UPID:pve:00000001:00000002:00000003:%s:220:tester@test!fake:"}' "$1"; }
case "$m $u" in
    "GET /nodes/$FAKE_NODE/qemu/220/config") printf '{"data":{"tags":"%s"}}' "${FAKE_TAGS-tlania-test}" ;;
    "POST /nodes/$FAKE_NODE/qemu/220/snapshot/clean/rollback") up qmrollback ;;
    "POST /nodes/$FAKE_NODE/qemu/220/status/start") up qmstart ;;
    "GET /nodes/$FAKE_NODE/qemu/220/status/current") printf '{"data":{"status":"stopped"}}' ;;
    "GET /nodes/$FAKE_NODE/tasks/UPID:"*"/status") printf '{"data":{"status":"stopped","exitstatus":"%s"}}' "${FAKE_TASK_EXIT:-OK}" ;;
    "POST /nodes/$FAKE_NODE/qemu/220/agent/ping") printf '{"data":{}}' ;;
    "GET /nodes/$FAKE_NODE/qemu/220/agent/network-get-interfaces")
        printf '{"data":{"result":[{"name":"eth0","ip-addresses":[{"ip-address-type":"ipv4","ip-address":"%s"}]}]}}' "$FAKE_ADDR" ;;
    "POST /nodes/$FAKE_NODE/storage/isostore/upload")
        if [ -n "${FAKE_UPLOAD_CODE:-}" ]; then printf '{"data":null}\n%s' "$FAKE_UPLOAD_CODE"; exit 0; fi
        printf '{"data":"UPID:pve:00000001:00000002:00000004:imgcopy::tester@test!fake:"}' ;;
    *) printf '{"data":null}\n404' ; exit 0 ;;
esac
case " $* " in *"%{http_code}"*) printf '\n200' ;; esac
EOF
# ssh falso: registra argv, conserva el stdin de cada llamada, sirve los resultados y la ISO
cat > "$bin/ssh" <<'EOF'
#!/bin/bash
printf 'ssh %s\n' "$*" >> "$FAKE_LOG"
n=$(ls "$W"/ssh-stdin-* 2>/dev/null | wc -l)
cat > "$W/ssh-stdin-$n"
last=${*: -1}
case $last in
    *"tar -C"*) tar -C "$G" -cf - . ;;
    *"ls tlania-"*) echo "$ISO" ;;
    *"cat '"*"$ISO'"*) cat "$W/the.iso" ;;
    *from-zero*) echo "guest: from-zero ran"; exit "${FAKE_GUEST_RC:-0}" ;;
esac
exit 0
EOF
chmod +x "$bin/curl" "$bin/ssh"

reset() { : > "$FAKE_LOG"; rm -f "$W"/ssh-stdin-*; }
rfz() { bash "$LAB_TOP/lab/run-from-zero.sh" "$@"; }

# 1. protección antes que nada
for v in 199 250 100 9000 '' 20x; do
    reset
    rfz --vmid "$v" --tag tlania-0.1.0-alpha.3-rc1 --out "$W/o-guard" > "$W/g.out" 2>&1 < /dev/null
    rc=$?
    if [ "$rc" -ne 0 ] && [ ! -s "$FAKE_LOG" ] && grep -q "'$v'" "$W/g.out"; then
        ok "--vmid '$v' refused before the environment file and any network tool"
    else
        bad "--vmid '$v' (rc=$rc, calls: $(tr '\n' ';' < "$FAKE_LOG"))"
    fi
done
[ ! -e "$W/o-guard" ] && ok "a refused VMID creates no output directory" || bad "output directory created on refusal"
reset
if rfz --tag tlania-0.1.0-alpha.3-rc1 --dry-run > "$W/d.out" 2>&1 && [ ! -s "$FAKE_LOG" ]; then
    ok "--dry-run: exit 0, no call"
else
    bad "--dry-run"
fi

# 2. ejecución completa con token y subida de la ISO
reset
printf '%s\n' "$TOKEN" | rfz --tag tlania-0.1.0-alpha.3-rc1 --out "$W/o1" --token-stdin --upload-iso > "$W/1.out" 2>&1
rc=$?
[ "$rc" -eq 0 ] && ok "full run exits 0" || bad "full run exits 0 (rc=$rc: $(tail -3 "$W/1.out"))"
[ "$(tail -n +2 "$W/o1/run-timings.tsv" | cut -f1 | tr '\n' ' ')" = "guard rollback agent guest results upload " ] &&
    ok "run-timings.tsv: guard rollback agent guest results upload" || bad "steps: $(cut -f1 "$W/o1/run-timings.tsv" | tr '\n' ' ')"
order=$(grep -oE 'qemu/220/(config|snapshot/clean/rollback|status/start|agent/ping|agent/network-get-interfaces)|^ssh|isostore/upload' "$FAKE_LOG" | uniq | tr '\n' ' ')
[ "$order" = "qemu/220/config qemu/220/snapshot/clean/rollback qemu/220/status/start qemu/220/agent/ping qemu/220/agent/network-get-interfaces ssh isostore/upload " ] &&
    ok "call order: tag, rollback clean, start, agent, address, ssh, upload" || bad "call order: $order"
grep -q "$TOKEN" "$FAKE_LOG" && bad "token in an argv" || ok "token never in an argv"
grep -qx "$TOKEN" "$W/ssh-stdin-0" && ok "token on the stdin of the guest ssh call" || bad "token on the guest ssh stdin"
cat "$W"/ssh-stdin-[1-9]* 2>/dev/null | grep -q "$TOKEN" && bad "token sent to another ssh call" || ok "token only on the guest call"
grep -q -- "--branch" "$FAKE_LOG" && bad "clone command in clear argv (expected base64 payload)" || ok "guest program travels base64-encoded"
payload=$(grep '^ssh ' "$FAKE_LOG" | head -1 | grep -oE 'printf %s [A-Za-z0-9+/=]+' | cut -d' ' -f3)
prog=$(printf '%s' "$payload" | base64 -d 2>/dev/null)
printf '%s' "$prog" | grep -q 'clone -q --depth 1 --branch "$tag"' && printf '%s' "$prog" | grep -q 'lab/from-zero.sh' &&
    ok "guest program: git clone of the tag, then lab/from-zero.sh" || bad "guest program content"
printf '%s' "$prog" | grep -q 'unset GHTOK' && ok "guest program unsets the token at the end" || bad "guest unset"
grep -q 'tlania-0.1.0-alpha.3-rc1' "$FAKE_LOG" && ok "tag passed to the guest" || bad "tag passed"
[ "$(cat "$W/o1/run.status" 2>/dev/null)" = complete ] && [ -s "$W/o1/timings.tsv" ] && ok "guest results unpacked" || bad "results unpacked"
grep -q "checksum=$SUM" "$FAKE_LOG" && grep -q 'checksum-algorithm=sha256' "$FAKE_LOG" &&
    ok "upload asks Proxmox to verify the sha256 after the transfer" || bad "upload checksum fields"
[ -s "$W/o1/$ISO" ] && ok "ISO copied to the output directory" || bad "ISO copied"
grep -q "$doc4" "$W/1.out" "$W/o1/run-from-zero.log" && bad "guest address printed" || ok "guest address never printed"

# 3. tarea de rollback fallida: se detiene, nombra el paso, sin ssh
reset
FAKE_TASK_EXIT='VM is locked' rfz --tag tlania-0.1.0-alpha.3-rc1 --out "$W/o2" > "$W/2.out" 2>&1 < /dev/null
rc=$?
[ "$rc" -eq 1 ] && grep -q 'FAILED at step rollback' "$W/2.out" && ! grep -q '^ssh' "$FAKE_LOG" &&
    ok "failed rollback task: exit 1, names the step, no guest contact" || bad "rollback failure (rc=$rc)"
grep -q 'FAILED at step rollback' "$W/o2/run-from-zero.log" && ok "log kept on failure" || bad "log kept"

# 4. ejecución fallida en el invitado: exit 1, los resultados aun así se descargan
reset
FAKE_GUEST_RC=1 rfz --tag tlania-0.1.0-alpha.3-rc1 --out "$W/o3" > "$W/3.out" 2>&1 < /dev/null
rc=$?
[ "$rc" -eq 1 ] && grep -q 'FAILED at step guest' "$W/3.out" && [ -s "$W/o3/timings.tsv" ] &&
    ok "failed guest run: exit 1, names the step, guest results kept" || bad "guest failure (rc=$rc)"

# 5. un invitado sin la etiqueta de propietario nunca se revierte
reset
FAKE_TAGS=other rfz --tag tlania-0.1.0-alpha.3-rc1 --out "$W/o4" > "$W/4.out" 2>&1 < /dev/null
rc=$?
[ "$rc" -eq 1 ] && grep -q 'FAILED at step guard' "$W/4.out" && ! grep -q rollback "$FAKE_LOG" &&
    ok "missing owner tag: exit 1 at guard, no rollback" || bad "owner tag (rc=$rc)"

# 7. una subida fallida (HTTP 500) hace fallar la ejecución en el paso upload
reset
printf '%s\n' "$TOKEN" | FAKE_UPLOAD_CODE=500 rfz --tag tlania-0.1.0-alpha.3-rc1 --out "$W/o6" --token-stdin --upload-iso > "$W/6.out" 2>&1
rc=$?
[ "$rc" -eq 1 ] && grep -q 'FAILED at step upload' "$W/6.out" && ! grep -q 'uploaded, sha256' "$W/6.out" &&
    ok "upload HTTP 500: exit 1, 'FAILED at step upload', no 'verified' claim" || bad "upload 500 (rc=$rc: $(tail -2 "$W/6.out"))"

# 9. nombres de laboratorio: una ISO con nombre de versión estable, o solo un SHA256SUMS de versión estable, nunca se sube
reset
printf '%s  %s\n' "$SUM" tlania-0.1.0-alpha.3-amd64.iso > "$G/iso/SHA256SUMS"
printf '%s\n' "$TOKEN" | ISO=tlania-0.1.0-alpha.3-amd64.iso rfz --tag tlania-0.1.0-alpha.3-rc1 --out "$W/o18" \
    --token-stdin --upload-iso > "$W/18.out" 2>&1
rc=$?
[ "$rc" -eq 1 ] && grep -q 'no lab-only ISO' "$W/18.out" && ! grep -q 'isostore/upload' "$FAKE_LOG" &&
    ok "a release-named ISO in the results: exit 1, nothing uploaded" || bad "release-named ISO (rc=$rc: $(tail -2 "$W/18.out"))"
reset
mv "$G/iso/lab-only-SHA256SUMS" "$W/lab-sums.keep"
printf '%s\n' "$TOKEN" | rfz --tag tlania-0.1.0-alpha.3-rc1 --out "$W/o19" --token-stdin --upload-iso > "$W/19.out" 2>&1
rc=$?
mv "$W/lab-sums.keep" "$G/iso/lab-only-SHA256SUMS"
rm -f "$G/iso/SHA256SUMS"
[ "$rc" -eq 1 ] && grep -q 'differs from lab-only-SHA256SUMS' "$W/19.out" && ! grep -q 'isostore/upload' "$FAKE_LOG" &&
    ok "no lab-only-SHA256SUMS (only a release SHA256SUMS): exit 1, nothing uploaded" || bad "release sums only (rc=$rc: $(tail -2 "$W/19.out"))"

# 8. bajo bash -x ni el token ni la dirección del invitado se muestran ni se registran
reset
printf '%s\n' "$TOKEN" | bash -x "$LAB_TOP/lab/run-from-zero.sh" --tag tlania-0.1.0-alpha.3-rc1 --out "$W/o7" \
    --token-stdin --upload-iso > "$W/7.out" 2>&1
rc=$?
[ "$rc" -eq 0 ] && ok "bash -x run exits 0" || bad "bash -x run (rc=$rc)"
n=$(cat "$W/7.out" "$W/o7/run-from-zero.log" | grep -c "$TOKEN")
[ "$n" -eq 0 ] && ok "bash -x: token in neither output nor log" || bad "bash -x: token shown $n times"
n=$(grep -c "$doc4" "$W/o7/run-from-zero.log")
[ "$n" -eq 0 ] && ok "bash -x: guest address absent from the log" || bad "bash -x: address in the log $n times"
grep -q "$doc4" "$W/7.out" && bad "bash -x: guest address in the output" || ok "bash -x: guest address absent from the output"

# 9. el texto de error de ssh tiene la dirección del invitado reemplazada
reset
cat > "$W/ssh-err" <<'EOT'
#!/bin/bash
printf 'ssh %s\n' "$*" >> "$FAKE_LOG"
echo "ssh: connect to host $FAKE_ADDR port 22: Connection refused" >&2
exit 255
EOT
chmod +x "$W/ssh-err"
cp "$bin/ssh" "$W/ssh-ok"
cp "$W/ssh-err" "$bin/ssh"
rfz --tag tlania-0.1.0-alpha.3-rc1 --out "$W/o8" > "$W/8.out" 2>&1 < /dev/null
rc=$?
cp "$W/ssh-ok" "$bin/ssh"
[ "$rc" -eq 1 ] && grep -q 'connect to host <guest>' "$W/o8/run-from-zero.log" && ! grep -q "$doc4" "$W/8.out" "$W/o8/run-from-zero.log" &&
    ok "ssh error: address replaced by <guest> in output and log" || bad "ssh error redaction (rc=$rc: $(grep -h 'connect to' "$W/8.out" | head -1))"

# 6. --token-stdin sin un token es un error de uso
reset
rfz --tag tlania-0.1.0-alpha.3-rc1 --out "$W/o5" --token-stdin > /dev/null 2>&1 < /dev/null
[ $? -eq 2 ] && ok "--token-stdin with empty stdin exits 2" || bad "--token-stdin empty"

summary
