#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# sources-list.sh: SOURCES.md de la ISO a partir de la lista de paquetes: dónde está el código fuente de cada
# binario del disco, en esa versión exacta.
#
#   TLANIA_TAG=<etiqueta de versión> sources-list.sh <packages.tsv> > SOURCES.md
#
# packages.tsv: véase iso/sbom.sh (name, version, origin, sha256, source, source version).
# Las filas de Debian apuntan a sources.debian.org y snapshot.debian.org para la versión exacta de la fuente;
# las filas de Tlania apuntan a la suite tlania-13-testing (deb-src) y al repositorio de código fuente en
# TLANIA_TAG (la etiqueta que publicó el workflow de versión, presente en cada repositorio de
# repo/components.list). Un paquete fuente de Tlania que no coincide con ningún repositorio es un error, nunca una
# suposición. La oferta escrita (sección 3 de GPLv2) no forma parte de este archivo: va en LEGAL.md.
set -euo pipefail
die() { echo "sources-list.sh: $*" >&2; exit 1; }
[ $# -eq 1 ] || die "usage: TLANIA_TAG=<tag> sources-list.sh <packages.tsv>"
tsv=$1
[ -f "$tsv" ] || die "not found: $tsv"
d=$(cd "$(dirname "$0")/.." && pwd)
comps=$d/repo/components.list
[ -f "$comps" ] || die "missing $comps"
REPO_BASE=https://tlaniapbx.github.io/tlania-repo/debian
SUITE=tlania-13-testing
tag=${TLANIA_TAG:-}
if awk -F'\t' '!/^#/ && $3 == "tlania" {f = 1} END {exit !f}' "$tsv"; then
    [ -n "$tag" ] || die "TLANIA_TAG is not set and the list has Tlania packages"
    [[ $tag =~ ^[A-Za-z0-9._+-]+$ ]] || die "invalid TLANIA_TAG"
fi

awk -F'\t' -v tag="$tag" -v base="$REPO_BASE" -v suite="$SUITE" '
function enc(s) { gsub(/%/, "%25", s); gsub(/:/, "%3A", s); gsub(/\+/, "%2B", s); return s }
function fail(m) { printf "sources-list.sh: %s:%d: %s\n", FILENAME, FNR, m > "/dev/stderr"; bad = 1; exit 1 }
function prefix(s) { return (s ~ /^lib./) ? substr(s, 1, 4) : substr(s, 1, 1) }
FNR == NR {   # repo/components.list: source package name = repository name, lower-cased, "_" -> "-"
    if ($0 ~ /^#/ || $0 ~ /^[ \t]*$/) next
    k = tolower($1); gsub(/_/, "-", k); repo[k] = $1; next
}
/^#/ || /^[ \t]*$/ { next }
{
    if (NF != 6) fail("expected 6 tab-separated columns, got " NF)
    if ($1 !~ /^[a-z0-9][a-z0-9+.-]+$/ || $5 !~ /^[a-z0-9][a-z0-9+.-]+$/) fail("name outside the Debian charset")
    if ($2 !~ /^[0-9][A-Za-z0-9.+~:-]*$/ || $6 !~ /^[0-9][A-Za-z0-9.+~:-]*$/) fail("invalid version")
    if ($3 == "tlania") {
        if (!($5 in repo)) fail("Tlania source package " $5 " matches no repository of repo/components.list")
        src = sprintf("[%s](%s/pool/main/%s/%s/) (`deb-src`, suite `%s`) · [git %s@%s](https://github.com/tlaniapbx/%s/tree/%s)", \
            suite, base, prefix($5), $5, suite, repo[$5], tag, repo[$5], tag)
        nt++
    } else if ($3 == "debian" || $3 == "debian-security") {
        src = sprintf("[sources.debian.org](https://sources.debian.org/src/%s/%s/) · [snapshot.debian.org](https://snapshot.debian.org/package/%s/%s/)", \
            $5, enc($6), $5, enc($6))
        nd++
    } else fail("unknown origin: " $3)
    row[++n] = sprintf("| %s | %s | %s | %s | %s | %s |", $1, $2, $5, $6, $3, src)
}
END {
    if (bad) exit 1
    print "# Código fuente de los paquetes de la ISO de Tlania"
    print ""
    print "Tlania se distribuye con paquetes de Debian 13; Tlania no es Debian ni está respaldada por el proyecto Debian."
    print ""
    printf "Generado por `iso/sources-list.sh` a partir de `packages.tsv`: %d paquetes binarios, %d de Debian y %d de Tlania.\n", n, nd, nt
    print ""
    print "## Cómo obtener el código fuente"
    print ""
    print "- **Paquetes de Debian** (`debian`, `debian-security`): el paquete fuente de la versión exacta está en"
    print "  snapshot.debian.org (archivo `.dsc` y sus tarballs) y se puede consultar en sources.debian.org. Con un"
    print "  origen `deb-src` de Debian también sirve `apt-get source <paquete-fuente>=<versión>`."
    printf "- **Paquetes de Tlania** (`tlania`): el paquete fuente (`.dsc` y tarballs) se publica en la misma suite `%s`\n", suite
    printf "  de %s; con la estrofa `deb-src` de `/etc/apt/sources.list.d/tlania.sources` en `Enabled: yes`,\n", base
    print "  `apt-get source <paquete-fuente>=<versión>` lo descarga. El repositorio git de cada componente tiene la"
    printf "  etiqueta `%s`.\n", tag
    print ""
    print "## Paquetes"
    print ""
    print "| Binario | Versión | Paquete fuente | Versión fuente | Origen | Fuente |"
    print "|---|---|---|---|---|---|"
    for (i = 1; i <= n; i++) print row[i]
}' "$comps" "$tsv"
