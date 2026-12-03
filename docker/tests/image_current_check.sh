#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# La imagen tlania/pbx:deb13 está al día. Todo repositorio hermano con un directorio debian/
# (el conjunto que compila docker/deb/build-debs.sh) tiene al menos un binario de su paquete fuente instalado
# en la imagen, en una versión no anterior a la entrada superior de debian/changelog en el HEAD
# versionado del repositorio; y los drop-ins roundcube-gc/-cleandb solo de docker están instalados.
#   IN_IMAGE="<prefijo de comando que ejecuta un comando en la imagen, leyendo stdin>"
#   bash docker/tests/image_current_check.sh
# smoke.sh pasa "$DOCKER compose exec -T pbx"; contra una imagen compilada sin iniciar la
# pila: IN_IMAGE="sudo docker run --rm -i --entrypoint= tlania/pbx:deb13" bash ...
# WS (por omisión: el espacio de trabajo Tlania/, tres niveles sobre este archivo) contiene los repositorios hermanos.
set -uo pipefail
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
WS=${WS:-$(cd "$here/../../.." && pwd)}
: "${IN_IMAGE:?set IN_IMAGE to a command prefix that runs a command in the image}"
fail=0
pass() { printf 'PASS  %s\n' "$1"; }
bad()  { printf 'FAIL  %s\n' "$1"; fail=1; }

# "fuente versión repo" por repositorio hermano, desde el HEAD versionado (como lo compila build-debs.sh).
expected=$(for d in "$WS"/tlania-* "$WS"/tlaniaPBX; do
    r=${d##*/}
    [ "$r" = tlania-distro ] && continue
    git -C "$d" cat-file -e HEAD:debian/control 2>/dev/null || continue
    git -C "$d" show HEAD:debian/changelog | sed -n '1s/^\([^ ]*\) (\([^)]*\)).*/\1 \2/p' | sed "s|\$| $r|"
done)
[ -n "$expected" ] || { bad "no sibling repository with debian/control under $WS"; exit 1; }

# Una línea "OK|OLD|MISSING fuente esperada obtenida" por fuente esperada, comparada por dpkg en la imagen.
# shellcheck disable=SC2016  # expanded in the image
result=$(printf '%s\n' "$expected" | $IN_IMAGE sh -c '
    inst=$(dpkg-query -W -f "\${source:Package} \${source:Version} \${db:Status-Abbrev}\n" 2>/dev/null)
    while read -r src want repo; do
        got=$(printf "%s\n" "$inst" | awk -v s="$src" "\$1==s && \$3 ~ /^ii/ {print \$2}" | sort -u)
        if [ -z "$got" ]; then echo "MISSING $repo $src $want -"; continue; fi
        st=OK
        for v in $got; do dpkg --compare-versions "$v" ge "$want" || st=OLD; done
        echo "$st $repo $src $want $(echo $got | tr " " ,)"
    done
    for u in roundcube-gc roundcube-cleandb; do
        f=/etc/systemd/system/$u.service.d/zz-docker.conf
        if [ -s "$f" ]; then echo "DROPIN-OK $u $f"; else echo "DROPIN-MISSING $u $f"; fi
    done' | tr -d '\r')
[ -n "$result" ] || { bad "could not query the image ($IN_IMAGE)"; exit 1; }

n=$(printf '%s\n' "$expected" | wc -l)
while read -r st a b c d; do
    case $st in
        OK) ;;
        OLD) bad "image $b $d older than $a HEAD debian/changelog $c" ;;
        MISSING) bad "image has no package of source $b ($a HEAD $c)" ;;
        DROPIN-OK) pass "docker drop-in for $a.service installed ($b)" ;;
        DROPIN-MISSING) bad "docker drop-in for $a.service missing ($b)" ;;
        *) bad "unexpected line: $st $a $b $c $d" ;;
    esac
done <<<"$result"
old=$(grep -c '^\(OLD\|MISSING\) ' <<<"$result")
[ "$old" = 0 ] && pass "image tlania packages current with $n sibling HEAD changelogs" \
    || bad "$old of $n sibling packages are older than their HEAD changelog (make debs deb)"
exit $fail
