#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# shellcheck disable=SC2016  # check() evaluates its condition text later, in eval
# docker/lifecycle/run-lifecycle.sh con un docker de relleno: manejo de argumentos, los paquetes que
# prepara para la prueba (siblings, extras, repositorio local sin los paquetes bajo prueba), los
# ajustes por repositorio, la línea RESUMEN y la eliminación del contenedor en todos los casos.
# Uso: bash docker/tests/lifecycle_runner_test.sh   (no necesita docker)
set -u
here=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
RUN=$here/lifecycle/run-lifecycle.sh
pass=0; fail=0
ok()  { pass=$((pass + 1)); echo "PASS: $*"; }
bad() { fail=$((fail + 1)); echo "FAIL: $*"; }
check() { if eval "$2"; then ok "$1"; else bad "$1"; fi; }
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT

# docker de relleno: registra cada llamada; "run --rm" es la compilación (escribe paquetes en el volumen /w/out),
# "run -d" el contenedor systemd, "exec" la prueba (imprime las cuentas de la prueba real)
cat > "$T/docker" <<'EOF'
#!/bin/bash
echo "$*" >> "$STUB_LOG"
case $1 in
  run)
    if [ "$2" = -d ]; then echo cafe; exit "${STUB_RUN_RC:-0}"; fi
    for a in "$@"; do case $a in *:/w/out) out=${a%:/w/out} ;; esac; done
    [ "${STUB_BUILD_RC:-0}" = 0 ] || { echo "build broke"; exit "$STUB_BUILD_RC"; }
    : > "$out/tlania-fake_1.1_all.deb"; : > "$out/tlania-fake-dbgsym_1.1_amd64.deb"; exit 0 ;;
  exec)
    printf '%s\n' "$@" | grep '^LC_' >> "$STUB_LOG"
    [ -n "${STUB_NOCOUNT:-}" ] || { echo "PASS: something"; echo "${STUB_COUNTLABEL:-tests}: pass=3 fail=${STUB_FAIL:-0}"; }; exit "${STUB_EXEC_RC:-0}" ;;
  rm) exit 0 ;;
esac
EOF
chmod +x "$T/docker"
export DOCKER=$T/docker STUB_LOG=$T/calls LIFECYCLE_WORK=$T/work LIFECYCLE_REPO=$T/repo LIFECYCLE_CONF_DIR=$T/conf
mkdir -p "$T/repo" "$T/conf" "$T/debs" "$T/empty"
for f in tlania-framework_5.0.0.40_all tlania-framework_5.0.0.44_all tlania-config-helpers_5.0.0.13_all \
         tlania-fake_1.0_all tlania-portknock_5.0.0.7_amd64; do
    : > "$T/repo/$f.deb"
    printf 'Package: %s\nVersion: %s\nFilename: ./%s.deb\nDescription: x\n\n' "${f%%_*}" "$(echo "$f" | cut -d_ -f2)" "$f" >> "$T/repo/Packages"
done
: > "$T/debs/tlania-fake_1.2_all.deb"; : > "$T/old.deb"; : > "$T/old.txt"

mkrepo() { # <dir> <test body>: un repositorio git cuyo HEAD tiene tests/deb_lifecycle_test.sh
    mkdir -p "$1/tests"; printf '%s\n' "$2" > "$1/tests/deb_lifecycle_test.sh"
    git -C "$1" init -q && git -C "$1" add -A && git -C "$1" -c user.name=t -c user.email=t@invalid commit -qm t
}
mkrepo "$T/tlania-fake" 'for f in "$D"/siblings/tlania-framework_*.deb "$D"/siblings/tlania-config-helpers_*.deb; do :; done'
mkrepo "$T/tlania-plain" 'dpkg -i "$TLANIA_DEB_DIR"/tlania-plain_1_all.deb'
mkdir -p "$T/notest"; git -C "$T/notest" init -q; : > "$T/notest/x"
git -C "$T/notest" add -A; git -C "$T/notest" -c user.name=t -c user.email=t@invalid commit -qm t

run() { : > "$T/calls"; rm -rf "$T/work"; "$RUN" "$@" > "$T/out" 2>&1; echo $? > "$T/rc"; }
rc() { cat "$T/rc"; }
removed() { grep -q '^rm -f tlania-lc-' "$T/calls"; }
work() { echo "$T"/work/*; }

# --- manejo de argumentos (sin llamada a docker) ---
run;                                    check "no arguments: usage, exit 2" '[ "$(rc)" = 2 ] && grep -q "^usage:" "$T/out" && [ ! -s "$T/calls" ]'
run "$T/tlania-fake" --bogus;           check "unknown option: exit 2" '[ "$(rc)" = 2 ] && grep -q "unknown option --bogus" "$T/out" && [ ! -s "$T/calls" ]'
run "$T/tlania-fake" "$T/tlania-plain"; check "two repositories: exit 2" '[ "$(rc)" = 2 ] && [ ! -s "$T/calls" ]'
run "$T/tlania-fake" --deb-dir;         check "--deb-dir without a value: exit 2" '[ "$(rc)" = 2 ] && [ ! -s "$T/calls" ]'
run "$T/nowhere";                       check "missing repository: exit 2" '[ "$(rc)" = 2 ] && [ ! -s "$T/calls" ]'
run "$T/notest";                        check "repository without the test in HEAD: exit 2" '[ "$(rc)" = 2 ] && grep -q "has no tests/deb_lifecycle_test.sh" "$T/out" && [ ! -s "$T/calls" ]'
run "$T/tlania-fake" --deb-dir "$T/empty"; check "--deb-dir without .deb: exit 2" '[ "$(rc)" = 2 ] && [ ! -s "$T/calls" ]'
run "$T/tlania-fake" --upgrade-from "$T/old.txt"; check "--upgrade-from not a .deb: exit 2" '[ "$(rc)" = 2 ] && [ ! -s "$T/calls" ]'

# --- compilación desde HEAD, modo siblings, la prueba pasa ---
run "$T/tlania-fake"
check "build + pass: exit 0" '[ "$(rc)" = 0 ]'
check "builds in tlania/deb-build:13 as root" 'grep -q "^run --rm --name tlania-lc-build-tlania-fake-.* -u 0 .*tlania/deb-build:13" "$T/calls"'
check "systemd container as compose.yaml" 'grep -q "^run -d --name tlania-lc-tlania-fake-.* --cgroupns=host .*--tmpfs /run .*/sys/fs/cgroup:/sys/fs/cgroup:rw --stop-signal SIGRTMIN+3 .*tlania/base:deb13-clean$" "$T/calls"'
check "the built package is under test, the dbgsym is not" '[ -f "$(work)/deb/tlania-fake_1.1_all.deb" ] && ! ls "$(work)"/deb/*dbgsym* >/dev/null 2>&1'
check "siblings named by the test: newest build from the local repository" '[ "$(cd "$(work)/deb/siblings" && echo *)" = "tlania-config-helpers_5.0.0.13_all.deb tlania-framework_5.0.0.44_all.deb" ]'
check "local repository copy without the package under test" '! grep -q "^Package: tlania-fake$" "$(work)/repo/Packages" && grep -q "^Package: tlania-framework$" "$(work)/repo/Packages" && [ ! -e "$(work)/repo/tlania-fake_1.0_all.deb" ] && [ -e "$(work)/repo/tlania-framework_5.0.0.44_all.deb" ]'
check "the test tree is HEAD (git archive)" '[ -f "$(work)/src/tlania-fake/tests/deb_lifecycle_test.sh" ] && [ ! -e "$(work)/src/tlania-fake/.git" ]'
check "mode siblings passed to the container" 'grep -q "^LC_MODE=siblings$" "$T/calls" && grep -q "^LC_UNDER=tlania-fake$" "$T/calls"'
check "RESUMEN line with the counts" 'grep -q "^RESUMEN: tlania-fake pass=3 fail=0 rc=0 mode=siblings" "$T/out"'
check "container removed" 'removed'

# --- --deb-dir: sin compilación; prueba fallida ---
STUB_FAIL=2 STUB_EXEC_RC=1 run "$T/tlania-plain" --deb-dir "$T/debs"
check "--deb-dir: no build container" '! grep -q "deb-build" "$T/calls"'
check "failing test: exit status of the test" '[ "$(rc)" = 1 ]'
check "failing test: RESUMEN with fail=2" 'grep -q "^RESUMEN: tlania-plain pass=3 fail=2 rc=1 mode=preinstall" "$T/out"'
check "failing test: container removed" 'removed'
check "a test without siblings/ runs in preinstall mode" 'grep -q "^LC_MODE=preinstall$" "$T/calls"'

# --- ajustes por repositorio y --upgrade-from ---
printf 'DOCKER_ARGS="--cap-add NET_ADMIN"\nEXTRA_DEBS="tlania-portknock"\nINSTALL="tlania-system"\n' > "$T/conf/tlania-fake.conf"
run "$T/tlania-fake" --deb-dir "$T/debs" --upgrade-from "$T/old.deb"
rm -f "$T/conf/tlania-fake.conf"
check "conf: DOCKER_ARGS reach docker run" 'grep -q "^run -d .*--stop-signal SIGRTMIN+3 --cap-add NET_ADMIN " "$T/calls"'
check "conf: EXTRA_DEBS copied next to the package under test" '[ -f "$(work)/deb/tlania-portknock_5.0.0.7_amd64.deb" ]'
check "conf: INSTALL passed to the container" 'grep -q "^LC_INSTALL=tlania-system$" "$T/calls"'
check "--upgrade-from: the older build is handed to the container" '[ -f "$(work)/up/old.deb" ] && grep -q "^LC_UPGRADE=/w/up/old.deb$" "$T/calls"'
check "--upgrade-from: RESUMEN names it" 'grep -q "^RESUMEN: tlania-fake pass=3 fail=0 rc=0 mode=siblings upgrade-from=old.deb" "$T/out"'

# tlania-asterisk termina con "deb_lifecycle_test: pass=N fail=M" en lugar de "tests: ..."
STUB_COUNTLABEL=deb_lifecycle_test run "$T/tlania-fake" --deb-dir "$T/debs"
check "counts line with another label: RESUMEN with the counts, exit 0" '[ "$(rc)" = 0 ] && grep -q "^RESUMEN: tlania-fake pass=3 fail=0 rc=0 " "$T/out"'

# --- fallos antes de la prueba: aun así se limpia ---
STUB_BUILD_RC=1 run "$T/tlania-fake"
check "build failure: exit 3, no systemd container, cleanup ran" '[ "$(rc)" = 3 ] && ! grep -q "^run -d" "$T/calls" && removed'
STUB_RUN_RC=125 run "$T/tlania-fake" --deb-dir "$T/debs"
check "docker run failure: exit 3, cleanup ran" '[ "$(rc)" = 3 ] && ! grep -q "^exec" "$T/calls" && removed'
STUB_NOCOUNT=1 STUB_EXEC_RC=3 run "$T/tlania-fake" --deb-dir "$T/debs"
check "setup failure in the container (no counts): RESUMEN pass=? fail=? rc=3, cleanup ran" '[ "$(rc)" = 3 ] && grep -q "^RESUMEN: tlania-fake pass=? fail=? rc=3 " "$T/out" && removed'
STUB_NOCOUNT=1 run "$T/tlania-fake" --deb-dir "$T/debs"
check "exit 0 without counts is not a pass: rc=3" '[ "$(rc)" = 3 ] && grep -q "^RESUMEN: tlania-fake pass=? fail=? rc=3 " "$T/out"'

echo "tests: pass=$pass fail=$fail"
[ "$fail" -eq 0 ]
