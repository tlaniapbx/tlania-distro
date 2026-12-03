#!/usr/bin/env bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# Entrada de lab/pve-apt-upgrade.sh --local-repo: un paquete de la
# rc reconstruido con una versión mayor en un repositorio apt local firmado con una
# llave de laboratorio desechable.
# Sin conexión: sin red, sin invitado, sin laboratorio; sin root (dpkg-deb --root-owner-group).
#
#   lab/make-upgrade-repo.sh --out DIR (--deb FILE | --pool DIR) [--package tlania-agenda]
#                            [--suite tlania-13-testing] [--component main] [--suffix +rc1.upg]
#
# La entrada es un .deb compilado de la rc: FILE, o la versión más alta de PKG_*_all.deb que se encuentre bajo
# el pool DIR (el repositorio de la rc o el pool de la ISO). Debe ser Architecture: all. El paquete
# por omisión, tlania-agenda, es un módulo pequeño de Tlania arch-all cuyos archivos están en /var/www/html,
# de modo que la actualización activa el trigger de tlania-framework que cuenta la verificación de actualización.
# El paquete reconstruido conserva cada archivo, propietario, modo y script de mantenedor; solo cambian su versión y
# el inicio de /usr/share/doc/PKG/changelog.Debian.gz (una entrada, como la escribe `dch -l SUFFIX`:
# VERSION+SUFFIX1, o SUFFIXn+1 cuando la versión ya termina en SUFFIXn), y
# DEBIAN/md5sums lo acompaña. Se escribe en DIR (0700, no debe existir):
#   repo/pool/COMPONENT/PKG_NEWVERSION_all.deb
#   repo/dists/SUITE/{Release,InRelease,Release.gpg}, COMPONENT/binary-amd64/Packages{,.gz};
#                    el Release dice Origin: Tlania, el origen que eleva el pin de apt del producto
#   keyring.pgp      la mitad pública de la llave desechable (la mitad privada se elimina al final)
#   source.txt       nombre del archivo de entrada, su sha256 y versión, la nueva versión
#   upgrade-args.txt los argumentos de lab/pve-apt-upgrade.sh, también la última línea impresa:
#                    --local-repo DIR/repo --keyring DIR/keyring.pgp --package PKG --version NEW
# (agregue --suite SUITE cuando no sea tlania-13-testing). Necesita dpkg-deb, dpkg, gpg, gzip.
# Sale con 0 si tiene éxito, 1 ante un paso fallido, 2 ante un error de uso.
set -euo pipefail
usage() { sed -n '2,26p' "$0" | sed 's/^# \{0,1\}//'; }
die() { printf 'make-upgrade-repo: %s\n' "$*" >&2; exit 2; }
fail() { printf 'make-upgrade-repo: %s\n' "$*" >&2; exit 1; }

out="" deb="" pool="" pkg=tlania-agenda suite=tlania-13-testing comp=main suffix=+rc1.upg
[ $# -ge 1 ] || { usage >&2; exit 2; }
while [ $# -gt 0 ]; do
    case $1 in -h|--help) usage; exit 0 ;; esac
    [ $# -ge 2 ] || die "$1 needs a value"
    case $1 in
        --out) out=$2 ;;
        --deb) deb=$2 ;;
        --pool) pool=$2 ;;
        --package) pkg=$2 ;;
        --suite) suite=$2 ;;
        --component) comp=$2 ;;
        --suffix) suffix=$2 ;;
        *) die "unknown option: $1" ;;
    esac
    shift 2
done
[ -n "$out" ] || die "--out DIR is required"
if [ -e "$out" ] || [ -L "$out" ]; then die "--out: $out exists (each repository needs its own)"; fi
[[ $pkg =~ ^[a-z0-9][a-z0-9+.-]+$ ]] || die "--package: a Debian package name is required"
[[ $suite =~ ^[A-Za-z0-9][A-Za-z0-9._-]*$ ]] || die "--suite: bad name '$suite'"
[[ $comp =~ ^[A-Za-z0-9][A-Za-z0-9._-]*$ ]] || die "--component: bad name '$comp'"
[[ $suffix =~ ^[+~.][A-Za-z0-9.+~]*[A-Za-z]$ ]] || die "--suffix: '+', '~' or '.', then letters, digits, '.', '+' or '~', ending in a letter"
if [ -n "$deb" ] && [ -n "$pool" ]; then die "give --deb or --pool, not both"; fi
for t in dpkg-deb dpkg gpg gzip sha256sum md5sum; do command -v "$t" >/dev/null || die "missing tool: $t"; done

if [ -n "$pool" ]; then
    [ -d "$pool" ] || die "--pool: not a directory"
    best="" bestv=""
    while IFS= read -r -d '' f; do
        v=$(dpkg-deb -f "$f" Version 2>/dev/null) || continue
        [ "$(dpkg-deb -f "$f" Package 2>/dev/null)" = "$pkg" ] || continue
        if [ -z "$best" ] || dpkg --compare-versions "$v" gt "$bestv"; then best=$f bestv=$v; fi
    done < <(find -L "$pool" -type f -name "${pkg}_*_all.deb" -print0)
    [ -n "$best" ] || die "--pool: no ${pkg}_*_all.deb under $pool"
    deb=$best
fi
[ -n "$deb" ] || die "give --deb FILE or --pool DIR"
{ [ -f "$deb" ] && [ -r "$deb" ]; } || die "--deb: not a readable file"
deb=$(cd "$(dirname "$deb")" && pwd)/$(basename "$deb")
pkg=$(dpkg-deb -f "$deb" Package 2>/dev/null) || die "--deb: not a Debian package"
old=$(dpkg-deb -f "$deb" Version)
[ "$(dpkg-deb -f "$deb" Architecture)" = all ] || die "--deb: $pkg is Architecture: $(dpkg-deb -f "$deb" Architecture), not all"

# la versión, como la calcula dch -l SUFFIX
if [[ $old =~ ^(.*)"$suffix"([0-9]+)$ ]]; then new=${BASH_REMATCH[1]}$suffix$((BASH_REMATCH[2] + 1))
else new=$old${suffix}1; fi
dpkg --compare-versions "$new" gt "$old" || fail "$new is not higher than $old"
fver=${new#*:}  # los nombres de archivo no llevan época

umask 077
mkdir -p "$out"
out=$(cd "$out" && pwd)
work=$(mktemp -d)
gh=$(mktemp -d)
cleanup() {
    GNUPGHOME=$gh gpgconf --kill gpg-agent >/dev/null 2>&1 || true
    rm -rf "$work" "$gh"
}
trap cleanup EXIT

# --- reconstrucción -------------------------------------------------------------------------
x=$work/pkg
dpkg-deb -R "$deb" "$x"
sed -i "s/^Version: .*/Version: $new/" "$x/DEBIAN/control"
cl=usr/share/doc/$pkg/changelog.Debian.gz
if [ -f "$x/$cl" ]; then
    { printf '%s (%s) %s; urgency=medium\n\n' "$pkg" "$new" "$suite"
      printf '  * Lab rebuild of %s for the T19.3 apt upgrade test: version only, files unchanged.\n\n' "$old"
      printf ' -- Tlania lab <lab@tlania.invalid>  %s\n\n' "$(LC_ALL=C date -R)"
      gzip -dc "$x/$cl"; } | gzip -9n > "$work/changelog.gz"
    cat "$work/changelog.gz" > "$x/$cl"
    if [ -f "$x/DEBIAN/md5sums" ]; then
        sum=$(md5sum < "$x/$cl" | cut -d' ' -f1)
        awk -v f="$cl" -v s="$sum" '$2 == f { $0 = s "  " f } { print }' "$x/DEBIAN/md5sums" > "$work/md5sums"
        cat "$work/md5sums" > "$x/DEBIAN/md5sums"
    fi
fi
repo=$out/repo
mkdir -p "$repo/pool/$comp" "$repo/dists/$suite/$comp/binary-amd64"
rel=pool/$comp/${pkg}_${fver}_all.deb
dpkg-deb --root-owner-group -Zxz -b "$x" "$repo/$rel" >/dev/null
[ "$(dpkg-deb -f "$repo/$rel" Version)" = "$new" ] || fail "rebuilt package does not carry $new"

# --- índice ----------------------------------------------------------------------------------
P=$repo/dists/$suite/$comp/binary-amd64/Packages
{ dpkg-deb -f "$repo/$rel"
  printf 'Filename: %s\nSize: %s\nMD5sum: %s\nSHA256: %s\n\n' "$rel" "$(stat -c %s "$repo/$rel")" \
      "$(md5sum < "$repo/$rel" | cut -d' ' -f1)" "$(sha256sum < "$repo/$rel" | cut -d' ' -f1)"; } > "$P"
gzip -9nk "$P"
R=$repo/dists/$suite/Release
# Origin Tlania, como la suite de staging: el pin del producto (o=Tlania, prioridad 600) eleva la
# versión instalada desde el pool de la ISO, y una reconstrucción de cualquier otro origen (prioridad 500) nunca
# llegaría a ser el candidato
{ printf 'Origin: Tlania\nLabel: Tlania lab upgrade test\nSuite: %s\nCodename: %s\n' "$suite" "$suite"
  printf 'Date: %s\nArchitectures: amd64\nComponents: %s\n' "$(LC_ALL=C date -Ru)" "$comp"
  printf 'Description: throwaway lab repository for the T19.3 apt upgrade test\n'
  for h in MD5Sum:md5sum SHA256:sha256sum; do
      echo "${h%%:*}:"
      for f in "$comp/binary-amd64/Packages" "$comp/binary-amd64/Packages.gz"; do
          printf ' %s %s %s\n' "$("${h#*:}" < "$repo/dists/$suite/$f" | cut -d' ' -f1)" \
              "$(stat -c %s "$repo/dists/$suite/$f")" "$f"
      done
  done; } > "$R"

# --- llave desechable: generada aquí, usada para este repositorio, mitad privada eliminada -----------
g() { gpg --homedir "$gh" --batch --quiet --no-tty --pinentry-mode loopback --passphrase '' "$@"; }
g --quick-generate-key "Tlania lab upgrade test, throwaway <lab@tlania.invalid>" ed25519 sign 7d 2>/dev/null ||
    fail "gpg could not make the throwaway key"
g --clearsign -o "$repo/dists/$suite/InRelease" "$R"
g --detach-sign --armor -o "$repo/dists/$suite/Release.gpg" "$R"
g --export > "$out/keyring.pgp"
[ -s "$out/keyring.pgp" ] || fail "no public key exported"
chmod -R go-w "$out"

{ printf 'input %s\n' "$(basename "$deb")"
  printf 'input-sha256 %s\n' "$(sha256sum < "$deb" | cut -d' ' -f1)"
  printf 'package %s %s -> %s\n' "$pkg" "$old" "$new"
  printf 'suite %s component %s\n' "$suite" "$comp"; } > "$out/source.txt"
args="--local-repo $repo --keyring $out/keyring.pgp --package $pkg --version $new"
[ "$suite" = tlania-13-testing ] || args="$args --suite $suite"
[ "$comp" = main ] || args="$args --component $comp"
printf '%s\n' "$args" > "$out/upgrade-args.txt"
printf '%s %s -> %s, signed by a throwaway key (keyring.pgp), in %s\n' "$pkg" "$old" "$new" "$out" >&2
printf '%s\n' "$args"
