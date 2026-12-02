#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# iso-build.sh: functions shared by iso/build-iso.sh and its tests (T17.1). Sourced, never run.
#
# Every function here is pure shell + coreutils + gpgv/gpg + python3, so the tests can drive
# it in the tlania/deb-build:13 image without network, docker or root.

# Debian CD signing key, "Debian CD signing key <debian-cd@lists.debian.org>", rsa4096
# 2011-01-05. Confirmed on 2026-11-21 against https://www.debian.org/CD/verify (the key that
# signs SHA512SUMS of the current releases; the 2009 key 1046 0DAD ... is not used for 13.x).
# shellcheck disable=SC2034 # constants for the scripts that source this file
DEBIAN_CD_FPR=DF9B9C49EAA9298432589D76DA87E80D6294BE9B
# Tlania archive key (primary, certify-only; signing subkey F6122142 67D887A1 4FCB03FA
# 8FB57350 DD0CF4F7), the S-KEY outcome (D35). Same value as tlania-release's tests.
TLANIA_KEY_FPR=A6D248297AB2E6CEE70A5C5E755FC7779BC99E1A
# its release signing subkey: the only key build-iso.sh signs with outside the lab mode
TLANIA_SUBKEY=F612214267D887A14FCB03FA8FB57350DD0CF4F7

# Pool layout (D43): two repositories with different Origins, shipped as opaque tar files
# (S-ISO stall 2: d-i's apt-cdrom walks the whole medium and fails on signed dists/ trees).
# shellcheck disable=SC2034
POOL_TLANIA_SUITE=tlania-13-testing
# shellcheck disable=SC2034
POOL_TLANIA_ORIGIN=Tlania
# shellcheck disable=SC2034
POOL_DEBIAN_SUITE=trixie-tlania-iso
# shellcheck disable=SC2034
POOL_DEBIAN_ORIGIN=Tlania-ISO-Debian

# Debian archive of the closure (FX-95). A release build reads trixie and trixie-security from
# snapshot.debian.org at one timestamp (build-iso.sh --snapshot), so the same inputs resolve the
# same files on any later day; the live deb.debian.org is for development builds only
# (--no-snapshot-dev) and for lab builds. TLANIA_DEBIAN_SNAPSHOT is the snapshot of the release
# being prepared: the rc tag freezes it, the release build passes it as --snapshot and from-zero
# stage 8 builds with it. 20261123T160000Z (checked 2026-11-23): trixie Version 13.8, Release
# Date Sat, 21 Nov 2026 09:15:44 UTC; trixie-security Date Mon, 23 Nov 2026 14:12:46 UTC (kernel
# 6.12.118, krb5 +deb13u2). It must be later than the point release of the --netinst (the FX-90
# gate refuses an older pool) and later than every security update the ISO must carry.
# shellcheck disable=SC2034
TLANIA_DEBIAN_SNAPSHOT=20261123T160000Z

die()  { printf 'build-iso: ERROR: %s\n' "$*" >&2; exit 1; }
step() { printf '\n[%s] == %s\n' "$(date -u +%H:%M:%S)" "$*"; }
note() { printf 'build-iso: %s\n' "$*"; }

# primary_fpr KEYRING: fingerprint of the first primary key in a binary or armored keyring.
primary_fpr() {
    gpg --batch --no-default-keyring --with-colons --show-keys "$1" 2>/dev/null |
        awk -F: '$1 == "pub" {p = 1; next} p && $1 == "fpr" {print $10; exit}'
}

# verify_netinst KEYRING PINNED_FPR SUMS SIG ISO
# Signature first: SUMS must carry a VALIDSIG whose primary key is PINNED_FPR; only then is the
# line for basename(ISO) read from SUMS and compared with the ISO's own sha512.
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

# keyring_from_deb DEB OUT: extract /usr/share/keyrings/tlania-archive-keyring.pgp from the
# tlania-archive-keyring package and check its primary fingerprint against the pin.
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

# --- Debian archive: snapshot.debian.org or the live mirror (FX-95) ---------------------------

# snapshot_check STAMP [NOW]: dies unless STAMP is a snapshot.debian.org timestamp
# (YYYYMMDDTHHMMSSZ) of a real UTC time not later than NOW (epoch seconds, default now). A later
# stamp is refused: snapshot.debian.org serves the newest snapshot before it, and until that time
# has passed newer snapshots still appear, so the closure would still move.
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

# debian_archive STAMP [PIN]: where the Debian packages come from, one line (build.log,
# packages.tsv, SOURCES.md, SBOM). An empty STAMP is the live mirror; a PIN (given only by a
# --snapshot-dev-override build) flags a STAMP other than the rc pin as not a release build.
debian_archive() {
    if [ -z "$1" ]; then echo "deb.debian.org live mirror, no snapshot (development build, not reproducible)"
    elif [ -n "${2:-}" ] && [ "$2" != "$1" ]; then
        echo "snapshot.debian.org $1, differs from the rc pin $2: development build, not a release build"
    else echo "snapshot.debian.org $1"; fi
}

# debian_uri ARCHIVE STAMP: base URI of ARCHIVE (debian | debian-security) at STAMP, or live.
debian_uri() {
    if [ -n "$2" ]; then echo "https://snapshot.debian.org/archive/$1/$2"
    else echo "http://deb.debian.org/$1"; fi
}

# debian_sources STAMP: deb822 sources of trixie + trixie-security (main, non-free-firmware),
# trusted through the Debian archive keyring only. With a snapshot, Check-Valid-Until: no on
# trixie-security alone: its Release expires 7 days after its Date, so an older snapshot is
# expired; trixie's Release has no Valid-Until (round 4/5 lists, 2026-11-23). The signature is
# still checked.
debian_sources() {
    local extra=''
    [ -z "$1" ] || extra=$'\nCheck-Valid-Until: no'
    printf 'Types: deb\nURIs: %s\nSuites: trixie\nComponents: main non-free-firmware\nSigned-By: /usr/share/keyrings/debian-archive-keyring.pgp\n\n' \
        "$(debian_uri debian "$1")"
    printf 'Types: deb\nURIs: %s\nSuites: trixie-security\nComponents: main non-free-firmware\nSigned-By: /usr/share/keyrings/debian-archive-keyring.pgp%s\n' \
        "$(debian_uri debian-security "$1")" "$extra"
}

# sources_archive_note SOURCES_MD STAMP [PIN]: inserts the "Archivo de Debian" section (SOURCES.md is
# Spanish) before "## Paquetes": the snapshot the Debian rows were taken from, or the live mirror.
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

# sbom_archive_note SPDX_JSON STAMP [PIN]: creationInfo.comment naming the Debian archive (iso/sbom.sh
# writes one "created" line; the comment goes right after it). STAMP is checked by snapshot_check,
# so the value needs no JSON escaping.
sbom_archive_note() {
    local f=$1 c
    c="Debian packages: $(debian_archive "$2" "${3:-}")"
    [ -z "$2" ] || c="$c, https://snapshot.debian.org/archive/debian/$2/ (trixie) and https://snapshot.debian.org/archive/debian-security/$2/ (trixie-security)"
    [ "$(grep -c '^    "created": ' "$f")" -eq 1 ] || die "$f: expected one creationInfo.created line"
    awk -v c="$c" '{print} /^    "created": / {printf "    \"comment\": \"%s\",\n", c}' "$f" > "$f.new" &&
        mv "$f.new" "$f"
}

# --- lab mode (build-iso.sh --lab-key KEYRING, T19.1b stage 8) --------------------------------
# A from-zero lab run signs its repository with a throwaway key made on the builder (stage 6 of
# lab/from-zero.sh). Only for that build, build-iso.sh signs with that key's subkey instead of
# the pinned TLANIA_SUBKEY, ships that keyring on the disc instead of the pinned one, and marks
# the ISO LAB ONLY (volume id, file name, /LAB-ONLY.txt). The pins above never change.
# shellcheck disable=SC2034
LAB_VOLID=TLANIA-LAB-ONLY-AMD64
# The public Tlania archive keyring (the /usr/share/keyrings/tlania-archive-keyring.pgp of
# tlania-archive-keyring 0.1.0~alpha3, sha256 f2ec378c...1b73b34e; single tlaniapbx UID, FX-44): primary TLANIA_KEY_FPR,
# subkey TLANIA_SUBKEY. lab_key_load reads the release keygrips from it (fail closed when its
# fingerprints are not the pins), so release key material rebound under a new fingerprint is
# refused too.
TLANIA_RELEASE_KEYRING=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/tlania-archive-keyring.pgp
LAB_MAX_DAYS=31

# lab_key_load KEYRING: accepts KEYRING (binary or armored public keyring) only when it is a
# lab key: exactly one primary key; no primary key or subkey whose fingerprint is a pinned release
# one (TLANIA_KEY_FPR, TLANIA_SUBKEY) or whose keygrip (the key material, whatever the creation
# time) is one of the keys of TLANIA_RELEASE_KEYRING: a lab key bound to release key material is
# refused;
# every uid carries "LAB ONLY" and exactly one e-mail address <...>, in the reserved .invalid
# domain; the primary key expires within
# LAB_MAX_DAYS days and has not expired; exactly one usable signing subkey. Sets LAB_KEY_FPR
# and LAB_SUBKEY_FPR; dies otherwise. gpg runs in a scratch home (no trust database touched).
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
    # the release keyring must be the pinned key (primary + subkey), else nothing is trusted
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

# lab_keyring_install KEYRING OUT: the lab keyring as a binary keyring (gpgv needs one).
lab_keyring_install() {
    if head -c 64 "$1" | grep -q -- '-----BEGIN PGP'; then
        gpg --batch --yes --dearmor -o "$2" "$1" || die "cannot dearmor $1"
    else
        cp "$1" "$2"
    fi
}

# Names of the lab outputs in --out (never the release names SHA256SUMS, packages.tsv, ...)
# shellcheck disable=SC2034
LAB_OUT_PREFIX=lab-only-
# Release artifacts a lab build refuses to share an --out with, and the reverse.
RELEASE_OUT_FILES="SHA256SUMS SHA256SUMS.asc packages.tsv netinst-packages.tsv SOURCES.md tlania-archive-keyring.asc"
LAB_OUT_FILES="LAB-ONLY.txt lab-only-SHA256SUMS lab-only-SHA256SUMS.asc lab-only-packages.tsv lab-only-netinst-packages.tsv lab-only-SOURCES.md tlania-lab-keyring.asc"

# out_dir_check OUT MODE: MODE lab refuses an OUT holding release artifacts (a release ISO or a
# RELEASE_OUT_FILES name); MODE release refuses one holding lab artifacts.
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

# lab_marker_text KEY_FPR SUBKEY_FPR: /LAB-ONLY.txt of a lab ISO (also left next to it).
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

# product_version DEBVER: the product version of a tlania-release Debian version (FX-61), the
# spelling of the release tags (TAG_RE in .github/workflows/release.yml): 0.1.0~alpha3 ->
# 0.1.0-alpha.3, ~betaN -> -beta.N, ~rcN -> -rcN; an epoch is dropped. A trailing "+N" is a
# packaging revision of the same product version (0.1.0~alpha3+1 -> 0.1.0-alpha.3): the apt pool
# is append-only, so a fixed package needs a new Debian version. Anything else dies.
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

# product_names DIR: PRODUCT_VERSION, ISO_NAME and DEFAULT_TAG from the one tlania-release
# package among the .deb files of DIR (its file name: dpkg's name_version_arch.deb, or apt's
# with the epoch as %3a), so no dpkg-deb is needed on the host.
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
    # shellcheck disable=SC2034 # used by the scripts that source this file
    ISO_NAME=tlania-$PRODUCT_VERSION-amd64.iso DEFAULT_TAG=v$PRODUCT_VERSION
}

# deb_row ORIGIN DEB: one packages.tsv row (6 columns, see iso/sbom.sh) for a .deb file.
deb_row() {
    local origin=$1 deb=$2 name ver src srcver sum
    name=$(deb_field "$deb" Package) ver=$(deb_field "$deb" Version) src=$(deb_field "$deb" Source)
    # shellcheck disable=SC2015  # C must run when either test fails
    [ -n "$name" ] && [ -n "$ver" ] || die "not a .deb: $deb"
    srcver=$ver
    if [ -z "$src" ]; then src=$name
    elif [[ $src =~ ^([^ ]+)\ \((.+)\)$ ]]; then src=${BASH_REMATCH[1]} srcver=${BASH_REMATCH[2]}
    fi
    sum=$(sha256sum < "$deb" | cut -d' ' -f1)
    printf '%s\t%s\t%s\t%s\t%s\t%s\n' "$name" "$ver" "$origin" "$sum" "$src" "$srcver"
}

# sha256_index PACKAGES...: "name_version_arch.deb<TAB>sha256" for every stanza of the given
# Packages files (apt's archive file name: the epoch colon written as %3a).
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
# URIS is apt-get --print-uris output ('URI' file size hash); INDEX is sha256_index of the
# Packages files apt verified (Debian: through the signed InRelease). Every URI must start
# with one of the three source URIs (else: third origin, the build dies naming the package),
# every file must be in DIR with the sha256 of the index. Prints "origin<TAB>file" per entry.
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
        # apt prints no hash at all for an index without MD5Sum fields (trixie-security, seen
        # 2026-11-22); the hash that counts is the SHA256 of the signed index, checked below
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

# write_cpio_newc OUT.gz ROOTDIR: gzip'ed newc cpio of ROOTDIR (files owned by 0:0), for the
# extra initrd that carries the preseed. python3 because the build image has no cpio.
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

# md5sum_update ORIG_MD5 STAGE OUT: md5sum.txt of the final tree in the netinst's
# "hash  ./path" format (what d-i's cdrom-checker reads). STAGE holds every file the remaster
# adds or replaces, at its ISO path; all other files are the netinst's own bytes, so their
# lines are kept. Debian's exclusions stay as they are (isolinux/, the firmware/ links,
# .disk/mkisofs, md5sum.txt itself): a staged file under isolinux/ gets no line either.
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

# apt_root_init R: an unprivileged apt state tree under R (no chroot, no root): empty dpkg
# status, own lists, caches and sources. Callers use: APT_CONFIG=R/apt.conf apt-get ...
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

# resolve_set R OUT PKG...: apt-get --print-uris install of PKG... against an empty system;
# appends the URI lines to OUT. A package apt cannot find makes the build die naming it.
resolve_set() {
    local r=$1 out=$2 log missing
    shift 2
    log=$(mktemp)
    if ! APT_CONFIG=$r/apt.conf apt-get -qq -y --print-uris install "$@" > "$log.uris" 2> "$log"; then
        missing=$(sed -nE "s/^E: (Unable to locate package |Package '?)([^ ']+).*/\2/p; s/^E: Package '([^']+)' has no installation candidate/\1/p" "$log" | sort -u | tr '\n' ' ')
        sed 's/^/  apt: /' "$log" >&2
        rm -f "$log" "$log.uris"
        if [ -n "$missing" ]; then die "package(s) not available to the closure: $missing"; fi
        die "apt cannot resolve the closure (see apt messages above)"
    fi
    cat "$log.uris" >> "$out"
    rm -f "$log" "$log.uris"
}

# priority_packages R: names of every amd64/all package with Priority required, important or
# standard in the Debian lists of R = what debootstrap's default variant plus tasksel's
# "standard" task install on a d-i system.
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

# list_names FILE...: package names of iso/packages/*.list files (comments and blanks out).
list_names() { sed -e 's/#.*//' -e 's/[[:space:]]//g' "$@" | grep -v '^$'; }

# --- the netinst's own packages and the upgrade of the base system (FX-90, FX-91) ------------
# d-i installs the base system from the netinst (debootstrap, the kernel), not from the pools:
# those packages keep the netinst's versions unless the install upgrades them. The netinst's
# binary package list is kept next to packages.tsv (netinst-packages.tsv): an installed
# name=version is either a row of packages.tsv or of that list (lab/qemu-iso-install.sh checks
# it with iso/lib/inventory-check.sh). pkgsel/upgrade safe-upgrade (iso/preseed/preseed.cfg)
# upgrades every base package the pools carry in a newer version; upgrade_check proves at build
# time that the pools let it.

# packages_rows FILE...: "name<TAB>version<TAB>architecture" for every stanza of the given
# Packages indexes (gzip'ed when the name ends in .gz), sorted, duplicates once.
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

# netinst_indexes DIR: the binary Packages indexes of a netinst tree extracted to DIR
# (DIR/dists/<suite>/<component>/binary-<arch>/Packages.gz); the installer's own udebs
# (debian-installer/) never reach the installed system.
netinst_indexes() {
    find "$1/dists" -type d -name debian-installer -prune -o \
        -type f -path '*/binary-*/Packages.gz' -print | LC_ALL=C sort
}

# netinst_list ISO SHA512 DIR OUT: extracts /dists of the verified netinst ISO into DIR and
# writes OUT (netinst-packages.tsv): a header naming the netinst, then one row per binary
# package of its indexes (name, version, architecture).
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

# upgrades_due NETINST_TSV PACKAGES_TSV: "name<TAB>netinst version<TAB>pool version" for every
# netinst package that packages.tsv carries in a newer version (the newest pool version), sorted.
# Dies naming every netinst package that packages.tsv carries only in older versions (FX-94):
# safe-upgrade never downgrades, the install keeps the netinst's version and inventory rule 2
# (iso/lib/inventory-check.sh: a package the pools carry is at a pool version) fails.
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

# upgrade_check R DUE SOURCES INDEX...: simulates the install's upgrade of the base system:
# every package of the netinst indexes INDEX... installed (dpkg status in the apt tree R, see
# apt_root_init), SOURCES (sources.list lines: the pools as the installed system sees them)
# as the only source, then pkgsel's "apt-get --no-install-recommends upgrade --with-new-pkgs".
# Netinst packages that cannot be installed together (grub-pc and grub-efi-amd64 conflict)
# are left out one at a time until the status is consistent; each one left out that is due is
# simulated again in its own run. Dies unless every DUE row (upgrades_due) is upgraded to its
# pool version.
upgrade_check() {
    local r=$1 due=$2 src=$3 name nv pv k missing=() keep
    shift 3
    [ -s "$due" ] || { note "base upgrade: no netinst package has a newer version in the pools"; return 0; }
    apt_root_init "$r"
    cp "$src" "$r/etc/apt/sources.list"
    APT_CONFIG=$r/apt.conf apt-get -qq update > "$r/update.log" 2>&1 ||
        { sed 's/^/  apt: /' "$r/update.log" >&2; die "apt-get update of the pools (upgrade check) failed"; }
    # the netinst's stanzas as installed packages (Filename, Size and the hashes do no harm)
    local f
    for f in "$@"; do case $f in *.gz) gzip -dc "$f" ;; *) cat "$f" ;; esac; echo; done |
        awk 'BEGIN {RS = ""; FS = "\n"} {print $0; print "Status: install ok installed"; print ""}' > "$r/status.all"
    : > "$r/inst"
    upgrade_sim "$r" ""
    # the left-out packages that are due, each in its own run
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

# upgrade_sim R KEEP: one simulation for upgrade_check. Drops from the status, one per round,
# the first package (other than KEEP) apt reports with unmet dependencies; appends
# "name<TAB>new version" of every Inst line to R/inst; R/left-out.0 lists what the first run
# (KEEP empty) left out.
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

# check_dkms_closure TSV: when the table carries a DKMS driver (a package named *-dkms), the
# medium must be able to build it offline: dkms, a compiler (gcc) and make are rows of the table,
# and every kernel image row has a linux-headers row of the same version (a driver built for a
# kernel without headers is silently skipped by dkms, and the module is then missing after the
# first boot). Dies naming the first thing missing; a table without a *-dkms row passes.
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
