#!/usr/bin/env bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# Ejecuta las baterías GUI y la batería de servidor real contra un invitado instalado desde la ISO de
# Tlania (etapas pages funca funcb battery). La invoca lab/qemu-iso-install.sh después de sus
# verificaciones; se puede usar a mano contra cualquier invitado cuyo directorio de ejecución provenga de lab/iso-answers.sh.
#
#   lab/qemu-iso-stages.sh --run-dir DIR --ssh-port N [--stages "pages funca funcb battery"]
#                          [--tests-ref REF | --gui-ref REF --battery-ref REF] [--battery "setup 00 ..."]
#   lab/qemu-iso-stages.sh --print-sources [--tests-ref REF | --gui-ref REF --battery-ref REF]
#
# DIR contiene id_ed25519 (llave de root de la ejecución), root.pw (también la contraseña del usuario "usuario"),
# admin.pw, mariadb.pw y media/firstboot.answers. Se escribe allí: ssh_config + bin/ssh,
# bin/scp, bin/docker-over-ssh (shims), battery-src/ (fuentes de refs de git, nunca de los
# árboles de trabajo), un registro y un directorio de salida por suite, y una línea por suite agregada
# a DIR/stages.txt ("NAME: PASS|FAIL ... [seconds]").
#   pages    docker/tests/gui_modules_test.sh  \  tlania-distro en --gui-ref (por omisión HEAD),
#   funca    docker/tests/gui_functional_a.sh   > se ejecutan mediante docker-over-ssh ("docker exec"
#   funcb    docker/tests/gui_functional_b.sh  /  se convierte en ssh root@guest)
#   battery  tests/real-server/vm.sh de tlaniaPBX en --battery-ref (por omisión debian13), como usuario
#            "usuario" con sudo; etapas --battery (por omisión: todas las de vm.sh). Su etapa setup
#            instala herramientas de compilación con apt-get en el invitado: el invitado necesita una ruta hacia afuera. Hasta que el
#            repositorio público de Tlania esté publicado vm.sh deja fuera su fuente en línea con 404
#            solo de esas llamadas de apt (una línea INFO en battery.log; las fuentes del invitado no cambian).
# --tests-ref REF (o TLANIA_TESTS_REF; no con --gui-ref/--battery-ref) toma todas ellas, y
# la muestra de port knocking de tlania-security, de una sola revisión (la etiqueta rc). Las refs se resuelven
# antes de contactar al invitado y se registran como la primera línea de la ejecución en DIR/stages.txt:
#   tests-ref REF tlania-distro SHA tlaniaPBX SHA tlania-security SHA|none
# (REF es "gui=A,battery=B" cuando las dos refs difieren); --print-sources la imprime y se detiene.
# Cambios en el invitado solo de prueba (listados en stages.txt): /etc/tlania-docker.env (el archivo de
# entorno de las baterías GUI, eliminado al final), /root/tlania-install (web.sh, credentials.txt,
# test.env y formpost.py que espera la batería de servidor real), un contexto [test] en extensions_custom.conf.
# Sale con 0 solo cuando cada suite solicitada pasó.
# shellcheck disable=SC2317  # gui and battery are called through run_suite
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
distro=$(dirname "$here")
ws=$(dirname "$distro")
usage() { sed -n '2,31p' "$0" | sed 's/^# \{0,1\}//'; }
[ $# -ge 1 ] || { usage >&2; exit 2; }
dir="" port="" stages="pages funca funcb battery" gui_ref="" battery_ref="" print_sources=0
tests_ref=${TLANIA_TESTS_REF:-} tests_ref_set=${TLANIA_TESTS_REF:+1}
battery_stages="setup 00 01 02 03 04 05 06 11 10 09"
while [ $# -gt 0 ]; do
    case $1 in
        -h|--help) usage; exit 0 ;;
        --print-sources) print_sources=1; shift; continue ;;
    esac
    [ $# -ge 2 ] || { echo "qemu-iso-stages: $1 needs a value" >&2; exit 2; }
    case $1 in
        --run-dir) dir=$2 ;;
        --ssh-port) port=$2 ;;
        --stages) stages=$2 ;;
        --tests-ref) tests_ref=$2; tests_ref_set=1 ;;
        --gui-ref) gui_ref=$2 ;;
        --battery-ref) battery_ref=$2 ;;
        --battery) battery_stages=$2 ;;
        *) echo "unknown option: $1" >&2; exit 2 ;;
    esac
    shift 2
done
die() { echo "qemu-iso-stages: $*" >&2; exit 1; }
usage_die() { echo "qemu-iso-stages: $*" >&2; exit 2; }
# ref_ok REF: un nombre de rama, etiqueta o commit (sin opción, sin "..", sin espacio en blanco ni carácter de shell)
ref_ok() { [[ $1 =~ ^[A-Za-z0-9][A-Za-z0-9._/+-]*$ ]] && [[ $1 != *..* ]]; }
if [ -n "$tests_ref_set" ]; then
    { [ -z "$gui_ref" ] && [ -z "$battery_ref" ]; } || usage_die "--tests-ref (or TLANIA_TESTS_REF) replaces --gui-ref and --battery-ref"
    ref_ok "$tests_ref" || usage_die "--tests-ref: bad revision '$tests_ref'"
    gui_ref=$tests_ref battery_ref=$tests_ref
fi
gui_ref=${gui_ref:-HEAD} battery_ref=${battery_ref:-debian13}
ref_ok "$gui_ref" || usage_die "--gui-ref: bad revision '$gui_ref'"
ref_ok "$battery_ref" || usage_die "--battery-ref: bad revision '$battery_ref'"
if [ "$print_sources" = 0 ]; then
    for st in $stages; do case $st in pages|funca|funcb|battery) ;; *) die "unknown stage $st" ;; esac; done
    [ -n "$port" ] || die "--ssh-port N is required"
    { [ -d "$dir" ] && [ -r "$dir/id_ed25519" ] && [ -r "$dir/root.pw" ] && [ -r "$dir/media/firstboot.answers" ]; } ||
        die "--run-dir DIR from lab/iso-answers.sh is required"
fi

# las revisiones de las fuentes, resueltas antes de contactar al invitado (una ref desconocida se detiene aquí)
distro_repo=${TLANIA_DISTRO_REPO:-$distro}
pbx=${TLANIAPBX_REPO:-$ws/tlaniaPBX}
security_repo=${TLANIA_SECURITY_REPO:-$ws/tlania-security}
gui_sha=$(git -C "$distro_repo" rev-parse -q --verify "$gui_ref^{commit}" 2>/dev/null) ||
    die "tlania-distro has no revision '$gui_ref'"
pbx_sha=$(git -C "$pbx" rev-parse -q --verify "$battery_ref^{commit}" 2>/dev/null) ||
    die "tlaniaPBX has no revision '$battery_ref'"
sec_sha=$(git -C "$security_repo" rev-parse -q --verify "$battery_ref^{commit}" 2>/dev/null) || sec_sha=none
if [ "$gui_ref" = "$battery_ref" ]; then src_ref=$gui_ref; else src_ref="gui=$gui_ref,battery=$battery_ref"; fi
sources_line="tests-ref $src_ref tlania-distro $gui_sha tlaniaPBX $pbx_sha tlania-security $sec_sha"
if [ "$print_sources" = 1 ]; then printf '%s\n' "$sources_line"; exit 0; fi
dir=$(cd "$dir" && pwd)
umask 077
out=$dir/stages.txt
note() { echo "$*" | tee -a "$out"; }
log() { printf '[%s] %s\n' "$(date +%T)" "$*"; }

# fuentes de refs de git, en los commits resueltos arriba (nunca de los árboles de trabajo), antes de
# contactar al invitado
note "$sources_line"
bsrc=$dir/battery-src
rm -rf "$bsrc" "$dir/tlania-security"; mkdir -p "$bsrc" "$dir/tlania-security"
git -C "$distro_repo" archive "$gui_sha" docker/tests/gui_modules_test.sh docker/tests/gui_functional_a.sh \
    docker/tests/gui_functional_b.sh | tar -x -C "$bsrc"
note "GUI battery source: tlania-distro $gui_ref ${gui_sha:0:7}"
git -C "$pbx" archive "$pbx_sha" tests/real-server tests/web tests/sipp | tar -x -C "$bsrc"
note "battery source: tlaniaPBX $battery_ref ${pbx_sha:0:7}"
# vm.sh compila su cliente de port knocking desde ../../../tlania-security (desde su propio directorio)
{ [ "$sec_sha" != none ] && git -C "$security_repo" archive "$sec_sha" setup/usr/src/portknock-client-sample \
    | tar -x -C "$dir/tlania-security" 2>/dev/null; } ||
    note "WARNING: no tlania-security $battery_ref port knocking sample client: the battery cannot knock"

cat > "$dir/ssh_config" <<EOF
Host tlania-guest tlania-root
    HostName 127.0.0.1
    Port $port
    StrictHostKeyChecking accept-new
    UserKnownHostsFile $dir/known_hosts
    LogLevel ERROR
    ConnectTimeout 10
Host tlania-guest
    User usuario
    PubkeyAuthentication no
Host tlania-root
    User root
    IdentityFile $dir/id_ed25519
    IdentitiesOnly yes
    PasswordAuthentication no
    BatchMode yes
EOF
mkdir -p "$dir/bin"
for t in ssh scp; do
    printf '#!/bin/bash\nexec /usr/bin/%s -F %q "$@"\n' "$t" "$dir/ssh_config" > "$dir/bin/$t"
    chmod 700 "$dir/bin/$t"
done
install -m 700 "$distro/iso/lib/docker-over-ssh" "$dir/bin/docker-over-ssh"
gssh() { /usr/bin/ssh -F "$dir/ssh_config" tlania-root "$@"; }
gssh -n true || die "no SSH as root on 127.0.0.1:$port"


# aprovisionamiento del invitado solo de prueba
adminpw=$(sed -n 's/^TLANIA_ADMIN_PASSWORD=//p' "$dir/media/firstboot.answers")
dbpw=$(sed -n 's/^TLANIA_MARIADB_PASSWORD=//p' "$dir/media/firstboot.answers")
gssh 'set -e; umask 077; install -d -m 700 /root/tlania-install /root/tlania-install/ipbxweb
      cat > /root/tlania-install/credentials.txt' < "$dir/media/firstboot.answers"
# las mismas dos llaves para las baterías GUI y para la etapa 11 de la batería de servidor real (test.env)
printf 'TLANIA_MYSQL_PW=%s\nTLANIA_ADMIN_PW=%s\n' "$dbpw" "$adminpw" |
    gssh 'umask 077; tee /etc/tlania-docker.env > /root/tlania-install/test.env'
gssh 'install -m 700 /dev/stdin /root/tlania-install/web.sh' < "$distro/iso/lib/battery-web.sh"
gssh 'install -m 600 /dev/stdin /root/tlania-install/ipbxweb/formpost.py' < "$bsrc/tests/web/formpost.py"
# el contexto [test] de la pila de pruebas docker: el editor de archivos de la GUI necesita un
# extensions_custom.conf no vacío y la verificación de conferencia llama a Local/600@test
gssh -n "grep -q '^\[test\]' /etc/asterisk/extensions_custom.conf 2>/dev/null || {
    printf '%s\n' '[test]' 'exten => 600,1,Answer()' ' same => n,Wait(30)' ' same => n,Hangup()' >> /etc/asterisk/extensions_custom.conf
    asterisk -rx 'dialplan reload' >/dev/null; }"
note "test-only guest change: /etc/tlania-docker.env (removed at the end), /root/tlania-install, [test] context in extensions_custom.conf"

failed=0
# una línea "FAIL:"/"FAIL -" o una cuenta FAIL=N>0; no la línea "FAILURE(not-authorized)" de un cliente
log_failed() { grep -aqE '^FAIL([^A-Za-z]|$)|FAIL=[1-9]' "$1"; }
result() { # SUITE RC LOGFILE SECONDS: una línea de las líneas RESUMEN/RESULT de LOGFILE
    local r
    r=$(grep -aE 'RESUMEN|RESULT|== stages' "$3" | awk '!s[$0]++' | tail -3 | tr '\n' ' ' || true)
    if [ "$2" = 0 ] && ! log_failed "$3"; then note "$1: PASS (${r% }) [$4s]"
    else note "$1: FAIL rc=$2 (${r% }) [$4s]"; failed=1; fi
}
run_suite() { # NAME LOG cmd...
    local n=$1 lf=$2 ts rc; shift 2; ts=$(date +%s); log "$n"
    set +e; "$@" > "$lf" 2>&1; rc=$?; set -e
    result "$n" "$rc" "$lf" "$(( $(date +%s) - ts ))"
}
gui() { # SCRIPT OUTDIR
    local rc; mkdir -p "$2"
    GUI_OUT=$2 DOCKER=$dir/bin/docker-over-ssh "$bsrc/docker/tests/$1" guest; rc=$?
    [ -f "$2/report.txt" ] && cat "$2/report.txt"
    return "$rc"
}
battery() {
    # shellcheck disable=SC2086  # the stage list is a word list
    SSHPASS_FILE=$dir/root.pw VM=tlania-guest VMUSER=usuario PSTN=0 PATH="$dir/bin:$PATH" \
        "$bsrc/tests/real-server/vm.sh" $battery_stages
}
for st in $stages; do
    case $st in
        pages) run_suite pages "$dir/pages.log" gui gui_modules_test.sh "$dir/pages" ;;
        funca) run_suite func-a "$dir/funca.log" gui gui_functional_a.sh "$dir/funca" ;;
        funcb) run_suite func-b "$dir/funcb.log" gui gui_functional_b.sh "$dir/funcb" ;;
        battery) run_suite "battery ($battery_stages)" "$dir/battery.log" battery ;;
    esac
done
gssh -n 'rm -f /etc/tlania-docker.env' || true
exit "$failed"
