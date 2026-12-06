#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# inventory_check.sh: verificación de consistencia de los contratos de migración (docs/migration/).
#
#   1. docs/migration/path-map.tsv: encabezado, 11 columnas, ids de elemento únicos, sintaxis de handler/owner/mode;
#      toda fila con una llave de capa coincide con los datos de la plataforma: la columna Debian es igual al valor
#      de la llave en debian13.conf (o está bajo él) y la columna el10-tlania al valor en el
#      fixture EL10 test-el10.conf; ninguna columna Debian contiene un valor de capa exclusivo de EL.
#   2. Todo id de elemento del mapa de rutas está descrito en docs/migration/state-inventory.md.
#   3. Cobertura: toda fila P7 de rename/map.tsv, toda ruta de ETC_PATHS de la
#      herramienta puente (etiqueta el10-bridge-final de tlania-framework) y todo componente del
#      plan de backupengine tiene una fila en la tabla "Cobertura" de state-inventory.md clasificada como
#      migrado, regenerado, informado o no migrado. 0 sin clasificar.
#   4. El ejemplo desarrollado de docs/migration/manifest-v1.md es JSON válido, tiene formato 1, y
#      nombra solo elementos del mapa de rutas.
#
# Los clones hermanos se buscan junto a tlania-distro (el espacio de trabajo Tlania/) o mediante las
# variables de abajo. Una fuente faltante se reporta como SKIP; STRICT=1 convierte todo SKIP en FAIL.
# Exit 0 cuando nada falló. Necesita bash, awk, grep, sed; git para la herramienta puente; python3 o
# php para la verificación de JSON.
set -u
LC_ALL=C; export LC_ALL

here=$(cd "$(dirname "$0")/../.." && pwd)
ws=$(dirname "$here")
MIG=${TLANIA_MIGRATION_DOCS:-$here/docs/migration}
MAP=${TLANIA_RENAME_MAP:-$here/rename/map.tsv}
LAYER_DEB=${TLANIA_LAYER_DEBIAN:-$ws/tlania-config_helpers/platform/platform.d/debian13.conf}
LAYER_EL=${TLANIA_LAYER_EL10:-$ws/tlania-config_helpers/tests/fixtures/platform.d/test-el10.conf}
BE=${TLANIA_BACKUPENGINE:-$ws/tlania-system/setup/usr/share/tlania/privileged/backupengine}
FWGIT=${TLANIA_FRAMEWORK_GIT:-$ws/tlania-framework}
BRIDGE_REF=${TLANIA_BRIDGE_REF:-el10-bridge-final:additionals/usr/bin/tlania-migrate-from-issabel}
STRICT=${STRICT:-0}

PM=$MIG/path-map.tsv
INV=$MIG/state-inventory.md
MAN=$MIG/manifest-v1.md
HEADER='item_id	src_el7	src_el8	src_el10_issabel	src_el10_tlania	debian_path	layer_key	owner_group	mode	handler	evidence'

fails=0 skips=0
pass() { echo "PASS: $*"; }
fail() { echo "FAIL: $*"; fails=$((fails + 1)); }
skip() { echo "SKIP: $*"; skips=$((skips + 1)); }
tmp=$(mktemp -d) || exit 2
trap 'rm -rf "$tmp"' EXIT

for f in "$PM" "$INV" "$MAN" "$MAP"; do
    [ -f "$f" ] || { echo "FAIL: missing $f"; exit 1; }
done

# --- 1. sintaxis del mapa de rutas ---------------------------------------------------------
if [ "$(head -n1 "$PM")" = "$HEADER" ]; then pass "path-map header"; else fail "path-map header differs from: $HEADER"; fi
bad=$(awk -F'\t' 'NR > 1 {
    w = "";
    if (NF != 11) w = w " columns=" NF;
    # los ids van en minúsculas, salvo sqlite-<nombre del archivo> (FTP.db -> sqlite-FTP)
    if ($1 !~ /^[a-z0-9][a-z0-9_-]*$/ && $1 !~ /^sqlite-[A-Za-z0-9_]+$/) w = w " bad-id";
    if (seen[$1]++) w = w " duplicate-id";
    if ($10 !~ /^(copiar|regenerar|informar)$/) w = w " handler=" $10;
    if ($8 != "-" && $8 !~ /^[a-z_][a-z0-9_-]*:[a-z_][a-z0-9_-]*$/) w = w " owner=" $8;
    if ($9 != "-" && $9 !~ /^0[0-7][0-7][0-7](\/0[0-7][0-7][0-7])?$/) w = w " mode=" $9;
    if ($11 == "" || $11 == "-") w = w " no-evidence";
    for (i = 2; i <= 6; i++) if ($i == "") w = w " empty-col" i;
    if ($10 == "copiar" && $6 == "-") w = w " copy-without-target";
    if ($10 == "copiar" && $6 !~ /^mariadb:/ && ($8 == "-" || $9 == "-")) w = w " copy-without-owner-or-mode";
    if (w != "") print "  line " NR " (" $1 "):" w
}' "$PM")
if [ -z "$bad" ]; then pass "path-map rows ($(($(wc -l < "$PM") - 1)) rows)"; else fail "path-map rows:"; echo "$bad"; fi

# --- 1b. llaves de capa --------------------------------------------------------------------
if [ -f "$LAYER_DEB" ] && [ -f "$LAYER_EL" ]; then
    bad=$(awk -F'\t' '
        FNR == 1 { file++ }
        file <= 2 {
            line = $0; sub(/[ \t]*#.*/, "", line)
            if (line !~ /=/) next
            k = line; sub(/=.*/, "", k); gsub(/^[ \t]+|[ \t]+$/, "", k)
            v = line; sub(/^[^=]*=/, "", v); gsub(/^[ \t]+|[ \t]+$/, "", v)
            if (file == 1) deb[k] = v; else el[k] = v
            next
        }
        function under(p, v) { return p == v || index(p, v "/") == 1 }
        FNR > 1 {
            id = $1; key = $7
            if (key != "-") {
                if (!(key in deb)) { print "  " id ": key " key " not in the Debian layer"; next }
                if (!(key in el)) { print "  " id ": key " key " not in the EL10 fixture"; next }
                if (!under($6, deb[key])) print "  " id ": debian_path " $6 " is not " key " = " deb[key]
                if ($5 != "-" && $5 != "?" && !under($5, el[key])) print "  " id ": src_el10_tlania " $5 " is not " key " = " el[key]
            }
            # una columna Debian nunca contiene una ruta exclusiva de EL de la capa
            for (k in el) if ((k ~ /^(dir|file)\./) && (k in deb) && el[k] != deb[k] && el[k] ~ /^\// && $6 != "-" && under($6, el[k]))
                print "  " id ": debian_path " $6 " is the EL value of " k
        }' "$LAYER_DEB" "$LAYER_EL" "$PM")
    if [ -z "$bad" ]; then pass "path-map layer keys match debian13.conf and test-el10.conf"
    else fail "path-map layer keys:"; echo "$bad"; fi
else
    skip "layer files not found ($LAYER_DEB, $LAYER_EL)"
fi

# --- 2. todo elemento del mapa de rutas está en el inventario ---------------------------------
missing=$(awk -F'\t' 'NR > 1 { print $1 }' "$PM" | while read -r id; do
    grep -qF "\`$id\`" "$INV" || echo "  $id"; done)
if [ -z "$missing" ]; then pass "every path-map item is described in state-inventory.md"
else fail "path-map items missing in state-inventory.md:"; echo "$missing"; fi

# --- 3. cobertura -----------------------------------------------------------------------
# filas de la tabla de cobertura: | <source> | `<entry>` | <class> | <item or reason> |
awk -F' \\| ' '/^\| (P7|ETC_PATHS|backupengine) \| `/ {
    src = substr($1, 3); e = $2; sub(/^`/, "", e); sub(/`$/, "", e)
    print src "\t" e "\t" $3 }' "$INV" > "$tmp/covered"
badclass=$(awk -F'\t' '$3 !~ /^(migrado|regenerado|informado|no migrado)$/ { print "  " $1 " " $2 ": " $3 }' "$tmp/covered")
[ -z "$badclass" ] || { fail "coverage rows with an unknown class:"; echo "$badclass"; }

check_cover() {   # source label, archivo con una entrada esperada por línea
    local src=$1 list=$2 n missing
    n=$(grep -c . "$list")
    missing=$(awk -F'\t' -v s="$src" 'FNR == NR { if ($1 == s) have[$2] = 1; next }
        $0 != "" && !($0 in have) { print "  " $0 }' "$tmp/covered" "$list")
    if [ -z "$missing" ]; then pass "coverage $src: $n of $n classified"
    else fail "coverage $src: unclassified entries:"; echo "$missing"; fi
}

awk -F'\t' '$1 !~ /^#/ && $5 == "P7" { print $2 }' "$MAP" > "$tmp/p7"
if [ -s "$tmp/p7" ]; then check_cover P7 "$tmp/p7"; else fail "no P7 rows read from $MAP"; fi

if git -C "$FWGIT" show "$BRIDGE_REF" > "$tmp/bridge" 2> /dev/null; then
    sed -n '/^ETC_PATHS="/,/"$/p' "$tmp/bridge" | sed 's/^ETC_PATHS="//; s/"$//' | tr ' ' '\n' | grep . > "$tmp/etc"
    if [ -s "$tmp/etc" ]; then check_cover ETC_PATHS "$tmp/etc"; else fail "ETC_PATHS not found in $BRIDGE_REF"; fi
else
    skip "bridge tool $BRIDGE_REF not readable in $FWGIT"
fi

if [ -f "$BE" ]; then
    awk '/^\$BACKUP_PLAN = array\(/ { on = 1; next } on && /^\);/ { exit }
        on && match($0, /^        \x27[A-Za-z0-9_]+\x27[ \t]*=>[ \t]*array\(/) {
            s = substr($0, 10); sub(/\x27.*/, "", s); print s }' "$BE" > "$tmp/be"
    if [ -s "$tmp/be" ]; then check_cover backupengine "$tmp/be"; else fail "no component read from $BE"; fi
else
    skip "backupengine not found ($BE)"
fi

# --- 4. ejemplo desarrollado del manifiesto -------------------------------------------------
awk '/^<!-- example-begin -->/ { on = 1; next } /^<!-- example-end -->/ { on = 0 }
    on && !/^```/ { print }' "$MAN" > "$tmp/example.json"
if [ ! -s "$tmp/example.json" ]; then
    fail "manifest-v1.md: no example between <!-- example-begin --> and <!-- example-end -->"
elif command -v python3 > /dev/null 2>&1; then
    awk -F'\t' 'NR > 1 { print $1 }' "$PM" > "$tmp/ids"
    if out=$(python3 -I -c '
import json, sys
m = json.load(open(sys.argv[1]))
ids = set(open(sys.argv[2]).read().split())
err = []
if m.get("format") != 1 or type(m.get("format")) is not int: err.append("format is not the integer 1")
for k in ("tool_version", "created_utc", "source", "versions", "mariadb", "sqlite", "files", "astdb", "packages", "warnings", "skipped", "reports", "encrypted"):
    if k not in m: err.append("missing field " + k)
items = [d["item"] for d in m.get("mariadb", {}).get("databases", [])] + [s["item"] for s in m.get("sqlite", [])] + [f["item"] for f in m.get("files", [])]
if "astdb" in m and m["astdb"]: items.append(m["astdb"]["item"])
for i in items:
    if i not in ids: err.append("item not in path-map: " + i)
print("\n".join(err)); sys.exit(1 if err else 0)
' "$tmp/example.json" "$tmp/ids" 2>&1); then pass "manifest-v1.md example: valid JSON, format 1, items in path-map"
    else fail "manifest-v1.md example:"
        # shellcheck disable=SC2001  # indents every line of a multi-line message
        echo "$out" | sed 's/^/  /'; fi
elif command -v php > /dev/null 2>&1; then
    # shellcheck disable=SC2016  # PHP code: $argv is PHP's
    if php -r 'exit(is_array(json_decode(file_get_contents($argv[1]), true)) ? 0 : 1);' "$tmp/example.json"
    then pass "manifest-v1.md example: valid JSON (php; item check needs python3)"
    else fail "manifest-v1.md example: invalid JSON"; fi
else
    skip "no python3 or php for the JSON check"
fi

echo "inventory_check: $fails failed, $skips skipped"
[ "$fails" -eq 0 ] || exit 1
[ "$STRICT" = 1 ] && [ "$skips" -gt 0 ] && exit 1
exit 0
