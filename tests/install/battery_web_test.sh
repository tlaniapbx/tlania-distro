#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# shellcheck disable=SC2015  # ok/bad always return 0
# iso/lib/battery-web.sh vuelve a iniciar sesión cuando la guardia de admin responde a una sesión vencida con un
# "302 Location: /index.php" vacío, y no lo hace con el 302 a config.php de un guardado.
d=$(cd "$(dirname "$0")/../.." && pwd); P=0 F=0
ok() { echo "ok   - $*"; P=$((P + 1)); }; bad() { echo "FAIL - $*"; F=$((F + 1)); }
run() { # FIRST_ANSWER: lo que devuelve la primera solicitud de admin; imprime "code logins"
    local t; t=$(mktemp -d); mkdir "$t/bin"
    cat > "$t/bin/curl" <<'F'
#!/bin/bash
out=; prev=; for a; do [ "$prev" = -o ] && out=$a; prev=$a; done
case "$*" in *submit_login*) echo login >> "$FAKE_ST/log"; exit 0 ;; esac
case "$*" in *'%{http_code} %{redirect_url}'*)
    n=$(cat "$FAKE_ST/n" 2>/dev/null || echo 0); echo $((n + 1)) > "$FAKE_ST/n"
    if [ "$n" = 0 ]; then : > "$out"; printf '%s' "$FIRST"; else echo ok > "$out"; printf '200 '; fi ;; esac
F
    chmod +x "$t/bin/curl"; printf 'TLANIA_ADMIN_PASSWORD=x\n' > "$t/credentials.txt"
    cp "$d/iso/lib/battery-web.sh" "$t/web.sh"; echo stale > "$t/.webjar"
    local c; c=$(PATH="$t/bin:$PATH" FAKE_ST=$t FIRST="$1" bash "$t/web.sh" "$t/o" /admin/config.php)
    echo "$c $(grep -c login "$t/log" 2>/dev/null || echo 0)"; rm -rf "$t"
}
r=$(run '302 https://127.0.0.1/index.php'); [ "$r" = "200 1" ] && ok "expired session (302 to /index.php): logged in again, 200" || bad "expired session: got '$r'"
r=$(run '302 https://127.0.0.1/admin/config.php?display=recordings'); [ "$r" = "302 0" ] && ok "a save's 302 to config.php: no new login, 302 kept" || bad "save redirect: got '$r'"
r=$(run '200 '); [ "$r" = "200 0" ] && ok "valid session: no login" || bad "valid session: got '$r'"
echo "RESUMEN: PASS=$P FAIL=$F"; [ "$F" = 0 ]
