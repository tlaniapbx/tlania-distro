#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# tlania-netinstall.sh: turns a clean, running Debian 13 (trixie) amd64 system into Tlania over the
# network (T17.4), with the same package set as the ISO (iso/preseed/preseed.cfg: tlania).
#
#   tlania-netinstall.sh [--yes] [--reboot] [--repo URL] [--keyring-url URL --keyring-sha256 SUM]
#
#   --yes                   no questions (automation); a system that does not look clean is
#                           still refused unless --yes is given
#   --reboot                reboot at the end, so the first boot (passwords, firewall) starts
#   --repo URL              Tlania APT repository (the directory holding dists/ and pool/;
#                           default: the official one). With another URL the file
#                           /etc/apt/sources.list.d/tlania-netinstall.sources pointing to URL
#                           stays and the entries of the official tlania.sources are disabled
#   --keyring-url URL       where the tlania-archive-keyring .deb is downloaded (default: the
#                           official repository pool); needs --keyring-sha256
#   --keyring-sha256 SUM    sha256 of that .deb (64 hex digits; default: the pinned value of
#                           this script). Test repositories are signed too: give their keyring
#                           package and its sum; there is no way to skip the signature check
#
# What it does: checks the system (Debian 13, amd64, root) before writing anything; downloads
# tlania-archive-keyring, compares its sha256 with the pinned value and installs it with
# dpkg -i (nothing is installed on a mismatch); adds the Tlania source (deb822, Signed-By that
# keyring); installs tlania-release, which brings /etc/apt/sources.list.d/tlania.sources;
# applies the product debconf answers (copy of iso/preseed/debconf-product.cfg) and runs
# `apt-get install tlania`. Debian starts and enables the services from the packages; the
# first boot loads the Tlania firewall. Safe to run again: every step checks first, and a
# second run changes no package and no file under /etc/apt.
# The web passwords are not set here: the first boot asks for them on the console after the
# reboot (or reads /etc/tlania-firstboot.answers, docs/manual/06-primer-arranque.md).
# Log: /var/log/tlania-netinstall.log (mode 0600).
set -euo pipefail
PATH=/usr/sbin:/usr/bin:/sbin:/bin

# Pinned trust anchor: the tlania-archive-keyring package of this release and its sha256.
# Updated together with each release, at the release candidate (docs/release/repository.md,
# "Constantes fijadas del netinstall"); the primary key inside is
# A6D2 4829 7AB2 E6CE E70A 5C5E 755F C777 9BC9 9E1A.
KEYRING_VERSION=0.1.0~alpha1
KEYRING_SHA256=50846e4679184a8069d2fe8eb0294a988ab564d65848d51f15868fe255b961e6
# = the URIs of tlania-release's tlania.sources (netinstall/tests/preconditions_test.sh compares them)
OFFICIAL_REPO=https://tlaniapbx.github.io/tlania-repo/debian
SUITE=tlania-13-testing
KEYRING=/usr/share/keyrings/tlania-archive-keyring.pgp
OFFICIAL_SOURCES=/etc/apt/sources.list.d/tlania.sources
NET_SOURCES=/etc/apt/sources.list.d/tlania-netinstall.sources
LOG=/var/log/tlania-netinstall.log
# BEGIN debconf-product (copy of iso/preseed/debconf-product.cfg; netinstall/tests/preconditions_test.sh compares them)
DEBCONF_PRODUCT=$(cat <<'EOF'
postfix postfix/main_mailer_type select Internet Site
roundcube-core roundcube/dbconfig-install boolean false
cyrus-common cyrus-common/removespools boolean false
EOF
)
# END debconf-product

usage() { sed -n '2,/^set -euo/p' "$0" | sed '$d; s/^# \{0,1\}//'; }
yes=0 reboot=0 repo=$OFFICIAL_REPO keyring_url='' keyring_sha=''
while [ $# -gt 0 ]; do
    case $1 in
        --yes) yes=1 ;;
        --reboot) reboot=1 ;;
        --repo) repo=${2:?--repo needs a URL}; shift ;;
        --keyring-url) keyring_url=${2:?--keyring-url needs a URL}; shift ;;
        --keyring-sha256) keyring_sha=${2:?--keyring-sha256 needs a sum}; shift ;;
        -h|--help) usage; exit 0 ;;
        *) echo "tlania-netinstall: unknown option $1 (see --help)" >&2; exit 2 ;;
    esac
    shift
done
repo=${repo%/}
if [ -n "$keyring_url" ] || [ -n "$keyring_sha" ]; then
    if [ -z "$keyring_url" ] || [ -z "$keyring_sha" ]; then
        echo "tlania-netinstall: --keyring-url and --keyring-sha256 go together" >&2; exit 2
    fi
else
    keyring_url=$OFFICIAL_REPO/pool/main/t/tlania-release/tlania-archive-keyring_${KEYRING_VERSION}_all.deb
    keyring_sha=$KEYRING_SHA256
fi
keyring_sha=${keyring_sha,,}
[[ $keyring_sha =~ ^[0-9a-f]{64}$ ]] || { echo "tlania-netinstall: --keyring-sha256 must be 64 hex digits" >&2; exit 2; }

# ------------------------------------------------------------------ preconditions (nothing written yet)
refuse() { echo "tlania-netinstall: ERROR: $*" >&2; exit 1; }
uid=$(id -u)
[ "$uid" = 0 ] || refuse "run as root (found uid $uid)"
[ -r /etc/os-release ] || refuse "cannot read /etc/os-release: Debian 13 required"
# shellcheck source=/dev/null
os_id=$(. /etc/os-release; echo "${ID:-}")
# shellcheck source=/dev/null
os_ver=$(. /etc/os-release; echo "${VERSION_ID:-}")
{ [ "$os_id" = debian ] && [ "$os_ver" = 13 ]; } || refuse "Debian 13 required (found ${os_id:-?} ${os_ver:-?})"
arch=$(dpkg --print-architecture)
[ "$arch" = amd64 ] || refuse "amd64 required (found $arch)"

# ------------------------------------------------------------------ log, messages
umask 022
(umask 077; : >> "$LOG"); chmod 600 "$LOG"
say() { echo "tlania-netinstall: $*" | tee -a "$LOG"; }
die() { say "ERROR: $*"; exit 1; }
confirm() { # QUESTION: yes with --yes, else ask on the terminal
    [ $yes = 1 ] && return 0
    [ -t 0 ] || die "$1 -- run with --yes to continue without a terminal"
    local a; read -r -p "$1 [yes/NO] " a; [ "$a" = yes ]
}
installed() { [ "$(dpkg-query -W -f='${db:Status-Abbrev}' "$1" 2>/dev/null)" = "ii " ]; }
say "start $(date -Is), repository $repo"
say "system: Debian $os_ver amd64"

if installed tlania; then
    say "Tlania is already installed: checking every step again"
else
    # a clean system: no web server, database, PBX or third-party PHP source of its own
    dirty=()
    for p in apache2 nginx mariadb-server asterisk; do installed "$p" && dirty+=("package $p"); done
    while read -r p; do [ -n "$p" ] && dirty+=("package $p"); done \
        < <(dpkg-query -W -f='${db:Status-Abbrev} ${Package}\n' 'php*-cli' 2>/dev/null | awk '$1 == "ii" {print $2}')
    [ -n "$(ls -A /var/lib/mysql 2>/dev/null)" ] && dirty+=("/var/lib/mysql not empty")
    [ -d /etc/asterisk ] && dirty+=("/etc/asterisk exists")
    for f in /etc/apt/sources.list.d/*; do
        [ -f "$f" ] || continue
        case ${f##*/} in *php*|*sury*) dirty+=("third-party PHP source $f"); continue ;; esac
        grep -qiE 'packages\.sury\.org|ondrej/php' "$f" && dirty+=("third-party PHP source $f")
    done
    if [ ${#dirty[@]} -gt 0 ]; then
        say "WARNING: this system is not clean: ${dirty[*]}"
        say "Tlania replaces the web server, database and PBX configuration."
        confirm "Continue anyway?" || die "stopped by the user"
    else
        confirm "Install Tlania on this system?" || die "stopped by the user"
    fi
fi

apt_get() { # apt-get with its output in the log; waits for a running apt/unattended-upgrades
    DEBIAN_FRONTEND=noninteractive apt-get -o DPkg::Lock::Timeout=600 \
        -o Dpkg::Options::=--force-confdef -o Dpkg::Options::=--force-confold "$@" >> "$LOG" 2>&1
}
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

# ------------------------------------------------------------------ trust anchor: tlania-archive-keyring
say "downloading $keyring_url"
chown _apt "$tmp" 2>/dev/null || true
deb=$tmp/tlania-archive-keyring.deb
/usr/lib/apt/apt-helper download-file "$keyring_url" "$deb" >> "$LOG" 2>&1 \
    || die "cannot download $keyring_url (network or repository unreachable; see $LOG): nothing installed"
got=$(sha256sum "$deb" | cut -d' ' -f1)
[ "$got" = "$keyring_sha" ] || die "keyring package sha256 is $got, expected $keyring_sha: not installed, nothing changed"
[ "$(dpkg-deb -f "$deb" Package 2>/dev/null)" = tlania-archive-keyring ] \
    || die "$keyring_url is not the tlania-archive-keyring package: not installed"
kver=$(dpkg-deb -f "$deb" Version)
cur=$(dpkg-query -W -f='${Version}' tlania-archive-keyring 2>/dev/null || true)
if installed tlania-archive-keyring && dpkg --compare-versions "$cur" ge "$kver" \
        && [ -s "$KEYRING" ] && [ -z "$(dpkg --verify tlania-archive-keyring 2>/dev/null)" ]; then
    say "tlania-archive-keyring $cur already installed and intact"
else
    dpkg -i "$deb" >> "$LOG" 2>&1 || die "dpkg -i tlania-archive-keyring failed (see $LOG)"
    say "tlania-archive-keyring $kver installed (sha256 $got)"
fi
[ -s "$KEYRING" ] || die "$KEYRING missing after installing tlania-archive-keyring"

# ------------------------------------------------------------------ sources
write_if_changed() { # FILE: content on stdin; replaces FILE only when it differs
    cat > "$1.new"
    if cmp -s "$1.new" "$1"; then rm -f "$1.new"; return 1; fi
    chmod 644 "$1.new"; mv "$1.new" "$1"
}
disable_official() { # every enabled stanza of tlania.sources off (the --repo source replaces them)
    [ -f "$OFFICIAL_SOURCES" ] && grep -q '^Enabled: yes$' "$OFFICIAL_SOURCES" || return 0
    sed -i 's/^Enabled: yes$/Enabled: no/' "$OFFICIAL_SOURCES"
    say "using $repo instead of the official repository: entries of $OFFICIAL_SOURCES disabled"
}
# Before tlania-release is installed, the netinstall source is how apt finds it; with the
# official repository it is removed again once tlania.sources exists (same URI twice).
if [ "$repo" != "$OFFICIAL_REPO" ] || ! installed tlania-release; then
    if write_if_changed "$NET_SOURCES" <<EOF; then say "source $NET_SOURCES written ($repo $SUITE)"; fi
# Written by tlania-netinstall.sh: Tlania packages from $repo
Types: deb
URIs: $repo
Suites: $SUITE
Components: main
Signed-By: $KEYRING
EOF
fi
[ "$repo" = "$OFFICIAL_REPO" ] || disable_official
apt_update() { # apt-get update; any error (unreachable, unsigned, wrong key) stops the script
    local out=$tmp/update.out
    say "apt-get update"
    DEBIAN_FRONTEND=noninteractive apt-get -o DPkg::Lock::Timeout=600 update > "$out" 2>&1 && ! grep -q '^E: ' "$out"
    local rc=$?
    cat "$out" >> "$LOG"
    [ $rc = 0 ] && return 0
    die "apt-get update failed ($( { grep '^E: ' "$out"; grep -A1 '^Err:' "$out"; } | head -n 1 | cut -c1-300)): repository unreachable or its signature does not verify with $KEYRING; nothing else installed"
}
apt_update

if ! installed tlania-release; then
    say "installing tlania-release"
    apt_get -y install tlania-release || die "apt-get install tlania-release failed (see $LOG)"
fi
if [ "$repo" = "$OFFICIAL_REPO" ]; then
    if [ -e "$NET_SOURCES" ]; then
        rm -f "$NET_SOURCES"; say "official repository: $OFFICIAL_SOURCES from tlania-release is the source"
        apt_update
    fi
else
    disable_official
fi

# ------------------------------------------------------------------ product answers, packages
printf '%s\n' "$DEBCONF_PRODUCT" | debconf-set-selections || die "debconf-set-selections failed"
if installed tlania; then
    say "package tlania already installed: apt-get install checks it again"
else
    say "installing tlania (this takes a while; progress in $LOG)"
fi
apt_get -y install tlania || die "apt-get install tlania failed (see $LOG)"
installed tlania || die "package tlania not installed"

say "done: tlania $(dpkg-query -W -f='${Version}' tlania), $(dpkg-query -W -f='${db:Status-Abbrev}\n' | grep -c '^ii') packages installed"
say "next: reboot; the first boot asks for the MariaDB and web admin passwords on the console"
if [ $reboot = 1 ]; then say "rebooting"; systemctl reboot; fi
