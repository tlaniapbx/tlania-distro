#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# tlania-netinstall.sh: convierte un sistema Debian 13 (trixie) amd64 limpio y en ejecución en Tlania a través de la
# red, con el mismo conjunto de paquetes que la ISO (iso/preseed/preseed.cfg: tlania).
#
#   tlania-netinstall.sh [--yes] [--reboot] [--repo URL] [--keyring-url URL --keyring-sha256 SUM]
#
#   --yes                   sin preguntas (automatización); un sistema que no parece limpio se
#                           rechaza de todos modos salvo que se indique --yes
#   --reboot                reinicia al final, para que comience el primer arranque (contraseñas, firewall)
#   --repo URL              repositorio APT de Tlania (el directorio que contiene dists/ y pool/;
#                           por omisión: el oficial). Con otra URL el archivo
#                           /etc/apt/sources.list.d/tlania-netinstall.sources que apunta a URL
#                           permanece y las entradas del tlania.sources oficial se deshabilitan
#   --keyring-url URL       de dónde se descarga el .deb de tlania-archive-keyring (por omisión: el
#                           pool del repositorio oficial); necesita --keyring-sha256
#   --keyring-sha256 SUM    sha256 de ese .deb (64 dígitos hex; por omisión: el valor fijado de
#                           este script). Los repositorios de prueba también están firmados: indique el paquete de su llavero
#                           y su suma; no hay manera de omitir la verificación de la firma
#
# Qué hace: verifica el sistema (Debian 13, amd64, root) antes de escribir nada; descarga
# tlania-archive-keyring, compara su sha256 con el valor fijado y lo instala con
# dpkg -i (no se instala nada si no coincide); agrega la fuente de Tlania (deb822, Signed-By ese
# llavero); instala tlania-release, que trae /etc/apt/sources.list.d/tlania.sources;
# aplica las respuestas debconf del producto (copia de iso/preseed/debconf-product.cfg) y ejecuta
# `apt-get install tlania`. Debian inicia y habilita los servicios de los paquetes; el
# primer arranque carga el firewall de Tlania. Es seguro ejecutarlo de nuevo: cada paso verifica primero, y una
# segunda ejecución no cambia ningún paquete ni archivo bajo /etc/apt.
# Las contraseñas web no se establecen aquí: el primer arranque las pide en la consola tras el
# reinicio (o lee /etc/tlania-firstboot.answers, docs/manual/06-primer-arranque.md de tlania-docs).
# Registro: /var/log/tlania-netinstall.log (modo 0600).
set -euo pipefail
PATH=/usr/sbin:/usr/bin:/sbin:/bin

# Ancla de confianza fijada: el paquete tlania-archive-keyring de esta versión y su sha256.
# Se actualiza junto con cada versión, en la release candidate (docs/release/repository.md,
# "Constantes fijadas del netinstall"); la llave primaria que contiene es
# A6D2 4829 7AB2 E6CE E70A 5C5E 755F C777 9BC9 9E1A.
# 0.1.0~alpha3 sigue vigente: el llavero no cambió desde entonces (la revisión 0.1.0~alpha3+1 del
# repositorio publicado trae el mismo tlania-archive-keyring.pgp, byte a byte) y las versiones beta de
# tlania-release aún no están publicadas. Instalado el llavero, apt lo actualiza con el resto del sistema.
# Al reescribir el par con tools/release/pin-keyring.sh, actualice también esta nota.
KEYRING_VERSION=0.1.0~alpha3
KEYRING_SHA256=cf663a3e54e89095438da8b4ebb17687a90e380f020b9bdbe5e15cd2aa5221e4
# = los URI del tlania.sources de tlania-release (netinstall/tests/preconditions_test.sh los compara)
OFFICIAL_REPO=https://tlaniapbx.github.io/tlania-repo/debian
SUITE=tlania-13-testing
KEYRING=/usr/share/keyrings/tlania-archive-keyring.pgp
OFFICIAL_SOURCES=/etc/apt/sources.list.d/tlania.sources
NET_SOURCES=/etc/apt/sources.list.d/tlania-netinstall.sources
LOG=/var/log/tlania-netinstall.log
# BEGIN debconf-product (copia de iso/preseed/debconf-product.cfg; netinstall/tests/preconditions_test.sh las compara)
DEBCONF_PRODUCT=$(cat <<'EOF'
postfix postfix/main_mailer_type select Internet Site
roundcube-core roundcube/dbconfig-install boolean false
cyrus-common cyrus-common/removespools boolean false
EOF
)
# END debconf-product

usage() { sed -n '2,/^set -euo/p' "$0" | sed '$d; s/^# \{0,1\}//'; }
yes=0 reboot=0 repo=$OFFICIAL_REPO keyring_url='' keyring_sha=''
while [ $# -gt 0 ]; do
    case $1 in
        --yes) yes=1 ;;
        --reboot) reboot=1 ;;
        --repo) repo=${2:?--repo needs a URL}; shift ;;
        --keyring-url) keyring_url=${2:?--keyring-url needs a URL}; shift ;;
        --keyring-sha256) keyring_sha=${2:?--keyring-sha256 needs a sum}; shift ;;
        -h|--help) usage; exit 0 ;;
        *) echo "tlania-netinstall: unknown option $1 (see --help)" >&2; exit 2 ;;
    esac
    shift
done
repo=${repo%/}
if [ -n "$keyring_url" ] || [ -n "$keyring_sha" ]; then
    if [ -z "$keyring_url" ] || [ -z "$keyring_sha" ]; then
        echo "tlania-netinstall: --keyring-url and --keyring-sha256 go together" >&2; exit 2
    fi
else
    keyring_url=$OFFICIAL_REPO/pool/main/t/tlania-release/tlania-archive-keyring_${KEYRING_VERSION}_all.deb
    keyring_sha=$KEYRING_SHA256
fi
keyring_sha=${keyring_sha,,}
[[ $keyring_sha =~ ^[0-9a-f]{64}$ ]] || { echo "tlania-netinstall: --keyring-sha256 must be 64 hex digits" >&2; exit 2; }

# ------------------------------------------------------------------ precondiciones (aún no se escribe nada)
refuse() { echo "tlania-netinstall: ERROR: $*" >&2; exit 1; }
uid=$(id -u)
[ "$uid" = 0 ] || refuse "run as root (found uid $uid)"
[ -r /etc/os-release ] || refuse "cannot read /etc/os-release: Debian 13 required"
# shellcheck source=/dev/null
os_id=$(. /etc/os-release; echo "${ID:-}")
# shellcheck source=/dev/null
os_ver=$(. /etc/os-release; echo "${VERSION_ID:-}")
{ [ "$os_id" = debian ] && [ "$os_ver" = 13 ]; } || refuse "Debian 13 required (found ${os_id:-?} ${os_ver:-?})"
arch=$(dpkg --print-architecture)
[ "$arch" = amd64 ] || refuse "amd64 required (found $arch)"

# ------------------------------------------------------------------ registro, mensajes
umask 022
(umask 077; : >> "$LOG"); chmod 600 "$LOG"
say() { echo "tlania-netinstall: $*" | tee -a "$LOG"; }
die() { say "ERROR: $*"; exit 1; }
confirm() { # QUESTION: yes con --yes, si no pregunta en la terminal
    [ $yes = 1 ] && return 0
    [ -t 0 ] || die "$1 -- run with --yes to continue without a terminal"
    local a; read -r -p "$1 [yes/NO] " a; [ "$a" = yes ]
}
installed() { [ "$(dpkg-query -W -f='${db:Status-Abbrev}' "$1" 2>/dev/null)" = "ii " ]; }
say "start $(date -Is), repository $repo"
say "system: Debian $os_ver amd64"

if installed tlania; then
    say "Tlania is already installed: checking every step again"
else
    # un sistema limpio: sin servidor web, base de datos, PBX ni fuente PHP de terceros propios
    dirty=()
    for p in apache2 nginx mariadb-server asterisk; do installed "$p" && dirty+=("package $p"); done
    while read -r p; do [ -n "$p" ] && dirty+=("package $p"); done \
        < <(dpkg-query -W -f='${db:Status-Abbrev} ${Package}\n' 'php*-cli' 2>/dev/null | awk '$1 == "ii" {print $2}')
    [ -n "$(ls -A /var/lib/mysql 2>/dev/null)" ] && dirty+=("/var/lib/mysql not empty")
    [ -d /etc/asterisk ] && dirty+=("/etc/asterisk exists")
    for f in /etc/apt/sources.list.d/*; do
        [ -f "$f" ] || continue
        case ${f##*/} in *php*|*sury*) dirty+=("third-party PHP source $f"); continue ;; esac
        grep -qiE 'packages\.sury\.org|ondrej/php' "$f" && dirty+=("third-party PHP source $f")
    done
    if [ ${#dirty[@]} -gt 0 ]; then
        say "WARNING: this system is not clean: ${dirty[*]}"
        say "Tlania replaces the web server, database and PBX configuration."
        confirm "Continue anyway?" || die "stopped by the user"
    else
        confirm "Install Tlania on this system?" || die "stopped by the user"
    fi
fi

apt_get() { # apt-get con su salida en el registro; espera a un apt/unattended-upgrades en ejecución
    DEBIAN_FRONTEND=noninteractive apt-get -o DPkg::Lock::Timeout=600 \
        -o Dpkg::Options::=--force-confdef -o Dpkg::Options::=--force-confold "$@" >> "$LOG" 2>&1
}
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

# ------------------------------------------------------------------ ancla de confianza: tlania-archive-keyring
say "downloading $keyring_url"
chown _apt "$tmp" 2>/dev/null || true
deb=$tmp/tlania-archive-keyring.deb
/usr/lib/apt/apt-helper download-file "$keyring_url" "$deb" >> "$LOG" 2>&1 \
    || die "cannot download $keyring_url (network or repository unreachable; see $LOG): nothing installed"
got=$(sha256sum "$deb" | cut -d' ' -f1)
[ "$got" = "$keyring_sha" ] || die "keyring package sha256 is $got, expected $keyring_sha: not installed, nothing changed"
[ "$(dpkg-deb -f "$deb" Package 2>/dev/null)" = tlania-archive-keyring ] \
    || die "$keyring_url is not the tlania-archive-keyring package: not installed"
kver=$(dpkg-deb -f "$deb" Version)
cur=$(dpkg-query -W -f='${Version}' tlania-archive-keyring 2>/dev/null || true)
if installed tlania-archive-keyring && dpkg --compare-versions "$cur" ge "$kver" \
        && [ -s "$KEYRING" ] && [ -z "$(dpkg --verify tlania-archive-keyring 2>/dev/null)" ]; then
    say "tlania-archive-keyring $cur already installed and intact"
else
    dpkg -i "$deb" >> "$LOG" 2>&1 || die "dpkg -i tlania-archive-keyring failed (see $LOG)"
    say "tlania-archive-keyring $kver installed (sha256 $got)"
fi
[ -s "$KEYRING" ] || die "$KEYRING missing after installing tlania-archive-keyring"

# ------------------------------------------------------------------ fuentes
write_if_changed() { # FILE: contenido por stdin; reemplaza FILE solo cuando difiere
    cat > "$1.new"
    if cmp -s "$1.new" "$1"; then rm -f "$1.new"; return 1; fi
    chmod 644 "$1.new"; mv "$1.new" "$1"
}
disable_official() { # deshabilita cada stanza habilitada de tlania.sources (la fuente de --repo las reemplaza)
    [ -f "$OFFICIAL_SOURCES" ] && grep -q '^Enabled: yes$' "$OFFICIAL_SOURCES" || return 0
    sed -i 's/^Enabled: yes$/Enabled: no/' "$OFFICIAL_SOURCES"
    say "using $repo instead of the official repository: entries of $OFFICIAL_SOURCES disabled"
}
# Antes de instalar tlania-release, la fuente del netinstall es como apt lo encuentra; con el
# repositorio oficial se elimina de nuevo una vez que existe tlania.sources (el mismo URI dos veces).
if [ "$repo" != "$OFFICIAL_REPO" ] || ! installed tlania-release; then
    if write_if_changed "$NET_SOURCES" <<EOF; then say "source $NET_SOURCES written ($repo $SUITE)"; fi
# Written by tlania-netinstall.sh: Tlania packages from $repo
Types: deb
URIs: $repo
Suites: $SUITE
Components: main
Signed-By: $KEYRING
EOF
fi
[ "$repo" = "$OFFICIAL_REPO" ] || disable_official
apt_update() { # apt-get update; cualquier error (inalcanzable, sin firma, llave incorrecta) detiene el script
    local out=$tmp/update.out
    say "apt-get update"
    DEBIAN_FRONTEND=noninteractive apt-get -o DPkg::Lock::Timeout=600 update > "$out" 2>&1 && ! grep -q '^E: ' "$out"
    local rc=$?
    cat "$out" >> "$LOG"
    [ $rc = 0 ] && return 0
    die "apt-get update failed ($( { grep '^E: ' "$out"; grep -A1 '^Err:' "$out"; } | head -n 1 | cut -c1-300)): repository unreachable or its signature does not verify with $KEYRING; nothing else installed"
}
apt_update

if ! installed tlania-release; then
    say "installing tlania-release"
    apt_get -y install tlania-release || die "apt-get install tlania-release failed (see $LOG)"
fi
if [ "$repo" = "$OFFICIAL_REPO" ]; then
    if [ -e "$NET_SOURCES" ]; then
        rm -f "$NET_SOURCES"; say "official repository: $OFFICIAL_SOURCES from tlania-release is the source"
        apt_update
    fi
else
    disable_official
fi

# ------------------------------------------------------------------ respuestas del producto, paquetes
printf '%s\n' "$DEBCONF_PRODUCT" | debconf-set-selections || die "debconf-set-selections failed"
if installed tlania; then
    say "package tlania already installed: apt-get install checks it again"
else
    say "installing tlania (this takes a while; progress in $LOG)"
fi
apt_get -y install tlania || die "apt-get install tlania failed (see $LOG)"
installed tlania || die "package tlania not installed"

say "done: tlania $(dpkg-query -W -f='${Version}' tlania), $(dpkg-query -W -f='${db:Status-Abbrev}\n' | grep -c '^ii') packages installed"
say "next: reboot; the first boot asks for the MariaDB and web admin passwords on the console"
if [ $reboot = 1 ]; then say "rebooting"; systemctl reboot; fi
