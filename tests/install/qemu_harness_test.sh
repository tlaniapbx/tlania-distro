#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# qemu_harness_test.sh: el arnés local de instalación QEMU sin iniciar un invitado.
#   bash tests/install/qemu_harness_test.sh
# 1. lab/qemu-iso-install.sh, lab/qemu-iso-stages.sh, lab/qemu-iso-attended.py e
#    iso/fetch-ovmf.sh imprimen su uso con --help (exit 0);
# 2. qemu-iso-install.sh rechaza una etapa desconocida, un firmware desconocido, uefi-sb sin el
#    OVMF_SB_DIR de iso/fetch-ovmf.sh y uefi sin el OVMF de Debian (OVMF_DIR o OVMF_SB_DIR,
#    nunca el /usr/share/edk2/x64 de Arch por omisión), todo antes de crear algún disco o proceso QEMU;
#    uefi toma los nombres de archivo de Debian de OVMF_SB_DIR o OVMF_DIR, y OVMF_CODE más
#    OVMF_VARS seleccionan otros archivos (un sustituto de qemu-img que falla muestra que el firmware se aceptó);
# 3. qemu-iso-stages.sh rechaza una etapa desconocida y un --ssh-port faltante;
# 4. el controlador atendido reconoce las pantallas del instalador por su texto en español: las
#    preguntas requeridas, y las preconfiguradas que nunca deben preguntarse (no_mirror ante todo);
# 5. lab/guest-online-sources.sh (se ejecuta en el invitado antes de las etapas) deshabilita solo las
#    fuentes cuyos URI apuntan a Tlania (nunca el pool del medio, nunca las fuentes de Debian cuyos
#    comentarios mencionan Tlania) y agrega un espejo de Debian solo cuando no existe uno habilitado;
# 6. summary.txt aplana el texto del invitado con oneline() de qemu-iso-install.sh: una comilla en él
#    ("This system doesn't support Secure Boot", mokutil en uefi) se conserva completa (xargs la cortaba).
# 7. un registro de suite cuenta como fallido con una línea "FAIL:"/"FAIL -" o un conteo FAIL=N>0, nunca por
#    el "FAILURE(not-authorized)" propio de un cliente que imprime un rechazo esperado (los
#    rechazos xmpp de la batería convertían rc=0 con FAIL=0 en "FAIL" en la ronda 3 de la ISO).
# 8. iso/lib/inventory-check.sh sobre el inventario del invitado (fixtures de la ronda 5 de la ISO bajo
#    tests/install/fixtures/inventory): todo name=version instalado está en packages.tsv o en
#    netinst-packages.tsv (las 7 líneas de la ronda 5 fuera de packages.tsv, kernel 6.12.117,
#    krb5 +deb13u1 e installation-report, son propias de la netinst), y todo paquete
#    instalado que llevan los pools está en una versión del pool (la ronda 5 falla en krb5 y
#    linux-image-amd64; el inventario tras la corrección pasa); una versión en ninguna lista falla
#    nombrándola; una fila instalada de arquitectura foránea (":i386") en una versión del pool o la netinst
#    falla, los pools y la netinst llevan solo amd64 y all; una
#    entrada faltante o vacía, o con solo comentarios y líneas en blanco, es un error (exit 2), nunca un pase;
# 9. qemu-iso-install.sh rechaza, antes de cualquier disco o proceso QEMU, una ISO sin
#    packages.tsv y netinst-packages.tsv junto a ella (o en --inventory DIR) y ejecuta la
#    verificación de inventario sobre el dpkg-query.txt guardado;
# 10. guest-checks.sh, solo la sección de pool (TLANIA_GUEST_CHECKS=pool, sustituto de apt-get): PASS cuando una
#    simulación de apt contra las fuentes del pool del medio solamente no encuentra nada que actualizar, FAIL
#    nombrando el paquete cuando encuentra uno, FAIL sin fuente de pool.
# 11. F8 con sustitutos de qemu-img y qemu-system-x86_64 al inicio del PATH (nunca un
#    disco o invitado real; el QEMU sustituto falla todo arranque de disco tras la instalación): el
#    texto serial del firmware ("Unexpected return from initial read: Device Error", "Failed to load image
#    \EFI\BOOT\grubx64.efi", "BdsDxe: No bootable option") o un disco no escrito dentro de
#    --f8-window termina ese intento de inmediato y lo reintenta (--f8-retries, por omisión 2); tras el
#    último la ejecución falla con exit 3, "F8: firmware could not read the installer from the
#    DVD" y "result RED" clasificado como arnés/firmware en summary.txt; F8 y luego un arranque normal
#    instala; un arranque normal nunca se reintenta; un disco escrito que se estanca es un simple
#    timeout de instalación (exit 1), nunca F8.
# 12. --cdrom-bus, con los mismos sustitutos que registran los argumentos de QEMU: el
#    valor por omisión (y ahci) conecta la ISO y el disco de respuestas como ide-cd en ide.0/ide.1 sin
#    controlador virtio-scsi; scsi conecta ambos en un controlador virtio-scsi-pci como scsi-cd
#    (ISO scsi-id 0 con bootindex 0, disco de respuestas scsi-id 1) y sin ide-cd; summary.txt nombra un
#    bus no predeterminado; un bus desconocido se rechaza antes de cualquier disco o proceso QEMU; ahci conserva
#    "-boot order=dc", scsi ordena el arranque solo con bootindex (sin -boot: QEMU indica no
#    combinarlos).
# 13. --f8-window menor de 60 s (0, 59) se rechaza antes de cualquier disco o proceso QEMU (los sustitutos
#    de arriba bajan ese mínimo con QEMU_ISO_F8_MIN=1); SIGTERM al arnés durante un
#    intento de instalación detiene el QEMU sustituto (ningún pid registrado queda vivo), sale con 143, conserva
#    disk.qcow2 y registra install-interrupted en timings.txt.
# Necesita bash, python3. Sin root, sin red, sin KVM.
set -u
d=$(cd "$(dirname "$0")/../.." && pwd)
pass=0 failed=0
ok()  { pass=$((pass + 1)); echo "ok   - $*"; }
bad() { failed=$((failed + 1)); echo "FAIL - $*"; }
t=$(mktemp -d); trap 'rm -rf "$t"' EXIT

# 1. uso
for s in lab/qemu-iso-install.sh lab/qemu-iso-stages.sh iso/fetch-ovmf.sh; do
    if out=$(bash "$d/$s" --help 2>&1) && [ -n "$out" ]; then ok "$s --help"; else bad "$s --help"; fi
done
if python3 -B "$d/lab/qemu-iso-attended.py" --help | grep -q -- '--classify'; then ok "qemu-iso-attended.py --help"
else bad "qemu-iso-attended.py --help"; fi
if bash "$d/lab/qemu-iso-install.sh" --help | grep -q 'bios|uefi|uefi-sb'; then ok "install usage names uefi-sb"
else bad "install usage names uefi-sb"; fi

# 2. rechazos de instalación (directorio de ejecución falso: las verificaciones van antes de qemu-img y QEMU)
mkdir -m 700 "$t/run"; : > "$t/run/admin.pw"; : > "$t/run/id_ed25519"; : > "$t/run/answers.iso"; : > "$t/iso"
# las listas de inventario de la ISO junto a ella (build-iso.sh --out)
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

# uefi: el OVMF de Debian por omisión, OVMF_CODE/OVMF_VARS lo sobrescriben
expect_refusal "install: uefi without Debian's OVMF" "OVMF_DIR or OVMF_SB_DIR" \
    env -u OVMF_DIR -u OVMF_SB_DIR -u OVMF_CODE -u OVMF_VARS \
    bash "$d/lab/qemu-iso-install.sh" --run-dir "$t/run" --iso "$t/iso" --firmware uefi
mkdir "$t/arch"; : > "$t/arch/OVMF_CODE.4m.fd"; : > "$t/arch/OVMF_VARS.4m.fd"
expect_refusal "install: uefi refuses a directory with Arch's file names only" "OVMF_DIR or OVMF_SB_DIR" \
    env -u OVMF_SB_DIR -u OVMF_CODE -u OVMF_VARS OVMF_DIR="$t/arch" \
    bash "$d/lab/qemu-iso-install.sh" --run-dir "$t/run" --iso "$t/iso" --firmware uefi
mkdir "$t/bin" "$t/deb"; : > "$t/deb/OVMF_CODE_4M.fd"; : > "$t/deb/OVMF_VARS_4M.fd"
printf '#!/bin/sh\necho "qemu-img stand-in $*"\nexit 1\n' > "$t/bin/qemu-img"; chmod +x "$t/bin/qemu-img"
expect_accepted() { # LABEL env-assignments...: firmware aceptado, detenido en el sustituto de qemu-img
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
if bash "$d/lab/qemu-iso-install.sh" --help | grep -q 'OVMF_CODE y OVMF_VARS'; then ok "install usage names the OVMF override"
else bad "install usage names the OVMF override"; fi

# 3. rechazos de etapas
mkdir -p "$t/run/media"; : > "$t/run/root.pw"; : > "$t/run/media/firstboot.answers"
expect_refusal "stages: unknown stage" "unknown stage checks" \
    bash "$d/lab/qemu-iso-stages.sh" --run-dir "$t/run" --ssh-port 1 --stages "pages checks"
expect_refusal "stages: --ssh-port required" "ssh-port" \
    bash "$d/lab/qemu-iso-stages.sh" --run-dir "$t/run" --stages pages

# 4. reglas de pantalla atendida (textos como los muestra el instalador, acentos incluidos)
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
# reinstalar en un disco usado: el instalador pregunta primero si eliminar el LVM anterior (por omisión No)
classify partman-lvm-remove 'El dispositivo que ha seleccionado contiene los siguientes volúmenes lógicos LVM, grupos de volúmenes y volúmenes físicos que se van a eliminar: Volumen/es lógico/s a eliminar: root, swap_1. ¿Eliminar todos los datos de los volúmenes lógicos? <Retroceder> <Sí> <No>'
classify partman-lvm-confirm 'Debe guardarse el esquema de particionado actual en el disco antes de poder configurar el gestor de volúmenes lógicos (LVM).'
classify forbidden:partman-method 'Si elige la partición guiada en un disco completo, se le preguntará qué disco desea utilizar. Método de particionado:'
classify partman-overview 'Finalizar el particionado y escribir los cambios en el disco'
classify partman-confirm '¿Desea escribir los cambios en los discos? <Sí> <No>'
classify finish 'Terminó la instalación. La instalación se ha completado.'
classify forbidden:no_mirror '¿Desea continuar sin una réplica en red?'
classify forbidden:popcon '¿Desea participar en la encuesta de uso de paquetes?'
classify forbidden:popcon 'Configurando popularity-contest. ¿Desea participar en la encuesta sobre el uso de los paquetes? <Sí> <No>'
# un indicador de progreso que nombra el paquete no es la pregunta (ejecución atendida de la ronda 6, 296 s)
classify none 'Seleccionar e instalar programas 14% Configurando popularity-contest (amd64)'
classify forbidden:tasksel 'Selección de programas'
# BIOS (SeaBIOS) sin grub-installer/bootdev: grub-pc pide el dispositivo (Proxmox, 2026-12-04)
classify forbidden:grub-bootdev 'Configuración de grub-pc. Dispositivo donde instalar el cargador de arranque: Introducir el dispositivo manualmente /dev/sda (scsi-0QEMU_QEMU_HARDDISK_drive-scsi0)'
classify fb-language 'Tlania Select PBX language: ( ) English (*) Spanish ( ) Portuguese(BR) ( ) French ( ) Persian <Aceptar > <Cancelar>'
# la verificación de inicio de sesión web no debe depender del idioma de la interfaz (inglés antes del diálogo de idioma, español después)
if grep -qF "re.search(r'logout'" "$d/lab/qemu-iso-attended.py" && grep -q 're.I) is not None' "$d/lab/qemu-iso-attended.py"; then
    ok "web login marker is case insensitive"
else
    bad "web login marker is case insensitive"
fi
classify fb-password "Tlania (Screen 1 of 4) Please enter your new MariaDB root password:"
classify none 'Instalando el sistema base'

# 5. fuentes en línea antes de las etapas (fixture = lo que escribe la instalación de la ISO)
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

# 6. texto del invitado en summary.txt
def=$(grep -E '^oneline\(\) ' "$d/lab/qemu-iso-install.sh")
printf '%s\n' "This system doesn't support Secure Boot" 64 > "$t/firmware.txt"
got=$(eval "$def"; oneline < "$t/firmware.txt" 2>&1)
if [ -n "$def" ] && [ "$got" = "This system doesn't support Secure Boot 64" ]; then ok "summary: guest text with a quote kept whole"
else bad "summary: guest text with a quote kept whole (got: $got)"; fi

# 7. líneas de fallo de suite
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

# 8. regla de inventario y versiones del pool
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

# 9. arnés: listas de inventario requeridas antes de la instalación, verificación ejecutada sobre dpkg-query.txt (el
#    sustituto de qemu-img que falla va primero en el PATH: nunca un disco o QEMU reales, aun en RED)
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

# 10. sección de pool de guest-checks.sh
gr=$t/guest; mkdir -p "$gr/etc/apt/sources.list.d" "$t/gbin"
printf '%s\n' '#deb cdrom:[Debian GNU/Linux 13.8.0]/ trixie main' \
    'deb file:/var/lib/tlania/pool/tlania tlania-13-testing main' \
    'deb file:/var/lib/tlania/pool/debian trixie-tlania-iso main' > "$gr/etc/apt/sources.list"
cat > "$t/gbin/apt-get" <<'EOF'
#!/bin/sh
# registra las fuentes recibidas; "-s dist-upgrade" imprime $GUEST_SIM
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
# invitado netinstall: sin fuente de pool, una fuente netinstall de Tlania -> se verifican las fuentes habilitadas
printf 'deb http://deb.debian.org/debian trixie main\n' > "$gr/etc/apt/sources.list"
: > "$gr/etc/apt/sources.list.d/tlania-netinstall.sources"
out=$(gc "$t/sim0"); rc=$?
if [ "$rc" = 0 ] && grep -q '^PASS: nothing installed is older than the enabled APT sources (netinstall' <<< "$out"; then
    ok "guest pool check: netinstall guest checked against its enabled sources -> PASS"
else bad "guest pool check: netinstall PASS case (rc $rc: $out)"; fi
out=$(gc "$t/sim1"); rc=$?
if [ "$rc" != 0 ] && grep -q '^FAIL: .*older than the enabled APT sources.*libkrb5-3' <<< "$out"; then ok "guest pool check: netinstall guest, an upgradable package fails"
else bad "guest pool check: netinstall FAIL case (rc $rc: $out)"; fi
rm -f "$gr/etc/apt/sources.list.d/tlania-netinstall.sources"

# 11. detección y reintentos de F8; solo sustitutos, QEMU_ISO_POLL=1 para sondeos de un segundo
fb=$t/f8bin; mkdir "$fb"
cat > "$fb/qemu-img" <<'EOF'
#!/bin/sh
# create -q -f qcow2 FILE SIZE: un archivo pequeño sustituye al qcow2 vacío
[ "$1" = create ] || exit 1
f="" prev=""
for a; do f=$prev; prev=$a; done
printf 'QFI\373' > "$f"
EOF
cat > "$fb/qemu-system-x86_64" <<'EOF'
#!/bin/bash
# intentos de instalación contados en $FAKE_COUNT, el modo de cada uno de $FAKE_MODES ("f8 normal" ...);
# todo arranque -daemonize (tras la instalación) falla: el arnés se detiene ahí
serial="" disk=""
for a; do
    case $a in -daemonize) echo "qemu stand-in: no disk boot" >&2; exit 1 ;;
               file:*) serial=${a#file:} ;;
               file=*disk.qcow2,*) disk=${a#file=}; disk=${disk%%,*} ;; esac
done
# los pids de los intentos de instalación (exec los conserva), para la prueba de interrupción
[ -z "${FAKE_PIDS:-}" ] || echo "$$" >> "$FAKE_PIDS"
# los argumentos de la llamada de instalación, uno por línea (el arranque de disco -daemonize terminó arriba)
[ -z "${FAKE_ARGS:-}" ] || printf '%s\n' "$@" > "$FAKE_ARGS"
n=$(($(cat "$FAKE_COUNT" 2>/dev/null || echo 0) + 1)); echo "$n" > "$FAKE_COUNT"
read -ra modes <<< "$FAKE_MODES"; mode=${modes[n - 1]:-${modes[-1]}}
bds='BdsDxe: starting Boot0001 "UEFI QEMU DVD-ROM QM00001 " from PciRoot(0x0)/Pci(0x1F,0x2)/Sata(0x0,0xFFFF,0x0)'
case $mode in
    f8) printf '%s\r\n' "$bds" 'Unexpected return from initial read: Device Error, buffersize 0' \
            'Failed to load image \EFI\BOOT\grubx64.efi: Device Error' 'start_image() returned Device Error' \
            'BdsDxe: No bootable option or device was found.' \
            'BdsDxe: Press any key to enter the Boot Manager Menu.' > "$serial"
        exec sleep 120 > /dev/null 2>&1 ;;
    nobootable) printf '%s\r\n' 'BdsDxe: No bootable option or device was found.' > "$serial"
        exec sleep 120 > /dev/null 2>&1 ;;
    silent) : > "$serial"; exec sleep 120 > /dev/null 2>&1 ;;
    stall) printf '%s\r\n' "$bds" 'Loading bootloader...' > "$serial"; head -c 4096 /dev/zero >> "$disk"
        exec sleep 120 > /dev/null 2>&1 ;;
    f8written) printf '%s\r\n' "$bds" 'Unexpected return from initial read: Device Error, buffersize 0' \
            'Loading bootloader...' > "$serial"; head -c 4096 /dev/zero >> "$disk"; sleep 2
        printf '\rTLANIA-LATE-DONE packages=940\r\n' >> "$serial"; exit 0 ;;
    normal) printf '%s\r\n' "$bds" 'Loading bootloader...' > "$serial"
        sleep 2; head -c 4096 /dev/zero >> "$disk"
        printf '\rTLANIA-LATE-DONE packages=940\r\n' >> "$serial"; exit 0 ;;
esac
EOF
chmod +x "$fb/qemu-img" "$fb/qemu-system-x86_64"
f8run() { # NAME MODES [harness options...]: una instalación bios en $t/f8-NAME con los sustitutos
    local n=$1 modes=$2; shift 2
    rm -rf "$t/f8-$n"; mkdir -m 700 "$t/f8-$n"
    cp "$t/run/admin.pw" "$t/run/id_ed25519" "$t/run/answers.iso" "$t/f8-$n/"
    # salida a un archivo, no a una tubería: un sustituto que queda en ejecución no debe retener la prueba
    (cd "$t" && env PATH="$fb:$PATH" QEMU_ISO_POLL=1 QEMU_ISO_F8_MIN=1 FAKE_MODES="$modes" FAKE_COUNT="$t/f8-$n.count" \
        timeout 45 bash "$d/lab/qemu-iso-install.sh" --run-dir "$t/f8-$n" --iso "$t/iso" --firmware bios \
        --ssh-port 1 --firstboot-timeout 1 --install-timeout 50 "$@" > "$t/f8-$n.out" 2>&1); rc=$?
    out=$(cat "$t/f8-$n.out")
    count=$(cat "$t/f8-$n.count" 2>/dev/null || echo 0)
}
f8msg='F8: firmware could not read the installer from the DVD'
start=$(date +%s)
f8run all f8
el=$(($(date +%s) - start))
if [ "$rc" = 3 ] && [ "$count" = 3 ] && grep -qF "$f8msg" <<< "$out" && [ "$el" -lt 60 ] &&
    grep -qF "$f8msg (3 attempts" "$t/f8-all/summary.txt" 2>/dev/null &&
    grep -qx 'failure class: harness/firmware (F8), not a product failure' "$t/f8-all/summary.txt" &&
    grep -qx 'result RED' "$t/f8-all/summary.txt" && [ "$(grep -c '^.* install-f8 ' "$t/f8-all/timings.txt")" = 3 ] &&
    grep -q 'initial read: Device Error' "$t/f8-all/serial-install-f8-1.log" &&
    [ -e "$t/f8-all/serial-install-f8-3.log" ]; then
    ok "F8 on every attempt: each ended early (${el}s), 2 retries by default, exit 3, summary classes it harness/firmware"
else bad "F8 on every attempt (rc $rc, attempts $count, ${el}s: $out)"; fi
f8run one f8 --f8-retries 0
if [ "$rc" = 3 ] && [ "$count" = 1 ] && grep -qF "$f8msg (1 attempt" "$t/f8-one/summary.txt" 2>/dev/null; then
    ok "F8: --f8-retries 0 fails after one attempt"
else bad "F8: --f8-retries 0 (rc $rc, attempts $count: $out)"; fi
f8run nb nobootable --f8-retries 1
if [ "$rc" = 3 ] && [ "$count" = 2 ] && grep -qF "$f8msg" <<< "$out"; then ok "F8: the boot-manager fallback (No bootable option) alone is F8"
else bad "F8: No bootable option (rc $rc, attempts $count: $out)"; fi
f8run silent silent --f8-retries 1 --f8-window 3
if [ "$rc" = 3 ] && [ "$count" = 2 ] && grep -q 'disk not written' "$t/f8-silent/timings.txt" 2>/dev/null; then
    ok "F8: a disk not written within --f8-window is F8 (no serial text needed)"
else bad "F8: disk not written (rc $rc, attempts $count: $out)"; fi
f8run retry "f8 normal"
if [ "$count" = 2 ] && grep -q 'install-end' "$t/f8-retry/timings.txt" 2>/dev/null &&
    grep -q 'install powered off: TLANIA-LATE-DONE' <<< "$out" && ! grep -qF "$f8msg" <<< "$out" &&
    [ "$(grep -c ' install-f8 ' "$t/f8-retry/timings.txt")" = 1 ]; then
    ok "F8 then a normal boot: the retry installs (stopped later at the stand-in disk boot)"
else bad "F8 then a normal boot (rc $rc, attempts $count: $out)"; fi
f8run normal normal
if [ "$count" = 1 ] && grep -q 'install powered off: TLANIA-LATE-DONE' <<< "$out" &&
    ! grep -q 'install-f8' "$t/f8-normal/timings.txt" && [ ! -e "$t/f8-normal/serial-install-f8-1.log" ]; then
    ok "normal boot: installed on the first attempt, no F8"
else bad "normal boot (rc $rc, attempts $count: $out)"; fi
f8run written f8written
if [ "$count" = 1 ] && grep -q 'install powered off: TLANIA-LATE-DONE' <<< "$out" &&
    ! grep -q 'install-f8' "$t/f8-written/timings.txt"; then
    ok "F8 text on serial but the disk is written: the install goes on, no retry (verifier B2)"
else bad "F8 text with a written disk (rc $rc, attempts $count: $out)"; fi
f8run stall stall --f8-window 2 --install-timeout 5
if [ "$rc" = 1 ] && [ "$count" = 1 ] && grep -q 'install did not power off cleanly' <<< "$out" &&
    ! grep -qF "$f8msg" <<< "$out" && ! grep -q 'install-f8' "$t/f8-stall/timings.txt"; then
    ok "a written disk that stalls is an install timeout (product), never F8"
else bad "stall (rc $rc, attempts $count: $out)"; fi
if bash "$d/lab/qemu-iso-install.sh" --help | grep -q -- '--f8-retries'; then ok "install usage names --f8-retries"
else bad "install usage names --f8-retries"; fi
expect_refusal "install: --f8-retries must be a number" "f8-retries" \
    bash "$d/lab/qemu-iso-install.sh" --run-dir "$t/run" --iso "$t/iso" --f8-retries x


# 12. --cdrom-bus: argumentos de instalación de QEMU (FAKE_ARGS, uno por línea)
busrun() { # NAME [harness options...]: una instalación normal, sus argumentos de QEMU en $t/bus-NAME.args
    local n=$1; shift
    FAKE_ARGS="$t/bus-$n.args"; export FAKE_ARGS
    f8run "bus-$n" normal "$@"
    unset FAKE_ARGS
    args=$(cat "$t/bus-$n.args" 2>/dev/null)
}
ahci_want=$(printf '%s\n' -nic none -boot order=dc -drive "if=none,id=cd0,media=cdrom,readonly=on,file=$t/iso")
ahci_want2=$(printf '%s\n' -device ide-cd,drive=cd0,bus=ide.0 -device ide-cd,drive=cd1,bus=ide.1)
v=ahci
busrun "$v" --cdrom-bus ahci
if [ "$count" = 1 ] && grep -qF -- "$ahci_want" <<< "$args" && grep -qF -- "$ahci_want2" <<< "$args" &&
    ! grep -q 'scsi' <<< "$args" &&
    grep -qx "if=none,id=cd0,media=cdrom,readonly=on,file=$t/iso" <<< "$args" &&
    grep -qx "if=none,id=cd1,media=cdrom,readonly=on,file=$t/f8-bus-$v/answers.iso" <<< "$args" &&
    grep -q 'install powered off: TLANIA-LATE-DONE' <<< "$out" && grep -q 'cdrom bus ahci' <<< "$out"; then
    ok "--cdrom-bus $v: -boot order=dc, ISO and answers disc as ide-cd on ide.0/ide.1, no virtio-scsi"
else bad "--cdrom-bus $v (rc $rc, attempts $count: $args $out)"; fi
busrun scsi
scsi_want=$(printf '%s\n' -device virtio-scsi-pci,id=scsi0 -device scsi-cd,bus=scsi0.0,scsi-id=0,lun=0,drive=cd0,bootindex=0 \
    -device scsi-cd,bus=scsi0.0,scsi-id=1,lun=0,drive=cd1)
if [ "$count" = 1 ] && grep -qF -- "$scsi_want" <<< "$args" && ! grep -q 'ide-cd' <<< "$args" &&
    ! grep -qx -- '-boot' <<< "$args" && ! grep -q 'order=' <<< "$args" &&
    grep -qx "if=none,id=cd0,media=cdrom,readonly=on,file=$t/iso" <<< "$args" &&
    grep -qx "if=none,id=cd1,media=cdrom,readonly=on,file=$t/f8-bus-scsi/answers.iso" <<< "$args" &&
    grep -q 'install powered off: TLANIA-LATE-DONE' <<< "$out" && grep -q 'cdrom bus scsi' <<< "$out"; then
    ok "default bus (scsi): ISO (scsi-id 0, bootindex 0) and answers disc (scsi-id 1) on one virtio-scsi controller, no -boot order"
else bad "--cdrom-bus scsi (rc $rc, attempts $count: $args $out)"; fi
f8run scsif8 f8 --cdrom-bus scsi --f8-retries 0
if [ "$rc" = 3 ] && grep -qx 'local qemu firmware bios cpu host' "$t/f8-scsif8/summary.txt" 2>/dev/null; then
    ok "--cdrom-bus scsi: F8 detection unchanged, summary.txt names the bus"
else bad "--cdrom-bus scsi F8 summary (rc $rc: $out)"; fi
expect_refusal "install: unknown --cdrom-bus" "cdrom-bus ahci|scsi" \
    bash "$d/lab/qemu-iso-install.sh" --run-dir "$t/run" --iso "$t/iso" --cdrom-bus sata
if bash "$d/lab/qemu-iso-install.sh" --help | grep -q -- '--cdrom-bus ahci|scsi'; then ok "install usage names --cdrom-bus"
else bad "install usage names --cdrom-bus"; fi

# 13. mínimo de --f8-window; SIGTERM durante un intento de instalación
for w in 0 59; do
    expect_refusal "install: --f8-window $w refused (at least 60)" "f8-window S must be at least 60" \
        env -u QEMU_ISO_F8_MIN bash "$d/lab/qemu-iso-install.sh" --run-dir "$t/run" --iso "$t/iso" --f8-window "$w"
done
rm -rf "$t/f8-term"; mkdir -m 700 "$t/f8-term"; : > "$t/term.pids"
cp "$t/run/admin.pw" "$t/run/id_ed25519" "$t/run/answers.iso" "$t/f8-term/"
(cd "$t" && exec env PATH="$fb:$PATH" QEMU_ISO_POLL=1 FAKE_MODES=silent FAKE_COUNT="$t/f8-term.count" \
    FAKE_PIDS="$t/term.pids" bash "$d/lab/qemu-iso-install.sh" --run-dir "$t/f8-term" --iso "$t/iso" \
    --firmware bios --ssh-port 1 --firstboot-timeout 1 --install-timeout 50 > "$t/f8-term.out" 2>&1) &
hp=$!
for _ in $(seq 1 40); do [ -s "$t/term.pids" ] && break; sleep 0.25; done
sleep 0.5
kill -TERM "$hp" 2>/dev/null
for _ in $(seq 1 40); do kill -0 "$hp" 2>/dev/null || break; sleep 0.25; done
if kill -0 "$hp" 2>/dev/null; then kill -KILL "$hp" 2>/dev/null; fi
rc=0; wait "$hp" || rc=$?
sleep 0.5
alive=""
while read -r p; do
    [ -n "$p" ] || continue
    if kill -0 "$p" 2>/dev/null; then alive="$alive $p"; kill -KILL "$p" 2>/dev/null; fi
done < "$t/term.pids"
if [ "$rc" = 143 ] && [ -s "$t/term.pids" ] && [ -z "$alive" ] && [ -e "$t/f8-term/disk.qcow2" ] &&
    grep -q 'install-interrupted SIGTERM attempt 1' "$t/f8-term/timings.txt" 2>/dev/null &&
    grep -q 'interrupted by SIGTERM' "$t/f8-term.out"; then
    ok "SIGTERM during an install attempt: the stand-in QEMU is stopped, exit 143, disk.qcow2 kept"
else bad "SIGTERM during install (rc $rc, pids $(tr '\n' ' ' < "$t/term.pids"), alive:$alive: $(cat "$t/f8-term.out"))"; fi

echo "RESUMEN: PASS=$pass FAIL=$failed"
[ "$failed" = 0 ]
