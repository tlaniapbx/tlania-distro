#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# t06_to_export.sh: auxiliar de prueba de la ruta 2 (origen (a)): convierte los puntos de restauración del
# sistema de referencia retirado (mysqldump-all.sql.gz, sqlite-db.tgz, etc-asterisk.tgz) en una
# exportación de formato 1 ejecutando el tlania-export real sobre una raíz falsa y un MariaDB privado.
# Suposición escrita en el archivo de la fase: aceptable como sustituto de ejecutar tlania-export
# en el sistema de referencia, que nunca se toca.
#
#   t06_to_export.sh --t06 DIR --output EXPORT [--dry-run] [--keep-scratch]
#
# Se ejecuta como usuario normal (tlania-export respeta TLANIA_EXPORT_ROOT y TLANIA_EXPORT_DB_SOCKET
# solo cuando no es root). El espacio temporal (una copia de los datos y el MariaDB privado) vive en un
# directorio mktemp -d bajo ${TMPDIR:-/var/tmp} y se elimina al final salvo con --keep-scratch.
# Los paquetes del manifiesto provienen de tests/migration/fixtures/reference-packages.txt (sustituto de rpm); el
# astdb, los spools y el correo no están en estos tres archivos: el manifiesto tiene "astdb": null y esos
# elementos están ausentes (la ruta 1, el archivo de backupengine, los cubre).
# Necesita mariadbd, mariadb-install-db, mariadb, mariadb-dump, sqlite3, tar, gzip, sha256sum.
# Los datos del punto de restauración contienen secretos: EXPORT se crea 0700 y debe permanecer fuera de todo repositorio.
set -u
LC_ALL=C; export LC_ALL
umask 077
here=$(cd "$(dirname "$0")/../.." && pwd)
EXPORT_BIN=${TLANIA_EXPORT_BIN:-$(dirname "$here")/tlania-framework/additionals/usr/bin/tlania-export}
PKGS=$here/tests/migration/fixtures/reference-packages.txt
usage() { sed -n '2,19p' "$0" | sed 's/^# \{0,1\}//' >&2; exit 2; }
die() { echo "t06_to_export: $*" >&2; exit 1; }
t06="" out="" dry=0 keep=0
while [ $# -gt 0 ]; do
    case $1 in
        --t06) t06=${2:-}; shift 2 || usage ;;
        --output) out=${2:-}; shift 2 || usage ;;
        --dry-run) dry=1; shift ;;
        --keep-scratch) keep=1; shift ;;
        *) usage ;;
    esac
done
# shellcheck disable=SC2015  # C must run when either test fails
[ -n "$t06" ] && [ -n "$out" ] || usage
[ "$(id -u)" != 0 ] || die "run as a plain user (tlania-export ignores its test hooks as root)"
case $(readlink -m -- "$out")/ in "$here"/*) die "the output would contain secrets inside the repository" ;; esac
for f in mysqldump-all.sql.gz sqlite-db.tgz etc-asterisk.tgz SHA256SUMS; do
    [ -r "$t06/$f" ] || die "missing $t06/$f"
done
[ -x "$EXPORT_BIN" ] || die "tlania-export not found: $EXPORT_BIN (set TLANIA_EXPORT_BIN)"
MDB=$(PATH=$PATH:/usr/sbin:/usr/libexec command -v mariadbd) || die "mariadbd not found"
MDI=$(PATH=$PATH:/usr/sbin command -v mariadb-install-db) || die "mariadb-install-db not found"
CLI=$(command -v mariadb) || die "mariadb client not found"
command -v mariadb-dump > /dev/null || die "mariadb-dump not found"
command -v sqlite3 > /dev/null || die "sqlite3 not found"

if [ "$dry" = 1 ]; then
    cat << EOF
DRY verify: (cd $t06 && sha256sum -c --ignore-missing SHA256SUMS)
DRY scratch: mktemp -d under ${TMPDIR:-/var/tmp}; fake root with /etc/os-release (almalinux 10.1) and /etc/issabel.conf (random password)
DRY extract: sqlite-db.tgz -> root/var/www/db/*.db; etc-asterisk.tgz -> root/etc/asterisk
DRY mariadb: $MDI + $MDB on a private socket (no network); load mysqldump-all.sql.gz without the mysql, sys, information_schema, performance_schema schemas
DRY stubs: rpm (from $PKGS), systemctl, nft, ip, hostname, asterisk, php (no host data in the reports)
DRY export: TLANIA_EXPORT_ROOT=<root> TLANIA_EXPORT_DB_SOCKET=<socket> $EXPORT_BIN --output $out
DRY cleanup: stop MariaDB, delete the scratch directory$([ "$keep" = 1 ] && echo ' (kept: --keep-scratch)')
EOF
    exit 0
fi

(cd "$t06" && sha256sum -c --quiet --ignore-missing SHA256SUMS) || die "SHA256SUMS of $t06 does not match"
S=$(mktemp -d "${TMPDIR:-/var/tmp}/t06-export.XXXXXX") || die "cannot create scratch"
PID=""
cleanup() {
    [ -z "$PID" ] || { kill "$PID" 2> /dev/null; wait "$PID" 2> /dev/null; }
    if [ "$keep" = 1 ]; then echo "scratch kept: $S"; else rm -rf "$S"; fi
}
trap cleanup EXIT
R=$S/root
mkdir -p "$R/etc" "$R/var/www/db" "$S/x/sq" "$S/x/ast" "$S/bin"
printf 'NAME="AlmaLinux"\nID="almalinux"\nID_LIKE="rhel centos fedora"\nVERSION_ID="10.1"\n' > "$R/etc/os-release"
PW=$(od -An -N12 -tx1 /dev/urandom | tr -d ' \n')
printf 'mysqlrootpwd=%s\n' "$PW" > "$R/etc/issabel.conf"

tar -xzf "$t06/sqlite-db.tgz" -C "$S/x/sq" || die "cannot extract sqlite-db.tgz"
find "$S/x/sq" -type f -name '*.db' -exec cp -p {} "$R/var/www/db/" \;
tar -xzf "$t06/etc-asterisk.tgz" -C "$S/x/ast" || die "cannot extract etc-asterisk.tgz"
conf=$(find "$S/x/ast" -type f -name asterisk.conf | head -1)
[ -n "$conf" ] || die "etc-asterisk.tgz holds no asterisk.conf"
cp -a "$(dirname "$conf")" "$R/etc/asterisk"
rm -rf "$S/x"

sock=$S/mdb.sock
"$MDI" --no-defaults --auth-root-authentication-method=normal --datadir="$S/data" > "$S/install.log" 2>&1 || die "mariadb-install-db failed ($S/install.log)"
"$MDB" --no-defaults --datadir="$S/data" --socket="$sock" --skip-networking --pid-file="$S/pid" --log-error="$S/err.log" & PID=$!
for _ in $(seq 150); do [ -S "$sock" ] && break; sleep 0.2; done
[ -S "$sock" ] || die "private MariaDB did not start ($S/err.log)"
"$CLI" --no-defaults -S "$sock" -uroot -e "DROP DATABASE IF EXISTS test; ALTER USER root@localhost IDENTIFIED BY '$PW';" || die "cannot set the root password"
cnf() { printf '[client]\nuser=root\npassword="%s"\nsocket=%s\n' "$PW" "$sock"; }
# el volcado completo también contiene los esquemas del sistema (cuentas del sistema de referencia): se omiten
gzip -dc "$t06/mysqldump-all.sql.gz" | awk '
    /^-- Current Database: `/ { db = $0; sub(/^-- Current Database: `/, "", db); sub(/`.*/, "", db)
        skip = (db == "mysql" || db == "sys" || db == "information_schema" || db == "performance_schema") }
    !skip' | "$CLI" --defaults-extra-file=/dev/fd/3 3< <(cnf) || die "loading mysqldump-all.sql.gz failed"

# sustitutos: datos de paquetes de la línea base versionada, nada de esta máquina en los reportes
awk -F'|' '{ n = $1; sub(/\.[^.]*$/, "", n); r = n; sub(/.*-/, "", r); n = substr(n, 1, length(n) - length(r) - 1)
    v = n; sub(/.*-/, "", v); n = substr(n, 1, length(n) - length(v) - 1); sub(/^[0-9]+:/, "", v)
    print n "\t" v "-" r }' "$PKGS" > "$S/pkgs.tsv"
cat > "$S/bin/rpm" << EOF
#!/bin/bash
case "\$1" in
    -qa) if [ "\${2:-}" = --qf ]; then cat '$S/pkgs.tsv'; else cut -d'|' -f1 '$PKGS'; fi ;;
    -q) p=\${!#}; v=\$(awk -F'\t' -v p="\$p" '\$1 == p { print \$2; exit }' '$S/pkgs.tsv'); [ -n "\$v" ] || exit 1; printf '%s' "\$v" ;;
    *) exit 1 ;;
esac
EOF
for t in systemctl nft ip hostname asterisk php; do printf '#!/bin/sh\nexit 1\n' > "$S/bin/$t"; done
chmod 0755 "$S/bin"/*

PATH=$S/bin:$PATH TLANIA_EXPORT_ROOT=$R TLANIA_EXPORT_DB_SOCKET=$sock "$EXPORT_BIN" --output "$out"
rc=$?
[ "$rc" = 0 ] || die "tlania-export failed (rc=$rc)"
echo "t06_to_export: format-1 export of the reference system in $out (holds secrets; delete it after the rehearsal)"
