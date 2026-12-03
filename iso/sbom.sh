#!/bin/bash
# sbom.sh: SBOM SPDX 2.3 en JSON de la lista de paquetes de la ISO.
#
#   sbom.sh <packages.tsv> [output.spdx.json]
#
# Salida por omisión: ./tlania-0.1.0-alpha.3-amd64.spdx.json (nombre del documento = TLANIA_ISO_NAME,
# por omisión tlania-0.1.0-alpha.3-amd64). packages.tsv (lo escribe la compilación de la ISO): una fila por
# paquete binario, separada por tabuladores: name, version, origin (debian | debian-security | tlania),
# sha256 del .deb, paquete fuente, versión de la fuente; las líneas que comienzan con # son comentarios.
#
# trixie no empaqueta ningún generador ni validador de SPDX (solo la biblioteca de Go
# golang-github-spdx-tools-golang-dev y python3-cyclonedx-lib, verificado el 2026-11-21), por lo que este
# script escribe el JSON por sí mismo. Cada campo se verifica primero contra los conjuntos de caracteres de nombre de paquete y
# versión de Debian, de modo que ningún valor necesita escape JSON. Determinista: con
# SOURCE_DATE_EPOCH definido, la misma lista produce los mismos bytes.
set -euo pipefail
die() { echo "sbom.sh: $*" >&2; exit 1; }
[ $# -eq 1 ] || [ $# -eq 2 ] || die "usage: sbom.sh <packages.tsv> [output.spdx.json]"
tsv=$1
name=${TLANIA_ISO_NAME:-tlania-0.1.0-alpha.3-amd64}
out=${2:-$name.spdx.json}
[ -f "$tsv" ] || die "not found: $tsv"
[[ $name =~ ^[A-Za-z0-9._-]+$ ]] || die "invalid TLANIA_ISO_NAME"

if [ -n "${SOURCE_DATE_EPOCH:-}" ]; then
    created=$(date -u -d "@$SOURCE_DATE_EPOCH" +%Y-%m-%dT%H:%M:%SZ)
else
    created=$(date -u +%Y-%m-%dT%H:%M:%SZ)
fi
listsum=$(sha256sum < "$tsv" | cut -d' ' -f1)

awk -F'\t' -v docname="$name" -v created="$created" -v listsum="$listsum" '
function enc(s) { gsub(/%/, "%25", s); gsub(/:/, "%3A", s); gsub(/\+/, "%2B", s); return s }
function fail(m) { printf "sbom.sh: %s:%d: %s\n", FILENAME, FNR, m > "/dev/stderr"; bad = 1; exit 1 }
/^#/ || /^[ \t]*$/ { next }
{
    if (NF != 6) fail("expected 6 tab-separated columns, got " NF)
    if ($1 !~ /^[a-z0-9][a-z0-9+.-]+$/) fail("package name outside the Debian charset: " $1)
    if ($5 !~ /^[a-z0-9][a-z0-9+.-]+$/) fail("source name outside the Debian charset: " $5)
    if ($2 !~ /^[0-9][A-Za-z0-9.+~:-]*$/) fail("invalid version: " $2)
    if ($6 !~ /^[0-9][A-Za-z0-9.+~:-]*$/) fail("invalid source version: " $6)
    if ($3 != "debian" && $3 != "debian-security" && $3 != "tlania") fail("unknown origin: " $3)
    if ($4 !~ /^[0-9a-f]+$/ || length($4) != 64) fail("invalid sha256 for " $1)
    n++; pn[n] = $1; pv[n] = $2; po[n] = $3; ps[n] = $4; sn[n] = $5; sv[n] = $6
}
END {
    if (bad) exit 1
    if (n == 0) { print "sbom.sh: no package rows" > "/dev/stderr"; exit 1 }
    printf "{\n"
    printf "  \"spdxVersion\": \"SPDX-2.3\",\n"
    printf "  \"dataLicense\": \"CC0-1.0\",\n"
    printf "  \"SPDXID\": \"SPDXRef-DOCUMENT\",\n"
    printf "  \"name\": \"%s\",\n", docname
    printf "  \"documentNamespace\": \"https://github.com/tlaniapbx/tlania-distro/spdx/%s-%s\",\n", docname, listsum
    printf "  \"creationInfo\": {\n"
    printf "    \"created\": \"%s\",\n", created
    printf "    \"creators\": [\"Tool: tlania-distro/iso/sbom.sh\", \"Organization: Tlania\"]\n"
    printf "  },\n"
    printf "  \"packages\": [\n"
    for (i = 1; i <= n; i++) {
        id = pn[i]; gsub(/[^A-Za-z0-9.-]/, "-", id); id = "SPDXRef-Package-" i "-" id; ids[i] = id
        tl = (po[i] == "tlania")
        if (tl) { sup = "Organization: Tlania"; loc = "https://tlaniapbx.github.io/tlania-repo/debian"; purl = "pkg:deb/tlania/" pn[i] "@" enc(pv[i]) }
        else { sup = "Organization: Debian"; loc = "https://snapshot.debian.org/package/" sn[i] "/" enc(sv[i]) "/"; purl = "pkg:deb/debian/" pn[i] "@" enc(pv[i]) "?distro=debian-13" }
        printf "    {\n"
        printf "      \"SPDXID\": \"%s\",\n", id
        printf "      \"name\": \"%s\",\n", pn[i]
        printf "      \"versionInfo\": \"%s\",\n", pv[i]
        printf "      \"supplier\": \"%s\",\n", sup
        printf "      \"downloadLocation\": \"%s\",\n", loc
        printf "      \"filesAnalyzed\": false,\n"
        printf "      \"checksums\": [{\"algorithm\": \"SHA256\", \"checksumValue\": \"%s\"}],\n", ps[i]
        printf "      \"sourceInfo\": \"built from source package %s %s\",\n", sn[i], sv[i]
        printf "      \"licenseConcluded\": \"NOASSERTION\",\n"
        printf "      \"licenseDeclared\": \"NOASSERTION\",\n"
        printf "      \"copyrightText\": \"NOASSERTION\",\n"
        printf "      \"comment\": \"origin: %s\",\n", po[i]
        printf "      \"externalRefs\": [{\"referenceCategory\": \"PACKAGE-MANAGER\", \"referenceType\": \"purl\", \"referenceLocator\": \"%s\"}]\n", purl
        printf "    }%s\n", (i < n ? "," : "")
    }
    printf "  ],\n"
    printf "  \"relationships\": [\n"
    for (i = 1; i <= n; i++)
        printf "    {\"spdxElementId\": \"SPDXRef-DOCUMENT\", \"relationshipType\": \"DESCRIBES\", \"relatedSpdxElement\": \"%s\"}%s\n", ids[i], (i < n ? "," : "")
    printf "  ]\n"
    printf "}\n"
}' "$tsv" > "$out.tmp" || { rm -f "$out.tmp"; exit 1; }
mv "$out.tmp" "$out"
echo "sbom.sh: $(grep -c '"SPDXID": "SPDXRef-Package-' "$out") packages -> $out"
