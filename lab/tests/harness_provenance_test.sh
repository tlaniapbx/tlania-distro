#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# shellcheck disable=SC2015,SC2016  # ok/bad always return 0; literal $ in stand-ins
# Los resúmenes del arnés QEMU nombran la ISO que instalaron (su sha256) y las versiones de los paquetes
# de Tlania que ejecuta el invitado, de modo que un resumen pueda vincularse a una ISO rc concreta:
#   1. lab/qemu-iso-install.sh: summary.txt tiene "iso sha256 <sha256 de --iso> <name>" (también el
#      resumen F8, verificado con sustitutos de QEMU) y "tlania packages: name=version ..." leído
#      del dpkg-query.txt del invitado (solo paquetes tlania*, "none" cuando no hay);
#   2. lab/resilience.sh (sustituto de ssh, un reinicio, sin batería): su summary.txt copia ambas líneas
#      del summary.txt de la instalación, o dice "iso sha256 unknown" sin ellas;
#   3. lab/qemu-migrate.sh --steps report: t195-summary.txt las copia de RUN/guest/summary.txt;
#      la última línea permanece "result GREEN|RED";
#   4. lab/backup-restore.sh: br_install_provenance (lab/lib/backup-restore.sh) las imprime, y
#      ambas fases las escriben (instalación de origen y de destino) en su summary.txt.
# Sin root, sin red, sin QEMU, sin laboratorio.
set -u
# shellcheck source=lab/tests/lib.sh
. "$(dirname "$0")/lib.sh"
d=$LAB_TOP
t=$(mktemp -d); trap 'rm -rf "$t"' EXIT

prov() { # FILE: un summary.txt de instalación con las líneas de procedencia
    { echo "local qemu firmware bios cpu host"; echo "iso sha256 $(printf '%064d' 9) tlania-x-lab-only-amd64.iso"
      echo "tlania packages: tlania-framework=5.0.48-1 tlania-pbx=5.0.12-1"; echo "result GREEN"; } > "$1"
}

# --- 1. qemu-iso-install.sh ----------------------------------------------------------------
mkdir -m 700 "$t/run"; : > "$t/run/admin.pw"; : > "$t/run/id_ed25519"; : > "$t/run/answers.iso"
printf 'iso bytes' > "$t/tlania-x-lab-only-amd64.iso"
: > "$t/lab-only-packages.tsv"; : > "$t/lab-only-netinst-packages.tsv"
echo x >> "$t/lab-only-packages.tsv"; echo x >> "$t/lab-only-netinst-packages.tsv"
isosha=$(sha256sum < "$t/tlania-x-lab-only-amd64.iso" | cut -c1-64)
mkdir "$t/bin"
printf '#!/bin/sh\n[ "$1" = create ] || exit 1\nf="" prev=""\nfor a; do f=$prev; prev=$a; done\nprintf x > "$f"\n' > "$t/bin/qemu-img"
cat > "$t/bin/qemu-system-x86_64" <<'EOF'
#!/bin/bash
# stand-in: the firmware cannot read the DVD (F8) on every install attempt
serial=""
for a; do case $a in -daemonize) exit 1 ;; file:*) serial=${a#file:} ;; esac; done
printf '%s\r\n' 'Unexpected return from initial read: Device Error, buffersize 0' \
    'BdsDxe: No bootable option or device was found.' > "$serial"
exec sleep 60 > /dev/null 2>&1
EOF
chmod +x "$t/bin/qemu-img" "$t/bin/qemu-system-x86_64"
(cd "$t" && env PATH="$t/bin:$PATH" QEMU_ISO_POLL=1 QEMU_ISO_F8_MIN=1 timeout 40 bash "$d/lab/qemu-iso-install.sh" \
    --run-dir "$t/run" --iso "$t/tlania-x-lab-only-amd64.iso" --firmware bios --ssh-port 1 --f8-retries 0 \
    --f8-window 1 > "$t/f8.out" 2>&1); rc=$?
[ "$rc" = 3 ] && grep -qx "iso sha256 $isosha tlania-x-lab-only-amd64.iso" "$t/run/summary.txt" &&
    [ "$(tail -n1 "$t/run/summary.txt")" = "result RED" ] &&
    ok "qemu-iso-install.sh: the F8 summary names the ISO's sha256" || bad "install F8 summary: rc=$rc $(cat "$t/run/summary.txt" "$t/f8.out" 2>&1 | head -20)"
# la función de procedencia del script sobre un listado de dpkg-query -W (la entrada del resumen en verde)
fn=$(sed -n '/^iso_sha=\$(sha256sum/,/^}/p' "$d/lab/qemu-iso-install.sh")
printf 'adduser\t3.152\ntlania-framework\t5.0.48-1\ntlania-pbx\t5.0.12-1\ntlania-gone\t\nlibc6:amd64\t2.41-12\n' > "$t/dpkg.txt"
# shellcheck disable=SC2034  # iso is read by the eval'd lines
got=$(iso=$t/tlania-x-lab-only-amd64.iso; eval "$fn"; provenance "$t/dpkg.txt")
[ "$got" = "iso sha256 $isosha tlania-x-lab-only-amd64.iso
tlania packages: tlania-framework=5.0.48-1 tlania-pbx=5.0.12-1" ] &&
    ok "qemu-iso-install.sh: provenance lines from dpkg-query.txt (tlania* installed only)" || bad "install provenance: '$got'"
printf 'adduser\t3.152\n' > "$t/dpkg0.txt"
# shellcheck disable=SC2034  # iso is read by the eval'd lines
got=$(iso=$t/tlania-x-lab-only-amd64.iso; eval "$fn"; provenance "$t/dpkg0.txt" | tail -n1)
[ "$got" = "tlania packages: none" ] && ok "qemu-iso-install.sh: no tlania package: 'none'" || bad "install provenance none: '$got'"
grep -q '^    provenance "\$run/dpkg-query.txt"$' "$d/lab/qemu-iso-install.sh" &&
    ok "qemu-iso-install.sh: the GREEN/RED summary carries the package line" || bad "install summary has no provenance call"

# --- 2. resilience.sh ----------------------------------------------------------------------
mkdir -p "$t/fake"
cat > "$t/fake/ssh" <<'EOF'
#!/bin/bash
nostdin=0
while [ $# -gt 0 ]; do a=$1; shift; [ "$a" = -n ] && nostdin=1; [ "$a" = root@127.0.0.1 ] && break; done
cmd="$*"
[ "$nostdin" = 1 ] || cat > /dev/null
case $cmd in
    *"core show channels count"*) printf '0 active channels\n0 active calls\n' ;;
    *boot_id*) cat "$FAKE_BOOT" ;;
    *"systemctl reboot"*) echo "boot-$RANDOM-$$" > "$FAKE_BOOT" ;;
    "bash -s"*) echo "RESUMEN: PASS=5 FAIL=0" ;;
esac
exit 0
EOF
chmod +x "$t/fake/ssh"
resrun() { # RUNDIR: un reinicio, sin batería; imprime el resumen
    echo first-boot > "$t/boot"
    PATH="$t/fake:$PATH" FAKE_BOOT=$t/boot timeout 60 bash "$d/lab/resilience.sh" --run-dir "$1" --ssh-port 1 \
        --reboots 1 --resets 0 --no-battery --boot-timeout 20 > "$t/res.out" 2>&1
    cat "$(find "$1" -maxdepth 1 -type d -name 'resilience-*' | head -n1)/summary.txt" 2>/dev/null
}
mkdir -m 700 "$t/rr"; : > "$t/rr/id_ed25519"; : > "$t/rr/root.pw"; : > "$t/rr/admin.pw"; prov "$t/rr/summary.txt"
s=$(resrun "$t/rr")
grep -qx "iso sha256 $(printf '%064d' 9) tlania-x-lab-only-amd64.iso" <<<"$s" &&
    grep -qx 'tlania packages: tlania-framework=5.0.48-1 tlania-pbx=5.0.12-1' <<<"$s" && grep -q '^RESILIENCE: ' <<<"$s" &&
    ok "resilience.sh: summary.txt carries the install's ISO sha256 and package versions" || bad "resilience provenance: $s $(cat "$t/res.out")"
mkdir -m 700 "$t/rr0"; : > "$t/rr0/id_ed25519"; : > "$t/rr0/root.pw"; : > "$t/rr0/admin.pw"
s=$(resrun "$t/rr0")
grep -q '^iso sha256 unknown' <<<"$s" && ok "resilience.sh: an install without the lines: 'iso sha256 unknown'" || bad "resilience unknown: $s"

# --- 3. qemu-migrate.sh --steps report -------------------------------------------------------
reh=$t/reh; mkdir -p "$reh/export" "$reh/snap-src"; : > "$reh/expected.env"; : > "$reh/secrets.env"; : > "$reh/unchanged.txt"
mkdir -p "$t/mig/guest"; prov "$t/mig/guest/summary.txt"
printf 'PASS export-identity: x\nPASS pages: 84/0\nPASS R18: report\n' > "$t/mig/t195-steps.txt"
timeout 60 bash "$d/lab/qemu-migrate.sh" --run-dir "$t/mig" --rehearsal "$reh" --export-digest "$(printf '%064d' 1)" \
    --steps report > "$t/mig.out" 2>&1; rc=$?
f=$t/mig/t195-summary.txt
[ "$rc" = 0 ] && grep -qx "iso sha256 $(printf '%064d' 9) tlania-x-lab-only-amd64.iso" "$f" &&
    grep -qx 'tlania packages: tlania-framework=5.0.48-1 tlania-pbx=5.0.12-1' "$f" && [ "$(tail -n1 "$f")" = "result GREEN" ] &&
    ok "qemu-migrate.sh: t195-summary.txt carries the install's ISO sha256 and package versions" || bad "migrate provenance: rc=$rc $(cat "$f" "$t/mig.out" 2>&1)"

# --- 4. backup-restore.sh ------------------------------------------------------------------
# shellcheck source=lab/lib/backup-restore.sh
. "$d/lab/lib/backup-restore.sh"
prov "$t/br-summary.txt"
got=$(br_install_provenance "$t/br-summary.txt")
[ "$(wc -l <<<"$got")" = 2 ] && grep -q "^iso sha256 $(printf '%064d' 9) " <<<"$got" && grep -q '^tlania packages: ' <<<"$got" &&
    ok "br_install_provenance: the install's two lines" || bad "br_install_provenance: '$got'"
got=$(br_install_provenance "$t/none/summary.txt")
grep -q '^iso sha256 unknown' <<<"$got" && ok "br_install_provenance: no install summary: unknown" || bad "br unknown: '$got'"
grep -q 'br_install_provenance "\$src/summary.txt"' "$d/lab/backup-restore.sh" && grep -q 'br_install_provenance "\$dst/summary.txt"' "$d/lab/backup-restore.sh" &&
    ok "backup-restore.sh: both phases write the source's and the target's provenance" || bad "backup-restore.sh calls"

summary
