#!/bin/bash
# test-netinstall.sh: runs netinstall/tlania-netinstall.sh on a clean AlmaLinux 10.3 QEMU guest and
# checks the result as iso/test-install.sh checks an ISO install (T9.7).
#
#   netinstall/tests/test-netinstall.sh --iso tlania-0.1.0-alpha.1-x86_64.iso [--dir DIR] [--stages "..."]
#
# 1. Base system: the stock AlmaLinux 10.3 boot ISO installs "Minimal Install" from the AlmaLinux
#    mirrors with a plain kickstart (ks.cfg on a disk labelled OEMDRV, which Anaconda reads by
#    itself; random root password, root SSH key, UEFI). Kept as DIR/base.qcow2 for re-runs.
# 2. Tlania repository for the test: the signed Tlania RPMs of the ISO (packages.tsv origin
#    tlania) + comps/comps-tlania.xml, served over HTTP on the host (guest: 10.0.2.2).
#    AlmaLinux and EPEL packages come from their public mirrors, as for a real netinstall.
# 3. tlania-netinstall.sh --yes twice (second run must change nothing), first boot answers file
#    placed, reboot, then iso/test-install.sh --stages "noinstall <stages>" on the same disk
#    (default stages: checks).
set -euo pipefail
here=$(dirname "$(readlink -f "$0")")
distro=$(dirname "$(dirname "$here")")
lab=${TLANIA_LAB:-/home/desarrollo/tlania-lab}
. "$distro/iso/lists/component-names.conf"
iso='' dir='' stages=checks port=2251 hport=8471
boot_iso=$lab/iso-proto/src/AlmaLinux-10.3-x86_64-boot.iso
while [ $# -gt 0 ]; do
    case $1 in
        --iso) iso=$2 ;; --dir) dir=$2 ;; --stages) stages=$2 ;; --boot-iso) boot_iso=$2 ;;
        *) echo "test-netinstall: unknown option $1" >&2; exit 2 ;;
    esac
    shift 2
done
[ -f "$iso" ] || { echo "test-netinstall: --iso FILE required (source of the signed Tlania RPMs)" >&2; exit 2; }
dir=${dir:-$lab/iso/netinstall-test}
D=${DOCKER:-docker}
IMG=${ISOBUILD_IMAGE:-tlania/isobuild:alma10}
ovmf=/usr/share/edk2-ovmf/x64
mkdir -p "$dir"; chmod 700 "$dir"; dir=$(readlink -f "$dir")
umask 077
t0=$(date +%s)
log() { echo "== [$(( $(date +%s) - t0 ))s] $*" | tee -a "$dir/netinstall-summary.txt"; }
gen() { local s; s=$(openssl rand -base64 48 | tr -dc 'A-Za-z0-9'); printf '%s' "${s:0:20}"; }
for s in root usuario mariadb admin; do [ -s "$dir/pw-$s" ] || gen > "$dir/pw-$s"; done
# the base disk is copied before its first boot: new SSH host keys on every run
rm -f "$dir/known_hosts"
[ -f "$dir/id_root" ] || ssh-keygen -q -t ed25519 -N '' -C tlania-test -f "$dir/id_root"
cat > "$dir/ssh_config" <<EOF
Host tlania-root
    HostName 127.0.0.1
    Port $port
    User root
    IdentityFile $dir/id_root
    IdentitiesOnly yes
    PasswordAuthentication no
    StrictHostKeyChecking no
    UserKnownHostsFile $dir/known_hosts
    LogLevel ERROR
    ConnectTimeout 10
EOF
gssh() { /usr/bin/ssh -F "$dir/ssh_config" tlania-root "$@"; }
# shellcheck disable=SC2054  # commas belong to the QEMU option values
qbase=(-machine q35,accel=kvm -cpu host -smp 2 -m 4096 -display none
       -drive "if=pflash,format=raw,readonly=on,file=$ovmf/OVMF_CODE.4m.fd"
       -drive "if=pflash,format=raw,file=$dir/OVMF_VARS.fd")
qpid=
stop() { if [ -n "$qpid" ] && kill -0 "$qpid" 2>/dev/null; then gssh poweroff >/dev/null 2>&1 || true
    for _ in $(seq 1 60); do kill -0 "$qpid" 2>/dev/null || break; sleep 2; done; kill "$qpid" 2>/dev/null || true; fi
    [ -n "${hpid:-}" ] && kill "$hpid" 2>/dev/null; return 0; }
trap stop EXIT
boot() { # boot DIR/disk.qcow2 with SSH forwarded; wait for SSH
    qemu-system-x86_64 "${qbase[@]}" -drive "file=$dir/disk.qcow2,if=virtio,format=qcow2" -boot order=c \
        -nic "user,model=virtio-net-pci,hostfwd=tcp:127.0.0.1:$port-:22" -serial "file:$dir/serial-$1.log" \
        -daemonize -pidfile "$dir/qemu.pid"
    qpid=$(cat "$dir/qemu.pid")
    for _ in $(seq 1 120); do gssh true 2>/dev/null && return 0; sleep 5; done
    echo "test-netinstall: no SSH" >&2; exit 1
}

# ------------------------------------------------------------------ 1. clean AlmaLinux 10.3 minimal
if [ ! -f "$dir/base.qcow2" ]; then
    log "base: AlmaLinux 10.3 minimal from the mirrors"
    cat > "$dir/ks.cfg" <<EOF
# plain AlmaLinux 10.3 minimal install for the netinstall test (throwaway VM)
text
url --url=https://repo.almalinux.org/almalinux/10.3/BaseOS/x86_64/os/
repo --name=AppStream --baseurl=https://repo.almalinux.org/almalinux/10.3/AppStream/x86_64/os/
lang es_MX.UTF-8 --addsupport=en_US.UTF-8
keyboard --vckeymap=latam --xlayouts='latam','us'
timezone America/Mexico_City --utc
rootpw --iscrypted $(openssl passwd -6 -stdin < "$dir/pw-root")
sshkey --username=root "$(cat "$dir/id_root.pub")"
selinux --enforcing
firewall --enabled --ssh
network --bootproto=dhcp --hostname=alma-netinstall.localdomain
ignoredisk --only-use=vda
zerombr
clearpart --all --initlabel --drives=vda
autopart --type=lvm
poweroff
%packages
@^minimal-environment
%end
EOF
    rm -f "$dir/oemdrv.img"
    $D run --rm -v "$dir:/w" "$IMG" bash -c "mkfs.vfat -n OEMDRV -C /w/oemdrv.img 2048 >/dev/null && mcopy -i /w/oemdrv.img /w/ks.cfg ::/ && chown $(id -u):$(id -g) /w/oemdrv.img"
    cp "$ovmf/OVMF_VARS.4m.fd" "$dir/OVMF_VARS.fd"
    qemu-img create -q -f qcow2 "$dir/disk.qcow2" 20G
    ti=$(date +%s)
    timeout 3600 qemu-system-x86_64 "${qbase[@]}" -drive "file=$dir/disk.qcow2,if=virtio,format=qcow2" \
        -drive "file=$dir/oemdrv.img,if=virtio,format=raw,readonly=on" -cdrom "$boot_iso" -boot order=d \
        -nic user,model=virtio-net-pci -no-reboot -serial "file:$dir/serial-base.log"
    log "base install: $(( $(date +%s) - ti ))s"
    cp "$dir/disk.qcow2" "$dir/base.qcow2"; cp "$dir/OVMF_VARS.fd" "$dir/OVMF_VARS.base.fd"
else
    cp "$dir/base.qcow2" "$dir/disk.qcow2"; cp "$dir/OVMF_VARS.base.fd" "$dir/OVMF_VARS.fd"
fi

# ------------------------------------------------------------------ 2. test repository
log "test repository from $(basename "$iso")"
rm -rf "$dir/www"; mkdir -p "$dir/www/el10/x86_64"
cp "$distro/comps/comps-tlania.xml" "$dir/www/"
cp "$(dirname "$distro")/tlania-release/src/RPM-GPG-KEY-Tlania" "$dir/www/RPM-GPG-KEY-Tlania"
# shellcheck disable=SC2016  # the script runs in the container
$D run --rm -v "$(readlink -f "$iso"):/iso.iso:ro" -v "$dir/www:/w" "$IMG" bash -c '
    set -e; xorriso -osirrox on -indev /iso.iso -extract /packages.tsv /tmp/p.tsv 2>/dev/null
    awk -F"\t" "\$2==\"tlania\"{print \$1}" /tmp/p.tsv | while read -r n; do
        xorriso -osirrox on -indev /iso.iso -extract "/tlania/Packages/$n.rpm" "/w/el10/x86_64/$n.rpm" 2>/dev/null; done
    createrepo_c -q -g /w/comps-tlania.xml /w/el10/x86_64; chown -R '"$(id -u):$(id -g)"' /w; chmod -R a+rX /w'
log "test repository: $(find "$dir/www/el10/x86_64" -name '*.rpm' | wc -l) Tlania RPMs"
(cd "$dir/www" && exec python3 -m http.server --bind 127.0.0.1 "$hport" > "$dir/http.log" 2>&1) &
hpid=$!

# ------------------------------------------------------------------ 3. netinstall, twice
boot net1
gssh "cat /etc/almalinux-release; rpm -qa | wc -l" | tee -a "$dir/netinstall-summary.txt"
gssh "rpm -qa --qf '%{NAME}\n' | sort -u" > "$dir/rpm-names-base.txt"
gssh "cat > /root/tlania-netinstall.sh && chmod 700 /root/tlania-netinstall.sh" < "$distro/netinstall/tlania-netinstall.sh"
opts="--yes --repo http://10.0.2.2:$hport/el10/x86_64/ --key-url http://10.0.2.2:$hport/RPM-GPG-KEY-Tlania --no-repo-gpgcheck"
tn=$(date +%s)
gssh "/root/tlania-netinstall.sh $opts" > "$dir/netinstall-1.log" 2>&1 || { log "netinstall run 1: FAILED"; tail -20 "$dir/netinstall-1.log"; gssh "tail -40 /var/log/tlania-netinstall.log"; exit 1; }
log "netinstall run 1: OK in $(( $(date +%s) - tn ))s: $(tail -2 "$dir/netinstall-1.log" | head -1)"
gssh "rpm -qa | sort" > "$dir/rpm-after-1.txt"
tn=$(date +%s)
gssh "/root/tlania-netinstall.sh $opts" > "$dir/netinstall-2.log" 2>&1 || { log "netinstall run 2: FAILED"; exit 1; }
gssh "rpm -qa | sort" > "$dir/rpm-after-2.txt"
if cmp -s "$dir/rpm-after-1.txt" "$dir/rpm-after-2.txt" && grep -q 'already installed' "$dir/netinstall-2.log"; then
    log "netinstall run 2 (idempotent): OK in $(( $(date +%s) - tn ))s, no package changed"
else log "netinstall run 2: FAILED, packages changed or not detected as installed"; exit 1; fi
gssh "umask 077; cat > $FIRSTBOOT_ANSWERS" < <(printf '%s=%s\n' "$FIRSTBOOT_KEY_DB" "$(cat "$dir/pw-mariadb")" "$FIRSTBOOT_KEY_ADMIN" "$(cat "$dir/pw-admin")")
gssh "restorecon $FIRSTBOOT_ANSWERS; useradd -m -G wheel usuario 2>/dev/null; chpasswd" <<< "usuario:$(cat "$dir/pw-usuario")"
gssh "sed -i '/^\[tlania\(-testing\)\{0,1\}\]/a skip_if_unavailable=1' /etc/yum.repos.d/tlania.repo; poweroff" || true
for _ in $(seq 1 60); do kill -0 "$qpid" 2>/dev/null || break; sleep 2; done
qpid=

# ------------------------------------------------------------------ 4. checks of the installed system
printf '%s=%s\n' "$FIRSTBOOT_KEY_DB" "$(cat "$dir/pw-mariadb")" "$FIRSTBOOT_KEY_ADMIN" "$(cat "$dir/pw-admin")" > "$dir/firstboot.answers"
rc=0
"$distro/iso/test-install.sh" --iso "$iso" --firmware uefi --dir "$dir" --port "$port" --stages "noinstall $stages" || rc=$?
cat "$dir/netinstall-summary.txt" "$dir/summary.txt"
exit $rc
