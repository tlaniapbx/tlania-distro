#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# battery-web.sh: el auxiliar web.sh que la batería de servidor real (tlaniaPBX/tests/real-server/lib.sh)
# espera en su directorio de trabajo, para un sistema instalado desde la ISO (en la VM de referencia
# lo dejó el procedimiento de instalación manual). lab/qemu-iso-stages.sh lo instala como
# <directorio de la batería>/web.sh en el invitado.
#   web.sh OUT PATH [curl args...]
# Solicita https://127.0.0.1PATH con la sesión de administración web (acceso web del framework con la contraseña
# de administrador de <directorio de la batería>/credentials.txt; el cookie jar se conserva entre llamadas y se vuelve a iniciar sesión cuando
# regresa el formulario de acceso o la redirección del guardia a /index.php), escribe el cuerpo en OUT e imprime el código de estado HTTP.
set -u
IW=$(cd "$(dirname "$0")" && pwd)
J=$IW/.webjar; B=https://127.0.0.1
out=$1; path=$2; shift 2
umask 077
login() {
    rm -f "$J"
    curl -sk -c "$J" -b "$J" -o /dev/null "$B/"
    sed -n 's/^[A-Z_]*ADMIN_PASSWORD=//p' "$IW/credentials.txt" | tr -d '\n' \
        | curl -sk -c "$J" -b "$J" -o /dev/null --data-urlencode input_user=admin \
            --data-urlencode input_pass@- --data-urlencode submit_login= "$B/index.php"
}
req() { curl -sk -c "$J" -b "$J" -o "$out" -w '%{http_code} %{redirect_url}' "$@" "$B$path"; }
# Una sesión caducada (phpsessionclean de Debian la elimina tras session.gc_maxlifetime de inactividad)
# regresa como un "302 Location: /index.php" vacío del guardia de administración, no como el formulario de acceso:
# se inicia sesión de nuevo en cualquiera de los dos. El 302 propio de un guardado va a config.php, nunca a /index.php.
expired() { case $1 in 302\ */index.php) return 0 ;; esac; grep -q 'name="input_user"' "$out" 2>/dev/null; }
[ -s "$J" ] || login
r=$(req "$@")
if expired "$r"; then login; r=$(req "$@"); fi
echo "${r%% *}"
