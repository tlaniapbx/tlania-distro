#!/usr/bin/env bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# Bootstrap the Tlania builder VM in the Proxmox lab from Debian mirrors only.
#
#   lab/bootstrap-builder.sh VMID --force-owned [git-check]
#
# VMID is a QEMU guest created by the lab scripts (tag "tlania-test"),
# running and reachable over SSH with the lab key (lab-guests.env). The
# script installs the Debian packaging toolchain (the same set as
# docker/deb-build/Dockerfile), the repository/ISO tools, php8.4-cli and the
# Asterisk build dependencies of docs/debian/research-2026-11-21.md with apt
# from the Debian mirrors. Nothing is copied from the machine running the
# script (S15: the lab rebuilds from zero). Idempotent: a second run
# installs nothing new and prints the tool versions again.
#
#   git-check   extra step appended to the (idempotent) bootstrap: prove
#               git access to the private tlaniapbx repositories without
#               persisting any credential. The GitHub token is read from
#               this script's stdin (one line), forwarded to the guest
#               through the SSH stdin channel, exported there as an
#               environment variable and used once by a git credential
#               helper. It never appears in an argv, in a file on disk, in
#               the guest gitconfig or in any log; no deploy key or token
#               is stored on the guest.
#
# Example (token from the environment, never argv):
#   printf '%s\n' "$GITHUB_API_KEY" | lab/bootstrap-builder.sh 220 --force-owned git-check
set -euo pipefail
# shellcheck source-path=SCRIPTDIR source=lib.sh
. "$(dirname "$0")/lib.sh"

usage() { sed -n '2,26p' "$0" | sed 's/^# \{0,1\}//'; }

# Toolchain: mirrors docker/deb-build/Dockerfile plus the Asterisk
# Build-Depends marked [V] in docs/debian/research-2026-11-21.md.
TOOLCHAIN=(
    build-essential debhelper devscripts dh-php fakeroot dpkg-dev equivs
    lintian piuparts aptly xorriso debootstrap git gnupg ca-certificates curl
    php8.4-cli sqlite3 shellcheck sudo
    libedit-dev libjansson-dev libsqlite3-dev uuid-dev libxml2-dev
    libssl-dev libsrtp2-dev libspandsp-dev libopus-dev
    unixodbc-dev libnewt-dev liburiparser-dev
    libresample1-dev libpri-dev libss7-dev libopenr2-dev libtonezone-dev
)
GIT_REPO_URL=https://github.com/tlaniapbx/tlania-distro.git

[ $# -ge 1 ] || { usage >&2; exit 2; }
case $1 in -h|--help) usage; exit 0 ;; esac
vmid=$1
shift
force=0
if [ "${1:-}" = --force-owned ]; then force=1; shift; fi
do_git_check=0
if [ "${1:-}" = git-check ]; then do_git_check=1; shift; fi
[ $# -eq 0 ] || { usage >&2; exit 2; }

lab_init
kind=$(lab_require_owned "$vmid" "$force")
[ "$kind" = qemu ] || lab_die "bootstrap-builder works on QEMU guests only (got $kind)"
[ "$(lab_guest_status "$vmid" qemu)" = running ] || lab_die "guest $vmid is not running; start it first"
ip=$(lab_wait_ipv4 "$vmid" qemu 300)

# Guest access: the lab SSH key pinned in the lab state directory.
guests_env="${TLANIA_LAB_GUESTS_ENV:-${TLANIA_LAB:?set TLANIA_LAB to the private lab directory}/d13/lab-guests.env}"
[ -r "$guests_env" ] || lab_die "guest environment file not readable: $guests_env"
# shellcheck disable=SC1090 source=/dev/null
. "$guests_env"
[ -r "${LAB_SSH_KEY:-}" ] || lab_die "LAB_SSH_KEY is not set or not readable (lab-guests.env)"
LAB_KNOWN_HOSTS="${LAB_KNOWN_HOSTS:-${TLANIA_LAB:?set TLANIA_LAB to the private lab directory}/d13/known_hosts}"
touch "$LAB_KNOWN_HOSTS"

guest_ssh() {
    ssh -i "$LAB_SSH_KEY" \
        -o UserKnownHostsFile="$LAB_KNOWN_HOSTS" -o StrictHostKeyChecking=accept-new \
        -o BatchMode=yes -o ConnectTimeout=10 "root@$ip" "$@"
}

# The bootstrap payload carries no secret, so it may travel through stdin.
# The package list travels as positional arguments, not as script text.
lab_log "installing the Debian build toolchain on guest $vmid ($ip) from the Debian mirrors"
guest_ssh 'bash -s --' "${TOOLCHAIN[@]}" <<'REMOTE'
set -eu
export DEBIAN_FRONTEND=noninteractive
apt-get update
apt-get install -y --no-install-recommends "$@"
echo '--- installed versions'
dpkg-query -W -f='${Package}\t${Version}\n' "$@"
echo '--- tool versions'
dpkg-buildpackage --version | head -1
lintian --version | head -1
aptly version
xorriso --version 2>/dev/null | head -1
php8.4 --version | head -1
git --version
gcc --version | head -1
make --version | head -1
debootstrap --version
echo '--- apt sources (must be Debian mirrors only)'
grep -rhsE '^(deb |URIs:)' /etc/apt/sources.list /etc/apt/sources.list.d/ 2>/dev/null | sed 's/^/  /' | sort -u
REMOTE

# git access check: the token goes in through stdin (never argv); the
# remote payload (not secret) is carried base64-encoded in the ssh argument,
# staged in tmpfs (RAM, never the guest disk) and removed by an EXIT trap.
if [ "$do_git_check" = 1 ]; then
    # shellcheck disable=SC2016  # a literal command line shown to the user
    [ ! -t 0 ] || lab_die 'git-check needs the GitHub token on stdin: printf "%s\n" "$GITHUB_API_KEY" | lab/bootstrap-builder.sh VMID --force-owned git-check'
    check_payload=$(base64 -w0 <<'PAYLOAD'
set -eu
trap 'rm -f /dev/shm/tlania-git-check.sh' EXIT
IFS= read -r GHTOK
case $GHTOK in *[![:space:]]*) ;; *) echo 'ERROR: no token received on stdin' >&2; exit 3 ;; esac
export GHTOK
git -c 'credential.helper=!f(){ printf "username=x-access-token\npassword=%s\n" "$GHTOK"; }; f' \
    ls-remote "$1" HEAD
unset GHTOK
PAYLOAD
)
    lab_log "proving git access to $GIT_REPO_URL (token via stdin, not stored)"
    guest_ssh "printf %s $check_payload | base64 -d > /dev/shm/tlania-git-check.sh && bash /dev/shm/tlania-git-check.sh '$GIT_REPO_URL'" <&0
fi

lab_log "guest $vmid bootstrapped (rollback snapshot 'clean' restores the pristine VM)"
