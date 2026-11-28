#!/bin/sh
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# late-di.sh: preseed/late_command of the Tlania ISO (T17.2). Runs in the d-i ramdisk (busybox
# sh) from the extra initrd as /tlania-di/late-di.sh, with the installed system at /target.
# Every step must succeed: a non-zero exit makes d-i show "Failed to run preseeded command"
# instead of finishing with a half-configured disk (S-ISO stall 3).
#
#   1. the offline APT source: the two pools unpacked by 55tlania-pool and their apt-setup
#      entries are present (fails otherwise);
#   2. in-target.sh: cdrom entries commented, hardware extras from the pool, every installed
#      package at the pool version when the pool has a newer one (FX-90), host name (and
#      /etc/hosts resolving it), the first-boot units enabled, the configuration of packages
#      replaced during the install (state rc) purged, then the Debian deb822 sources (never
#      used during the install);
#   3. answers medium handover: firstboot.answers -> /target/etc/tlania-firstboot.answers
#      (root 0600), then the medium's late.sh in the target;
#   4. /target/root/tlania-install.log (0600): what was done, never an answer value.
set -e
T=/target
LOG=$T/root/tlania-install.log
KEEP=/var/lib/tlania-answers
POOL=/var/lib/tlania/pool

umask 077
: >> "$LOG"
chmod 600 "$LOG"
log() { echo "$(date -u +%Y-%m-%dT%H:%M:%SZ) late-di: $*" >> "$LOG"; logger -t tlania-late "$*"; }
fail() { log "FAILED: $*"; exit 1; }

log "start"
for d in tlania/dists/tlania-13-testing debian/dists/trixie-tlania-iso; do
    [ -f "$T$POOL/$d/InRelease" ] || fail "pool $POOL/$d missing on the target"
done
grep -q "^deb .*file:$POOL/tlania " "$T/etc/apt/sources.list" || fail "no apt entry for $POOL/tlania"
grep -q "^deb .*file:$POOL/debian " "$T/etc/apt/sources.list" || fail "no apt entry for $POOL/debian"
log "offline APT source: $POOL (tlania-13-testing, trixie-tlania-iso)"

cp /tlania-di/in-target.sh "$T/root/tlania-in-target.sh"
in-target sh /root/tlania-in-target.sh || { rm -f "$T/root/tlania-in-target.sh"; fail "in-target.sh"; }
rm -f "$T/root/tlania-in-target.sh"

if [ -f "$KEEP/firstboot.answers" ]; then
    cp "$KEEP/firstboot.answers" "$T/etc/tlania-firstboot.answers"
    chown 0:0 "$T/etc/tlania-firstboot.answers"
    chmod 600 "$T/etc/tlania-firstboot.answers"
    log "answers medium: firstboot.answers installed as /etc/tlania-firstboot.answers (0600)"
fi
if [ -f "$KEEP/late.sh" ]; then
    cp "$KEEP/late.sh" "$T/root/tlania-answers-late.sh"
    log "answers medium: running its late.sh in the target"
    in-target sh /root/tlania-answers-late.sh || { rm -f "$T/root/tlania-answers-late.sh"; fail "answers late.sh"; }
    rm -f "$T/root/tlania-answers-late.sh"
fi
rm -rf "$KEEP"
log "done"
