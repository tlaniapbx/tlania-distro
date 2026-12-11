#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# run-from-zero-qemu.sh: una compilación from-zero en el constructor QEMU local de
# lab/qemu-builder.sh (QEMU sustituye al laboratorio Proxmox). La ruta de Proxmox,
# con su protección de VMID, sigue siendo lab/run-from-zero.sh.
#
#   lab/run-from-zero-qemu.sh --tag TAG [--repo URL|DIR] [--out DIR] [--token-stdin]
#                             [--from-stage N] [--to-stage N] [--fetch-iso] [--keep] [--dry-run]
#
#   1 clone     en esta máquina: git clone --depth 1 --branch TAG de tlania-distro (--repo,
#               por omisión ${TLANIA_FZ_GIT_BASE:-https://github.com/tlaniapbx}/tlania-distro.git);
#               el clon debe estar exactamente en la etiqueta
#   2 rollback  lab/qemu-builder.sh revert (snapshot "clean") + start (llave SSH por ejecución)
#   3 guest     por SSH: ese clon (un flujo tar) desempaquetado como /srv/tlania-from-zero/src/
#               tlania-distro, luego su propio lab/from-zero.sh --tag TAG; nada más llega
#               al constructor (allí no hay git: el clon viaja desde aquí)
#   4 results   DIR/run.tar del directorio de resultados del invitado (sin la ISO), desempaquetado en DIR
#   5 iso       con --fetch-iso: la ISO lab-only copiada a DIR y verificada contra
#               lab-only-SHA256SUMS
#   6 stop      lab/qemu-builder.sh stop (también tras un paso fallido; --keep lo deja en ejecución)
#
#   --tag TAG        etiqueta rc que se compila (tlania-0.1.0-alpha.3-rc1)
#   --repo URL|DIR   de dónde se clona la etiqueta (se acepta un repositorio local para ejecuciones en seco)
#   --out DIR        resultados (por omisión $TLANIA_LAB/from-zero-qemu/<marca UTC>-TAG)
#   --token-stdin    lee UNA línea de stdin: un token de GitHub de solo lectura para los repositorios
#                    privados, usado para el clon aquí y entregado al invitado como la primera
#                    línea del stdin de SSH (como lab/run-from-zero.sh); nunca en argv ni en un registro
#   --from-stage N   se pasa a from-zero.sh (la ejecución es "partial", no es evidencia)
#   --to-stage N     se detiene tras la etapa N (1-8): las etapas del invitado posteriores a N se reemplazan, mediante
#                    el punto de sustitución TLANIA_FZ_STAGES de from-zero.sh, por una parada que no ejecuta nada; el invitado
#                    entonces registra run.status "partial (to-stage N)" y descarta la fila de tiempos
#                    de la parada. Para comprobar la ruta (p. ej. --to-stage 2: preflight + bootstrap); no es
#                    evidencia
#   --dry-run        imprime el plan y sale con 0: sin clon, sin QEMU, sin SSH
#
# Salida: DIR/run-timings.tsv ("step<TAB>seconds"), DIR/run-from-zero.log, los resultados del invitado
# (from-zero.log, timings.tsv, run.status, ...). Sale con 0 cuando cada paso pasó, 1 cuando un paso falló
# (nombrado), 2 uso incorrecto. TLANIA_FZ_QEMU_BUILDER reemplaza a lab/qemu-builder.sh (punto de sustitución de prueba).
set +x
set -uo pipefail
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)

usage() { sed -n '2,/^set -uo/p' "$0" | sed '$d; /^set +x/d; s/^# \{0,1\}//'; }
uerr() { printf 'run-from-zero-qemu: %s\n' "$*" >&2; usage >&2; exit 2; }
# shellcheck disable=SC2317  # only called from the step_* functions, run indirectly
err() { printf 'run-from-zero-qemu: %s\n' "$*" >&2; }

tag='' repo='' out='' token_stdin=0 from='' to='' fetch=0 keep=0 dry=0
while [ $# -gt 0 ]; do
    case $1 in
        --tag) [ $# -ge 2 ] || uerr "--tag needs a value"; tag=$2; shift ;;
        --repo) [ $# -ge 2 ] || uerr "--repo needs a value"; repo=$2; shift ;;
        --out) [ $# -ge 2 ] || uerr "--out needs a value"; out=$2; shift ;;
        --token-stdin) token_stdin=1 ;;
        --from-stage) [ $# -ge 2 ] || uerr "--from-stage needs a value"; from=$2; shift ;;
        --to-stage) [ $# -ge 2 ] || uerr "--to-stage needs a value"; to=$2; shift ;;
        --fetch-iso) fetch=1 ;;
        --keep) keep=1 ;;
        --dry-run) dry=1 ;;
        -h | --help) usage; exit 0 ;;
        *) uerr "unknown argument '$1'" ;;
    esac
    shift
done
[[ $tag =~ ^[A-Za-z0-9][A-Za-z0-9._+-]*$ ]] || uerr "--tag is required (e.g. tlania-0.1.0-alpha.3-rc1)"
[ -z "$from" ] || [[ $from =~ ^[1-9a-z]+$ ]] || uerr "malformed --from-stage '$from'"
[ -z "$to" ] || [[ $to =~ ^[1-8]$ ]] || uerr "--to-stage must be 1-8"
[ -z "$to" ] || [ -z "$from" ] || ! [[ $from =~ ^[0-9]+$ ]] || [ "$from" -le "$to" ] || uerr "--from-stage after --to-stage"
if [ -z "$repo" ]; then
    repo=${TLANIA_FZ_GIT_BASE:-https://github.com/tlaniapbx}/tlania-distro.git
    [[ $repo =~ ^https://[A-Za-z0-9./_-]+$ ]] || uerr "malformed TLANIA_FZ_GIT_BASE"
fi
[ ! -d "$repo" ] || repo=$(cd "$repo" && pwd)
BUILDER=${TLANIA_FZ_QEMU_BUILDER:-$here/qemu-builder.sh}
GW=/srv/tlania-from-zero
steps=(clone rollback guest results)
[ "$fetch" = 0 ] || steps+=(iso)
steps+=(stop)

if [ "$dry" = 1 ]; then
    echo "run-from-zero-qemu: dry run (no clone, no QEMU, no SSH)"
    i=1
    for s in "${steps[@]}"; do printf '%d %s\n' "$i" "$s"; i=$((i + 1)); done
    echo "builder: $BUILDER (revert clean, start), tag $tag from $repo, guest command: lab/from-zero.sh --tag $tag${from:+ --from-stage $from}${to:+ (stop after stage $to)}"
    exit 0
fi

out=${out:-${TLANIA_LAB:?set TLANIA_LAB to the private lab directory}/from-zero-qemu/$(date -u +%Y%m%dT%H%M%SZ)-$tag}
mkdir -p "$out"
[ -z "$(find "$out" -mindepth 1 -maxdepth 1 | head -1)" ] || uerr "output directory $out is not empty"
out=$(cd "$out" && pwd)
exec > >(tee -a "$out/run-from-zero.log") 2>&1
tee_pid=$!
finish() { exec 1>&- 2>&-; wait "$tee_pid" 2>/dev/null; exit "$1"; }
printf 'step\tseconds\n' > "$out/run-timings.tsv"

tok=''
if [ "$token_stdin" = 1 ]; then
    [ ! -t 0 ] || uerr "--token-stdin needs the token on stdin, not a terminal"
    IFS= read -r tok || true
    [ -n "$tok" ] || uerr "--token-stdin: no token on stdin"
fi
clone=$out/src/tlania-distro

# shellcheck disable=SC2317  # called indirectly: "step_$s" in the step loop
step_clone() {
    local head want
    mkdir -p "$out/src"
    # shellcheck disable=SC2016  # expanded by git's shell, from the environment
    GHTOK=$tok GIT_TERMINAL_PROMPT=0 git -c credential.helper= -c 'credential.helper=!f(){ [ -n "$GHTOK" ] && printf "username=x-access-token\npassword=%s\n" "$GHTOK"; }; f' \
        -c advice.detachedHead=false clone -q --depth 1 --branch "$tag" "${repo/#\//file:///}" "$clone" || return 1
    head=$(git -C "$clone" rev-parse HEAD)
    want=$(git -C "$clone" rev-parse "refs/tags/$tag^{commit}" 2>/dev/null) || { err "$tag is not a tag of $repo"; return 1; }
    [ "$head" = "$want" ] || { err "clone HEAD $head is not tag $tag ($want)"; return 1; }
    [ -f "$clone/lab/from-zero.sh" ] || { err "$tag has no lab/from-zero.sh"; return 1; }
    echo "run-from-zero-qemu: $tag = $head"
}
# shellcheck disable=SC2317  # called indirectly: "step_$s" in the step loop
step_rollback() { bash "$BUILDER" revert && bash "$BUILDER" start; }

# El programa del invitado (no secreto) viaja codificado en base64 en el argumento de ssh; el stdin de ssh es
# la línea del token (vacía sin --token-stdin) seguida del flujo tar del clon.
# shellcheck disable=SC2317  # called indirectly: "step_$s" in the step loop
step_guest() {
    local payload
    payload=$(base64 -w0 <<'GUEST'
set -u
IFS= read -r GHTOK || GHTOK=''
export GHTOK
tag=$1 w=$2 from=$3 to=$4
if [ -e "$w" ]; then echo "guest: $w exists: the builder is not clean" >&2; exit 1; fi
# este invitado acaba de volver a su snapshot limpio: las pruebas que solo corren en sistemas
# desechables (apt_integration y update_policy de tlania-release) aceptan esta marca
: > /run/tlania-throwaway-builder 2> /dev/null || echo "guest: cannot write /run/tlania-throwaway-builder (not root?)" >&2
mkdir -p "$w/src/tlania-distro" && tar -C "$w/src/tlania-distro" -xf - || exit 1
d=$w/src/tlania-distro
set -- --tag "$tag" --work "$w"
[ -z "$from" ] || set -- "$@" --from-stage "$from"
if [ -n "$to" ]; then
    # detener tras la etapa $to: las etapas posteriores se sustituyen por una parada que no ejecuta nada
    mapfile -t names < <(sed -n 's/^STAGES=(\(.*\))$/\1/p' "$d/lab/from-zero.sh" | tr ' ' '\n')
    [ "${#names[@]}" -gt "$to" ] || { echo "guest: no stage after $to in from-zero.sh" >&2; exit 1; }
    shim=/dev/shm/tlania-fz-to-stage.sh
    printf '. "$FZ_DISTRO/lab/lib/from-zero-stages.sh"\n' > "$shim"
    for ((i = to; i < ${#names[@]}; i++)); do
        printf 'fz_stage_%s() { echo "from-zero: stage %s not run (--to-stage %s)"; return 3; }\n' "${names[$i]}" "${names[$i]}" "$to" >> "$shim"
    done
    export TLANIA_FZ_STAGES=$shim
fi
bash "$d/lab/from-zero.sh" "$@" < /dev/null
rc=$?
unset GHTOK
if [ -n "$to" ]; then
    rm -f "$shim"
    stop=${names[$to]}
    if [ "$rc" -eq 1 ] && [ "$(cat "$w/run/run.status")" = "failed $((to + 1)) $stop" ]; then
        sed -i "\$ { /^$stop\t/d }" "$w/run/timings.tsv"
        echo "partial (to-stage $to)" > "$w/run/run.status"
        echo "run-from-zero-qemu: stopped after stage $to as asked (--to-stage); run status partial, not evidence" >> "$w/run/from-zero.log"
        echo "guest: stages up to $to passed; stopped before stage $((to + 1)) $stop (--to-stage)"
        exit 0
    fi
fi
exit $rc
GUEST
)
    { printf '%s\n' "$tok"; tar -C "$clone" -cf - .; } |
        bash "$BUILDER" ssh "printf %s $payload | base64 -d > /dev/shm/tlania-run-from-zero.sh && bash /dev/shm/tlania-run-from-zero.sh '$tag' '$GW' '$from' '$to'; rc=\$?; rm -f /dev/shm/tlania-run-from-zero.sh; exit \$rc"
}

step_results() {
    bash "$BUILDER" ssh "tar -C '$GW/run' --exclude='./iso/*.iso' -cf - ." > "$out/run.tar" &&
        tar -C "$out" -xf "$out/run.tar"
}

# shellcheck disable=SC2317  # called indirectly: "step_$s" in the step loop
step_iso() {
    local iso sum
    iso=$(bash "$BUILDER" ssh "cd '$GW/run/iso' && ls tlania-*-lab-only-amd64.iso" | head -1)
    [[ $iso =~ ^tlania-[A-Za-z0-9.+~-]+-lab-only-amd64\.iso$ ]] || { err "no lab-only ISO in the guest results"; return 1; }
    bash "$BUILDER" ssh "cat '$GW/run/iso/$iso'" > "$out/$iso" || return 1
    sum=$(awk -v n="$iso" '$2 == n || $2 == "*" n {print $1}' "$out/iso/lab-only-SHA256SUMS")
    if [[ ! $sum =~ ^[0-9a-f]{64}$ ]] || [ "$(sha256sum < "$out/$iso" | cut -d' ' -f1)" != "$sum" ]; then
        err "$iso: sha256 after the copy differs from lab-only-SHA256SUMS"; return 1
    fi
    echo "run-from-zero-qemu: $iso copied, sha256 $sum verified"
}

step_stop() {
    [ "$keep" = 0 ] || { echo "run-from-zero-qemu: --keep: builder left running"; return 0; }
    bash "$BUILDER" stop
}

rc=0 started=0
for s in "${steps[@]}"; do
    [ "$s" != rollback ] || started=1
    echo "== $s ($(date -u +%H:%M:%S))"
    t0=$(date +%s)
    "step_$s"
    rc=$?
    printf '%s\t%s\n' "$s" $(($(date +%s) - t0)) >> "$out/run-timings.tsv"
    if [ "$rc" -ne 0 ]; then
        echo "run-from-zero-qemu: FAILED at step $s (rc=$rc); logs kept in $out"
        # lo que el invitado produjo hasta el fallo aún vale la pena conservarlo
        [ "$s" != guest ] || step_results || true
        [ "$started" = 0 ] || [ "$s" = stop ] || step_stop || true
        break
    fi
done
tok=''
unset tok
[ "$rc" -eq 0 ] && echo "run-from-zero-qemu: done; results in $out"
[ "$rc" -eq 0 ] && finish 0
finish 1
