#!/usr/bin/env bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# Smoke test for the tlania-dev stack. Run from docker/: ./tests/smoke.sh
set -uo pipefail

DOCKER=${DOCKER:-docker}
COMPOSE="$DOCKER compose"
PBX_IP=${PBX_IP:-172.30.0.10}   # compose.yaml PBX_IP (sipp calls go to the pbx inside pbxnet)
EXPECTED_AST=${ASTERISK_VERSION:-24.0.0}
fail=0
LOGDIR=$(mktemp -d)   # SIPp output, kept only when a call test fails

pass() { printf 'PASS  %s\n' "$1"; }
bad()  { printf 'FAIL  %s\n' "$1"; fail=1; }
inpbx() { $COMPOSE exec -T pbx "$@"; }

# Wait for systemd to finish booting. The first boot runs install_amp and the module
# installers; on a loaded host it takes 20 minutes or more. SMOKE_BOOT_TIMEOUT (seconds)
# overrides the default of 1800.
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
# The asterisk image binds PJSIP UDP to 5060; tlaniaPBX generates its own
# transport-udp (5060 without chan_sip, 5066 when chan_sip holds 5060).
sip_port=$(inpbx asterisk -rx 'pjsip show transport transport-udp' | tr -d '\r' | sed -n 's/^ *bind *: .*:\([0-9]*\)$/\1/p')
[[ -n $sip_port ]] && pass "pjsip udp transport (port $sip_port)" || { bad "pjsip transport missing"; sip_port=5060; }
inpbx asterisk -rx 'dialplan show 602@test' | grep -q 'Gosub' && pass "dialplan loaded (Gosub)" || bad "dialplan not loaded"

php=$(inpbx curl -fsSkL http://127.0.0.1/healthz.php)  # framework redirects http -> https
[[ $php == "ok php="* ]] && pass "apache2 + php-fpm: $php" || bad "apache2/php-fpm: $php"

inpbx mariadb-admin ping >/dev/null 2>&1 && pass "mariadb ping" || bad "mariadb ping"

# FX-93: the image carries the sibling repositories' committed HEAD packages and the docker
# drop-ins (a stale tlania/pbx:deb13 fails here: rebuild with "make debs deb").
IN_IMAGE="$COMPOSE exec -T pbx" bash "$(dirname "$0")/image_current_check.sh" || fail=1

# Framework layer checks (only when the running image has tlania-framework).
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

# tlaniaPBX layer checks (only when the running image has tlaniaPBX).
if inpbx test -x /usr/src/tlaniaPBX/framework/install_amp 2>/dev/null; then
  inpbx test -f /var/lib/tlania-docker/tlaniapbx-installed && pass "tlaniaPBX install_amp completed" \
    || bad "tlaniaPBX install_amp not completed (journalctl -u tlania-docker-init)"
  # MariaDB root has the dev password once tlania-docker-init is done.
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
    # tlania-pbx module installed: Tlania single sign-on. Without a Tlania session /admin
    # redirects to the Tlania login; after the Tlania admin login it opens with no second login.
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
    # tlaniaPBX's own login (AUTHTYPE=database, user admin in ampusers): without
    # the tlania-pbx module there is no Tlania single sign-on for /admin.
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

# 20 calls to 600 (answer/wait/hangup) and 5 echo calls with RTP to 601.
# Unique Call-IDs per run: SIPp's default "%u-%p@%s" uses the PID (always 1 in a
# container) and docker reuses the IP, so back-to-back runs repeat Call-IDs that
# Asterisk still remembers and it answers them with an unexpected BYE.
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
