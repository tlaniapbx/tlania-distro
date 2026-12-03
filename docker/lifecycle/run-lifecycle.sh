#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# Ejecuta el tests/deb_lifecycle_test.sh de un repositorio de componente de Tlania en un contenedor
# systemd desechable. La prueba instala, actualiza, elimina y purga el paquete con systemd como
# PID 1, que el contenedor de CI no tiene, así que cada CI lo lista en .github/ci/skip.
#
#   run-lifecycle.sh <repo-path> [--deb-dir DIR] [--upgrade-from DEB]
#
# 1. El árbol de prueba es el HEAD versionado de <repo-path> (git archive), nunca su árbol de trabajo.
# 2. Sin --deb-dir los paquetes .deb del repositorio se compilan a partir de ese árbol en
#    tlania/deb-build:13 (apt-get build-dep + dpkg-buildpackage -b, nocheck). Con --deb-dir los
#    *.deb que se encuentren allí son los paquetes bajo prueba (TLANIA_DEB_DIR de la prueba).
# 3. Se inicia un contenedor con nombre único desde tlania/base:deb13-clean con los ajustes de
#    compose.yaml (systemd como PID 1). Dentro, lifecycle/inner.sh prepara lo que la prueba necesita y
#    la ejecuta como root (dpkg-dev para dpkg-parsechangelog, siempre --no-install-recommends).
# 4. Una línea "RESUMEN:" cierra la salida; el contenedor se elimina en todos los casos (trap).
#
# Lo que necesita la prueba:
# - modo "siblings" (la prueba lee $TLANIA_DEB_DIR/siblings/<package>_*.deb): los paquetes hermanos
#   que nombra la prueba se copian del repositorio local docker/deb/repo ("make debs") al
#   directorio siblings; la prueba los instala por sí misma.
# - modo "preinstall" (cualquier otra prueba): los paquetes bajo prueba se instalan con apt-get
#   (--no-install-recommends) antes de la prueba, con sus dependencias de Tlania resueltas desde
#   docker/deb/repo, como el CI deb13 instala el paquete antes de ejecutarlo.
# docker/deb/repo se usa mediante una copia cuyo índice Packages omite los paquetes bajo prueba,
# de modo que apt nunca elija la compilación (más antigua) del repositorio. Recommends se mantiene apagado: los de
# tlaniapbx traerían paquetes de módulos obsoletos de docker/deb/repo.
# --upgrade-from DEB instala primero esa compilación anterior del paquete (dependencias desde
# docker/deb/repo); el paquete bajo prueba entonces la actualiza (modo preinstall antes de la prueba,
# modo siblings por el propio apt-get install de la prueba).
#
# Ajustes opcionales por repositorio: docker/lifecycle/<nombre del directorio del repositorio>.conf (variables de shell;
# LIFECYCLE_CONF_DIR nombra otro directorio):
#   DOCKER_ARGS  argumentos extra de "docker run" (p. ej. --cap-add NET_ADMIN para nftables)
#   MODE         siblings | preinstall (por omisión: detectado a partir de la prueba)
#   SIBLINGS     paquetes copiados de docker/deb/repo al directorio siblings además de los que
#                nombra la prueba
#   EXTRA_DEBS   paquetes copiados de docker/deb/repo junto a los paquetes bajo prueba
#   INSTALL      paquetes instalados desde docker/deb/repo antes de la prueba
#
# Entorno: DOCKER (por omisión "docker"; "sudo docker" cuando el usuario no está en el grupo docker),
# LIFECYCLE_WORK (por omisión ~/.cache/tlania-lifecycle: un directorio por ejecución, conservado por sus registros y
# paquetes compilados), LIFECYCLE_IMAGE (tlania/base:deb13-clean), LIFECYCLE_BUILD_IMAGE
# (tlania/deb-build:13), LIFECYCLE_REPO (docker/deb/repo).
# Salida: el estado de salida de la prueba; 2 por error de uso, 3 cuando falla la compilación o el contenedor.
set -u
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
DOCKER=${DOCKER:-docker}
IMAGE=${LIFECYCLE_IMAGE:-tlania/base:deb13-clean}
BUILD_IMAGE=${LIFECYCLE_BUILD_IMAGE:-tlania/deb-build:13}
LREPO=${LIFECYCLE_REPO:-$here/../deb/repo}
TEST=tests/deb_lifecycle_test.sh

usage() { echo "usage: ${0##*/} <repo-path> [--deb-dir DIR] [--upgrade-from DEB]" >&2; exit 2; }
die() { echo "run-lifecycle: $1" >&2; exit "${2:-2}"; }

repo="" debdir="" upfrom=""
while [ $# -gt 0 ]; do
    case $1 in
        --deb-dir) [ $# -ge 2 ] || usage; debdir=$2; shift 2 ;;
        --deb-dir=*) debdir=${1#*=}; shift ;;
        --upgrade-from) [ $# -ge 2 ] || usage; upfrom=$2; shift 2 ;;
        --upgrade-from=*) upfrom=${1#*=}; shift ;;
        -h|--help) usage ;;
        -*) echo "run-lifecycle: unknown option $1" >&2; usage ;;
        *) [ -z "$repo" ] || usage; repo=$1; shift ;;
    esac
done
[ -n "$repo" ] || usage
[ -d "$repo" ] || die "$repo is not a directory"
repo=$(cd "$repo" && pwd)
name=${repo##*/}
git -C "$repo" cat-file -e "HEAD:$TEST" 2>/dev/null || die "$name has no $TEST in its HEAD"
if [ -n "$debdir" ]; then
    [ -d "$debdir" ] || die "--deb-dir $debdir is not a directory"
    ls "$debdir"/*.deb >/dev/null 2>&1 || die "--deb-dir $debdir holds no .deb"
fi
if [ -n "$upfrom" ]; then
    [ -f "$upfrom" ] && [ "${upfrom%.deb}" != "$upfrom" ] || die "--upgrade-from $upfrom is not a .deb file"
fi

DOCKER_ARGS="" MODE="" SIBLINGS="" EXTRA_DEBS="" INSTALL=""
conf=${LIFECYCLE_CONF_DIR:-$here}/$name.conf
# shellcheck source=/dev/null
[ ! -f "$conf" ] || . "$conf"

debs_in() { # <dir>: los nombres de archivo .deb en <dir>, en una línea
    local f out=""
    for f in "$1"/*.deb; do [ -f "$f" ] && out="$out ${f##*/}"; done
    echo "${out# }"
}

run_id=$name-$$-$RANDOM
ctr=tlania-lc-$run_id
bctr=tlania-lc-build-$run_id
W=${LIFECYCLE_WORK:-${XDG_CACHE_HOME:-$HOME/.cache}/tlania-lifecycle}/$run_id
mkdir -p "$W/src/$name" "$W/deb/siblings" "$W/up" "$W/repo" "$W/log" || die "cannot create $W" 3
echo "run-lifecycle: $name, work directory $W, container $ctr"

# shellcheck disable=SC2329  # called by the EXIT trap
cleanup() {
    $DOCKER rm -f "$ctr" >/dev/null 2>&1
    $DOCKER rm -f "$bctr" >/dev/null 2>&1
    true
}
trap cleanup EXIT
trap 'exit 130' INT TERM

git -C "$repo" archive HEAD | tar -x -C "$W/src/$name" || die "git archive HEAD of $repo" 3
echo "run-lifecycle: tree $(git -C "$repo" rev-parse --short HEAD)"

# dpkg desempaqueta sin fsync en estos contenedores desechables (los discos del host son lentos)
echo force-unsafe-io > "$W/02-unsafe-io"
unsafe=(-v "$W/02-unsafe-io:/etc/dpkg/dpkg.cfg.d/02-unsafe-io:ro")

# --- paquetes bajo prueba ---
if [ -z "$debdir" ]; then
    echo "run-lifecycle: building $name in $BUILD_IMAGE (log $W/log/build.log)"
    mkdir -p "$W/out"
    # shellcheck disable=SC2016  # expanded inside the build container
    $DOCKER run --rm --name "$bctr" -u 0 "${unsafe[@]}" -v "$W/src:/w/src:ro" -v "$W/out:/w/out" \
        --tmpfs /var/tmp/vt -e TMPDIR=/var/tmp/vt -e R="$name" \
        -e HOST_UID="$(id -u)" -e HOST_GID="$(id -g)" "$BUILD_IMAGE" bash -c '
        set -u; export DEBIAN_FRONTEND=noninteractive
        mkdir -p /b; cp -a "/w/src/$R" /b/; cd "/b/$R" || exit 1
        apt-get -qq update && apt-get -y -qq build-dep ./ && DEB_BUILD_OPTIONS=nocheck dpkg-buildpackage -us -uc -b
        rc=$?; cp /b/*.deb /w/out/ 2>/dev/null; chown -R "$HOST_UID:$HOST_GID" /w/out; exit $rc' \
        > "$W/log/build.log" 2>&1 || { tail -20 "$W/log/build.log"; die "build of $name failed" 3; }
    debdir=$W/out
fi
for f in "$debdir"/*.deb; do
    case ${f##*/} in *-dbgsym_*) continue ;; esac
    cp "$f" "$W/deb/"
done
ls "$W"/deb/*.deb >/dev/null 2>&1 || die "no package under test in $debdir" 3
under=$(for f in "$W"/deb/*.deb; do b=${f##*/}; echo "${b%%_*}"; done | sort -u | xargs)
echo "run-lifecycle: packages under test: $(debs_in "$W/deb")"

# --- el repositorio local sin los paquetes bajo prueba (enlaces duros: un "make debs" posterior,
# que recrea deb/repo, no cambia una prueba en ejecución) ---
[ -f "$LREPO/Packages" ] || die "$LREPO/Packages not found (make debs)" 3
awk -v skip=" $under " 'BEGIN { RS = ""; ORS = "\n\n" }
    { p = $0; sub(/^Package: /, "", p); sub(/\n.*/, "", p); if (index(skip, " " p " ") == 0) print }' \
    "$LREPO/Packages" > "$W/repo/Packages"
grep -o '^Filename: .*' "$W/repo/Packages" | sed 's|^Filename: \(\./\)\{0,1\}||' | while read -r f; do
    ln "$LREPO/$f" "$W/repo/$f" 2>/dev/null || cp "$LREPO/$f" "$W/repo/$f"
done

pick() { # <package> <dest dir>: la compilación más nueva de <package> en la copia del repositorio local
    local f
    f=$(printf '%s\n' "$W/repo/$1"_*.deb | sort -V | tail -1)
    [ -f "$f" ] || f=""
    [ -n "$f" ] || die "$1 not in $LREPO (make debs)" 3
    cp "$f" "$2/"
}
if [ -z "$MODE" ]; then
    if grep -q 'siblings/' "$W/src/$name/$TEST"; then MODE=siblings; else MODE=preinstall; fi
fi
case $MODE in siblings|preinstall) ;; *) die "MODE=$MODE in $conf (siblings or preinstall)" ;; esac
if [ "$MODE" = siblings ]; then
    named=$(grep -o 'siblings/[a-z0-9][a-z0-9.+-]*_' "$W/src/$name/$TEST" | sed 's|^siblings/||; s|_$||')
    # shellcheck disable=SC2086  # word lists
    for p in $(printf '%s\n' $named $SIBLINGS | sort -u); do
        case " $under " in *" $p "*) continue ;; esac
        pick "$p" "$W/deb/siblings"
    done
fi
for p in $EXTRA_DEBS; do pick "$p" "$W/deb"; done
[ -z "$upfrom" ] || cp "$upfrom" "$W/up/"
chmod -R a+rX "$W"
echo "run-lifecycle: mode $MODE; siblings: $(debs_in "$W/deb/siblings")"

# --- el contenedor systemd (compose.yaml) ---
# shellcheck disable=SC2086  # DOCKER_ARGS holds several arguments
$DOCKER run -d --name "$ctr" --cgroupns=host --tmpfs /run --tmpfs /run/lock --tmpfs /tmp \
    -v /sys/fs/cgroup:/sys/fs/cgroup:rw --stop-signal SIGRTMIN+3 $DOCKER_ARGS "${unsafe[@]}" \
    --tmpfs /var/tmp/vt -e TMPDIR=/var/tmp/vt -v "$W:/w:ro" -v "$here/inner.sh:/lc/inner.sh:ro" \
    "$IMAGE" > /dev/null || die "docker run $IMAGE failed" 3
$DOCKER exec -e TMPDIR=/var/tmp/vt -e LC_TREE="/w/src/$name" -e LC_MODE="$MODE" \
    -e LC_INSTALL="$INSTALL" -e LC_UNDER="$under" -e LC_UPGRADE="${upfrom:+/w/up/${upfrom##*/}}" \
    "$ctr" bash /lc/inner.sh 2>&1 | tee "$W/log/lifecycle.log"
rc=${PIPESTATUS[0]}
# la última línea "<label>: pass=N fail=M" de la prueba ("tests:" en la mayoría de los repositorios,
# "deb_lifecycle_test:" en tlania-asterisk)
counts=$(grep -oE '^[A-Za-z0-9_.-]+: pass=[0-9]+ fail=[0-9]+' "$W/log/lifecycle.log" | tail -1)
pass=$(printf '%s' "$counts" | sed -n 's/.*pass=\([0-9]*\).*/\1/p')
fail=$(printf '%s' "$counts" | sed -n 's/.*fail=\([0-9]*\).*/\1/p')
[ -n "$counts" ] || [ "$rc" != 0 ] || rc=3
echo "RESUMEN: $name pass=${pass:-?} fail=${fail:-?} rc=$rc mode=$MODE${upfrom:+ upgrade-from=${upfrom##*/}} log=$W/log/lifecycle.log"
exit "$rc"
