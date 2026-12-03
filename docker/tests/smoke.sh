#!/usr/bin/env bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# Prueba de humo de la pila tlania-dev. Ejecútela desde docker/: ./tests/smoke.sh
set -uo pipefail

DOCKER=${DOCKER:-docker}
COMPOSE="$DOCKER compose"
PBX_IP=${PBX_IP:-172.30.0.10}   # PBX_IP de compose.yaml (las llamadas sipp van a la pbx dentro de pbxnet)
EXPECTED_AST=${ASTERISK_VERSION:-24.0.0}
fail=0
LOGDIR=$(mktemp -d)   # salida de SIPp, se conserva solo cuando falla una prueba de llamadas

pass() { printf 'PASS  %s\n' "$1"; }
bad()  { printf 'FAIL  %s\n' "$1"; fail=1; }
inpbx() { $COMPOSE exec -T pbx "$@"; }

# Espere a que systemd termine de arrancar. El primer arranque ejecuta install_amp y los instaladores
# de módulos; en un host cargado tarda 20 minutos o más. SMOKE_BOOT_TIMEOUT (segundos)
# sobrescribe el valor por omisión de 1800.
for _ in $(seq $(( ${SMOKE_BOOT_TIMEOUT:-1800} / 2 ))); do
  state=$(inpbx systemctl is-system-running 2>/dev/null | tr -d '\r')
  [[ $state == running || $state == degraded ]] && break
  sleep 2
done
[[ ${state:-} == running ]] && pass "systemd running" || bad "systemd state: ${state:-unknown} ($(inpbx systemctl --failed --no-legend | tr '\n' ' '))"

for unit in apache2 php8.4-fpm mariadb asterisk; do
  inpbx systemctl is-active --quiet "$unit" && pass "service $unit active" || bad "service $unit not active"
done

for _ in $(seq 30); do inpbx asterisk -rx 'core waitfullybooted' >/dev/null 2>&1 && break; sleep 2; done
ver=$(inpbx asterisk -rx 'core show version' | tr -d '\r')
[[ $ver == *"Asterisk $EXPECTED_AST"* ]] && pass "asterisk version $EXPECTED_AST" || bad "asterisk version: $ver"

if mods=$(inpbx asterisk -rx 'module show like chan_sip' 2>/dev/null) && [[ $mods == *"modules loaded"* ]]; then
  [[ $mods == *chan_sip.so* ]] && bad "chan_sip present" || pass "chan_sip absent (removed in 21)"
else
  bad "cannot query asterisk modules"
fi
# La imagen de asterisk enlaza PJSIP UDP al 5060; tlaniaPBX genera su propio
# transport-udp (5060 sin chan_sip, 5066 cuando chan_sip ocupa el 5060).
sip_port=$(inpbx asterisk -rx 'pjsip show transport transport-udp' | tr -d '\r' | sed -n 's/^ *bind *: .*:\([0-9]*\)$/\1/p')
[[ -n $sip_port ]] && pass "pjsip udp transport (port $sip_port)" || { bad "pjsip transport missing"; sip_port=5060; }
inpbx asterisk -rx 'dialplan show 602@test' | grep -q 'Gosub' && pass "dialplan loaded (Gosub)" || bad "dialplan not loaded"

php=$(inpbx curl -fsSkL http://127.0.0.1/healthz.php)  # el framework redirige http -> https
[[ $php == "ok php="* ]] && pass "apache2 + php-fpm: $php" || bad "apache2/php-fpm: $php"

inpbx mariadb-admin ping >/dev/null 2>&1 && pass "mariadb ping" || bad "mariadb ping"

# la imagen lleva los paquetes del HEAD versionado de los repositorios hermanos y los drop-ins de docker
# (una tlania/pbx:deb13 obsoleta falla aquí: reconstruya con "make debs deb").
IN_IMAGE="$COMPOSE exec -T pbx" bash "$(dirname "$0")/image_current_check.sh" || fail=1

# Verificaciones de la capa del framework (solo cuando la imagen en ejecución tiene tlania-framework).
if inpbx test -x /usr/bin/tlania-dbprocess 2>/dev/null; then
  inpbx systemctl is-active --quiet tlania-docker-init && pass "tlania-docker-init done" || bad "tlania-docker-init failed"
  for db in acl menu settings; do
    inpbx test -s /var/www/db/$db.db && pass "sqlite $db.db" || bad "sqlite $db.db missing"
  done
  inpbx sh -c 'curl -sk https://127.0.0.1/ | grep -q "name=\"input_user\""' && pass "login page (https)" || bad "login page"
  if inpbx sh -c '. /etc/tlania-docker.env; j=$(mktemp); curl -sk -c $j -b $j -o /dev/null https://127.0.0.1/;
        curl -sk -c $j -b $j -o /dev/null --data-urlencode input_user=admin --data-urlencode "input_pass=$TLANIA_ADMIN_PW" \
             --data-urlencode submit_login= https://127.0.0.1/index.php;
        curl -sk -b $j https://127.0.0.1/index.php | grep -q "logout=yes"; r=$?; rm -f $j; exit $r'; then
    pass "admin login"
  else
    bad "admin login"
  fi
fi

# Verificaciones de la capa de tlaniaPBX (solo cuando la imagen en ejecución tiene tlaniaPBX).
if inpbx test -x /usr/src/tlaniaPBX/framework/install_amp 2>/dev/null; then
  inpbx test -f /var/lib/tlania-docker/tlaniapbx-installed && pass "tlaniaPBX install_amp completed" \
    || bad "tlaniaPBX install_amp not completed (journalctl -u tlania-docker-init)"
  # root de MariaDB tiene la contraseña de desarrollo una vez que tlania-docker-init termina.
  sql() { inpbx sh -c '. /etc/tlania-docker.env; mariadb -uroot -p"$TLANIA_MYSQL_PW" -N -B -e "$1"' sh "$1" 2>/dev/null | tr -d '\r'; }
  dbs=$(sql 'SHOW DATABASES')
  for db in asterisk asteriskcdrdb; do
    grep -qx "$db" <<<"$dbs" && pass "mariadb database $db" || bad "mariadb database $db missing"
  done
  [[ $(sql "SELECT username FROM asterisk.ampusers WHERE username='admin'") == admin ]] \
    && pass "ampusers has admin" || bad "ampusers has no admin"
  if out=$(inpbx runuser -u asterisk -- /var/lib/asterisk/bin/retrieve_conf 2>&1); then
    pass "retrieve_conf exit 0"
  else
    bad "retrieve_conf failed: $(tail -3 <<<"$out" | tr '\r\n' '  ')"
  fi
  gen=/etc/asterisk/extensions_additional.conf
  if inpbx test -s $gen; then
    n=$(inpbx grep -c 'Macro(' $gen | tr -d '\r')
    [[ $n == 0 ]] && pass "no Macro( in extensions_additional.conf" || bad "$n lines with Macro( in extensions_additional.conf"
  else
    bad "extensions_additional.conf not generated"
  fi
  if inpbx test -f /var/www/html/admin/tlania_tlaniapbx_auth.php 2>/dev/null; then
    # módulo tlania-pbx instalado: inicio de sesión único de Tlania. Sin una sesión de Tlania, /admin
    # redirige al inicio de sesión de Tlania; tras el inicio de sesión de administrador de Tlania se abre sin un segundo inicio de sesión.
    code=$(inpbx curl -sk -o /dev/null -w '%{http_code}' https://127.0.0.1/admin/config.php | tr -d '\r')
    [[ $code == 302 ]] && pass "tlaniaPBX /admin/config.php without a session redirects to the Tlania login" \
      || bad "tlaniaPBX /admin/config.php without a session: HTTP $code (want 302)"
    if inpbx sh -s <<'ADMIN'
. /etc/tlania-docker.env
j=$(mktemp); trap 'rm -f $j $j.html' EXIT
curl -sk -c $j -b $j -o /dev/null https://127.0.0.1/
curl -sk -c $j -b $j -o /dev/null --data-urlencode input_user=admin --data-urlencode "input_pass=$TLANIA_ADMIN_PW" \
     --data-urlencode submit_login= https://127.0.0.1/index.php
code=$(curl -sk -c $j -b $j -o $j.html -w '%{http_code}' 'https://127.0.0.1/admin/config.php?display=extensions')
[ "$code" = 200 ] && ! grep -qiE 'name="password"|type="password"' $j.html
ADMIN
    then
      pass "tlaniaPBX admin page with the Tlania session (display=extensions, no second login)"
    else
      bad "tlaniaPBX admin page with the Tlania session (display=extensions)"
    fi
  else
    # inicio de sesión propio de tlaniaPBX (AUTHTYPE=database, usuario admin en ampusers): sin
    # el módulo tlania-pbx no hay inicio de sesión único de Tlania para /admin.
    code=$(inpbx curl -sk -o /dev/null -w '%{http_code}' https://127.0.0.1/admin/config.php | tr -d '\r')
    [[ $code == 200 ]] && pass "tlaniaPBX login page /admin/config.php" || bad "tlaniaPBX login page /admin/config.php: HTTP $code"
    if inpbx sh -s <<'ADMIN'
  . /etc/tlania-docker.env
  j=$(mktemp); trap 'rm -f $j $j.html' EXIT
  curl -sk -c $j -b $j -o /dev/null --data-urlencode username=admin \
       --data-urlencode "password=$TLANIA_ADMIN_PW" https://127.0.0.1/admin/config.php
  code=$(curl -sk -b $j -o $j.html -w '%{http_code}' 'https://127.0.0.1/admin/config.php?display=extensions')
  [ "$code" = 200 ] && grep -q 'Logout: admin' $j.html
ADMIN
    then
      pass "tlaniaPBX admin page after login (display=extensions)"
    else
      bad "tlaniaPBX admin page after login (display=extensions)"
    fi
  fi
fi

# 20 llamadas a 600 (answer/wait/hangup) y 5 llamadas de eco con RTP a 601.
# Call-ID únicos por ejecución: el "%u-%p@%s" por omisión de SIPp usa el PID (siempre 1 en un
# contenedor) y docker reutiliza la IP, así que ejecuciones consecutivas repiten Call-ID que
# Asterisk aún recuerda y los responde con un BYE inesperado.
cid() { printf -- '-cid_str %%u-%%p-%s@%%s' "$(date +%s%N)"; }
if $COMPOSE --profile test run --rm sipp "$PBX_IP":$sip_port $(cid) -sn uac -s 600 -m 20 -r 5 -l 10 -d 1000 \
     -nostdin -timeout 60s -trace_err -error_file /dev/stderr >"$LOGDIR/600.log" 2>&1; then
  pass "sipp 20 calls to 600"
else
  bad "sipp calls to 600 (log: $LOGDIR/600.log)"
  grep -iE 'aborting|unexpected|while expecting|timeout' "$LOGDIR/600.log" | sort | uniq -c | head -5
fi
if $COMPOSE --profile test run --rm sipp "$PBX_IP":$sip_port $(cid) -sn uac_pcap -s 601 -m 5 -r 1 -l 5 \
     -nostdin -timeout 60s -trace_err -error_file /dev/stderr >"$LOGDIR/601.log" 2>&1; then
  pass "sipp 5 echo calls with RTP to 601"
else
  bad "sipp echo calls to 601 (log: $LOGDIR/601.log)"
  grep -iE 'aborting|unexpected|while expecting|timeout' "$LOGDIR/601.log" | sort | uniq -c | head -5
fi

[[ $fail -eq 0 ]] && rm -rf "$LOGDIR"

exit $fail
