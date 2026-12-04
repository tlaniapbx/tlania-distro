#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# shellcheck disable=SC2016  # check strings are eval'd: their $ expands there
# probe_test.sh: autoprueba sin conexión del hecho de migración de nombres de probe.sh (R8) sobre una
# raíz sintética (--root). La sonda escanea solo los archivos SQLite que existen (pasar uno ausente
# hace que tlania-name-migration salga con 2, "not a regular SQLite file") y aun así hace fallar el
# hecho cuando el escaneo mismo encuentra algo. meet.db, del módulo Meet retirado (EXT-001), no se
# escanea aunque exista: la migración ya no lo trae. Necesita bash, sed.
set -u
LC_ALL=C; export LC_ALL
H=$(cd "$(dirname "$0")" && pwd)
W=$(mktemp -d) || exit 2
trap 'rm -rf "$W"' EXIT
fail=0
check() { if eval "$2"; then echo "PASS: $1"; else echo "FAIL: $1"; fail=1; fi; }

R=$W/root
mkdir -p "$R/etc" "$R/var/www/db" "$R/usr/share/tlania/migration"
printf 'mysqlrootpwd=x\n' > "$R/etc/tlania.conf"
for f in settings.db menu.db acl.db; do : > "$R/var/www/db/$f"; done
# sustituto de tlania-name-migration: como la herramienta real, una ruta --sqlite que no es un archivo
# regular es un error de configuración (exit 2); SCAN_RC es el resultado del escaneo en otro caso
cat > "$R/usr/share/tlania/migration/tlania-name-migration" << 'EOF'
#!/bin/bash
printf '%s\n' "$*" > "$ARGS_LOG"
while [ $# -gt 0 ]; do
    if [ "$1" = --sqlite ]; then [ -f "$2" ] || { echo "not a regular SQLite file: $2" >&2; exit 2; }; shift; fi
    shift
done
exit "${SCAN_RC:-0}"
EOF
chmod 755 "$R/usr/share/tlania/migration/tlania-name-migration"
export ARGS_LOG=$W/args

fact() { sed -n "s/^$1=//p" "$2"; }

SCAN_RC=0 bash "$H/probe.sh" --root "$R" --out "$W/f1.env" > /dev/null 2>&1
check "scan rc 0 (got '$(fact name_scan_rc "$W/f1.env")')" '[ "$(fact name_scan_rc "$W/f1.env")" = 0 ]'
check "the three existing files are scanned" 'grep -q "settings.db" "$W/args" && grep -q "menu.db" "$W/args" && grep -q "acl.db" "$W/args"'

: > "$R/var/www/db/meet.db"
SCAN_RC=0 bash "$H/probe.sh" --root "$R" --out "$W/f2.env" > /dev/null 2>&1
check "EXT-001: a meet.db left by the retired Meet module is not scanned" '! grep -q "meet.db" "$W/args" && [ "$(fact name_scan_rc "$W/f2.env")" = 0 ]'

rm "$R/var/www/db/acl.db"
SCAN_RC=0 bash "$H/probe.sh" --root "$R" --out "$W/f4.env" > /dev/null 2>&1
check "an absent SQLite file is not passed to the scan" '! grep -q "acl.db" "$W/args" && [ "$(fact name_scan_rc "$W/f4.env")" = 0 ]'
: > "$R/var/www/db/acl.db"

SCAN_RC=3 bash "$H/probe.sh" --root "$R" --out "$W/f3.env" > /dev/null 2>&1
check "unclassified matches still fail the fact (rc 3)" '[ "$(fact name_scan_rc "$W/f3.env")" = 3 ]'

exit $fail
