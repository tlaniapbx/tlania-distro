#!/usr/bin/env bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# apt upgrade of an installed lab VM from the staging testing suite (T19.3 box "apt upgrade desde
# la suite testing de staging en la VM instalada (un paquete reconstruido con una versión mayor)").
#
#   lab/pve-apt-upgrade.sh VMID --run-dir DIR --package PKG --version VERSION
#                          (--suite-url URL | --local-repo REPO) [--suite tlania-13-testing]
#                          [--component main] [--keyring FILE] [--snapshot installed]
#                          [--quick "pages battery"] [--battery "setup 00 01 02 03"] [--tests-ref REF]
#   lab/pve-apt-upgrade.sh --print-guest     the guest program (below), for review
#
# DIR is the run directory of the install (lab/iso-answers.sh, then lab/pve-iso-install.sh
# --snapshot installed). PKG is the rebuilt package, VERSION the higher version it carries.
# The source is either the staging suite URL or REPO, a local lab repository (a published tree
# with dists/SUITE/) served from this machine on 127.0.0.1:(29000+VMID) only and reached by the
# guest through an SSH reverse forward to its own loopback. --keyring FILE (local) is pushed to the
# guest for that source as /run/tlania-guitest-upgrade.pgp (outside /root: apt checks the signature
# as the user _apt, which cannot read /root; a key there gives "is not signed"), removed with the
# guest program; without it the installed tlania-archive-keyring signs it. Steps:
#   1 guard     VMID 200-249 (lab_vmid_ok) and every usage check, before any call
#   2 work dir  DIR/upgrade-VMID-SNAPSHOT/ (0700, must not exist; DIR/upgrade-VMID-SNAPSHOT.txt
#               must not exist either) gets a copy of the run directory's inputs, as
#               lab/pve-battery.sh makes a pass directory
#   3 rollback  owner tag, rollback to SNAPSHOT, start, guest agent, guest IPv4 (kept in a
#               variable, never printed), SSH with the run key; tunnel 127.0.0.1:(28000+VMID) ->
#               guest port 22 (plus the reverse forward for REPO)
#   4 upgrade   the guest program (/root/tlania-guitest-upgrade/upgrade.sh, as root) never writes
#               /etc/apt: apt reads a temporary source directory (-o Dir::Etc::SourceParts) with
#               copies of the guest's sources (the unpublished online Tlania source left out, as
#               tlaniaPBX tests/real-server/vm.sh does) plus the staging source, removed on exit.
#               apt and dpkg run in the C locale (the installed guest is es_MX), so the checks read
#               their English messages. The guest's logs (update, upgrade, second, state-*,
#               failed-*) are copied back to DIR/upgrade-VMID-SNAPSHOT/guest-logs/ (0700).
#               Checks, one line each:
#                 version         apt-get update && apt-get -y upgrade (no --force-conf option,
#                                 stdin closed) installs PKG at VERSION, higher than before;
#                                 a failed upgrade names the packages dpkg failed on
#                 conffile        no conffile prompt in the upgrade output
#                 trigger         the tlania-framework trigger ran exactly once (D25)
#                 services        asterisk, apache2, mariadb, php*-fpm active; no new failed unit
#                 data            sha256 before/after: MariaDB dump of the Tlania databases, one
#                                 per table (a change names mariadb:DB.TABLE), sqlite3 .dump of
#                                 each /var/www/db/*.db, /etc/asterisk/*_custom.conf; not compared
#                                 (named in the detail): samples.db (tlania-framework sampler.php
#                                 writes it every minute, tests/migration/source_unchanged.sh) and
#                                 asterisk.module_xml (tlaniaPBX caches stamped with time(), rewritten
#                                 by every framework reload)
#                 second-upgrade  a second apt-get -y upgrade has nothing to do
#                 source-removed  the staging source is gone (no file under /etc/apt names it,
#                                 apt-cache policy does not list it)
#               The database password is read on the guest (/etc/tlania.conf). Before the first
#               state the program waits for the boot (systemctl is-system-running --wait) and for
#               MariaDB to answer; a database that never answers is a red data check.
#   5 quick     guest program removed, then lab/qemu-iso-stages.sh --stages QUICK --battery
#               BATTERY with PSTN=0 through the tunnel (pages + stages 02 03 by default, after
#               setup, 00 and 01: stage 01 creates the GUITEST extensions 02 and 03 register and call);
#               --tests-ref REF (default TLANIA_TESTS_REF; unset: the GUI suites at HEAD, the
#               battery at debian13) takes them from that revision (the rc tag)
#   6 stop      tunnel and local server stopped (also by the exit trap), VM stopped
# DIR/upgrade-VMID-SNAPSHOT.txt: "vmid N", "snapshot NAME", "source staging|local suite SUITE
# package PKG VERSION" (never the URL), the "tests-ref REF tlania-distro SHA ..." line of the quick
# subset, one "NAME: PASS|FAIL (detail)" line per check (a check
# without a result line is FAIL), the quick suite lines, then "UPGRADE: PASS" or
# "UPGRADE: FAIL (...)". Exit 0 on PASS, 1 on FAIL (also a failed lab step), 2 on a usage error.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)

print_guest() {
    cat <<'GUEST'
#!/bin/bash
# Guest program of lab/pve-apt-upgrade.sh (T19.3). Runs as root on the guest with PKG, VER, URI,
# SUITE, COMPONENT and KEYRING in the environment. One "NAME: PASS|FAIL (detail)" line per check
# (version conffile trigger services data second-upgrade source-removed). /etc/apt is never
# written: apt reads a temporary source directory, removed on exit. Exit 0 when every check passed.
set -uo pipefail
APT_ETC=${GUITEST_APT_ETC:-/etc/apt}
WWWDB=${GUITEST_WWWDB:-/var/www/db}
ASTETC=${GUITEST_ASTETC:-/etc/asterisk}
CONF=${GUITEST_TLANIA_CONF:-/etc/tlania.conf}
WORK=${GUITEST_WORK:-/root/tlania-guitest-upgrade}
ONLINE=https://tlaniapbx.github.io/tlania-repo/debian
: "${PKG:?}" "${VER:?}" "${URI:?}" "${SUITE:?}" "${COMPONENT:?}" "${KEYRING:?}"
export DEBIAN_FRONTEND=noninteractive LC_ALL=C LANGUAGE=
parts=$WORK/sources.d
failed=0
VOLATILE='mariadb:asterisk.module_xml samples.db'
verdict() { echo "$1: $2 ($3)"; [ "$2" = PASS ] || failed=1; }
trap 'rm -rf "$parts"' EXIT
umask 077
mkdir -p "$WORK"
rm -rf "$parts"
mkdir "$parts"
for f in "$APT_ETC"/sources.list.d/*.sources "$APT_ETC"/sources.list.d/*.list; do
    [ -f "$f" ] || continue
    if [ "$URI" != "$ONLINE" ] && grep -qF "$ONLINE" "$f"; then continue; fi
    cp -p "$f" "$parts/"
done
printf 'Types: deb\nURIs: %s\nSuites: %s\nComponents: %s\nSigned-By: %s\n' "$URI" "$SUITE" "$COMPONENT" "$KEYRING" \
    > "$parts/guitest-upgrade.sources"
chmod 644 "$parts"/*
APTO=(-o "Dir::Etc::SourceParts=$parts")
pw=$(sed -n 's/^mysqlrootpwd=//p' "$CONF" 2>/dev/null | head -n1)
# db_up: MariaDB answers (the program runs right after the rollback and boot)
db_up() { MYSQL_PWD=$pw mariadb -N -B -u root -e 'SELECT 1' >/dev/null 2>&1; }

# state FILE: one "NAME SHA256" line per data item (MariaDB: one per table, mariadb:DB.TABLE)
state() {
    local dbs f t=$WORK/tables
    {
        if [ -n "$pw" ]; then
            dbs=$(MYSQL_PWD=$pw mariadb -N -B -u root -e 'SHOW DATABASES' | grep -vxE 'information_schema|mysql|performance_schema|sys' | paste -sd' ')
            rm -rf "$t"; mkdir "$t"
            # the dump split at its "USE `DB`" and "-- ... for table `T`" lines; the server version
            # header is left out (a MariaDB update is not a data change)
            if [ -z "$dbs" ]; then echo "mariadb:unavailable 0"
            else
                # shellcheck disable=SC2086  # a list of database names
                MYSQL_PWD=$pw mariadb-dump -u root --skip-dump-date --single-transaction --databases $dbs |
                    awk -v d="$t" 'BEGIN { k = "mariadb" }
                        /^-- (MariaDB dump|Host:|Server version)/ { next }
                        /^USE `/ { db = $2; gsub(/[`;]/, "", db); k = "mariadb:" db }
                        /^-- (Table structure|Dumping data) for table `/ { n = $NF; gsub(/`/, "", n); k = "mariadb:" db "." n }
                        k != o { if (o != "") close(d "/" o); o = k }
                        { print >> (d "/" k) }'
            fi
            for f in "$t"/*; do [ -f "$f" ] && echo "$(basename "$f") $(sha256sum < "$f" | cut -c1-64)"; done
            rm -rf "$t"
        fi
        for f in "$WWWDB"/*.db; do [ -f "$f" ] && echo "$(basename "$f") $(sqlite3 "$f" .dump | sha256sum | cut -c1-64)"; done
        for f in "$ASTETC"/*_custom.conf; do [ -f "$f" ] && echo "$(basename "$f") $(sha256sum < "$f" | cut -c1-64)"; done
    } > "$1"
}
failed_units() { systemctl list-units --failed --no-legend --plain 2>/dev/null | awk '{print $1}' | sort -u; }

old=$(dpkg-query -W -f='${Version}' "$PKG" 2>/dev/null || true)
# the boot settles and MariaDB answers before the first state (an empty dump is never compared)
timeout "${GUITEST_BOOT_WAIT:-300}" systemctl is-system-running --wait >/dev/null 2>&1 || true
if [ -n "$pw" ]; then
    i=0
    until db_up || [ "$i" -ge "${GUITEST_DB_WAIT:-90}" ]; do sleep "${GUITEST_DB_INTERVAL:-2}"; i=$((i + 1)); done
fi
state "$WORK/state-before.log"
failed_units > "$WORK/failed-before.log"
if ! apt-get "${APTO[@]}" update > "$WORK/update.log" 2>&1; then
    verdict version FAIL "apt-get update failed: $(grep -aE '^(E|Err):' "$WORK/update.log" | tail -n1 | cut -c1-160)"
    for c in conffile trigger services data second-upgrade; do verdict "$c" FAIL "upgrade not run"; done
else
    apt-get "${APTO[@]}" -y upgrade < /dev/null > "$WORK/upgrade.log" 2>&1
    urc=$?
    new=$(dpkg-query -W -f='${Version}' "$PKG" 2>/dev/null || true)
    echo "info: upgraded $(sed -nE 's/^Unpacking ([^ ]+) .*/\1/p' "$WORK/upgrade.log" | paste -sd' ')"
    de=$(sed -nE 's/^dpkg: error processing package ([^ ]+) .*/\1/p' "$WORK/upgrade.log" | awk '!s[$0]++' | paste -sd' ')
    if [ "$urc" != 0 ]; then verdict version FAIL "apt-get upgrade exit $urc ($PKG ${old:-none} -> ${new:-none})${de:+; dpkg errors: $de}"
    elif [ "$new" != "$VER" ]; then verdict version FAIL "$PKG ${old:-none} -> ${new:-none}, $VER expected"
    elif ! dpkg --compare-versions "$new" gt "${old:-0}"; then verdict version FAIL "$PKG $new not higher than $old"
    else verdict version PASS "$PKG $old -> $new"; fi
    if grep -aqE "Configuration file '|conffile prompt|\(Y/I/N/O/D/Z\)" "$WORK/upgrade.log"; then verdict conffile FAIL "conffile prompt in the upgrade output"
    else verdict conffile PASS "no conffile prompt"; fi
    n=$(grep -ac 'Processing triggers for tlania-framework' "$WORK/upgrade.log")
    if [ "$n" = 1 ]; then verdict trigger PASS "tlania-framework trigger ran 1 time"
    else verdict trigger FAIL "tlania-framework trigger ran $n times, 1 expected (D25)"; fi
    units="asterisk apache2 mariadb $(systemctl list-units --type=service --all --no-legend --plain 'php*-fpm.service' 2>/dev/null | awk '{sub(/\.service$/, "", $1); print $1}' | paste -sd' ')"
    down=''
    for u in $units; do [ "$(systemctl is-active "$u" 2>/dev/null)" = active ] || down="$down $u"; done
    failed_units > "$WORK/failed-after.log"
    nf=$(comm -13 "$WORK/failed-before.log" "$WORK/failed-after.log" | paste -sd' ')
    if [ -n "$down" ] || [ -n "$nf" ]; then verdict services FAIL "inactive:${down:- none}; new failed units: ${nf:-none}"
    else verdict services PASS "$units active; no new failed unit"; fi
    state "$WORK/state-after.log"
    ch=$(awk -v v=" $VOLATILE " 'NR == FNR { b[$1] = $2; next } index(v, " " $1 " ") { delete b[$1]; next }
        { if (b[$1] != $2) printf "%s ", $1; delete b[$1] } END { for (k in b) if (!index(v, " " k " ")) printf "%s(gone) ", k }' \
        "$WORK/state-before.log" "$WORK/state-after.log")
    if [ -z "$pw" ]; then verdict data FAIL "no mysqlrootpwd in $CONF: MariaDB not compared"
    elif grep -q '^mariadb:unavailable ' "$WORK/state-before.log"; then verdict data FAIL "MariaDB not answering before the upgrade: no dump to compare"
    elif grep -q '^mariadb:unavailable ' "$WORK/state-after.log"; then verdict data FAIL "MariaDB not answering after the upgrade: no dump to compare"
    elif [ -n "$ch" ]; then verdict data FAIL "changed: ${ch% }; volatile, not compared: $VOLATILE"
    else verdict data PASS "mariadb dump ($(grep -c '^mariadb:' "$WORK/state-after.log") tables), $(grep -c '\.db ' "$WORK/state-after.log") sqlite databases, $(grep -c '_custom\.conf ' "$WORK/state-after.log") *_custom.conf unchanged; volatile, not compared: $VOLATILE"; fi
    apt-get "${APTO[@]}" -y upgrade < /dev/null > "$WORK/second.log" 2>&1
    if grep -aq '^0 upgraded, 0 newly installed, 0 to remove' "$WORK/second.log"; then verdict second-upgrade PASS "nothing to do"
    else verdict second-upgrade FAIL "$(grep -aE '^[0-9]+ upgraded' "$WORK/second.log" | head -n1)"; fi
fi
rm -rf "$parts"
if [ -e "$parts" ]; then verdict source-removed FAIL "temporary source directory left"
elif grep -rqsF "$URI" "$APT_ETC"; then verdict source-removed FAIL "a file under $APT_ETC names the staging source"
elif apt-cache policy 2>/dev/null | grep -qF "$URI"; then verdict source-removed FAIL "apt-cache policy still lists the staging source"
else verdict source-removed PASS "no guitest source left"; fi
exit "$failed"
GUEST
}

usage() { sed -n '2,63p' "$0" | sed 's/^# \{0,1\}//'; }
die() { printf 'pve-apt-upgrade: %s\n' "$*" >&2; exit 2; }
log() { printf '[%s] %s\n' "$(date +%T)" "$*" >&2; }

[ $# -ge 1 ] || { usage >&2; exit 2; }
case $1 in
    -h|--help) usage; exit 0 ;;
    --print-guest) print_guest; exit 0 ;;
esac
vmid=$1; shift
# shellcheck source=lab/lib/pve.sh
. "$here/lib/pve.sh"
lab_vmid_ok "$vmid" || exit 2
run="" pkg="" ver="" url="" repo="" suite=tlania-13-testing comp=main keyring="" snap=installed
quick="pages battery" stages="setup 00 01 02 03"
tests_ref=${TLANIA_TESTS_REF:-} tests_ref_set=${TLANIA_TESTS_REF:+1}
while [ $# -gt 0 ]; do
    [ $# -ge 2 ] || die "$1 needs a value"
    case $1 in
        --run-dir) run=$2 ;;
        --package) pkg=$2 ;;
        --version) ver=$2 ;;
        --suite-url) url=$2 ;;
        --local-repo) repo=$2 ;;
        --suite) suite=$2 ;;
        --component) comp=$2 ;;
        --keyring) keyring=$2 ;;
        --snapshot) snap=$2 ;;
        --quick) quick=$2 ;;
        --battery) stages=$2 ;;
        --tests-ref) tests_ref=$2; tests_ref_set=1 ;;
        *) die "unknown option: $1" ;;
    esac
    shift 2
done
[[ $pkg =~ ^[a-z0-9][a-z0-9+.-]+$ ]] || die "--package: a Debian package name is required"
[[ $ver =~ ^[A-Za-z0-9][A-Za-z0-9.+~:-]*$ ]] || die "--version: a Debian version is required"
[[ $suite =~ ^[A-Za-z0-9][A-Za-z0-9._-]*$ ]] || die "--suite: bad name '$suite'"
[[ $comp =~ ^[A-Za-z0-9][A-Za-z0-9._-]*$ ]] || die "--component: bad name '$comp'"
[[ $snap =~ ^[A-Za-z][A-Za-z0-9_-]{0,39}$ ]] || die "--snapshot: bad name '$snap'"
if [ -n "$url" ] && [ -n "$repo" ]; then die "give --suite-url or --local-repo, not both"; fi
if [ -n "$url" ]; then
    [[ $url =~ ^https?://[A-Za-z0-9.:/_~+%-]+$ ]] || die "--suite-url: an http(s) URL without quotes or spaces"
elif [ -n "$repo" ]; then
    [ -r "$repo/dists/$suite/InRelease" ] || [ -r "$repo/dists/$suite/Release" ] ||
        die "--local-repo: no dists/$suite/InRelease or Release"
    repo=$(cd "$repo" && pwd)
else
    die "give --suite-url URL or --local-repo REPO"
fi
[ -z "$keyring" ] || [ -r "$keyring" ] || die "--keyring: not readable"
for w in $quick; do case $w in pages|funca|funcb|battery) ;; *) die "--quick: unknown suite '$w'" ;; esac; done
for w in $stages; do [[ $w =~ ^[a-z0-9]+$ ]] || die "--battery: bad stage '$w'"; done
[ -z "$tests_ref_set" ] || lab_ref_ok "$tests_ref" || die "--tests-ref: bad revision"
{ [ -n "$run" ] && [ -d "$run" ] && [ -r "$run/id_ed25519" ] && [ -r "$run/root.pw" ] &&
    { [ -r "$run/media/firstboot.answers" ] || { [ -r "$run/admin.pw" ] && [ -r "$run/mariadb.pw" ]; }; }; } ||
    die "--run-dir DIR from lab/iso-answers.sh is required"
run=$(cd "$run" && pwd)
P=$run/upgrade-$vmid-$snap
RES=$P.txt
if [ -e "$P" ] || [ -e "$RES" ]; then die "result exists: upgrade-$vmid-$snap (each run needs its own)"; fi
command -v jq >/dev/null || die "missing tool: jq"
[ -z "$repo" ] || command -v python3 >/dev/null || die "missing tool: python3 (serves --local-repo)"

# the work directory: a copy of the run directory's inputs (lab/pve-battery.sh does the same)
(umask 077 && mkdir "$P")
for f in id_ed25519 id_ed25519.pub root.pw admin.pw mariadb.pw known_hosts; do
    [ ! -e "$run/$f" ] || cp -p "$run/$f" "$P/$f"
done
if [ -d "$run/media" ]; then
    cp -pR "$run/media" "$P/media"
else
    (umask 077 && mkdir "$P/media" &&
        { printf 'TLANIA_MARIADB_PASSWORD=%s\n' "$(cat "$run/mariadb.pw")"
          printf 'TLANIA_ADMIN_PASSWORD=%s\n' "$(cat "$run/admin.pw")"; } > "$P/media/firstboot.answers")
fi

port=$((28000 + vmid)) rport=$((29000 + vmid)) tunnel="" httpd="" addr="" started=0 stopped=0
if [ -n "$repo" ]; then guri="http://127.0.0.1:$rport/" kind=local; else guri=$url kind=staging; fi
gkeyring=/usr/share/keyrings/tlania-archive-keyring.pgp
[ -z "$keyring" ] || gkeyring=/run/tlania-guitest-upgrade.pgp
sshopt=(-i "$P/id_ed25519" -o UserKnownHostsFile="$P/known_hosts" -o StrictHostKeyChecking=accept-new
        -o BatchMode=yes -o LogLevel=ERROR)
# shellcheck disable=SC2029  # the remote commands are built here from checked words on purpose
gssh() { ssh "${sshopt[@]}" "root@$addr" "$@"; }
kill_bg() { [ -n "$1" ] || return 0; kill "$1" 2>/dev/null || true; wait "$1" 2>/dev/null || true; }
close_tunnel() { kill_bg "$tunnel"; tunnel=""; kill_bg "$httpd"; httpd=""; }
guest_cleanup() {
    [ -n "$addr" ] || return 0
    gssh 'rm -rf /root/tlania-guitest-upgrade; rm -f /run/tlania-guitest-upgrade.pgp' </dev/null >/dev/null 2>&1 || true
}
stop_vm() {
    [ "$started" = 1 ] && [ "$stopped" = 0 ] || return 0
    stopped=1
    lab_vm_stop "$vmid"
}
cleanup() { guest_cleanup; addr=""; close_tunnel; stop_vm || true; }
trap cleanup EXIT
trap 'exit 143' TERM
trap 'exit 130' INT
trap 'exit 129' HUP

CHECKS="version conffile trigger services data second-upgrade source-removed"
# write_result VERDICT: the result file, printed too
write_result() {
    local c l
    {
        echo "vmid $vmid"
        echo "snapshot $snap"
        echo "source $kind suite $suite package $pkg $ver"
        grep -a '^tests-ref ' "$P/stages.txt" 2>/dev/null | tail -n1 || true
        for c in $CHECKS; do
            l=$(grep -aE "^$c: (PASS|FAIL)( |$)" "$P/guest.log" 2>/dev/null | tail -n1 || true)
            echo "${l:-$c: FAIL (no result from the guest)}"
        done
        grep -aE '^[^:]+: (PASS|FAIL)' "$P/stages.txt" 2>/dev/null || true
        echo "UPGRADE: $1"
    } > "$RES"
    cat "$RES"
}
red() { log "$1"; guest_cleanup; addr=""; close_tunnel; stop_vm || true; : >> "$P/guest.log"; write_result "FAIL (lab step: $1)"; exit 1; }

log "VM $vmid: rollback to $snap"
lab_require_tag "$vmid" || red "owner tag check failed"
lab_vm_rollback "$vmid" "$snap" || red "rollback to $snap failed"
started=1
lab_vm_start "$vmid" || red "start failed"
lab_guest_agent_wait "$vmid" "${LAB_AGENT_TIMEOUT:-300}" || red "no guest agent"
waited=0
until lab_guest_addr "$vmid" 2>/dev/null; do
    [ "$waited" -lt "${LAB_ADDR_TIMEOUT:-180}" ] || red "no guest address"
    sleep "${LAB_POLL_INTERVAL:-3}"; waited=$((waited + ${LAB_POLL_INTERVAL:-3} + 1))
done
waited=0
until ssh "${sshopt[@]}" -o ConnectTimeout=10 "root@$LAB_GUEST_ADDR" true </dev/null >/dev/null 2>&1; do
    [ "$waited" -lt "${LAB_SSH_TIMEOUT:-300}" ] || red "no SSH on the guest"
    sleep 10; waited=$((waited + 10))
done
addr=$LAB_GUEST_ADDR

# the local repository: loopback only on both ends
fwd=(-L "127.0.0.1:$port:127.0.0.1:22")
if [ -n "$repo" ]; then
    python3 -m http.server --bind 127.0.0.1 --directory "$repo" "$rport" </dev/null >/dev/null 2>&1 &
    httpd=$!
    fwd+=(-R "127.0.0.1:$rport:127.0.0.1:$rport")
fi
# its errors would name the guest address, so they are discarded
ssh "${sshopt[@]}" -o ExitOnForwardFailure=yes -o ServerAliveInterval=30 -N "${fwd[@]}" "root@$addr" </dev/null >/dev/null 2>&1 &
tunnel=$!
sleep "${LAB_TUNNEL_SETTLE:-3}"
kill -0 "$tunnel" 2>/dev/null || { tunnel=""; red "tunnel on 127.0.0.1:$port failed"; }
[ -z "$httpd" ] || kill -0 "$httpd" 2>/dev/null || red "local repository server on 127.0.0.1:$rport failed"

log "upgrade $pkg to $ver from the $kind source ($suite) on VM $vmid"
print_guest | gssh 'install -d -m 700 /root/tlania-guitest-upgrade && install -m 700 /dev/stdin /root/tlania-guitest-upgrade/upgrade.sh' \
    >/dev/null 2>&1 || red "guest program not installed"
if [ -n "$keyring" ]; then
    gssh 'install -m 644 /dev/stdin /run/tlania-guitest-upgrade.pgp' < "$keyring" >/dev/null 2>&1 || red "keyring not pushed"
fi
set +e
gssh "PKG='$pkg' VER='$ver' URI='$guri' SUITE='$suite' COMPONENT='$comp' KEYRING='$gkeyring' /root/tlania-guitest-upgrade/upgrade.sh" \
    </dev/null > "$P/guest.log" 2>&1
grc=$?
set -e
# the guest's logs, as evidence of the result lines (the guest program itself is left out)
(umask 077 && mkdir "$P/guest-logs")
if ! gssh 'tar -C /root/tlania-guitest-upgrade -cf - --exclude=*.sh .' </dev/null 2>/dev/null |
        tar -C "$P/guest-logs" -xf - 2>/dev/null; then
    log "guest logs not copied back"
fi
guest_cleanup
kill_bg "$httpd"; httpd=""

log "quick subset '$quick' (battery: $stages) through 127.0.0.1:$port"
set +e
PSTN=0 "$here/qemu-iso-stages.sh" --run-dir "$P" --ssh-port "$port" --stages "$quick" --battery "$stages" \
    ${tests_ref_set:+--tests-ref "$tests_ref"}
src=$?
set -e
addr=""
close_tunnel
stop_vm || log "stop failed"
write_result PASS > /dev/null
bad=$(sed -n '4,$p' "$RES" | grep -aE '^[^:]+: FAIL' | cut -d: -f1 | paste -sd'|' | sed 's/|/, /g' || true)
# every requested quick suite needs its line (qemu-iso-stages.sh names func-a/func-b with a dash)
for w in $quick; do
    case $w in funca) n=func-a ;; funcb) n=func-b ;; battery) n="battery ($stages)" ;; *) n=$w ;; esac
    grep -aqF "$n: " "$RES" || bad="${bad:+$bad, }$n (no line)"
done
if [ -n "$bad" ]; then write_result "FAIL ($bad)"; exit 1
elif [ "$grc" != 0 ]; then write_result "FAIL (guest program exit $grc)"; exit 1
elif [ "$src" != 0 ]; then write_result "FAIL (quick subset exit $src)"; exit 1
else write_result PASS; fi
