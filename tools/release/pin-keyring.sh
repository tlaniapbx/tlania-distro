#!/usr/bin/env bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# shellcheck disable=SC2015  # A && B || die: die always exits
# pin-keyring.sh: escribe los pines del ancla de confianza del netinstall a partir del
# propio paquete publicado tlania-archive-keyring, de modo que nunca se teclea una suma a mano.
#
#   tools/release/pin-keyring.sh DEB [--repo-url URL] [--script PATH]
#
# DEB es tlania-archive-keyring_<version>_all.deb tomado del artefacto tlania-repo-tree de la rc
# (docs/release/repository.md, "Constantes fijadas del netinstall"). netinstall ejecuta `dpkg -i` sobre él
# como root, así que todo es una lista de permitidos. DEB se lee una sola vez en una copia temporal privada, y solo
# esa copia se verifica y se calcula su hash. Antes de escribir nada verifica:
#  - área de control: solo los miembros control y md5sums (sin scripts de mantenedor, triggers,
#    conffiles); control es un único párrafo bien formado cuyos campos (sin distinguir mayúsculas) están todos en
#    CONTROL_FIELDS, cada uno una vez (así que ni Depends, Pre-Depends, Recommends, Conflicts, Breaks,
#    Replaces, Provides, Essential...); Package tlania-archive-keyring, Architecture all, Version
#    sin época;
#  - contenido: solo archivos regulares y directorios (sin enlaces simbólicos, enlaces duros, dispositivos ni fifos), cada ruta
#    en la lista de permitidos: usr/share/keyrings/tlania-archive-keyring.pgp, archivos simples directamente bajo
#    usr/share/doc/tlania-archive-keyring/, y sus directorios padre;
#  - el llavero contiene exactamente la llave de publicación de Tlania: una llave primaria pública con la huella
#    TLANIA_KEY_FPR y una subllave TLANIA_SUBKEY (iso/lib/iso-build.sh), ninguna revocada ni expirada,
#    sin material de llave secreta; y sus bytes son exactamente el `gpg --export` de esa llave importada a un
#    GNUPGHOME temporal (binario, sin armadura, sin paquetes finales, sin vincular ni sin firmar).
# Luego reescribe, en el lugar, las líneas KEYRING_VERSION= y KEYRING_SHA256= (y OFFICIAL_REPO=
# con --repo-url: https://, un host de etiquetas DNS, ruta opcional sin segmentos "." ni "..",
# sin barra final) de PATH (por omisión netinstall/tlania-netinstall.sh, un archivo regular,
# no un enlace simbólico); cada línea debe aparecer exactamente una vez. Ejecutarlo de nuevo con el mismo paquete
# deja el archivo idéntico byte a byte y dice "unchanged".
# Necesita dpkg-deb, gpg, tar y sha256sum (Debian, o la imagen tlania/ci-deb13:local). Sale con 0 si
# tiene éxito, 1 cuando se rechaza el paquete o el script, 2 ante un error de uso. Los mensajes comienzan con
# "pin-keyring: ".
set -euo pipefail
d=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
PKG=tlania-archive-keyring
KEYPATH=usr/share/keyrings/tlania-archive-keyring.pgp
DOCDIR=usr/share/doc/$PKG
# campos binarios de control permitidos (minúsculas): los del paquete real, construido por tlania-release/debian
CONTROL_FIELDS=' package source version architecture maintainer installed-size section priority multi-arch homepage description '

die()   { echo "pin-keyring: $*" >&2; exit 1; }
usage() { echo "pin-keyring: $*" >&2; echo "usage: pin-keyring.sh DEB [--repo-url URL] [--script PATH]" >&2; exit 2; }

deb='' repo='' repo_set=0 script=$d/netinstall/tlania-netinstall.sh
while [ $# -gt 0 ]; do
    case $1 in
        --repo-url) [ $# -ge 2 ] || usage "--repo-url needs a URL"; repo=$2; repo_set=1; shift ;;
        --script)   [ $# -ge 2 ] || usage "--script needs a path"; script=$2; shift ;;
        -*)         usage "unknown option $1" ;;
        *)          [ -z "$deb" ] || usage "only one package: $deb and $1"; deb=$1 ;;
    esac
    shift
done
[ -n "$deb" ] || usage "no package given"
if [ "$repo_set" = 1 ]; then
    label='[A-Za-z0-9]([A-Za-z0-9-]{0,61}[A-Za-z0-9])?'
    [[ $repo =~ ^https://$label(\.$label)*(/[A-Za-z0-9._~-]+)*$ ]] && [[ "$repo/" != */./* && "$repo/" != */../* ]] ||
        usage "--repo-url must be https://HOST[/PATH]: a host of DNS labels, no '.' or '..' segments, no trailing slash or special characters: '$repo'"
fi
for t in dpkg-deb gpg tar sha256sum; do command -v "$t" >/dev/null || die "$t not found"; done

# huellas esperadas: los pines de publicación de la compilación de la ISO (lugar único, iso/lib/iso-build.sh)
pins=$d/iso/lib/iso-build.sh
primary=$(sed -n 's/^TLANIA_KEY_FPR=\([0-9A-F]\{40\}\)$/\1/p' "$pins")
subkey=$(sed -n 's/^TLANIA_SUBKEY=\([0-9A-F]\{40\}\)$/\1/p' "$pins")
[ "$(wc -l <<<"$primary")" = 1 ] && [ -n "$primary" ] && [ "$(wc -l <<<"$subkey")" = 1 ] && [ -n "$subkey" ] ||
    die "cannot read TLANIA_KEY_FPR/TLANIA_SUBKEY from $pins"

# el script de destino: cada línea de pin exactamente una vez
[ ! -L "$script" ] || die "netinstall script $script is a symlink: give the real file"
[ -f "$script" ] && [ -w "$script" ] || die "netinstall script $script missing or not writable"
for v in KEYRING_VERSION KEYRING_SHA256 OFFICIAL_REPO; do
    n=$(grep -c "^$v=" "$script" || true)
    [ "$n" = 1 ] || die "$script has $n '$v=' lines, expected exactly 1: not rewritten"
done

# el paquete: una copia privada; todo lo que sigue lee solo esa copia
[ -f "$deb" ] || die "$deb: no such file"
w=$(mktemp -d)
trap 'rm -rf "$w"' EXIT
pkgf=$w/pkg.deb
cat -- "$deb" > "$pkgf" 2>/dev/null || die "$deb: cannot be read"
dpkg-deb -I "$pkgf" >/dev/null 2>&1 || die "$deb is not a readable .deb"

# área de control: solo control y md5sums, como archivos regulares
ctl=$(dpkg-deb --ctrl-tarfile "$pkgf" 2>/dev/null | tar -tf - 2>/dev/null) || die "$deb: control area cannot be listed"
while IFS= read -r m; do
    case ${m#./} in
        ''|.|control|md5sums) ;;
        *) die "$deb: control area member '${m#./}' is not allowed (only control and md5sums: no maintainer scripts, triggers or conffiles)" ;;
    esac
done <<<"$ctl"
dpkg-deb -e "$pkgf" "$w/ctrl" 2>/dev/null || die "$deb: control area cannot be extracted"
odd=$(find "$w/ctrl" -mindepth 1 ! -type f -printf '%P ')
[ -z "$odd" ] || die "$deb: control area holds non-regular members: $odd"
[ -f "$w/ctrl/control" ] || die "$deb: no control file"
# un párrafo de líneas 'Name: value' y líneas de continuación; cada campo permitido a lo sumo una vez
bad=$(awk -v allow="$CONTROL_FIELDS" '
    /^$/ { blank = 1; next }
    blank { print "more than one paragraph"; exit }
    /^[ \t]/ { if (NR == 1) { print "starts with a continuation line"; exit } next }
    /^[A-Za-z0-9][A-Za-z0-9-]*:/ {
        f = tolower(substr($0, 1, index($0, ":") - 1))
        if (index(allow, " " f " ") == 0) { print "field " substr($0, 1, index($0, ":") - 1) " is not allowed"; exit }
        if (seen[f]++) { print "field " substr($0, 1, index($0, ":") - 1) " appears twice"; exit }
        next }
    { print "line " NR " is not a field"; exit }' "$w/ctrl/control")
[ -z "$bad" ] || die "$deb: control: $bad"
dpkg-deb -f "$pkgf" >/dev/null 2>&1 || die "$deb: control cannot be parsed by dpkg-deb"
field() { dpkg-deb -f "$pkgf" "$1" 2>/dev/null; }
p=$(field Package) && ver=$(field Version) && arch=$(field Architecture) || die "$deb: control cannot be parsed by dpkg-deb"
[ "$p" = "$PKG" ] || die "$deb is package '$p', not $PKG"
[ "$arch" = all ] || die "$deb has Architecture '$arch', not all"
[[ $ver =~ ^[0-9][A-Za-z0-9.+~-]*$ ]] || die "$deb has Version '$ver': not a plain version without epoch"

# contenido: lista de rutas permitidas; solo archivos regulares y directorios
names=$(dpkg-deb --fsys-tarfile "$pkgf" 2>/dev/null | tar -tf - 2>/dev/null) &&
    types=$(dpkg-deb --fsys-tarfile "$pkgf" 2>/dev/null | tar -tvf - 2>/dev/null | cut -c1) ||
    die "$deb: payload cannot be listed"
[ "$(wc -l <<<"$names")" = "$(wc -l <<<"$types")" ] || die "$deb: payload listing is inconsistent"
dups=$(sed 's|^\./||; s|/$||' <<<"$names" | sort | uniq -d | tr '\n' ' ')
[ -z "$dups" ] || die "$deb: payload has duplicated members: $dups"
haskey=0
while IFS=' ' read -r t m; do
    m=${m#./}; m=${m%/}; [ "$m" != . ] || m=''
    case $t:$m in
        d:|d:usr|d:usr/share|d:usr/share/keyrings|d:usr/share/doc|"d:$DOCDIR") ;;
        "-:$KEYPATH") haskey=1 ;;
        "-:$DOCDIR"/*) [[ ${m#"$DOCDIR"/} =~ ^[A-Za-z0-9][A-Za-z0-9._+-]*$ ]] ||
                           die "$deb: payload path '$m' is not allowed" ;;
        [-d]:*) die "$deb: payload path '$m' is not allowed (only $KEYPATH and files in $DOCDIR/)" ;;
        *)  die "$deb: payload member '$m' has type '$t': only regular files and directories are allowed (no symlink, hardlink, device or fifo)" ;;
    esac
done < <(paste -d' ' <(printf '%s\n' "$types") <(printf '%s\n' "$names"))
[ "$haskey" = 1 ] || die "$deb must carry the keyring $KEYPATH as a regular file"
dpkg-deb -x "$pkgf" "$w/root" 2>/dev/null || die "$deb: payload cannot be extracted"
[ -f "$w/root/$KEYPATH" ] && [ ! -L "$w/root/$KEYPATH" ] && [ -s "$w/root/$KEYPATH" ] ||
    die "$deb: $KEYPATH is not a non-empty regular file"

# el llavero: exactamente la llave de publicación de Tlania
mkdir -m 700 "$w/gnupg"
head -c 64 "$w/root/$KEYPATH" | grep -aq -- '-----BEGIN PGP' && die "$deb: $KEYPATH is ASCII-armored: it must be a binary keyring"
cols=$(GNUPGHOME=$w/gnupg gpg --batch --no-autostart --with-colons --with-subkey-fingerprints \
        --show-keys "$w/root/$KEYPATH" 2>/dev/null) || die "$deb: $KEYPATH is not an OpenPGP keyring gpg can read"
grep -qE '^(sec|ssb):' <<<"$cols" && die "$deb: $KEYPATH contains secret key material"
want=$(printf '%s\n%s\n' "$primary" "$subkey" | sort)
got=$(awk -F: '$1=="fpr"{print $10}' <<<"$cols" | sort)
[ "$got" = "$want" ] || die "$deb: keyring fingerprints are [$(tr '\n' ' ' <<<"$got")], expected exactly $primary (primary) and $subkey (subkey)"
[ "$(grep -c '^pub:' <<<"$cols")" = 1 ] && [ "$(grep -c '^sub:' <<<"$cols")" = 1 ] ||
    die "$deb: keyring must hold one primary key and one subkey"
[ "$(awk -F: '$1=="pub"{getline; print $10}' <<<"$cols")" = "$primary" ] || die "$deb: primary key is not $primary"
bad=$(awk -F: '($1=="pub"||$1=="sub") && ($2=="r"||$2=="e"||$2=="i"||$2=="d"){print $1":"$2}' <<<"$cols")
[ -z "$bad" ] || die "$deb: revoked, expired or invalid key in the keyring ($bad)"
# bytes canónicos: lo que gpg conserva de él (descarta subllaves sin vincular, IDs de usuario sin firmar, basura) debe ser todo
GNUPGHOME=$w/gnupg gpg --batch --no-autostart --quiet --import "$w/root/$KEYPATH" 2>/dev/null &&
    GNUPGHOME=$w/gnupg gpg --batch --no-autostart --export "$primary" > "$w/canonical.pgp" 2>/dev/null ||
    die "$deb: $KEYPATH cannot be imported by gpg"
cmp -s "$w/canonical.pgp" "$w/root/$KEYPATH" ||
    die "$deb: $KEYPATH is not byte-identical to gpg --export of the Tlania key (extra, unbound or unsigned packets)"

sha=$(sha256sum "$pkgf" | cut -d' ' -f1)
echo "pin-keyring: $deb: $PKG $ver, sha256 $sha, primary $primary, subkey $subkey"

# se reescribe el script en el lugar (mismo modo, renombrado atómico)
tmp=$(mktemp "$script.XXXXXX")
trap 'rm -rf "$w"; rm -f "$tmp"' EXIT
PK_VER=$ver PK_SHA=$sha PK_REPO=$repo PK_SETREPO=$repo_set awk '
    /^KEYRING_VERSION=/ { print "KEYRING_VERSION=" ENVIRON["PK_VER"]; next }
    /^KEYRING_SHA256=/  { print "KEYRING_SHA256=" ENVIRON["PK_SHA"]; next }
    /^OFFICIAL_REPO=/ && ENVIRON["PK_SETREPO"] == "1" { print "OFFICIAL_REPO=" ENVIRON["PK_REPO"]; next }
    { print }' "$script" > "$tmp"
if cmp -s "$tmp" "$script"; then
    echo "pin-keyring: $script unchanged (already pins $ver)"
    exit 0
fi
bash -n "$tmp" || die "rewritten $script does not parse: not written"
chmod --reference="$script" "$tmp"
mv -f "$tmp" "$script"
echo "pin-keyring: $script updated: KEYRING_VERSION=$ver KEYRING_SHA256=$sha${repo:+ OFFICIAL_REPO=$repo}"
