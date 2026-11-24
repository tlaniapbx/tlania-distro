#!/bin/bash
# qemu-preseed.sh: the test-only preseed of the QEMU target of netinstall/tests/test-netinstall.sh
# (sourced; tested by netinstall/tests/qemu_preseed_test.sh).
#
#   netinst_preseed ROOT_HASH SERVER STAMP < lab/preseed/trixie-minimal.cfg > preseed.cfg
#
# The lab preseed with ROOT_HASH in place of @ROOT_PASSWORD_HASH@ and its late command replaced
# by one that fetches root's authorized_keys and lab-late.sh from SERVER (http://HOST:PORT).
# STAMP is a snapshot.debian.org timestamp (20261123T160000Z): the mirror (trixie,
# trixie-updates) becomes snapshot.debian.org/archive/debian/STAMP and the security archive
# snapshot.debian.org/archive/debian-security/STAMP, so every Debian package the installer
# downloads comes from that one point in time. apt-setup's 91security always writes
# http://HOST/debian-security (apt-setup 0.198 has no path setting; a snapshot host there is a
# 404 and a critical "Cannot access repository" dialog that stops the unattended install), so
# security is taken out of services-select and added as local0 (60local writes the line as
# given; Debian's archive keyring signs it). STAMP "live" keeps the lab preseed's mirror.
# Any other STAMP: exit 2, nothing on stdout.
netinst_preseed() {
    local hash=$1 src=$2 stamp=$3
    if [ "$stamp" != live ]; then
        [[ $stamp =~ ^([0-9]{4})([0-9]{2})([0-9]{2})T([0-9]{2})([0-9]{2})([0-9]{2})Z$ ]] &&
            date -u -d "${BASH_REMATCH[1]}-${BASH_REMATCH[2]}-${BASH_REMATCH[3]} ${BASH_REMATCH[4]}:${BASH_REMATCH[5]}:${BASH_REMATCH[6]}" > /dev/null 2>&1 ||
            { echo "netinst_preseed: '$stamp' is not a snapshot.debian.org timestamp (like 20261123T160000Z) nor live" >&2; return 2; }
    fi
    awk -v h="$hash" -v src="$src" -v stamp="$stamp" '
        /^d-i preseed\/late_command/ {skip = 1}
        skip { if ($0 !~ /\\$/) skip = 0; next }
        stamp != "live" && /^d-i mirror\/http\/hostname / { print "d-i mirror/http/hostname string snapshot.debian.org"; next }
        stamp != "live" && /^d-i mirror\/http\/directory / {
            print "d-i mirror/http/directory string /archive/debian/" stamp
            print "d-i apt-setup/services-select multiselect updates"
            print "d-i apt-setup/local0/repository string http://snapshot.debian.org/archive/debian-security/" stamp " trixie-security main non-free-firmware"
            print "d-i apt-setup/local0/comment string Debian security, snapshot " stamp
            next
        }
        { gsub(/@ROOT_PASSWORD_HASH@/, h); print }
        END {
            print "d-i preseed/late_command string \\"
            print "    mkdir -p -m 700 /target/root/.ssh; \\"
            print "    wget -q -O /target/root/.ssh/authorized_keys " src "/authorized_keys; \\"
            print "    chmod 600 /target/root/.ssh/authorized_keys; \\"
            print "    wget -q -O /target/root/lab-late.sh " src "/lab-late.sh; \\"
            print "    in-target sh /root/lab-late.sh; \\"
            print "    rm -f /target/root/lab-late.sh"
        }'
}
