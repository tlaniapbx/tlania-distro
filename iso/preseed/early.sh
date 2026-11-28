#!/bin/sh
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# early.sh STAGE: preseed/early_command of the Tlania ISO (T17.2). Runs in the d-i ramdisk
# (busybox sh) from the extra initrd, as /tlania-di/early.sh.
#
#   boot   right after /preseed.cfg is read (before the first question)
#   cdrom  after the medium is mounted (file-preseed loads /cdrom/tlania/stage2.cfg)
#
# 1. Debian bug #1110957 (S-ISO): finish-install.d/08hw-detect can loop on "insert the media"
#    once sources.list has no active cdrom entry; it is removed. What it would install (guest
#    agent, CPU microcode) is installed from the pool by in-target.sh instead.
# 2. Installs the apt-setup generator 55tlania-pool (copies the signed pools to /target)
#    before apt-setup's udeb is unpacked; udpkg keeps a file it does not own.
# 3. Answers medium (product feature, documented in iso/README.md): a volume labelled
#    TLANIAANS (ISO 9660 or FAT) with tlania-answers.cfg makes the install unattended; its
#    answers are loaded with debconf-set-selections. Optional files on it: firstboot.answers
#    and late.sh, kept in the ramdisk for late-di.sh. Without the volume, or without
#    tlania-answers.cfg on it, nothing changes and the install stays attended.
#    RISK: any machine booted from this ISO with such a volume attached is erased and
#    installed without a question.
stage=${1:-boot}
# R: root prefix, empty in d-i; iso/tests/preseed_test.sh runs this script in a scratch tree.
R=${TLANIA_DI_ROOT:-}
LABEL=TLANIAANS
KEEP=$R/var/lib/tlania-answers
DONE=$R/var/run/tlania-answers.done
MNT=$R/media/tlaniaans

log() { logger -t tlania-early "$*"; }

rm -f "$R/usr/lib/finish-install.d/08hw-detect"

mkdir -p "$R/usr/lib/apt-setup/generators"
cp "$R/tlania-di/55tlania-pool" "$R/usr/lib/apt-setup/generators/55tlania-pool"
chmod 755 "$R/usr/lib/apt-setup/generators/55tlania-pool"

[ -e "$DONE" ] && exit 0

find_answers_volume() {
    if [ -e "$R/dev/disk/by-label/$LABEL" ]; then
        readlink -f "$R/dev/disk/by-label/$LABEL"
        return 0
    fi
    for dev in "$R"/dev/sr* "$R"/dev/vd* "$R"/dev/sd* "$R"/dev/hd* "$R"/dev/nvme*n* "$R"/dev/mmcblk*; do
        [ -b "$dev" ] || { [ -n "$R" ] && [ -f "$dev" ]; } || continue
        if [ "$(blkid -o value -s LABEL "$dev" 2>/dev/null)" = "$LABEL" ]; then
            echo "$dev"
            return 0
        fi
    done
    return 1
}

modprobe isofs 2>/dev/null || true
modprobe vfat 2>/dev/null || true
dev=$(find_answers_volume) || { log "stage $stage: no $LABEL volume"; exit 0; }
mkdir -p "$MNT"
if ! mount -t iso9660 -o ro "$dev" "$MNT" 2>/dev/null &&
   ! mount -t vfat -o ro "$dev" "$MNT" 2>/dev/null; then
    log "stage $stage: $LABEL on $dev cannot be mounted; attended install"
    exit 0
fi
if [ -f "$MNT/tlania-answers.cfg" ]; then
    mkdir -p "$KEEP"
    chmod 700 "$KEEP"
    for f in firstboot.answers late.sh; do
        if [ -f "$MNT/$f" ]; then
            cp "$MNT/$f" "$KEEP/$f"
            chmod 600 "$KEEP/$f"
        fi
    done
    if debconf-set-selections "$MNT/tlania-answers.cfg"; then
        : > "$DONE"
        log "stage $stage: answers loaded from $LABEL on $dev (unattended install)"
    else
        log "stage $stage: tlania-answers.cfg on $dev does not load; attended install"
        rm -rf "$KEEP"
    fi
else
    : > "$DONE"
    log "stage $stage: $LABEL on $dev has no tlania-answers.cfg; attended install"
fi
umount "$MNT" 2>/dev/null || true
# An answers disc in a second optical drive would later make apt-setup's `apt-cdrom add`
# fail ("no package files", it walks every drive; seen in QEMU 2026-11-22): once read, the
# drive is detached from the kernel for the rest of the install.
case $dev in
    */sr[0-9]*)
        if echo 1 > "$R/sys/block/${dev##*/}/device/delete" 2>/dev/null; then
            log "stage $stage: optical drive ${dev##*/} with $LABEL detached"
        fi ;;
esac
exit 0
