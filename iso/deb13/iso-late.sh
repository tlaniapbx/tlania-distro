#!/bin/sh
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# S-ISO spike late script (runs in-target, as root, from preseed
# late_command). The two signed pool repositories arrive as opaque tars
# on the media (apt-cdrom walks the whole media and fails on signed
# dists/ trees, see build-remaster-iso.sh); late_command has already
# unpacked them to /opt/tlania-iso and copied the public keyring to
# /root. This script installs the pool sources (file:/opt, Signed-By,
# D43 two Origins), installs the packages the offline system needs from
# them, sets the hostname and installs the first-boot oneshot that
# records the pool verification evidence (apt-get update + reinstall,
# gpgv on Release.gpg) on the serial console.
set -eu

KEYRING_SRC=/root/tlania-archive-keyring.gpg
KEYRING=/etc/apt/keyrings/tlania-archive-keyring.gpg

# 1. Trust anchor: the Tlania public key only (S-KEY; signed-by below).
mkdir -p /etc/apt/keyrings
cp "$KEYRING_SRC" "$KEYRING"

# 1b. Hostname: netcfg is disabled (offline install, see preseed.cfg), so
# nothing wrote /etc/hostname - debootstrap leaves "debian". lab-late.sh
# (runs after this) overrides with the lab SMBIOS serial when one is set.
if [ "$(cat /etc/hostname 2>/dev/null || true)" = debian ]; then
    echo tlania > /etc/hostname
    grep -q '^127\.0\.1\.1' /etc/hosts || printf '127.0.1.1\ttlania\n' >> /etc/hosts
fi

# 2. The two on-disc repositories (D43: different Origins), unpacked to
#    /opt/tlania-iso by late_command.
#    - Tlania (our packages, pinned above 500 by preferences below)
#    - Tlania-ISO-Debian (frozen Debian 13.8.0 closure, default priority)
cat > /etc/apt/sources.list.d/tlania-iso.sources <<'SOURCES'
Types: deb
URIs: file:/opt/tlania-iso/tlania
Suites: tlania-13
Components: main
Signed-By: /etc/apt/keyrings/tlania-archive-keyring.gpg

Types: deb
URIs: file:/opt/tlania-iso/debian
Suites: trixie-13.8.0
Components: main
Signed-By: /etc/apt/keyrings/tlania-archive-keyring.gpg
SOURCES

cat > /etc/apt/preferences.d/tlania-iso <<'PIN'
# D43: one Origin pinned above the default so Tlania packages always win
# against the frozen Debian closure; the closure stays at priority 500.
Package: *
Pin: release o=Tlania
Pin-Priority: 600
PIN

# 2b. Attempt-3 root cause (observed 2026-11-21, logs/bios-install.log and
#     /var/log/installer/syslog of the installed disk): base-installer and
#     apt-setup leave an ACTIVE `deb cdrom:` line in /etc/apt/sources.list
#     while late_command runs (finish-install.d/10apt-cdrom-setup comments
#     it only AFTER 07preseed has run late_command). in-target does not
#     mount the medium at /media/cdrom, so apt-get update exits 100:
#       Err:3 cdrom://[Debian GNU/Linux 13.8.0 ...] trixie Release
#       E: The repository 'cdrom://[...] trixie Release' does not have a
#          Release file.
#     The installed system must not depend on the medium (D34: everything
#     beyond the base system comes from the signed pool), so the cdrom
#     entries are commented here, exactly as 10apt-cdrom-setup does later
#     with apt-setup/disable-cdrom-entries=true (its sed is idempotent).
sed -i 's/^\(deb\(-src\)\{0,1\} cdrom:\)/#\1/' /etc/apt/sources.list

# 3. Offline install from the pool. apt verifies Release.gpg/InRelease of
# both repositories with the keyring above (S-KEY proved apt 3.0/sqv
# enforces Signed-By even for file: sources).
apt-get update
DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
    openssh-server qemu-guest-agent gpgv tlania-hello

# 4. First-boot oneshot: pool verification evidence on the serial console
# (the research doc's "first-boot oneshot unit" pattern, here used as the
# spike's measurement probe).
mkdir -p /usr/local/lib/tlania-spike
cat > /usr/local/lib/tlania-spike/iso-pool-verify.sh <<'VERIFY'
#!/bin/sh
# S-ISO evidence probe: booted-system facts + on-disc pool verification
# (apt-get update, reinstall from the pool, gpgv on Release.gpg) against
# the unpacked pool and, when attached, the install media. Output goes to
# the serial console; the END marker carries the real exit status (every
# failed check increments rc).
exec >/dev/console 2>&1 </dev/null
export PAGER=cat SYSTEMD_PAGER=cat
KEYRING=/etc/apt/keyrings/tlania-archive-keyring.gpg
POOL_T=/opt/tlania-iso/tlania
POOL_D=/opt/tlania-iso/debian
rc=0
check() { "$@" || { rc=$((rc + 1)); echo "CHECK FAILED: $*"; }; }
echo "===== S-ISO VERIFY BEGIN ====="
n=$(cat /var/lib/tlania-spike/boot-count 2>/dev/null || echo 0)
n=$((n + 1)); mkdir -p /var/lib/tlania-spike; echo "$n" > /var/lib/tlania-spike/boot-count
echo "--- boot #$n from disk (systemd $(systemctl is-system-running || true)) ---"
date -u
uname -a
cat /proc/cmdline /etc/debian_version /etc/hostname
echo "--- firmware mode / SecureBoot state ---"
if [ -d /sys/firmware/efi ]; then
    echo "boot mode: UEFI"
    for v in /sys/firmware/efi/efivars/SecureBoot-*; do
        [ -e "$v" ] || { echo "SecureBoot variable: absent"; continue; }
        # 4 attribute bytes + 1 value byte
        echo "SecureBoot variable (1=enabled): $(od -An -tu1 "$v" | awk '{print $NF}')"
    done
    command -v mokutil >/dev/null && mokutil --sb-state
    dmesg | grep -i 'secure boot' || true
else
    echo "boot mode: BIOS (SeaBIOS)"
fi
echo "--- pool-installed packages ---"
check dpkg-query -W -f='${Package}\t${Version}\t${Status}\n' \
    openssh-server qemu-guest-agent gpgv tlania-hello
echo "--- apt sources (no cdrom entry may be active) ---"
grep -n cdrom /etc/apt/sources.list || true
echo "--- apt-get update against the on-disc pool (file:/opt/tlania-iso, Signed-By) ---"
check apt-get update
echo "--- apt-cache policy tlania-hello (origin + D43 pin) ---"
# apt-cache, not apt: apt 3.0's `apt policy` pipes through a pager, which
# blocked this oneshot on /dev/console ("Press RETURN to continue",
# observed in the first SB boot, logs/sb-boot.log.fw-retry1).
apt-cache policy tlania-hello
echo "--- install one pool package: tlania-hello (reinstall = fresh fetch) ---"
check env DEBIAN_FRONTEND=noninteractive apt-get install -y --reinstall tlania-hello
check tlania-hello
echo "--- gpgv: verify the pool Release signatures (unpacked from the media) ---"
check gpgv --keyring "$KEYRING" \
    $POOL_T/dists/tlania-13/Release.gpg $POOL_T/dists/tlania-13/Release
check gpgv --keyring "$KEYRING" \
    $POOL_D/dists/trixie-13.8.0/Release.gpg $POOL_D/dists/trixie-13.8.0/Release
echo "--- on-disc media evidence (if the ISO is still attached) ---"
mkdir -p /cdrom
if mount -t iso9660 -o ro /dev/sr0 /cdrom 2>/dev/null; then
    sha256sum /cdrom/pool/tlania-pool.tar /cdrom/pool/debian-pool.tar
    check cmp /cdrom/pool/tlania-archive-keyring.gpg "$KEYRING"
    echo "media keyring == installed keyring"
    umount /cdrom
else
    echo "(install media not attached; pool already unpacked on disk)"
fi
echo "--- pool closure facts ---"
echo "Tlania repo Packages entries:   $(grep -c '^Package:' $POOL_T/dists/tlania-13/main/binary-amd64/Packages)"
echo "Debian closure entries:         $(grep -c '^Package:' $POOL_D/dists/trixie-13.8.0/main/binary-amd64/Packages)"
sha256sum $POOL_T/pool/main/t/tlania-hello/tlania-hello_*.deb
echo "===== S-ISO VERIFY END rc=$rc ====="
exit "$rc"
VERIFY
chmod 755 /usr/local/lib/tlania-spike/iso-pool-verify.sh

cat > /etc/systemd/system/tlania-iso-verify.service <<'UNIT'
[Unit]
Description=S-ISO spike: on-disc pool verification evidence
After=multi-user.target

[Service]
Type=oneshot
ExecStart=/usr/local/lib/tlania-spike/iso-pool-verify.sh
RemainAfterExit=yes

[Install]
WantedBy=multi-user.target
UNIT

systemctl enable tlania-iso-verify.service

# 5. Serial-console login proof for the boot tests: automatic root login
# on ttyS0 (lab-late.sh adds console=ttyS0 to the installed kernel
# command line), so the serial log shows a reachable shell without any
# typing. Throwaway spike media only.
mkdir -p /etc/systemd/system/serial-getty@ttyS0.service.d
cat > /etc/systemd/system/serial-getty@ttyS0.service.d/autologin.conf <<'GETTY'
[Service]
ExecStart=
ExecStart=-/sbin/agetty --autologin root -o '-p -f root' 115200 ttyS0 $TERM
GETTY

# Marker for the installer log: everything above this line that mentions
# "Setting up" in this in-target run came from the on-disc pool.
echo "S-ISO-LATE-DONE"
