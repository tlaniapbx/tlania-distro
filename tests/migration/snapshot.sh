#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# snapshot.sh: instantánea de solo lectura del estado migrado de un host, para la comparación antes/después
# del ensayo de migración (compare.sh). Se ejecuta en el origen antes de tlania-export
# y en el destino Tlania después de tlania-import, como root; nunca escribe fuera de OUT.
#
#   snapshot.sh --side source|target --map path-map.tsv --out OUT [options]
#     --family F           columna de origen del mapa de rutas: el7, el8, el10-issabel, el10-tlania,
#                          o auto (por omisión: /etc/os-release + /etc/issabel.conf|tlania.conf, como
#                          lo decide tlania-export). El destino siempre usa la columna Debian.
#     --root R             prefijo de toda ruta (una raíz falsa; pruebas sin conexión)
#     --db-socket S        socket de MariaDB (por omisión: el del cliente)
#     --no-mariadb         omite MariaDB (pruebas sin conexión)
#     --imap-accounts F    archivo 0600, líneas "address<TAB>password": inicio de sesión IMAP en 127.0.0.1
#                          (STARTTLS en 143, luego IMAPS 993) y el conteo de mensajes de INBOX
#     --system             también los datos de comparación de rollback: todo archivo de /var/www/db y
#                          /etc/asterisk, unidades habilitadas/activas, conjunto de reglas nft, identidad de red
#
# Salida (separada por tabuladores, ordenada con LC_ALL=C; sin valores secretos, solo resúmenes y conteos):
#   meta.tsv     key, value (side, family, created_utc)
#   mariadb.tsv  db, table, column, value: "#rows" -> COUNT(*); una columna -> "COUNT(col):SUM(CRC32(col))";
#                asterisk.admin: sumas sin la fila need_reload, cuyo valor es "@need_reload"
#   sqlite.tsv   file, table, column, value: "#rows" -> conteo; "#integrity" (tabla "#"); una columna ->
#                sha256 de sus valores quote() en orden
#   keys.tsv     file, table, key: ids de las tablas que tlania-menumerge fusiona (menu.id, acl_resource.name)
#   astdb.tsv    key, sha256 del valor (hex)
#   files.tsv    item, relpath, type (f|d), mode (octal), owner:group, size, sha256 ("-" para d);
#                un elemento de archivo único tiene relpath "."; el spool de correo lista los mensajes por contenido
#                ("msg/<sha256>#<n>") porque Cyrus 3 los mueve a otra disposición
#   counts.tsv   item, metric, value: "#present" yes|no, "#special" (enlaces, dispositivos... no listados),
#                users (sasldb), mailboxes/messages (spool de correo), vm:<ctx>/<box> (mensajes de
#                buzón de voz por casilla), line:<sha256> (elementos de conjunto de líneas), ignoreip:<entry> (fail2ban),
#                imap:<address> ok:<n>|fail|unknown; métricas "@system" con --system
#   system/      texto en bruto tras los resúmenes "@system" (--system)
# Necesita bash >= 4.2, coreutils, findutils, sed, awk, sqlite3; el cliente MariaDB para MariaDB;
# sasldblistusers2 para el conteo de usuarios sasldb; python3 (o python 2) para --imap-accounts.
set -u
LC_ALL=C; export LC_ALL
umask 077

usage() { sed -n '2,34p' "$0" | sed 's/^# \{0,1\}//' >&2; exit 2; }
die() { echo "snapshot.sh: $*" >&2; exit 1; }

side="" family=auto map="" out="" R="" dbsock="" nomariadb=0 imap="" system=0
while [ $# -gt 0 ]; do
    case $1 in
        --side) side=${2:-}; shift 2 || usage ;;
        --family) family=${2:-}; shift 2 || usage ;;
        --map) map=${2:-}; shift 2 || usage ;;
        --out) out=${2:-}; shift 2 || usage ;;
        --root) R=${2:-}; shift 2 || usage ;;
        --db-socket) dbsock=${2:-}; shift 2 || usage ;;
        --no-mariadb) nomariadb=1; shift ;;
        --imap-accounts) imap=${2:-}; shift 2 || usage ;;
        --system) system=1; shift ;;
        -h|--help) usage ;;
        *) echo "snapshot.sh: unknown argument: $1" >&2; usage ;;
    esac
done
# shellcheck disable=SC2015  # C must run when either test fails
[ -n "$side" ] && [ -n "$map" ] && [ -n "$out" ] || usage
case $side in source|target) ;; *) usage ;; esac
[ -r "$map" ] || die "path map not readable: $map"
[ ! -e "$out" ] || die "$out exists"
mkdir -p -- "$out" || die "cannot create $out"
out=$(cd -- "$out" && pwd) || die "cannot resolve $out"   # los archivos se listan desde dentro de cada árbol
R=${R%/}

# ---------------------------------------------------------------- familia / columna ---------
if [ "$side" = target ]; then
    family=debian
elif [ "$family" = auto ]; then
    ver=$(sed -n 's/^VERSION_ID=//p' "$R/etc/os-release" 2> /dev/null | tr -d '"' | head -1)
    major=${ver%%.*}
    names=tlania
    [ -e "$R/etc/issabel.conf" ] && [ ! -e "$R/etc/tlania.conf" ] && names=issabel
    case $major in
        7) family=el7 ;;
        8) family=el8 ;;
        ''|*[!0-9]*) die "cannot read VERSION_ID from /etc/os-release" ;;
        *) [ "$major" -ge 9 ] || die "unsupported source version $ver"; family=el10-$names ;;
    esac
fi
case $family in el7) col=2 ;; el8) col=3 ;; el10-issabel) col=4 ;; el10-tlania) col=5 ;; debian) col=6 ;;
    *) die "unknown family: $family" ;; esac
printf 'side\t%s\nfamily\t%s\ncreated_utc\t%s\n' "$side" "$family" "$(date -u +%Y-%m-%dT%H:%M:%SZ)" > "$out/meta.tsv"
: > "$out/mariadb.tsv"; : > "$out/sqlite.tsv"; : > "$out/keys.tsv"; : > "$out/astdb.tsv"
: > "$out/files.tsv"; : > "$out/counts.tsv"

count() { printf '%s\t%s\t%s\n' "$1" "$2" "$3" >> "$out/counts.tsv"; }
sha() { sha256sum | cut -c1-64; }

# ---------------------------------------------------------------- MariaDB ------------------
if [ "$nomariadb" = 0 ]; then
    conf=""
    for c in /etc/tlania.conf /etc/issabel.conf; do [ -r "$R$c" ] && { conf=$R$c; break; }; done
    DBPW=""
    [ -z "$conf" ] || DBPW=$(sed -n 's/^mysqlrootpwd=//p' "$conf" | head -1)
    DBPW=${DBPW%$'\r'}
    DBCLIENT=$(command -v mariadb || command -v mysql) || die "no MariaDB client (use --no-mariadb to skip)"
    # credenciales mediante una tubería (/dev/fd/3), nunca en argv ni en disco (como tlania-export)
    cnf_text() {
        local p=${DBPW//\\/\\\\}
        p=${p//\"/\\\"}
        printf '[client]\nuser=root\n'
        [ -z "$DBPW" ] || printf 'password="%s"\n' "$p"
        [ -z "$dbsock" ] || printf 'socket=%s\n' "$dbsock"
    }
    dbq() { "$DBCLIENT" --defaults-extra-file=/dev/fd/3 --default-character-set=utf8mb4 -N -B -r 3< <(cnf_text); }
    printf 'SELECT 1;\n' | dbq > /dev/null 2>&1 || die "MariaDB does not answer (use --no-mariadb to skip)"
    printf "SELECT c.table_schema, c.table_name, c.column_name FROM information_schema.columns c
JOIN information_schema.tables t ON t.table_schema = c.table_schema AND t.table_name = c.table_name
WHERE t.table_type = 'BASE TABLE' AND c.table_schema NOT IN ('information_schema','performance_schema','mysql','sys')
ORDER BY c.table_schema, c.table_name, c.ordinal_position;\n" | dbq > "$out/.columns" || die "cannot read the MariaDB catalog"
    # un SELECT por tabla: COUNT(*) y luego COUNT(col):SUM(CRC32(col)) por columna (independiente del orden).
    # asterisk.admin: la fila need_reload se deja fuera de las sumas de columnas y se registra aparte como
    # la seudocolumna "@need_reload" (su valor), porque tlania-import la limpia a propósito tras
    # retrieve_conf y compare.sh debe seguir viendo sin cambios toda otra fila de admin.
    awk -F'\t' '
        function q(s) { gsub(/`/, "``", s); return "`" s "`" }
        function v(c) { return (adm ? "IF(`variable` <> \"need_reload\", " q(c) ", NULL)" : q(c)) }
        function flush() { if (t != "") {
            if (adm) { cols = cols "\037@need_reload"; sel = sel ", IFNULL((SELECT MAX(`value`) FROM " q(db) "." q(t) " WHERE `variable` = \"need_reload\"), \"-\")" }
            print db "\t" t "\t" cols; print "SELECT COUNT(*)" sel " FROM " q(db) "." q(t) ";" > sqlf } }
        { if ($1 != db || $2 != t) { flush(); db = $1; t = $2; cols = ""; sel = ""; adm = (db == "asterisk" && t == "admin") }
          cols = cols (cols == "" ? "" : "\037") $3
          sel = sel ", CONCAT(COUNT(" v($3) "), \":\", IFNULL(SUM(CRC32(" v($3) ")), 0))" }
        END { flush() }' sqlf="$out/.digest.sql" "$out/.columns" > "$out/.tables"
    if [ -s "$out/.tables" ]; then
        dbq < "$out/.digest.sql" > "$out/.digest" || die "MariaDB digest query failed"
        paste "$out/.tables" "$out/.digest" | awk -F'\t' '{
            n = split($3, c, "\037"); print $1 "\t" $2 "\t#rows\t" $4
            for (i = 1; i <= n; i++) print $1 "\t" $2 "\t" c[i] "\t" $(4 + i) }' > "$out/mariadb.tsv"
    fi
    rm -f "$out/.columns" "$out/.tables" "$out/.digest.sql" "$out/.digest"
fi

# ---------------------------------------------------------------- SQLite -------------------
SQLITE=$(command -v sqlite3) || die "sqlite3 not found"
RO=""
"$SQLITE" -readonly :memory: 'select 1;' > /dev/null 2>&1 && RO=-readonly
sq() { "$SQLITE" $RO -batch -noheader -separator "$(printf '\t')" "$@"; }
sqid() { local s=${1//\"/\"\"}; printf '"%s"' "$s"; }
for f in "$R"/var/www/db/*.db; do
    # shellcheck disable=SC2015  # C must run when either test fails
    [ -f "$f" ] && [ ! -L "$f" ] || continue
    n=${f##*/}
    printf '%s\t#\t#integrity\t%s\n' "$n" "$(sq "$f" 'pragma integrity_check;' 2>&1 | head -1)" >> "$out/sqlite.tsv"
    sq "$f" "select name from sqlite_master where type = 'table' and name not like 'sqlite_%' order by name;" |
    while IFS= read -r t; do
        tq=$(sqid "$t")
        printf '%s\t%s\t#rows\t%s\n' "$n" "$t" "$(sq "$f" "select count(*) from $tq;")"
        sq "$f" "pragma table_info($tq);" | cut -f2 | while IFS= read -r c; do
            printf '%s\t%s\t%s\t%s\n' "$n" "$t" "$c" "$(sq "$f" "select quote($(sqid "$c")) from $tq order by 1;" | sha)"
        done
    done >> "$out/sqlite.tsv"
    case $n in
        menu.db) sq "$f" 'select id from menu order by 1;' 2> /dev/null | awk '{ print "menu.db\tmenu\t" $0 }' >> "$out/keys.tsv" ;;
        acl.db) sq "$f" 'select name from acl_resource order by 1;' 2> /dev/null | awk '{ print "acl.db\tacl_resource\t" $0 }' >> "$out/keys.tsv" ;;
    esac
done

# ---------------------------------------------------------------- filas del mapa de rutas ------------
# id, ruta en la columna de este lado, handler
awk -F'\t' -v c="$col" 'NR > 1 { print $1 "\t" $c "\t" $10 }' "$map" > "$out/.rows"

# astdb: key -> sha256 del valor hex
ad=$(awk -F'\t' '$1 == "astdb" { print $2 }' "$out/.rows")
if [ -n "$ad" ] && [ -f "$R$ad" ]; then
    count astdb '#present' yes
    sq "$R$ad" 'select key, hex(value) from astdb order by key;' | while IFS=$'\t' read -r k v; do
        printf '%s\t%s\n' "$k" "$(printf '%s' "$v" | sha)"
    done > "$out/astdb.tsv"
else
    count astdb '#present' no
fi

# list_tree ITEM DIR [FILTER]: archivos y directorios bajo DIR con modo, propietario, tamaño, sha256
list_tree() {
    local id=$1 dir=$2 filter=${3:-all} rel
    find "$dir" -mindepth 1 \( -type f -o -type d \) -printf '%y\t%m\t%u:%g\t%s\t%P\n' > "$out/.list"
    n=$(find "$dir" -mindepth 1 ! -type f ! -type d | wc -l)
    [ "$n" = 0 ] || count "$id" '#special' "$n"
    if [ "$filter" = etc-custom ]; then
        # datos de administración de /etc/asterisk (state-inventory.md sección 4), nunca un archivo generado
        awk -F'\t' '$1 == "f" && $5 !~ /\// {
            n = $5
            if (n ~ /^(cdr|cel|cdr_sqlite3|cel_sqlite3)_custom\.conf$/) next
            if (n ~ /_custom\.conf$/ || n ~ /_custom_.*\.conf$/ || n ~ /^extensions_override_(issabel|tlania)pbx\.conf$/ || n == "voicemail.conf") print
        }' "$out/.list" | while IFS= read -r line; do
            rel=${line##*$'\t'}
            grep -qE 'auto-generated by (Issabel|Tlania)PBX' "$dir/$rel" || printf '%s\n' "$line"
        done > "$out/.list2"
        mv "$out/.list2" "$out/.list"
    fi
    (cd "$dir" && awk -F'\t' '$1 == "f" { print $5 }' "$out/.list" | while IFS= read -r rel; do
        printf '%s\t%s\n' "$rel" "$(sha < "$rel")"; done) > "$out/.sums"
    awk -F'\t' -v id="$id" 'FNR == NR { s[$1] = $2; next }
        { print id "\t" $5 "\t" $1 "\t" $2 "\t" $3 "\t" ($1 == "f" ? $4 : "-") "\t" ($1 == "f" ? s[$5] : "-") }' \
        "$out/.sums" "$out/.list" >> "$out/files.tsv"
    rm -f "$out/.list" "$out/.sums"
}

# list_file ITEM FILE: un elemento de archivo único, relpath "."
list_file() {
    local id=$1 f=$2
    printf '%s\t.\tf\t%s\t%s\t%s\t%s\n' "$id" "$(stat -c %a -- "$f")" "$(stat -c %U:%G -- "$f")" "$(stat -c %s -- "$f")" "$(sha < "$f")" >> "$out/files.tsv"
}

# list_mail ITEM DIR: mensajes de Cyrus por contenido; conteos de buzones y mensajes
list_mail() {
    local id=$1 dir=$2
    count "$id" mailboxes "$(find "$dir" -type f -name cyrus.header | wc -l)"
    find "$dir" -type f -name '*.' -printf '%f\t%m\t%u:%g\t%s\t%P\n' | awk -F'\t' '$1 ~ /^[0-9]+\.$/' > "$out/.msgs"
    count "$id" messages "$(wc -l < "$out/.msgs")"
    while IFS=$'\t' read -r _ m o s rel; do
        printf '%s\t%s\t%s\t%s\n' "$(sha < "$dir/$rel")" "$m" "$o" "$s"
    done < "$out/.msgs" | sort | awk -F'\t' -v id="$id" '{ k = $1; n[k]++; print id "\tmsg/" k "#" n[k] "\tf\t" $2 "\t" $3 "\t" $4 "\t" $1 }' >> "$out/files.tsv"
    rm -f "$out/.msgs"
}

# conjunto de líneas de un archivo de texto: una métrica por línea normalizada que no es comentario (el contenido puede reescribirse)
lineset() {
    sed -e 's/#.*//' -e 's/[[:space:]]\{1,\}/ /g' -e 's/^ //' -e 's/ $//' "$2" | grep . | while IFS= read -r l; do
        printf '%s\n' "$(printf '%s' "$l" | sha)"; done | sort | uniq -c | awk -v id="$1" '{ print id "\tline:" $2 "\t" $1 }' >> "$out/counts.tsv"
}

imap_check() { # address password_file -> ok:<n>|fail|unknown
    local py
    py=$(command -v python3 || command -v python) || { echo unknown; return; }
    "$py" - "$1" "$2" << 'EOF' 2> /dev/null || echo fail
from __future__ import print_function
import imaplib, ssl, sys
user = sys.argv[1]; pw = open(sys.argv[2]).read().rstrip('\n')
def count(c):
    c.login(user, pw); t, d = c.select('INBOX', readonly=True); print('ok:%d' % int(d[0])); c.logout()
try:
    c = imaplib.IMAP4('127.0.0.1', 143)
    if hasattr(c, 'starttls'):
        ctx = ssl.create_default_context(); ctx.check_hostname = False; ctx.verify_mode = ssl.CERT_NONE
        c.starttls(ssl_context=ctx)
    count(c)
except Exception:
    try:
        count(imaplib.IMAP4_SSL('127.0.0.1', 993))
    except Exception:
        print('fail')
EOF
}

while IFS=$'\t' read -r id p h; do
    [ "$h" = copiar ] || continue
    case $p in /*) ;; *) continue ;; esac
    case $id in astdb|sqlite-*) continue ;; esac
    if [ ! -e "$R$p" ]; then count "$id" '#present' no; continue; fi
    count "$id" '#present' yes
    case $id in
        asterisk-etc-custom) list_tree "$id" "$R$p" etc-custom ;;
        mail-spool) list_mail "$id" "$R$p" ;;
        *) if [ -d "$R$p" ]; then list_tree "$id" "$R$p"; else list_file "$id" "$R$p"; fi ;;
    esac
    case $id in
        mail-sasldb)
            if command -v sasldblistusers2 > /dev/null 2>&1; then
                count "$id" users "$(sasldblistusers2 -f "$R$p" 2> /dev/null | grep -c .)"
            else
                count "$id" users unknown
            fi ;;
        asterisk-voicemail)
            (cd "$R$p" && find . -mindepth 4 -maxdepth 4 -type f -name 'msg*.txt' -printf '%P\n') |
                awk -F/ '{ n[$1 "/" $2]++ } END { for (b in n) print "asterisk-voicemail\tvm:" b "\t" n[b] }' >> "$out/counts.tsv" ;;
        postfix-relay-networks|postfix-remote-smtp) [ -f "$R$p" ] && lineset "$id" "$R$p" ;;
        fail2ban-ignoreip)
            sed -n 's/^[[:space:]]*ignoreip[[:space:]]*=[[:space:]]*//p' "$R$p" | tr ' ,' '\n' | grep . | sort -u |
                awk '{ print "fail2ban-ignoreip\tignoreip:" $0 "\t1" }' >> "$out/counts.tsv" ;;
    esac
done < "$out/.rows"

if [ -n "$imap" ]; then
    [ -r "$imap" ] || die "IMAP accounts file not readable"
    pwf=$(mktemp "$out/.pw.XXXXXX")
    while IFS=$'\t' read -r addr pw; do
        [ -n "$addr" ] || continue
        printf '%s' "$pw" > "$pwf"
        count mail-spool "imap:$addr" "$(imap_check "$addr" "$pwf")"
    done < "$imap"
    rm -f "$pwf"
fi

# ---------------------------------------------------------------- datos de rollback -----------
if [ "$system" = 1 ]; then
    mkdir -p "$out/system"
    [ -d "$R/var/www/db" ] && list_tree @var-www-db "$R/var/www/db"
    [ -d "$R/etc/asterisk" ] && list_tree @etc-asterisk "$R/etc/asterisk"
    if command -v systemctl > /dev/null 2>&1; then
        systemctl list-unit-files --state=enabled --no-legend 2> /dev/null | awk '{ print $1 }' | sort > "$out/system/units-enabled.txt"
        # las sesiones de inicio de sesión del propio arnés van y vienen: no son parte del estado del sistema
        systemctl list-units --state=active --no-legend --plain 2> /dev/null | awk '{ print $1 }' |
            grep -vE '\.scope$|^user@|^user-|^user-runtime-dir@|^run-user-' | sort > "$out/system/units-active.txt"
    fi
    command -v nft > /dev/null 2>&1 && nft list ruleset > "$out/system/nft.txt" 2>&1
    {
        hostname 2> /dev/null
        if command -v ip > /dev/null 2>&1; then
            ip -o addr show 2> /dev/null | awk '{ print $2, $3, $4 }'
            ip route show 2> /dev/null | sed 's/ expires [0-9]*sec//'
        fi
        for f in /etc/resolv.conf /etc/network/interfaces /etc/hosts /etc/hostname; do
            [ -f "$R$f" ] && { echo "## $f"; cat "$R$f"; }
        done
        for d in /etc/network/interfaces.d /etc/NetworkManager/system-connections /etc/sysconfig/network-scripts /etc/systemd/network; do
            [ -d "$R$d" ] && (cd "$R$d" && find . -type f -exec sha256sum {} + | sort -k2)
        done
    } > "$out/system/network.txt" 2>&1
    for f in units-enabled units-active nft network; do
        [ -f "$out/system/$f.txt" ] && count @system "$f" "$(sha < "$out/system/$f.txt")"
    done
fi

rm -f "$out/.rows"
for f in mariadb sqlite keys astdb files counts; do sort -o "$out/$f.tsv" "$out/$f.tsv"; done
echo "snapshot: $out ($side, $family)"
