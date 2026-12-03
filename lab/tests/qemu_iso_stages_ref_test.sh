#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# shellcheck disable=SC2015  # ok/bad always return 0
# lab/qemu-iso-stages.sh --tests-ref REF (preparación de la batería): las suites GUI (tlania-distro),
# la batería de servidor real (tlaniaPBX) y la muestra de port knocking (tlania-security) pueden tomarse todas
# de una sola revisión explícita (la etiqueta rc), dada como --tests-ref o TLANIA_TESTS_REF; el
# valor por omisión sigue siendo las suites GUI en HEAD y la batería en debian13. Cada ejecución registra una línea
#   tests-ref REF tlania-distro SHA tlaniaPBX SHA tlania-security SHA|none
# en DIR/stages.txt (REF es "gui=A,battery=B" cuando las dos refs difieren), escrita antes de
# contactar al invitado; --print-sources imprime esa línea y se detiene. Las refs se resuelven antes de cualquier
# contacto con el invitado: una ref desconocida falla, una mal formada es un error de uso. Usa tres repositorios git
# temporales; el caso del directorio de ejecución usa --ssh-port 0, que ssh rechaza sin conectarse.
set -u
# shellcheck source=lab/tests/lib.sh
. "$(dirname "$0")/lib.sh"
if ! command -v git >/dev/null; then
    bad "git available (the suites come from git refs)"
    summary
    exit 1
fi

W=$(mktemp -d)
trap 'rm -rf "$W"' EXIT
S=$LAB_TOP/lab/qemu-iso-stages.sh
TAG=tlania-0.1.0-alpha.3-rc1
export GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@example.invalid GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@example.invalid
export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1

# mkrepo DIR FILE...: un repositorio cuyos archivos dicen "rc" en TAG (anotada) y "head" después;
# una rama debian13 apunta al commit etiquetado más uno más ("branch")
mkrepo() {
    local r=$1 f; shift
    git init -q -b main "$r"
    for f; do mkdir -p "$r/$(dirname "$f")"; echo "rc $f" > "$r/$f"; done
    git -C "$r" add -A && git -C "$r" commit -qm rc && git -C "$r" tag -a -m rc "$TAG"
    git -C "$r" branch debian13
    for f; do echo "head $f" > "$r/$f"; done
    git -C "$r" commit -qam head
    git -C "$r" checkout -q debian13
    for f; do echo "branch $f" > "$r/$f"; done
    git -C "$r" commit -qam branch
    git -C "$r" checkout -q main
}
mkrepo "$W/distro" docker/tests/gui_modules_test.sh docker/tests/gui_functional_a.sh docker/tests/gui_functional_b.sh
mkrepo "$W/pbx" tests/real-server/vm.sh tests/web/formpost.py tests/sipp/a.xml
mkrepo "$W/sec" setup/usr/src/portknock-client-sample/knock.c
export TLANIA_DISTRO_REPO=$W/distro TLANIAPBX_REPO=$W/pbx TLANIA_SECURITY_REPO=$W/sec
unset TLANIA_TESTS_REF
sha() { git -C "$1" rev-parse "$2^{commit}"; }

# --- --print-sources ----------------------------------------------------------------------
out=$(bash "$S" --print-sources 2>&1); rc=$?
want="tests-ref gui=HEAD,battery=debian13 tlania-distro $(sha "$W/distro" HEAD) tlaniaPBX $(sha "$W/pbx" debian13) tlania-security $(sha "$W/sec" debian13)"
[ "$rc" = 0 ] && [ "$out" = "$want" ] && ok "default: GUI suites at HEAD, battery at debian13, recorded" ||
    bad "default sources (rc $rc: '$out', want '$want')"
out=$(TLANIA_TESTS_REF='' bash "$S" --print-sources 2>&1); rc=$?
[ "$rc" = 0 ] && [ "$out" = "$want" ] && ok "empty TLANIA_TESTS_REF: the defaults" || bad "empty TLANIA_TESTS_REF (rc $rc: '$out')"

want="tests-ref $TAG tlania-distro $(sha "$W/distro" "$TAG") tlaniaPBX $(sha "$W/pbx" "$TAG") tlania-security $(sha "$W/sec" "$TAG")"
out=$(bash "$S" --print-sources --tests-ref "$TAG" 2>&1); rc=$?
[ "$rc" = 0 ] && [ "$out" = "$want" ] && ok "--tests-ref TAG: every suite at the tag's commit" || bad "--tests-ref TAG (rc $rc: '$out')"
out=$(TLANIA_TESTS_REF=$TAG bash "$S" --print-sources 2>&1); rc=$?
[ "$rc" = 0 ] && [ "$out" = "$want" ] && ok "TLANIA_TESTS_REF=TAG: same as --tests-ref" || bad "TLANIA_TESTS_REF (rc $rc: '$out')"

rm -rf "$W/sec"
out=$(bash "$S" --print-sources --tests-ref "$TAG" 2>&1); rc=$?
[ "$rc" = 0 ] && [[ $out == *" tlania-security none" ]] && ok "no tlania-security: recorded as none" || bad "no tlania-security (rc $rc: '$out')"
mkrepo "$W/sec" setup/usr/src/portknock-client-sample/knock.c

out=$(bash "$S" --print-sources --tests-ref no-such-ref 2>&1); rc=$?
[ "$rc" = 1 ] && grep -q "no-such-ref" <<<"$out" && ! grep -q '^tests-ref ' <<<"$out" && ok "unknown ref: fails, nothing recorded" ||
    bad "unknown ref (rc $rc: '$out')"
for r in '-x' 'a..b' 'a b' 'a;b' ''; do
    out=$(bash "$S" --print-sources --tests-ref "$r" 2>&1); rc=$?
    [ "$rc" = 2 ] && ok "malformed ref '$r': usage error" || bad "malformed ref '$r' (rc $rc: '$out')"
done
out=$(bash "$S" --print-sources --tests-ref "$TAG" --gui-ref HEAD 2>&1); rc=$?
[ "$rc" = 2 ] && grep -q 'tests-ref' <<<"$out" && ok "--tests-ref with --gui-ref: usage error" || bad "--tests-ref with --gui-ref (rc $rc: '$out')"
out=$(TLANIA_TESTS_REF=$TAG bash "$S" --print-sources --battery-ref debian13 2>&1); rc=$?
[ "$rc" = 2 ] && ok "TLANIA_TESTS_REF with --battery-ref: usage error" || bad "TLANIA_TESTS_REF with --battery-ref (rc $rc: '$out')"
bash "$S" --help 2>&1 | grep -q -- '--tests-ref' && ok "--help documents --tests-ref" || bad "--help documents --tests-ref"
# las verificaciones de uso siguen yendo primero: una copia fuera de todo repositorio git aun así nombra la etapa incorrecta
mkdir -p "$W/nogit"; cp "$S" "$W/nogit/s.sh"
out=$(env -u TLANIA_DISTRO_REPO -u TLANIAPBX_REPO -u TLANIA_SECURITY_REPO bash "$W/nogit/s.sh" --stages bogus --ssh-port 1 --run-dir "$W/none" 2>&1); rc=$?
[ "$rc" = 1 ] && grep -q 'unknown stage bogus' <<<"$out" && ok "usage checks run before the revisions are resolved" || bad "usage checks first (rc $rc: $out)"

# --- un directorio de ejecución: las fuentes y la línea llegan antes de contactar al invitado ---------
R=$W/run
mkdir -p "$R/media"
for f in id_ed25519 root.pw admin.pw mariadb.pw; do echo "x-$f" > "$R/$f"; done
printf 'TLANIA_ADMIN_PASSWORD=x\nTLANIA_MARIADB_PASSWORD=y\n' > "$R/media/firstboot.answers"
out=$(bash "$S" --run-dir "$R" --ssh-port 0 --stages battery --tests-ref "$TAG" 2>&1); rc=$?
[ "$rc" != 0 ] && grep -q 'no SSH' <<<"$out" && ok "run dir: no guest on port 0, script stops" || bad "run dir stops (rc $rc: $out)"
grep -qx "tests-ref $TAG tlania-distro $(sha "$W/distro" "$TAG") tlaniaPBX $(sha "$W/pbx" "$TAG") tlania-security $(sha "$W/sec" "$TAG")" "$R/stages.txt" 2>/dev/null &&
    ok "run dir: stages.txt records the tests-ref line" || bad "run dir: stages.txt records the tests-ref line ($(cat "$R/stages.txt" 2>/dev/null))"
[ "$(cat "$R/battery-src/tests/real-server/vm.sh" 2>/dev/null)" = "rc tests/real-server/vm.sh" ] &&
    [ "$(cat "$R/battery-src/docker/tests/gui_functional_a.sh" 2>/dev/null)" = "rc docker/tests/gui_functional_a.sh" ] &&
    [ "$(cat "$R/tlania-security/setup/usr/src/portknock-client-sample/knock.c" 2>/dev/null)" = "rc setup/usr/src/portknock-client-sample/knock.c" ] &&
    ok "run dir: battery, GUI suites and knock client come from the tag" || bad "run dir: sources from the tag"
rm -rf "$R/battery-src" "$R/stages.txt"
bash "$S" --run-dir "$R" --ssh-port 0 --stages battery >/dev/null 2>&1
[ "$(cat "$R/battery-src/tests/real-server/vm.sh" 2>/dev/null)" = "branch tests/real-server/vm.sh" ] &&
    [ "$(cat "$R/battery-src/docker/tests/gui_modules_test.sh" 2>/dev/null)" = "head docker/tests/gui_modules_test.sh" ] &&
    grep -q '^tests-ref gui=HEAD,battery=debian13 ' "$R/stages.txt" &&
    ok "run dir, no --tests-ref: defaults unchanged (HEAD, debian13) and recorded" || bad "run dir defaults ($(cat "$R/stages.txt" 2>/dev/null))"

summary
