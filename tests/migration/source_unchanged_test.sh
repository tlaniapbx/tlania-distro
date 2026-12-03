#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# shellcheck disable=SC2034  # check strings are eval'd: the variables they name are used there
# source_unchanged_test.sh: autoprueba sin conexión de source_unchanged.sh sobre una raíz falsa sintética.
# El control negativo (dos snapshots, nada cambió) pasa; cada cambio fuera de la lista de permitidos
# falla con su ruta; los cambios en rutas permitidas y dentro de un directorio excluido pasan.
set -u
LC_ALL=C; export LC_ALL
H=$(cd "$(dirname "$0")" && pwd)
W=$(mktemp -d) || exit 2
trap 'rm -rf "$W"' EXIT
fail=0
check() { if eval "$2"; then echo "PASS: $1"; else echo "FAIL: $1"; fail=1; fi; }
U() { bash "$H/source_unchanged.sh" "$@"; }

R=$W/root
mkdir -p "$R/etc/asterisk" "$R/var/www/db" "$R/var/log" "$R/var/lib/mysql" "$R/var/tmp/tlania-rehearsal" "$R/usr/bin"
echo 'exten => 1' > "$R/etc/asterisk/extensions_custom.conf"
echo db > "$R/var/www/db/acl.db"
echo s > "$R/var/www/db/samples.db"
echo l > "$R/var/log/messages"
echo i > "$R/var/lib/mysql/ibdata1"
echo t > "$R/usr/bin/tool"
ln -s tool "$R/usr/bin/link"
X=$R/var/tmp/tlania-rehearsal
snap() { U snapshot "$1" --root "$R" --exclude "$X"; }

snap "$W/a.tsv"; snap "$W/b.tsv"
o=$(U compare "$W/a.tsv" "$W/b.tsv"); r=$?
check "negative control: two snapshots without a change PASS (rc=$r)" "[ $r = 0 ] && printf '%s\n' \"\$o\" | grep -q '^source_unchanged: PASS'"
check "snapshot paths are relative to the root, excluded directory absent" "grep -q '^/etc/asterisk/extensions_custom.conf	f	' '$W/a.tsv' && ! grep -q tlania-rehearsal '$W/a.tsv'"
check "symlink recorded with its target" "grep -q '^/usr/bin/link	l	.*	tool\$' '$W/a.tsv'"

# la salida de la exportación, registros, archivos de MariaDB y samples.db pueden cambiar
mkdir -p "$X/export"; echo secret > "$X/export/manifest.json"
echo more >> "$R/var/log/messages"; echo page >> "$R/var/lib/mysql/ibdata1"; echo s2 >> "$R/var/www/db/samples.db"
snap "$W/c.tsv"
o=$(U compare "$W/a.tsv" "$W/c.tsv"); r=$?
check "allowed paths and the excluded output directory PASS (rc=$r)" "[ $r = 0 ]"

t() { # name setup expected-line
    cp -a "$R" "$W/keep"; eval "$2"; snap "$W/d.tsv"
    o=$(U compare "$W/a.tsv" "$W/d.tsv"); r=$?
    check "$1 -> FAIL '$3' (rc=$r)" "[ $r = 1 ] && printf '%s\n' \"\$o\" | grep -qF -- '$3' && printf '%s\n' \"\$o\" | tail -n1 | grep -q '^source_unchanged: FAIL'"
    rm -rf "$R"; mv "$W/keep" "$R"
}
t "content changed" "echo x >> '$R/etc/asterisk/extensions_custom.conf'" "- /etc/asterisk/extensions_custom.conf: size"
t "mode changed" "chmod 0600 '$R/var/www/db/acl.db'" "- /var/www/db/acl.db: mode"
t "mtime changed only" "touch -d '2001-01-01' '$R/usr/bin/tool'" "- /usr/bin/tool: mtime"
t "file added" "echo n > '$R/etc/asterisk/new.conf'" "- /etc/asterisk/new.conf: added"
t "file removed" "rm '$R/var/www/db/acl.db'" "- /var/www/db/acl.db: removed"
t "symlink retargeted" "ln -sfn other '$R/usr/bin/link'" "- /usr/bin/link:"
t "same size, other content" "printf 'exten => 2\n' > '$R/etc/asterisk/extensions_custom.conf'; touch -r '$W/a.tsv' '$R/etc/asterisk/extensions_custom.conf'" "content"

U compare "$W/a.tsv" > /dev/null 2>&1; r=$?
check "usage error: exit 2" "[ $r = 2 ]"
[ "$fail" = 0 ] && echo "source_unchanged_test: all passed" || echo "source_unchanged_test: FAILED"
exit $fail
