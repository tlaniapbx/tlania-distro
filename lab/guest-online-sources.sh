#!/usr/bin/env bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# Prepare the APT sources of an ISO-installed guest for the online stages (T17.5, test-only).
# Run on the guest as root by lab/qemu-iso-install.sh (ssh ... bash -s < this file):
#
#   guest-online-sources.sh [DIR]      DIR defaults to /etc/apt/sources.list.d
#
# 1. every *.sources / *.list whose URIs point at a Tlania host (the online Tlania repository,
#    unpublished until T20) is renamed to *.disabled; the medium's pool (file:/var/lib/tlania/
#    pool) and Debian's sources stay, even when their comments mention Tlania;
# 2. a Debian mirror source (DIR/t175-debian.sources) is added only when no enabled source
#    points at deb.debian.org (the battery's setup stage installs build tools with apt-get).
# One line per change on stdout: "disabled PATH" or "added PATH".
set -euo pipefail
dir=${1:-/etc/apt/sources.list.d}
shopt -s nullglob
for f in "$dir"/*.sources "$dir"/*.list; do
    # URIs of a deb822 stanza or the URI field of a one-line "deb" entry
    uris=$(sed -nE 's/^URIs:[[:space:]]*//p; s/^deb(-src)?[[:space:]]+(\[[^]]*\][[:space:]]+)?([^[:space:]]+).*/\3/p' "$f")
    grep -qi 'tlania' <<< "$uris" || continue
    grep -qv '^file:' <<< "$uris" || continue
    mv "$f" "$f.disabled"
    echo "disabled $f"
done
enabled=("$dir"/*.sources "$dir"/*.list)
if [ ${#enabled[@]} = 0 ] || ! grep -qsE '^(URIs:[[:space:]]*|deb[[:space:]]+(\[[^]]*\][[:space:]]+)?)https?://deb\.debian\.org/debian([[:space:]/]|$)' \
        "${enabled[@]}"; then
    printf '%s\n' "Types: deb" "URIs: http://deb.debian.org/debian" "Suites: trixie trixie-updates" \
        "Components: main" "Signed-By: /usr/share/keyrings/debian-archive-keyring.pgp" "" "Types: deb" \
        "URIs: http://deb.debian.org/debian-security" "Suites: trixie-security" "Components: main" \
        "Signed-By: /usr/share/keyrings/debian-archive-keyring.pgp" > "$dir/t175-debian.sources"
    echo "added $dir/t175-debian.sources"
fi
