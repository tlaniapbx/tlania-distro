#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# build-iso.sh: construye la ISO de instalación sin conexión de Tlania PBX sobre Debian 13.
#
#   iso/build-iso.sh --repo DIR|URL --out DIR --keys DIR --netinst FILE [options]
#
#   --repo DIR|URL     Paquetes de Tlania: un directorio de archivos .deb (se omiten los *-dbgsym_*), un
#                      árbol publicado con dists/tlania-13-testing (aptly), o la URL de
#                      tal árbol (http/https, la base "/debian"). Debe contener
#                      tlania-archive-keyring; su llave se verifica contra la huella fijada.
#   --out DIR          salida: tlania-<version>-amd64.iso, SHA256SUMS, SHA256SUMS.asc,
#                      packages.tsv, netinst-packages.tsv, SOURCES.md, el SBOM SPDX y
#                      build.log; <version> es la
#                      versión del producto del paquete tlania-release en --repo (0.1.0~alpha3
#                      -> 0.1.0-alpha.3, la grafía de las etiquetas de versión)
#   --keys DIR         subllave de firma: tlania-signing-subkey-secret.asc + passphrase.txt. Se lee
#                      solo en el host (GNUPGHOME desechable, destruido al salir); nunca se monta
#                      en un contenedor ni se pasa en una línea de comandos.
#   --netinst FILE     debian-13.x.y-amd64-netinst.iso oficial; SHA512SUMS y SHA512SUMS.sign
#                      se leen del mismo directorio
#   --cd-keyring FILE  llavero con la llave de firma de Debian CD (por omisión: tomado del
#                      paquete debian-keyring, descargado con apt y verificado por este)
#   --snapshot STAMP   marca de tiempo de snapshot.debian.org (YYYYMMDDTHHMMSSZ, UTC, no futura)
#                      para el cierre de paquetes de Debian. Obligatoria en una compilación de versión (sin
#                      --lab-key): la versión usa TLANIA_DEBIAN_SNAPSHOT de iso/lib/iso-build.sh,
#                      la marca que congeló su etiqueta rc. Se registra en build.log, el encabezado de packages.tsv,
#                      SOURCES.md ("Archivo de Debian") y el SBOM (creationInfo.comment).
#   --snapshot-dev-override
#                      SOLO DESARROLLO: un --snapshot de modo versión distinto de TLANIA_DEBIAN_SNAPSHOT
#                      (se rechaza sin esta opción); build.log, packages.tsv, SOURCES.md y el SBOM dicen
#                      "differs from the rc pin ...: development build, not a release build".
#   --no-snapshot-dev  SOLO DESARROLLO: una compilación de modo versión desde el deb.debian.org en vivo; la
#                      ISO no es reproducible y cada registro lo indica. Se rechaza con --snapshot.
#                      Una compilación de laboratorio (--lab-key) puede omitir --snapshot sin ella.
#   --install "PKG..." lo que el cierre debe dejar instalable (por omisión "tlania"); un
#                      conjunto parcial de componentes usa una lista de los paquetes que existen, registrada en el
#                      encabezado de packages.tsv
#   --stage NAME       detenerse tras input | closure | pool | iso (por omisión iso = todo)
#   --work DIR         directorio de trabajo, conservado entre ejecuciones como caché de descargas
#                      (por omisión <out>/.work)
#   --tag TAG          etiqueta de versión escrita en SOURCES.md (por omisión v<version>)
#   --no-container     ejecuta cada paso aquí (pruebas y CI, dentro de tlania/deb-build:13)
#   --lab-key KEYRING  SOLO LABORATORIO (etapa 8): firma con la llave desechable de una ejecución
#                      from-zero de laboratorio en lugar de la subllave de versión fijada. KEYRING es su llavero público;
#                      cada uid debe decir "LAB ONLY" con exactamente una dirección, en .invalid; la llave debe
#                      caducar dentro de 31 días y tener una subllave de firma (--keys contiene el secreto de esa
#                      subllave). El disco lleva KEYRING en lugar del llavero fijado de Tlania
#                      (el paquete tlania-archive-keyring en --repo no se usa para
#                      la verificación); la ISO es tlania-<version>-lab-only-amd64.iso, volumen
#                      TLANIA-LAB-ONLY-AMD64, con /LAB-ONLY.txt (también se deja en --out); en --out las
#                      salidas de laboratorio son lab-only-SHA256SUMS{,.asc}, lab-only-packages.tsv,
#                      lab-only-netinst-packages.tsv,
#                      lab-only-SOURCES.md, lab-only-build.log, tlania-lab-keyring.asc, y se rechaza un
#                      --out que contenga artefactos de versión (una compilación de versión también
#                      rechaza un --out con artefactos de laboratorio). Se rechaza un llavero que contenga
#                      una llave o subllave de versión fijada. Solo esta opción la activa (sin variable de
#                      entorno; se rechaza un valor vacío), y se rechaza cuando GITHUB_ACTIONS
#                      está definida o CI=true: ningún workflow puede compilar una ISO de laboratorio y ninguna ISO de laboratorio es una versión.
#
# Por omisión los pasos que necesitan herramientas de Debian se ejecutan en tlania/deb-build:13 (DOCKER="sudo docker"
# cuando docker requiere sudo; IMAGE para cambiarla) con el uid de quien llama, con cada ruta montada en el
# mismo lugar; la firma se ejecuta en el host. Pasos:
#  input   netinst: primero la firma de SHA512SUMS con la llave fijada de Debian CD, luego el sha512
#          de la ISO tomado de ese archivo firmado; netinst-packages.tsv a partir de sus índices Packages binarios;
#          huella del llavero de Tlania; paquetes de Tlania recopilados.
#  closure apt (sin privilegios, sistema vacío) resuelve required + important + standard + tasksel
#          ssh-server + iso/packages/installer-extras.list + --install + iso/packages/{dahdi,voice}.list,
#          con recomendados como d-i;
#          el sha256 de cada archivo se verifica contra el índice firmado; packages.tsv (6 columnas,
#          iso/sbom.sh); cualquier origen distinto de debian, debian-security, tlania aborta la compilación.
#  pool    dos publicaciones aptly: Tlania (suite tlania-13-testing, Origin Tlania, todos los
#          binarios de Tlania) y el cierre congelada de Debian (suite trixie-tlania-iso, Origin
#          Tlania-ISO-Debian); Release firmado con SHA-512 (InRelease + Release.gpg); entregado
#          como archivos tar (un árbol dists/ firmado en el medio rompe apt-cdrom).
#          Una simulación de apt del safe-upgrade (pkgsel) de la instalación sobre los paquetes de la netinst
#          contra los pools firmados debe actualizar todo paquete base que los pools lleven
#          en una versión más nueva (actualizaciones de seguridad); de lo contrario la compilación termina con error nombrándolo.
#  iso     reproducción con xorriso -boot_image any de la netinst: agrega /tlania/ (pools, llavero,
#          initrd del preseed, etapa 2), LICENSE, NOTICE, SOURCES.md, packages.tsv,
#          netinst-packages.tsv; reemplaza solo
#          boot/grub/grub.cfg, isolinux/isolinux.cfg (títulos "Tlania PBX <versión>") y md5sum.txt;
#          volumen TLANIA-<VERSIÓN>-AMD64 (0.1.0-beta.1 -> TLANIA-0-1-0-BETA-1-AMD64), ambos derivados
#          de la versión de tlania-release; iso/tests/iso_layout_test.sh como compuerta; SHA256SUMS +
#          SHA256SUMS.asc verificados solo con la llave pública.
# Nada se escribe en el repositorio. Una ejecución fallida no deja ISO ni SHA256SUMS en --out.
set -euo pipefail
self=$(readlink -f "$0")
here=$(dirname "$self")
distro=$(dirname "$here")
# shellcheck source=iso/lib/iso-build.sh
. "$here/lib/iso-build.sh"

ISO_NAME=''                 # tlania-<version>-amd64.iso, definido por product_names
VOLID=''                    # TLANIA-<versión>-AMD64 (product_volid, en names), o LAB_VOLID con --lab-key
# TLANIA_SUBKEY (la subllave de firma de versión fijada) y TLANIA_KEY_FPR provienen de iso/lib/iso-build.sh
SIGN_SUBKEY=$TLANIA_SUBKEY  # la subllave con la que firma esta compilación: la fijada, o la de la llave de laboratorio (--lab-key)
OUTP=''                     # prefijo de SHA256SUMS{,.asc}, packages.tsv, SOURCES.md, build.log en --out
IMAGE=${IMAGE:-tlania/deb-build:13}
DOCKER=${DOCKER:-docker}

repo='' out='' keys='' netinst='' cd_keyring='' snapshot='' install=tlania stage=iso
work='' tag='' container=1 inner='' lab_key='' no_snapshot_dev=0
snapshot_override=0
usage() { sed -n '2,/^set -euo/p' "$self" | sed '$d; s/^# \{0,1\}//'; }
while [ $# -gt 0 ]; do
    case $1 in
        --repo) repo=$2 ;; --out) out=$2 ;; --keys) keys=$2 ;; --netinst) netinst=$2 ;;
        --cd-keyring) cd_keyring=$2 ;; --snapshot) snapshot=$2 ;; --install) install=$2 ;;
        --stage) stage=$2 ;; --work) work=$2 ;; --tag) tag=$2 ;;
        --no-container) container=0; shift; continue ;;
        --no-snapshot-dev) no_snapshot_dev=1; shift; continue ;;
        --snapshot-dev-override) snapshot_override=1; shift; continue ;;
        --inner) inner=$2 ;;
        --lab-key) lab_key=$2; [ -n "$lab_key" ] || die "--lab-key needs a keyring path (an empty value is refused, not ignored)" ;;
        -h|--help) usage; exit 0 ;;
        *) echo "build-iso: unknown option $1 (see --help)" >&2; exit 2 ;;
    esac
    [ $# -ge 2 ] || { echo "build-iso: $1 needs a value" >&2; exit 2; }
    shift 2
done
case $stage in input|closure|pool|iso) ;; *) die "--stage must be input, closure, pool or iso" ;; esac
# shellcheck disable=SC2015  # C debe ejecutarse cuando falle cualquiera de las dos pruebas
[ -n "$repo" ] && [ -n "$out" ] && [ -n "$netinst" ] || die "--repo, --out and --netinst are required"
[ -n "$inner" ] || [ "$stage" = input ] || [ "$stage" = closure ] || [ -n "$keys" ] ||
    die "--keys is required for --stage $stage"
[ -z "$snapshot" ] || snapshot_check "$snapshot"
[ -z "$snapshot" ] || [ "$no_snapshot_dev" = 0 ] || die "--snapshot and --no-snapshot-dev contradict each other"
if [ "$snapshot_override" = 1 ] && { [ -z "$snapshot" ] || [ "$snapshot" = "$TLANIA_DEBIAN_SNAPSHOT" ]; }; then
    die "--snapshot-dev-override needs a --snapshot other than the rc pin TLANIA_DEBIAN_SNAPSHOT=$TLANIA_DEBIAN_SNAPSHOT"
fi
# una compilación de versión congela el cierre de Debian en un snapshot; el espejo en vivo solo a petición
if [ -z "$inner" ] && [ -z "$lab_key" ] && [ -z "$snapshot" ] && [ "$no_snapshot_dev" = 0 ]; then
    die "a release build needs --snapshot STAMP (FX-95: the live mirror is not reproducible; the rc's stamp is TLANIA_DEBIAN_SNAPSHOT=$TLANIA_DEBIAN_SNAPSHOT in iso/lib/iso-build.sh); --no-snapshot-dev builds from the live mirror for development only"
fi
# ... y solo en el snapshot de la rc; otra marca es una compilación de desarrollo, y así se indica en cada registro
if [ -z "$inner" ] && [ -z "$lab_key" ] && [ -n "$snapshot" ] && [ "$snapshot" != "$TLANIA_DEBIAN_SNAPSHOT" ] &&
        [ "$snapshot_override" = 0 ]; then
    die "--snapshot $snapshot differs from the rc pin TLANIA_DEBIAN_SNAPSHOT=$TLANIA_DEBIAN_SNAPSHOT (iso/lib/iso-build.sh): a release build uses the pin; --snapshot-dev-override builds another stamp for development only"
fi
pin_flag=''  # el pin, pasado a los auxiliares de registro solo por una compilación con override
[ "$snapshot_override" = 0 ] || pin_flag=$TLANIA_DEBIAN_SNAPSHOT
[[ -z $tag || $tag =~ ^[A-Za-z0-9._+-]+$ ]] || die "invalid --tag"
for p in $install; do [[ $p =~ ^[a-z0-9][a-z0-9+.-]+$ ]] || die "invalid package name in --install: $p"; done

case $repo in http://*|https://*) repo_kind=url ;; *) repo_kind=dir; repo=$(readlink -f "$repo") ;; esac
out=$(readlink -m "$out")
netinst=$(readlink -f "$netinst")
[ -n "$work" ] || work=$out/.work
work=$(readlink -m "$work")
[ -z "$cd_keyring" ] || cd_keyring=$(readlink -f "$cd_keyring")
[ -z "$keys" ] || keys=$(readlink -f "$keys")
if [ -n "$lab_key" ]; then
    ci=${CI:-}
    if [ -n "${GITHUB_ACTIONS:-}" ] || [ "${ci,,}" = true ]; then
        die "--lab-key is refused under GitHub Actions or CI (GITHUB_ACTIONS set or CI=true): lab ISOs are built on a lab builder, never by a workflow"
    fi
    lab_key=$(readlink -f "$lab_key")
    lab_key_load "$lab_key"
    SIGN_SUBKEY=$LAB_SUBKEY_FPR
    VOLID=$LAB_VOLID
    OUTP=$LAB_OUT_PREFIX
fi
W=$work
POOL=$W/pool             # publicaciones de aptly: $POOL/tlania, $POOL/debian
PUBRING=$W/tlania-archive-keyring.pgp

stage_ge() { # stage_ge NAME: verdadero cuando el --stage solicitado incluye el paso NAME
    local order="input closure pool iso" s
    for s in $order; do [ "$s" = "$1" ] && return 0; [ "$s" = "$stage" ] && return 1; done
}

##############################################################################################
# pasos de contenedor (se ejecutan donde están las herramientas de Debian: tlania/deb-build:13 o el contenedor de CI)

do_input() {
    step "input: netinst signature and checksum"
    local dir sums sig keyring
    dir=$(dirname "$netinst")
    sums=$dir/SHA512SUMS sig=$dir/SHA512SUMS.sign
    keyring=$cd_keyring
    if [ -z "$keyring" ]; then
        keyring=$W/debian-cd-key.gpg
        [ -s "$keyring" ] || fetch_cd_key "$keyring"
    fi
    verify_netinst "$keyring" "$DEBIAN_CD_FPR" "$sums" "$sig" "$netinst"
    sha512sum < "$netinst" | cut -d' ' -f1 > "$W/netinst.sha512"
    # lo que d-i puede instalar desde la propia netinst (el sistema base, el kernel)
    netinst_list "$netinst" "$(cat "$W/netinst.sha512")" "$W/netinst-dists" "$W/netinst-packages.tsv"
    note "netinst-packages.tsv: $(grep -vc '^#' "$W/netinst-packages.tsv") packages"

    step "input: Tlania packages from $repo"
    rm -rf "$W/tlania-in" && mkdir -p "$W/tlania-in"
    local f n=0
    if [ -n "$lab_key" ]; then
        # modo lab: el árbol de la etapa 6 está firmado con la llave de laboratorio; el paquete de llavero que contiene
        # es el del producto (llave fijada) y se incluye, pero aquí no se usa para verificar nada
        lab_keyring_install "$lab_key" "$PUBRING"
        note "LAB ONLY: keyring $lab_key (key $LAB_KEY_FPR) replaces the pinned Tlania keyring"
    fi
    if [ "$repo_kind" = url ] && [ -n "$lab_key" ]; then
        tlania_tree_debs "$repo" "$W/tlania-in"
    elif [ "$repo_kind" = url ]; then
        mkdir -p "$W/tlania-in/.dl"
        wget -q -O "$W/tlania-in/.dl/keyring.pgp" "${repo%/debian}/tlania-archive-keyring.pgp" ||
            die "cannot download ${repo%/debian}/tlania-archive-keyring.pgp"
        [ "$(primary_fpr "$W/tlania-in/.dl/keyring.pgp")" = "$TLANIA_KEY_FPR" ] ||
            die "the keyring published next to $repo is not the pinned Tlania key"
        cp "$W/tlania-in/.dl/keyring.pgp" "$PUBRING"
        tlania_tree_debs "$repo" "$W/tlania-in"
    elif [ -d "$repo/dists/$POOL_TLANIA_SUITE" ]; then
        f=$(find "$repo/pool" -name 'tlania-archive-keyring_*_all.deb' | sort -V | tail -1)
        [ -n "$f" ] || die "no tlania-archive-keyring in $repo/pool"
        [ -n "$lab_key" ] || keyring_from_deb "$f" "$PUBRING"
        tlania_tree_debs "file:$repo" "$W/tlania-in"
    else
        for f in "$repo"/*.deb; do
            [ -e "$f" ] || continue
            case $f in *-dbgsym_*) continue ;; esac
            cp "$f" "$W/tlania-in/"
            n=$((n + 1))
        done
        [ "$n" -gt 0 ] || die "no .deb in $repo"
        f=$(find "$W/tlania-in" -name 'tlania-archive-keyring_*_all.deb' | sort -V | tail -1)
        [ -n "$f" ] || die "tlania-archive-keyring is not among the packages in $repo"
        [ -n "$lab_key" ] || keyring_from_deb "$f" "$PUBRING"
    fi
    rm -rf "$W/tlania-in/.dl"
    for f in "$W"/tlania-in/*.deb; do
        n=$(deb_field "$f" Package)
        case $n in tlania|tlania-*|tlaniapbx|tlaniapbx-*) ;;
            *) die "$(basename "$f") is not a Tlania package (third origin in --repo)" ;; esac
    done
    # lo que el repositorio APT publica pero la ISO no lleva (el paquete de transición que retira Meet, EXT-001)
    drop_excluded "$W/tlania-in" "$here/lists/excluded-tlania.list"
    note "Tlania packages: $(find "$W/tlania-in" -name '*.deb' | wc -l)"
}

# fetch_cd_key OUT: llave de Debian CD del paquete debian-keyring (apt verifica el paquete
# mediante la firma del archivo; el pin se verifica después sobre la propia firma).
fetch_cd_key() {
    local r=$W/apt-cdkey
    apt_root_init "$r"
    debian_sources "$snapshot" > "$r/etc/apt/sources.list.d/debian.sources"
    APT_CONFIG=$r/apt.conf apt-get -qq update || die "apt-get update (debian-keyring) failed"
    (cd "$r" && APT_CONFIG=$r/apt.conf apt-get -qq download debian-keyring) ||
        die "cannot download debian-keyring"
    dpkg-deb -x "$r"/debian-keyring_*.deb "$r/x"
    gpg --batch --no-default-keyring --keyring "$r/x/usr/share/keyrings/debian-role-keys.gpg" \
        --export "$DEBIAN_CD_FPR" > "$1"
    [ -s "$1" ] || die "Debian CD key $DEBIAN_CD_FPR not in debian-keyring"
}

# tlania_tree_debs URI DEST: cada binario de la suite firmada de Tlania, descargado y verificado por apt.
tlania_tree_debs() {
    local r=$W/apt-tlania
    apt_root_init "$r"
    printf 'Types: deb\nURIs: %s\nSuites: %s\nComponents: main\nSigned-By: %s\n' \
        "$1" "$POOL_TLANIA_SUITE" "$PUBRING" > "$r/etc/apt/sources.list.d/tlania.sources"
    APT_CONFIG=$r/apt.conf apt-get -qq update || die "apt-get update of the Tlania tree failed"
    # shellcheck disable=SC2046 # una palabra por nombre de paquete
    (cd "$2" && APT_CONFIG=$r/apt.conf apt-get -qq download $(APT_CONFIG=$r/apt.conf \
        apt-cache dumpavail | sed -n 's/^Package: //p' | sort -u)) ||
        die "downloading the Tlania suite failed"
}

do_closure() {
    step "closure: apt sources (Debian $(debian_archive "$snapshot" "$pin_flag") + Tlania)"
    local r=$W/apt-closure tl_uri base f
    apt_root_init "$r"
    debian_sources "$snapshot" > "$r/etc/apt/sources.list.d/debian.sources"
    # Lado de Tlania: un índice local con exactamente los archivos que recopiló input (un --repo
    # de directorio plano es entrada propia del constructor; un árbol firmado ya lo verificó apt cuando
    # input lo descargó). El pool de la ISO construido con ellos se firma en el paso pool.
    (cd "$W/tlania-in" && dpkg-scanpackages -m . > Packages 2>/dev/null)
    tl_uri=file:$W/tlania-in
    printf 'Types: deb\nURIs: %s\nSuites: ./\nTrusted: yes\n' "$tl_uri" \
        > "$r/etc/apt/sources.list.d/tlania.sources"
    if ! APT_CONFIG=$r/apt.conf apt-get -q update > "$W/apt-update.log" 2>&1; then
        tail -n 20 "$W/apt-update.log" >&2
        die "apt-get update for the closure failed"
    fi
    if grep -qE '^(W|E|Err):' "$W/apt-update.log"; then
        grep -E '^(W|E|Err):' "$W/apt-update.log" >&2
        die "apt-get update for the closure printed warnings"
    fi

    step "closure: resolve"
    base=$(priority_packages "$r")
    [ -n "$base" ] || die "no required/important/standard packages found in the Debian lists"
    : > "$W/closure.uris"
    # shellcheck disable=SC2046,SC2086 # listas de palabras a propósito
    resolve_set "$r" "$W/closure.uris" $base tasksel tasksel-data task-ssh-server \
        $(list_names "$here/packages/installer-extras.list")
    # El producto se resuelve por separado: en una sola ejecución de apt con el conjunto base no puede reemplazar un
    # paquete base con el que entra en conflicto (chrony Conflicts time-daemon = systemd-timesyncd del
    # conjunto standard), mientras que pkgsel lo instala sobre la base ya instalada, donde apt sí puede.
    # shellcheck disable=SC2046,SC2086 # listas de palabras a propósito: los nombres de --install y un nombre por línea de dahdi.list y voice.list
    resolve_set "$r" "$W/closure.uris" $install $(list_names "$here/packages/dahdi.list" "$here/packages/voice.list")
    while read -r alt; do
        # shellcheck disable=SC2086
        resolve_set "$r" "$W/closure.uris" $base "$alt"
    done < <(list_names "$here/packages/installer-alternatives.list")
    sort -u -o "$W/closure.uris" "$W/closure.uris"
    note "closure: $(grep -c "^'" "$W/closure.uris") files"

    step "closure: download and check every file against the signed indexes"
    mkdir -p "$W/debs"
    local uri file size hash
    while read -r uri file size hash; do
        uri=${uri#\'} uri=${uri%\'}
        if [ -f "$W/debs/$file" ] && [ "SHA256:$(sha256sum < "$W/debs/$file" | cut -d' ' -f1)" = "$hash" ]; then
            continue
        fi
        case $uri in
            file:*) f=${uri#file:}; cp "$(printf '%b' "${f//%/\\x}")" "$W/debs/$file.part" ;;
            *) wget -q -O "$W/debs/$file.part" "$uri" || die "download failed: $uri" ;;
        esac
        mv "$W/debs/$file.part" "$W/debs/$file"
    done < <(grep "^'" "$W/closure.uris")
    sha256_index "$r"/var/lib/apt/lists/*_Packages "$W/tlania-in/Packages" > "$W/closure.sha256"
    check_closure "$W/closure.uris" "$W/closure.sha256" "$(debian_uri debian "$snapshot")" \
        "$(debian_uri debian-security "$snapshot")" "$tl_uri" "$W/debs" > "$W/closure.origins"

    step "closure: packages.tsv"
    local date_d date_s
    date_d=$(sed -n 's/^Date: //p' "$r"/var/lib/apt/lists/*_dists_trixie_InRelease | head -1)
    date_s=$(sed -n 's/^Date: //p' "$r"/var/lib/apt/lists/*_dists_trixie-security_InRelease | head -1)
    {
        echo "# packages.tsv: every package on $ISO_NAME (T17.1b), one row per .deb, tab-separated:"
        echo "# name, version, origin (debian | debian-security | tlania), sha256, source, source version"
        echo "# netinst: $(basename "$netinst") sha512 $(cat "$W/netinst.sha512")"
        echo "# debian: $(debian_archive "$snapshot" "$pin_flag"), trixie Release $date_d; trixie-security Release $date_s"
        echo "# tlania: local pool $(basename "$repo") (build-host path not recorded)"
        echo "# install set: $install"
        echo "# pool publications: @POOL_SNAPSHOTS@"
        while IFS=$'\t' read -r origin file; do
            [ "$origin" = tlania ] && continue
            deb_row "$origin" "$W/debs/$file"
        done < "$W/closure.origins" | LC_ALL=C sort
        # cada binario de Tlania está en el disco, haya sido arrastrado como dependencia o no
        for f in "$W"/tlania-in/*.deb; do deb_row tlania "$f"; done | LC_ALL=C sort
    } > "$W/packages.tsv.new"
    mv "$W/packages.tsv.new" "$W/packages.tsv"
    check_dkms_closure "$W/packages.tsv"
    note "packages.tsv: $(grep -vc '^#' "$W/packages.tsv") rows ($(awk -F'\t' '!/^#/ {c[$3]++} END {for (o in c) printf "%s=%d ", o, c[o]}' "$W/packages.tsv"))"
}

do_pool_publish() {
    step "pool: aptly publications (unsigned; signed next with SHA-512)"
    local a=$W/aptly stamp
    stamp=$(date -u +%Y%m%dT%H%M%SZ)
    rm -rf "$a" "$POOL"
    mkdir -p "$a" "$POOL"
    printf '{"rootDir": "%s", "architectures": ["amd64"], "gpgDisableSign": true, "gpgDisableVerify": true}\n' \
        "$a" > "$a/aptly.conf"
    local A=(aptly -config="$a/aptly.conf")
    "${A[@]}" repo create -distribution="$POOL_TLANIA_SUITE" -component=main tlania-iso >/dev/null
    "${A[@]}" repo add tlania-iso "$W"/tlania-in/*.deb >/dev/null
    mkdir -p "$W/debian-in"
    rm -f "$W"/debian-in/*.deb
    while IFS=$'\t' read -r origin file; do
        [ "$origin" = tlania ] || ln -f "$W/debs/$file" "$W/debian-in/$file" 2>/dev/null ||
            cp "$W/debs/$file" "$W/debian-in/$file"
    done < "$W/closure.origins"
    "${A[@]}" repo create -distribution="$POOL_DEBIAN_SUITE" -component=main debian-iso >/dev/null
    "${A[@]}" repo add debian-iso "$W/debian-in" >/dev/null
    "${A[@]}" snapshot create "tlania-iso-$stamp" from repo tlania-iso >/dev/null
    "${A[@]}" snapshot create "debian-iso-$stamp" from repo debian-iso >/dev/null
    "${A[@]}" publish snapshot -skip-signing -skip-contents -distribution="$POOL_TLANIA_SUITE" \
        -origin="$POOL_TLANIA_ORIGIN" -label="$POOL_TLANIA_ORIGIN" -architectures=amd64 \
        -component=main "tlania-iso-$stamp" tlania >/dev/null
    "${A[@]}" publish snapshot -skip-signing -skip-contents -distribution="$POOL_DEBIAN_SUITE" \
        -origin="$POOL_DEBIAN_ORIGIN" -label="$POOL_DEBIAN_ORIGIN" -architectures=amd64 \
        -component=main "debian-iso-$stamp" debian >/dev/null
    mv "$a/public/tlania" "$POOL/tlania"
    mv "$a/public/debian" "$POOL/debian"
    sed -i "s|@POOL_SNAPSHOTS@|aptly tlania-iso-$stamp, debian-iso-$stamp|" "$W/packages.tsv"
    local nfiles nrows
    nfiles=$(find "$POOL" -name '*.deb' | wc -l)
    nrows=$(grep -vc '^#' "$W/packages.tsv")
    [ "$nfiles" -eq "$nrows" ] || die "pool holds $nfiles .deb files, packages.tsv has $nrows rows"
    note "pool: $nfiles packages ($(du -sh "$POOL" | cut -f1))"
}

do_pool_check() {
    step "pool: signatures verified with the public key only; tar files"
    local d
    for d in "$POOL/tlania/dists/$POOL_TLANIA_SUITE" "$POOL/debian/dists/$POOL_DEBIAN_SUITE"; do
        gpgv --keyring "$PUBRING" "$d/InRelease" 2>/dev/null || die "$d/InRelease does not verify"
        gpgv --keyring "$PUBRING" "$d/Release.gpg" "$d/Release" 2>/dev/null ||
            die "$d/Release.gpg does not verify"
    done

    step "pool: the install's safe-upgrade brings the base system to the pool versions (FX-90)"
    local idx
    upgrades_due "$W/netinst-packages.tsv" "$W/packages.tsv" > "$W/upgrades.due"
    printf 'deb [signed-by=%s] file:%s %s main\n' "$PUBRING" "$POOL/debian" "$POOL_DEBIAN_SUITE" \
        "$PUBRING" "$POOL/tlania" "$POOL_TLANIA_SUITE" > "$W/upgrade.sources"
    mapfile -t idx < <(netinst_indexes "$W/netinst-dists")
    [ "${#idx[@]}" -gt 0 ] || die "no netinst index in $W/netinst-dists (run the input step)"
    upgrade_check "$W/apt-upgrade" "$W/upgrades.due" "$W/upgrade.sources" "${idx[@]}"
    mkdir -p "$W/pooltar"
    tar --owner=0 --group=0 --numeric-owner --sort=name -C "$POOL/tlania" -cf "$W/pooltar/tlania-pool.tar" .
    tar --owner=0 --group=0 --numeric-owner --sort=name -C "$POOL/debian" -cf "$W/pooltar/debian-pool.tar" .
}

do_iso() {
    step "iso: staging the added and replaced files"
    local st=$W/stage ir=$W/initrd-root f
    rm -rf "$st"
    mkdir -p "$st/tlania" "$st/boot/grub" "$st/isolinux"
    ln "$W/pooltar/tlania-pool.tar" "$W/pooltar/debian-pool.tar" "$st/tlania/"
    rm -rf "$ir" && mkdir -p "$ir/tlania-di"
    cp "$here/preseed/preseed.cfg" "$ir/preseed.cfg"
    cp "$here/preseed/debconf-product.cfg" "$ir/debconf-product.cfg"
    cp "$here/preseed/early.sh" "$here/preseed/55tlania-pool" "$here/preseed/94tlania-quiesce" \
        "$here/late/late-di.sh" "$here/late/in-target.sh" "$ir/tlania-di/"
    chmod 755 "$ir"/tlania-di/*
    write_cpio_newc "$st/tlania/preseed.gz" "$ir"
    cp "$here/preseed/stage2.cfg" "$st/tlania/stage2.cfg"
    cp "$PUBRING" "$st/tlania/tlania-archive-keyring.pgp"
    render_boot_menu "$here/preseed/boot/grub.cfg" "$st/boot/grub/grub.cfg" "$PRODUCT_TITLE"
    render_boot_menu "$here/preseed/boot/isolinux.cfg" "$st/isolinux/isolinux.cfg" "$PRODUCT_TITLE"
    cp "$distro/LICENSE" "$distro/NOTICE" "$st/"
    cp "$W/packages.tsv" "$st/packages.tsv"
    cp "$W/netinst-packages.tsv" "$st/netinst-packages.tsv"
    local top=(/tlania /LICENSE /NOTICE /SOURCES.md /packages.tsv /netinst-packages.tsv) gate=()
    if [ -n "$lab_key" ]; then
        lab_marker_text "$LAB_KEY_FPR" "$LAB_SUBKEY_FPR" > "$st/LAB-ONLY.txt"
        top+=(/LAB-ONLY.txt)
        gate=(--lab-key "$lab_key")
    fi
    TLANIA_TAG=$tag bash "$here/sources-list.sh" "$st/packages.tsv" > "$st/SOURCES.md"
    sources_archive_note "$st/SOURCES.md" "$snapshot" "$pin_flag"
    (cd "$W" && TLANIA_ISO_NAME=${ISO_NAME%.iso} bash "$here/sbom.sh" "$st/packages.tsv" \
        "$W/${ISO_NAME%.iso}.spdx.json" >/dev/null)
    sbom_archive_note "$W/${ISO_NAME%.iso}.spdx.json" "$snapshot" "$pin_flag"

    step "iso: md5sum.txt"
    xorriso -osirrox on -indev "$netinst" -extract /md5sum.txt "$W/md5sum.orig" >/dev/null 2>&1
    chmod u+w "$W/md5sum.orig"
    md5sum_update "$W/md5sum.orig" "$st" "$st/md5sum.txt"

    step "iso: xorriso replay of $(basename "$netinst") -> $ISO_NAME"
    rm -f "$W/$ISO_NAME"
    local maps=()
    while IFS= read -r -d '' f; do
        maps+=(-map "$f" "/${f#"$st"/}")
    done < <(find "$st" -type f -print0 | sort -z)
    if ! xorriso -indev "$netinst" -outdev "$W/$ISO_NAME" -volid "$VOLID" \
            -boot_image any replay "${maps[@]}" \
            -chown_r 0 "${top[@]}" -- -chgrp_r 0 "${top[@]}" -- \
            > "$W/xorriso.log" 2>&1 || [ ! -s "$W/$ISO_NAME" ]; then
        tail -n 20 "$W/xorriso.log" >&2
        die "xorriso failed"
    fi
    grep -E 'Writing to|Written to medium' "$W/xorriso.log" | tail -n 2

    step "iso: layout gate (iso/tests/iso_layout_test.sh)"
    TMPDIR=$W bash "$here/tests/iso_layout_test.sh" "$W/$ISO_NAME" "$netinst" "${gate[@]}" ||
        die "layout gate failed"
}

# names(): ISO_NAME, el --tag por omisión, la etiqueta de volumen y el título de los menús a partir del
# tlania-release recopilado (después de input)
names() {
    product_names "$W/tlania-in"
    [ -n "$lab_key" ] || VOLID=$PRODUCT_VOLID
    [ -z "$lab_key" ] || ISO_NAME=$(lab_iso_name "$ISO_NAME")
    [ -n "$tag" ] || tag=$DEFAULT_TAG
}

if [ -n "$inner" ]; then
    [ "$inner" = input ] || names
    case $inner in
        input) do_input ;; closure) do_closure ;; pool-publish) do_pool_publish ;;
        pool-check) do_pool_check ;; iso) do_iso ;;
        *) die "unknown inner step $inner" ;;
    esac
    exit 0
fi

##############################################################################################
# lado del host: orquestación y firma

out_dir_check "$out" "$([ -n "$lab_key" ] && echo lab || echo release)"
mkdir -p "$W" "$out"
exec > >(tee -a "$out/${OUTP}build.log") 2>&1
step "build-iso.sh $(date -u +%Y-%m-%dT%H:%M:%SZ) stage=$stage work=$W"
note "Debian archive: $(debian_archive "$snapshot" "$pin_flag")"
[ -z "$lab_key" ] || note "LAB ONLY build, not for distribution: signing subkey $LAB_SUBKEY_FPR of lab key $LAB_KEY_FPR ($lab_key), volume $VOLID"

run() { # run STEP: un paso de contenedor, aquí o en la imagen de compilación
    if [ "$container" = 0 ]; then
        "$self" --inner "$1" "${fwd[@]}"
    else
        local mounts=() p
        mounts+=(-v "$distro:$distro:ro" -v "$(dirname "$netinst"):$(dirname "$netinst"):ro")
        for p in "$out" "$W"; do mounts+=(-v "$p:$p"); done
        [ -z "$cd_keyring" ] || mounts+=(-v "$(dirname "$cd_keyring"):$(dirname "$cd_keyring"):ro")
        [ -z "$lab_key" ] || mounts+=(-v "$(dirname "$lab_key"):$(dirname "$lab_key"):ro")
        [ "$repo_kind" = url ] || mounts+=(-v "$repo:$repo:ro")
        # shellcheck disable=SC2086 # DOCKER puede ser "sudo docker"
        $DOCKER run --rm -u "$(id -u):$(id -g)" -e HOME="$W" "${mounts[@]}" -w "$W" "$IMAGE" \
            bash "$self" --inner "$1" "${fwd[@]}"
    fi
}
fwd=(--repo "$repo" --out "$out" --netinst "$netinst" --stage "$stage" --work "$W"
     --install "$install")
[ -z "$tag" ] || fwd+=(--tag "$tag")
[ -z "$snapshot" ] || fwd+=(--snapshot "$snapshot")
[ "$snapshot_override" = 0 ] || fwd+=(--snapshot-dev-override)
[ -z "$cd_keyring" ] || fwd+=(--cd-keyring "$cd_keyring")
[ -z "$lab_key" ] || fwd+=(--lab-key "$lab_key")

GNUPGHOME=''
cleanup() {
    local rc=$?
    if [ -n "$GNUPGHOME" ] && [ -d "$GNUPGHOME" ]; then
        gpgconf --homedir "$GNUPGHOME" --kill all 2>/dev/null || true
        find "$GNUPGHOME" -type f -exec shred -u {} + 2>/dev/null || true
        rm -rf "$GNUPGHOME"
    fi
    if [ "$rc" -ne 0 ]; then
        [ -z "$ISO_NAME" ] || rm -f "$out/$ISO_NAME"
        rm -f "$out/${OUTP}SHA256SUMS" "$out/${OUTP}SHA256SUMS.asc"
        echo "build-iso: FAILED (rc=$rc); no ISO and no ${OUTP}SHA256SUMS left in $out" >&2
    fi
}
trap cleanup EXIT

signing_init() {
    for f in tlania-signing-subkey-secret.asc passphrase.txt; do
        [ -r "$keys/$f" ] || die "missing $keys/$f"
    done
    GNUPGHOME=$(mktemp -d)
    export GNUPGHOME
    chmod 700 "$GNUPGHOME"
    printf 'personal-digest-preferences SHA512\ncert-digest-algo SHA512\ndigest-algo SHA512\n' \
        > "$GNUPGHOME/gpg.conf"
    gpg --batch --quiet --import "$keys/tlania-signing-subkey-secret.asc" 2>/dev/null ||
        die "cannot import the signing subkey"
    # verificación de la frase de contraseña antes de firmar nada: una incorrecta falla aquí
    echo probe | gpg --batch --quiet --pinentry-mode loopback --passphrase-file "$keys/passphrase.txt" \
        --local-user "$SIGN_SUBKEY!" --sign -o /dev/null 2>/dev/null ||
        die "signing with subkey $SIGN_SUBKEY failed (wrong or missing passphrase?)"
}

sign_file() { # sign_file IN: IN.asc (separada, con armadura) o, con --clear, IN -> OUT firmado en texto claro
    local g=(gpg --batch --quiet --yes --pinentry-mode loopback --passphrase-file "$keys/passphrase.txt"
             --digest-algo SHA512 --local-user "$SIGN_SUBKEY!")
    if [ "$1" = --clear ]; then "${g[@]}" --clearsign -o "$3" "$2"
    else "${g[@]}" --armor --detach-sign -o "$2" "$1"; fi
}

[ "$stage" = input ] || [ "$stage" = closure ] || signing_init
run input
names
note "product version $PRODUCT_VERSION (tlania-release): $ISO_NAME, tag $tag, volume $VOLID, menus '$PRODUCT_TITLE'"
stage_ge closure || exit 0
run closure
stage_ge pool || exit 0
run pool-publish
step "pool: signing Release files on the host (subkey $SIGN_SUBKEY, SHA-512)"
for d in "$POOL/tlania/dists/$POOL_TLANIA_SUITE" "$POOL/debian/dists/$POOL_DEBIAN_SUITE"; do
    sign_file --clear "$d/Release" "$d/InRelease"
    sign_file "$d/Release" "$d/Release.gpg"
done
run pool-check
stage_ge iso || exit 0
run iso
step "outputs: ${OUTP}SHA256SUMS + ${OUTP}SHA256SUMS.asc"
(cd "$W" && sha256sum "$ISO_NAME") > "$W/SHA256SUMS"
sign_file "$W/SHA256SUMS" "$W/SHA256SUMS.asc"
gpgv --keyring "$PUBRING" "$W/SHA256SUMS.asc" "$W/SHA256SUMS" 2>/dev/null ||
    die "SHA256SUMS.asc does not verify with the public key"
cp "$W/packages.tsv" "$out/${OUTP}packages.tsv"
cp "$W/netinst-packages.tsv" "$out/${OUTP}netinst-packages.tsv"
cp "$W/stage/SOURCES.md" "$out/${OUTP}SOURCES.md"
cp "$W/${ISO_NAME%.iso}.spdx.json" "$out/"
if [ -n "$lab_key" ]; then
    cp "$W/stage/LAB-ONLY.txt" "$out/"
    gpg --batch --quiet --no-default-keyring --keyring "$PUBRING" --armor --export > "$out/tlania-lab-keyring.asc"
else
    gpg --batch --quiet --no-default-keyring --keyring "$PUBRING" --armor --export > "$out/tlania-archive-keyring.asc"
fi
mv "$W/$ISO_NAME" "$out/$ISO_NAME"
mv "$W/SHA256SUMS" "$out/${OUTP}SHA256SUMS"
mv "$W/SHA256SUMS.asc" "$out/${OUTP}SHA256SUMS.asc"
(cd "$out" && sha256sum -c "${OUTP}SHA256SUMS")
note "ISO: $out/$ISO_NAME ($(stat -c %s "$out/$ISO_NAME") bytes)"
note "sha512: $(sha512sum < "$out/$ISO_NAME" | cut -d' ' -f1)"
