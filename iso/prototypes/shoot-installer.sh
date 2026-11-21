#!/bin/bash
# PROTOTYPE (T9.2): boots an installer ISO (no kickstart) headless and takes screenshots of the
# first installer screens through the QEMU monitor.  shoot-installer.sh ISO OUTDIR [VNC_DISPLAY]
# Screens: welcome (~120 s after boot), then Enter (Continue) and the hub ~30 s later.
set -euo pipefail
iso=$1 dir=$2
here=$(dirname "$(readlink -f "$0")")
mkdir -p "$dir"
mon() { python3 -c 'import socket,sys,time
s=socket.socket(socket.AF_UNIX); s.connect(sys.argv[1]); time.sleep(0.3); s.recv(4096)
s.sendall((sys.argv[2]+"\n").encode()); time.sleep(1); s.close()' "$dir/monitor.sock" "$1"; }
GUI=1 VNC_DISPLAY=${3:-59} "$here/run-qemu.sh" install "$dir" "$iso" > "$dir/qemu.out" 2>&1 &
sleep 120; mon "screendump $dir/01-welcome.png -f png"
mon "sendkey ret"; sleep 30; mon "screendump $dir/02-after-enter.png -f png"
mon "sendkey ret"; sleep 20; mon "screendump $dir/03-next.png -f png"
mon quit; wait
ls -l "$dir"/*.png
