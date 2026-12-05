#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# iso-build.sh: funciones compartidas por iso/build-iso.sh y sus pruebas. Se carga con source; nunca se ejecuta.
#
# Toda función de este archivo es shell puro + coreutils + gpgv/gpg + python3, de modo que las pruebas
# pueden ejecutarla en la imagen tlania/deb-build:13 sin red, sin docker y sin root.

# Llave de firma de Debian CD, "Debian CD signing key <debian-cd@lists.debian.org>", rsa4096
# 2011-01-05. Confirmada el 2026-11-21 contra https://www.debian.org/CD/verify (la llave que
# firma SHA512SUMS de las versiones vigentes; la llave de 2009 1046 0DAD ... no se usa para 13.x).
# shellcheck disable=SC2034 # constantes para los scripts que cargan este archivo con source
DEBIAN_CD_FPR=DF9B9C49EAA9298432589D76DA87E80D6294BE9B
# Llave del archivo de Tlania (primaria, solo certifica; subllave de firma F6122142 67D887A1 4FCB03FA
# 8FB57350 DD0CF4F7), resultado de la verificación de llaves. Mismo valor que las pruebas de tlania-release.
TLANIA_KEY_FPR=A6D248297AB2E6CEE70A5C5E755FC7779BC99E1A
# su subllave de firma de versiones: la única llave con la que build-iso.sh firma fuera del modo lab
TLANIA_SUBKEY=F612214267D887A14FCB03FA8FB57350DD0CF4F7

# Estructura de los pools: dos repositorios con distinto Origin, entregados como archivos tar opacos
# (el apt-cdrom de d-i recorre todo el medio y falla con árboles dists/ firmados).
# shellcheck disable=SC2034
POOL_TLANIA_SUITE=tlania-13-testing
# shellcheck disable=SC2034
POOL_TLANIA_ORIGIN=Tlania
# shellcheck disable=SC2034
POOL_DEBIAN_SUITE=trixie-tlania-iso
# shellcheck disable=SC2034
POOL_DEBIAN_ORIGIN=Tlania-ISO-Debian

# Archivo de Debian del cierre de paquetes. Una compilación de versión lee trixie y trixie-security de
# snapshot.debian.org en una sola marca de tiempo (build-iso.sh --snapshot), de modo que las mismas entradas
# resuelven los mismos archivos en cualquier día posterior; el deb.debian.org en vivo es solo para compilaciones
# de desarrollo (--no-snapshot-dev) y para compilaciones de laboratorio. TLANIA_DEBIAN_SNAPSHOT es el snapshot de la
# versión en preparación: la etiqueta rc lo congela, la compilación de versión lo recibe como --snapshot y la
# etapa 8 de from-zero compila con él. 20261123T160000Z (verificado 2026-11-23): trixie Version 13.8, Release
# Date Sat, 21 Nov 2026 09:15:44 UTC; trixie-security Date Mon, 23 Nov 2026 14:12:46 UTC (kernel
# 6.12.118, krb5 +deb13u2). Debe ser posterior a la versión puntual del --netinst (la verificación
# correspondiente rechaza un pool más antiguo) y posterior a toda actualización de seguridad que la ISO deba incluir.
# shellcheck disable=SC2034
TLANIA_DEBIAN_SNAPSHOT=20261123T160000Z

die()  { printf 'build-iso: ERROR: %s\n' "$*" >&2; exit 1; }
step() { printf '\n[%s] == %s\n' "$(date -u +%H:%M:%S)" "$*"; }
note() { printf 'build-iso: %s\n' "$*"; }

# primary_fpr KEYRING: huella de la primera llave primaria en un llavero binario o con armadura.
primary_fpr() {
    gpg --batch --no-default-keyring --with-colons --show-keys "$1" 2>/dev/null |
        awk -F: '$1 == "pub" {p = 1; next} p && $1 == "fpr" {print $10; exit}'
}

# verify_netinst KEYRING PINNED_FPR SUMS SIG ISO
# Primero la firma: SUMS debe llevar un VALIDSIG cuya llave primaria sea PINNED_FPR; solo entonces se lee la
# línea de basename(ISO) en SUMS y se compara con el sha512 de la propia ISO.
verify_netinst() {
    local keyring=$1 pinned=$2 sums=$3 sig=$4 iso=$5 status name want got n
    for f in "$keyring" "$sums" "$sig" "$iso"; do [ -r "$f" ] || die "input not readable: $f"; done
    status=$(gpgv --status-fd 1 --keyring "$keyring" "$sig" "$sums" 2>/dev/null) ||
        die "SHA512SUMS signature does not verify with the Debian CD key ($sig)"
    # VALIDSIG <sig-key-fpr> <date> <ts> <exp> <ver> <res> <pk-algo> <hash> <class> <primary-fpr>
    if ! printf '%s\n' "$status" | awk -v p="$pinned" '
            $1 == "[GNUPG:]" && $2 == "VALIDSIG" && ($NF == p || $3 == p) {ok = 1} END {exit !ok}'; then
        die "SHA512SUMS is not signed by the pinned Debian CD key $pinned"
    fi
    name=$(basename "$iso")
    n=$(awk -v n="$name" '$2 == n || $2 == "*" n' "$sums" | wc -l)
    [ "$n" -eq 1 ] || die "$name: expected one line in the signed SHA512SUMS, found $n"
    want=$(awk -v n="$name" '$2 == n || $2 == "*" n {print $1}' "$sums")
    [[ $want =~ ^[0-9a-f]{128}$ ]] || die "$name: malformed sha512 in SHA512SUMS"
    got=$(sha512sum < "$iso" | cut -d' ' -f1)
    [ "$got" = "$want" ] || die "$name: sha512 mismatch (signed $want, file $got)"
    note "netinst verified: $name sha512 $got (signed by $pinned)"
}

# keyring_from_deb DEB OUT: extrae /usr/share/keyrings/tlania-archive-keyring.pgp del paquete
# tlania-archive-keyring y verifica su huella primaria contra la fijada.
keyring_from_deb() {
    local deb=$1 out=$2 x fpr
    x=$(mktemp -d)
    dpkg-deb -x "$deb" "$x" || { rm -rf "$x"; die "cannot unpack $deb"; }
    [ -s "$x/usr/share/keyrings/tlania-archive-keyring.pgp" ] ||
        { rm -rf "$x"; die "$deb has no /usr/share/keyrings/tlania-archive-keyring.pgp"; }
    cp "$x/usr/share/keyrings/tlania-archive-keyring.pgp" "$out"
    rm -rf "$x"
    fpr=$(primary_fpr "$out")
    [ "$fpr" = "$TLANIA_KEY_FPR" ] ||
        die "tlania-archive-keyring holds key '$fpr', pinned $TLANIA_KEY_FPR"
    note "Tlania keyring verified: primary $fpr"
}

# --- Archivo de Debian: snapshot.debian.org o el espejo en vivo ---------------------------------

# snapshot_check STAMP [NOW]: termina con error salvo que STAMP sea una marca de tiempo de snapshot.debian.org
# (YYYYMMDDTHHMMSSZ) de una hora UTC real no posterior a NOW (segundos epoch, por omisión ahora). Una marca
# posterior se rechaza: snapshot.debian.org sirve el snapshot más reciente anterior a ella y, mientras esa hora
# no haya pasado, siguen apareciendo snapshots más nuevos, así que el cierre aún se movería.
snapshot_check() {
    local s=$1 now=${2:-$(date -u +%s)} t
    [[ $s =~ ^[0-9]{8}T[0-9]{6}Z$ ]] || die "--snapshot must look like 20261121T000000Z (got '$s')"
    if ! t=$(date -u -d "${s:0:4}-${s:4:2}-${s:6:2} ${s:9:2}:${s:11:2}:${s:13:2}" +%s 2>/dev/null) ||
            [ "$(date -u -d "@$t" +%Y%m%dT%H%M%SZ)" != "$s" ]; then
        die "--snapshot $s is not a valid UTC time"
    fi
    [ "$t" -le "$now" ] ||
        die "--snapshot $s is in the future: snapshot.debian.org would serve whatever is newest until then, the closure would still move"
}

# debian_archive STAMP [PIN]: de dónde provienen los paquetes de Debian, en una línea (build.log,
# packages.tsv, SOURCES.md, SBOM). Un STAMP vacío es el espejo en vivo; un PIN (que solo entrega una compilación
# con --snapshot-dev-override) marca un STAMP distinto del pin de la rc como compilación que no es de versión.
debian_archive() {
    if [ -z "$1" ]; then echo "deb.debian.org live mirror, no snapshot (development build, not reproducible)"
    elif [ -n "${2:-}" ] && [ "$2" != "$1" ]; then
        echo "snapshot.debian.org $1, differs from the rc pin $2: development build, not a release build"
    else echo "snapshot.debian.org $1"; fi
}

# debian_uri ARCHIVE STAMP: URI base de ARCHIVE (debian | debian-security) en STAMP, o el espejo en vivo.
debian_uri() {
    if [ -n "$2" ]; then echo "https://snapshot.debian.org/archive/$1/$2"
    else echo "http://deb.debian.org/$1"; fi
}

# debian_sources STAMP: fuentes deb822 de trixie + trixie-security (main, non-free-firmware),
# confiadas únicamente a través del llavero del archivo de Debian. Con snapshot, Check-Valid-Until: no se fija únicamente en
# trixie-security: su Release caduca 7 días después de su Date, por lo que un snapshot más antiguo está
# caducado; el Release de trixie no tiene Valid-Until (listas verificadas el 2026-11-23). La firma
# se sigue verificando.
debian_sources() {
    local extra=''
    [ -z "$1" ] || extra=$'\nCheck-Valid-Until: no'
    printf 'Types: deb\nURIs: %s\nSuites: trixie\nComponents: main non-free-firmware\nSigned-By: /usr/share/keyrings/debian-archive-keyring.pgp\n\n' \
        "$(debian_uri debian "$1")"
    printf 'Types: deb\nURIs: %s\nSuites: trixie-security\nComponents: main non-free-firmware\nSigned-By: /usr/share/keyrings/debian-archive-keyring.pgp%s\n' \
        "$(debian_uri debian-security "$1")" "$extra"
}

# sources_archive_note SOURCES_MD STAMP [PIN]: inserta la sección "Archivo de Debian" (SOURCES.md está en
# español) antes de "## Paquetes": el snapshot del que se tomaron las filas de Debian, o el espejo en vivo.
sources_archive_note() {
    local f=$1 text
    if [ -n "$2" ]; then
        text="Los paquetes de Debian de esta ISO salen de snapshot.debian.org en la marca de tiempo \`$2\`: <https://snapshot.debian.org/archive/debian/$2/> (suite \`trixie\`) y <https://snapshot.debian.org/archive/debian-security/$2/> (suite \`trixie-security\`)."
        if [ -n "${3:-}" ] && [ "$3" != "$2" ]; then
            text="$text Esa marca difiere de la marca fijada de la rc \`$3\`: construcción de desarrollo, no es una versión publicable."
        fi
    else
        text="Los paquetes de Debian de esta ISO salen del espejo deb.debian.org en vivo, sin snapshot: construcción de desarrollo, no reproducible."
    fi
    [ "$(grep -c '^## Paquetes$' "$f")" -eq 1 ] || die "$f: expected one '## Paquetes' heading"
    awk -v t="$text" '$0 == "## Paquetes" {print "## Archivo de Debian"; print ""; print t; print ""} {print}' \
        "$f" > "$f.new" && mv "$f.new" "$f"
}

# sbom_archive_note SPDX_JSON STAMP [PIN]: creationInfo.comment que nombra el archivo de Debian (iso/sbom.sh
# escribe una línea "created"; el comentario va justo después). STAMP lo verifica snapshot_check,
# de modo que el valor no necesita escape JSON.
sbom_archive_note() {
    local f=$1 c
    c="Debian packages: $(debian_archive "$2" "${3:-}")"
    [ -z "$2" ] || c="$c, https://snapshot.debian.org/archive/debian/$2/ (trixie) and https://snapshot.debian.org/archive/debian-security/$2/ (trixie-security)"
    [ "$(grep -c '^    "created": ' "$f")" -eq 1 ] || die "$f: expected one creationInfo.created line"
    awk -v c="$c" '{print} /^    "created": / {printf "    \"comment\": \"%s\",\n", c}' "$f" > "$f.new" &&
        mv "$f.new" "$f"
}

# --- modo lab (build-iso.sh --lab-key KEYRING, etapa 8) ---------------------------------------
# Una ejecución from-zero de laboratorio firma su repositorio con una llave desechable creada en el constructor (etapa 6 de
# lab/from-zero.sh). Solo para esa compilación, build-iso.sh firma con la subllave de esa llave en lugar de
# la TLANIA_SUBKEY fijada, incluye ese llavero en el disco en lugar del fijado y marca
# la ISO como LAB ONLY (id de volumen, nombre de archivo, /LAB-ONLY.txt). Los pines anteriores nunca cambian.
# shellcheck disable=SC2034
LAB_VOLID=TLANIA-LAB-ONLY-AMD64
# El llavero público del archivo de Tlania (el /usr/share/keyrings/tlania-archive-keyring.pgp de
# tlania-archive-keyring 0.1.0~alpha3, sha256 f2ec378c...1b73b34e; un solo UID tlaniapbx): primaria TLANIA_KEY_FPR,
# subllave TLANIA_SUBKEY. lab_key_load lee de él los keygrips de versión (falla cerrado cuando sus
# huellas no son los pines), de modo que también se rechaza material de llave de versión
# reenlazado bajo una nueva huella.
TLANIA_RELEASE_KEYRING=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/tlania-archive-keyring.pgp
LAB_MAX_DAYS=31

# lab_key_load KEYRING: acepta KEYRING (llavero público binario o con armadura) solo cuando es una llave
# de laboratorio: exactamente una llave primaria; ninguna llave primaria ni subllave cuya huella sea una de las
# de versión fijadas (TLANIA_KEY_FPR, TLANIA_SUBKEY) o cuyo keygrip (el material de la llave, sea cual sea la hora de
# creación) sea una de las llaves de TLANIA_RELEASE_KEYRING: una llave de laboratorio ligada a material de llave de versión se
# rechaza;
# cada uid lleva "LAB ONLY" y exactamente una dirección de correo <...>, en el dominio reservado .invalid;
# la llave primaria caduca dentro de
# LAB_MAX_DAYS días y no ha caducado; exactamente una subllave de firma utilizable. Define LAB_KEY_FPR
# y LAB_SUBKEY_FPR; termina con error en cualquier otro caso. gpg se ejecuta en un directorio temporal (no se toca ninguna base de confianza).
lab_key_load() {
    local kr=$1 h cols rel res grips
    if [ ! -r "$kr" ] || [ ! -s "$kr" ]; then die "lab keyring not readable: $kr"; fi
    [ -s "$TLANIA_RELEASE_KEYRING" ] || die "release keyring missing: $TLANIA_RELEASE_KEYRING"
    h=$(mktemp -d)
    cols=$(gpg --homedir "$h" --batch --no-default-keyring --with-colons --with-keygrip \
        --fixed-list-mode --show-keys "$kr" 2>/dev/null)
    rel=$(gpg --homedir "$h" --batch --no-default-keyring --with-colons --with-keygrip \
        --fixed-list-mode --show-keys "$TLANIA_RELEASE_KEYRING" 2>/dev/null)
    gpgconf --homedir "$h" --kill all 2>/dev/null || true
    rm -rf "$h"
    # la llave de versión debe ser la fijada (primaria + subllave); de lo contrario no se confía en nada
    if ! printf '%s\n' "$rel" | awk -F: -v p="$TLANIA_KEY_FPR" '$1 == "pub" {c = 1; next} c && $1 == "fpr" {ok = $10 == p; exit} END {exit !ok}' ||
        ! printf '%s\n' "$rel" | grep -q "^fpr:*:$TLANIA_SUBKEY:"; then
        die "release keyring $TLANIA_RELEASE_KEYRING does not hold the pinned $TLANIA_KEY_FPR / $TLANIA_SUBKEY"
    fi
    grips=$(printf '%s\n' "$rel" | awk -F: '$1 == "grp" {printf "%s ", $10}')
    [ -n "$grips" ] || die "no keygrip in the release keyring $TLANIA_RELEASE_KEYRING"
    res=$(printf '%s\n' "$cols" | awk -F: -v now="$(date +%s)" -v max=$((LAB_MAX_DAYS * 86400)) \
            -v pin="$TLANIA_KEY_FPR" -v pinsub="$TLANIA_SUBKEY" -v grips="$grips" '
        BEGIN {n = split(grips, g, " "); for (i = 1; i <= n; i++) relgrip[g[i]] = 1}
        $1 == "grp" {if ($10 in relgrip) pgrip = $10; next}
        $1 == "pub" {npub++; cur = "pub"; pexp = $7; next}
        $1 == "sub" {cur = "sub"; scap = $12; sexp = $7; sval = $2; next}
        $1 == "fpr" {
            if ($10 == pin || $10 == pinsub) pinned = $10
            if (cur == "pub" && pf == "") pf = $10
            else if (cur == "sub" && scap ~ /s/ && sval !~ /[rei]/ && (sexp == "" || sexp > now)) {nsig++; sf = $10}
            cur = ""; next
        }
        $1 == "uid" {nuid++; if ($10 !~ /LAB ONLY/ || $10 !~ /^[^<>]*<[^<>@ ]+@[^<>@ ]+\.invalid>$/) baduid = $10}
        END {
            if (npub != 1) {print "ERR the lab keyring must hold exactly one key (found " npub + 0 ")"; exit}
            if (pinned != "") {print "ERR the lab keyring holds the pinned release key " pinned; exit}
            if (pgrip != "") {print "ERR the lab keyring holds release key material (keygrip " pgrip ")"; exit}
            if (nuid == 0) {print "ERR the lab key has no uid"; exit}
            if (baduid != "") {print "ERR uid \"" baduid "\" is not marked LAB ONLY with exactly one address, in .invalid"; exit}
            if (pexp == "") {print "ERR the lab key never expires (a lab key expires within " max / 86400 " days)"; exit}
            if (pexp <= now) {print "ERR the lab key has expired"; exit}
            if (pexp - now > max) {print "ERR the lab key expires in more than " max / 86400 " days"; exit}
            if (nsig != 1) {print "ERR the lab key needs exactly one usable signing subkey (found " nsig + 0 ")"; exit}
            print "OK " pf " " sf
        }')
    case $res in
        OK\ *) read -r _ LAB_KEY_FPR LAB_SUBKEY_FPR <<< "$res" ;;
        ERR\ *) die "--lab-key $kr: ${res#ERR }" ;;
        *) die "--lab-key $kr: not an OpenPGP keyring" ;;
    esac
}

# lab_keyring_install KEYRING OUT: el llavero de laboratorio como llavero binario (gpgv necesita uno).
lab_keyring_install() {
    if head -c 64 "$1" | grep -q -- '-----BEGIN PGP'; then
        gpg --batch --yes --dearmor -o "$2" "$1" || die "cannot dearmor $1"
    else
        cp "$1" "$2"
    fi
}

# Nombres de las salidas de laboratorio en --out (nunca los nombres de versión SHA256SUMS, packages.tsv, ...)
# shellcheck disable=SC2034
LAB_OUT_PREFIX=lab-only-
# Artefactos de versión con los que una compilación de laboratorio se niega a compartir un --out, y a la inversa.
RELEASE_OUT_FILES="SHA256SUMS SHA256SUMS.asc packages.tsv netinst-packages.tsv SOURCES.md tlania-archive-keyring.asc"
LAB_OUT_FILES="LAB-ONLY.txt lab-only-SHA256SUMS lab-only-SHA256SUMS.asc lab-only-packages.tsv lab-only-netinst-packages.tsv lab-only-SOURCES.md tlania-lab-keyring.asc"

# out_dir_check OUT MODE: el modo lab rechaza un OUT que contenga artefactos de versión (una ISO de versión o un
# nombre de RELEASE_OUT_FILES); el modo release rechaza uno que contenga artefactos de laboratorio.
out_dir_check() {
    local out=$1 f
    [ -d "$out" ] || return 0
    if [ "$2" = lab ]; then
        for f in $RELEASE_OUT_FILES; do
            [ ! -e "$out/$f" ] || die "--out $out holds the release artifact $f; a lab build needs its own --out"
        done
        for f in "$out"/tlania-*-amd64.iso; do
            [ -e "$f" ] || continue
            case $f in *-lab-only-amd64.iso) ;; *) die "--out $out holds the release ISO $(basename "$f"); a lab build needs its own --out" ;; esac
        done
    else
        for f in $LAB_OUT_FILES; do
            [ ! -e "$out/$f" ] || die "--out $out holds the lab artifact $f; a release build needs its own --out"
        done
        for f in "$out"/tlania-*-lab-only-amd64.iso; do
            [ ! -e "$f" ] || die "--out $out holds the lab ISO $(basename "$f"); a release build needs its own --out"
        done
    fi
}

# lab_iso_name NAME: tlania-<v>-amd64.iso -> tlania-<v>-lab-only-amd64.iso
lab_iso_name() { echo "${1%-amd64.iso}-lab-only-amd64.iso"; }

# lab_marker_text KEY_FPR SUBKEY_FPR: /LAB-ONLY.txt de una ISO de laboratorio (también se deja junto a ella).
lab_marker_text() {
    cat <<EOF
TLANIA LAB ONLY - NOT FOR DISTRIBUTION

This ISO was built by iso/build-iso.sh --lab-key for a from-zero lab run (T19.1b). Its package
pools and SHA256SUMS are signed with a throwaway lab-only key, not with the Tlania archive key,
and the keyring on the disc is that lab key:
  lab key:         $1
  signing subkey:  $2
Install it only on lab VMs. Never publish it, upload it outside the lab or hand it to users.
EOF
}

# deb_field DEB FIELD
deb_field() { dpkg-deb -f "$1" "$2" 2>/dev/null; }

# product_version DEBVER: la versión del producto de una versión Debian de tlania-release, la
# grafía de las etiquetas de versión (TAG_RE en .github/workflows/release.yml): 0.1.0~alpha3 ->
# 0.1.0-alpha.3, ~betaN -> -beta.N, ~rcN -> -rcN; se descarta una época. Un "+N" final es una
# revisión de empaquetado de la misma versión del producto (0.1.0~alpha3+1 -> 0.1.0-alpha.3): el pool de apt
# es de solo anexar, así que un paquete corregido necesita una nueva versión Debian. Cualquier otra forma termina con error.
product_version() {
    local v=${1#*:}
    [[ $1 == *:* ]] || v=$1
    [[ $v =~ ^([0-9]+\.[0-9]+\.[0-9]+)(~(alpha|beta)([0-9]+))?(~rc([0-9]+))?(\+[0-9]+)?$ ]] ||
        die "tlania-release version '$1' is not x.y.z[~alphaN|~betaN][~rcN][+N]"
    v=${BASH_REMATCH[1]}
    [ -z "${BASH_REMATCH[2]}" ] || v+="-${BASH_REMATCH[3]}.${BASH_REMATCH[4]}"
    [ -z "${BASH_REMATCH[5]}" ] || v+="-rc${BASH_REMATCH[6]}"
    echo "$v"
}

# product_volid VERSION: la etiqueta de volumen de la ISO de versión a partir de la versión del producto
# (product_version): 0.1.0-beta.1 -> TLANIA-0-1-0-BETA-1-AMD64. ISO 9660 admite a lo más 32 caracteres;
# una etiqueta más larga termina con error. La ISO de laboratorio usa LAB_VOLID.
product_volid() {
    local v=${1^^}
    v=TLANIA-${v//./-}-AMD64
    [[ $v =~ ^[A-Z0-9_-]{1,32}$ ]] || die "volume id '$v' (product version '$1') is not 1-32 chars of [A-Z0-9_-]"
    echo "$v"
}

# product_title VERSION: el título de los menús de arranque: 0.1.0-beta.1 -> "Tlania PBX 0.1.0 beta.1",
# 0.1.0-beta.1-rc2 -> "Tlania PBX 0.1.0 beta.1 rc2" (la misma forma que /etc/tlania-release de tlania-release).
product_title() { echo "Tlania PBX ${1//-/ }"; }

# render_boot_menu SRC DEST TITLE: DEST = la plantilla SRC (iso/preseed/boot/) con @PRODUCT_TITLE@ = TITLE.
# TITLE solo admite [A-Za-z0-9. ]; un marcador @...@ que quede sin reemplazar termina con error.
render_boot_menu() {
    [[ $3 =~ ^[A-Za-z0-9.\ ]+$ ]] || die "boot menu title '$3' is not [A-Za-z0-9. ]"
    grep -q '@PRODUCT_TITLE@' "$1" || die "$1 has no @PRODUCT_TITLE@"
    sed "s/@PRODUCT_TITLE@/$3/g" "$1" > "$2"
    ! grep -n '@[A-Z_]*@' "$2" || die "$2 keeps a placeholder"
}

# product_names DIR: PRODUCT_VERSION, ISO_NAME, DEFAULT_TAG, PRODUCT_VOLID y PRODUCT_TITLE del único paquete
# tlania-release entre los archivos .deb de DIR (su nombre de archivo: name_version_arch.deb de dpkg, o el de apt
# con la época como %3a), de modo que no se necesita dpkg-deb en el host.
product_names() {
    local f files=() v
    for f in "$1"/tlania-release_*_all.deb; do [ -e "$f" ] && files+=("$f"); done
    [ "${#files[@]}" -eq 1 ] ||
        die "expected exactly one tlania-release_*_all.deb in $1, found ${#files[@]}"
    v=${files[0]##*/tlania-release_}
    v=${v%_all.deb}
    v=${v//%3a/:}
    v=${v//%3A/:}
    PRODUCT_VERSION=$(product_version "$v") || exit 1
    # shellcheck disable=SC2034 # usado por los scripts que cargan este archivo con source
    ISO_NAME=tlania-$PRODUCT_VERSION-amd64.iso DEFAULT_TAG=v$PRODUCT_VERSION
    PRODUCT_VOLID=$(product_volid "$PRODUCT_VERSION") || exit 1
    PRODUCT_TITLE=$(product_title "$PRODUCT_VERSION")
}

# deb_row ORIGIN DEB: una fila de packages.tsv (6 columnas, véase iso/sbom.sh) para un archivo .deb.
deb_row() {
    local origin=$1 deb=$2 name ver src srcver sum
    name=$(deb_field "$deb" Package) ver=$(deb_field "$deb" Version) src=$(deb_field "$deb" Source)
    # shellcheck disable=SC2015  # C debe ejecutarse cuando falle cualquiera de las dos pruebas
    [ -n "$name" ] && [ -n "$ver" ] || die "not a .deb: $deb"
    srcver=$ver
    if [ -z "$src" ]; then src=$name
    elif [[ $src =~ ^([^ ]+)\ \((.+)\)$ ]]; then src=${BASH_REMATCH[1]} srcver=${BASH_REMATCH[2]}
    fi
    sum=$(sha256sum < "$deb" | cut -d' ' -f1)
    printf '%s\t%s\t%s\t%s\t%s\t%s\n' "$name" "$ver" "$origin" "$sum" "$src" "$srcver"
}

# sha256_index PACKAGES...: "name_version_arch.deb<TAB>sha256" para cada estrofa de los archivos
# Packages dados (nombre de archivo de apt: los dos puntos de la época escritos como %3a).
sha256_index() {
    awk 'BEGIN {RS = ""; FS = "\n"}
         {p = v = a = h = ""
          for (i = 1; i <= NF; i++) {
              if ($i ~ /^Package: /) p = substr($i, 10)
              else if ($i ~ /^Version: /) v = substr($i, 10)
              else if ($i ~ /^Architecture: /) a = substr($i, 15)
              else if ($i ~ /^SHA256: /) h = substr($i, 9)
          }
          gsub(/:/, "%3a", v)
          if (p != "" && h != "") print p "_" v "_" a ".deb\t" h}' "$@"
}

# check_closure URIS INDEX DEBIAN_URI SECURITY_URI TLANIA_URI DIR
# URIS es la salida de apt-get --print-uris ('URI' archivo tamaño hash); INDEX es sha256_index de los
# archivos Packages que apt verificó (Debian: mediante el InRelease firmado). Toda URI debe comenzar
# con una de las tres URI de origen (de lo contrario: tercer origen, la compilación termina con error nombrando el paquete),
# todo archivo debe estar en DIR con el sha256 del índice. Imprime "origin<TAB>file" por entrada.
check_closure() {
    local uris=$1 idx=$2 deb_uri=$3 sec_uri=$4 tl_uri=$5 dir=$6 uri file size hash origin want got
    while read -r uri file size hash; do
        uri=${uri#\'} uri=${uri%\'}
        case $uri in
            "$sec_uri"/*) origin=debian-security ;;
            "$deb_uri"/*) origin=debian ;;
            "$tl_uri"/*)  origin=tlania ;;
            *) die "package $file comes from a third origin: $uri" ;;
        esac
        # apt no imprime ningún hash para un índice sin campos MD5Sum (trixie-security, observado
        # 2026-11-22); el hash que cuenta es el SHA256 del índice firmado, verificado abajo
        [[ $size =~ ^[0-9]+$ ]] || die "malformed --print-uris line for $file"
        : "${hash:=}"
        want=$(awk -F'\t' -v f="$file" '$1 == f {print $2; exit}' "$idx")
        [[ $want =~ ^[0-9a-f]{64}$ ]] || die "no SHA256 in the signed index for $file"
        [ -f "$dir/$file" ] || die "package $file missing from the downloaded closure"
        got=$(sha256sum < "$dir/$file" | cut -d' ' -f1)
        [ "$got" = "$want" ] || die "package $file: sha256 $got differs from the signed index $want"
        printf '%s\t%s\n' "$origin" "$file"
    done < <(grep "^'" "$uris")
}

# write_cpio_newc OUT.gz ROOTDIR: cpio newc comprimido con gzip de ROOTDIR (archivos propiedad de 0:0), para el
# initrd adicional que lleva el preseed. Se usa python3 porque la imagen de compilación no tiene cpio.
write_cpio_newc() {
    python3 -I - "$1" "$2" <<'PY'
import gzip, os, stat, sys
out, root = sys.argv[1], sys.argv[2]
entries = []
for d, dirs, files in os.walk(root):
    dirs.sort()
    for n in sorted(dirs) + sorted(files):
        entries.append(os.path.join(d, n))
ino = 1000
def hdr(name, mode, size, nlink):
    global ino
    ino += 1
    name_b = name.encode() + b"\0"
    h = b"070701" + b"".join(b"%08X" % v for v in (
        ino, mode, 0, 0, nlink, 0, size, 0, 0, 0, 0, len(name_b), 0))
    h += name_b
    h += b"\0" * ((4 - len(h) % 4) % 4)
    return h
def pad(b):
    return b + b"\0" * ((4 - len(b) % 4) % 4)
with gzip.GzipFile(out, "wb", 9, mtime=0) as z:
    for p in entries:
        rel = os.path.relpath(p, root)
        st = os.lstat(p)
        if stat.S_ISDIR(st.st_mode):
            z.write(hdr(rel, stat.S_IFDIR | 0o755, 0, 2))
        else:
            data = open(p, "rb").read()
            mode = stat.S_IFREG | (0o755 if st.st_mode & 0o100 else 0o644)
            z.write(hdr(rel, mode, len(data), 1))
            z.write(pad(data))
    z.write(hdr("TRAILER!!!", 0, 0, 1))
PY
}

# md5sum_update ORIG_MD5 STAGE OUT: md5sum.txt del árbol final en el formato
# "hash  ./path" de la netinst (lo que lee el cdrom-checker de d-i). STAGE contiene cada archivo que el remaster
# agrega o reemplaza, en su ruta de la ISO; todos los demás archivos son bytes propios de la netinst, así que sus
# líneas se conservan. Las exclusiones de Debian se mantienen (isolinux/, los enlaces de firmware/,
# .disk/mkisofs, el propio md5sum.txt): un archivo preparado bajo isolinux/ tampoco recibe línea.
md5sum_update() {
    local orig=$1 stage=$2 out=$3 staged
    staged=$(mktemp)
    (cd "$stage" && find . -type f ! -path './isolinux/*' ! -path ./md5sum.txt -printf '%p\0' |
        LC_ALL=C sort -z | xargs -0 -r md5sum) > "$staged"
    awk 'NR == FNR {sum[$2] = $1; next}
         ($2 in sum) {print sum[$2] "  " $2; seen[$2] = 1; next}
         {print}
         END {fflush(); c = "LC_ALL=C sort -k2"
              for (p in sum) if (!(p in seen)) print sum[p] "  " p | c
              close(c)}' \
        "$staged" "$orig" > "$out"
    rm -f "$staged"
}

# apt_root_init R: un árbol de estado de apt sin privilegios bajo R (sin chroot, sin root): dpkg status
# vacío, listas, cachés y fuentes propios. Los llamadores usan: APT_CONFIG=R/apt.conf apt-get ...
apt_root_init() {
    local r=$1
    rm -rf "$r"
    mkdir -p "$r/etc/apt/sources.list.d" "$r/etc/apt/preferences.d" "$r/etc/apt/apt.conf.d" \
        "$r/etc/apt/trusted.gpg.d" "$r/var/lib/apt/lists/partial" \
        "$r/var/cache/apt/archives/partial" "$r/var/lib/dpkg" "$r/var/log/apt"
    : > "$r/var/lib/dpkg/status"
    cat > "$r/apt.conf" <<CONF
Dir::State "$r/var/lib/apt";
Dir::State::status "$r/var/lib/dpkg/status";
Dir::Cache "$r/var/cache/apt";
Dir::Etc "$r/etc/apt";
Dir::Log "$r/var/log/apt";
APT::Architecture "amd64";
APT::Architectures { "amd64"; };
// d-i keeps apt's default (base-installer/install-recommends true): the closure must too.
APT::Install-Recommends "true";
Acquire::Languages "none";
Debug::NoLocking "true";
CONF
}

# resolve_set R OUT PKG...: apt-get --print-uris install de PKG... contra un sistema vacío;
# agrega las líneas URI a OUT. Un paquete que apt no encuentra hace que la compilación termine con error nombrándolo.
resolve_set() {
    local r=$1 out=$2 log missing
    shift 2
    log=$(mktemp)
    if ! LC_ALL=C LANGUAGE='' APT_CONFIG=$r/apt.conf apt-get -qq -y --print-uris install "$@" > "$log.uris" 2> "$log"; then
        missing=$(sed -nE "s/^E: (Unable to locate package |Package '?)([^ ']+).*/\2/p; s/^E: Package '([^']+)' has no installation candidate/\1/p" "$log" | sort -u | tr '\n' ' ')
        sed 's/^/  apt: /' "$log" >&2
        rm -f "$log" "$log.uris"
        if [ -n "$missing" ]; then die "package(s) not available to the closure: $missing"; fi
        die "apt cannot resolve the closure (see apt messages above)"
    fi
    cat "$log.uris" >> "$out"
    rm -f "$log" "$log.uris"
}

# priority_packages R: nombres de todo paquete amd64/all con Priority required, important o
# standard en las listas de Debian de R = lo que instalan la variante predeterminada de debootstrap más la
# tarea "standard" de tasksel en un sistema d-i.
priority_packages() {
    local f
    for f in "$1"/var/lib/apt/lists/*debian*_dists_trixie_main_binary-amd64_Packages; do
        [ -f "$f" ] || continue
        awk 'BEGIN {RS = ""; FS = "\n"}
             {p = ""; pr = ""
              for (i = 1; i <= NF; i++) {
                  if ($i ~ /^Package: /) p = substr($i, 10)
                  else if ($i ~ /^Priority: /) pr = substr($i, 11)
              }
              if (pr == "required" || pr == "important" || pr == "standard") print p}' "$f"
    done | LC_ALL=C sort -u
}

# list_names FILE...: nombres de paquetes de los archivos iso/packages/*.list (sin comentarios ni líneas en blanco).
list_names() { sed -e 's/#.*//' -e 's/[[:space:]]//g' "$@" | grep -v '^$'; }

# drop_excluded DIR LIST: borra de DIR los .deb cuyo campo Package nombra LIST (iso/lists/excluded-tlania.list):
# paquetes que el repositorio APT publica pero la ISO no lleva. Nombra en la salida cada uno que deja fuera.
drop_excluded() {
    local f n names
    names=" $(list_names "$2" | tr '\n' ' ') "
    for f in "$1"/*.deb; do
        [ -e "$f" ] || continue
        n=$(deb_field "$f" Package)
        [[ $names == *" $n "* ]] || continue
        rm -f "$f"
        note "not on the ISO (iso/lists/excluded-tlania.list): $n ($(basename "$f"))"
    done
}

# --- los paquetes propios de la netinst y la actualización del sistema base ---------------------
# d-i instala el sistema base desde la netinst (debootstrap, el kernel), no desde los pools:
# esos paquetes conservan las versiones de la netinst a menos que la instalación los actualice. La
# lista de paquetes binarios de la netinst se guarda junto a packages.tsv (netinst-packages.tsv): un
# name=version instalado es una fila de packages.tsv o de esa lista (lab/qemu-iso-install.sh lo verifica
# con iso/lib/inventory-check.sh). pkgsel/upgrade safe-upgrade (iso/preseed/preseed.cfg)
# actualiza todo paquete base que los pools llevan en una versión más nueva; upgrade_check demuestra en el momento de
# la compilación que los pools lo permiten.

# packages_rows FILE...: "name<TAB>version<TAB>architecture" para cada estrofa de los índices
# Packages dados (comprimidos con gzip cuando el nombre termina en .gz), ordenados, sin duplicados.
packages_rows() {
    local f
    for f in "$@"; do
        case $f in *.gz) gzip -dc "$f" ;; *) cat "$f" ;; esac
        echo
    done | awk 'BEGIN {RS = ""; FS = "\n"}
        {p = v = a = ""
         for (i = 1; i <= NF; i++) {
             if ($i ~ /^Package: /) p = substr($i, 10)
             else if ($i ~ /^Version: /) v = substr($i, 10)
             else if ($i ~ /^Architecture: /) a = substr($i, 15)
         }
         if (p != "" && v != "") print p "\t" v "\t" a}' | LC_ALL=C sort -u
}

# netinst_indexes DIR: los índices Packages binarios de un árbol netinst extraído en DIR
# (DIR/dists/<suite>/<component>/binary-<arch>/Packages.gz); los udebs propios del instalador
# (debian-installer/) nunca llegan al sistema instalado.
netinst_indexes() {
    find "$1/dists" -type d -name debian-installer -prune -o \
        -type f -path '*/binary-*/Packages.gz' -print | LC_ALL=C sort
}

# netinst_list ISO SHA512 DIR OUT: extrae /dists de la ISO netinst verificada en DIR y
# escribe OUT (netinst-packages.tsv): un encabezado que nombra la netinst y luego una fila por cada paquete
# binario de sus índices (nombre, versión, arquitectura).
netinst_list() {
    local iso=$1 sha=$2 dir=$3 out=$4 idx
    rm -rf "$dir"
    mkdir -p "$dir"
    xorriso -osirrox on -indev "$iso" -extract /dists "$dir/dists" >/dev/null 2>&1 ||
        die "cannot read /dists of $iso"
    chmod -R u+w "$dir"
    mapfile -t idx < <(netinst_indexes "$dir")
    [ "${#idx[@]}" -gt 0 ] || die "no binary Packages index in /dists of $iso"
    {
        echo "# netinst-packages.tsv: the binary packages of the netinst this ISO is made from (FX-91),"
        echo "# one row per package of its Packages indexes, tab-separated: name, version, architecture"
        echo "# netinst: $(basename "$iso") sha512 $sha"
        packages_rows "${idx[@]}"
    } > "$out.new"
    [ "$(grep -vc '^#' "$out.new")" -gt 0 ] || die "no package in the Packages indexes of $iso"
    mv "$out.new" "$out"
}

# upgrades_due NETINST_TSV PACKAGES_TSV: "name<TAB>netinst version<TAB>pool version" para cada
# paquete de la netinst que packages.tsv lleva en una versión más nueva (la versión más nueva del pool), ordenado.
# Termina con error nombrando cada paquete de la netinst que packages.tsv lleva solo en versiones más antiguas:
# safe-upgrade nunca baja de versión, la instalación conserva la versión de la netinst y falla la regla 2 del inventario
# (iso/lib/inventory-check.sh: un paquete que llevan los pools está en una versión del pool).
upgrades_due() {
    local name nv pv best=() older=() n
    local -A newest=() covered=() pools=()
    while IFS=$'\t' read -r name nv pv; do
        n="$name"$'\t'"$nv"
        pools[$n]="${pools[$n]:+${pools[$n]} }$pv"
        [ -n "${covered[$n]:-}" ] || covered[$n]=0
        if [ "$pv" = "$nv" ]; then covered[$n]=1; continue; fi
        if dpkg --compare-versions "$pv" gt "$nv"; then
            covered[$n]=1
            if [ -z "${newest[$n]:-}" ] || dpkg --compare-versions "$pv" gt "${newest[$n]}"; then
                newest[$n]=$pv
            fi
        fi
    done < <(awk -F'\t' 'NR == FNR {if ($0 !~ /^#/ && $1 != "") net[$1] = net[$1] "\t" $2; next}
                         $0 !~ /^#/ && ($1 in net) {
                             k = split(substr(net[$1], 2), v, "\t")
                             for (i = 1; i <= k; i++) print $1 "\t" v[i] "\t" $2}' "$1" "$2")
    for n in "${!covered[@]}"; do
        [ "${covered[$n]}" = 1 ] || older+=("${n%%$'\t'*} ${n#*$'\t'} (pool ${pools[$n]})")
    done
    if [ "${#older[@]}" -gt 0 ]; then
        mapfile -t older < <(printf '%s\n' "${older[@]}" | LC_ALL=C sort)
        die "the pools carry netinst package(s) only in an older version (the install would keep the netinst's, inventory rule 2 fails): $(printf '%s; ' "${older[@]}" | sed 's/; $//')"
    fi
    for n in "${!newest[@]}"; do best+=("$n"$'\t'"${newest[$n]}"); done
    [ "${#best[@]}" = 0 ] || printf '%s\n' "${best[@]}" | LC_ALL=C sort
}

# upgrade_check R DUE SOURCES INDEX...: simula la actualización del sistema base que hace la instalación:
# cada paquete de los índices INDEX... de la netinst instalado (dpkg status en el árbol apt R, véase
# apt_root_init), con SOURCES (líneas de sources.list: los pools como los ve el sistema instalado)
# como única fuente, y luego el "apt-get --no-install-recommends upgrade --with-new-pkgs" de pkgsel.
# Los paquetes de la netinst que no se pueden instalar juntos (grub-pc y grub-efi-amd64 entran en conflicto)
# se dejan fuera de uno en uno hasta que el estado es consistente; cada uno dejado fuera que tenga actualización pendiente se
# simula de nuevo en su propia ejecución. Termina con error salvo que cada fila DUE (upgrades_due) se actualice a su
# versión del pool.
upgrade_check() {
    local r=$1 due=$2 src=$3 name nv pv k missing=() keep
    shift 3
    [ -s "$due" ] || { note "base upgrade: no netinst package has a newer version in the pools"; return 0; }
    apt_root_init "$r"
    cp "$src" "$r/etc/apt/sources.list"
    APT_CONFIG=$r/apt.conf apt-get -qq update > "$r/update.log" 2>&1 ||
        { sed 's/^/  apt: /' "$r/update.log" >&2; die "apt-get update of the pools (upgrade check) failed"; }
    # las estrofas de la netinst como paquetes instalados (Filename, Size y los hashes no estorban)
    local f
    for f in "$@"; do case $f in *.gz) gzip -dc "$f" ;; *) cat "$f" ;; esac; echo; done |
        awk 'BEGIN {RS = ""; FS = "\n"} {print $0; print "Status: install ok installed"; print ""}' > "$r/status.all"
    : > "$r/inst"
    upgrade_sim "$r" ""
    # los paquetes dejados fuera que tienen actualización pendiente, cada uno en su propia ejecución
    while read -r k; do
        [ -n "$k" ] || continue
        if awk -F'\t' -v n="$k" '$1 == n {f = 1} END {exit !f}' "$due"; then
            note "base upgrade: $k simulated on its own (conflicts with another netinst package)"
            upgrade_sim "$r" "$k"
        fi
    done < <(cat "$r/left-out.0")
    while IFS=$'\t' read -r name nv pv; do
        awk -v n="$name" -v v="$pv" '$1 == n && $2 == v {f = 1} END {exit !f}' "$r/inst" ||
            missing+=("$name $nv -> $pv")
    done < "$due"
    if [ "${#missing[@]}" -gt 0 ]; then
        sed -n '/kept back/,/^[^ ]/p' "$r/sim.out" | sed 's/^/  apt: /' >&2
        die "the install's safe-upgrade would leave base package(s) older than the pool: ${missing[*]}"
    fi
    note "base upgrade: $(grep -c . "$due") netinst package(s) upgraded to the pool version by safe-upgrade"
}

# upgrade_sim R KEEP: una simulación para upgrade_check. Quita del estado, uno por ronda,
# el primer paquete (distinto de KEEP) que apt reporta con dependencias sin cumplir; agrega
# "name<TAB>new version" de cada línea Inst a R/inst; R/left-out.0 lista lo que la primera ejecución
# (KEEP vacío) dejó fuera.
upgrade_sim() {
    local r=$1 keep=$2 drop=() n round=0 rc
    while :; do
        round=$((round + 1))
        [ "$round" -le 50 ] || die "upgrade check: no consistent netinst status after 50 rounds"
        awk -v drop=" ${drop[*]} " 'BEGIN {RS = ""; FS = "\n"; ORS = "\n\n"}
            {p = ""; for (i = 1; i <= NF; i++) if ($i ~ /^Package: /) p = substr($i, 10)
             if (index(drop, " " p " ") == 0) print}' "$r/status.all" > "$r/var/lib/dpkg/status"
        rc=0
        APT_CONFIG=$r/apt.conf apt-get -s --no-install-recommends upgrade --with-new-pkgs > "$r/sim.out" 2>&1 || rc=$?
        [ "$rc" != 0 ] || break
        n=$(sed -nE 's/^ ([^ :]+)(:[a-z0-9]+)? : .*/\1/p' "$r/sim.out" | grep -vxF -- "${keep:-/}" | head -n 1)
        [ -n "$n" ] || { sed 's/^/  apt: /' "$r/sim.out" >&2; die "upgrade check: apt-get -s upgrade failed"; }
        drop+=("$n")
    done
    [ -n "$keep" ] || printf '%s\n' "${drop[@]}" > "$r/left-out.0"
    [ "${#drop[@]}" = 0 ] || note "base upgrade simulation${keep:+ with $keep}: left out ${drop[*]} (conflicting netinst packages)"
    awk '$1 == "Inst" {n = $2; sub(/:.*/, "", n); v = ($3 ~ /^\[/) ? $4 : $3; sub(/^\(/, "", v); print n "\t" v}' \
        "$r/sim.out" >> "$r/inst"
}

# check_dkms_closure TSV: cuando la tabla incluye un controlador DKMS (un paquete llamado *-dkms), el
# medio debe poder compilarlo sin conexión: dkms, un compilador (gcc) y make son filas de la tabla,
# y toda imagen de kernel tiene una fila linux-headers de la misma versión (un controlador compilado para un
# kernel sin headers lo omite dkms en silencio, y el módulo falta tras el
# primer arranque). Termina con error nombrando lo primero que falta; una tabla sin fila *-dkms pasa.
check_dkms_closure() {
    local tsv=$1 p n v hv
    awk -F'\t' '!/^#/ && $1 ~ /-dkms$/ {f = 1} END {exit !f}' "$tsv" || return 0
    for p in dkms gcc make; do
        awk -F'\t' -v n="$p" '!/^#/ && $1 == n {f = 1} END {exit !f}' "$tsv" ||
            die "the table has a -dkms package but $p is missing (the driver cannot be built offline)"
    done
    while IFS=$'\t' read -r n v; do
        p=linux-headers-${n#linux-image-}
        hv=$(awk -F'\t' -v n="$p" '!/^#/ && $1 == n {print $2}' "$tsv")
        [ -n "$hv" ] || die "$p is missing (the kernel $n has no headers, so dkms would skip it)"
        [ "$hv" = "$v" ] || die "$p: headers $hv differ from the kernel $v"
    done < <(awk -F'\t' '!/^#/ && $1 ~ /^linux-image-[0-9]/ {print $1 "\t" $2}' "$tsv")
    note "dkms: $(awk -F'\t' '!/^#/ && $1 ~ /-dkms$/ {printf "%s ", $1}' "$tsv")build offline: headers match every kernel on the medium"
}
