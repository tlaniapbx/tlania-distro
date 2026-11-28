#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# Runs inside the systemd container started by run-lifecycle.sh (as root): prepares what the
# deb_lifecycle_test.sh needs and runs it. Inputs (environment):
#   LC_TREE     the repository tree (git archive HEAD), read-only
#   LC_MODE     siblings | preinstall (see run-lifecycle.sh)
#   LC_INSTALL  packages installed from the local repository before the test
#   LC_UNDER    names of the packages under test
#   LC_UPGRADE  an older .deb of the package installed first (empty: none)
# Fixed paths: /w/deb (TLANIA_DEB_DIR, with siblings/), /w/repo (local repository without the
# packages under test).
# shellcheck disable=SC2086  # LC_INSTALL and LC_UNDER are package lists
set -u
export DEBIAN_FRONTEND=noninteractive
log=/root/lifecycle-prepare.log
step() { # <description> <command...>: runs the command, logs it, stops the run when it fails
    local d=$1; shift
    if "$@" >> "$log" 2>&1; then echo "== $d: ok"; else
        echo "== $d: FAILED (rc=$?)"; grep -E '^(E|W): |dpkg: error' "$log" | tail -15; tail -5 "$log"; exit 3
    fi
}

s=""
for _ in $(seq 1 90); do
    s=$(systemctl is-system-running 2>/dev/null)
    case $s in running|degraded) break ;; esac
    sleep 2
done
echo "== systemd: $s"
case $s in running|degraded) ;; *) echo "== systemd did not finish booting"; exit 3 ;; esac
systemctl --failed --no-legend --plain | sed 's/^/   failed unit: /'

if [ "$LC_MODE" = preinstall ] || [ -n "$LC_INSTALL" ] || [ -n "$LC_UPGRADE" ]; then
    echo 'deb [trusted=yes] file:/w/repo ./' > /etc/apt/sources.list.d/tlania-lifecycle.list
fi
step "apt-get update" apt-get -qq update
# dpkg-parsechangelog (dpkg-dev) gives several tests the version of the package under test
# shellcheck disable=SC2086  # package lists
step "install dpkg-dev $LC_INSTALL" apt-get install -y -q --no-install-recommends dpkg-dev $LC_INSTALL
if [ -n "$LC_UPGRADE" ]; then
    step "install the older build ${LC_UPGRADE##*/}" apt-get install -y -q --no-install-recommends "$LC_UPGRADE"
    dpkg-query -W -f='   before: ${Package} ${Version}\n' $LC_UNDER 2>/dev/null
fi
if [ "$LC_MODE" = preinstall ]; then
    step "install the packages under test" apt-get install -y -q --no-install-recommends /w/deb/*.deb
fi
dpkg-query -W -f='   installed: ${Package} ${Version}\n' $LC_UNDER 2>/dev/null

echo "== $LC_TREE/tests/deb_lifecycle_test.sh (TLANIA_DEB_DIR=/w/deb)"
TLANIA_DEB_DIR=/w/deb bash "$LC_TREE/tests/deb_lifecycle_test.sh"
rc=$?
echo "== lifecycle rc=$rc"
exit $rc
