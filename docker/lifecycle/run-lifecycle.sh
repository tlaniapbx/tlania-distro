#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# Runs the tests/deb_lifecycle_test.sh of a Tlania component repository in a throwaway systemd
# container (FX-104). The test installs, upgrades, removes and purges the package with systemd as
# PID 1, which the CI container does not have, so every CI lists it in .github/ci/skip.
#
#   run-lifecycle.sh <repo-path> [--deb-dir DIR] [--upgrade-from DEB]
#
# 1. The test tree is the committed HEAD of <repo-path> (git archive), never its working tree.
# 2. Without --deb-dir the repository's .deb packages are built from that tree in
#    tlania/deb-build:13 (apt-get build-dep + dpkg-buildpackage -b, nocheck). With --deb-dir the
#    *.deb found there are the packages under test (TLANIA_DEB_DIR of the test).
# 3. A uniquely named container is started from tlania/base:deb13-clean with the settings of
#    compose.yaml (systemd as PID 1). Inside it lifecycle/inner.sh prepares what the test needs and
#    runs it as root (dpkg-dev for dpkg-parsechangelog, always --no-install-recommends).
# 4. A "RESUMEN:" line closes the output; the container is removed in every case (trap).
#
# What the test needs:
# - "siblings" mode (the test reads $TLANIA_DEB_DIR/siblings/<package>_*.deb): the sibling packages
#   the test names are copied from the local repository docker/deb/repo ("make debs") into the
#   siblings directory; the test installs them itself.
# - "preinstall" mode (any other test): the packages under test are installed with apt-get
#   (--no-install-recommends) before the test, their Tlania dependencies resolved from
#   docker/deb/repo, as the deb13 CI installs the package before running it.
# docker/deb/repo is used through a copy whose Packages index leaves out the packages under test,
# so apt never picks the repository's (older) build of them. Recommends stay off: those of
# tlaniapbx would pull stale module packages from docker/deb/repo.
# --upgrade-from DEB installs that older build of the package first (dependencies from
# docker/deb/repo); the package under test then upgrades it (preinstall mode before the test,
# siblings mode by the test's own apt-get install).
#
# Optional per-repository settings: docker/lifecycle/<repo directory name>.conf (shell variables;
# LIFECYCLE_CONF_DIR names another directory):
#   DOCKER_ARGS  extra "docker run" arguments (e.g. --cap-add NET_ADMIN for nftables)
#   MODE         siblings | preinstall (default: detected from the test)
#   SIBLINGS     packages copied from docker/deb/repo to the siblings directory besides the ones
#                the test names
#   EXTRA_DEBS   packages copied from docker/deb/repo next to the packages under test
#   INSTALL      packages installed from docker/deb/repo before the test
#
# Environment: DOCKER (default "docker"; "sudo docker" when the user is not in the docker group),
# LIFECYCLE_WORK (default ~/.cache/tlania-lifecycle: one directory per run, kept for its logs and
# built packages), LIFECYCLE_IMAGE (tlania/base:deb13-clean), LIFECYCLE_BUILD_IMAGE
# (tlania/deb-build:13), LIFECYCLE_REPO (docker/deb/repo).
# Exit: the test's exit status; 2 for a usage error, 3 when the build or the container fails.
set -u
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
DOCKER=${DOCKER:-docker}
IMAGE=${LIFECYCLE_IMAGE:-tlania/base:deb13-clean}
BUILD_IMAGE=${LIFECYCLE_BUILD_IMAGE:-tlania/deb-build:13}
LREPO=${LIFECYCLE_REPO:-$here/../deb/repo}
TEST=tests/deb_lifecycle_test.sh

usage() { echo "usage: ${0##*/} <repo-path> [--deb-dir DIR] [--upgrade-from DEB]" >&2; exit 2; }
die() { echo "run-lifecycle: $1" >&2; exit "${2:-2}"; }

repo="" debdir="" upfrom=""
while [ $# -gt 0 ]; do
    case $1 in
        --deb-dir) [ $# -ge 2 ] || usage; debdir=$2; shift 2 ;;
        --deb-dir=*) debdir=${1#*=}; shift ;;
        --upgrade-from) [ $# -ge 2 ] || usage; upfrom=$2; shift 2 ;;
        --upgrade-from=*) upfrom=${1#*=}; shift ;;
        -h|--help) usage ;;
        -*) echo "run-lifecycle: unknown option $1" >&2; usage ;;
        *) [ -z "$repo" ] || usage; repo=$1; shift ;;
    esac
done
[ -n "$repo" ] || usage
[ -d "$repo" ] || die "$repo is not a directory"
repo=$(cd "$repo" && pwd)
name=${repo##*/}
git -C "$repo" cat-file -e "HEAD:$TEST" 2>/dev/null || die "$name has no $TEST in its HEAD"
if [ -n "$debdir" ]; then
    [ -d "$debdir" ] || die "--deb-dir $debdir is not a directory"
    ls "$debdir"/*.deb >/dev/null 2>&1 || die "--deb-dir $debdir holds no .deb"
fi
if [ -n "$upfrom" ]; then
    [ -f "$upfrom" ] && [ "${upfrom%.deb}" != "$upfrom" ] || die "--upgrade-from $upfrom is not a .deb file"
fi

DOCKER_ARGS="" MODE="" SIBLINGS="" EXTRA_DEBS="" INSTALL=""
conf=${LIFECYCLE_CONF_DIR:-$here}/$name.conf
# shellcheck source=/dev/null
[ ! -f "$conf" ] || . "$conf"

debs_in() { # <dir>: the .deb file names in <dir>, on one line
    local f out=""
    for f in "$1"/*.deb; do [ -f "$f" ] && out="$out ${f##*/}"; done
    echo "${out# }"
}

run_id=$name-$$-$RANDOM
ctr=tlania-lc-$run_id
bctr=tlania-lc-build-$run_id
W=${LIFECYCLE_WORK:-${XDG_CACHE_HOME:-$HOME/.cache}/tlania-lifecycle}/$run_id
mkdir -p "$W/src/$name" "$W/deb/siblings" "$W/up" "$W/repo" "$W/log" || die "cannot create $W" 3
echo "run-lifecycle: $name, work directory $W, container $ctr"

# shellcheck disable=SC2329  # called by the EXIT trap
cleanup() {
    $DOCKER rm -f "$ctr" >/dev/null 2>&1
    $DOCKER rm -f "$bctr" >/dev/null 2>&1
    true
}
trap cleanup EXIT
trap 'exit 130' INT TERM

git -C "$repo" archive HEAD | tar -x -C "$W/src/$name" || die "git archive HEAD of $repo" 3
echo "run-lifecycle: tree $(git -C "$repo" rev-parse --short HEAD)"

# dpkg unpacks without fsync in these throwaway containers (the host disks are slow)
echo force-unsafe-io > "$W/02-unsafe-io"
unsafe=(-v "$W/02-unsafe-io:/etc/dpkg/dpkg.cfg.d/02-unsafe-io:ro")

# --- packages under test ---
if [ -z "$debdir" ]; then
    echo "run-lifecycle: building $name in $BUILD_IMAGE (log $W/log/build.log)"
    mkdir -p "$W/out"
    # shellcheck disable=SC2016  # expanded inside the build container
    $DOCKER run --rm --name "$bctr" -u 0 "${unsafe[@]}" -v "$W/src:/w/src:ro" -v "$W/out:/w/out" \
        --tmpfs /var/tmp/vt -e TMPDIR=/var/tmp/vt -e R="$name" \
        -e HOST_UID="$(id -u)" -e HOST_GID="$(id -g)" "$BUILD_IMAGE" bash -c '
        set -u; export DEBIAN_FRONTEND=noninteractive
        mkdir -p /b; cp -a "/w/src/$R" /b/; cd "/b/$R" || exit 1
        apt-get -qq update && apt-get -y -qq build-dep ./ && DEB_BUILD_OPTIONS=nocheck dpkg-buildpackage -us -uc -b
        rc=$?; cp /b/*.deb /w/out/ 2>/dev/null; chown -R "$HOST_UID:$HOST_GID" /w/out; exit $rc' \
        > "$W/log/build.log" 2>&1 || { tail -20 "$W/log/build.log"; die "build of $name failed" 3; }
    debdir=$W/out
fi
for f in "$debdir"/*.deb; do
    case ${f##*/} in *-dbgsym_*) continue ;; esac
    cp "$f" "$W/deb/"
done
ls "$W"/deb/*.deb >/dev/null 2>&1 || die "no package under test in $debdir" 3
under=$(for f in "$W"/deb/*.deb; do b=${f##*/}; echo "${b%%_*}"; done | sort -u | xargs)
echo "run-lifecycle: packages under test: $(debs_in "$W/deb")"

# --- the local repository without the packages under test (hard links: a later "make debs",
# which recreates deb/repo, does not change a running test) ---
[ -f "$LREPO/Packages" ] || die "$LREPO/Packages not found (make debs)" 3
awk -v skip=" $under " 'BEGIN { RS = ""; ORS = "\n\n" }
    { p = $0; sub(/^Package: /, "", p); sub(/\n.*/, "", p); if (index(skip, " " p " ") == 0) print }' \
    "$LREPO/Packages" > "$W/repo/Packages"
grep -o '^Filename: .*' "$W/repo/Packages" | sed 's|^Filename: \(\./\)\{0,1\}||' | while read -r f; do
    ln "$LREPO/$f" "$W/repo/$f" 2>/dev/null || cp "$LREPO/$f" "$W/repo/$f"
done

pick() { # <package> <dest dir>: newest build of <package> in the copy of the local repository
    local f
    f=$(printf '%s\n' "$W/repo/$1"_*.deb | sort -V | tail -1)
    [ -f "$f" ] || f=""
    [ -n "$f" ] || die "$1 not in $LREPO (make debs)" 3
    cp "$f" "$2/"
}
if [ -z "$MODE" ]; then
    if grep -q 'siblings/' "$W/src/$name/$TEST"; then MODE=siblings; else MODE=preinstall; fi
fi
case $MODE in siblings|preinstall) ;; *) die "MODE=$MODE in $conf (siblings or preinstall)" ;; esac
if [ "$MODE" = siblings ]; then
    named=$(grep -o 'siblings/[a-z0-9][a-z0-9.+-]*_' "$W/src/$name/$TEST" | sed 's|^siblings/||; s|_$||')
    # shellcheck disable=SC2086  # word lists
    for p in $(printf '%s\n' $named $SIBLINGS | sort -u); do
        case " $under " in *" $p "*) continue ;; esac
        pick "$p" "$W/deb/siblings"
    done
fi
for p in $EXTRA_DEBS; do pick "$p" "$W/deb"; done
[ -z "$upfrom" ] || cp "$upfrom" "$W/up/"
chmod -R a+rX "$W"
echo "run-lifecycle: mode $MODE; siblings: $(debs_in "$W/deb/siblings")"

# --- the systemd container (compose.yaml) ---
# shellcheck disable=SC2086  # DOCKER_ARGS holds several arguments
$DOCKER run -d --name "$ctr" --cgroupns=host --tmpfs /run --tmpfs /run/lock --tmpfs /tmp \
    -v /sys/fs/cgroup:/sys/fs/cgroup:rw --stop-signal SIGRTMIN+3 $DOCKER_ARGS "${unsafe[@]}" \
    --tmpfs /var/tmp/vt -e TMPDIR=/var/tmp/vt -v "$W:/w:ro" -v "$here/inner.sh:/lc/inner.sh:ro" \
    "$IMAGE" > /dev/null || die "docker run $IMAGE failed" 3
$DOCKER exec -e TMPDIR=/var/tmp/vt -e LC_TREE="/w/src/$name" -e LC_MODE="$MODE" \
    -e LC_INSTALL="$INSTALL" -e LC_UNDER="$under" -e LC_UPGRADE="${upfrom:+/w/up/${upfrom##*/}}" \
    "$ctr" bash /lc/inner.sh 2>&1 | tee "$W/log/lifecycle.log"
rc=${PIPESTATUS[0]}
# the last "<label>: pass=N fail=M" line of the test ("tests:" in most repositories,
# "deb_lifecycle_test:" in tlania-asterisk)
counts=$(grep -oE '^[A-Za-z0-9_.-]+: pass=[0-9]+ fail=[0-9]+' "$W/log/lifecycle.log" | tail -1)
pass=$(printf '%s' "$counts" | sed -n 's/.*pass=\([0-9]*\).*/\1/p')
fail=$(printf '%s' "$counts" | sed -n 's/.*fail=\([0-9]*\).*/\1/p')
[ -n "$counts" ] || [ "$rc" != 0 ] || rc=3
echo "RESUMEN: $name pass=${pass:-?} fail=${fail:-?} rc=$rc mode=$MODE${upfrom:+ upgrade-from=${upfrom##*/}} log=$W/log/lifecycle.log"
exit "$rc"
