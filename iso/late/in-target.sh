#!/bin/sh
# in-target.sh: the part of the Tlania ISO late_command that runs inside the installed system
# (T17.2), as root through d-i's in-target. Appends to /root/tlania-install.log.
set -eu
LOG=/root/tlania-install.log
log() { echo "$(date -u +%Y-%m-%dT%H:%M:%SZ) in-target: $*" >> "$LOG"; }
export DEBIAN_FRONTEND=noninteractive PAGER=cat

# S-ISO stall 3: while late_command runs, the netinst's `deb cdrom:` line is still active and
# in-target does not mount the medium, so any apt-get update would fail. d-i comments it
# later anyway (apt-setup/disable-cdrom-entries); the same idempotent sed runs here first.
sed -i 's/^\(deb\(-src\)\{0,1\} cdrom:\)/#\1/' /etc/apt/sources.list
apt-get update >> "$LOG" 2>&1 || { log "apt-get update against the pool failed"; exit 1; }

# What finish-install.d/08hw-detect would have added (removed for #1110957): the guest agent
# of the detected hypervisor, or the CPU microcode on bare metal. All of them are in the pool
# (iso/packages/installer-extras.list).
extras=
virt=$(systemd-detect-virt 2>/dev/null || true)
case $virt in
    kvm|qemu) extras=qemu-guest-agent ;;
    vmware) extras=open-vm-tools ;;
    microsoft) extras=hyperv-daemons ;;
    none|'')
        case $(awk '/^vendor_id/ {print $3; exit}' /proc/cpuinfo) in
            GenuineIntel) extras=intel-microcode ;;
            AuthenticAMD) extras=amd64-microcode ;;
        esac ;;
esac
log "virtualization: ${virt:-unknown}; hardware extras: ${extras:-none}"
if [ -n "$extras" ]; then
    # shellcheck disable=SC2086 # one word or none
    apt-get install -y $extras >> "$LOG" 2>&1 || { log "installing $extras failed"; exit 1; }
fi

# netcfg writes the host name only when the network step ran; an install without it (the
# answers medium may disable netcfg) keeps debootstrap's "debian".
if [ "$(cat /etc/hostname 2>/dev/null || true)" = debian ]; then
    echo tlania > /etc/hostname
    grep -q '^127\.0\.1\.1' /etc/hosts || printf '127.0.1.1\ttlania\n' >> /etc/hosts
    log "host name set to tlania"
fi

# First-boot units (tlania-firstboot). A build with a partial component set (no
# tlania-firstboot yet) is logged, not fatal: the tlania metapackage, when present, pulls it.
# (A file test, not `systemctl cat`: in the d-i chroot that exits 0 for a missing unit.)
for u in tlania-firstboot.service amportal-reload.service; do
    if [ -e "/usr/lib/systemd/system/$u" ] || [ -e "/etc/systemd/system/$u" ]; then
        systemctl enable "$u" >> "$LOG" 2>&1
        log "enabled $u"
    else
        log "unit $u not installed; not enabled"
    fi
done
log "packages from the pool: $(dpkg-query -W -f='${Package}\n' 'tlania*' 2>/dev/null | tr '\n' ' ')"

# Packages the product replaced during this install leave their configuration behind in
# state "rc" (seen 2026-11-22: exim4-* of tasksel "standard" replaced by postfix,
# systemd-timesyncd by chrony). The system is new, so that configuration holds no data:
# purged, so every package of the installed system is in state "ii" (T17.5b).
rc=$(dpkg-query -W -f='${db:Status-Abbrev} ${Package}\n' | awk '$1 == "rc" {print $2}')
if [ -n "$rc" ]; then
    # shellcheck disable=SC2086 # package names, one word each
    dpkg --purge $rc >> "$LOG" 2>&1 || { log "purging the removed packages failed: $rc"; exit 1; }
    log "purged packages replaced during the install: $(echo "$rc" | tr '\n' ' ')"
fi
