# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# shellcheck shell=bash
# Stages of lab/from-zero.sh (T19.1b, S15). Sourced by from-zero.sh, never run.
#
# Each stage fz_stage_<name> runs in a subshell under `set -e`; every build step is an existing
# script, called, never reimplemented:
#   bootstrap  the TOOLCHAIN list of lab/bootstrap-builder.sh (T13.2; that script drives the
#              guest over SSH from the dev machine, so here its package list is read and
#              installed locally with apt from the Debian mirrors)
#   fetch      sources/get-orig.sh of every repository that has one (pinned SHA-256 files);
#              the netinst through verify_netinst of iso/lib/iso-build.sh (pinned Debian CD key)
#   build      .github/ci/deb13.sh of every repository (the only build entry)
#   repo       repo/collect.sh + repo/publish.sh (T16.2/T16.3: suite tlania-13-testing, main)
#   iso        iso/build-iso.sh (T17.1) --lab-key, --snapshot of the rc (TLANIA_DEBIAN_SNAPSHOT, FX-95)
# The fz_* helpers below the stages are pure shell + coreutils so lab/tests can drive them.
#
# Variables set by from-zero.sh: FZ_DISTRO (the tlania-distro clone), FZ_WORK, FZ_SRC (clones),
# FZ_RUN (results, kept), FZ_TAG (the rc tag), FZ_GIT_BASE (https://github.com/<org>).
# Optional environment: GHTOK (read-only GitHub token for private repositories, from
# run-from-zero.sh's stdin; used through a git credential helper and TLANIA_SOUNDS_TOKEN,
# never in argv or a log; tlania-sounds-es-mx's get-orig.sh keeps it briefly in a 0600 mktemp
# header file it deletes), FZ_MIN_DISK_GB (default 80), FZ_NETINST_BASE (default the current
# Debian amd64 netinst directory on cdimage.debian.org), FZ_EGRESS_ALLOW. Tests only:
# FZ_PROC_MOUNTS, the mount table read by the chroot helpers (default /proc/mounts).

FZ_SUITE=tlania-13-testing
FZ_FIRST_BUILT="tlania-asterisk tlania-release tlania-framework"
# Modules whose install SQL tlania-module-sync of tlania-framework queues for the first boot in
# the stage 7 chroot (tlania-dbprocess: MariaDB not running): their db.info creates databases
# (meetme, endpointconfig). The unit tlania-module-sync.service applies it once MariaDB starts.
# Every other module is applied by the chroot install itself.
FZ_SEAM_QUEUED="tlania-endpointconfig2 tlania-pbx"

fz_note() { printf 'from-zero: %s\n' "$*"; }
fz_fail() { printf 'from-zero: ERROR: %s\n' "$*" >&2; return 1; }

# --- helpers (tested by lab/tests/from_zero_helpers_test.sh) -------------------------------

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

# fz_toolchain_list FILE: the words of the TOOLCHAIN=( ... ) array of lab/bootstrap-builder.sh.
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

# fz_read_rc TSV: "repo<TAB>tag<TAB>commit" rows of lab/rc-commits.tsv (comments and a header
# row starting with "repo" skipped); fails on a malformed row.
fz_read_rc() {
    awk -F '\t' '
        /^#/ || /^[[:space:]]*$/ || (NR == 1 && $1 == "repo") {next}
        NF != 3 || $1 !~ /^[A-Za-z0-9][A-Za-z0-9_.-]*$/ || $2 !~ /^[A-Za-z0-9][A-Za-z0-9._+-]*$/ ||
            $3 !~ /^[0-9a-f]{40}$/ {printf "malformed row %d of %s\n", NR, FILENAME > "/dev/stderr"; bad = 1; next}
        {print $1 "\t" $2 "\t" $3}
        END {exit bad}' "$1"
}

# fz_compare_sources RC SOURCES: SOURCES ("repo<TAB>commit") names exactly the repositories and
# commits of RC; prints the differences.
fz_compare_sources() {
    local want
    want=$(fz_read_rc "$1" | cut -f1,3 | LC_ALL=C sort) || return 1
    if ! diff <(printf '%s\n' "$want") <(LC_ALL=C sort "$2") >&2; then
        fz_fail "sources.tsv differs from $1 (< rc-commits, > cloned)"
        return 1
    fi
}

# fz_build_order RC COMPONENTS_LIST: tlania-asterisk, tlania-release, tlania-framework first,
# then the other repositories of RC in the order of repo/components.list, then any repository
# of RC not in that list (tlania-distro is never built: it ships no package).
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

# fz_dns_names: query names from `tcpdump -n -r` text on stdin, sorted, unique, no final dot.
fz_dns_names() {
    grep -oE ' (A|AAAA|SRV|HTTPS|SVCB|CNAME|PTR|TXT|MX|NS|SOA)\? [^ ]+' |
        awk '{print $2}' | sed 's/\.$//' | tr '[:upper:]' '[:lower:]' | LC_ALL=C sort -u
}

# fz_pcap_names PCAP: the query names of PCAP as tshark ($FZ_TSHARK, default tshark) decodes them,
# independently of the tcpdump text fz_dns_names reads: every question of every query (any
# type), lower-case, no final dot, sorted, unique.
fz_pcap_names() {
    "${FZ_TSHARK:-tshark}" -n -r "$1" -Y 'dns.flags.response==0' -T fields -e dns.qry.name 2>/dev/null |
        tr ',' '\n' | sed 's/\.$//' | tr '[:upper:]' '[:lower:]' | sed '/^$/d' | LC_ALL=C sort -u
}

# fz_dns_cross_check PCAP NAMES: 0 when the tshark names of PCAP equal the NAMES file; 1 with the
# differences printed ("+NAME" only in the capture, "-NAME" only in NAMES); 2 without tshark.
fz_dns_cross_check() {
    local d
    command -v "${FZ_TSHARK:-tshark}" >/dev/null 2>&1 || return 2
    d=$(LC_ALL=C comm -3 <(fz_pcap_names "$1") <(LC_ALL=C sort -u "$2") | sed -e 's/^\t/-/' -e 's/^\([^-]\)/+\1/')
    [ -z "$d" ] || { printf '%s\n' "$d"; return 1; }
}

# fz_egress_check ALLOW NAMES: prints the names outside ALLOW; non-zero when there are any.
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

# fz_iso_key_ok BUILD_ISO: 0 when iso/build-iso.sh has the lab mode (--lab-key KEYRING), the only
# way the lab-only key made in stage 6 can sign the ISO: the release subkey stays pinned for every
# other build. Checked in preflight so a run that stage 8 would refuse stops before stages 2-7 do
# hours of work, and again in stage 8.
fz_iso_key_ok() {
    grep -qE '^[[:space:]]*--lab-key\) lab_key=' "$1" && return 0
    fz_fail "$1 has no --lab-key mode; the lab-only key made in stage 6 cannot sign the ISO (the release subkey is pinned)"
}

# fz_rc_snapshot ISO_BUILD_LIB: the rc's Debian snapshot, TLANIA_DEBIAN_SNAPSHOT of
# iso/lib/iso-build.sh (FX-95; the rc tag freezes it): exactly one YYYYMMDDTHHMMSSZ line, printed.
# Checked in preflight and passed by stage 8 as build-iso.sh --snapshot, so the lab ISO resolves
# the same Debian closure as the release build of that rc.
fz_rc_snapshot() {
    local v
    v=$(sed -n 's/^TLANIA_DEBIAN_SNAPSHOT=//p' "$1")
    if [ "$(printf '%s' "$v" | grep -c .)" -ne 1 ] || ! [[ $v =~ ^[0-9]{8}T[0-9]{6}Z$ ]]; then
        fz_fail "$1 has no single TLANIA_DEBIAN_SNAPSHOT=YYYYMMDDTHHMMSSZ line (the rc's Debian snapshot, FX-95)"
        return 1
    fi
    printf '%s\n' "$v"
}

# fz_artifacts_ok DIR: the deb13.sh output holds .deb, .dsc, .buildinfo and .changes.
fz_artifacts_ok() {
    local ext
    for ext in deb dsc buildinfo changes; do
        compgen -G "$1/*.$ext" >/dev/null || { fz_fail "no .$ext in $1"; return 1; }
    done
}

# fz_git ARGS...: git with the token (when GHTOK is set) through a credential helper that
# reads it from the environment: never in argv, never in a config file.
fz_git() {
    if [ -n "${GHTOK:-}" ]; then
        # shellcheck disable=SC2016  # expanded by git's shell, from the environment
        git -c credential.helper= \
            -c 'credential.helper=!f(){ printf "username=x-access-token\npassword=%s\n" "$GHTOK"; }; f' "$@"
    else
        git "$@"
    fi
}

# --- chroot helpers (stages 6 and 7) ---------------------------------------------------------
# fz_fresh_dir DIR...: remove what an earlier attempt of the stage left in DIR (from-zero.sh
# --from-stage repo|seam after a failure): publish.sh refuses TLANIA_FIRST_RELEASE=true on an
# old tree and debootstrap fails on an old chroot. Only below FZ_WORK; the mounts below DIR are
# taken down first and the removal stays on DIR's file system.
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
# fz_chroot_new DIR: clean trixie minbase resolving against the Debian closure the ISO ships:
# snapshot.debian.org at the rc's TLANIA_DEBIAN_SNAPSHOT, the apt sources written by
# debian_sources of iso/lib/iso-build.sh (trixie + trixie-security, as build-iso.sh), never the
# live mirror, so stages 6 and 7 install the same Debian versions as the stage 8 ISO.
fz_chroot_new() {
    local snap lib=$FZ_DISTRO/iso/lib/iso-build.sh
    fz_fresh_dir "$1" || return 1
    snap=$(fz_rc_snapshot "$lib") || return 1
    # shellcheck source=iso/lib/iso-build.sh
    debootstrap --variant=minbase trixie "$1" "$(. "$lib" && debian_uri debian "$snap")" > "$1.debootstrap.log" 2>&1 ||
        { tail -20 "$1.debootstrap.log" >&2; fz_fail "debootstrap $1"; return 1; }
    # debootstrap leaves its mirror in sources.list: replaced by the ISO's deb822 sources
    rm -f "$1/etc/apt/sources.list" "$1"/etc/apt/sources.list.d/*.list "$1"/etc/apt/sources.list.d/*.sources
    # shellcheck source=iso/lib/iso-build.sh
    (. "$lib" && debian_sources "$snap") > "$1/etc/apt/sources.list.d/debian.sources"
}
# fz_chroot_lab_source DIR: the stage 6 tree bind-mounted read-only at /srv/tlania-repo, trusted
# through the lab keyring only (Signed-By, never [trusted=yes]).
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
# fz_chroot_api_mount DIR: the kernel file systems apt, dpkg and the maintainer scripts expect
# in a chroot: /proc, a read-only /sys, a private devpts instance at /dev/pts (apt's log needs a
# pty: "E: Can not write log (Is /dev/pts mounted?)" without it) and an empty tmpfs /run, as
# on a booted system (no /run/systemd/system: invoke-rc.d and deb-systemd-invoke start
# nothing). The caller's EXIT trap runs fz_chroot_umount, also when a mount here fails.
fz_chroot_api_mount() {
    mount -t proc -o nosuid,nodev,noexec proc "$1/proc"
    mount -t sysfs -o ro,nosuid,nodev,noexec sysfs "$1/sys"
    mkdir -p "$1/dev/pts"
    mount -t devpts -o newinstance,ptmxmode=0666,mode=0620,gid=5,nosuid,noexec devpts "$1/dev/pts"
    mount -t tmpfs -o mode=0755,nosuid,nodev tmpfs "$1/run"
    install -d -m 1777 "$1/run/lock"
}
fz_chroot_umount() { # DIR: every mount below DIR, deepest first
    local m
    awk -v d="$1/" 'index($2, d) == 1 {print $2}' "${FZ_PROC_MOUNTS:-/proc/mounts}" | LC_ALL=C sort -r |
        while read -r m; do umount "$m" || umount -l "$m" || true; done
}

# --- stages ------------------------------------------------------------------------------------

fz_stage_preflight() {
    [ "$(id -u)" = 0 ] || fz_fail "from-zero runs as root on the disposable builder"
    fz_check_os_release /etc/os-release
    fz_iso_key_ok "$FZ_DISTRO/iso/build-iso.sh"
    fz_rc_snapshot "$FZ_DISTRO/iso/lib/iso-build.sh" >/dev/null
    # the work tree holds only the tlania-distro clone and this run's log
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
    # DNS capture (the T3.13 method). Installing tcpdump itself resolves deb.debian.org before
    # the capture starts; that name is on the allow list anyway.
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
    [ -r "$rc" ] || fz_fail "missing $rc (written by T19.1)"
    fz_read_rc "$rc" > /dev/null
    # the release workflow's rule: every repository of repo/components.list carries the tag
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
    # upstream tarballs: every repository that pins them in sources/*.sha256
    for repo in "$FZ_SRC"/*; do
        [ -x "$repo/sources/get-orig.sh" ] || continue
        fz_note "upstream tarballs of $(basename "$repo") (sources/get-orig.sh: SHA-256 pinned)"
        mkdir -p "$FZ_WORK/orig/$(basename "$repo")"
        (cd "$repo" && TLANIA_SOUNDS_TOKEN=${GHTOK:-} sources/get-orig.sh "$FZ_WORK/orig/$(basename "$repo")") \
            > "$FZ_RUN/fetch-$(basename "$repo").log" 2>&1 ||
            { tail -20 "$FZ_RUN/fetch-$(basename "$repo").log" >&2; fz_fail "get-orig.sh of $(basename "$repo")"; }
    done
    # Debian netinst: SHA512SUMS signed by the pinned Debian CD key, then the ISO's sha512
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

# the installed packages, one name per line (fz_stage_build compares them around each build)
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
            # deb13.sh prints only the last 40 lines of a failing test; its full output, the
            # build and sibling logs stay in ci-out, which the builder's revert would lose
            mkdir -p "$FZ_RUN/build/$repo-ci-out"
            cp "$FZ_SRC/$repo/ci-out/"*.log "$FZ_SRC/$repo/ci-out/lintian.txt" "$FZ_RUN/build/$repo-ci-out/" 2>/dev/null || true
            fz_fail "deb13.sh of $repo failed (lintian errors stop it too): $FZ_RUN/build/$repo.log"
        fi
        fz_artifacts_ok "$FZ_SRC/$repo/ci-out"
        # deb13.sh copies its outputs from .. into ci-out and leaves them in ..; the next
        # repository's sibling step takes every ../*.deb, so remove the binary packages
        # (ci-out keeps the copies; the upstream tarballs of stage 4 stay in place)
        find "$FZ_SRC" -mindepth 1 -maxdepth 1 -type f \( -name '*.deb' -o -name '*.ddeb' -o -name '*.udeb' \) -delete
        # every repository builds and tests on the system its CI job starts from: purge what
        # this build installed (its packages, siblings, test dependencies), or the next one's
        # lifecycle tests see them (an installed Recommends: keeps a dpkg record of the name)
        new=$(LC_ALL=C comm -13 <(printf '%s\n' "$before") <(fz_installed_pkgs))
        if [ -n "$new" ]; then
            # shellcheck disable=SC2086  # one package name per word
            fz_purge_pkgs $new > "$FZ_RUN/build/$repo.purge.log" 2>&1 ||
                fz_fail "purging the packages the $repo build installed failed: $FZ_RUN/build/$repo.purge.log"
        fi
        cp "$FZ_SRC/$repo/ci-out/lintian.txt" "$FZ_RUN/build/$repo.lintian.txt" 2>/dev/null || true
    done < <(fz_build_order "$FZ_DISTRO/lab/rc-commits.tsv" "$FZ_DISTRO/repo/components.list")
}

# Lab-only signing key: generated here, in RAM (/dev/shm), never exported in secret form
# outside it, gone with the rollback of the builder to "clean".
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
    # a new tree on every attempt: the chroot first (it bind-mounts publish), then the tree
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
    # apt-get update in a clean trixie chroot that trusts only the lab keyring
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
    # the package answers the ISO gives (its preseed includes this very file) and the
    # netinstall applies: without them the chroot install is not the one the ISO makes
    local answers=$FZ_DISTRO/iso/preseed/debconf-product.cfg
    [ -s "$answers" ] || fz_fail "no package answers: $answers is missing or empty"
    chroot "$c" debconf-set-selections < "$answers" || fz_fail "debconf-set-selections $answers in the chroot failed"
    chroot "$c" env DEBIAN_FRONTEND=noninteractive apt-get install -y tlania 2>&1 | tee "$FZ_RUN/seam-install.log"
    [ "${PIPESTATUS[0]}" = 0 ] || fz_fail "apt-get install tlania failed (seam-install.log)"
    # apt reports some errors and still exits 0 (the log it cannot write without /dev/pts)
    ! grep -E '^(W|E):' "$FZ_RUN/seam-apt-update.log" >&2 || fz_fail "apt-get update reported warnings or errors"
    ! grep -E '^E:' "$FZ_RUN/seam-install.log" >&2 || fz_fail "apt reported errors (seam-install.log)"
    # dbconfig-common reaching for a database no install makes (the roundcube answer missed)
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

# fz_seam_modules_ok DIR: the module pass of the chroot install. tlania-framework's postinst
# configure defers the modules dpkg has only unpacked ("deferred(package not configured yet)")
# and re-arms its trigger; the triggered pass applies them. Without MariaDB (a chroot) the
# modules of FZ_SEAM_QUEUED stay pending with their SQL queued (<pkg>.queued) for
# tlania-module-sync.service at the first boot: exactly those, nothing else pending.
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
    # build-iso.sh signs with its pinned release subkey unless --lab-key names the lab keyring
    # (uid "LAB ONLY ... .invalid", 14 days: lab_key_load of iso/lib/iso-build.sh checks it)
    fz_iso_key_ok "$FZ_DISTRO/iso/build-iso.sh"
    # the Debian closure of the rc's snapshot, as the release build (FX-95)
    snap=$(fz_rc_snapshot "$FZ_DISTRO/iso/lib/iso-build.sh")
    install -d -m 700 "$keys"
    (umask 077 && gpg --batch --armor --pinentry-mode loopback --passphrase-file "$GNUPGHOME/passphrase.txt" \
        --export-secret-subkeys "$sub!" > "$keys/tlania-signing-subkey-secret.asc")
    install -m 600 "$GNUPGHOME/passphrase.txt" "$keys/passphrase.txt"
    trap 'rm -rf "$keys"' EXIT
    bash "$FZ_DISTRO/iso/build-iso.sh" --no-container --repo "$FZ_WORK/publish/debian" \
        --out "$FZ_RUN/iso" --keys "$keys" --netinst "$FZ_WORK/netinst/$(cat "$FZ_WORK/netinst/NAME")" \
        --tag "$FZ_TAG" --work "$FZ_WORK/iso-work" --lab-key "$FZ_RUN/lab-keyring.pgp" --snapshot "$snap"
    # lab outputs carry their own names (build-iso.sh --lab-key), never the release ones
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
    # T19.8: the names re-derived from the pcap by tshark must be the same list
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
