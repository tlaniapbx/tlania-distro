#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# collect.sh: verifica los artefactos de CI de los componentes de Tlania y los reúne en un único directorio
# plano para repo/publish.sh.
#
#   collect.sh <out-dir> <published-pool-dir> <artifact-dir>...
#
# Cada <artifact-dir> es el artefacto descargado de la ejecución deb13 de un componente: los archivos .deb,
# el paquete fuente (.dsc + sus tarballs) y SHA256SUMS (formato sha256sum) que los cubre a todos.
# <published-pool-dir> es debian/pool del árbol publicado actual (puede faltar en el primer
# release). Sale con código distinto de cero, nombrando el archivo, y no copia nada cuando:
#   - falta SHA256SUMS, falta un archivo listado o su checksum difiere;
#   - un archivo de paquete (.deb, .udeb, .dsc, tarball fuente) no está listado en SHA256SUMS;
#   - un .dsc nombra un archivo que falta o difiere del checksum en el .dsc;
#   - un .deb no tiene el .dsc de su paquete fuente en la versión fuente dentro del mismo artefacto;
#   - el mismo nombre de archivo proviene de dos artefactos;
#   - un paquete o fuente es más antiguo que la versión más nueva ya en el pool, o tiene la
#     versión y el nombre de archivo de un archivo publicado con otros bytes.
# Los archivos idénticos a los publicados se omiten (ya están en el pool).
set -euo pipefail

die() { echo "collect.sh: $*" >&2; exit 1; }
[ $# -ge 3 ] || die "usage: collect.sh <out-dir> <published-pool-dir> <artifact-dir>..."
out=$1 pool=$2
shift 2
if [ -e "$out" ] && [ -n "$(ls -A "$out")" ]; then die "output directory is not empty: $out"; fi
for t in dpkg-deb dpkg; do command -v "$t" >/dev/null || die "needs $t (run in tlania/deb-build:13)"; done

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
is_pkg() { case $1 in *.deb | *.udeb | *.dsc | *.tar.* | *.diff.gz) return 0 ;; esac; return 1; }
dscf() { awk -v k="$2" 'index($0, k ": ") == 1 {print substr($0, length(k) + 3); exit}' "$1"; }
dsc_files() { # <dsc>: "sha256 name" por archivo referenciado
    awk '/^Checksums-Sha256:/ {f = 1; next} /^[^ ]/ {f = 0} f && NF == 3 {print $1, $3}' "$1"
}

# --- pool publicado: versión más nueva por binario y por fuente, checksum por nombre de archivo -------
: > "$tmp/pool.ver"
: > "$tmp/pool.sum"
if [ -d "$pool" ]; then
    while IFS= read -r -d '' f; do
        case $f in
            *.deb | *.udeb) printf 'bin %s %s\n' "$(dpkg-deb -f "$f" Package)" "$(dpkg-deb -f "$f" Version)" >> "$tmp/pool.ver" ;;
            *.dsc) printf 'src %s %s\n' "$(dscf "$f" Source)" "$(dscf "$f" Version)" >> "$tmp/pool.ver" ;;
        esac
        printf '%s %s\n' "$(sha256sum "$f" | cut -d' ' -f1)" "${f##*/}" >> "$tmp/pool.sum"
    done < <(find "$pool" -type f -print0)
fi
newest() { # <bin|src> <name>: versión más nueva en el pool, vacío si no hay
    local best="" v
    while read -r v; do
        if [ -z "$best" ] || dpkg --compare-versions "$v" gt "$best"; then best=$v; fi
    done < <(awk -v k="$1" -v n="$2" '$1 == k && $2 == n {print $3}' "$tmp/pool.ver")
    echo "$best"
}
check_version() { # <bin|src> <name> <version> <file>
    local top
    top=$(newest "$1" "$2")
    if [ -n "$top" ] && dpkg --compare-versions "$3" lt "$top"; then
        die "$4: version $3 is lower than $top already published"
    fi
}

: > "$tmp/take"
for dir in "$@"; do
    [ -d "$dir" ] || die "artifact directory not found: $dir"
    sums=$dir/SHA256SUMS
    [ -f "$sums" ] || die "$sums: missing"
    : > "$tmp/listed"
    while read -r sum name; do
        [ -n "${sum:-}" ] || continue
        name=${name#\*}
        [[ $sum =~ ^[0-9a-f]{64}$ ]] || die "$sums: malformed line for '$name'"
        case $name in */* | "" | . | ..) die "$sums: not a plain file name: '$name'" ;; esac
        [ -f "$dir/$name" ] || die "$dir/$name: listed in SHA256SUMS but missing"
        [ "$(sha256sum "$dir/$name" | cut -d' ' -f1)" = "$sum" ] || die "$dir/$name: checksum differs from SHA256SUMS"
        echo "$name" >> "$tmp/listed"
    done < "$sums"
    for f in "$dir"/*; do
        n=${f##*/}
        if [ ! -f "$f" ] || ! is_pkg "$n"; then continue; fi
        grep -qxF -- "$n" "$tmp/listed" || die "$dir/$n: unexpected file, not listed in SHA256SUMS"
    done

    # paquetes fuente: cada archivo referenciado presente, listado y coincidente con el .dsc
    : > "$tmp/srcs"
    for f in "$dir"/*.dsc; do
        [ -f "$f" ] || continue
        src=$(dscf "$f" Source) ver=$(dscf "$f" Version)
        if [ -z "$src" ] || [ -z "$ver" ]; then die "$f: no Source/Version"; fi
        while read -r sum n; do
            [ -f "$dir/$n" ] || die "$dir/$n: named by ${f##*/} but missing"
            grep -qxF -- "$n" "$tmp/listed" || die "$dir/$n: named by ${f##*/} but not listed in SHA256SUMS"
            [ "$(sha256sum "$dir/$n" | cut -d' ' -f1)" = "$sum" ] || die "$dir/$n: checksum differs from ${f##*/}"
        done < <(dsc_files "$f")
        check_version src "$src" "$ver" "$f"
        echo "$src $ver" >> "$tmp/srcs"
    done

    # binarios: cada uno necesita su paquete fuente en la versión fuente
    for f in "$dir"/*.deb "$dir"/*.udeb; do
        [ -f "$f" ] || continue
        pkg=$(dpkg-deb -f "$f" Package) ver=$(dpkg-deb -f "$f" Version) srcf=$(dpkg-deb -f "$f" Source)
        src=${srcf%% *} sver=$ver
        [ -n "$src" ] || src=$pkg
        case $srcf in *"("*")") sver=${srcf##*(}; sver=${sver%)} ;; esac
        grep -qxF -- "$src $sver" "$tmp/srcs" || die "$f: no source package $src $sver (.dsc) in the same artifact"
        check_version bin "$pkg" "$ver" "$f"
    done

    while read -r n; do
        is_pkg "$n" || continue
        awk -v n="$n" '$3 == n {f = 1} END {exit !f}' "$tmp/take" && die "$dir/$n: duplicate, already delivered by another artifact"
        sum=$(sha256sum "$dir/$n" | cut -d' ' -f1)
        pub=$(awk -v n="$n" '$2 == n {print $1; exit}' "$tmp/pool.sum")
        if [ -n "$pub" ]; then
            [ "$pub" = "$sum" ] || die "$dir/$n: same version and file name as a published file, different bytes"
            echo "skip $dir $n" >> "$tmp/take"
        else
            echo "copy $dir $n" >> "$tmp/take"
        fi
    done < "$tmp/listed"
done

mkdir -p "$out"
n=0 s=0
while read -r what dir name; do
    if [ "$what" = copy ]; then cp -- "$dir/$name" "$out/"; n=$((n + 1)); else s=$((s + 1)); fi
done < "$tmp/take"
echo "collect.sh: $n files collected into $out ($s already published, skipped)"
