#!/usr/bin/env bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# Se ejecuta dentro de almalinux:10 con /t = $TLANIA_LAB/t410.
# Mode php83: AppStream php-cli (8.3). Mode php85: Remi php:remi-8.5 + EPEL ShellCheck.
set -uo pipefail
mode=$1
dnf -y -q install epel-release >/dev/null 2>&1 || dnf -y -q install https://dl.fedoraproject.org/pub/epel/epel-release-latest-10.noarch.rpm >/dev/null
if [ "$mode" = php83 ]; then
    dnf -y -q install php-cli >/dev/null || { echo "php-cli install failed"; exit 1; }
else
    dnf -y -q install https://rpms.remirepo.net/enterprise/remi-release-10.rpm >/dev/null || { echo remi; exit 1; }
    dnf -y -q module enable php:remi-8.5 >/dev/null || { echo module; exit 1; }
    dnf -y -q install php-cli ShellCheck >/dev/null || { echo "php/ShellCheck install failed"; exit 1; }
fi
php -v | head -1 > "/t/out/$mode/php-version.txt"
for l in /t/lists/*.php; do
    r=$(basename "$l" .php)
    out="/t/out/$mode/phplint-$r.txt"; : > "$out"
    n=0; e=0
    while IFS= read -r f; do
        n=$((n+1))
        res=$(cd "/t/src/$r" && php -n -l "$f" 2>&1); rc=$?
        if [ $rc -ne 0 ]; then e=$((e+1)); printf '%s\n' "$res" | grep -v '^Errors parsing' >> "$out"; fi
    done < "$l"
    echo "$r files=$n errors=$e" >> "/t/out/$mode/phplint-counts.txt"
done
if [ "$mode" = php85 ]; then
    shellcheck --version | sed -n 2p > /t/out/shellcheck/version.txt
    for l in /t/lists/*.sh; do
        r=$(basename "$l" .sh)
        [ -s "$l" ] || { echo '[]' > "/t/out/shellcheck/$r.json"; continue; }
        (cd "/t/src/$r" && tr '\n' '\0' < "$l" | xargs -0 shellcheck -f json1 -S style) > "/t/out/shellcheck/$r.json" 2>"/t/out/shellcheck/$r.stderr"
    done
fi
echo "done $mode"
