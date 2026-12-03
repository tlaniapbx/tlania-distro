#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# iso/lib/guest-checks.sh: un valor desconocido de TLANIA_GUEST_CHECKS nunca debe pasar con cero verificaciones
# (antes cualquier valor omitía toda verificación y salía con 0).
d=$(cd "$(dirname "$0")/../.." && pwd)
P=0 F=0
for v in bogus all ' '; do
    out=$(TLANIA_GUEST_CHECKS="$v" bash "$d/iso/lib/guest-checks.sh" /dev/null 2>&1); rc=$?
    if [ "$rc" = 2 ] && grep -q 'unknown TLANIA_GUEST_CHECKS' <<< "$out" && ! grep -q '^RESUMEN' <<< "$out"; then
        echo "ok   - TLANIA_GUEST_CHECKS='$v' is refused (rc 2)"; P=$((P + 1))
    else echo "FAIL - TLANIA_GUEST_CHECKS='$v' (rc $rc: $out)"; F=$((F + 1)); fi
done
echo "RESUMEN: PASS=$P FAIL=$F"
[ "$F" = 0 ]
