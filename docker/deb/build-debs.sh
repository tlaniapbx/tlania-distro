#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# Builds the Tlania .deb set for the docker stack into docker/deb/repo (with a Packages index).
#   docker/deb/build-debs.sh                 every sibling repository with a debian/ directory,
#                                            from its committed HEAD (git archive), built in
#                                            tlania/deb-build:13; tlania-asterisk (a long compile)
#                                            is taken from ASTERISK_DEBS (a directory of its .debs)
#                                            and tlania-sounds-es-mx (its orig tarballs come from a
#                                            private release: sources/get-orig.sh) from SOUNDS_DEBS
#   DEBS_FROM=<dir> docker/deb/build-debs.sh copy a prebuilt set (e.g. a seam repository)
# DOCKER (default docker) as in the Makefile; WORK (default ~/.cache/tlania-debs) holds the
# sources and logs (many files: not on /tmp).
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
ws=$(cd "$here/../../.." && pwd)            # Tlania/ workspace
repo=$here/repo
DOCKER=${DOCKER:-docker}
WORK=${WORK:-$HOME/.cache/tlania-debs}
rm -rf "$repo"; mkdir -p "$repo"
if [ -n "${DEBS_FROM:-}" ]; then
    cp "$DEBS_FROM"/*.deb "$repo/"
else
    : "${ASTERISK_DEBS:?set ASTERISK_DEBS to a directory with the tlania-asterisk .debs, or DEBS_FROM}"
    : "${SOUNDS_DEBS:?set SOUNDS_DEBS to a directory with the tlania-sounds-es-mx .debs (tlania-asterisk-sounds-*-es), or DEBS_FROM}"
    # Asterisk's own sounds-core-es is replaced by the tlania-sounds-es-mx one: not copied.
    for f in "$ASTERISK_DEBS"/tlania-asterisk*.deb; do
        case ${f##*/} in tlania-asterisk-sounds-*-es_*|*-dbgsym_*) continue ;; esac
        cp "$f" "$repo/"
    done
    cp "$SOUNDS_DEBS"/tlania-asterisk-sounds-*-es_*.deb "$repo/"
    rm -rf "$WORK"; mkdir -p "$WORK/src" "$WORK/out" "$WORK/log"
    for d in "$ws"/tlania-* "$ws"/tlaniaPBX; do
        r=${d##*/}
        case $r in tlania-asterisk|tlania-sounds-es-mx|tlania-distro) continue ;; esac
        git -C "$d" cat-file -e HEAD:debian/control 2>/dev/null || continue
        mkdir -p "$WORK/src/$r"; git -C "$d" archive HEAD | tar -x -C "$WORK/src/$r"
        git -C "$d" rev-parse --short HEAD | sed "s|^|$r |" >> "$WORK/heads.txt"
    done
    # The image runs as user build by default: apt (build-dep) and /b need root (-u 0). The
    # outputs are handed back to the invoking user at the end (HOST_UID/HOST_GID).
    # shellcheck disable=SC2016  # expanded inside the build container
    $DOCKER run --rm -u 0 -v "$WORK:/w" --tmpfs /var/tmp/vt -e TMPDIR=/var/tmp/vt \
        -e HOST_UID="$(id -u)" -e HOST_GID="$(id -g)" tlania/deb-build:13 bash -c '
        set -u; export DEBIAN_FRONTEND=noninteractive; apt-get -qq update; fail=0
        for r in $(ls /w/src); do
            rm -rf /b; mkdir -p /b; cp -a /w/src/$r /b/$r; cd /b/$r
            if (apt-get -y -qq build-dep ./ && DEB_BUILD_OPTIONS=nocheck dpkg-buildpackage -us -uc -b) > /w/log/$r.log 2>&1
            then cp /b/*.deb /w/out/; echo "OK $r"; else fail=1; echo "BUILD FAIL $r (log $r.log)"; fi
            cd /
        done
        chown -R "$HOST_UID:$HOST_GID" /w/out /w/log; chmod -R a+rX /w/out /w/log; exit $fail'
    cp "$WORK"/out/*.deb "$repo/"
fi
$DOCKER run --rm -v "$repo:/r:ro" -w /r tlania/deb-build:13 dpkg-scanpackages . > "$repo/Packages"
echo "repo: $repo ($(ls "$repo"/*.deb | wc -l) packages)"
