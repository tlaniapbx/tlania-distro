#!/bin/bash
# PROTOTYPE (T9.2): packs updates/ (installer overlay: /.buildstamp, Anaconda profile) into an
# Anaconda updates image (gzip-compressed newc cpio).  make-updates-img.sh OUT.img [EXTRA_DIR]
# EXTRA_DIR (optional) is merged on top, e.g. replacement pixmaps for the logo test.
set -euo pipefail
here=$(dirname "$(readlink -f "$0")")
out=$(readlink -f "$1"); tmp=$(mktemp -d)
cp -a "$here/updates/." "$tmp/"
[ -n "${2:-}" ] && cp -a "$2/." "$tmp/"
(cd "$tmp" && find . | LC_ALL=C sort | cpio --quiet -o -H newc | gzip -9) > "$out"
rm -rf "$tmp"
ls -l "$out"
