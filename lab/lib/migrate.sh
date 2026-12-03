# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# shellcheck shell=bash
# lab/lib/migrate.sh: auxiliares de lab/qemu-migrate.sh (el ensayo de migración repetido
# contra una instalación nueva de la ISO, a partir de la exportación registrada). Cárguelo con source; no lo ejecute.
# Cada función trabaja solo con archivos locales (sin invitado, sin red) para que tests/migration pueda fijarla.

# t195_export_identity DIR: imprime la identidad de la exportación de un directorio de exportación formato 1, el
# sha256 de su SHA256SUMS, tras comprobar que SHA256SUMS lista exactamente los archivos regulares del
# directorio (ninguno falta, ninguno sobra) y que cada archivo listado coincide (sha256sum -c).
# La identidad fija por tanto cada byte de la exportación sin depender de mtimes ni de la estructura de un tar.
# Devuelve 1 (motivo en stderr) ante cualquier discrepancia, 2 cuando DIR no es una exportación.
t195_export_identity() {
    local d=$1 listed present
    # shellcheck disable=SC2015  # the || branch is meant for either test failing
    [ -d "$d" ] && [ -r "$d/SHA256SUMS" ] || { echo "not an export directory (no SHA256SUMS): $d" >&2; return 2; }
    listed=$(sed -E 's/^[0-9a-f]{64} [ *]//; s#^\./##' "$d/SHA256SUMS" | LC_ALL=C sort)
    present=$(cd "$d" && find . -type f ! -path ./SHA256SUMS | sed 's#^\./##' | LC_ALL=C sort)
    if [ "$listed" != "$present" ]; then
        echo "SHA256SUMS does not list exactly the files of $d:" >&2
        diff <(printf '%s\n' "$listed") <(printf '%s\n' "$present") | sed -n 's/^[<>] /  /p' >&2
        return 1
    fi
    (cd "$d" && sha256sum -c --quiet --strict SHA256SUMS) >&2 || { echo "sha256sum -c failed in $d" >&2; return 1; }
    sha256sum < "$d/SHA256SUMS" | cut -d' ' -f1
}

# t195_check_identity DIR EXPECTED: línea PASS/FAIL para la identidad de la exportación frente a EXPECTED
t195_check_identity() {
    local got
    if ! got=$(t195_export_identity "$1"); then echo "FAIL export-identity: $1 is not intact"; return 1; fi
    if [ "$got" = "$2" ]; then echo "PASS export-identity: sha256(SHA256SUMS)=$got, every file verified"; return 0; fi
    echo "FAIL export-identity: sha256(SHA256SUMS)=$got, expected $2"; return 1
}

# t195_ext_secrets EXPORT: líneas "EXT=SECRET" de las extensiones de la batería (79xx) a partir del
# volcado de asterisk de la exportación (tabla sip, palabra clave secret): los secretos del origen, como los
# tenía t45/secrets del origen, sin contactar al origen
t195_ext_secrets() {
    grep -o "('79[0-9]*','secret','[^']*'" "$1/mariadb/asterisk.sql" | sed -E "s/^\('([0-9]+)','secret','(.*)'$/\1=\2/"
}

# t195_vm_pin EXPORT BOX: el PIN de buzón de voz del origen para el buzón BOX (voicemail.conf en el
# asterisk-etc-custom.tar de la exportación)
t195_vm_pin() {
    tar -xOf "$1/files/asterisk-etc-custom.tar" voicemail.conf 2> /dev/null |
        sed -n "s/^$2 *=> *\([0-9]*\),.*/\1/p" | head -n1
}

# t195_answers_admin ANSWERS PASSWORD: ANSWERS (firstboot.answers) con TLANIA_ADMIN_PASSWORD definido
# como PASSWORD (leído del entorno de awk, nunca del argv de un hijo): tras la importación la contraseña de
# administrador de la GUI es la del origen, la contraseña root de MariaDB sigue siendo la del destino
t195_answers_admin() {
    A=$2 awk '/^TLANIA_ADMIN_PASSWORD=/ { print "TLANIA_ADMIN_PASSWORD=" ENVIRON["A"]; next } { print }' "$1"
}

# t195_stage_line STAGES_TXT NAME: la línea de una suite en un stages.txt de qemu-iso-stages.sh
t195_stage_line() { grep -E "^$2( \(|:)" "$1" 2> /dev/null | tail -n1; }

# t195_pages_verdict STAGES_TXT WANT_PASS: PASS solo para "pages: PASS (RESUMEN: PASS=N FAIL=0)"
# con N = WANT_PASS
t195_pages_verdict() {
    local l p f
    l=$(t195_stage_line "$1" pages)
    p=$(printf '%s' "$l" | sed -n 's/.*RESUMEN: PASS=\([0-9]*\) FAIL=\([0-9]*\).*/\1/p')
    f=$(printf '%s' "$l" | sed -n 's/.*RESUMEN: PASS=\([0-9]*\) FAIL=\([0-9]*\).*/\2/p')
    if [ "${l#pages: PASS}" != "$l" ] && [ "$p" = "$2" ] && [ "$f" = 0 ]; then echo "PASS pages: $p/0"; return 0; fi
    echo "FAIL pages: ${p:-?}/${f:-?} (expected $2/0): ${l:-no pages line}"; return 1
}

# t195_guard_verdict OUTPUT_FILE RC: PASS solo cuando la protección salió con 0 y contó 0 colisiones;
# rc 1 es el propio "collisions found" de la protección, cualquier otro rc significa que no terminó
t195_guard_verdict() {
    local n
    n=$(sed -n 's/^guitest-guard: \([0-9]*\)$/\1/p' "$1" 2> /dev/null | tail -n1)
    if [ "${2-}" != 0 ] && [ "${2-}" != 1 ]; then
        echo "FAIL guitest-guard: the guard did not finish cleanly (rc ${2:-unknown}): $(grep -E '^(error|guitest-guard)' "$1" 2> /dev/null | tr '\n' ' ')"; return 1
    fi
    if [ "$n" = 0 ]; then echo "PASS guitest-guard: no GUITEST name belongs to imported data"; return 0; fi
    echo "FAIL guitest-guard: ${n:-not run} collision(s): $(grep '^foreign:' "$1" 2> /dev/null | tr '\n' ' ')"; return 1
}

# t195_battery_runs: la batería R9-R16 del ensayo, una línea "NAME STAGE T05 T11" por ejecución
# ("-" para un filtro vacío): las ejecuciones de st_battery de tests/migration/rehearse.sh
t195_battery_runs() {
    local run name stage t05 t11
    # campos fijos STAGE:T05:T11 (una coincidencia de patrón en los dos puntos no distingue "05:ivr:" de "11::mail")
    for run in 02=02 03=03 05:ivr=05:ivr mail=11::mail portknock=11::xmpp_pk 11=11; do
        name=${run%%=*}
        IFS=: read -r stage t05 t11 <<< "${run#*=}"
        echo "$name $stage ${t05:--} ${t11:--}"
    done
}

# Comando remoto (root, bash -c) que detiene todo SIPp de la batería, como hace sipp_stop_all de
# tests/real-server/lib.sh de tlaniaPBX (UAC y el UAS de uas_start, que conservan sus puertos durante
# -timeout 1200s), y espera hasta 15 s a que no quede ninguno. Sale con 0 cuando no queda ninguno.
# T195_SIPP_DIR (por omisión /root/tlania-install/t45) es donde vm.sh compila SIPp.
# shellcheck disable=SC2016,SC2034  # expanded by the remote shell; used by lab/qemu-migrate.sh
T195_SIPP_STOP='d=${T195_SIPP_DIR:-/root/tlania-install/t45}; pkill -f -- "$d/sipp-"; for i in $(seq 1 15); do pgrep -f -- "$d/sipp-" > /dev/null || exit 0; sleep 1; done; exit 1'

# t195_install_provenance SUMMARY: las líneas "iso sha256" y "tlania packages:" que
# lab/qemu-iso-install.sh escribió en el summary.txt de la instalación (la ISO y las versiones de los
# paquetes de Tlania que ejecuta este invitado), o una línea que dice que se desconocen
t195_install_provenance() {
    grep -aE '^(iso sha256|tlania packages:) ' "$1" 2>/dev/null ||
        echo "iso sha256 unknown (no 'iso sha256' line in $1)"
}
