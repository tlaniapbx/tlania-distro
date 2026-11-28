#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# shellcheck disable=SC2016  # check strings are eval'd: their $ expands there
# probe_test.sh: offline self-test of the name-migration fact of probe.sh (R8 of T18.5) on a
# synthetic root (--root). meet.db is created by the meet module on first use, so a fresh target
# and an EL10 source without meetings have none: the probe scans only the SQLite files that exist
# (FX-32: passing the absent meet.db made tlania-name-migration exit 2, "not a regular SQLite
# file") and still fails the fact when the scan itself finds something. Needs bash, sed.
set -u
LC_ALL=C; export LC_ALL
H=$(cd "$(dirname "$0")" && pwd)
W=$(mktemp -d) || exit 2
trap 'rm -rf "$W"' EXIT
fail=0
check() { if eval "$2"; then echo "PASS: $1"; else echo "FAIL: $1"; fail=1; fi; }

R=$W/root
mkdir -p "$R/etc" "$R/var/www/db" "$R/usr/share/tlania/migration"
printf 'mysqlrootpwd=x\n' > "$R/etc/tlania.conf"
for f in settings.db menu.db acl.db; do : > "$R/var/www/db/$f"; done
# stand-in for tlania-name-migration: like the real tool, a --sqlite path that is not a regular
# file is a setup error (exit 2); SCAN_RC is the scan result otherwise
cat > "$R/usr/share/tlania/migration/tlania-name-migration" << 'EOF'
#!/bin/bash
printf '%s\n' "$*" > "$ARGS_LOG"
while [ $# -gt 0 ]; do
    if [ "$1" = --sqlite ]; then [ -f "$2" ] || { echo "not a regular SQLite file: $2" >&2; exit 2; }; shift; fi
    shift
done
exit "${SCAN_RC:-0}"
EOF
chmod 755 "$R/usr/share/tlania/migration/tlania-name-migration"
export ARGS_LOG=$W/args

fact() { sed -n "s/^$1=//p" "$2"; }

SCAN_RC=0 bash "$H/probe.sh" --root "$R" --out "$W/f1.env" > /dev/null 2>&1
check "no meet.db: scan rc 0 (got '$(fact name_scan_rc "$W/f1.env")')" '[ "$(fact name_scan_rc "$W/f1.env")" = 0 ]'
check "no meet.db: the absent file is not passed to the scan" '! grep -q meet.db "$W/args"'
check "the three existing files are scanned" 'grep -q "settings.db" "$W/args" && grep -q "menu.db" "$W/args" && grep -q "acl.db" "$W/args"'

: > "$R/var/www/db/meet.db"
SCAN_RC=0 bash "$H/probe.sh" --root "$R" --out "$W/f2.env" > /dev/null 2>&1
check "meet.db present: it is scanned" 'grep -q "meet.db" "$W/args" && [ "$(fact name_scan_rc "$W/f2.env")" = 0 ]'

SCAN_RC=3 bash "$H/probe.sh" --root "$R" --out "$W/f3.env" > /dev/null 2>&1
check "unclassified matches still fail the fact (rc 3)" '[ "$(fact name_scan_rc "$W/f3.env")" = 3 ]'

exit $fail
