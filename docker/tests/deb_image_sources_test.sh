#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# Static check of docker/deb/Dockerfile (FX-19): the local apt source used to install the .deb set
# (file:/opt/tlania-repo) is build-time only. The RUN that adds it also removes it and the copied
# repository, so `apt-get update` in the image never reads a source that is gone.
# Usage: bash docker/tests/deb_image_sources_test.sh   (no docker needed)
set -u
df=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/deb/Dockerfile
fail=0
ok() { echo "PASS: $1"; }
bad() { echo "FAIL: $1"; fail=1; }
[ -f "$df" ] || { echo "FAIL: $df not found"; exit 1; }
# the RUN instructions, one per line (continuations joined)
runs=$(sed -e ':a' -e '/\\$/N; s/\\\n//; ta' "$df" | grep -E '^RUN ')
adder=$(printf '%s\n' "$runs" | grep -F 'tlania-local.list' | grep -F 'file:/opt/tlania-repo')
[ -n "$adder" ] && ok "a RUN adds the local source" || bad "no RUN adds file:/opt/tlania-repo"
printf '%s\n' "$adder" | grep -Eq 'rm -f /etc/apt/sources.list.d/tlania-local.list' \
    && ok "the same RUN removes /etc/apt/sources.list.d/tlania-local.list" \
    || bad "the RUN that adds the local source does not remove tlania-local.list"
printf '%s\n' "$adder" | grep -Eq 'rm -rf (.* )?/opt/tlania-repo( |$)' \
    && ok "the same RUN removes /opt/tlania-repo" \
    || bad "the RUN that adds the local source does not remove /opt/tlania-repo"
exit $fail
