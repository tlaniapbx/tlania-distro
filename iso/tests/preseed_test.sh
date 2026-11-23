#!/bin/bash
# preseed_test.sh [PRESEED]: the ISO preseed (T17.2) and its answers-medium hook.
#   bash iso/tests/preseed_test.sh            # checks iso/preseed/preseed.cfg
# 1. check_preseed on the real file passes; on an empty file, a copy with a forbidden key and a
#    copy without a required key it fails (the checker itself is tested);
# 2. debconf-set-selections --checkonly accepts the preseed, stage2.cfg and debconf-product.cfg;
#    debconf-product.cfg answers the package questions of REQUIRED_PRODUCT;
# 3. early.sh in a scratch root with stubbed blkid/mount/debconf-set-selections: no TLANIAANS
#    volume -> nothing loaded; TLANIAANS without tlania-answers.cfg -> attended (nothing
#    loaded, firstboot.answers not kept); with it -> answers loaded, firstboot.answers and
#    late.sh kept 0600; 08hw-detect removed and the apt-setup generator installed every time.
# Needs bash, debconf-set-selections (debconf), sh. No root, no network.
set -u
d=$(cd "$(dirname "$0")/../.." && pwd)
P=${1:-$d/iso/preseed/preseed.cfg}
pass=0 failed=0
ok()  { pass=$((pass + 1)); echo "ok   - $*"; }
bad() { failed=$((failed + 1)); echo "FAIL - $*"; }

REQUIRED='
d-i debian-installer/locale string es_MX.UTF-8
d-i debian-installer/locale seen false
d-i localechooser/supported-locales multiselect en_US.UTF-8
d-i keyboard-configuration/xkb-keymap select latam
d-i keyboard-configuration/xkb-keymap seen false
d-i time/zone string America/Mexico_City
d-i time/zone seen false
d-i clock-setup/utc boolean true
d-i clock-setup/utc seen false
d-i partman-auto/method string lvm
d-i partman-auto-lvm/guided_size string max
d-i partman-auto/choose_recipe select atomic
tasksel tasksel/first multiselect standard, ssh-server
d-i pkgsel/include string tlania
d-i pkgsel/upgrade select none
popularity-contest popularity-contest/participate boolean false
d-i apt-setup/use_mirror boolean false
d-i apt-setup/no_mirror boolean true
d-i apt-setup/local0/repository string file:/var/lib/tlania/pool/tlania tlania-13-testing main
d-i apt-setup/local0/key string file:///cdrom/tlania/tlania-archive-keyring.pgp
d-i apt-setup/local1/repository string file:/var/lib/tlania/pool/debian trixie-tlania-iso main
d-i apt-setup/local1/key string file:///cdrom/tlania/tlania-archive-keyring.pgp
d-i preseed/include string debconf-product.cfg
postfix postfix/mailname string ==default==
d-i preseed/early_command string sh /tlania-di/early.sh boot
d-i preseed/late_command string sh /tlania-di/late-di.sh'
# package answers the offline install needs in /target, where services cannot start (T17.5
# D1, D3): debconf-product.cfg, shared with the netinstall
REQUIRED_PRODUCT='
postfix postfix/main_mailer_type select Internet Site
roundcube-core roundcube/dbconfig-install boolean false
cyrus-common cyrus-common/removespools boolean false'
# asked on the attended path, so never answered here
FORBIDDEN='netcfg/get_hostname passwd/root-password passwd/root-password-again
passwd/root-password-crypted passwd/user-password passwd/user-password-again
passwd/user-password-crypted partman-auto/disk partman/confirm partman/confirm_nooverwrite
partman-lvm/confirm partman-lvm/confirm_nooverwrite partman/choose_partition'

# check_preseed FILE: 0 when every REQUIRED line is present (whitespace-normalised) and no
# FORBIDDEN key nor any passwd/*password* key appears; prints the reason otherwise.
check_preseed() {
    local f=$1 norm line k rc=0
    norm=$(sed -e 's/#.*//' -e 's/[[:space:]]\{1,\}/ /g' -e 's/^ //' -e 's/ $//' "$f" | grep -v '^$')
    while IFS= read -r line; do
        [ -n "$line" ] || continue
        grep -qxF "$line" <<< "$norm" || { echo "  missing: $line"; rc=1; }
    done <<< "$REQUIRED"
    for k in $FORBIDDEN; do
        if awk -v k="$k" '$2 == k' <<< "$norm" | grep -q .; then echo "  forbidden key: $k"; rc=1; fi
    done
    if awk '$2 ~ /^passwd\/.*password/' <<< "$norm" | grep -q .; then echo "  a passwd/*password* key is set"; rc=1; fi
    [ -n "$norm" ] || { echo "  empty preseed"; rc=1; }
    return $rc
}

W=$(mktemp -d)
trap 'rm -rf "$W"' EXIT

# --- 1. the checker, then the real file
: > "$W/empty.cfg"
if check_preseed "$W/empty.cfg" >/dev/null; then bad "check_preseed fails on an empty file"; else ok "check_preseed fails on an empty file"; fi
{ cat "$P"; echo 'd-i passwd/root-password-crypted password $6$x$y'; } > "$W/forbidden.cfg"
if check_preseed "$W/forbidden.cfg" >/dev/null; then bad "check_preseed fails with passwd/root-password-crypted"; else ok "check_preseed fails with passwd/root-password-crypted"; fi
{ cat "$P"; echo 'd-i partman-auto/disk string /dev/sda'; } > "$W/disk.cfg"
if check_preseed "$W/disk.cfg" >/dev/null; then bad "check_preseed fails with partman-auto/disk"; else ok "check_preseed fails with partman-auto/disk"; fi
grep -v 'pkgsel/include' "$P" > "$W/noinclude.cfg"
if check_preseed "$W/noinclude.cfg" >/dev/null; then bad "check_preseed fails without pkgsel/include"; else ok "check_preseed fails without pkgsel/include"; fi
if out=$(check_preseed "$P"); then ok "$(basename "$P"): required keys present, forbidden keys absent"
else bad "$(basename "$P"): required/forbidden keys"; echo "$out"; fi

# --- 2. debconf syntax
for f in "$P" "$d/iso/preseed/stage2.cfg" "$d/iso/preseed/debconf-product.cfg"; do
    if out=$(DEBCONF_SYSTEMRC=/etc/debconf.conf debconf-set-selections --checkonly "$f" 2>&1) && [ -z "$out" ]; then ok "debconf-set-selections --checkonly $(basename "$f")"
    else bad "debconf-set-selections --checkonly $(basename "$f")"; echo "$out"; fi
done
if DEBCONF_SYSTEMRC=/etc/debconf.conf debconf-set-selections --checkonly <<< 'd-i foo' >/dev/null 2>&1; then bad "--checkonly rejects a malformed line"; else ok "--checkonly rejects a malformed line"; fi
# the package answers, each present once in debconf-product.cfg
dp=$(sed -e 's/#.*//' -e 's/[[:space:]]\{1,\}/ /g' -e 's/^ //' -e 's/ $//' "$d/iso/preseed/debconf-product.cfg" | grep -v '^$')
while IFS= read -r line; do
    [ -n "$line" ] || continue
    if [ "$(grep -cxF "$line" <<< "$dp")" = 1 ]; then ok "debconf-product.cfg: $line"; else bad "debconf-product.cfg: $line"; fi
done <<< "$REQUIRED_PRODUCT"
# the preseed includes the one debconf-product.cfg (the netinstall applies the same file)
if grep -qE '^d-i preseed/include string debconf-product.cfg$' "$P"; then ok "preseed includes debconf-product.cfg"; else bad "preseed includes debconf-product.cfg"; fi

# --- 3. early.sh in a scratch root
stubs=$W/bin
mkdir -p "$stubs"
cat > "$stubs/blkid" <<'EOF'
#!/bin/sh
# blkid -o value -s LABEL DEV: the label is the file's first line
head -n 1 "$5"
EOF
cat > "$stubs/mount" <<'EOF'
#!/bin/sh
# mount -t TYPE -o ro DEV DIR: copy the fixture's files (DEV.d/) into DIR
[ -d "$5.d" ] || exit 32
cp -r "$5.d/." "$6/"
EOF
cat > "$stubs/umount" <<'EOF'
#!/bin/sh
exit 0
EOF
cat > "$stubs/debconf-set-selections" <<'EOF'
#!/bin/sh
cat "$1" >> "$TLANIA_DI_ROOT/loaded.txt"
EOF
printf '#!/bin/sh\nexit 0\n' > "$stubs/logger"
printf '#!/bin/sh\nexit 0\n' > "$stubs/modprobe"
chmod 755 "$stubs"/*

mkroot() { # mkroot NAME: a fake d-i root with the files early.sh touches
    local r=$W/$1
    mkdir -p "$r/tlania-di" "$r/usr/lib/finish-install.d" "$r/dev" "$r/var/run" "$r/media"
    cp "$d/iso/preseed/55tlania-pool" "$r/tlania-di/"
    : > "$r/usr/lib/finish-install.d/08hw-detect"
    echo "$r"
}
run_early() { PATH=$stubs:$PATH TLANIA_DI_ROOT=$1 sh "$d/iso/preseed/early.sh" "$2"; }
common() { # common ROOT CASE
    [ ! -e "$1/usr/lib/finish-install.d/08hw-detect" ] && ok "$2: 08hw-detect removed (#1110957)" || bad "$2: 08hw-detect removed"
    [ -x "$1/usr/lib/apt-setup/generators/55tlania-pool" ] && ok "$2: apt-setup generator installed" || bad "$2: apt-setup generator installed"
}

r=$(mkroot none)
run_early "$r" boot; rc=$?
common "$r" "no answers volume"
[ $rc -eq 0 ] && [ ! -e "$r/loaded.txt" ] && [ ! -e "$r/var/lib/tlania-answers" ] &&
    ok "no answers volume: exit 0, nothing loaded" || bad "no answers volume: exit 0, nothing loaded (rc=$rc)"

r=$(mkroot nocfg)
echo TLANIAANS > "$r/dev/sr1"; mkdir -p "$r/dev/sr1.d" "$r/sys/block/sr1/device"
echo 'TLANIA_ADMIN_PASSWORD=x' > "$r/dev/sr1.d/firstboot.answers"
run_early "$r" cdrom; rc=$?
common "$r" "TLANIAANS without tlania-answers.cfg"
[ $rc -eq 0 ] && [ ! -e "$r/loaded.txt" ] && [ ! -e "$r/var/lib/tlania-answers/firstboot.answers" ] &&
    ok "TLANIAANS without tlania-answers.cfg: attended (nothing loaded, nothing kept)" ||
    bad "TLANIAANS without tlania-answers.cfg: attended (rc=$rc)"
[ "$(cat "$r/sys/block/sr1/device/delete" 2>/dev/null)" = 1 ] &&
    ok "an answers disc in an optical drive is detached after reading (apt-cdrom would fail on it)" ||
    bad "an answers disc in an optical drive is detached after reading"

r=$(mkroot other)
echo OTHERLABEL > "$r/dev/sr1"; mkdir -p "$r/dev/sr1.d"
echo 'd-i netcfg/enable boolean false' > "$r/dev/sr1.d/tlania-answers.cfg"
run_early "$r" boot
[ ! -e "$r/loaded.txt" ] && ok "a volume with another label is ignored" || bad "a volume with another label is ignored"

r=$(mkroot full)
echo TLANIAANS > "$r/dev/vdb"; mkdir -p "$r/dev/vdb.d"
echo 'd-i netcfg/enable boolean false' > "$r/dev/vdb.d/tlania-answers.cfg"
echo 'TLANIA_ADMIN_PASSWORD=x' > "$r/dev/vdb.d/firstboot.answers"
echo 'echo late' > "$r/dev/vdb.d/late.sh"
run_early "$r" boot; rc=$?
common "$r" "TLANIAANS with tlania-answers.cfg"
grep -q 'netcfg/enable' "$r/loaded.txt" 2>/dev/null && ok "answers loaded with debconf-set-selections" || bad "answers loaded with debconf-set-selections"
for f in firstboot.answers late.sh; do
    m=$(stat -c %a "$r/var/lib/tlania-answers/$f" 2>/dev/null)
    [ "$m" = 600 ] && ok "$f kept for late-di.sh, mode 600" || bad "$f kept for late-di.sh, mode 600 (got '$m')"
done
run_early "$r" cdrom
[ "$(grep -c 'netcfg/enable' "$r/loaded.txt")" = 1 ] && ok "second stage does not load the answers again" || bad "second stage does not load the answers again"

echo "$pass passed, $failed failed"
[ "$failed" -eq 0 ]
