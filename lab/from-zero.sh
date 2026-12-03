#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# from-zero.sh: toda la versión de Tlania compilada desde cero en la VM constructora desechable
# (Debian limpio -> paquetes desde git -> repositorio firmado -> ISO).
#
#   lab/from-zero.sh [--dry-run] [--from-stage N|NAME] [--work DIR] [--tag TAG]
#
# Se ejecuta como root dentro del constructor (VMID 220 revertido a su snapshot "clean"), desde un clon de
# tlania-distro en la etiqueta rc hecho por lab/run-from-zero.sh, que es la única entrada además de los
# espejos de Debian, GitHub y los hosts upstream fijados (lab/egress-allow.txt). Etapas, en
# orden (lab/lib/from-zero-stages.sh):
#   1 preflight  Debian 13, árbol de trabajo vacío, disco libre, reloj NTP, niveles de CPU, captura de DNS
#   2 bootstrap  herramientas de compilación solo de Debian (TOOLCHAIN de lab/bootstrap-builder.sh); build-env.txt
#   3 clone      los demás repositorios de lab/rc-commits.tsv en la etiqueta rc; sources.tsv debe
#                ser igual a lab/rc-commits.tsv
#   4 fetch      tarballs upstream (sources/get-orig.sh, SHA-256 fijado) y la netinst de Debian
#                (SHA512SUMS firmado por la llave fijada de Debian CD)
#   5 build      .github/ci/deb13.sh de cada repositorio en orden de dependencias (tlania-asterisk,
#                tlania-release, tlania-framework, luego repo/components.list); los errores de lintian detienen
#   6 repo       llave de firma solo de laboratorio (RAM, 14 días); repo/collect.sh + repo/publish.sh ->
#                tlania-13-testing; apt-get update en un chroot trixie limpio que confía solo en ella
#   7 seam       apt-get install tlania desde ese repositorio en un chroot limpio
#   8 iso        iso/build-iso.sh --lab-key (el llavero de laboratorio de la etapa 6) contra el árbol de la etapa 6:
#                ISO LAB ONLY, SHA256SUMS, packages.tsv, LAB-ONLY.txt
#   9 report     nombres DNS consultados; cualquier nombre fuera de lab/egress-allow.txt hace fallar la ejecución
#
#   --dry-run          imprime las etapas que se ejecutarían, en orden, y sale con 0; no ejecuta nada
#   --from-stage N     inicia en la etapa N (número o nombre), para depuración: la ejecución se marca
#                      "partial" en run.status y no es evidencia
#   --work DIR         árbol de trabajo (por omisión $TLANIA_FZ_WORK o /srv/tlania-from-zero); el
#                      clon de tlania-distro es DIR/src/tlania-distro, los resultados van a DIR/run
#   --tag TAG          etiqueta rc (por omisión: la etiqueta del HEAD del clon de tlania-distro)
#
# Resultados (DIR/run, se conservan ante un fallo): from-zero.log, timings.tsv ("stage<TAB>seconds" tras una
# línea de encabezado), run.status (complete | partial | failed <N> <name>), sources.tsv,
# build-env.txt, cpu-levels.txt, build/, iso/, dns-names.txt.
# Salida: 0 cada etapa pasó; 1 una etapa falló (el mensaje la nombra); 2 uso incorrecto.
set -uo pipefail
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
STAGES=(preflight bootstrap clone fetch build repo seam iso report)

usage() { sed -n '2,/^set -uo/p' "$0" | sed '$d; s/^# \{0,1\}//'; }
uerr() { printf 'from-zero: %s\n' "$*" >&2; usage >&2; exit 2; }

# stage_num N|NAME -> 1..9
stage_num() {
    local i
    if [[ $1 =~ ^[1-9]$ ]]; then printf '%s\n' "$1"; return 0; fi
    for i in "${!STAGES[@]}"; do
        [ "${STAGES[$i]}" = "$1" ] && { printf '%s\n' $((i + 1)); return 0; }
    done
    return 1
}

dry=0 start=1 work=${TLANIA_FZ_WORK:-/srv/tlania-from-zero} tag=''
while [ $# -gt 0 ]; do
    case $1 in
        --dry-run) dry=1 ;;
        --from-stage) [ $# -ge 2 ] || uerr "--from-stage needs a value"
            start=$(stage_num "$2") || uerr "unknown stage '$2' (1-9 or ${STAGES[*]})"; shift ;;
        --stage) uerr "unknown option --stage (use --from-stage)" ;;
        --work) [ $# -ge 2 ] || uerr "--work needs a value"; work=$2; shift ;;
        --tag) [ $# -ge 2 ] || uerr "--tag needs a value"; tag=$2; shift ;;
        -h | --help) usage; exit 0 ;;
        *) uerr "unknown argument '$1'" ;;
    esac
    shift
done
run_state=complete
[ "$start" -eq 1 ] || run_state=partial

if [ "$dry" = 1 ]; then
    echo "from-zero: dry run, nothing is executed"
    for ((i = start; i <= ${#STAGES[@]}; i++)); do printf '%d %s\n' "$i" "${STAGES[$((i - 1))]}"; done
    [ "$run_state" = complete ] || echo "run status: partial (--from-stage $start: debugging, not evidence)"
    exit 0
fi

FZ_WORK=$(readlink -f "$work")
FZ_SRC=$FZ_WORK/src
FZ_RUN=$FZ_WORK/run
FZ_DISTRO=$(cd "$here/.." && pwd)
FZ_GIT_BASE=${TLANIA_FZ_GIT_BASE:-https://github.com/tlaniapbx}
if [ -z "$tag" ]; then
    tag=$(git -C "$FZ_DISTRO" describe --tags --exact-match HEAD 2>/dev/null) ||
        uerr "the tlania-distro clone is not at a tag; pass --tag"
fi
[[ $tag =~ ^[A-Za-z0-9][A-Za-z0-9._+-]*$ ]] || uerr "malformed tag '$tag'"
FZ_TAG=$tag
export FZ_WORK FZ_SRC FZ_RUN FZ_DISTRO FZ_GIT_BASE FZ_TAG

# Costura de prueba: lab/tests apuntan esto a etapas falsas; la ejecución real usa lab/lib/from-zero-stages.sh.
# shellcheck source=lab/lib/from-zero-stages.sh
. "${TLANIA_FZ_STAGES:-$here/lib/from-zero-stages.sh}"

mkdir -p "$FZ_SRC" "$FZ_RUN"
log=$FZ_RUN/from-zero.log
timings=$FZ_RUN/timings.tsv
exec > >(tee -a "$log") 2>&1
tee_pid=$!
# finish RC: deja que tee escriba las últimas líneas antes de salir
finish() { exec 1>&- 2>&-; wait "$tee_pid" 2>/dev/null; exit "$1"; }
[ -s "$timings" ] || printf 'stage\tseconds\n' > "$timings"
echo "running" > "$FZ_RUN/run.status"
echo "from-zero: $FZ_TAG, stages $start-${#STAGES[@]}, work $FZ_WORK, $(date -u +%FT%TZ)"
[ "$run_state" = complete ] || echo "from-zero: run status partial (--from-stage $start): debugging, not evidence"

# Una ejecución fallida conserva sus registros; la captura de DNS se detiene para que su archivo esté completo.
stop_capture() {
    if [ -s "$FZ_RUN/tcpdump.pid" ]; then
        kill "$(cat "$FZ_RUN/tcpdump.pid")" 2>/dev/null || true
        rm -f "$FZ_RUN/tcpdump.pid"
    fi
}

for ((i = start; i <= ${#STAGES[@]}; i++)); do
    name=${STAGES[$((i - 1))]}
    echo "== stage $i $name ($(date -u +%H:%M:%S))"
    t0=$(date +%s)
    (set -e; "fz_stage_$name")
    rc=$?
    printf '%s\t%s\n' "$name" $(($(date +%s) - t0)) >> "$timings"
    if [ "$rc" -ne 0 ]; then
        stop_capture
        echo "failed $i $name" > "$FZ_RUN/run.status"
        echo "from-zero: FAILED at stage $i $name (rc=$rc); logs kept in $FZ_RUN"
        finish 1
    fi
done
echo "$run_state" > "$FZ_RUN/run.status"
echo "from-zero: all stages $start-${#STAGES[@]} passed ($run_state); results in $FZ_RUN"
finish 0
