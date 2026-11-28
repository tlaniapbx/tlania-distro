#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later

python3 - <<'PYEOF'
s = open("/etc/asterisk/pjsip_custom.conf").read()
if "[700]" not in s:
    s += """
[700]
type=endpoint
disallow=all
allow=ulaw
context=from-internal
auth=700
aors=700
[700]
type=auth
auth_type=userpass
username=700
password=goodpass
[700]
type=aor
max_contacts=1

[test700]
type=identify
endpoint=700
match=172.31.0.50/32
"""
    open("/etc/asterisk/pjsip_custom.conf","w").write(s)
    print("fixture aplicado")
else:
    print("fixture ya presente")
PYEOF
for m in res_pjsip.so res_pjsip_endpoint_identifier_ip.so; do
  asterisk -rx "module reload $m" >/dev/null 2>&1
done
sleep 2
echo "BASELINE=$(wc -l < /var/log/asterisk/full)"
