#!/bin/bash
# qemu_harness_test.sh: the local QEMU install harness of T17.5 without starting a guest.
#   bash tests/install/qemu_harness_test.sh
# 1. lab/qemu-iso-install.sh, lab/qemu-iso-stages.sh, lab/qemu-iso-attended.py and
#    iso/fetch-ovmf.sh print their usage with --help (exit 0);
# 2. qemu-iso-install.sh refuses an unknown stage, an unknown firmware, uefi-sb without the
#    OVMF_SB_DIR of iso/fetch-ovmf.sh and uefi without Debian's OVMF (OVMF_DIR or OVMF_SB_DIR,
#    never Arch's /usr/share/edk2/x64 by default: FX-28), each before any disk or QEMU process
#    is made; uefi takes Debian's file names from OVMF_SB_DIR or OVMF_DIR, and OVMF_CODE plus
#    OVMF_VARS select other files (a qemu-img stand-in that fails shows the firmware was accepted);
# 3. qemu-iso-stages.sh refuses an unknown stage and a missing --ssh-port;
# 4. the attended driver recognises the installer screens by their Spanish text: the required
#    questions, and the preseeded ones that must never be asked (no_mirror first of all);
# 5. lab/guest-online-sources.sh (run on the guest before the stages) disables only the
#    sources whose URIs point at Tlania (never the medium's pool, never Debian's sources whose
#    comments mention Tlania) and adds a Debian mirror only when no enabled one exists;
# 6. summary.txt flattens guest text with oneline() from qemu-iso-install.sh: a quote in it
#    ("This system doesn't support Secure Boot", mokutil on uefi) is kept whole (xargs cut it).
# 7. a suite log counts as failed on a "FAIL:"/"FAIL -" line or a FAIL=N>0 count, never on
#    a client's own "FAILURE(not-authorized)" printed by an expected refusal (the
#    battery's xmpp refusals turned rc=0 with FAIL=0 into "FAIL" in ISO round 3).
# 8. iso/lib/inventory-check.sh on the guest inventory (fixtures from ISO round 5 under
#    tests/install/fixtures/inventory): every installed name=version is in packages.tsv or in
#    netinst-packages.tsv (FX-91: the 7 round 5 lines outside packages.tsv, kernel 6.12.117,
#    krb5 +deb13u1 and installation-report, are the netinst's own), and every installed
#    package the pools carry is at a pool version (FX-90: round 5 fails on krb5 and
#    linux-image-amd64; the inventory after the fix passes); a version in neither list fails
#    naming it; an installed foreign-architecture row (":i386") at a pool or netinst version
#    fails, the pools and the netinst carry amd64 and all only (FX-94); a missing or empty
#    input, or one with only comments and blank lines, is an error (exit 2), never a pass;
# 9. qemu-iso-install.sh refuses, before any disk or QEMU process, an ISO without
#    packages.tsv and netinst-packages.tsv next to it (or in --inventory DIR) and runs the
#    inventory check on the saved dpkg-query.txt;
# 10. guest-checks.sh, pool section only (TLANIA_GUEST_CHECKS=pool, apt-get stub): PASS when an
#    apt simulation against the medium's pool sources alone finds nothing to upgrade, FAIL
#    naming the package when it finds one, FAIL without a pool source.
# Needs bash, python3. No root, no network, no KVM.
set -u
d=$(cd "$(dirname "$0")/../.." && pwd)
pass=0 failed=0
ok()  { pass=$((pass + 1)); echo "ok   - $*"; }
bad() { failed=$((failed + 1)); echo "FAIL - $*"; }
t=$(mktemp -d); trap 'rm -rf "$t"' EXIT

# 1. usage
for s in lab/qemu-iso-install.sh lab/qemu-iso-stages.sh iso/fetch-ovmf.sh; do
    if out=$(bash "$d/$s" --help 2>&1) && [ -n "$out" ]; then ok "$s --help"; else bad "$s --help"; fi
done
if python3 -B "$d/lab/qemu-iso-attended.py" --help | grep -q -- '--classify'; then ok "qemu-iso-attended.py --help"
else bad "qemu-iso-attended.py --help"; fi
if bash "$d/lab/qemu-iso-install.sh" --help | grep -q 'bios|uefi|uefi-sb'; then ok "install usage names uefi-sb"
else bad "install usage names uefi-sb"; fi

# 2. install refusals (fake run directory: the checks come before qemu-img and QEMU)
mkdir -m 700 "$t/run"; : > "$t/run/admin.pw"; : > "$t/run/id_ed25519"; : > "$t/run/answers.iso"; : > "$t/iso"
# the ISO's inventory lists next to it (build-iso.sh --out)
echo '# packages.tsv' > "$t/packages.tsv"; echo '# netinst-packages.tsv' > "$t/netinst-packages.tsv"
expect_refusal() { # LABEL PATTERN cmd...
    local l=$1 pat=$2 out rc; shift 2
    out=$("$@" 2>&1); rc=$?
    if [ "$rc" != 0 ] && grep -q -- "$pat" <<< "$out" && [ ! -e "$t/run/disk.qcow2" ]; then ok "$l"
    else bad "$l (rc $rc: $out)"; fi
}
expect_refusal "install: unknown stage" "unknown stage bogus" \
    bash "$d/lab/qemu-iso-install.sh" --run-dir "$t/run" --iso "$t/iso" --stages "checks bogus"
expect_refusal "install: unknown firmware" "bios|uefi|uefi-sb" \
    bash "$d/lab/qemu-iso-install.sh" --run-dir "$t/run" --iso "$t/iso" --firmware coreboot
expect_refusal "install: uefi-sb without OVMF_SB_DIR" "OVMF_SB_DIR" \
    env -u OVMF_SB_DIR bash "$d/lab/qemu-iso-install.sh" --run-dir "$t/run" --iso "$t/iso" --firmware uefi-sb
mkdir "$t/sb"; : > "$t/sb/OVMF_CODE_4M.secboot.fd"
expect_refusal "install: uefi-sb with an incomplete OVMF_SB_DIR" "OVMF_SB_DIR" \
    env OVMF_SB_DIR="$t/sb" bash "$d/lab/qemu-iso-install.sh" --run-dir "$t/run" --iso "$t/iso" --firmware uefi-sb

# uefi: Debian's OVMF by default, OVMF_CODE/OVMF_VARS override (FX-28)
expect_refusal "install: uefi without Debian's OVMF" "OVMF_DIR or OVMF_SB_DIR" \
    env -u OVMF_DIR -u OVMF_SB_DIR -u OVMF_CODE -u OVMF_VARS \
    bash "$d/lab/qemu-iso-install.sh" --run-dir "$t/run" --iso "$t/iso" --firmware uefi
mkdir "$t/arch"; : > "$t/arch/OVMF_CODE.4m.fd"; : > "$t/arch/OVMF_VARS.4m.fd"
expect_refusal "install: uefi refuses a directory with Arch's file names only" "OVMF_DIR or OVMF_SB_DIR" \
    env -u OVMF_SB_DIR -u OVMF_CODE -u OVMF_VARS OVMF_DIR="$t/arch" \
    bash "$d/lab/qemu-iso-install.sh" --run-dir "$t/run" --iso "$t/iso" --firmware uefi
mkdir "$t/bin" "$t/deb"; : > "$t/deb/OVMF_CODE_4M.fd"; : > "$t/deb/OVMF_VARS_4M.fd"
printf '#!/bin/sh\necho "qemu-img stand-in $*"\nexit 1\n' > "$t/bin/qemu-img"; chmod +x "$t/bin/qemu-img"
expect_accepted() { # LABEL env-assignments...: firmware accepted, stopped at the qemu-img stand-in
    local l=$1 out rc; shift
    out=$(env -u OVMF_DIR -u OVMF_SB_DIR -u OVMF_CODE -u OVMF_VARS PATH="$t/bin:$PATH" "$@" \
        bash "$d/lab/qemu-iso-install.sh" --run-dir "$t/run" --iso "$t/iso" --firmware uefi 2>&1); rc=$?
    if [ "$rc" != 0 ] && grep -q 'qemu-img stand-in create' <<< "$out" && ! grep -q OVMF <<< "$out"; then ok "$l"
    else bad "$l (rc $rc: $out)"; fi
}
expect_accepted "install: uefi takes Debian's OVMF from OVMF_SB_DIR (iso/fetch-ovmf.sh)" OVMF_SB_DIR="$t/deb"
expect_accepted "install: uefi takes Debian's OVMF from OVMF_DIR" OVMF_DIR="$t/deb"
expect_accepted "install: OVMF_CODE and OVMF_VARS override the files" \
    OVMF_CODE="$t/arch/OVMF_CODE.4m.fd" OVMF_VARS="$t/arch/OVMF_VARS.4m.fd"
if bash "$d/lab/qemu-iso-install.sh" --help | grep -q 'OVMF_CODE and OVMF_VARS'; then ok "install usage names the OVMF override"
else bad "install usage names the OVMF override"; fi

# 3. stages refusals
mkdir -p "$t/run/media"; : > "$t/run/root.pw"; : > "$t/run/media/firstboot.answers"
expect_refusal "stages: unknown stage" "unknown stage checks" \
    bash "$d/lab/qemu-iso-stages.sh" --run-dir "$t/run" --ssh-port 1 --stages "pages checks"
expect_refusal "stages: --ssh-port required" "ssh-port" \
    bash "$d/lab/qemu-iso-stages.sh" --run-dir "$t/run" --stages pages

# 4. attended screen rules (texts as the installer shows them, accents included)
classify() { printf '%s\n' "$2" > "$t/screen.txt"
    local got; got=$(python3 -B "$d/lab/qemu-iso-attended.py" --classify "$t/screen.txt")
    if [ "$got" = "$1" ]; then ok "screen -> $1"; else bad "screen -> $1 (got $got): $2"; fi; }
classify language 'Choose the language to be used for the installation process. Spanish - Español'
classify country 'Seleccionar la ubicación. Se utilizará la ubicación seleccionada para fijar su zona horaria. México'
classify keyboard 'Configurar el teclado. Mapa de teclado a usar: Latinoamericano'
classify hostname 'Por favor, introduzca el nombre de la máquina.'
classify root-password 'Configurar usuarios y contraseñas. Es necesario disponer de alguna cuenta con privilegios de superusuario administrativo.'
classify password-verify 'Por favor, introduzca de nuevo la misma contraseña de superusuario para verificar que la introdujo correctamente.'
classify user-fullname 'Se creará una cuenta de usuario para que la use en vez de la cuenta de superusuario en sus tareas que no sean administrativas.'
classify user-name 'Seleccione un nombre de usuario para la nueva cuenta.'
classify timezone 'Configurar el reloj. Seleccione su zona horaria: Centro <Continuar>'
classify partman-disk 'Particionado de discos. Seleccione el disco a particionar:'
classify partman-lvm-confirm 'Debe guardarse el esquema de particionado actual en el disco antes de poder configurar el gestor de volúmenes lógicos (LVM).'
classify forbidden:partman-method 'Si elige la partición guiada en un disco completo, se le preguntará qué disco desea utilizar. Método de particionado:'
classify partman-overview 'Finalizar el particionado y escribir los cambios en el disco'
classify partman-confirm '¿Desea escribir los cambios en los discos? <Sí> <No>'
classify finish 'Terminó la instalación. La instalación se ha completado.'
classify forbidden:no_mirror '¿Desea continuar sin una réplica en red?'
classify forbidden:popcon '¿Desea participar en la encuesta de uso de paquetes?'
classify forbidden:tasksel 'Selección de programas'
classify fb-password "Tlania (Screen 1 of 4) Please enter your new MariaDB root password:"
classify none 'Instalando el sistema base'

# 5. online sources before the stages (fixture = what the ISO install writes)
src=$t/src; mkdir "$src"
printf '%s\n' '# Debian sources of this Tlania system; Tlania packages come from tlania.sources.' 'Types: deb' \
    'URIs: http://deb.debian.org/debian' 'Suites: trixie trixie-updates' 'Components: main' > "$src/debian.sources"
printf '%s\n' '# Tlania package repository' 'Types: deb' 'URIs: https://tlaniapbx.github.io/debian' \
    'Suites: tlania-13-testing' 'Components: main' > "$src/tlania.sources"
printf '%s\n' 'Types: deb' 'URIs: file:/var/lib/tlania/pool/tlania' 'Suites: tlania-13-testing' > "$src/tlania-pool.sources"
out=$(bash "$d/lab/guest-online-sources.sh" "$src" 2>&1); rc=$?
if [ "$rc" = 0 ] && [ -e "$src/tlania.sources.disabled" ] && [ ! -e "$src/tlania.sources" ]; then ok "sources: online Tlania source disabled"
else bad "sources: online Tlania source disabled (rc $rc: $out)"; fi
if [ -e "$src/debian.sources" ] && [ -e "$src/tlania-pool.sources" ]; then ok "sources: Debian and the medium's pool kept"
else bad "sources: Debian and the medium's pool kept ($(cd "$src" && echo *))"; fi
if [ ! -e "$src/t175-debian.sources" ] && ! grep -q 'added' <<< "$out"; then ok "sources: no duplicate Debian mirror"
else bad "sources: no duplicate Debian mirror ($out)"; fi
if grep -qx "disabled $src/tlania.sources" <<< "$out" && [ "$(wc -l <<< "$out")" = 1 ]; then ok "sources: report names only the disabled file"
else bad "sources: report names only the disabled file ($out)"; fi
mv "$src/debian.sources" "$src/debian.sources.disabled"
out=$(bash "$d/lab/guest-online-sources.sh" "$src" 2>&1); rc=$?
if [ "$rc" = 0 ] && grep -q '^URIs: http://deb.debian.org/debian-security' "$src/t175-debian.sources" 2>/dev/null &&
    grep -qx "added $src/t175-debian.sources" <<< "$out"; then ok "sources: Debian mirror added when none is enabled"
else bad "sources: Debian mirror added when none is enabled (rc $rc: $out)"; fi

# 6. guest text in summary.txt
def=$(grep -E '^oneline\(\) ' "$d/lab/qemu-iso-install.sh")
printf '%s\n' "This system doesn't support Secure Boot" 64 > "$t/firmware.txt"
got=$(eval "$def"; oneline < "$t/firmware.txt" 2>&1)
if [ -n "$def" ] && [ "$got" = "This system doesn't support Secure Boot 64" ]; then ok "summary: guest text with a quote kept whole"
else bad "summary: guest text with a quote kept whole (got: $got)"; fi

# 7. suite failure lines
def=$(grep -E '^log_failed\(\) ' "$d/lab/qemu-iso-stages.sh")
[ -n "$def" ] || bad "lab/qemu-iso-stages.sh has no one-line log_failed()"
while IFS='|' read -r want text; do
    printf '%b\n' "$text" > "$t/suite.log"
    if (eval "$def"; log_failed "$t/suite.log"); then got=failed; else got=passed; fi
    if [ -n "$def" ] && [ "$got" = "$want" ]; then ok "suite log $want: $text"
    else bad "suite log $text: got $got, want $want"; fi
done <<'EOF7'
passed|PASS: a\nFAILURE(not-authorized)\nPASS: b\n== T6 RESULT: PASS=187 FAIL=0 SKIP=1
passed|RESUMEN: PASS=84 FAIL=0
failed|PASS: a\nFAIL: webmail (Webmail)
failed|FAIL - something
failed|FAIL
failed|RESUMEN: PASS=83 FAIL=1
failed|== T6 RESULT: PASS=185 FAIL=1 SKIP=1
EOF7

# 8. inventory rule (FX-91) and pool versions (FX-90)
fx=$d/tests/install/fixtures/inventory
inv() { bash "$d/iso/lib/inventory-check.sh" "$@" 2>&1; }
out=$(inv "$fx/round5-dpkg-query.txt" "$fx/packages.tsv" "$fx/netinst-packages.tsv"); rc=$?
if [ "$rc" = 1 ] && grep -q '^PASS: every installed name=version is in packages.tsv or netinst-packages.tsv (12 packages' <<< "$out"; then
    ok "inventory round 5: the 7 lines outside packages.tsv are the netinst's own (FX-91)"
else bad "inventory round 5: rule FX-91 (rc $rc: $out)"; fi
want='libgssapi-krb5-2=1.21.3-5+deb13u1 (pool 1.21.3-5+deb13u2) libk5crypto3=1.21.3-5+deb13u1 (pool 1.21.3-5+deb13u2) libkrb5-3=1.21.3-5+deb13u1 (pool 1.21.3-5+deb13u2) libkrb5support0=1.21.3-5+deb13u1 (pool 1.21.3-5+deb13u2) linux-image-amd64=6.12.117-1 (pool 6.12.118-1)'
if grep -qxF "FAIL: installed packages not at a pool version (FX-90): $want" <<< "$out" && grep -qx 'RESUMEN: PASS=1 FAIL=1' <<< "$out"; then
    ok "inventory round 5: krb5 +deb13u1 and linux-image-amd64 6.12.117 fail, not at the pool version (FX-90)"
else bad "inventory round 5: rule FX-90 (got: $out)"; fi
sed -e 's/1\.21\.3-5+deb13u1/1.21.3-5+deb13u2/' -e 's/^\(linux-image-amd64\t\)6\.12\.117-1/\16.12.118-1/' \
    "$fx/round5-dpkg-query.txt" > "$t/fixed.txt"
printf 'linux-image-6.12.118+deb13-amd64\t6.12.118-1\n' >> "$t/fixed.txt"
out=$(inv "$t/fixed.txt" "$fx/packages.tsv" "$fx/netinst-packages.tsv"); rc=$?
if [ "$rc" = 0 ] && grep -qx 'RESUMEN: PASS=2 FAIL=0' <<< "$out"; then
    ok "inventory after the fix (krb5 +deb13u2, kernel 6.12.118 next to the netinst's 6.12.117) passes"
else bad "inventory after the fix (rc $rc: $out)"; fi
grep -v '^installation-report' "$fx/netinst-packages.tsv" > "$t/net-noir.tsv"
printf 'tlania-extra\t9.9\n' >> "$t/fixed.txt"
out=$(inv "$t/fixed.txt" "$fx/packages.tsv" "$t/net-noir.tsv"); rc=$?
if [ "$rc" = 1 ] && grep -qxF 'FAIL: installed name=version in neither packages.tsv nor netinst-packages.tsv (FX-91): installation-report=2.97 tlania-extra=9.9' <<< "$out"; then
    ok "inventory: a name=version in neither list fails naming it"
else bad "inventory: outlier named (rc $rc: $out)"; fi
grep -v '^tlania-extra' "$t/fixed.txt" > "$t/i386.txt"
printf 'libc6:i386\t2.41-12+deb13u5\nlibkrb5-3:i386\t1.21.3-5+deb13u2\n' >> "$t/i386.txt"
out=$(inv "$t/i386.txt" "$fx/packages.tsv" "$fx/netinst-packages.tsv"); rc=$?
if [ "$rc" = 1 ] && grep -qxF 'FAIL: installed name=version in neither packages.tsv nor netinst-packages.tsv (FX-91): libc6:i386=2.41-12+deb13u5 libkrb5-3:i386=1.21.3-5+deb13u2' <<< "$out"; then
    ok "inventory: an :i386 row at the amd64 pool/netinst version fails naming it (no i386 build on the medium)"
else bad "inventory: :i386 row (rc $rc: $out)"; fi
printf '# only comments\n\n   \n\t\n' > "$t/blank.tsv"
for args in "$t/fixed.txt $fx/packages.tsv $t/none.tsv" "$t/empty $fx/packages.tsv $fx/netinst-packages.tsv" \
            "$t/fixed.txt $t/run/admin.pw $fx/netinst-packages.tsv" "$t/fixed.txt $t/blank.tsv $fx/netinst-packages.tsv" \
            "$t/fixed.txt $fx/packages.tsv $t/blank.tsv" "$t/blank.tsv $fx/packages.tsv $fx/netinst-packages.tsv"; do
    : > "$t/empty"
    # shellcheck disable=SC2086 # three paths without spaces
    out=$(inv $args); rc=$?
    if [ "$rc" = 2 ] && ! grep -q '^RESUMEN' <<< "$out"; then ok "inventory: missing or empty input is an error ($(basename "${args%% *}") ...)"
    else bad "inventory: missing or empty input (rc $rc: $out)"; fi
done

# 9. harness: inventory lists required before the install, check run on dpkg-query.txt (the
#    failing qemu-img stand-in first in PATH: never a real disk or QEMU, even when RED)
mkdir "$t/bare"; : > "$t/bare/x.iso"
expect_refusal "install: an ISO without packages.tsv/netinst-packages.tsv next to it" "netinst-packages.tsv" \
    env PATH="$t/bin:$PATH" bash "$d/lab/qemu-iso-install.sh" --run-dir "$t/run" --iso "$t/bare/x.iso" --firmware bios
expect_refusal "install: --inventory DIR without the lists" "netinst-packages.tsv" \
    env PATH="$t/bin:$PATH" bash "$d/lab/qemu-iso-install.sh" --run-dir "$t/run" --iso "$t/iso" --firmware bios --inventory "$t/bare"
out=$(env PATH="$t/bin:$PATH" bash "$d/lab/qemu-iso-install.sh" --run-dir "$t/run" --iso "$t/bare/x.iso" \
    --firmware bios --inventory "$t" 2>&1); rc=$?
if [ "$rc" != 0 ] && grep -q 'qemu-img stand-in create' <<< "$out"; then ok "install: --inventory DIR with the lists is accepted"
else bad "install: --inventory DIR accepted (rc $rc: $out)"; fi
# shellcheck disable=SC2016 # the harness's own text, $run unexpanded
if grep -qE 'inventory-check\.sh"? "\$run/dpkg-query\.txt"' "$d/lab/qemu-iso-install.sh"; then ok "install: inventory-check.sh runs on dpkg-query.txt"
else bad "install: inventory-check.sh runs on dpkg-query.txt"; fi

# 10. guest-checks.sh pool section (FX-90)
gr=$t/guest; mkdir -p "$gr/etc/apt/sources.list.d" "$t/gbin"
printf '%s\n' '#deb cdrom:[Debian GNU/Linux 13.8.0]/ trixie main' \
    'deb file:/var/lib/tlania/pool/tlania tlania-13-testing main' \
    'deb file:/var/lib/tlania/pool/debian trixie-tlania-iso main' > "$gr/etc/apt/sources.list"
cat > "$t/gbin/apt-get" <<'EOF'
#!/bin/sh
# records the sources it was given; "-s dist-upgrade" prints $GUEST_SIM
for a; do case $a in Dir::Etc::SourceList=*) cp "${a#*=}" "$TLANIA_GUEST_ROOT/used.list" ;; esac; done
case " $* " in *" -s dist-upgrade "*) cat "$GUEST_SIM" ;; esac
exit 0
EOF
chmod 755 "$t/gbin/apt-get"
gc() { env PATH="$t/gbin:$PATH" TLANIA_GUEST_CHECKS=pool TLANIA_GUEST_ROOT="$gr" GUEST_SIM="$1" \
    bash "$d/iso/lib/guest-checks.sh" /dev/null 2>&1; }
: > "$t/sim0"
out=$(gc "$t/sim0"); rc=$?
if [ "$rc" = 0 ] && grep -q '^PASS: nothing installed is older than the medium' <<< "$out" &&
    [ "$(cat "$gr/used.list" 2>/dev/null)" = "$(grep '^deb file:' "$gr/etc/apt/sources.list")" ]; then
    ok "guest pool check: the pool sources alone, nothing to upgrade -> PASS"
else bad "guest pool check: PASS case (rc $rc: $out)"; fi
printf 'Inst libkrb5-3 [1.21.3-5+deb13u1] (1.21.3-5+deb13u2 Tlania-ISO-Debian:trixie-tlania-iso [amd64])\n' > "$t/sim1"
out=$(gc "$t/sim1"); rc=$?
if [ "$rc" != 0 ] && grep -q '^FAIL: .*older than the medium.*libkrb5-3' <<< "$out"; then ok "guest pool check: an upgradable package fails, named"
else bad "guest pool check: FAIL case (rc $rc: $out)"; fi
: > "$gr/etc/apt/sources.list"
out=$(gc "$t/sim0"); rc=$?
if [ "$rc" != 0 ] && grep -q '^FAIL: .*pool' <<< "$out"; then ok "guest pool check: no pool source fails"
else bad "guest pool check: no pool source (rc $rc: $out)"; fi

echo "RESUMEN: PASS=$pass FAIL=$failed"
[ "$failed" = 0 ]
