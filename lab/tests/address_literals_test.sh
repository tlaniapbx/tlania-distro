#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# shellcheck disable=SC2015  # ok/bad always return 0
# Ninguna dirección del laboratorio está versionada bajo lab/: todo literal con forma IPv4 en lab/ debe ser
# loopback (127/8), la red de usuario de QEMU (10.0.2/24), un rango de documentación de RFC 5737
# (TEST-NET-1, -2, -3: 192.0.2/24, 198.51.100/24, 203.0.113/24) o una cadena de versión (un nombre de archivo Debian
# "name_VERSION" o un registro "# version<TAB>package<TAB>VERSION" de lab/rc-commits.tsv).
# Cualquier otra dirección hace fallar la prueba; los infractores se reportan como archivo:línea, nunca la dirección.
# Los fixtures construyen sus direcciones en tiempo de ejecución, así que este archivo no lleva ninguna dirección literal.
set -u
# shellcheck source=lab/tests/lib.sh
. "$(dirname "$0")/lib.sh"

W=$(mktemp -d)
trap 'rm -rf "$W"' EXIT

# scan DIR: una línea por literal con forma IPv4, "<class> <file>:<line>", clases
# loopback, qemu-usernet, doc-range, version, other
scan() {
    grep -rlIE '[0-9]{1,3}(\.[0-9]{1,3}){3}' "$1" 2>/dev/null | sort | while IFS= read -r f; do
        awk -v f="$f" '
        function cls(t, pre, line,   o, n) {
            n = split(t, o, ".")
            if (n != 4 || o[1] > 255 || o[2] > 255 || o[3] > 255 || o[4] > 255) return ""
            if (o[1] == 127) return "loopback"
            if (o[1] == 10 && o[2] == 0 && o[3] == 2) return "qemu-usernet"
            if ((o[1] == 192 && o[2] == 0 && o[3] == 2) || (o[1] == 198 && o[2] == 51 && o[3] == 100) ||
                (o[1] == 203 && o[2] == 0 && o[3] == 113)) return "doc-range"
            if (pre == "_") return "version"
            q = t; gsub(/\./, "[.]", q)
            if (f ~ /(^|\/)rc-commits\.tsv$/ && line ~ ("^# version\t[^\t]+\t" q "$")) return "version"
            return "other"
        }
        {
            s = $0; off = 0
            while (match(s, /[0-9]+(\.[0-9]+)+/)) {
                t = substr(s, RSTART, RLENGTH)
                pre = (off + RSTART > 1) ? substr($0, off + RSTART - 1, 1) : ""
                c = cls(t, pre, $0)
                if (c != "") print c, f ":" FNR
                off += RSTART + RLENGTH - 1
                s = substr(s, RSTART + RLENGTH)
            }
        }' "$f"
    done
}

ip() { printf '%d.%d.%d.%d' "$@"; }

# fixture: toda clase permitida pasa
mkdir -p "$W/okdir/sub"
{
    echo "curl http://$(ip 127 0 0 1):8006/"
    echo "src=http://$(ip 10 0 2 2):\$port"
    echo "guest $(ip 192 0 2 10) $(ip 198 51 100 7) $(ip 203 0 113 254)"
    echo "out/tlania-hello_$(ip 5 0 0 1)_all.deb"
    echo "release 0.1.0-alpha.3 and a semver 1.2.3"
} > "$W/okdir/sub/script.sh"
printf '# version\ttlania-geoip\t%s\n' "$(ip 1 6 12 10)" > "$W/okdir/rc-commits.tsv"
out=$(scan "$W/okdir")
[ -n "$out" ] && ! printf '%s\n' "$out" | grep -q '^other ' &&
    ok "loopback, QEMU user-net, RFC 5737 and version tokens are allowed" ||
    bad "allowed classes: $(printf '%s' "$out" | tr '\n' '|')"
[ "$(printf '%s\n' "$out" | grep -c '^version ')" = 2 ] &&
    ok "a Debian file name version and an rc-commits.tsv version record count as versions" ||
    bad "version tokens: $(printf '%s' "$out" | tr '\n' '|')"

# fixture: una dirección privada, una pública y una 10.x que no es de la red de usuario fallan cada una, por archivo:línea
for a in "192 168 1 20" "172 16 0 5" "10 1 2 3" "8 8 4 4" "10 0 3 2"; do
    mkdir -p "$W/bad"
    # shellcheck disable=SC2086  # the four octets on purpose
    printf 'host=%s\n' "$(ip $a)" > "$W/bad/x.sh"
    out=$(scan "$W/bad")
    [ "$out" = "other $W/bad/x.sh:1" ] && ok "a non-allowed address ($a) is reported as file:line" ||
        bad "non-allowed address ($a): '$out'"
done
printf 'version\ttlania-x\t%s\n' "$(ip 5 0 0 8)" > "$W/bad/rc-commits.tsv"
rm -f "$W/bad/x.sh"
[ "$(scan "$W/bad" | grep -c '^other ')" = 1 ] &&
    ok "an rc-commits.tsv line that is not a '# version' record is not excused" ||
    bad "rc-commits.tsv non-version line excused"

# el árbol real de lab/
out=$(scan "$LAB_TOP/lab")
others=$(printf '%s\n' "$out" | grep '^other ' | sed "s#^other $LAB_TOP/##")
counts=$(printf '%s\n' "$out" | awk 'NF { n[$1]++ } END { for (c in n) printf "%s=%d ", c, n[c] }')
if [ -z "$others" ]; then
    ok "no lab address literal under lab/ (${counts% })"
else
    bad "address literal outside the allowed classes under lab/: $(printf '%s' "$others" | tr '\n' ' ')"
fi
pve=$(printf '%s\n' "$out" | grep -c " $LAB_TOP/lab/lib/pve.sh:")
[ "$pve" = 0 ] && ok "lab/lib/pve.sh has no address literal at all" || bad "lab/lib/pve.sh has $pve address literals"

summary
