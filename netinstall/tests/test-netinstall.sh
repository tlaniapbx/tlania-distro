#!/bin/bash
# shellcheck disable=SC2015,SC2016,SC2317  # ok/bad always return 0; container-side $ on purpose; cleanup runs from the trap
# test-netinstall.sh: runs netinstall/tlania-netinstall.sh on a clean Debian 13 and checks the
# result (T17.4). Target: a throwaway systemd container started from debian:13 (QEMU and the
# lab LXC/VM are not implemented here yet: see odd/tasks/tlania-debian13/phase-17-installer.md).
#
#   netinstall/tests/test-netinstall.sh --debs DIR [--dir WORK] [--prefix NAME] [--keep]
#
#   --debs DIR     a flat directory with the Tlania .deb files of one build (the T15.5 seam set)
#   --dir WORK     work directory (default ~/.cache/tlania-netinstall-test), outside the worktree
#   --prefix NAME  prefix of every container, network and image tag (default tlania-netinst)
#   --keep         leave the installed container running at the end
#
# Environment: DOCKER (default "docker"; e.g. "sudo -n docker"), TOOLS_IMAGE (an image with gpg,
# apt-ftparchive, dpkg-deb, python3; default tlania/ci-deb13:local), DPKG_UNSAFE_IO (a dpkg.cfg
# file mounted into the target, only to speed dpkg on slow disks), TLANIA_COMPONENT_NAMES (the
# first boot names, default iso/lists/component-names.conf).
#
# 1. Test repository: the .deb set in an APT tree like the published one (dists/tlania-13-testing,
#    pool/main), signed with a throwaway key generated here (InRelease + Release.gpg, SHA-512).
#    tlania-archive-keyring is rebuilt with that key in place of the release key, so the script's
#    real trust path (keyring .deb + sha256 + Signed-By) is exercised; nothing is trusted blindly.
#    Served by python3 -m http.server in a container on a private docker network.
# 2. Failure cases on a clean container: repository unreachable, wrong keyring sha256, a keyring
#    whose key did not sign the repository (the production keyring against the test tree); each
#    must exit 1 with a message naming the cause and install no Tlania package.
# 3. Run 1 on a clean container (timed, package count), run 2 must exit 0 and leave
#    `dpkg-query -W` and the /etc/apt tree identical; first boot answers file, restart (= reboot),
#    the first boot must finish with nothing pending, then tests/deb/seam.sh gui (admin login,
#    every menu page 200, /admin/config.php without a second login).
set -uo pipefail
here=$(dirname "$(readlink -f "$0")")
distro=$(dirname "$(dirname "$here")")
debs='' work=$HOME/.cache/tlania-netinstall-test prefix=tlania-netinst keep=0
while [ $# -gt 0 ]; do
    case $1 in
        --debs) debs=$(readlink -f "$2"); shift ;;
        --dir) work=$2; shift ;;
        --prefix) prefix=$2; shift ;;
        --keep) keep=1 ;;
        *) echo "test-netinstall: unknown option $1" >&2; exit 2 ;;
    esac
    shift
done
[ -d "$debs" ] && ls "$debs"/tlania_*.deb > /dev/null 2>&1 || { echo "test-netinstall: --debs DIR with tlania_*.deb required" >&2; exit 2; }
names=${TLANIA_COMPONENT_NAMES:-$distro/iso/lists/component-names.conf}
# shellcheck source=/dev/null
. "$names"
D=${DOCKER:-docker}
TOOLS=${TOOLS_IMAGE:-tlania/ci-deb13:local}
IMG=$prefix/deb13-systemd:local
NET=$prefix-net HTTP=$prefix-http SUITE=tlania-13-testing
mkdir -p "$work"; work=$(readlink -f "$work"); out=$work/out
rm -rf "$out" "$work/www"; mkdir -p "$out" "$work/www"
pass=0 fail=0
ok() { pass=$((pass + 1)); echo "PASS: $*" | tee -a "$out/summary.txt"; }
bad() { fail=$((fail + 1)); echo "FAIL: $*" | tee -a "$out/summary.txt"; }
t0=$(date +%s)
log() { echo "== [$(( $(date +%s) - t0 ))s] $*" | tee -a "$out/summary.txt"; }
cleanup() {
    $D rm -f "$HTTP" "$prefix-fail" > /dev/null 2>&1
    [ "$keep" = 1 ] || $D rm -f "$prefix-sys" > /dev/null 2>&1
    [ "$keep" = 1 ] || $D network rm "$NET" > /dev/null 2>&1
    return 0
}
trap cleanup EXIT
finish() { log "tests: pass=$pass fail=$fail"; [ "$fail" = 0 ]; exit $?; }

# ------------------------------------------------------------------ images
log "image $IMG: debian:13 + systemd as PID 1, nothing else (no policy-rc.d, as on a real system)"
mkdir -p "$work/img"
cat > "$work/img/Dockerfile" <<'EOF'
FROM docker.io/library/debian:13
ENV container=docker
RUN apt-get update && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends systemd systemd-sysv dbus \
 && rm -f /usr/sbin/policy-rc.d && rm -rf /var/lib/apt/lists/*
STOPSIGNAL SIGRTMIN+3
CMD ["/sbin/init"]
EOF
$D build -q -t "$IMG" "$work/img" > "$out/image.log" 2>&1 || { bad "image build (see image.log)"; finish; }

# ------------------------------------------------------------------ 1. signed test repository
log "test repository from $debs"
$D run --rm -u "$(id -u):$(id -g)" -e HOME=/tmp -v "$debs:/debs:ro" -v "$work/www:/w" "$TOOLS" bash -euc '
    export GNUPGHOME=$(mktemp -d)
    printf "digest-algo SHA512\npersonal-digest-preferences SHA512\ncert-digest-algo SHA512\n" > "$GNUPGHOME/gpg.conf"
    gpg -q --batch --passphrase "" --quick-gen-key "Tlania netinstall test (throwaway)" ed25519 sign 1d
    mkdir -p /w/debian/pool/main /w/debian/dists/'"$SUITE"'/main/binary-amd64 /w/prod
    for f in /debs/*.deb; do
        case ${f##*/} in tlania-archive-keyring_*) ;; *-dbgsym_*) ;; *) cp "$f" /w/debian/pool/main/ ;; esac
    done
    k=$(ls /debs/tlania-archive-keyring_*_all.deb); cp "$k" /w/prod/
    x=$(mktemp -d); dpkg-deb -R "$k" "$x"
    gpg --export > "$x/usr/share/keyrings/tlania-archive-keyring.pgp"
    (cd "$x" && find usr -type f -exec md5sum {} + > DEBIAN/md5sums)
    dpkg-deb --root-owner-group -b "$x" "/w/debian/pool/main/${k##*/}" > /dev/null
    cd /w/debian
    apt-ftparchive packages pool/main > dists/'"$SUITE"'/main/binary-amd64/Packages
    gzip -9kn dists/'"$SUITE"'/main/binary-amd64/Packages
    apt-ftparchive -o APT::FTPArchive::Release::Origin=Tlania -o APT::FTPArchive::Release::Label=Tlania \
        -o APT::FTPArchive::Release::Suite='"$SUITE"' -o APT::FTPArchive::Release::Codename='"$SUITE"' \
        -o APT::FTPArchive::Release::Architectures=amd64 -o APT::FTPArchive::Release::Components=main \
        release dists/'"$SUITE"' > /tmp/Release
    mv /tmp/Release dists/'"$SUITE"'/Release
    gpg -q --batch --clearsign -o dists/'"$SUITE"'/InRelease dists/'"$SUITE"'/Release
    gpg -q --batch --armor --detach-sign -o dists/'"$SUITE"'/Release.gpg dists/'"$SUITE"'/Release
    sha256sum "pool/main/${k##*/}" | cut -d" " -f1 > /w/keyring.sha256
    sha256sum "/w/prod/${k##*/}" | cut -d" " -f1 > /w/prod.sha256
    echo "${k##*/}" > /w/keyring.name
    chmod -R a+rX /w' > "$out/repo.log" 2>&1 || { bad "test repository (see repo.log)"; finish; }
kname=$(cat "$work/www/keyring.name"); ksum=$(cat "$work/www/keyring.sha256"); psum=$(cat "$work/www/prod.sha256")
ok "signed test tree: $(grep -c '^Package:' "$work/www/debian/dists/$SUITE/main/binary-amd64/Packages") packages, keyring $kname sha256 $ksum"
$D network create "$NET" > /dev/null 2>&1 || true
$D rm -f "$HTTP" > /dev/null 2>&1
$D run -d --name "$HTTP" --network "$NET" -u "$(id -u):$(id -g)" -v "$work/www:/www:ro" "$TOOLS" \
    python3 -m http.server 8080 -d /www > /dev/null || { bad "HTTP server container"; finish; }
REPO=http://$HTTP:8080/debian
KURL=$REPO/pool/main/$kname

start() { # NAME: a clean systemd container on the test network, systemd up
    local n=$1 s=''
    $D rm -f "$n" > /dev/null 2>&1
    local extra=()
    [ -n "${DPKG_UNSAFE_IO:-}" ] && extra+=(-v "$DPKG_UNSAFE_IO:/etc/dpkg/dpkg.cfg.d/02-unsafe-io:ro")
    $D run -d --name "$n" --network "$NET" --cgroupns=host -v /sys/fs/cgroup:/sys/fs/cgroup:rw \
        --cap-add NET_ADMIN --tmpfs /run --tmpfs /run/lock --tmpfs /tmp --tmpfs /var/tmp/vt \
        -v "$distro/tests/deb:/t:ro" "${extra[@]}" "$IMG" > /dev/null || return 1
    for _ in $(seq 1 60); do
        s=$($D exec "$n" systemctl is-system-running 2> /dev/null); case $s in running|degraded) break ;; esac; sleep 2
    done
    $D cp "$distro/netinstall/tlania-netinstall.sh" "$n:/root/tlania-netinstall.sh" && $D exec "$n" chmod 700 /root/tlania-netinstall.sh
}
gx() { local n=$1; shift; $D exec -e TMPDIR=/var/tmp/vt "$n" "$@"; }
nothing_installed() { # NAME CASE
    local p
    p=$(gx "$1" dpkg-query -W -f='${db:Status-Abbrev} ${Package}\n' 'tlania*' 2> /dev/null | awk '$1 == "ii" {print $2}' | xargs)
    [ -z "$p" ] && ok "$2: no Tlania package installed" || bad "$2: installed: $p"
}
fail_case() { # NAME EXPECTED-REGEX -- options
    local name=$1 re=$2 o rc; shift 2
    o=$(gx "$prefix-fail" /root/tlania-netinstall.sh --yes "$@" 2>&1); rc=$?
    echo "$o" > "$out/fail-${name// /_}.txt"
    if [ $rc = 1 ] && grep -qE "$re" <<< "$o"; then ok "$name: exit 1: $(grep -E "$re" <<< "$o" | head -n 1 | cut -c1-220)"
    else bad "$name: exit $rc, output: $(tail -n 3 <<< "$o")"; fi
}

# ------------------------------------------------------------------ 2. failure cases
log "failure cases on a clean container"
start "$prefix-fail" || { bad "failure container"; finish; }
fail_case "repository unreachable" 'cannot download .*nothing installed' \
    --repo "http://$HTTP:9/debian" --keyring-url "http://$HTTP:9/debian/pool/main/$kname" --keyring-sha256 "$ksum"
nothing_installed "$prefix-fail" "repository unreachable"
fail_case "wrong keyring sha256" "sha256 is $ksum, expected 0{64}: not installed" \
    --repo "$REPO" --keyring-url "$KURL" --keyring-sha256 "$(printf '0%.0s' $(seq 1 64))"
nothing_installed "$prefix-fail" "wrong keyring sha256"
gx "$prefix-fail" test -e /etc/apt/sources.list.d/tlania-netinstall.sources && bad "wrong sha256: a source was written" || ok "wrong keyring sha256: no source written"
fail_case "keyring of another key" 'apt-get update failed .*(NO_PUBKEY|signature|not signed|Signed-By|OpenPGP)' \
    --repo "$REPO" --keyring-url "http://$HTTP:8080/prod/$kname" --keyring-sha256 "$psum"
o=$(gx "$prefix-fail" dpkg-query -W -f='${db:Status-Abbrev} ${Package}\n' 'tlania*' 2> /dev/null | awk '$1 == "ii" {print $2}' | xargs)
[ "$o" = tlania-archive-keyring ] && ok "keyring of another key: only the (verified) keyring package installed, no tlania-release/tlania" \
    || bad "keyring of another key: installed: '$o'"
# Debian's own debian-archive-*.asc live in trusted.gpg.d; nothing of Tlania may
gx "$prefix-fail" sh -c 'ls /etc/apt/trusted.gpg.d/ 2>/dev/null | grep -i tlania; grep -rl "trusted=yes" /etc/apt 2>/dev/null' > "$out/fail-trust.txt"
[ -s "$out/fail-trust.txt" ] && bad "Tlania key in trusted.gpg.d / trusted=yes: $(xargs < "$out/fail-trust.txt")" || ok "no Tlania key in trusted.gpg.d, no trusted=yes"
$D rm -f "$prefix-fail" > /dev/null 2>&1

# ------------------------------------------------------------------ 3. run 1, run 2
S=$prefix-sys
start "$S" || { bad "target container"; finish; }
gx "$S" sh -c '. /etc/os-release; echo "$PRETTY_NAME"; dpkg-query -W | wc -l' | tee "$out/base.txt"
opts=(--yes --repo "$REPO" --keyring-url "$KURL" --keyring-sha256 "$ksum")
log "netinstall run 1"
tn=$(date +%s)
if gx "$S" /root/tlania-netinstall.sh "${opts[@]}" > "$out/run-1.txt" 2>&1; then
    ok "run 1 exits 0 in $(( $(date +%s) - tn ))s: $(grep 'done:' "$out/run-1.txt")"
else
    bad "run 1 exits non-zero after $(( $(date +%s) - tn ))s"; tail -n 20 "$out/run-1.txt"
    gx "$S" tail -n 60 /var/log/tlania-netinstall.log; finish
fi
gx "$S" cat /var/log/tlania-netinstall.log > "$out/netinstall-1.log"
st=$(gx "$S" stat -c '%a %U' /var/log/tlania-netinstall.log)
[ "$st" = "600 root" ] && ok "log /var/log/tlania-netinstall.log 0600 root" || bad "log mode/owner: $st"
snap() { # NAME
    gx "$S" dpkg-query -W > "$out/dpkg-$1.txt"
    gx "$S" sh -c 'cd /etc/apt && find . -printf "%M %u %g %p\n" | sort; find . -type f -exec sha256sum {} + | sort -k2' > "$out/etcapt-$1.txt"
}
snap 1
log "netinstall run 2"
tn=$(date +%s)
gx "$S" /root/tlania-netinstall.sh "${opts[@]}" > "$out/run-2.txt" 2>&1; rc=$?
snap 2
[ $rc = 0 ] && ok "run 2 exits 0 in $(( $(date +%s) - tn ))s" || bad "run 2 exits $rc"
grep -q 'already installed: checking every step again' "$out/run-2.txt" && ok "run 2 detects the installed system" || bad "run 2 did not say 'already installed'"
cmp -s "$out/dpkg-1.txt" "$out/dpkg-2.txt" && ok "dpkg-query -W identical after run 2 ($(wc -l < "$out/dpkg-1.txt") packages)" \
    || { bad "dpkg-query -W changed by run 2"; diff "$out/dpkg-1.txt" "$out/dpkg-2.txt" | head; }
cmp -s "$out/etcapt-1.txt" "$out/etcapt-2.txt" && ok "/etc/apt tree identical after run 2" \
    || { bad "/etc/apt changed by run 2"; diff "$out/etcapt-1.txt" "$out/etcapt-2.txt" | head; }
gx "$S" sh -c 'cat /etc/apt/sources.list.d/tlania-netinstall.sources; grep -E "^(Suites|Enabled):" /etc/apt/sources.list.d/tlania.sources' > "$out/sources.txt"
grep -q '^Signed-By: /usr/share/keyrings/tlania-archive-keyring.pgp$' "$out/sources.txt" && ! grep -q '^Enabled: yes' "$out/sources.txt" \
    && ok "tlania-netinstall.sources with Signed-By kept, official entries disabled" || bad "sources: $(xargs < "$out/sources.txt")"

# ------------------------------------------------------------------ 4. first boot, GUI
# tools of the GUI check (tests/deb/seam.sh gui), installed after the idempotency snapshots
gx "$S" sh -c 'DEBIAN_FRONTEND=noninteractive apt-get install -y curl sqlite3' > "$out/test-tools.log" 2>&1 || bad "curl/sqlite3 for the GUI check"
gx "$S" sh -c "umask 077; printf '%s=%s\n%s=%s\n' $FIRSTBOOT_KEY_DB NetinstRoot.2026 $FIRSTBOOT_KEY_ADMIN NetinstAdmin.2026 > $FIRSTBOOT_ANSWERS"
# a container has no tty1: the first boot console goes to the journal (test-only drop-in)
gx "$S" sh -c "mkdir -p /etc/systemd/system/$FIRSTBOOT_UNIT.d && printf '[Service]\nStandardInput=null\nStandardOutput=journal\nStandardError=journal\nTTYReset=no\nTTYVHangup=no\n' > /etc/systemd/system/$FIRSTBOOT_UNIT.d/test-no-tty.conf"
log "restart (reboot) with the answers file"
$D restart "$S" > /dev/null || { bad "restart"; finish; }
tf=$(date +%s); s=''
for _ in $(seq 1 360); do
    s=$(gx "$S" systemctl show -p ActiveState --value "$FIRSTBOOT_UNIT" 2> /dev/null)
    sys=$(gx "$S" systemctl is-system-running 2> /dev/null)
    case $s/$sys in active/running|active/degraded|inactive/running|inactive/degraded|failed/*) break ;; esac
    sleep 5
done
gx "$S" journalctl -b -u "$FIRSTBOOT_UNIT" --no-pager > "$out/firstboot.journal" 2>&1
r=$(gx "$S" systemctl show -p Result --value "$FIRSTBOOT_UNIT")
[ "$r" = success ] && [ "$s" != failed ] && ok "first boot finished ($s, result $r) in $(( $(date +%s) - tf ))s" || { bad "first boot: state $s result $r"; tail -n 30 "$out/firstboot.journal"; }
gx "$S" test -e "$FIRSTBOOT_ANSWERS" && bad "answers file still present" || ok "answers file consumed"
for m in $FIRSTBOOT_MARKERS; do gx "$S" test -e "$m" && bad "$m still present"; done
ok "first boot markers checked ($FIRSTBOOT_MARKERS)"
# shellcheck disable=SC2086  # "inet tlania" is two words
gx "$S" nft list table $FIREWALL_TABLE > /dev/null 2>&1 && ok "nft table $FIREWALL_TABLE loaded" || bad "no nft table $FIREWALL_TABLE"
gx "$S" env SEAM_OUT=/var/tmp/vt/out SEAM_ADMIN_PW=NetinstAdmin.2026 bash /t/seam.sh gui > "$out/gui.txt" 2>&1
grep -E '^(PASS|FAIL):' "$out/gui.txt" | while read -r l; do echo "  gui $l"; done | tee -a "$out/summary.txt"
grep -q 'tests: pass=[1-9][0-9]* fail=0' "$out/gui.txt" && ok "GUI: $(grep -c '^PASS' "$out/gui.txt") checks pass" || bad "GUI (see gui.txt)"
finish
