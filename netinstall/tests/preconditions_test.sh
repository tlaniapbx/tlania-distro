#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# shellcheck disable=SC2015  # ok/bad always return 0
# preconditions_test.sh: las verificaciones que hace netinstall/tlania-netinstall.sh antes de tocar el
# sistema, ejecutadas como usuario normal con sustitutos; no se instala nada y no se escribe nada fuera de un
# directorio mktemp.
#
#   bash netinstall/tests/preconditions_test.sh [SCRIPT]     (por omisión: netinstall/tlania-netinstall.sh)
#
# Se ejecuta una copia del script con: /etc/os-release reemplazado por un archivo sustituto, PATH comenzando con un
# directorio de sustitutos para `id`, `dpkg` y `dpkg-query`, y la ruta del registro movida al directorio
# temporal. Cada rechazo debe salir con 1, nombrar lo que encontró y no dejar archivo de registro; un sistema que
# pasa todas las verificaciones debe llegar hasta la pregunta de confirmación (sin terminal, sin --yes).
# Además: la copia incrustada de iso/preseed/debconf-product.cfg coincide con ese archivo, y el script
# no contiene lógica de firewalld, EPEL, CRB, SELinux, dnf/rpm ni trusted=yes.
set -u
here=$(dirname "$(readlink -f "$0")")
distro=$(dirname "$(dirname "$here")")
script=${1:-$distro/netinstall/tlania-netinstall.sh}
pass=0 fail=0
ok() { pass=$((pass + 1)); echo "PASS: $*"; }
bad() { fail=$((fail + 1)); echo "FAIL: $*"; }
t=$(mktemp -d)
trap 'rm -rf "$t"' EXIT

mkdir "$t/bin"
# sustitutos: las respuestas provienen de archivos que escriben los casos
cat > "$t/bin/id" <<'EOF'
#!/bin/sh
[ "$1" = -u ] && { cat "$STUB_DIR/uid"; exit 0; }
exec /usr/bin/id "$@"
EOF
cat > "$t/bin/dpkg" <<'EOF'
#!/bin/sh
[ "$1" = --print-architecture ] && { cat "$STUB_DIR/arch"; exit 0; }
echo "dpkg stub: unexpected call $*" >> "$STUB_DIR/calls"; exit 1
EOF
cat > "$t/bin/dpkg-query" <<'EOF'
#!/bin/sh
# nothing is installed
exit 1
EOF
chmod +x "$t/bin/"*
export STUB_DIR=$t

# la copia bajo prueba: os-release, PATH y registro movidos a los sustitutos
cp "$script" "$t/net.sh"
grep -q '^PATH=/usr/sbin:/usr/bin:/sbin:/bin$' "$t/net.sh" && grep -q '/etc/os-release' "$t/net.sh" \
    && grep -q '^LOG=/var/log/tlania-netinstall.log$' "$t/net.sh" \
    && ok "script has the fixed PATH, /etc/os-release and LOG lines the stubs replace" \
    || bad "script lacks the PATH / os-release / LOG lines this test replaces"
sed -i -e "s|^PATH=/usr/sbin:/usr/bin:/sbin:/bin\$|PATH=$t/bin:/usr/sbin:/usr/bin:/sbin:/bin|" \
    -e "s|/etc/os-release|$t/os-release|g" -e "s|^LOG=/var/log/tlania-netinstall.log\$|LOG=$t/net.log|" "$t/net.sh"

case_run() { # NAME UID ARCH OS-RELEASE-TEXT EXPECTED-RC EXPECTED-MESSAGE-REGEX
    local name=$1 out rc
    printf '%s\n' "$2" > "$t/uid"; printf '%s\n' "$3" > "$t/arch"; printf '%s\n' "$4" > "$t/os-release"
    rm -f "$t/net.log" "$t/calls"
    out=$(bash "$t/net.sh" < /dev/null 2>&1); rc=$?
    if [ "$rc" = "$5" ] && grep -qE "$6" <<< "$out"; then ok "$name: exit $rc, says: $(grep -E "$6" <<< "$out" | head -n 1)"
    else bad "$name: exit $rc (want $5), output: $(head -c 300 <<< "$out")"; fi
    if [ "$5" = 1 ] && [ "$name" != "clean system without --yes" ]; then
        [ -e "$t/net.log" ] && bad "$name: log file written before the refusal" || ok "$name: nothing written"
    fi
}
deb13='ID=debian
VERSION_ID="13"'
case_run "not root" 1000 amd64 "$deb13" 1 'root.*uid 1000'
case_run "Ubuntu" 0 amd64 'ID=ubuntu
VERSION_ID="24.04"' 1 'Debian 13 .*found ubuntu 24\.04'
case_run "Debian 12" 0 amd64 'ID=debian
VERSION_ID="12"' 1 'Debian 13 .*found debian 12'
case_run "AlmaLinux 10" 0 amd64 'ID="almalinux"
VERSION_ID="10.1"' 1 'Debian 13 .*found almalinux 10\.1'
case_run "arm64" 0 arm64 "$deb13" 1 'amd64 .*found arm64'
case_run "no os-release" 0 amd64 "" 1 'Debian 13 .*found \?'
rm -f "$t/os-release"
out=$(bash "$t/net.sh" < /dev/null 2>&1); rc=$?
[ "$rc" = 1 ] && grep -q 'os-release' <<< "$out" && ok "missing os-release file: exit 1, named" || bad "missing os-release: rc $rc: $out"
# toda verificación pasa: el script llega a la pregunta y se detiene ahí (sin terminal, sin --yes)
case_run "clean system without --yes" 0 amd64 "$deb13" 1 'run with --yes'
[ -e "$t/net.log" ] && [ "$(stat -c %a "$t/net.log")" = 600 ] && ok "log file created with mode 0600 once the checks pass" \
    || bad "log file missing or not 0600 after the checks pass"
[ -e "$t/calls" ] && bad "unexpected dpkg calls: $(cat "$t/calls")"
out=$(bash "$t/net.sh" --bogus < /dev/null 2>&1); rc=$?
[ "$rc" = 2 ] && grep -q 'unknown option --bogus' <<< "$out" && ok "unknown option: exit 2" || bad "unknown option: rc $rc"
out=$(bash "$t/net.sh" --keyring-url http://x/k.deb < /dev/null 2>&1); rc=$?
[ "$rc" = 2 ] && grep -q 'keyring-sha256' <<< "$out" && ok "--keyring-url without --keyring-sha256: exit 2" || bad "--keyring-url alone: rc $rc: $out"
out=$(bash "$t/net.sh" --keyring-url http://x/k.deb --keyring-sha256 abc < /dev/null 2>&1); rc=$?
[ "$rc" = 2 ] && grep -q '64 hex' <<< "$out" && ok "malformed --keyring-sha256: exit 2" || bad "malformed sha256: rc $rc: $out"
bash "$t/net.sh" --help 2>&1 | grep -q -- '--keyring-sha256' && ok "--help documents --keyring-sha256" || bad "--help lacks --keyring-sha256"

# las respuestas debconf incrustadas son las de la ISO (un archivo, dos lectores)
src=$distro/iso/preseed/debconf-product.cfg
emb=$(sed -n '/^# BEGIN debconf-product/,/^# END debconf-product/p' "$script" | sed -n "/<<'EOF'/,/^EOF\$/p" | sed '1d;$d' | grep -vE '^\s*(#|$)')
want=$(grep -vE '^\s*(#|$)' "$src")
[ -n "$want" ] && [ "$emb" = "$want" ] && ok "embedded debconf answers = iso/preseed/debconf-product.cfg" \
    || bad "embedded debconf answers differ from iso/preseed/debconf-product.cfg"

# El repositorio oficial es el que distribuye tlania-release: OFFICIAL_REPO es cada línea URIs
# de src/tlania.sources en el HEAD confirmado del repositorio hermano (TLANIA_RELEASE_DIR, por
# omisión ../tlania-release), bajo la organización tlaniapbx y no bajo una cuenta personal
official=$(sed -n 's/^OFFICIAL_REPO=//p' "$script")
case $official in
    https://tlaniapbx.github.io/*) ok "OFFICIAL_REPO is under tlaniapbx.github.io: $official" ;;
    *) bad "OFFICIAL_REPO is not under https://tlaniapbx.github.io/: '$official'" ;;
esac
rel=${TLANIA_RELEASE_DIR:-$(dirname "$distro")/tlania-release}
if uris=$(git -C "$rel" show HEAD:src/tlania.sources 2>/dev/null | sed -n 's/^URIs:[[:space:]]*//p' | sort -u) \
    && [ -n "$uris" ]; then
    [ "$(wc -l <<< "$uris")" = 1 ] && [ "$uris" = "$official" ] \
        && ok "OFFICIAL_REPO = URIs of tlania-release HEAD:src/tlania.sources ($uris)" \
        || bad "OFFICIAL_REPO '$official' differs from tlania-release HEAD:src/tlania.sources URIs: $(tr '\n' ' ' <<< "$uris")"
else
    echo "SKIP: no tlania-release git checkout at $rel (set TLANIA_RELEASE_DIR): OFFICIAL_REPO not compared with tlania.sources"
fi

# EL10 logic that has no place on Debian, and no weakened trust
for w in firewall-cmd firewalld epel crb getenforce selinux 'dnf ' 'rpm ' 'trusted=yes' 'trusted.gpg.d' 'excludepkgs'; do
    grep -qiF -- "$w" "$script" && bad "script still mentions '$w'"
done
ok "no firewalld/EPEL/CRB/SELinux/dnf/rpm/trusted=yes logic (any hit is listed above)"

echo "tests: pass=$pass fail=$fail"
[ "$fail" = 0 ]
