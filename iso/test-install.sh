#!/bin/bash
# test-install.sh: automated install test of the Tlania ISO in QEMU/KVM (T9.8).
#
#   iso/test-install.sh --iso tlania-0.1.0-alpha.1-x86_64.iso [--firmware bios|uefi|uefi-sb] [--dir DIR]
#                       [--port N] [--stages "pages funca funcb battery"] [--battery "setup 00 ..."]
#                       [--battery-ref REF]   (git ref of tlaniaPBX for its tests, default main)
#
# 1. Unattended fragment: a small disk labelled TLANIAKS with tlania-extra.ks (whole first disk,
#    LVM, random root password, user "usuario" in wheel, root SSH key for the harness, poweroff)
#    and the first boot answers file (random MariaDB/admin passwords); the product kickstart
#    includes it (iso/tlania.ks %pre). Secrets live only in DIR (0700/0600).
# 2. Install from the ISO with no network (-nic none), BIOS (SeaBIOS) or UEFI (OVMF; uefi-sb:
#    Secure Boot with the Microsoft keys enrolled, OVMF from AlmaLinux, see --ovmf-dir).
# 3. Boot the installed disk with a user-mode NIC (SSH forwarded to 127.0.0.1:PORT); the first
#    boot reads the answers file, sets the passwords and loads the product firewall.
# 4. Checks over SSH: iso/lib/guest-checks.sh (services, firewall, PHP, web login, SELinux),
#    then the existing batteries: docker/tests/gui_modules_test.sh (pages) and
#    gui_functional_{a,b}.sh through a docker-to-SSH shim, and the real-server battery
#    tlaniaPBX/tests/real-server/vm.sh through an ssh shim that adds "-F DIR/ssh_config"
#    (VM=tlania-guest, VMUSER=usuario).
# 5. Inventory (RPM names, enabled units) compared with docs/baseline/vm-2026-11.
# Results: DIR/summary.txt (one line per suite, timings); exit 0 only when every suite passed.
# The guest gets Internet through QEMU user networking after the install (the battery builds
# SIPp from source with dnf); the Tlania online repository is skipped while unpublished.
set -euo pipefail
self=$(readlink -f "$0")
here=$(dirname "$self")
distro=$(dirname "$here")
ws=$(dirname "$distro")
lab=${TLANIA_LAB:-/home/desarrollo/tlania-lab}
# shellcheck source=lists/component-names.conf
. "$here/lists/component-names.conf"

iso='' fw=uefi dir='' port='' stages="checks pages funca funcb battery"
battery_stages=${BATTERY_STAGES:-setup 00 01 02 03 04 05 06 11 09 10}
# The real-server battery must match the package names on the ISO: until the switch of main
# (T7.12) the packages are pre-rename and the battery comes from tlaniaPBX "main", whatever branch
# the working tree has checked out (Phase 6 works on branch "tlania").
battery_ref=${BATTERY_REF:-main}
tlaniapbx_repo=${TLANIAPBX_REPO:-$ws/tlaniaPBX}
# the GUI batteries (docker/tests of this repository) come from a git ref as well, so uncommitted
# rename work in the working tree never reaches a run against pre-rename packages
gui_ref=${GUI_REF:-HEAD}
distro_repo=${TLANIA_DISTRO_REPO:-$distro}
ovmf_dir=${OVMF_DIR:-/usr/share/edk2-ovmf/x64}
ovmf_sb_dir=${OVMF_SB_DIR:-$lab/iso/ovmf-almalinux}
while [ $# -gt 0 ]; do
    case $1 in
        --iso) iso=$2 ;; --firmware) fw=$2 ;; --dir) dir=$2 ;; --port) port=$2 ;;
        --stages) stages=$2 ;; --battery) battery_stages=$2 ;; --battery-ref) battery_ref=$2 ;; --ovmf-dir) ovmf_sb_dir=$2 ;;
        -h|--help) sed -n '2,/^set -euo/p' "$self" | sed '$d; s/^# \{0,1\}//'; exit 0 ;;
        *) echo "test-install: unknown option $1" >&2; exit 2 ;;
    esac
    shift 2
done
[ -f "$iso" ] || { echo "test-install: --iso FILE required" >&2; exit 2; }
case $fw in bios) port=${port:-2241} ;; uefi) port=${port:-2242} ;; uefi-sb) port=${port:-2243} ;;
    *) echo "test-install: --firmware bios|uefi|uefi-sb" >&2; exit 2 ;; esac
dir=${dir:-$lab/iso/test-runs/$(date +%Y%m%d-%H%M%S)-$fw}
D=${DOCKER:-docker}
mkdir -p "$dir"; chmod 700 "$dir"; dir=$(readlink -f "$dir")
umask 077
t0=$(date +%s)
summary=$dir/summary.txt; : > "$summary"
log() { echo "== [$(( $(date +%s) - t0 ))s] $*"; }
note() { echo "$*" | tee -a "$summary"; }
failed=0
qpid=''

stop_guest() {
    if [ -n "$qpid" ] && kill -0 "$qpid" 2>/dev/null; then
        gssh root poweroff >/dev/null 2>&1 || true
        for _ in $(seq 1 60); do kill -0 "$qpid" 2>/dev/null || break; sleep 2; done
        kill "$qpid" 2>/dev/null || true
    fi
}
trap stop_guest EXIT

# ------------------------------------------------------------------ 1. secrets and fragment
gen() { local s; s=$(openssl rand -base64 48 | tr -dc 'A-Za-z0-9'); printf '%s' "${s:0:20}"; }
for s in root usuario mariadb admin; do [ -s "$dir/pw-$s" ] || gen > "$dir/pw-$s"; done
[ -f "$dir/id_root" ] || ssh-keygen -q -t ed25519 -N '' -C tlania-test -f "$dir/id_root"
hash() { openssl passwd -6 -stdin < "$1"; }
{
    printf '%s=%s\n' "$FIRSTBOOT_KEY_DB" "$(cat "$dir/pw-mariadb")" "$FIRSTBOOT_KEY_ADMIN" "$(cat "$dir/pw-admin")"
} > "$dir/firstboot.answers"
cat > "$dir/tlania-extra.ks" <<EOF
# Unattended fragment of iso/test-install.sh (test only, throwaway VM).
text
rootpw --iscrypted $(hash "$dir/pw-root")
user --name=usuario --groups=wheel --iscrypted --password=$(hash "$dir/pw-usuario")
sshkey --username=root "$(cat "$dir/id_root.pub")"
ignoredisk --only-use=vda
zerombr
clearpart --all --initlabel --drives=vda
autopart --type=lvm
network --hostname=tlania-test.localdomain
bootloader --timeout=3
poweroff

%post --nochroot --log=/mnt/sysroot/root/tlania-test-nochroot.log
cp /run/tlania-ks/firstboot.answers /mnt/sysroot/root/.tlania-test-answers
%end

%post --log=/root/tlania-test-post.log
install -m 0600 -o root -g root /root/.tlania-test-answers $FIRSTBOOT_ANSWERS
rm -f /root/.tlania-test-answers
restorecon -v $FIRSTBOOT_ANSWERS
# test only: the online Tlania repository (GitHub Pages) is not published yet (Phase 8)
sed -i '/^\[tlania\(-testing\)\{0,1\}\]/a skip_if_unavailable=1' /etc/yum.repos.d/tlania.repo
echo "TLANIA-TEST: installed \$(rpm -qa | wc -l) RPMs" > /dev/ttyS0
%end
EOF
# FAT image labelled TLANIAKS (tools from the ISO build image)
img=$dir/tlaniaks.img
rm -f "$img"
$D run --rm -v "$dir:/w" "${ISOBUILD_IMAGE:-tlania/isobuild:alma10}" bash -c \
    'mkfs.vfat -n TLANIAKS -C /w/tlaniaks.img 4096 >/dev/null && mcopy -i /w/tlaniaks.img /w/tlania-extra.ks /w/firstboot.answers ::/ && chown '"$(id -u):$(id -g)"' /w/tlaniaks.img'

# ssh client config used by the harness and by the battery shims
cat > "$dir/ssh_config" <<EOF
Host tlania-guest tlania-root
    HostName 127.0.0.1
    Port $port
    StrictHostKeyChecking no
    UserKnownHostsFile $dir/known_hosts
    LogLevel ERROR
    ConnectTimeout 10
Host tlania-guest
    User usuario
    PubkeyAuthentication no
Host tlania-root
    User root
    IdentityFile $dir/id_root
    IdentitiesOnly yes
    PasswordAuthentication no
EOF
mkdir -p "$dir/bin"
for t in ssh scp; do
    printf '#!/bin/bash\nexec /usr/bin/%s -F %q "$@"\n' "$t" "$dir/ssh_config" > "$dir/bin/$t"
    chmod 700 "$dir/bin/$t"
done
cp "$here/lib/docker-over-ssh" "$dir/bin/docker-over-ssh"; chmod 700 "$dir/bin/docker-over-ssh"
gssh() { local who=$1; shift; /usr/bin/ssh -F "$dir/ssh_config" -n "tlania-$who" "$@"; }
gssh_in() { local who=$1; shift; /usr/bin/ssh -F "$dir/ssh_config" "tlania-$who" "$@"; }

# ------------------------------------------------------------------ 2. QEMU
smm=''; [ "$fw" = uefi-sb ] && smm=,smm=on
# shellcheck disable=SC2054  # commas belong to the QEMU option values
qargs=(-machine "q35,accel=kvm$smm" -cpu host -smp 2 -m 4096
       -drive "file=$dir/disk.qcow2,if=virtio,format=qcow2" -display none
       -monitor "unix:$dir/monitor.sock,server,nowait")
case $fw in
    uefi)
        [ -f "$dir/OVMF_VARS.fd" ] || cp "$ovmf_dir/OVMF_VARS.4m.fd" "$dir/OVMF_VARS.fd"
        qargs+=(-drive "if=pflash,format=raw,readonly=on,file=$ovmf_dir/OVMF_CODE.4m.fd"
                -drive "if=pflash,format=raw,file=$dir/OVMF_VARS.fd") ;;
    uefi-sb)
        [ -f "$dir/OVMF_VARS.fd" ] || cp "$ovmf_sb_dir/OVMF_VARS.secboot.fd" "$dir/OVMF_VARS.fd"
        # shellcheck disable=SC2054
        qargs+=(-global driver=cfi.pflash01,property=secure,value=on
                -drive "if=pflash,format=raw,unit=0,readonly=on,file=$ovmf_sb_dir/OVMF_CODE.secboot.fd"
                -drive "if=pflash,format=raw,unit=1,file=$dir/OVMF_VARS.fd") ;;
esac

if [[ " $stages " != *" noinstall "* ]]; then
    log "install ($fw, no network) from $(basename "$iso")"
    ti=$(date +%s)
    # The firmware sometimes never starts the installer (OVMF "failed to load Boot0002 UEFI QEMU
    # DVD-ROM: Not Found", disk untouched, qemu ends after ~20 min; seen under host load, see
    # docs/installer/results.md): one retry when the disk was never written, reported.
    for attempt in 1 2; do
        rm -f "$dir/disk.qcow2" "$dir/serial-install.log"
        qemu-img create -q -f qcow2 "$dir/disk.qcow2" 20G
        [ "$fw" != bios ] && rm -f "$dir/OVMF_VARS.fd" && cp "$([ "$fw" = uefi-sb ] && echo "$ovmf_sb_dir/OVMF_VARS.secboot.fd" || echo "$ovmf_dir/OVMF_VARS.4m.fd")" "$dir/OVMF_VARS.fd"
        timeout 3600 qemu-system-x86_64 "${qargs[@]}" -no-reboot -nic none -cdrom "$iso" -boot order=d \
            -drive "file=$img,if=virtio,format=raw,readonly=on" -serial "file:$dir/serial-install.log" \
            || { note "install: qemu failed or timed out after $(( $(date +%s) - ti ))s"; exit 1; }
        grep -q 'TLANIA-TEST: installed' "$dir/serial-install.log" && break
        if [ "$attempt" = 1 ] && [ "$(stat -c %s "$dir/disk.qcow2")" -lt 10485760 ]; then
            note "install ($fw): installer never started ($(grep -ao 'failed to load Boot[0-9]* "[^"]*"' "$dir/serial-install.log" | head -1)), retrying once"
            continue
        fi
        break
    done
    if grep -q 'TLANIA-TEST: installed' "$dir/serial-install.log"; then
        note "install ($fw): OK in $(( $(date +%s) - ti ))s, $(grep -o 'installed [0-9]* RPMs' "$dir/serial-install.log")"
    else note "install ($fw): FAILED, no completion marker (see $dir/serial-install.log)"; exit 1; fi
fi

log "boot the installed system (user-mode NIC, ssh on 127.0.0.1:$port)"
tb=$(date +%s)
qemu-system-x86_64 "${qargs[@]}" -boot order=c -serial "file:$dir/serial-boot.log" \
    -nic "user,model=virtio-net-pci,hostfwd=tcp:127.0.0.1:$port-:22" \
    -daemonize -pidfile "$dir/qemu.pid"
qpid=$(cat "$dir/qemu.pid")
ready=0
for _ in $(seq 1 180); do
    if gssh root true 2>/dev/null; then ready=1; break; fi
    sleep 5
done
[ $ready = 1 ] || { note "boot: no SSH after 15 min"; exit 1; }
note "boot: SSH after $(( $(date +%s) - tb ))s"
fb=0
for _ in $(seq 1 240); do
    left=$(gssh root "for m in $FIRSTBOOT_MARKERS; do [ -e \$m ] && echo \$m; done; systemctl is-active $FIRSTBOOT_UNIT | grep -x activating" || true)
    [ -z "$left" ] && { fb=1; break; }
    sleep 5
done
if [ $fb = 1 ]; then note "first boot: done $(( $(date +%s) - tb ))s after power on"
else note "first boot: NOT done after 20 min ($left)"; gssh root "journalctl -b -u $FIRSTBOOT_UNIT --no-pager | tail -30"; exit 1; fi
gssh root "mokutil --sb-state 2>/dev/null; cat /sys/firmware/efi/fw_platform_size 2>/dev/null || echo bios-boot" | sed 's/^/INFO: firmware: /' | tee -a "$summary"

# ------------------------------------------------------------------ 3. provisioning for the batteries
bsrc=$dir/battery-src
rm -rf "$bsrc"; mkdir -p "$bsrc"
git -C "$tlaniapbx_repo" archive "$battery_ref" tests/real-server tests/web tests/sipp | tar -x -C "$bsrc"
# vm.sh builds its port knocking client from ../../../tlania-security (relative to its own
# directory, i.e. this run directory): the sample client of the same ref
rm -rf "$dir/tlania-security"; mkdir -p "$dir/tlania-security"
git -C "${TLANIA_SECURITY_REPO:-$ws/tlania-security}" archive "$battery_ref" setup/usr/src/portknock-client-sample \
    | tar -x -C "$dir/tlania-security" || note "WARNING: no port knocking sample client: the portknock battery cannot knock"
note "battery source: tlaniaPBX $battery_ref $(git -C "$tlaniapbx_repo" rev-parse --short "$battery_ref")"
git -C "$distro_repo" archive "$gui_ref" docker/tests/gui_modules_test.sh docker/tests/gui_functional_a.sh \
    docker/tests/gui_functional_b.sh | tar -x -C "$bsrc"
note "GUI battery source: tlania-distro $gui_ref $(git -C "$distro_repo" rev-parse --short "$gui_ref")"
gssh_in root "set -e; umask 077; install -d -m 700 $BATTERY_DIR $BATTERY_DIR/ipbxweb; cat > $BATTERY_DIR/credentials.txt" < "$dir/firstboot.answers"
gssh root "umask 077; c=$BATTERY_DIR/credentials.txt; printf '%s=%s\n' $GUI_ENV_KEY_DB \"\$(sed -n 's/^$FIRSTBOOT_KEY_DB=//p' \$c)\" $GUI_ENV_KEY_ADMIN \"\$(sed -n 's/^$FIRSTBOOT_KEY_ADMIN=//p' \$c)\" | tee $GUI_ENV_FILE > $BATTERY_DIR/test.env"
gssh_in root "install -m 700 /dev/stdin $BATTERY_DIR/web.sh" < "$here/lib/battery-web.sh"
gssh_in root "install -m 600 /dev/stdin $BATTERY_DIR/ipbxweb/formpost.py" < "$bsrc/tests/web/formpost.py"
# test fixture: the [test] context of the docker test stack (docker/asterisk/config/
# extensions_custom.conf), as the lab context of the reference VM: the GUI battery's file editor
# needs a non-empty extensions_custom.conf and its conference check calls Local/600@test
gssh root "grep -q '^\[test\]' /etc/asterisk/extensions_custom.conf || { printf '%s\n' '[test]' 'exten => 600,1,Answer()' ' same => n,Wait(30)' ' same => n,Hangup()' >> /etc/asterisk/extensions_custom.conf; asterisk -rx 'dialplan reload' >/dev/null; }"

result() { # SUITE RC LOGFILE: summary line from the RESUMEN/RESULT lines of LOGFILE
    local s=$1 rc=$2 f=$3 r
    r=$(grep -aE 'RESUMEN|RESULT:' "$f" | tail -3 | tr '\n' ' ' || true)
    if [ "$rc" = 0 ] && ! grep -aqE '^FAIL|FAIL=[1-9]' "$f"; then note "$s: PASS ($r) [$4s]"
    else note "$s: FAIL rc=$rc ($r) [$4s]"; failed=1; fi
}
run_suite() { # NAME LOG cmd...
    local n=$1 lf=$2 ts rc; shift 2; ts=$(date +%s); log "$n"
    set +e; "$@" > "$lf" 2>&1; rc=$?; set -e
    result "$n" "$rc" "$lf" "$(( $(date +%s) - ts ))"
}
guest_checks() {
    gssh_in root "umask 077; cat > /root/.tlania-test-pw" < "$dir/pw-admin"
    local envs
    envs=$(printf '%q ' "FIRSTBOOT_MARKERS=$FIRSTBOOT_MARKERS" "FIRSTBOOT_ANSWERS=$FIRSTBOOT_ANSWERS" \
        "COMPONENT_UNITS=$COMPONENT_UNITS" "FIREWALL_TABLE=$FIREWALL_TABLE")
    gssh_in root "env $envs bash -s /root/.tlania-test-pw; rc=\$?; rm -f /root/.tlania-test-pw; exit \$rc" < "$here/lib/guest-checks.sh"
}
gui() { # SCRIPT OUTDIR: a docker/tests GUI battery against the guest, then its report
    local rc; mkdir -p "$2"
    GUI_OUT=$2 "$bsrc/docker/tests/$1" guest; rc=$?
    [ -f "$2/report.txt" ] && cat "$2/report.txt"
    return "$rc"
}
battery() { # the real-server battery; its stage 03 scenario uac_call.xml lives in tests/sipp/,
    # which vm.sh does not push (the reference VM had it from earlier runs): copied after setup
    local rest=() s
    for s in $battery_stages; do [ "$s" = setup ] || rest+=("$s"); done
    if [[ " $battery_stages " == *" setup "* ]]; then
        "$bsrc/tests/real-server/vm.sh" setup || return
    fi
    gssh_in root "install -D -m 600 /dev/stdin $BATTERY_DIR/t45/xml/uac_call.xml" < "$bsrc/tests/sipp/uac_call.xml"
    "$bsrc/tests/real-server/vm.sh" "${rest[@]}"
}
export DOCKER=$dir/bin/docker-over-ssh
for st in $stages; do
    case $st in
        checks) run_suite checks "$dir/checks.log" guest_checks ;;
        sso-workaround)
            # diagnostic only, never in the default stages: re-runs the PBX module installer after
            # the first boot so the web single sign-on file exists (see results.md, finding F1)
            note "WORKAROUND: PBX module installer re-run after the first boot (finding F1)"
            gssh root "for f in $PBX_MODULE_INSTALLER; do setsid -w runuser -u asterisk -- /usr/bin/php \$f; done" | tail -2 ;;
        pages) run_suite pages "$dir/pages.log" gui gui_modules_test.sh "$dir/pages" ;;
        funca) run_suite func-a "$dir/funca.log" gui gui_functional_a.sh "$dir/funca" ;;
        funcb) run_suite func-b "$dir/funcb.log" gui gui_functional_b.sh "$dir/funcb" ;;
        battery)
            SSHPASS=$(cat "$dir/pw-usuario") VM=tlania-guest VMUSER=usuario PSTN=0 PATH="$dir/bin:$PATH" \
                run_suite "battery ($battery_stages)" "$dir/battery.log" battery ;;
        noinstall) ;;
        *) echo "test-install: unknown stage $st" >&2; exit 2 ;;
    esac
done

# ------------------------------------------------------------------ 4. inventory vs the VM baseline
log "inventory"
gssh root "rpm -qa --qf '%{NAME}\n' | sort -u" > "$dir/rpm-names.txt"
gssh root "rpm -qa --qf '%{NAME}-%{VERSION}-%{RELEASE}.%{ARCH}\n' | sort" > "$dir/rpm-nvra.txt"
gssh root "systemctl list-unit-files --state=enabled --no-legend --plain | awk '{print \$1}' | sort" > "$dir/units-enabled.txt"
base=$distro/docs/baseline/vm-2026-11
cut -d'|' -f1 "$base/packages.txt" | sed -E 's/-[^-]+-[^-]+$//' | sort -u > "$dir/vm-rpm-names.txt"
sed -n '/^## enabled unit files/,/unit files listed/p' "$base/units.txt" | awk 'NR>2 && NF==3 {print $1}' | sort > "$dir/vm-units-enabled.txt"
comm -13 "$dir/vm-rpm-names.txt" "$dir/rpm-names.txt" > "$dir/rpm-only-iso.txt"
comm -23 "$dir/vm-rpm-names.txt" "$dir/rpm-names.txt" > "$dir/rpm-only-vm.txt"
comm -13 "$dir/vm-units-enabled.txt" "$dir/units-enabled.txt" > "$dir/units-only-iso.txt"
comm -23 "$dir/vm-units-enabled.txt" "$dir/units-enabled.txt" > "$dir/units-only-vm.txt"
note "inventory: $(wc -l < "$dir/rpm-names.txt") RPM names (VM $(wc -l < "$dir/vm-rpm-names.txt")): only ISO $(wc -l < "$dir/rpm-only-iso.txt"), only VM $(wc -l < "$dir/rpm-only-vm.txt"); enabled units only ISO $(wc -l < "$dir/units-only-iso.txt"), only VM $(wc -l < "$dir/units-only-vm.txt")"
gssh root "rm -f $GUI_ENV_FILE" || true
note "total: $(( $(date +%s) - t0 ))s, result $([ $failed = 0 ] && echo GREEN || echo RED)"
exit $failed
