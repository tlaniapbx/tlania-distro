#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# Recorre cada módulo de la GUI web de Tlania (todas las entradas de /var/www/db/menu.db)
# con sesión de admin, dentro del contenedor pbx en ejecución, y falla por:
#   - estado HTTP distinto de 200, o el formulario de inicio de sesión en lugar del módulo,
#   - texto de error PHP/SQL en el cuerpo de la página,
#   - líneas nuevas en los registros de error del pool PHP-FPM, Apache o tlaniapbx mientras carga.
# Las entradas con marco (Type=framed, Link definido) también cargan su URL de destino.
#
# Uso: DOCKER="sudo docker" docker/tests/gui_modules_test.sh [contenedor]
# La contraseña de admin se lee dentro del contenedor (/etc/tlania-docker.env).
set -uo pipefail
D=${DOCKER:-docker}
C=${1:-tlania-dev-pbx-1}
OUT=${GUI_OUT:-$(mktemp -d)}

# espera los servicios de primer arranque tlania*init* (tlania-docker-init)
for i in $(seq 1 180); do
    pending=$($D exec "$C" sh -c 'for u in $(systemctl list-unit-files "tlania*init*.service" --no-legend | awk "{print \$1}"); do s=$(systemctl is-active $u); [ "$s" = active ] || [ "$s" = failed ] || echo $u; done' 2>/dev/null)
    [ -z "$pending" ] && break
    sleep 5
done
[ -n "${pending:-}" ] && { echo "FATAL: first-boot services still running: $pending"; exit 2; }
failed=$($D exec "$C" sh -c 'systemctl list-units --failed --no-legend "tlania*" | awk "{print \$1}"' 2>/dev/null)
[ -n "$failed" ] && echo "WARN: failed first-boot services: $failed"

$D exec -i "$C" bash -s "$OUT" <<'INNER' > "$OUT/report.txt" 2>&1
set -uo pipefail
. /etc/tlania-docker.env
base=https://127.0.0.1
w=$(mktemp -d); jar=$w/jar
logs=(/var/log/tlania-php/error.log /var/log/apache2/error.log /var/log/asterisk/tlaniapbx.log)
logpat='PHP (Fatal|Parse|Warning|Notice|Deprecated)|\[(PHP-[A-Z]+|ERROR|FATAL|CRITICAL)\]|Uncaught|SQLSTATE'
count_logs() { for f in "${logs[@]}"; do [ -f "$f" ] && wc -l < "$f" || echo 0; done | paste -sd' '; }
new_log_lines() { # $1 = counts before
    local i=0 f n; read -ra before <<< "$1"
    for f in "${logs[@]}"; do
        n=${before[$i]:-0}; i=$((i+1))
        [ -f "$f" ] || continue
        tail -n "+$((n+1))" "$f" | grep -E "$logpat" | sed "s|^|$(basename "$f"): |"
    done
}
curl -sk -c $jar -b $jar -o /dev/null $base/
curl -sk -c $jar -b $jar -o /dev/null --data-urlencode input_user=admin \
     --data-urlencode "input_pass=$TLANIA_ADMIN_PW" --data-urlencode submit_login= $base/index.php
# no "curl | grep -q" under pipefail: grep exiting early makes curl fail (SIGPIPE)
curl -sk -b $jar -o $w/home.html $base/index.php
if ! grep -q logout=yes $w/home.html; then echo "FATAL: admin login failed"; exit 2; fi

pass=0; fail=0
while IFS='|' read -r id parent link name type; do
    [ -z "$id" ] && continue
    before=$(count_logs)
    code=$(curl -sk -b $jar -c $jar -o $w/page.html -w '%{http_code}' "$base/index.php?menu=$id")
    problems=()
    [ "$code" = 200 ] || problems+=("HTTP $code")
    grep -q 'name="input_user"' $w/page.html && problems+=("login form shown")
    body_err=$(grep -oE "(Fatal error|Parse error|Warning|Notice|Deprecated)</b>:[^<]{0,160}|Uncaught [A-Za-z]+[^<]{0,120}|SQLSTATE\[[^<]{0,120}" $w/page.html | head -3)
    [ -n "$body_err" ] && problems+=("page: $(echo "$body_err" | tr '\n' ' ')")
    if [ "$type" = framed ] && [ -n "$link" ]; then
        url=$link; case $url in http*) ;; /*) url=$base$url ;; *) url=$base/$url ;; esac
        fcode=$(curl -sk -b $jar -o $w/frame.html -w '%{http_code}' "$url")
        case $fcode in 200|302) ;; *) problems+=("framed $link: HTTP $fcode") ;; esac
        ferr=$(grep -oE "(Fatal error|Parse error|Warning|Notice|Deprecated)</b>:[^<]{0,160}|Uncaught [A-Za-z]+[^<]{0,120}" $w/frame.html | head -2)
        [ -n "$ferr" ] && problems+=("framed: $(echo "$ferr" | tr '\n' ' ')")
    fi
    lognew=$(new_log_lines "$before" | head -4)
    [ -n "$lognew" ] && problems+=("log: $(echo "$lognew" | cut -c1-220 | tr '\n' ' ')")
    if [ ${#problems[@]} -eq 0 ]; then
        echo "PASS: $id ($name)"; pass=$((pass+1))
    else
        echo "FAIL: $id ($name) [$type] — ${problems[*]}"; fail=$((fail+1))
        cp $w/page.html "$1/$id.html" 2>/dev/null || true
    fi
done < <(sqlite3 -separator '|' /var/www/db/menu.db "SELECT id, IdParent, Link, Name, Type FROM menu ORDER BY IdParent, id")
echo "RESUMEN: PASS=$pass FAIL=$fail"
rm -rf "$w"
[ "$fail" -eq 0 ]
INNER
rc=$?
grep -E '^(FAIL|FATAL|RESUMEN)' "$OUT/report.txt"
echo "report: $OUT/report.txt"
exit $rc
