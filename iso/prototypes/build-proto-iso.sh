#!/bin/bash
# PROTOTYPE (T9.1-T9.3): remasters the AlmaLinux 10.3 boot ISO with the media repo and a kickstart.
# Runs as root in a privileged almalinux:10 container with lorax (mkksiso) and xorriso.
#   build-proto-iso.sh BOOT.iso MEDIA_REPO_DIR KICKSTART OUT.iso [UPDATES.img] [extra mkksiso args...]
# CMDLINE_EXTRA (env) is appended to the kernel command line (a second -c would replace the first).
# The media repo directory is added at the ISO root under its own basename (tlania/).
set -euo pipefail
iso=$1 repo=$2 ks=$3 out=$4; shift 4
upd=()
if [ $# -gt 0 ] && [ -f "$1" ]; then upd=(-u "$1"); shift; fi
# mkefiboot needs loop devices; a privileged container only sees the nodes present at its start.
for i in 0 1 2 3 4 5 6 7; do [ -e /dev/loop$i ] || mknod /dev/loop$i b 7 $i; done
rm -f "$out"
mkksiso --ks "$ks" -a "$repo" "${upd[@]}" \
    -c "console=tty0 console=ttyS0,115200 inst.text${CMDLINE_EXTRA:+ $CMDLINE_EXTRA}" -r "quiet" "$@" "$iso" "$out"
ls -l "$out"
