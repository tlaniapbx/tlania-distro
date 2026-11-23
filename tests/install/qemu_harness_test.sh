#!/bin/bash
# qemu_harness_test.sh: the local QEMU install harness of T17.5 without starting a guest.
#   bash tests/install/qemu_harness_test.sh
# 1. lab/qemu-iso-install.sh, lab/qemu-iso-stages.sh, lab/qemu-iso-attended.py and
#    iso/fetch-ovmf.sh print their usage with --help (exit 0);
# 2. qemu-iso-install.sh refuses an unknown stage, an unknown firmware and uefi-sb without the
#    OVMF_SB_DIR of iso/fetch-ovmf.sh, each before any disk or QEMU process is made;
# 3. qemu-iso-stages.sh refuses an unknown stage and a missing --ssh-port;
# 4. the attended driver recognises the installer screens by their Spanish text: the required
#    questions, and the preseeded ones that must never be asked (no_mirror first of all).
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

echo "RESUMEN: PASS=$pass FAIL=$failed"
[ "$failed" = 0 ]
