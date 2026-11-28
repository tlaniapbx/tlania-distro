#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# shellcheck disable=SC2029  # remote commands are built on purpose
# Seam install of every Tlania .deb in a Proxmox LXC (T15.5 unit B): what a docker container
# cannot prove (the first boot firewall step and the nftables table need CAP_NET_ADMIN).
# Runs tests/deb/seam.sh phases unchanged inside the container; adds the `nftmatch` check.
#
# Host side (dev machine; needs `source $TLANIA_LAB/pve.env` for pve_ssh; VMID inside 200-249):
#   tests/deb/lxc-seam.sh create VMID           privileged Debian 13 CT (nesting=1), DHCP on vmbr0
#   tests/deb/lxc-seam.sh push VMID REPO        REPO (dir with the .deb set + Packages) -> /repo1,
#                                               seam.sh and this script -> /t
#   tests/deb/lxc-seam.sh start VMID PHASE...   runs `seam.sh PHASE[:ARG]` (or `nftmatch`) in order
#                                               inside the CT as transient unit seamb-run;
#                                               log /out/run.log, ends with "LXC-SEAM-DONE"
#   tests/deb/lxc-seam.sh poll VMID             tail of /out/run.log and the PASS/FAIL lines
#   tests/deb/lxc-seam.sh fetch VMID DIR        copies /out of the CT to DIR
#   tests/deb/lxc-seam.sh destroy VMID          stops and destroys the CT
# Inside the CT (root):
#   lxc-seam.sh nftmatch                        the live `nft list table inet tlania` equals the
#                                               table fwconfig --load builds from iptables.db in
#                                               an empty network namespace (rules and chains;
#                                               dynamic set elements left out)
set -u
OUT=${SEAM_OUT:-/out}
# LXC_SEAM_TEMPLATE default: the Debian 13 template on PVE_TEST_STORAGE_ISO (lab environment file)
TEMPLATE=${LXC_SEAM_TEMPLATE:-}
TEMPLATE_NAME=debian-13-standard_13.6-1_amd64.tar.zst
here=$(cd "$(dirname "$0")" && pwd)

vmid_ok() {
    case ${1:-} in 2[0-4][0-9]) ;; *) echo "VMID must be inside 200-249" >&2; exit 2 ;; esac
    # shellcheck source=/dev/null
    type pve_ssh > /dev/null 2>&1 || . "${PVE_ENV:-${TLANIA_LAB:?set TLANIA_LAB to the private lab directory}/pve.env}" 2> /dev/null
    type pve_ssh > /dev/null 2>&1 || { echo "pve_ssh missing: set PVE_ENV to the lab pve.env" >&2; exit 2; }
}

# table listing as one line per top-level set/chain ("set NAME|line|line..."), sorted, without
# the elements of dynamic sets (fail2ban/portknock/whitelist fill them at run time): the order in
# which the blocks were created does not matter
norm_table() {
    awk '/elements = \{/ { skip = 1 } skip { if (/\}/) skip = 0; next }
         /^\t(set|chain|map) / { if (b != "") print b; b = $1 " " $2; next }
         /^\t\}/ { print b; b = ""; next }
         b != "" { gsub(/^[ \t]+|[ \t]+$/, ""); if ($0 != "") b = b "|" $0 }' | sort
}

nftmatch() {
    local fw=/usr/share/tlania/privileged/fwconfig pass=0 fail=0
    mkdir -p "$OUT"
    if nft list table inet tlania > "$OUT/nft-live.txt" 2>&1; then
        echo "PASS: nft table inet tlania loaded ($(grep -c . "$OUT/nft-live.txt") lines)"; pass=$((pass + 1))
    else
        echo "FAIL: no nft table inet tlania"; echo "tests: pass=$pass fail=1"; return 1
    fi
    # fwconfig in library mode (no fw_main at include time) inside an empty network namespace
    unshare -n bash -c "php -r 'require \"$fw\"; exit(fw_main(array(\"fwconfig\", \"--load\")));' && nft list table inet tlania" \
        > "$OUT/nft-expected.txt" 2> "$OUT/nft-expected.err"
    if [ ! -s "$OUT/nft-expected.txt" ]; then
        echo "FAIL: fwconfig --load in a new netns built no table: $(head -c 300 "$OUT/nft-expected.err")"; fail=$((fail + 1))
    else
        norm_table < "$OUT/nft-expected.txt" > "$OUT/nft-expected.blocks"
        # tlania-packetbl adds its own base chain to the same table (packetbl.nft, loaded by
        # packetbl.service): allowed in the live table, never part of fwconfig's ruleset
        norm_table < "$OUT/nft-live.txt" | awk -F'|' '$1 != "chain packetbl"' > "$OUT/nft-live.blocks"
        if diff "$OUT/nft-expected.blocks" "$OUT/nft-live.blocks" > "$OUT/nft-match.diff"; then
            echo "PASS: live table inet tlania matches fwconfig's ruleset ($(wc -l < "$OUT/nft-live.blocks") sets/chains, packetbl chain: $(nft list chain inet tlania packetbl > /dev/null 2>&1 && echo present || echo absent))"; pass=$((pass + 1))
        else
            echo "FAIL: live table differs from fwconfig's ruleset"; head -n 30 "$OUT/nft-match.diff"; fail=$((fail + 1))
        fi
    fi
    if systemctl is-enabled tlania-firewall.service > /dev/null 2>&1; then
        echo "PASS: tlania-firewall.service enabled"; pass=$((pass + 1))
    else
        echo "FAIL: tlania-firewall.service not enabled"; fail=$((fail + 1))
    fi
    nft list tables | grep -q guard && { echo "FAIL: a guard table is still loaded: $(nft list tables | xargs)"; fail=$((fail + 1)); }
    echo "tests: pass=$pass fail=$fail"
    [ "$fail" -eq 0 ]
}

cmd=${1:-}; shift || true
case $cmd in
    nftmatch) nftmatch ;;
    create)
        vmid_ok "${1:-}"
        TEMPLATE=${TEMPLATE:-${PVE_TEST_STORAGE_ISO:?PVE_TEST_STORAGE_ISO is not set (lab environment file)}:vztmpl/$TEMPLATE_NAME}
        rootfs=${PVE_TEST_STORAGE_DISK:?PVE_TEST_STORAGE_DISK is not set (lab environment file)}
        pve_ssh "pct status $1 >/dev/null 2>&1 && { echo 'CT $1 exists'; exit 1; }; \
            pct create $1 $TEMPLATE --hostname tlania-seam$1 --cores 4 --memory 8192 --swap 1024 \
            --rootfs $rootfs:24 --net0 name=eth0,bridge=vmbr0,ip=dhcp --unprivileged 0 \
            --features nesting=1 --tags tlania,test,seam --start 1 > /dev/null && sleep 8 && \
            pct exec $1 -- systemctl is-system-running" ;;
    push)
        vmid_ok "${1:-}"; [ -f "${2:-}/Packages" ] || { echo "REPO needs a Packages index" >&2; exit 2; }
        tar -C "$2" -cf - --transform 's|^\.|repo1|' . | pve_ssh "cat > /tmp/lxcseam-$1.tar && \
            pct push $1 /tmp/lxcseam-$1.tar /root/repo.tar && rm -f /tmp/lxcseam-$1.tar && \
            pct exec $1 -- bash -c 'rm -rf /repo1 && tar -C / -xf /root/repo.tar && rm /root/repo.tar'"
        tar -C "$here" -cf - seam.sh lxc-seam.sh | pve_ssh "cat > /tmp/lxcseam-$1-t.tar && \
            pct push $1 /tmp/lxcseam-$1-t.tar /root/t.tar && rm -f /tmp/lxcseam-$1-t.tar && \
            pct exec $1 -- bash -c 'mkdir -p /t && tar -C /t -xf /root/t.tar && rm /root/t.tar && ls /t; ls /repo1/*.deb | wc -l'" ;;
    start)
        vmid_ok "${1:-}"; v=$1; shift
        # the phase list becomes /t/run.sh (no nested quoting through ssh + pct exec)
        {
            echo 'exec > /out/run.log 2>&1'
            for ph in "$@"; do
                if [ "$ph" = nftmatch ]; then s="bash /t/lxc-seam.sh nftmatch"
                else s="bash /t/seam.sh ${ph%%:*}$( [ "$ph" != "${ph#*:}" ] && echo " ${ph#*:}")"; fi
                printf 'echo "######## PHASE %s"; %s; echo "######## END %s rc=$?"\n' "$ph" "$s" "$ph"
            done
            echo 'echo LXC-SEAM-DONE'
        } | pve_ssh "cat > /tmp/lxcseam-$v-run.sh && pct push $v /tmp/lxcseam-$v-run.sh /t/run.sh && \
            rm -f /tmp/lxcseam-$v-run.sh && pct exec $v -- bash -c 'mkdir -p /out; systemctl reset-failed seamb-run 2>/dev/null; \
            systemd-run --unit seamb-run --setenv=SEAM_OUT=/out --setenv=DEBIAN_FRONTEND=noninteractive bash /t/run.sh'" ;;
    poll)
        vmid_ok "${1:-}"
        pve_ssh "pct exec $1 -- bash -c 'grep -E \"^(PASS|FAIL|######## END|tests:|LXC-SEAM-DONE)\" /out/run.log | tail -n 60; echo ---; tail -n 3 /out/run.log'" ;;
    fetch)
        vmid_ok "${1:-}"; mkdir -p "${2:?DIR}"
        pve_ssh "pct exec $1 -- bash -c 'journalctl --no-pager -p warning > /out/journal-warn.txt 2>&1; \
            cp /var/log/tlania/module-sync.log /out/module-sync.final.log 2>/dev/null; tar -C /out -cf - .'" | tar -C "$2" -xf - ;;
    destroy)
        vmid_ok "${1:-}"
        pve_ssh "pct stop $1 >/dev/null 2>&1; pct destroy $1 --purge 1" ;;
    *) sed -n '2,/^set /p' "$0" | sed '$d; s/^# \{0,1\}//' >&2; exit 2 ;;
esac
