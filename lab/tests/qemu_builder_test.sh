#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# shellcheck disable=SC2015,SC2016  # ok/bad always return 0; literal $ in fake scripts
# lab/qemu-builder.sh (constructor sobre QEMU) contra sustitutos de qemu-system-x86_64, qemu-img,
# ps, ssh, gpgv, bsdtar, python3 y curl: create verifica la netinst antes de cualquier llamada a QEMU e
# instala con el kernel+initrd de la netinst y un preseed url= (md5 fijado) que no lleva llave
# SSH, luego toma el snapshot "clean"; revert restaura "clean"; start entrega una llave nueva por ejecución a
# systemd como ssh.authorized_keys.root y redirige SSH solo en el loopback; el límite de invitados
# de todo el host rechaza antes de que inicie QEMU; stop elimina la llave de la ejecución. No inicia ningún QEMU real.
set -u
# shellcheck source=lab/tests/lib.sh
. "$(dirname "$0")/lib.sh"

W=$(mktemp -d)
cleanup() {
    local p
    p=$(cat "$W/q/run/qemu.pid" 2>/dev/null) && kill "$p" 2>/dev/null
    rm -rf "$W"
}
trap cleanup EXIT
export FAKE_LOG=$W/calls.log W
bin=$W/bin
mkdir -p "$bin"
export TLANIA_FZ_QEMU_DIR=$W/q TLANIA_FZ_QEMU_PORT=$((40000 + RANDOM % 20000)) TLANIA_FZ_BOOT_WAIT=10
export TLANIA_FZ_OVMF_CODE=$W/code.fd TLANIA_FZ_OVMF_VARS=$W/vars-template.fd
echo code > "$W/code.fd"
echo vars-template > "$W/vars-template.fd"
: > "$W/ps.out"
# direcciones literales construidas en tiempo de ejecución (los archivos del constructor no llevan ninguna, pve_lib_test.sh)
LO=$(printf "%d.%d.%d.%d" 127 0 0 1) SLIRP_HOST=$(printf "%d.%d.%d.%d" 10 0 2 2)
FPR=$(sed -n 's/^DEBIAN_CD_FPR=//p' "$LAB_TOP/iso/lib/iso-build.sh")
export FPR

cat > "$bin/qemu-system-x86_64" <<'EOF'
#!/bin/bash
printf 'qemu-system %s\n' "$*" >> "$FAKE_LOG"
pidf=''
prev=''
for a in "$@"; do [ "$prev" = -pidfile ] && pidf=$a; prev=$a; done
if [ -n "$pidf" ]; then
    setsid sleep 300 > /dev/null 2>&1 < /dev/null &
    echo $! > "$pidf"
fi
exit "${FAKE_QEMU_RC:-0}"
EOF
cat > "$bin/qemu-img" <<'EOF'
#!/bin/bash
printf 'qemu-img %s\n' "$*" >> "$FAKE_LOG"
case "$1 ${2:-}" in
    "create -q") touch "$5" ;;
    "snapshot -l") [ -e "$3.clean" ] && printf 'ID TAG VM_SIZE DATE\n1 clean 0 B 2026-11-23\n' ;;
    "snapshot -c") touch "$4.clean" ;;
    "snapshot -a") [ -e "$4.clean" ] ;;
esac
EOF
cat > "$bin/ps" <<'EOF'
#!/bin/sh
cat "$W/ps.out"
EOF
cat > "$bin/ssh" <<'EOF'
#!/bin/bash
printf 'ssh %s\n' "$*" >> "$FAKE_LOG"
case "${*: -1}" in
    'systemctl poweroff') kill "$(cat "$W/q/run/qemu.pid")" 2>/dev/null ;;
    'timedatectl show -p NTPSynchronized --value') echo yes ;;
esac
exit 0
EOF
cat > "$bin/gpgv" <<'EOF'
#!/bin/sh
printf 'gpgv %s\n' "$*" >> "$FAKE_LOG"
[ "${FAKE_GPGV_RC:-0}" = 0 ] || exit 1
echo "[GNUPG:] VALIDSIG 1111 2026-11-01 0 0 4 0 1 10 00 $FPR"
EOF
cat > "$bin/bsdtar" <<'EOF'
#!/bin/sh
printf 'bsdtar %s\n' "$*" >> "$FAKE_LOG"
mkdir -p "$4/install.amd" && echo k > "$4/install.amd/vmlinuz" && echo i > "$4/install.amd/initrd.gz"
EOF
cat > "$bin/python3" <<'EOF'
#!/bin/sh
printf 'python3 %s\n' "$*" >> "$FAKE_LOG"
printf '"GET /preseed.cfg HTTP/1.1" 200\n"GET /lab-late.sh HTTP/1.1" 200\n'
EOF
cat > "$bin/curl" <<'EOF'
#!/bin/sh
printf 'curl %s\n' "$*" >> "$FAKE_LOG"
EOF
# ssh-keygen: un par ed25519 sustituto (-f FILE al final), así la prueba no necesita openssh-client
cat > "$bin/ssh-keygen" <<'EOF'
#!/bin/sh
printf 'ssh-keygen %s\n' "$*" >> "$FAKE_LOG"
for a; do f=$a; done
echo private > "$f" && printf 'ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIFAKE%s run\n' "$$" > "$f.pub"
EOF
# openssl no es una dependencia de CI: una cadena sha512-crypt sustituta
cat > "$bin/openssl" <<'EOF'
#!/bin/sh
[ "$1 $2" = "passwd -6" ] && echo '$6$fakesalt$fakehash'
EOF
chmod +x "$bin"/*
PATH=$bin:$PATH

# una netinst sustituta junto a su SHA512SUMS (+ .sign) y el llavero de CD
N=$W/dl
mkdir -p "$N"
echo netinst > "$N/debian-13.8.0-amd64-netinst.iso"
printf '%s  debian-13.8.0-amd64-netinst.iso\n' "$(sha512sum < "$N/debian-13.8.0-amd64-netinst.iso" | cut -d' ' -f1)" > "$N/SHA512SUMS"
echo sig > "$N/SHA512SUMS.sign"
echo key > "$W/cd.gpg"
qb() { bash "$LAB_TOP/lab/qemu-builder.sh" "$@"; }
reset() { : > "$FAKE_LOG"; }
# shellcheck disable=SC2120  # some calls add --force
create() { qb create --netinst "$N/debian-13.8.0-amd64-netinst.iso" --cd-keyring "$W/cd.gpg" "$@"; }

# 1. uso
qb > /dev/null 2>&1; [ $? -eq 2 ] && ok "no command: exit 2" || bad "no command: exit 2"
qb frobnicate > /dev/null 2>&1; [ $? -eq 2 ] && ok "unknown command: exit 2" || bad "unknown command: exit 2"
qb create --cd-keyring "$W/cd.gpg" > /dev/null 2>&1; [ $? -eq 2 ] && ok "create without --netinst: exit 2" || bad "create without --netinst"

# 2. una netinst cuya firma no verifica: sin QEMU, sin disco
reset
FAKE_GPGV_RC=1 create > "$W/2.out" 2>&1
rc=$?
if [ "$rc" -eq 1 ] && ! grep -q '^qemu' "$FAKE_LOG" && [ ! -e "$W/q/builder.qcow2" ] && grep -q 'verification failed' "$W/2.out"; then
    ok "unverified netinst: exit 1 before any qemu call"
else
    bad "unverified netinst (rc=$rc: $(tail -2 "$W/2.out"))"
fi

# 3. el límite de invitados rechaza antes de QEMU
reset
printf '%s\n' 'qemu-system-x86_64 -name tlania-uefi-host -m 1' 'timeout 900 qemu-system-x86_64 -name tlania-netinst -m 1' > "$W/ps.out"
create > "$W/3.out" 2>&1
rc=$?
[ "$rc" -eq 1 ] && ! grep -q '^qemu-system' "$FAKE_LOG" && grep -q 'limit 2' "$W/3.out" &&
    ok "two tlania-* guests running: create refused before QEMU" || bad "guest limit on create (rc=$rc: $(tail -1 "$W/3.out"))"
printf '%s\n' 'qemu-system-x86_64 -name tlania-uefi-host -m 1' 'qemu-system-x86_64 -name other-vm -m 1' > "$W/ps.out"

# 4. create
reset
create > "$W/4.out" 2>&1
rc=$?
[ "$rc" -eq 0 ] && ok "create exits 0 with one other tlania guest running" || bad "create (rc=$rc: $(tail -3 "$W/4.out"))"
inst=$(grep '^qemu-system' "$FAKE_LOG")
pre=$W/q/preseed-www/preseed.cfg
md5=$(md5sum < "$pre" | cut -d' ' -f1)
[ "$(grep -c '^qemu-system' "$FAKE_LOG")" -eq 1 ] && ok "one QEMU run (the install)" || bad "QEMU runs: $(grep -c '^qemu-system' "$FAKE_LOG")"
case $inst in
    *"-name tlania-fz-builder "*"-no-reboot"*"-kernel $W/q/boot/install.amd/vmlinuz -initrd $W/q/boot/install.amd/initrd.gz"*) ok "install boots the netinst's own kernel and initrd, -no-reboot" ;;
    *) bad "install argv: $inst" ;;
esac
case $inst in
    *"auto=true priority=critical url=http://$SLIRP_HOST:$((TLANIA_FZ_QEMU_PORT + 1))/preseed.cfg preseed/url/checksum=$md5 "*) ok "preseed by url= with its md5 pinned" ;;
    *) bad "append: $inst" ;;
esac
case $inst in *"file=$N/debian-13.8.0-amd64-netinst.iso,if=none,id=cd,media=cdrom,readonly=on"*) ok "the unmodified netinst is the installer CD (read-only)" ;; *) bad "CD: $inst" ;; esac
grep -n 'gpgv\|qemu-system' "$FAKE_LOG" | head -1 | grep -q gpgv && ok "signature checked before QEMU" || bad "order gpgv/qemu"
! grep -q authorized_keys "$pre" && ! grep -q '@ROOT_PASSWORD_HASH@' "$pre" && grep -q '^d-i passwd/root-password-crypted password \$6\$' "$pre" &&
    ok "preseed: no SSH key, throwaway root hash, no placeholder" || bad "preseed content"
grep -q '^d-i pkgsel/include string .*systemd-timesyncd' "$pre" && ok "preseed installs systemd-timesyncd (preflight needs NTP)" || bad "timesyncd"
grep -q "wget -q -O /target/root/lab-late.sh http://$SLIRP_HOST:$((TLANIA_FZ_QEMU_PORT + 1))/lab-late.sh" "$pre" && ok "late command fetches lab-late.sh from this machine" || bad "late command"
grep -q '^qemu-img snapshot -c clean ' "$FAKE_LOG" && [ -s "$W/q/clean-vars.fd" ] && ok "snapshot clean + clean-vars.fd" || bad "snapshot clean"
grep -q '^netinst-kernel-initrd-url-preseed debian-13.8.0-amd64-netinst.iso [0-9a-f]\{128\}$' "$W/q/builder.method" && ok "builder.method records method, ISO, sha512" || bad "builder.method: $(cat "$W/q/builder.method")"
reset
create > "$W/4b.out" 2>&1
[ $? -eq 1 ] && ! grep -q '^qemu-system' "$FAKE_LOG" && ok "an existing builder is not replaced without --force" || bad "create twice"

# 5. start antes de revert, revert, start
rm -f "$W/q/run/vars.fd"
reset
qb start > /dev/null 2>&1; [ $? -eq 1 ] && ! grep -q '^qemu-system' "$FAKE_LOG" && ok "start needs the UEFI variables of a revert" || bad "start without vars"
reset
echo dirty > "$W/q/run/vars.fd"
qb revert > "$W/5.out" 2>&1
rc=$?
[ "$rc" -eq 0 ] && grep -q '^qemu-img snapshot -a clean ' "$FAKE_LOG" && cmp -s "$W/q/run/vars.fd" "$W/q/clean-vars.fd" &&
    ok "revert: qemu-img snapshot -a clean and the clean UEFI variables" || bad "revert (rc=$rc)"
printf '%s\n' 'qemu-system-x86_64 -name tlania-a -m 1' 'qemu-system-x86_64 -name tlania-b -m 1' > "$W/ps.out"
reset
qb start > "$W/5b.out" 2>&1
[ $? -eq 1 ] && ! grep -q '^qemu-system' "$FAKE_LOG" && ok "start refused with two tlania-* guests running" || bad "guest limit on start"
: > "$W/ps.out"
reset
qb start > "$W/6.out" 2>&1
rc=$?
[ "$rc" -eq 0 ] && ok "start exits 0" || bad "start (rc=$rc: $(tail -2 "$W/6.out"))"
pub=$(cat "$W/q/run/key.pub" 2>/dev/null)
run=$(grep '^qemu-system' "$FAKE_LOG")
case $pub in ssh-ed25519\ *) ok "a fresh ed25519 run key" ;; *) bad "run key: $pub" ;; esac
grep -q "^ssh-keygen -q -t ed25519 -N  -C tlania-fz-run-[0-9TZ]* -f $W/q/run/key$" "$FAKE_LOG" && ok "run key made by ssh-keygen -t ed25519 without passphrase" || bad "ssh-keygen call: $(grep ^ssh-keygen "$FAKE_LOG")"
case $run in *"-smbios type=11,value=io.systemd.credential:ssh.authorized_keys.root=$pub "*) ok "run key handed to systemd as ssh.authorized_keys.root" ;; *) bad "credential: $run" ;; esac
case $run in *"hostfwd=tcp:$LO:$TLANIA_FZ_QEMU_PORT-:22"*) ok "SSH forwarded on $LO only" ;; *) bad "hostfwd: $run" ;; esac
case $run in *"-netdev user,"*) ok "user-mode network (no bridge)" ;; *) bad "netdev" ;; esac
grep -q "^ssh -i $W/q/run/key .* -p $TLANIA_FZ_QEMU_PORT .*root@$LO true" "$FAKE_LOG" && ok "SSH wait uses the run key" || bad "ssh wait: $(grep '^ssh' "$FAKE_LOG" | head -1)"
grep -q "root@$LO timedatectl show -p NTPSynchronized --value" "$FAKE_LOG" && grep -q "clock NTP-synchronized" "$W/6.out" && ok "start waits for the NTP-synchronized clock (from-zero preflight)" || bad "NTP wait"
qb revert > /dev/null 2>&1; [ $? -eq 1 ] && ok "revert refused while the builder runs" || bad "revert while running"
qb start > /dev/null 2>&1; [ $? -eq 1 ] && ok "a second start is refused" || bad "second start"
reset
qb ssh 'echo hi' > /dev/null 2>&1
grep -q "root@$LO echo hi" "$FAKE_LOG" && ok "ssh COMMAND runs on the builder" || bad "ssh command"

# 6. stop
reset
qb stop > "$W/7.out" 2>&1
rc=$?
[ "$rc" -eq 0 ] && grep -q 'systemctl poweroff' "$FAKE_LOG" && [ ! -e "$W/q/run/key" ] && [ ! -e "$W/q/run/qemu.pid" ] &&
    ok "stop: poweroff over SSH, run key and pidfile removed" || bad "stop (rc=$rc)"
if ! qb ssh true > /dev/null 2>&1; then ok "no SSH without a run key"; else bad "ssh after stop"; fi
qb status | grep -q '^stopped' && qb status | grep -q 'snapshot clean: yes' && ok "status: stopped, snapshot clean" || bad "status: $(qb status)"

summary
