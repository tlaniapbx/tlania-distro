#!/bin/bash
# lists_test.sh: the PHP package list has one source (iso/lists/pinned-packages.list); the copies
# between "BEGIN pinned-packages" and "END pinned-packages" in iso/tlania.ks and
# netinstall/tlania-netinstall.sh must be identical to it. Also: no component (pre-rename) name
# outside iso/lists/component-names.conf in the installer scripts.
set -u
d=$(cd "$(dirname "$0")/../.." && pwd)
fail=0
want=$(grep -vE '^\s*(#|$)' "$d/iso/lists/pinned-packages.list")
for f in iso/tlania.ks netinstall/tlania-netinstall.sh; do
    got=$(sed -n '/BEGIN pinned-packages/,/END pinned-packages/p' "$d/$f" | grep -vE 'php-packages|^\s*#|^PINNED_PACKAGES=\(|^\)$')
    if [ "$got" = "$want" ]; then echo "PASS: $f pinned list = lists/pinned-packages.list"
    else echo "FAIL: $f pinned list differs:"; diff <(echo "$want") <(echo "$got"); fail=1; fi
done
hits=$(cd "$d" && grep -rniE 'issabel' iso/tlania.ks iso/*.sh iso/lib netinstall/*.sh iso/installer 2>/dev/null)
if [ -z "$hits" ]; then echo "PASS: no component (issabel) name outside iso/lists/component-names.conf"
else echo "FAIL: component names outside the list file:"; echo "$hits"; fail=1; fi
exit $fail
