#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# collect_test.sh: repo/collect.sh checks the CI artifacts of the components before publication
# (T16.3, T16.5). Runs in tlania/deb-build:13 (needs dpkg-buildpackage for the fixtures):
#   sudo docker run --rm -v "$PWD:/src/tlania-distro:ro" tlania/deb-build:13 \
#       bash /src/tlania-distro/repo/tests/collect_test.sh
set -u
here=$(cd "$(dirname "$0")" && pwd)
top=$(cd "$here/../.." && pwd)
# shellcheck source=repo/tests/lib.sh
. "$here/lib.sh"
col=$top/repo/collect.sh
if [ ! -f "$col" ]; then
    bad "repo/collect.sh exists"
    summary; exit 1
fi

W=$(mktemp -d)
echo "scratch: $W"
mk_fixture "$W/fx" tlania-fx-a 1.1
mk_fixture "$W/fx" tlania-fx-b 2.0
mk_fixture "$W/old" tlania-fx-a 1.2     # already published, higher than 1.1
mk_fixture "$W/old" tlania-fx-b 1.0     # already published, lower than 2.0
mkdir -p "$W/pool/main/t" && cp "$W/old"/*.deb "$W/old"/*.dsc "$W/old"/*.tar.xz "$W/pool/main/t/"

# comp <dir> <name> <version>: one component artifact directory with its SHA256SUMS
comp() {
    mkdir -p "$1"
    cp "$W/fx/$2_$3_all.deb" "$W/fx/$2_$3.dsc" "$W/fx/$2_$3.tar.xz" "$1/"
    (cd "$1" && sha256sum -- * > SHA256SUMS)
}
# run_col <case> <expect: 0|fail> <needle> <args...>
run_col() {
    local name=$1 want=$2 needle=$3 rc; shift 3
    rm -rf "$W/out"
    "$col" "$@" > "$W/col.log" 2>&1; rc=$?
    if [ "$want" = 0 ]; then
        if [ $rc -eq 0 ]; then ok "$name: exit 0"; else bad "$name: exit 0 (rc=$rc)"; cat "$W/col.log"; fi
    else
        if [ $rc -ne 0 ]; then ok "$name: exits non-zero"; else bad "$name: exits non-zero"; fi
        if grep -qF -- "$needle" "$W/col.log"; then ok "$name: names $needle"; else bad "$name: names $needle"; cat "$W/col.log"; fi
    fi
}

# 1. all checksums match: one flat output directory
comp "$W/c1/tlania-fx-a" tlania-fx-a 1.1
comp "$W/c1/tlania-fx-b" tlania-fx-b 2.0
run_col "all match" 0 - "$W/out" "$W/empty-pool" "$W/c1/tlania-fx-a" "$W/c1/tlania-fx-b"
n=$(find "$W/out" -maxdepth 1 -type f 2>/dev/null | wc -l)
if [ "$n" -eq 6 ]; then ok "all match: 6 files (2 x .deb/.dsc/.tar.xz) in one flat directory"
else bad "all match: 6 files in one flat directory (got $n)"; ls -R "$W/out" 2>/dev/null; fi
if [ -z "$(find "$W/out" -mindepth 1 -type d 2>/dev/null)" ]; then ok "all match: no subdirectory"; else bad "all match: no subdirectory"; fi
run_col "higher version than the pool" 0 - "$W/out" "$W/pool" "$W/c1/tlania-fx-b"
mkdir -p "$W/c0" && cp "$W/old"/tlania-fx-a_1.2* "$W/c0/" && (cd "$W/c0" && sha256sum -- * > SHA256SUMS)
run_col "files identical to published ones" 0 - "$W/out" "$W/pool" "$W/c0"
n=$(find "$W/out" -type f 2>/dev/null | wc -l)
if [ "$n" -eq 0 ]; then ok "files identical to published ones are skipped"; else bad "files identical to published ones are skipped ($n copied)"; fi

# 2. one file altered
cp -a "$W/c1" "$W/c2"
printf 'x' >> "$W/c2/tlania-fx-a/tlania-fx-a_1.1.tar.xz"
run_col "altered file" fail tlania-fx-a_1.1.tar.xz "$W/out" "$W/empty-pool" "$W/c2/tlania-fx-a" "$W/c2/tlania-fx-b"
if [ ! -e "$W/out" ] || [ -z "$(ls -A "$W/out")" ]; then ok "altered file: nothing collected"; else bad "altered file: nothing collected"; fi

# 3. one file missing
cp -a "$W/c1" "$W/c3"
rm "$W/c3/tlania-fx-b/tlania-fx-b_2.0_all.deb"
run_col "missing file" fail tlania-fx-b_2.0_all.deb "$W/out" "$W/empty-pool" "$W/c3/tlania-fx-a" "$W/c3/tlania-fx-b"

# 4. one unexpected extra .deb (not in SHA256SUMS)
cp -a "$W/c1" "$W/c4"
cp "$W/old/tlania-fx-b_1.0_all.deb" "$W/c4/tlania-fx-a/"
run_col "unexpected extra .deb" fail tlania-fx-b_1.0_all.deb "$W/out" "$W/empty-pool" "$W/c4/tlania-fx-a" "$W/c4/tlania-fx-b"

# 5. a version lower than the one already in the pool
run_col "version lower than the pool" fail tlania-fx-a_1.1 "$W/out" "$W/pool" "$W/c1/tlania-fx-a"

# 6. same version as the pool with different bytes
mk_fixture "$W/rebuilt" tlania-fx-b 1.0
printf 'rebuilt\n' >> "$W/rebuilt/tlania-fx-b_1.0.dsc"
mkdir -p "$W/c6" && cp "$W/rebuilt"/* "$W/c6/" && (cd "$W/c6" && sha256sum -- * > SHA256SUMS)
run_col "same version, different bytes" fail tlania-fx-b_1.0 "$W/out" "$W/pool" "$W/c6"

# 7. a .deb without its .dsc (T16.5: source published with every binary)
cp -a "$W/c1" "$W/c7"
rm "$W/c7/tlania-fx-a/tlania-fx-a_1.1.dsc"
(cd "$W/c7/tlania-fx-a" && sha256sum -- *.deb *.tar.xz > SHA256SUMS)
run_col "deb without dsc" fail tlania-fx-a_1.1_all.deb "$W/out" "$W/empty-pool" "$W/c7/tlania-fx-a"

# 8. no SHA256SUMS at all
cp -a "$W/c1" "$W/c8"; rm "$W/c8/tlania-fx-a/SHA256SUMS"
run_col "no SHA256SUMS" fail SHA256SUMS "$W/out" "$W/empty-pool" "$W/c8/tlania-fx-a"

# 9. the same file delivered by two components
run_col "duplicate file across components" fail tlania-fx-a_1.1 "$W/out" "$W/empty-pool" "$W/c1/tlania-fx-a" "$W/c1/tlania-fx-a"

summary
