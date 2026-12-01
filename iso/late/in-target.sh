#!/bin/sh
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# in-target.sh: the part of the Tlania ISO late_command that runs inside the installed system
# (T17.2), as root through d-i's in-target. Appends to /root/tlania-install.log.
# TLANIA_IN_TARGET_STEPS (tests only, iso/tests/preseed_test.sh): runs only the named steps
# (hostname, pool_current, sources), every file under the scratch root TLANIA_DI_ROOT.
set -eu
R=${TLANIA_DI_ROOT:-}
LOG=$R/root/tlania-install.log
log() { echo "$(date -u +%Y-%m-%dT%H:%M:%SZ) in-target: $*" >> "$LOG"; }

# D34 (offline install): apt reads ONLY /etc/apt/sources.list, where d-i keeps the pools of the medium,
# and ignores /etc/apt/sources.list.d. By the time this script runs, the tlania-release package has
# already put its online source (tlania.sources) in the target, so a plain apt-get would contact
# the Internet: an unpublished or unreachable repository (404, proxy, captive portal) then failed
# the whole install on a machine whose NIC was up (Proxmox attended install). Every apt call goes
# through this function.
apt_pool() { apt-get -o Dir::Etc::sourceparts=/nonexistent "$@"; }
export DEBIAN_FRONTEND=noninteractive PAGER=cat

# netcfg writes the host name only when the network step ran; an install without it (the
# answers medium may disable netcfg, the attended path may accept debootstrap's default) keeps
# "debian". Whatever the name, /etc/hosts must resolve it: sudo and postfix look it up, and
# without a NIC d-i leaves "127.0.1.1 debian" there (FX-26: "unable to resolve host tlania").
step_hostname() {
    if [ "$(cat "$R/etc/hostname" 2>/dev/null || true)" = debian ]; then
        echo tlania > "$R/etc/hostname"
        # the d-i line keeps its domain: "debian.example debian" -> "tlania.example tlania"
        sed -i '/^127\.0\.1\.1[[:space:]]/ s/\([[:space:]]\)debian\([.[:space:]]\|$\)/\1tlania\2/g' "$R/etc/hosts"
        log "host name set to tlania"
    fi
    h=$(cat "$R/etc/hostname")
    case $h in
        ''|*[!A-Za-z0-9.-]*) log "invalid host name in /etc/hostname: /etc/hosts not changed"; return 1 ;;
    esac
    if ! awk -v h="$h" '$1 !~ /^#/ { for (i = 2; i <= NF; i++) if ($i == h) f = 1 } END { exit !f }' "$R/etc/hosts"; then
        if grep -q '^127\.0\.1\.1[[:space:]]' "$R/etc/hosts"; then
            sed -i "s/^127\.0\.1\.1[[:space:]].*/127.0.1.1\t$h/" "$R/etc/hosts"
        else
            printf '127.0.1.1\t%s\n' "$h" >> "$R/etc/hosts"
        fi
        log "/etc/hosts: 127.0.1.1 resolves $h"
    fi
    # FX-08: without network d-i asks no domain, so `hostname --fqdn` (the first name of the
    # line) has none and the postfix postinst wrote myhostname = <host>.UNKNOWN. The host gets
    # <host>.localdomain; a domain netcfg or the administrator gave is kept.
    case $h in
        *.*) ;;
        *)  awk -v h="$h" 'BEGIN { OFS = "\t" }
                 $1 == "127.0.1.1" && $2 !~ /\./ { for (i = 2; i <= NF; i++) if ($i == h) f = 1
                     if (f) { s = $1 OFS h ".localdomain"; for (i = 2; i <= NF; i++) s = s OFS $i; print s; next } }
                 { print }' "$R/etc/hosts" > "$R/etc/hosts.tlania" &&
                if cmp -s "$R/etc/hosts" "$R/etc/hosts.tlania"; then rm -f "$R/etc/hosts.tlania"
                else cat "$R/etc/hosts.tlania" > "$R/etc/hosts"; rm -f "$R/etc/hosts.tlania"; log "/etc/hosts: 127.0.1.1 $h.localdomain $h"; fi ;;
    esac
    fqdn=$(awk -v h="$h" '$1 !~ /^#/ { for (i = 2; i <= NF; i++) if ($i == h) { print $2; exit } }' "$R/etc/hosts")
    case $fqdn in
        *.*) mail_fqdn "$fqdn" ;;
        *) log "no domain for $h in /etc/hosts: postfix not changed" ;;
    esac
}

# mail_fqdn FQDN: postfix myhostname (and mydestination, which repeats it) and /etc/mailname
# get FQDN when they have no domain or the postinst's ".UNKNOWN" one; a real domain is kept.
# Without postfix nothing changes.
mail_fqdn() {
    cf=$R/etc/postfix/main.cf
    [ -f "$cf" ] || return 0
    old=$(sed -n 's/^myhostname[[:space:]]*=[[:space:]]*//p' "$cf" | tail -1)
    fix=
    case $old in
        '') printf 'myhostname = %s\n' "$1" >> "$cf"; log "postfix: myhostname = $1" ;;
        *[!A-Za-z0-9.-]*) log "postfix myhostname '$old' not changed" ;;
        *.UNKNOWN) fix=1 ;;
        *.*) ;;
        *) fix=1 ;;
    esac
    if [ -n "$fix" ]; then
        re=$(printf '%s' "$old" | sed 's/\./\\./g')
        sed -i -E "/^(myhostname|mydestination)[[:space:]]*=/ s/(^|[=,[:space:]])$re([,[:space:]]|\$)/\\1$1\\2/g" "$cf"
        log "postfix: myhostname $old -> $1"
    fi
    m=$(cat "$R/etc/mailname" 2>/dev/null || true)
    case $m in
        *.UNKNOWN|'') ;;
        *.*) return 0 ;;
    esac
    echo "$1" > "$R/etc/mailname"
    log "/etc/mailname: $1"
}

# FX-90: d-i installs the base system and the kernel from the netinst, whose versions can be
# older than the pools' (ISO round 5: krb5 +deb13u1 installed, +deb13u2 in the pool).
# pkgsel/upgrade safe-upgrade upgraded them before tasksel; this repeats it (a no-op then, and
# it still holds when an answers medium changed pkgsel/upgrade), keeping configuration files
# the install changed, then an apt simulation against the pools (the only sources now) must
# find nothing to upgrade: no installed package stays older than the pool.
step_pool_current() {
    apt_pool -y -q --no-install-recommends -o Dpkg::Options::=--force-confdef \
        -o Dpkg::Options::=--force-confold upgrade --with-new-pkgs >> "$LOG" 2>&1 ||
        { log "apt-get upgrade against the pool failed"; return 1; }
    sim=$(apt_pool -s dist-upgrade 2>> "$LOG") || { log "apt-get -s dist-upgrade against the pool failed"; return 1; }
    old=$(printf '%s\n' "$sim" | awk '$1 == "Inst" {printf "%s ", $2}')
    if [ -n "$old" ]; then log "FAILED: still older than the pool after the upgrade: $old"; return 1; fi
    log "every installed package is at the pool version (nothing to upgrade from the pool)"
}

# Debian mirrors of the installed system (FX-25, plan L58): point releases and security updates
# once it has network. Written last, after every apt run of this script, so the install never
# reaches them (D34: it needs no network); the pool of the medium stays in /etc/apt/sources.list
# next to them. An existing file (a re-run, the answers late.sh) is kept.
DEBIAN_SOURCES=/etc/apt/sources.list.d/debian.sources
step_sources() {
    k=/usr/share/keyrings/debian-archive-keyring.pgp
    [ -f "$R$k" ] || { log "missing $k (debian-archive-keyring): no Debian sources"; return 1; }
    if [ -e "$R$DEBIAN_SOURCES" ]; then log "$DEBIAN_SOURCES exists; kept"; return 0; fi
    mkdir -p "$R${DEBIAN_SOURCES%/*}"
    cat > "$R$DEBIAN_SOURCES" <<EOF
# Debian 13 (trixie) sources of this Tlania system, written by the ISO install. The pool of
# the install medium (/etc/apt/sources.list) only served the offline install; these bring the
# Debian point releases (trixie, trixie-updates) and the security updates (trixie-security)
# once the system has network. Tlania packages come from tlania.sources (tlania-release).
Types: deb
URIs: http://deb.debian.org/debian
Suites: trixie trixie-updates
Components: main non-free-firmware
Signed-By: $k

Types: deb
URIs: http://security.debian.org/debian-security
Suites: trixie-security
Components: main non-free-firmware
Signed-By: $k
EOF
    chmod 644 "$R$DEBIAN_SOURCES"
    log "Debian sources added: $DEBIAN_SOURCES (trixie, trixie-updates, trixie-security)"
}

if [ -n "${TLANIA_IN_TARGET_STEPS:-}" ]; then
    for s in $TLANIA_IN_TARGET_STEPS; do "step_$s"; done
    exit 0
fi

# S-ISO stall 3: while late_command runs, the netinst's `deb cdrom:` line is still active and
# in-target does not mount the medium, so any apt-get update would fail. d-i comments it
# later anyway (apt-setup/disable-cdrom-entries); the same idempotent sed runs here first.
sed -i 's/^\(deb\(-src\)\{0,1\} cdrom:\)/#\1/' /etc/apt/sources.list
apt_pool update >> "$LOG" 2>&1 || { log "apt-get update against the pool failed"; exit 1; }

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
    apt_pool install -y $extras >> "$LOG" 2>&1 || { log "installing $extras failed"; exit 1; }
fi
step_pool_current

step_hostname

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

step_sources
