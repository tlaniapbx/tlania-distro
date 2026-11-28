#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# battery-web.sh: the web.sh helper the real-server battery (tlaniaPBX/tests/real-server/lib.sh)
# expects in its working directory, for a system installed from the ISO (on the reference VM it
# was left by the manual install procedure). lab/qemu-iso-stages.sh installs it as
# <battery dir>/web.sh on the guest.
#   web.sh OUT PATH [curl args...]
# Requests https://127.0.0.1PATH with the web admin session (web login of the framework with the admin
# password of <battery dir>/credentials.txt; cookie jar kept between calls, logged in again when
# the login form or the guard's redirect to /index.php comes back), writes the body to OUT and prints the HTTP status code.
set -u
IW=$(cd "$(dirname "$0")" && pwd)
J=$IW/.webjar; B=https://127.0.0.1
out=$1; path=$2; shift 2
umask 077
login() {
    rm -f "$J"
    curl -sk -c "$J" -b "$J" -o /dev/null "$B/"
    sed -n 's/^[A-Z_]*ADMIN_PASSWORD=//p' "$IW/credentials.txt" | tr -d '\n' \
        | curl -sk -c "$J" -b "$J" -o /dev/null --data-urlencode input_user=admin \
            --data-urlencode input_pass@- --data-urlencode submit_login= "$B/index.php"
}
req() { curl -sk -c "$J" -b "$J" -o "$out" -w '%{http_code} %{redirect_url}' "$@" "$B$path"; }
# An expired session (Debian's phpsessionclean drops it after session.gc_maxlifetime idle, FX-107)
# comes back as an empty "302 Location: /index.php" from the admin guard, not as the login form:
# log in again on either. A save's own 302 goes to config.php, never to /index.php.
expired() { case $1 in 302\ */index.php) return 0 ;; esac; grep -q 'name="input_user"' "$out" 2>/dev/null; }
[ -s "$J" ] || login
r=$(req "$@")
if expired "$r"; then login; r=$(req "$@"); fi
echo "${r%% *}"
