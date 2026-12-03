#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# Prueba de la compuerta de paquetes .deb no_issabel_deb.sh.
#   modo fixture: las capturas versionadas fixtures/deb/text/{clean,planted} (no necesita dpkg-deb)
#   modo en vivo: construye fixtures/deb/pkg en un .deb al momento de la prueba, luego introduce un nombre antiguo a la
#                 vez (nombre de paquete, ruta, script de mantenedor, campo de control, campos de relación;
#                 los nombres exentos de herramienta y de compuerta nunca ocultan otro nombre antiguo en la misma línea) y
#                 verifica que solo la sección introducida lo reporte; --capture de los paquetes construidos limpio y
#                 totalmente alterado debe ser igual a las capturas versionadas.
# Los sidecars REUSE (<file>.license) junto a los archivos de fixture licencian esos archivos en el
# repositorio; no son contenido del paquete ni texto capturado, así que el paquete se construye
# sin ellos y la comparación con las capturas versionadas los deja fuera.
# Uso: bash no_issabel_deb_test.sh   (necesita dpkg-deb; NO_ISSABEL_DEB_FIXTURE_ONLY=1 ejecuta solo la
#        parte de fixture, para hosts sin dpkg). Sale con 0 si pasa, 1 ante un fallo, 2 ante un error de preparación.
set -u
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
gate=$here/no_issabel_deb.sh
fx=$here/fixtures/deb
fail=0
ok()  { echo "ok   $*"; }
bad() { echo "FAIL $*"; fail=1; }
old=issa; old=${old}bel    # la palabra que la compuerta prohíbe, introducida solo al momento de la prueba
work=$(mktemp -d) || exit 2
trap 'rm -rf "$work"' EXIT

run() { out=$(NO_ISSABEL_SHOW=50 bash "$gate" "$@" 2>&1); rc=$?; }
hits() { grep -c "\\[$1\\]" <<<"$out"; }    # líneas de reporte de una sección
expect() {    # $1 etiqueta, $2 rc, luego section=cuenta...; toda sección no nombrada debe tener 0 hallazgos
    local label=$1 want_rc=$2 s n w; shift 2
    [ "$rc" = "$want_rc" ] || { bad "$label: exit $rc, want $want_rc"; printf '%s\n' "$out"; return; }
    for s in name files scripts requires provides header; do
        w=0
        for n in "$@"; do [ "${n%%=*}" = "$s" ] && w=${n#*=}; done
        [ "$(hits "$s")" = "$w" ] || { bad "$label: [$s] $(hits "$s") hit(s), want $w"; printf '%s\n' "$out"; return; }
    done
    ok "$label"
}

# --- modo fixture ---
run --fixture "$fx/text/clean"; expect "fixture clean: old names the gate keeps give no hit" 0
run --fixture "$fx/text/planted"
expect "fixture planted: every planted section reports" 1 name=1 files=3 scripts=2 requires=1 provides=1 header=1
mkdir "$work/partial"; cp "$fx/text/clean/name" "$work/partial/"
run --fixture "$work/partial"
if [ "$rc" = 2 ] && grep -q 'missing fixture file' <<<"$out"; then ok "fixture with a missing file: exit 2"; else bad "fixture with a missing file: exit $rc"; fi
run; if [ "$rc" = 2 ]; then ok "no argument: exit 2"; else bad "no argument: exit $rc"; fi
run --bogus; if [ "$rc" = 2 ]; then ok "unknown option: exit 2"; else bad "unknown option: exit $rc"; fi

if [ "${NO_ISSABEL_DEB_FIXTURE_ONLY:-}" = 1 ]; then
    echo "live part not run (NO_ISSABEL_DEB_FIXTURE_ONLY=1)"
    if [ $fail = 0 ]; then echo "no_issabel_deb_test: PASS (fixture part)"; else echo "no_issabel_deb_test: FAIL"; fi
    exit $fail
fi
command -v dpkg-deb >/dev/null || { echo "no_issabel_deb_test: dpkg-deb not found (set NO_ISSABEL_DEB_FIXTURE_ONLY=1 to run the fixture part only)" >&2; exit 2; }

# --- modo en vivo: se construye el paquete de fixture, se introduce un nombre antiguo a la vez ---
plant() {    # $1 árbol, $2 nombre introducido
    local t=$1 c
    c=$t/DEBIAN/control
    case $2 in
        name)     sed -i "s/^Package: tlania-gate-fixture/Package: $old-gate-fixture/" "$c" ;;
        path)     mkdir -p "$t/usr/share/$old"; echo '<?php' > "$t/usr/share/$old/old.php" ;;
        script)   sed -i "s|^exit 0|rm -rf /var/lib/$old\nexit 0|" "$t/DEBIAN/postinst" ;;
        gaterest) echo old > "$t/usr/share/tlania-gate-fixture/tests/no_issabel/$old-old.txt" ;;
        toolrest) sed -i "s|--check|--check --from /etc/$old.conf|" "$t/DEBIAN/postinst" ;;
        field)    sed -i "s/^Maintainer: Tlania Developers/Maintainer: ${old^} Packagers/" "$c" ;;
        requires) sed -i "s/^Depends: \(.*\)/Depends: \1, $old-framework/" "$c" ;;
        provides) sed -i "s/^Provides: \(.*\)/Provides: \1, tlania-$old-compat/" "$c" ;;
    esac
}
build() {    # $1 .deb de salida, $2... nombres introducidos
    local deb=$1 t; shift
    t=$work/tree.$$.$RANDOM; cp -a "$fx/pkg" "$t"
    find "$t" -type f -name '*.license' -delete
    for p in "$@"; do plant "$t" "$p"; done
    chmod 755 "$t/DEBIAN" "$t/DEBIAN/postinst"
    dpkg-deb --root-owner-group -Zgzip --build "$t" "$deb" >/dev/null || { echo "dpkg-deb --build failed" >&2; exit 2; }
}

build "$work/clean.deb"
run "$work/clean.deb"; expect "live clean .deb: no hit" 0
run --capture "$work/clean.deb" "$work/cap-clean"
if diff -r -x '*.license' "$fx/text/clean" "$work/cap-clean" >/dev/null; then ok "capture of the clean .deb equals fixtures/deb/text/clean"
else bad "capture of the clean .deb differs from fixtures/deb/text/clean"; diff -r -x '*.license' "$fx/text/clean" "$work/cap-clean"; fi

for case in name=name=1 path=files=2 gaterest=files=1 script=scripts=1 toolrest=scripts=1 field=header=1 requires=requires=1 provides=provides=1; do
    p=${case%%=*}
    build "$work/$p.deb" "$p"
    run "$work/$p.deb"; expect "live RED: old name planted ($p) reported in [${case#*=}]" 1 "${case#*=}"
done

build "$work/planted.deb" name path gaterest script toolrest field requires provides
run "$work/clean.deb" "$work/planted.deb"
expect "live clean + planted together: hits of the planted one only" 1 name=1 files=3 scripts=2 requires=1 provides=1 header=1
if grep -q '^no_issabel_deb: 9 issabel hit(s) in 2 package(s)$' <<<"$out"; then ok "summary line counts 9 hits in 2 packages"; else bad "summary line: $(tail -1 <<<"$out")"; fi
run --capture "$work/planted.deb" "$work/cap-planted"
if diff -r -x '*.license' "$fx/text/planted" "$work/cap-planted" >/dev/null; then ok "capture of the planted .deb equals fixtures/deb/text/planted"
else bad "capture of the planted .deb differs from fixtures/deb/text/planted"; diff -r -x '*.license' "$fx/text/planted" "$work/cap-planted"; fi

echo 'not a deb' > "$work/fake.deb"
run "$work/fake.deb"
if [ "$rc" = 2 ] && grep -q 'not a .deb' <<<"$out"; then ok "non-.deb input: exit 2"; else bad "non-.deb input: exit $rc"; fi
run "$work/missing.deb"; if [ "$rc" = 2 ]; then ok "missing input: exit 2"; else bad "missing input: exit $rc"; fi

if [ $fail = 0 ]; then echo "no_issabel_deb_test: PASS"; else echo "no_issabel_deb_test: FAIL"; fi
exit $fail
