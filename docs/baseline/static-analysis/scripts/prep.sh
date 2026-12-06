#!/usr/bin/env bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# Toma una instantánea de cada repositorio de componente en el HEAD de su rama principal (git archive) y lista los archivos que se van a revisar.
set -euo pipefail
W=${W:-$HOME/github/Tlania}
T=${T:-${TLANIA_LAB:?set TLANIA_LAB to the private lab directory}/t410}
REPOS="tlania-framework tlania-firstboot tlania-config_helpers tlaniaPBX tlania-pbx tlania-system tlania-security
tlania-email_admin tlania-reports tlania-agenda tlania-endpointconfig2 tlania-my_extension tlania-extras tlania-storage
tlania-geoip tlania-packetbl tlania-portknock tlania-prosody-auth tlania-control-panel"
# excluded: legacy build/ trees and vendored third-party code
EXCL='(^|/)(build|vendor|node_modules|pear|tcpdf|smarty|phpqrcode)/'
rm -rf "$T/src" "$T/lists"; mkdir -p "$T/src" "$T/lists"
: > "$T/heads.txt"
for r in $REPOS; do
    sha=$(git -C "$W/$r" rev-parse HEAD)
    echo "$r $(git -C "$W/$r" rev-parse --abbrev-ref HEAD) $sha" >> "$T/heads.txt"
    mkdir -p "$T/src/$r"
    git -C "$W/$r" archive "$sha" | tar -x -C "$T/src/$r"
    cp "$W/$r/.gitleaks.toml" "$T/src/$r/.gitleaks.toml" 2>/dev/null || true
    git -C "$W/$r" ls-tree -r --name-only "$sha" > "$T/lists/$r.all"
    grep -E '\.php$' "$T/lists/$r.all" | grep -Ev "$EXCL" > "$T/lists/$r.php" || true
    : > "$T/lists/$r.sh"
    while IFS= read -r f; do
        [ -f "$T/src/$r/$f" ] && [ ! -L "$T/src/$r/$f" ] || continue
        if [[ $f == *.sh ]] || head -c 128 "$T/src/$r/$f" 2>/dev/null | head -n1 | grep -Eq '^#!\s*(/usr)?/bin/(env\s+)?(ba)?sh(\s|$)'; then
            echo "$f" >> "$T/lists/$r.sh"
        fi
    done < <(grep -Ev "$EXCL" "$T/lists/$r.all")
    printf '%-24s php=%-4s sh=%s\n' "$r" "$(wc -l < "$T/lists/$r.php")" "$(wc -l < "$T/lists/$r.sh")"
done
