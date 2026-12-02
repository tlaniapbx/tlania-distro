#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# shellcheck disable=SC2015  # ok/no always return 0, so "test && ok || no" is an if-then-else
# resilience-checks.sh: tras un reinicio o un corte de energía, se ejecuta como root en el invitado (bash -s
# por SSH desde lab/resilience.sh). Imprime líneas PASS/FAIL y "RESUMEN: PASS=n FAIL=m".
#   - systemctl is-system-running --wait llega a "running" (no "degraded") en 600 s
#   - asterisk, mariadb, apache2, cada unidad php*-fpm, fail2ban y el firewall están activos
#     (tlania-firewall, que carga la tabla inet tlania; nftables.service donde no existe;
#     fail2ban solo cuando existe su unidad), 0 unidades fallidas
#   - Asterisk responde "core show version" en su consola
#   - mariadb-check --all-databases: cada tabla OK (contraseña root de MariaDB desde /etc/tlania.conf)
#   - PRAGMA integrity_check es "ok" para cada /var/www/db/*.db (sqlite3, si no python3)
# Sale con 0 solo cuando FAIL=0.
set -u
pass=0 failed=0
ok() { pass=$((pass + 1)); echo "PASS: $*"; }
no() { failed=$((failed + 1)); echo "FAIL: $*"; }
state=$(timeout 600 systemctl is-system-running --wait 2>/dev/null)
[ "$state" = running ] && ok "system state running" || no "system state '$state' (failed: $(systemctl list-units --state=failed --no-legend --plain | awk '{print $1}' | tr '\n' ' '))"
fw=nftables; systemctl cat tlania-firewall.service >/dev/null 2>&1 && fw=tlania-firewall
units="asterisk mariadb apache2 $fw $(systemctl list-units --all --no-legend --plain 'php*-fpm.service' | awk '{print $1}' | tr '\n' ' ')"
systemctl cat fail2ban.service >/dev/null 2>&1 && units="$units fail2ban"
for u in $units; do
    systemctl is-active --quiet "$u" && ok "$u active" || no "$u $(systemctl is-active "$u")"
done
nf=$(systemctl list-units --state=failed --no-legend --plain | wc -l)
[ "$nf" = 0 ] && ok "0 failed units" || no "$nf failed units"
asterisk -rx 'core show version' 2>/dev/null | grep -q '^Asterisk' && ok "asterisk console answers" || no "asterisk console does not answer"
pw=$(sed -n 's/^mysqlrootpwd=//p' /etc/tlania.conf 2>/dev/null)
chk=$(MYSQL_PWD=$pw mariadb-check -u root --all-databases 2>&1); crc=$?
# cada línea de tabla termina en OK; las líneas "note" (un motor sin CHECK) no son errores
badt=$(printf '%s\n' "$chk" | grep -vE '[[:space:]]OK$|^note[[:space:]]*:|^$' | grep -vE '^[A-Za-z0-9_$]+\.[A-Za-z0-9_$#@-]+$')
ntab=$(printf '%s\n' "$chk" | grep -cE '[[:space:]]OK$')
[ "$crc" = 0 ] && [ -z "$badt" ] && [ "$ntab" -gt 0 ] && ok "mariadb-check --all-databases: $ntab tables OK" ||
    no "mariadb-check rc=$crc: $(printf '%s' "$badt" | head -5 | tr '\n' ' ')"
for db in /var/www/db/*.db; do
    [ -e "$db" ] || { no "no /var/www/db/*.db"; break; }
    if command -v sqlite3 >/dev/null; then r=$(sqlite3 "$db" 'PRAGMA integrity_check' 2>&1)
    else r=$(python3 -c 'import sqlite3, sys; print(sqlite3.connect(sys.argv[1]).execute("PRAGMA integrity_check").fetchone()[0])' "$db" 2>&1); fi
    [ "$r" = ok ] && ok "integrity_check $db" || no "integrity_check $db: $(echo "$r" | head -2 | tr '\n' ' ')"
done
echo "RESUMEN: PASS=$pass FAIL=$failed"
[ "$failed" = 0 ]
