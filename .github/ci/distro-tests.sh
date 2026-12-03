#!/bin/bash
# CI sin conexión de tlania-distro (.github/workflows/distro.yml): ejecuta cada suite de pruebas que no necesita
# red, QEMU/KVM, Docker ni ISO compilada, luego ShellCheck sobre el código shell.
#
# Uso, desde la raíz del repositorio, en un contenedor debian:13:
#   bash .github/ci/distro-tests.sh --install   instala las herramientas de abajo (apt-get), luego ejecuta
#   bash .github/ci/distro-tests.sh             ejecuta con las herramientas ya presentes
#   bash .github/ci/distro-tests.sh --install-only
# En local (la red solo la necesita --install):
#   docker run --rm -v "$PWD:/w:ro" -w /w debian:13 bash .github/ci/distro-tests.sh --install
#
# Suites: iso/tests, tests/install, tests/release, tests/migration, lab/tests, repo/tests
# (*_test.sh), docker/tests/lifecycle_runner_test.sh, tests/plan_board_test.sh,
# tools/legal/*_test.sh, netinstall/tests, rename/gate/*_test.sh, rename/tests/test_*.py,
# tests/lint/*_test.sh (ShellCheck con su nivel por omisión sobre lab/ tools/ iso/ repo/ tests/ .github/ci/).
# Cada una se ejecuta desde la raíz del repositorio con TLANIA_TEST_OFFLINE=1 y un límite de tiempo de
# TLANIA_TEST_TIMEOUT segundos (por omisión 600); una suite que excede su límite se mata y falla.
# .github/ci/distro-skip lista las suites que no se ejecutan aquí, una por línea con su motivo:
#   <ruta relativa al repositorio>  # motivo
# Una entrada sin motivo, o que nombra un archivo que no existe, es un fallo.
# Una suite que necesita una herramienta de NEEDS abajo se omite cuando falta la herramienta, salvo bajo
# GitHub Actions, donde eso es un fallo.
# Si se inicia como root, el script crea el usuario tlaniaci y ejecuta las suites como ese usuario.
# ShellCheck (-x -S warning, desde la raíz, de modo que "# shellcheck source=<repo path>" se resuelva) verifica
# cada *.sh y cada script bash/sh sin extensión bajo lab/ iso/ netinstall/ tests/
# docker/lifecycle/.
# El repositorio puede ser de solo lectura: los registros van a TLANIA_CI_OUT (por omisión: un directorio temporal).
# La salida termina con "tests: pass=N fail=M skip=K"; estado de salida 1 cuando M > 0.
set -uo pipefail

PACKAGES="ca-certificates bash coreutils findutils grep sed gawk diffutils file procps util-linux
 passwd git python3 python3-yaml shellcheck jq gnupg gpg-agent sqv dpkg-dev fakeroot build-essential debhelper
 xorriso aptly
 debootstrap debconf apt-utils sqlite3 mariadb-server mariadb-client curl openssh-client git-filter-repo"

# herramientas que una suite necesita además de bash/coreutils: sin ellas la suite se omite con este motivo
# en local, y falla bajo GitHub Actions (donde --install-only las instaló todas)
declare -A NEEDS=(
    [tests/release/go_public_test.sh]=jq [tests/release/rewrite_history_test.sh]=git-filter-repo [lab/tests/pve_lib_test.sh]=jq [lab/tests/run_from_zero_test.sh]=jq
    [repo/tests/publish_test.sh]=aptly [repo/tests/rotation_test.sh]=aptly [repo/tests/collect_test.sh]=dh
    [repo/tests/act_release_test.sh]=python3-yaml [tests/lint/shellcheck_all_test.sh]=shellcheck
)
have() { # <tool>
    case $1 in
        python3-yaml) python3 -c 'import yaml' 2> /dev/null ;;
        *) command -v "$1" > /dev/null ;;
    esac
}

install=0
case ${1:-} in
    --install) install=1 ;;
    --install-only) install=2 ;;
    '') ;;
    *) echo "usage: $0 [--install|--install-only]" >&2; exit 2 ;;
esac

cd "$(dirname "$0")/../.." || exit 2
top=$(pwd)
export TLANIA_TEST_OFFLINE=1 DEBIAN_FRONTEND=noninteractive
# el checkout puede pertenecer a otro usuario (un bind mount, el workspace del runner): se deja que git lo lea
# sin escribir ninguna configuración de git
export GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0=safe.directory GIT_CONFIG_VALUE_0='*'
limit=${TLANIA_TEST_TIMEOUT:-600}
group() { [ -n "${GITHUB_ACTIONS:-}" ] && echo "::group::$*" || echo "== $*"; }
endgroup() { [ -z "${GITHUB_ACTIONS:-}" ] || echo "::endgroup::"; }

if [ "$install" -gt 0 ]; then
    group "Packages"
    # shellcheck disable=SC2086 # one word per package
    { apt-get -qq update && apt-get -y -qq install --no-install-recommends $PACKAGES; } ||
        { echo "::error::apt-get install failed"; exit 1; }
    endgroup
    [ "$install" = 2 ] && exit 0
fi

# las suites se ejecutan como un usuario normal, como en la máquina de un desarrollador: varias rechazan root
# (tests/migration/t06_to_export.sh) y mariadbd no inicia como root
ciuser=tlaniaci
if [ "$(id -u)" = 0 ]; then
    id "$ciuser" > /dev/null 2>&1 || useradd -m -s /bin/bash "$ciuser" ||
        { echo "::error::cannot create the user $ciuser"; exit 1; }
    out=${TLANIA_CI_OUT:-$(mktemp -d)}
    mkdir -p "$out" && chown "$ciuser:" "$out" || exit 1
    exec runuser -u "$ciuser" -- env HOME="/home/$ciuser" USER="$ciuser" LOGNAME="$ciuser" \
        TLANIA_CI_OUT="$out" bash "$top/.github/ci/distro-tests.sh"
fi
out=${TLANIA_CI_OUT:-$(mktemp -d)}
mkdir -p "$out" || exit 1
echo "user $(id -un), logs in $out"

group "Tools"
for c in bash git python3 shellcheck jq gpg sqv dpkg-deb fakeroot xorriso aptly sqlite3 mariadb; do
    printf '%-10s %s\n' "$c" "$(command -v "$c" || echo MISSING)"
done
printf '%-10s %s\n' python3-yaml "$(have python3-yaml && echo yes || echo MISSING)"
endgroup

pass=0 fail=0 skip=0
failed=()
declare -A skipped=()

# lista de omisión: "<ruta>  # motivo"
while IFS= read -r line; do
    case $line in ''|'#'*) continue ;; esac
    path=$(printf '%s\n' "${line%%#*}" | sed 's/[[:space:]]*$//')
    reason=$(printf '%s\n' "$line" | sed -n 's/^[^#]*#[[:space:]]*//p')
    if [ -z "$reason" ]; then
        echo "FAIL .github/ci/distro-skip: '$path' has no reason"; fail=$((fail + 1)); failed+=("distro-skip:$path")
    elif [ ! -f "$path" ]; then
        echo "FAIL .github/ci/distro-skip: '$path' does not exist"; fail=$((fail + 1)); failed+=("distro-skip:$path")
    else
        skipped[$path]=$reason
    fi
done < .github/ci/distro-skip

shopt -s nullglob
suites=(iso/tests/*_test.sh tests/install/*_test.sh tests/release/*_test.sh tests/migration/*_test.sh
    lab/tests/*_test.sh docker/tests/lifecycle_runner_test.sh tests/plan_board_test.sh
    tools/legal/*_test.sh netinstall/tests/*_test.sh netinstall/tests/test-*.sh repo/tests/*_test.sh
    tests/docs/*_test.sh rename/gate/*_test.sh rename/tests/test_*.py tests/lint/*_test.sh)
shopt -u nullglob

run() { # <name> <command...>
    local name=$1 log rc start
    shift
    log=$out/$(printf '%s' "$name" | tr '/' '_').log
    start=$SECONDS
    timeout -k 10 "$limit" "$@" > "$log" 2>&1 < /dev/null
    rc=$?
    if [ "$rc" = 0 ]; then
        echo "PASS $name ($((SECONDS - start)) s)"; pass=$((pass + 1))
    else
        [ "$rc" = 124 ] && echo "FAIL $name: killed after $limit s" || echo "FAIL $name: exit $rc ($((SECONDS - start)) s)"
        fail=$((fail + 1)); failed+=("$name")
        group "output of $name (last 40 lines, full log $log)"
        tail -40 "$log"
        endgroup
    fi
}

group "Suites"
for t in "${suites[@]}"; do
    if [ -n "${skipped[$t]+x}" ]; then
        echo "SKIP $t: ${skipped[$t]}"; skip=$((skip + 1)); continue
    fi
    need=${NEEDS[$t]:-}
    if [ -n "$need" ] && ! have "$need"; then
        if [ -n "${GITHUB_ACTIONS:-}" ]; then
            echo "FAIL $t: needs $need, not installed"; fail=$((fail + 1)); failed+=("$t")
        else
            echo "SKIP $t: needs $need, not installed here"; skip=$((skip + 1))
        fi
        continue
    fi
    case $t in
        *.py) run "$t" python3 "$t" ;;
        *) run "$t" bash "$t" ;;
    esac
done
endgroup

group "ShellCheck"
mapfile -t sc < <(find lab iso netinstall tests docker/lifecycle -type f \
    \( -name '*.sh' -o ! -name '*.*' \) -print | sort | while read -r f; do
        case $f in *.sh) echo "$f" ;; *) head -c 64 "$f" | grep -qE '^#!.*\b(ba)?sh\b' && echo "$f" ;; esac
    done)
echo "${#sc[@]} files"
endgroup
# solo advertencias y errores: el código usa "A && B || C" y "$" literal entre comillas simples a propósito
run "shellcheck (${#sc[@]} files)" shellcheck -x -S warning "${sc[@]}"

[ "$fail" = 0 ] || printf 'failed: %s\n' "${failed[@]}"
echo "tests: pass=$pass fail=$fail skip=$skip"
[ "$fail" = 0 ]
