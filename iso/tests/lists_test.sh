#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# shellcheck disable=SC2015  # ok/bad always return 0
# lists_test.sh: the installer package lists and names (T17.1a, T17.2).
#   bash iso/tests/lists_test.sh
# 1. every name in iso/packages/*.list exists in trixie (main or non-free-firmware, amd64), except the
#    Tlania packages named in tlania_own (tlania-dahdi),
#    checked with apt-cache in an unprivileged apt tree (needs network to deb.debian.org;
#    TLANIA_TEST_OFFLINE=1 skips this part and says so);
# 2. no component (pre-rename) name in the installer scripts: iso/ and netinstall/, except
#    iso/lists/component-names.conf (the mapping itself);
# 3. the package debconf answers have one file, iso/preseed/debconf-product.cfg: the preseed
#    includes it and the netinstall applies it (that half waits for the Debian netinstall,
#    T17.4, and is reported as such while the script is still the EL10 one).
set -u
d=$(cd "$(dirname "$0")/../.." && pwd)
# shellcheck source=iso/lib/iso-build.sh
. "$d/iso/lib/iso-build.sh"
pass=0 failed=0
ok()  { pass=$((pass + 1)); echo "ok   - $*"; }
bad() { failed=$((failed + 1)); echo "FAIL - $*"; }
W=$(mktemp -d)
trap 'rm -rf "$W"' EXIT

# --- 1. names exist in trixie
lists=("$d"/iso/packages/*.list)
names=$(list_names "${lists[@]}" | sort -u)
[ -n "$names" ] && ok "lists: $(wc -w <<< "$names") names in ${#lists[@]} files" || bad "no names in iso/packages/*.list"
if [ "${TLANIA_TEST_OFFLINE:-0}" = 1 ]; then
    echo "skip - trixie name check (TLANIA_TEST_OFFLINE=1)"
else
    r=$W/apt
    apt_root_init "$r"
    printf 'Types: deb\nURIs: http://deb.debian.org/debian\nSuites: trixie\nComponents: main non-free-firmware\nSigned-By: /usr/share/keyrings/debian-archive-keyring.pgp\n' \
        > "$r/etc/apt/sources.list.d/debian.sources"
    if APT_CONFIG=$r/apt.conf apt-get -qq update > "$W/update.log" 2>&1; then
        # names that Tlania publishes itself (binary packages of the tlania-release source) are
        # not in Debian: they are listed here one by one, so a mistyped Debian name still fails
        tlania_own=" tlania-dahdi "
        for n in $names; do
            if [[ $tlania_own == *" $n "* ]]; then
                ok "Tlania package, not looked up in trixie: $n"
            elif APT_CONFIG=$r/apt.conf apt-cache show --no-all-versions "$n" 2>/dev/null | grep -q "^Package: $n$"; then
                ok "in trixie: $n"
            else bad "not in trixie: $n"; fi
        done
    else
        bad "apt-get update against deb.debian.org (set TLANIA_TEST_OFFLINE=1 without network)"; tail -3 "$W/update.log"
    fi
fi

# --- 2. no pre-rename component name in the installer scripts
hits=$(cd "$d" && grep -rniE 'issabel' iso netinstall 2>/dev/null |
    grep -vE '^iso/lists/component-names\.conf:|^iso/tests/lists_test\.sh:')
if [ -z "$hits" ]; then ok "no component (pre-rename) name in iso/ and netinstall/"
else bad "component names outside iso/lists/component-names.conf:"; echo "$hits"; fi
# the mapping itself holds the Debian/Tlania names (FX-86): no Issabel name left in it
hits=$(grep -niE 'issabel' "$d/iso/lists/component-names.conf" | grep -v '^[0-9]*:#')
if [ -z "$hits" ]; then ok "iso/lists/component-names.conf holds no Issabel name"
else bad "Issabel names in iso/lists/component-names.conf:"; echo "$hits"; fi

# --- 3. one debconf answers file for both installers
if grep -qE '^d-i preseed/include string debconf-product.cfg$' "$d/iso/preseed/preseed.cfg" &&
   [ -s "$d/iso/preseed/debconf-product.cfg" ]; then
    ok "the ISO preseed includes iso/preseed/debconf-product.cfg"
else bad "the ISO preseed includes iso/preseed/debconf-product.cfg"; fi
ni=$d/netinstall/tlania-netinstall.sh
if grep -q 'debconf-product.cfg' "$ni" 2>/dev/null; then
    ok "the netinstall applies debconf-product.cfg"
elif grep -qE '\bdnf\b' "$ni" 2>/dev/null; then
    echo "skip - the netinstall is still the EL10 script; its use of debconf-product.cfg is T17.4"
else
    bad "the netinstall does not apply iso/preseed/debconf-product.cfg"
fi

echo "$pass passed, $failed failed"
[ "$failed" -eq 0 ]
