#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# Auxiliares de lab/backup-restore.sh, cargados con source; probados por tests/install/backup_restore_test.sh.
#   br_guest_port RUNDIR       el puerto del host que el QEMU en ejecución de RUNDIR (qemu.pid) redirige al
#                              SSH del invitado (hostfwd=tcp:127.0.0.1:PORT-:22); exit 1 si no hay uno
#   br_restore_missing FILE    los ids de aserción de tests/migration/gui_restore_target.sh que necesita una
#                              restauración de Tlania a Tlania y que FILE no tiene como PASS
#                              (upload restore A1 A3 A4 A5 R8 R16), separados por espacios, vacío cuando están todos;
#                              informativos aquí: A2 (las 240 filas de ajustes de la línea base de la plataforma anterior) y
#                              R7 (la contraseña de administrador del respaldo: backupengine conserva las
#                              credenciales de administrador actuales del destino, be_admin_credentials_read/write)
#   br_upload_failures_only STAGES-LINE LOG   0 cuando la línea "== stages ...: 02=0 ... 11=N" de la batería tiene la etapa 11
#                              como su única etapa fallida y cada línea FAIL de LOG es una
#                              verificación "recordings:"/"music:" (el HTTP 302 de las subidas)
#   br_install_provenance SUMMARY  las líneas "iso sha256" y "tlania packages:" de la instalación
BR_RESTORE_IDS="upload restore A1 A3 A4 A5 R8 R16"

br_guest_port() {
    local pid p
    pid=$(cat "$1/qemu.pid" 2>/dev/null) && [ -n "$pid" ] || return 1
    p=$(tr '\0' '\n' < "/proc/$pid/cmdline" 2>/dev/null | grep -oE 'hostfwd=tcp:127\.0\.0\.1:[0-9]+-:22' | head -n1 |
        sed -E 's/.*:([0-9]+)-:22/\1/')
    [ -n "$p" ] || return 1
    echo "$p"
}

br_restore_missing() {
    local id miss=""
    for id in $BR_RESTORE_IDS; do
        grep -q "^PASS	$id	" "$1" 2>/dev/null || miss="$miss $id"
    done
    echo "${miss# }"
}

br_upload_failures_only() {
    local r=$1 f
    [[ $r == *" 11="[1-9]* ]] || return 1
    for f in ${r#*: }; do
        case $f in 11=*|*=0) ;; *) return 1 ;; esac
    done
    # la línea "FAIL:" de una verificación, no la "FAILURE(not-authorized)" de un cliente (log_failed de qemu-iso-stages.sh)
    grep -aqE '^FAIL([^A-Za-z]|$)' "$2" || return 1
    ! grep -aE '^FAIL([^A-Za-z]|$)' "$2" | grep -qvE '^FAIL: (recordings|music): '
}
# br_install_provenance SUMMARY: las líneas "iso sha256" y "tlania packages:" que
# lab/qemu-iso-install.sh escribió en el summary.txt de la instalación (la ISO y las versiones de los
# paquetes de Tlania que ejecuta este invitado), o una línea que dice que se desconocen
br_install_provenance() {
    grep -aE '^(iso sha256|tlania packages:) ' "$1" 2>/dev/null ||
        echo "iso sha256 unknown (no 'iso sha256' line in $1)"
}
