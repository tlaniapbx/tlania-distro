# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# shellcheck shell=bash
# Etapas de lab/from-zero.sh. Las carga con source from-zero.sh; nunca se ejecuta.
#
# Cada etapa fz_stage_<nombre> se ejecuta en un subshell bajo `set -e`; cada paso de compilación es un
# script existente, invocado, nunca reimplementado:
#   bootstrap  la lista TOOLCHAIN de lab/bootstrap-builder.sh (ese script maneja el
#              invitado por SSH desde la máquina de desarrollo, así que aquí se lee su lista de paquetes y se
#              instala localmente con apt desde los espejos de Debian)
#   fetch      sources/get-orig.sh de cada repositorio que lo tenga (archivos SHA-256 fijados);
#              la netinst mediante verify_netinst de iso/lib/iso-build.sh (llave de Debian CD fijada)
#   build      .github/ci/deb13.sh de cada repositorio (la única entrada de compilación)
#   repo       repo/collect.sh + repo/publish.sh (suite tlania-13-testing, main)
#   iso        iso/build-iso.sh --lab-key, --snapshot de la rc (TLANIA_DEBIAN_SNAPSHOT)
# Los auxiliares fz_* bajo las etapas son shell puro + coreutils para que lab/tests pueda ejercitarlos.
#
# Variables definidas por from-zero.sh: FZ_DISTRO (el clon de tlania-distro), FZ_WORK, FZ_SRC (clones),
# FZ_RUN (resultados, conservados), FZ_TAG (la etiqueta rc), FZ_GIT_BASE (https://github.com/<org>).
# Entorno opcional: GHTOK (token de GitHub de solo lectura para repositorios privados, desde el
# stdin de run-from-zero.sh; se usa mediante un git credential helper y TLANIA_SOUNDS_TOKEN,
# nunca en argv ni en un registro; el get-orig.sh de tlania-sounds-es-mx lo conserva brevemente en un
# archivo de encabezado 0600 de mktemp que elimina), FZ_MIN_DISK_GB (por omisión 80), FZ_NETINST_BASE (por omisión el
# directorio vigente de la netinst amd64 de Debian en cdimage.debian.org), FZ_EGRESS_ALLOW. Solo pruebas:
# FZ_PROC_MOUNTS, la tabla de montajes que leen los auxiliares de chroot (por omisión /proc/mounts).

FZ_SUITE=tlania-13-testing
FZ_FIRST_BUILT="tlania-asterisk tlania-release tlania-framework"
# Módulos cuyo SQL de instalación pone en cola tlania-module-sync de tlania-framework para el primer arranque en
# el chroot de la etapa 7 (tlania-dbprocess: MariaDB no está en ejecución): su db.info crea bases de datos
# (meetme, endpointconfig). La unidad tlania-module-sync.service lo aplica cuando arranca MariaDB.
# Todos los demás módulos los aplica la propia instalación en el chroot.
FZ_SEAM_QUEUED="tlania-endpointconfig2 tlania-pbx"

fz_note() { printf 'from-zero: %s\n' "$*"; }
fz_fail() { printf 'from-zero: ERROR: %s\n' "$*" >&2; return 1; }

# --- auxiliares (probados por lab/tests/from_zero_helpers_test.sh) -------------------------------

# fz_check_os_release FILE: Debian 13.
fz_check_os_release() {
    local id ver
    id=$(sed -n 's/^ID=//p' "$1" | tr -d '"')
    ver=$(sed -n 's/^VERSION_ID=//p' "$1" | tr -d '"')
    if [ "$id" != debian ] || [ "$ver" != 13 ]; then
        fz_fail "not Debian 13 ($1: ID=$id VERSION_ID=$ver)"
        return 1
    fi
}

# fz_toolchain_list FILE: las palabras del arreglo TOOLCHAIN=( ... ) de lab/bootstrap-builder.sh.
fz_toolchain_list() {
    local words
    words=$(sed -n '/^TOOLCHAIN=(/,/^)/p' "$1" | sed -e '1s/^TOOLCHAIN=(//' -e 's/#.*//' -e 's/)$//' | tr -s ' \t\n' '\n' | grep -v '^$')
    [ -n "$words" ] || { fz_fail "no TOOLCHAIN array in $1"; return 1; }
    if printf '%s\n' "$words" | grep -vqE '^[a-z0-9][a-z0-9+.-]+$'; then
        fz_fail "unexpected word in the TOOLCHAIN array of $1"
        return 1
    fi
    printf '%s\n' "$words"
}

# fz_read_rc TSV: filas "repo<TAB>tag<TAB>commit" de lab/rc-commits.tsv (se omiten los comentarios y una fila
# de encabezado que comienza con "repo"); falla ante una fila mal formada.
fz_read_rc() {
    awk -F '\t' '
        /^#/ || /^[[:space:]]*$/ || (NR == 1 && $1 == "repo") {next}
        NF != 3 || $1 !~ /^[A-Za-z0-9][A-Za-z0-9_.-]*$/ || $2 !~ /^[A-Za-z0-9][A-Za-z0-9._+-]*$/ ||
            $3 !~ /^[0-9a-f]{40}$/ {printf "malformed row %d of %s\n", NR, FILENAME > "/dev/stderr"; bad = 1; next}
        {print $1 "\t" $2 "\t" $3}
        END {exit bad}' "$1"
}

# fz_compare_sources RC SOURCES: SOURCES ("repo<TAB>commit") nombra exactamente los repositorios y
# commits de RC; imprime las diferencias.
fz_compare_sources() {
    local want
    want=$(fz_read_rc "$1" | cut -f1,3 | LC_ALL=C sort) || return 1
    if ! diff <(printf '%s\n' "$want") <(LC_ALL=C sort "$2") >&2; then
        fz_fail "sources.tsv differs from $1 (< rc-commits, > cloned)"
        return 1
    fi
}

# fz_build_order RC COMPONENTS_LIST: primero tlania-asterisk, tlania-release, tlania-framework,
# luego los demás repositorios de RC en el orden de repo/components.list, luego cualquier repositorio
# de RC que no esté en esa lista (tlania-distro nunca se compila: no distribuye ningún paquete).
fz_build_order() {
    local rc=$1 comps=$2 r
    local -a repos
    mapfile -t repos < <(fz_read_rc "$rc" | cut -f1)
    in_rc() { local x; for x in "${repos[@]}"; do [ "$x" = "$1" ] && return 0; done; return 1; }
    local seen=' '
    emit() { case $seen in *" $1 "*) ;; *) seen="$seen$1 "; printf '%s\n' "$1" ;; esac; }
    for r in $FZ_FIRST_BUILT; do in_rc "$r" && emit "$r"; done
    while read -r r; do in_rc "$r" && emit "$r"; done < <(sed -e 's/#.*//' -e '/^[[:space:]]*$/d' "$comps")
    for r in "${repos[@]}"; do [ "$r" = tlania-distro ] || emit "$r"; done
}

# fz_dns_names: nombres de consulta del texto de `tcpdump -n -r` en stdin, ordenados, únicos, sin punto final.
fz_dns_names() {
    grep -oE ' (A|AAAA|SRV|HTTPS|SVCB|CNAME|PTR|TXT|MX|NS|SOA)\? [^ ]+' |
        awk '{print $2}' | sed 's/\.$//' | tr '[:upper:]' '[:lower:]' | LC_ALL=C sort -u
}

# fz_pcap_names PCAP: los nombres de consulta de PCAP tal como los decodifica tshark ($FZ_TSHARK, por omisión tshark),
# independientemente del texto de tcpdump que lee fz_dns_names: cada pregunta de cada consulta (de cualquier
# tipo), en minúsculas, sin punto final, ordenados, únicos.
fz_pcap_names() {
    "${FZ_TSHARK:-tshark}" -n -r "$1" -Y 'dns.flags.response==0' -T fields -e dns.qry.name 2>/dev/null |
        tr ',' '\n' | sed 's/\.$//' | tr '[:upper:]' '[:lower:]' | sed '/^$/d' | LC_ALL=C sort -u
}

# fz_dns_cross_check PCAP NAMES: 0 cuando los nombres de tshark de PCAP son iguales al archivo NAMES; 1 con las
# diferencias impresas ("+NAME" solo en la captura, "-NAME" solo en NAMES); 2 sin tshark.
fz_dns_cross_check() {
    local d
    command -v "${FZ_TSHARK:-tshark}" >/dev/null 2>&1 || return 2
    d=$(LC_ALL=C comm -3 <(fz_pcap_names "$1") <(LC_ALL=C sort -u "$2") | sed -e 's/^\t/-/' -e 's/^\([^-]\)/+\1/')
    [ -z "$d" ] || { printf '%s\n' "$d"; return 1; }
}

# fz_egress_check ALLOW NAMES: imprime los nombres fuera de ALLOW; distinto de cero cuando hay alguno.
fz_egress_check() {
    local allow=$1 names=$2 n base p hit out=''
    local -a pats
    mapfile -t pats < <(sed -e 's/#.*//' -e 's/[[:space:]]//g' -e '/^$/d' "$allow")
    while read -r n; do
        [ -n "$n" ] || continue
        base=${n#_http._tcp.}
        base=${base#_https._tcp.}
        hit=0
        for p in "${pats[@]}"; do
            case $p in
                \*.*) [[ $base == *".${p#\*.}" ]] && hit=1 ;;
                *) [ "$base" = "$p" ] && hit=1 ;;
            esac
            [ "$hit" = 0 ] || break
        done
        [ "$hit" = 1 ] || out="$out$n"$'\n'
    done < "$names"
    [ -z "$out" ] && return 0
    printf '%s' "$out"
    return 1
}

# fz_iso_key_ok BUILD_ISO: 0 cuando iso/build-iso.sh tiene el modo lab (--lab-key KEYRING), la única
# forma en que la llave solo de laboratorio creada en la etapa 6 puede firmar la ISO: la subllave de versión permanece fijada para toda
# otra compilación. Se verifica en el preflight para que una ejecución que la etapa 8 rechazaría se detenga antes de que las etapas 2-7 hagan
# horas de trabajo, y de nuevo en la etapa 8.
fz_iso_key_ok() {
    grep -qE '^[[:space:]]*--lab-key\) lab_key=' "$1" && return 0
    fz_fail "$1 has no --lab-key mode; the lab-only key made in stage 6 cannot sign the ISO (the release subkey is pinned)"
}

# fz_rc_snapshot ISO_BUILD_LIB: el snapshot de Debian de la rc, TLANIA_DEBIAN_SNAPSHOT de
# iso/lib/iso-build.sh (la etiqueta rc lo congela): exactamente una línea YYYYMMDDTHHMMSSZ, impresa.
# Se verifica en el preflight y la etapa 8 lo pasa como build-iso.sh --snapshot, de modo que la ISO de laboratorio resuelve
# la misma cierre de Debian que la compilación de versión de esa rc.
fz_rc_snapshot() {
    local v
    v=$(sed -n 's/^TLANIA_DEBIAN_SNAPSHOT=//p' "$1")
    if [ "$(printf '%s' "$v" | grep -c .)" -ne 1 ] || ! [[ $v =~ ^[0-9]{8}T[0-9]{6}Z$ ]]; then
        fz_fail "$1 has no single TLANIA_DEBIAN_SNAPSHOT=YYYYMMDDTHHMMSSZ line (the rc's Debian snapshot, FX-95)"
        return 1
    fi
    printf '%s\n' "$v"
}

# fz_artifacts_ok DIR: la salida de deb13.sh contiene .deb, .dsc, .buildinfo y .changes.
fz_artifacts_ok() {
    local ext
    for ext in deb dsc buildinfo changes; do
        compgen -G "$1/*.$ext" >/dev/null || { fz_fail "no .$ext in $1"; return 1; }
    done
}

# fz_git ARGS...: git con el token (cuando GHTOK está definido) mediante un credential helper que
# lo lee del entorno: nunca en argv, nunca en un archivo de configuración.
fz_git() {
    if [ -n "${GHTOK:-}" ]; then
        # shellcheck disable=SC2016  # expanded by git's shell, from the environment
        git -c credential.helper= \
            -c 'credential.helper=!f(){ printf "username=x-access-token\npassword=%s\n" "$GHTOK"; }; f' "$@"
    else
        git "$@"
    fi
}

# --- auxiliares de chroot (etapas 6 y 7) ---------------------------------------------------------
# fz_fresh_dir DIR...: elimina lo que un intento anterior de la etapa dejó en DIR (from-zero.sh
# --from-stage repo|seam tras un fallo): publish.sh rechaza TLANIA_FIRST_RELEASE=true sobre un
# árbol antiguo y debootstrap falla sobre un chroot antiguo. Solo bajo FZ_WORK; los montajes bajo DIR se
# desmontan primero y la eliminación permanece en el sistema de archivos de DIR.
fz_fresh_dir() {
    local d
    for d in "$@"; do
        case $d in "$FZ_WORK"/?*) ;; *) fz_fail "refusing to reset $d (only directories below FZ_WORK)"; return 1 ;; esac
        [ -e "$d" ] || continue
        fz_chroot_umount "$d"
        if awk -v d="$d/" 'index($2, d) == 1 {f = 1} END {exit !f}' "${FZ_PROC_MOUNTS:-/proc/mounts}"; then
            fz_fail "refusing to reset $d: a mount below it is still active"
            return 1
        fi
        rm -rf --one-file-system "$d"
    done
}
# fz_chroot_new DIR: un chroot trixie minbase limpio que resuelve contra el cierre de Debian que incluye la ISO:
# snapshot.debian.org en el TLANIA_DEBIAN_SNAPSHOT de la rc, con las fuentes apt escritas por
# debian_sources de iso/lib/iso-build.sh (trixie + trixie-security, como build-iso.sh), nunca el
# espejo en vivo, de modo que las etapas 6 y 7 instalan las mismas versiones de Debian que la ISO de la etapa 8.
fz_chroot_new() {
    local snap lib=$FZ_DISTRO/iso/lib/iso-build.sh
    fz_fresh_dir "$1" || return 1
    snap=$(fz_rc_snapshot "$lib") || return 1
    # shellcheck source=iso/lib/iso-build.sh
    debootstrap --variant=minbase trixie "$1" "$(. "$lib" && debian_uri debian "$snap")" > "$1.debootstrap.log" 2>&1 ||
        { tail -20 "$1.debootstrap.log" >&2; fz_fail "debootstrap $1"; return 1; }
    # debootstrap deja su espejo en sources.list: se reemplaza por las fuentes deb822 de la ISO
    rm -f "$1/etc/apt/sources.list" "$1"/etc/apt/sources.list.d/*.list "$1"/etc/apt/sources.list.d/*.sources
    # shellcheck source=iso/lib/iso-build.sh
    (. "$lib" && debian_sources "$snap") > "$1/etc/apt/sources.list.d/debian.sources"
}
# fz_chroot_lab_source DIR: el árbol de la etapa 6 montado con bind en solo lectura en /srv/tlania-repo, de confianza
# únicamente mediante el llavero de laboratorio (Signed-By, nunca [trusted=yes]).
fz_chroot_lab_source() {
    mkdir -p "$1/srv/tlania-repo" "$1/etc/apt/keyrings"
    mount --bind "$FZ_WORK/publish" "$1/srv/tlania-repo"
    mount -o remount,bind,ro "$1/srv/tlania-repo"
    cp "$FZ_RUN/lab-keyring.pgp" "$1/etc/apt/keyrings/tlania-lab.pgp"
    printf 'Types: deb\nURIs: file:/srv/tlania-repo/debian\nSuites: %s\nComponents: main\nSigned-By: /etc/apt/keyrings/tlania-lab.pgp\n' \
        "$FZ_SUITE" > "$1/etc/apt/sources.list.d/tlania-lab.sources"
    ! grep -rqs 'trusted=yes\|Trusted: yes' "$1/etc/apt/sources.list" "$1/etc/apt/sources.list.d" ||
        { fz_fail "a source in $1 is marked trusted"; return 1; }
}
# fz_chroot_api_mount DIR: los sistemas de archivos del kernel que esperan apt, dpkg y los scripts de mantenedor
# en un chroot: /proc, un /sys de solo lectura, una instancia privada de devpts en /dev/pts (el registro de apt necesita un
# pty: "E: Can not write log (Is /dev/pts mounted?)" sin ella) y un tmpfs /run vacío, como
# en un sistema arrancado (sin /run/systemd/system: invoke-rc.d y deb-systemd-invoke no inician
# nada). El trap EXIT del llamador ejecuta fz_chroot_umount, también cuando falla un montaje aquí.
fz_chroot_api_mount() {
    mount -t proc -o nosuid,nodev,noexec proc "$1/proc"
    mount -t sysfs -o ro,nosuid,nodev,noexec sysfs "$1/sys"
    mkdir -p "$1/dev/pts"
    mount -t devpts -o newinstance,ptmxmode=0666,mode=0620,gid=5,nosuid,noexec devpts "$1/dev/pts"
    mount -t tmpfs -o mode=0755,nosuid,nodev tmpfs "$1/run"
    install -d -m 1777 "$1/run/lock"
}
fz_chroot_umount() { # DIR: cada montaje bajo DIR, el más profundo primero
    local m
    awk -v d="$1/" 'index($2, d) == 1 {print $2}' "${FZ_PROC_MOUNTS:-/proc/mounts}" | LC_ALL=C sort -r |
        while read -r m; do umount "$m" || umount -l "$m" || true; done
}

# --- etapas ------------------------------------------------------------------------------------

fz_stage_preflight() {
    [ "$(id -u)" = 0 ] || fz_fail "from-zero runs as root on the disposable builder"
    fz_check_os_release /etc/os-release
    fz_iso_key_ok "$FZ_DISTRO/iso/build-iso.sh"
    fz_rc_snapshot "$FZ_DISTRO/iso/lib/iso-build.sh" >/dev/null
    # el árbol de trabajo contiene solo el clon de tlania-distro y el registro de esta ejecución
    local extra
    extra=$(find "$FZ_WORK" -mindepth 1 -maxdepth 1 ! -name src ! -name run | head -5)
    [ -z "$extra" ] || fz_fail "work directory $FZ_WORK is not empty: $extra"
    extra=$(find "$FZ_SRC" -mindepth 1 -maxdepth 1 ! -name tlania-distro | head -5)
    [ -z "$extra" ] || fz_fail "$FZ_SRC holds more than tlania-distro: $extra"
    extra=$(find "$FZ_RUN" -mindepth 1 -maxdepth 1 ! -name from-zero.log ! -name timings.tsv ! -name run.status | head -5)
    [ -z "$extra" ] || fz_fail "results directory $FZ_RUN is not empty: $extra"
    local avail
    avail=$(df --output=avail -BG "$FZ_WORK" | tail -1 | tr -dc 0-9)
    [ "$avail" -ge "${FZ_MIN_DISK_GB:-80}" ] || fz_fail "only ${avail} GB free in $FZ_WORK (need ${FZ_MIN_DISK_GB:-80})"
    fz_note "disk: ${avail} GB free"
    [ "$(timedatectl show -p NTPSynchronized --value 2>/dev/null)" = yes ] ||
        fz_fail "clock not NTP-synchronized (timedatectl)"
    fz_note "clock: $(date -u +%FT%TZ), NTP synchronized"
    /lib64/ld-linux-x86-64.so.2 --help | grep -E 'x86-64-v[0-9]' | tee "$FZ_RUN/cpu-levels.txt"
    # captura de DNS. Instalar tcpdump resuelve deb.debian.org antes de que comience
    # la captura; ese nombre está en la lista permitida de todos modos.
    DEBIAN_FRONTEND=noninteractive apt-get -qq update
    DEBIAN_FRONTEND=noninteractive apt-get -y -qq install --no-install-recommends tcpdump
    nohup tcpdump -n -i any -U -w "$FZ_RUN/dns.pcap" port 53 > "$FZ_RUN/tcpdump.log" 2>&1 < /dev/null &
    echo $! > "$FZ_RUN/tcpdump.pid"
    sleep 2
    kill -0 "$(cat "$FZ_RUN/tcpdump.pid")" || fz_fail "tcpdump did not start ($FZ_RUN/tcpdump.log)"
    fz_note "DNS capture running (pid $(cat "$FZ_RUN/tcpdump.pid"))"
}

fz_stage_bootstrap() {
    local -a pkgs
    mapfile -t pkgs < <(fz_toolchain_list "$FZ_DISTRO/lab/bootstrap-builder.sh")
    [ "${#pkgs[@]}" -gt 0 ]
    fz_note "installing ${#pkgs[@]} toolchain packages (lab/bootstrap-builder.sh TOOLCHAIN) from Debian"
    ! grep -rhsE '^(deb |URIs:)' /etc/apt/sources.list /etc/apt/sources.list.d/ | grep -vE 'debian\.org' ||
        fz_fail "an apt source other than the Debian mirrors is configured"
    export DEBIAN_FRONTEND=noninteractive
    apt-get -qq update
    apt-get -y -qq install --no-install-recommends "${pkgs[@]}" debian-keyring
    dpkg-query -W -f='${Package}\t${Version}\t${Architecture}\n' > "$FZ_RUN/build-env.txt"
    fz_note "build-env.txt: $(wc -l < "$FZ_RUN/build-env.txt") packages"
}

fz_stage_clone() {
    local rc=$FZ_DISTRO/lab/rc-commits.tsv repo tag got comps
    [ -r "$rc" ] || fz_fail "missing $rc (the rc tag and commit of each repository)"
    fz_read_rc "$rc" > /dev/null
    # la regla del workflow de versión: cada repositorio de repo/components.list lleva la etiqueta
    comps=$(sed -e 's/#.*//' -e '/^[[:space:]]*$/d' "$FZ_DISTRO/repo/components.list")
    for repo in $comps; do
        fz_read_rc "$rc" | cut -f1 | grep -qx "$repo" || fz_fail "$repo (repo/components.list) missing from $rc"
    done
    : > "$FZ_RUN/sources.tsv"
    while IFS=$'\t' read -r repo tag _; do
        [ "$tag" = "$FZ_TAG" ] || fz_fail "$rc: $repo is at tag $tag, this run builds $FZ_TAG"
        if [ "$repo" != tlania-distro ]; then
            fz_note "clone $repo @ $tag"
            fz_git clone -q --depth 1 --branch "$tag" "$FZ_GIT_BASE/$repo.git" "$FZ_SRC/$repo"
        fi
        got=$(git -C "$FZ_SRC/$repo" rev-parse 'HEAD^{commit}')
        printf '%s\t%s\n' "$repo" "$got" >> "$FZ_RUN/sources.tsv"
    done < <(fz_read_rc "$rc")
    fz_compare_sources "$rc" "$FZ_RUN/sources.tsv"
    fz_note "sources.tsv equals lab/rc-commits.tsv ($(wc -l < "$FZ_RUN/sources.tsv") repositories)"
}

fz_stage_fetch() {
    local repo base sums iso_name
    # tarballs originales: cada repositorio que los fija en sources/*.sha256
    for repo in "$FZ_SRC"/*; do
        [ -x "$repo/sources/get-orig.sh" ] || continue
        fz_note "upstream tarballs of $(basename "$repo") (sources/get-orig.sh: SHA-256 pinned)"
        mkdir -p "$FZ_WORK/orig/$(basename "$repo")"
        (cd "$repo" && TLANIA_SOUNDS_TOKEN=${GHTOK:-} sources/get-orig.sh "$FZ_WORK/orig/$(basename "$repo")") \
            > "$FZ_RUN/fetch-$(basename "$repo").log" 2>&1 ||
            { tail -20 "$FZ_RUN/fetch-$(basename "$repo").log" >&2; fz_fail "get-orig.sh of $(basename "$repo")"; }
    done
    # netinst de Debian: SHA512SUMS firmado por la llave fijada de Debian CD, luego el sha512 de la ISO
    base=${FZ_NETINST_BASE:-https://cdimage.debian.org/debian-cd/current/amd64/iso-cd}
    mkdir -p "$FZ_WORK/netinst"
    sums=$FZ_WORK/netinst/SHA512SUMS
    curl -fsSL -o "$sums" "$base/SHA512SUMS"
    curl -fsSL -o "$sums.sign" "$base/SHA512SUMS.sign"
    iso_name=$(awk '$2 ~ /^debian-13\.[0-9]+\.[0-9]+-amd64-netinst\.iso$/ {print $2}' "$sums" | head -1)
    [ -n "$iso_name" ] || fz_fail "no debian-13 amd64 netinst in $base/SHA512SUMS"
    curl -fsSL -o "$FZ_WORK/netinst/$iso_name" "$base/$iso_name"
    (
        # shellcheck source=iso/lib/iso-build.sh
        . "$FZ_DISTRO/iso/lib/iso-build.sh"
        gpg --batch --no-default-keyring --keyring /usr/share/keyrings/debian-role-keys.gpg \
            --export "$DEBIAN_CD_FPR" > "$FZ_WORK/netinst/debian-cd-key.gpg"
        [ -s "$FZ_WORK/netinst/debian-cd-key.gpg" ] || die "Debian CD key not in debian-keyring"
        verify_netinst "$FZ_WORK/netinst/debian-cd-key.gpg" "$DEBIAN_CD_FPR" "$sums" "$sums.sign" \
            "$FZ_WORK/netinst/$iso_name"
    )
    printf '%s\n' "$iso_name" > "$FZ_WORK/netinst/NAME"
}

# los paquetes instalados, un nombre por línea (fz_stage_build los compara alrededor de cada compilación)
fz_installed_pkgs() { dpkg-query -W -f='${db:Status-Status} ${Package}\n' | awk '$1 == "installed" {print $2}' | LC_ALL=C sort; }
fz_purge_pkgs() { DEBIAN_FRONTEND=noninteractive apt-get -y -qq purge "$@"; }

fz_stage_build() {
    local repo before new
    mkdir -p "$FZ_RUN/build"
    while read -r repo; do
        [ -f "$FZ_SRC/$repo/.github/ci/deb13.sh" ] || fz_fail "$repo has no .github/ci/deb13.sh"
        before=$(fz_installed_pkgs)
        fz_note "build $repo (.github/ci/deb13.sh)"
        if ! (cd "$FZ_SRC/$repo" && TLANIA_SOUNDS_TOKEN=${GHTOK:-} bash .github/ci/deb13.sh < /dev/null) \
            > "$FZ_RUN/build/$repo.log" 2>&1; then
            tail -30 "$FZ_RUN/build/$repo.log" >&2
            # deb13.sh imprime solo las últimas 40 líneas de una prueba fallida; su salida completa, los
            # registros de compilación y de hermanos permanecen en ci-out, que la reversión del constructor perdería
            mkdir -p "$FZ_RUN/build/$repo-ci-out"
            cp "$FZ_SRC/$repo/ci-out/"*.log "$FZ_SRC/$repo/ci-out/lintian.txt" "$FZ_RUN/build/$repo-ci-out/" 2>/dev/null || true
            fz_fail "deb13.sh of $repo failed (lintian errors stop it too): $FZ_RUN/build/$repo.log"
        fi
        fz_artifacts_ok "$FZ_SRC/$repo/ci-out"
        # deb13.sh copia sus salidas de .. a ci-out y las deja en ..; el paso de hermanos del
        # siguiente repositorio toma todo ../*.deb, así que se eliminan los paquetes binarios
        # (ci-out conserva las copias; los tarballs originales de la etapa 4 permanecen en su sitio)
        find "$FZ_SRC" -mindepth 1 -maxdepth 1 -type f \( -name '*.deb' -o -name '*.ddeb' -o -name '*.udeb' \) -delete
        # cada repositorio se compila y prueba en el sistema desde el que arranca su trabajo de CI: se purga lo que
        # esta compilación instaló (sus paquetes, hermanos, dependencias de prueba), o las pruebas de ciclo de vida
        # del siguiente los verían (un Recommends: instalado conserva un registro de dpkg del nombre)
        new=$(LC_ALL=C comm -13 <(printf '%s\n' "$before") <(fz_installed_pkgs))
        if [ -n "$new" ]; then
            # shellcheck disable=SC2086  # one package name per word
            fz_purge_pkgs $new > "$FZ_RUN/build/$repo.purge.log" 2>&1 ||
                fz_fail "purging the packages the $repo build installed failed: $FZ_RUN/build/$repo.purge.log"
        fi
        cp "$FZ_SRC/$repo/ci-out/lintian.txt" "$FZ_RUN/build/$repo.lintian.txt" 2>/dev/null || true
    done < <(fz_build_order "$FZ_DISTRO/lab/rc-commits.tsv" "$FZ_DISTRO/repo/components.list")
}

# Llave de firma solo de laboratorio: generada aquí, en RAM (/dev/shm), nunca exportada en forma secreta
# fuera de ella, desaparece con la reversión del constructor a "clean".
fz_lab_key() {
    export GNUPGHOME=/dev/shm/tlania-fz-gnupg
    [ -s "$GNUPGHOME/subkey.fpr" ] && return 0
    install -d -m 700 "$GNUPGHOME"
    printf 'personal-digest-preferences SHA512\ncert-digest-algo SHA512\ndigest-algo SHA512\n' > "$GNUPGHOME/gpg.conf"
    (umask 077 && head -c 48 /dev/urandom | base64 -w0 > "$GNUPGHOME/passphrase.txt")
    local g=(gpg --batch --quiet --pinentry-mode loopback --passphrase-file "$GNUPGHOME/passphrase.txt")
    "${g[@]}" --quick-gen-key "Tlania LAB ONLY from-zero key, never for release <lab-only@tlania.invalid>" rsa4096 cert 14d
    local fpr
    fpr=$(gpg --batch --with-colons --list-keys lab-only@tlania.invalid | awk -F: '$1 == "fpr" {print $10; exit}')
    "${g[@]}" --quick-add-key "$fpr" rsa4096 sign 14d
    gpg --batch --with-colons --list-secret-keys "$fpr" | awk -F: '$1 == "ssb" {s = 1} s && $1 == "fpr" {print $10; exit}' \
        > "$GNUPGHOME/subkey.fpr"
    gpg --batch --export "$fpr" > "$FZ_RUN/lab-keyring.pgp"
    fz_note "lab-only key $fpr (signing subkey $(cat "$GNUPGHOME/subkey.fpr")), 14 days, in RAM"
}

fz_stage_repo() {
    local -a outs=()
    local repo
    fz_lab_key
    # un árbol nuevo en cada intento: primero el chroot (monta con bind publish), luego el árbol
    fz_fresh_dir "$FZ_WORK/chroot-repo" "$FZ_WORK/publish" "$FZ_WORK/aptly"
    while read -r repo; do outs+=("$FZ_SRC/$repo/ci-out"); done \
        < <(fz_build_order "$FZ_DISTRO/lab/rc-commits.tsv" "$FZ_DISTRO/repo/components.list")
    rm -rf "$FZ_WORK/artifacts"
    bash "$FZ_DISTRO/repo/collect.sh" "$FZ_WORK/artifacts" "$FZ_WORK/publish/debian/pool" "${outs[@]}"
    mkdir -p "$FZ_WORK/publish"
    TLANIA_APTLY_ROOT=$FZ_WORK/aptly TLANIA_PUBLISH_ROOT=$FZ_WORK/publish \
        TLANIA_SIGNING_KEY_FPR=$(cat "$GNUPGHOME/subkey.fpr") \
        TLANIA_PASSPHRASE_FILE=$GNUPGHOME/passphrase.txt \
        TLANIA_KEYRING=$FZ_RUN/lab-keyring.pgp TLANIA_FIRST_RELEASE=true \
        bash "$FZ_DISTRO/repo/publish.sh" testing "from-zero-$FZ_TAG" "$FZ_WORK/artifacts"
    # apt-get update en un chroot trixie limpio que confía solo en el llavero de laboratorio
    local c=$FZ_WORK/chroot-repo
    fz_chroot_new "$c"
    trap 'fz_chroot_umount "$c"' EXIT
    fz_chroot_lab_source "$c"
    fz_chroot_api_mount "$c"
    chroot "$c" apt-get update 2>&1 | tee "$FZ_RUN/repo-apt-update.log"
    [ "${PIPESTATUS[0]}" = 0 ] || fz_fail "apt-get update failed"
    ! grep -qE '^(W|E):' "$FZ_RUN/repo-apt-update.log" || fz_fail "apt-get update reported warnings or errors"
    fz_chroot_umount "$c"
    trap - EXIT
}

fz_stage_seam() {
    local c=$FZ_WORK/chroot-seam
    fz_chroot_new "$c"
    trap 'fz_chroot_umount "$c"' EXIT
    fz_chroot_lab_source "$c"
    fz_chroot_api_mount "$c"
    printf '#!/bin/sh\nexit 101\n' > "$c/usr/sbin/policy-rc.d"
    chmod 755 "$c/usr/sbin/policy-rc.d"
    chroot "$c" apt-get update -qq 2>&1 | tee "$FZ_RUN/seam-apt-update.log"
    [ "${PIPESTATUS[0]}" = 0 ] || fz_fail "apt-get update failed"
    # las respuestas de paquetes que da la ISO (su preseed incluye este mismo archivo) y que aplica el
    # netinstall: sin ellas la instalación en el chroot no es la que hace la ISO
    local answers=$FZ_DISTRO/iso/preseed/debconf-product.cfg
    [ -s "$answers" ] || fz_fail "no package answers: $answers is missing or empty"
    chroot "$c" debconf-set-selections < "$answers" || fz_fail "debconf-set-selections $answers in the chroot failed"
    chroot "$c" env DEBIAN_FRONTEND=noninteractive apt-get install -y tlania 2>&1 | tee "$FZ_RUN/seam-install.log"
    [ "${PIPESTATUS[0]}" = 0 ] || fz_fail "apt-get install tlania failed (seam-install.log)"
    # apt reporta algunos errores y aun así sale con 0 (el registro que no puede escribir sin /dev/pts)
    ! grep -E '^(W|E):' "$FZ_RUN/seam-apt-update.log" >&2 || fz_fail "apt-get update reported warnings or errors"
    ! grep -E '^E:' "$FZ_RUN/seam-install.log" >&2 || fz_fail "apt reported errors (seam-install.log)"
    # dbconfig-common intentando llegar a una base de datos que ninguna instalación crea (faltó la respuesta de roundcube)
    ! grep -E 'noninteractive fail|ERROR 2002' "$FZ_RUN/seam-install.log" >&2 ||
        fz_fail "dbconfig-common tried a database in the chroot (seam-install.log); the answers of $answers did not apply"
    # shellcheck disable=SC2016  # dpkg-query format, not shell
    chroot "$c" dpkg-query -W -f='${db:Status-Abbrev}\t${Package}\t${Version}\n' > "$FZ_RUN/seam-dpkg.txt"
    ! grep -v '^ii ' "$FZ_RUN/seam-dpkg.txt" | grep . || fz_fail "packages not configured (seam-dpkg.txt)"
    grep -q $'\ttlania\t' "$FZ_RUN/seam-dpkg.txt" || fz_fail "tlania not installed"
    fz_seam_modules_ok "$c"
    fz_chroot_umount "$c"
    trap - EXIT
}

# fz_seam_modules_ok DIR: la pasada de módulos de la instalación en el chroot. El postinst configure
# de tlania-framework difiere los módulos que dpkg solo desempaquetó ("deferred(package not configured yet)")
# y rearma su trigger; la pasada disparada los aplica. Sin MariaDB (un chroot) los
# módulos de FZ_SEAM_QUEUED permanecen pendientes con su SQL en cola (<pkg>.queued) para
# tlania-module-sync.service en el primer arranque: exactamente esos, nada más pendiente.
fz_seam_modules_ok() {
    local c=$1 rc=0 out want got p
    out=$(chroot "$c" tlania-module-sync --check) || rc=$?
    printf '%s\n' "$out" > "$FZ_RUN/seam-module-check.txt"
    want=$(for p in $FZ_SEAM_QUEUED; do printf 'pending: %s (queued SQL)\n' "$p"; done | LC_ALL=C sort)
    got=$(printf '%s\n' "$out" | grep . | LC_ALL=C sort)
    if [ "$got" != "$want" ] || [ "$rc" != "$([ -n "$want" ] && echo 1 || echo 0)" ]; then
        diff <(printf '%s\n' "$want") <(printf '%s\n' "$got") >&2
        fz_fail "tlania-module-sync --check (exit $rc) in the chroot: the pending modules are not exactly the queued SQL of $FZ_SEAM_QUEUED (< expected, > found)"
        return 1
    fi
    # shellcheck disable=SC2086  # one module name per word
    want=$(printf '%s\n' $FZ_SEAM_QUEUED | LC_ALL=C sort)
    got=$(find "$c/var/lib/tlania/modules" -maxdepth 1 -type f -name '*.queued' -printf '%f\n' 2>/dev/null |
        sed 's/\.queued$//' | LC_ALL=C sort)
    if [ "$got" != "$want" ]; then
        fz_fail "queued SQL records (/var/lib/tlania/modules/*.queued) in the chroot: '$(printf '%s' "$got" | tr '\n' ' ')', expected $FZ_SEAM_QUEUED"
        return 1
    fi
    if [ ! -f "$c/usr/lib/systemd/system/tlania-module-sync.service" ] ||
        ! grep -qx 'Wants=tlania-module-sync.service' "$c/usr/lib/systemd/system/mariadb.service.d/tlania-module-sync.conf" 2>/dev/null; then
        fz_fail "no first-boot tlania-module-sync.service wanted by mariadb.service: the queued SQL would never be applied"
        return 1
    fi
    fz_note "module pass: SQL of $FZ_SEAM_QUEUED queued for the first boot (tlania-module-sync.service), every other module applied"
}

fz_stage_iso() {
    local keys=/dev/shm/tlania-fz-keys sub snap
    fz_lab_key
    sub=$(cat "$GNUPGHOME/subkey.fpr")
    # build-iso.sh firma con su subllave de versión fijada a menos que --lab-key nombre el llavero de laboratorio
    # (uid "LAB ONLY ... .invalid", 14 días: lab_key_load de iso/lib/iso-build.sh lo verifica)
    fz_iso_key_ok "$FZ_DISTRO/iso/build-iso.sh"
    # el cierre de Debian del snapshot de la rc, como la compilación de versión
    snap=$(fz_rc_snapshot "$FZ_DISTRO/iso/lib/iso-build.sh")
    install -d -m 700 "$keys"
    (umask 077 && gpg --batch --armor --pinentry-mode loopback --passphrase-file "$GNUPGHOME/passphrase.txt" \
        --export-secret-subkeys "$sub!" > "$keys/tlania-signing-subkey-secret.asc")
    install -m 600 "$GNUPGHOME/passphrase.txt" "$keys/passphrase.txt"
    trap 'rm -rf "$keys"' EXIT
    bash "$FZ_DISTRO/iso/build-iso.sh" --no-container --repo "$FZ_WORK/publish/debian" \
        --out "$FZ_RUN/iso" --keys "$keys" --netinst "$FZ_WORK/netinst/$(cat "$FZ_WORK/netinst/NAME")" \
        --tag "$FZ_TAG" --work "$FZ_WORK/iso-work" --lab-key "$FZ_RUN/lab-keyring.pgp" --snapshot "$snap"
    # las salidas de laboratorio llevan sus propios nombres (build-iso.sh --lab-key), nunca los de versión
    for f in lab-only-SHA256SUMS lab-only-SHA256SUMS.asc lab-only-packages.tsv LAB-ONLY.txt; do
        [ -s "$FZ_RUN/iso/$f" ] || fz_fail "build-iso.sh left no $f"
    done
    for f in SHA256SUMS packages.tsv SOURCES.md; do
        [ ! -e "$FZ_RUN/iso/$f" ] || fz_fail "build-iso.sh left the release name $f in a lab build"
    done
    compgen -G "$FZ_RUN/iso/tlania-*-lab-only-amd64.iso" >/dev/null || fz_fail "build-iso.sh left no lab-only ISO"
    rm -rf "$keys"
    trap - EXIT
}

fz_stage_report() {
    local pid allow=${FZ_EGRESS_ALLOW:-$FZ_DISTRO/lab/egress-allow.txt}
    if [ -s "$FZ_RUN/tcpdump.pid" ]; then
        pid=$(cat "$FZ_RUN/tcpdump.pid")
        kill "$pid" 2>/dev/null || true
        sleep 1
        rm -f "$FZ_RUN/tcpdump.pid"
    fi
    [ -s "$FZ_RUN/dns.pcap" ] || fz_fail "no DNS capture ($FZ_RUN/dns.pcap); a partial run starting after stage 1 has none"
    tcpdump -n -r "$FZ_RUN/dns.pcap" 2>/dev/null | fz_dns_names > "$FZ_RUN/dns-names.txt"
    fz_note "DNS names queried: $(wc -l < "$FZ_RUN/dns-names.txt") (dns-names.txt)"
    # los nombres re-derivados del pcap por tshark deben ser la misma lista
    local outside diff rc=0
    diff=$(fz_dns_cross_check "$FZ_RUN/dns.pcap" "$FZ_RUN/dns-names.txt") || rc=$?
    case $rc in
        0) fz_note "dns-names.txt = the query names tshark reads from dns.pcap" ;;
        2) fz_note "tshark absent: dns-names.txt not cross-checked against dns.pcap" ;;
        *) printf '%s\n' "$diff" > "$FZ_RUN/dns-names-diff.txt"
           fz_fail "dns-names.txt differs from the query names of dns.pcap (tshark; dns-names-diff.txt): $(printf '%s' "$diff" | tr '\n' ' ')" || return 1 ;;
    esac
    if ! outside=$(fz_egress_check "$allow" "$FZ_RUN/dns-names.txt"); then
        printf '%s\n' "$outside" > "$FZ_RUN/dns-outside-allow.txt"
        fz_fail "DNS names outside $(basename "$allow"): $(printf '%s' "$outside" | tr '\n' ' ')"
    fi
    fz_note "every DNS name is on $(basename "$allow")"
}
