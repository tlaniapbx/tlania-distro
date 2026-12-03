# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# shellcheck shell=bash
# shellcheck disable=SC2016,SC2034  # fake scripts expand at run time; LAB_TOP is for the tests
# Auxiliares compartidos de las pruebas de lab/ (se cargan con source, nunca se ejecutan).
#
# Las pruebas del laboratorio nunca contactan al laboratorio Proxmox ni a ningún host de red: cada herramienta de red
# (curl, ssh, scp, qm, pct, pvesh, sshpass, ping) se reemplaza por un falso en PATH que solo
# registra sus argumentos en $FAKE_LOG, y el archivo de entorno del laboratorio es un falso escrito aquí.

pass=0
failed=0
ok()  { pass=$((pass + 1)); echo "ok   - $*"; }
bad() { failed=$((failed + 1)); echo "FAIL - $*"; }

summary() {
    echo "$pass passed, $failed failed"
    [ "$failed" -eq 0 ]
}

LAB_TOP=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)

# fake_bin DIR: herramientas de red falsas en DIR/bin, cada una agrega "<tool> <args>" a $FAKE_LOG.
# curl responde desde $FAKE_CURL_BODY (por omisión {"data":null}) con HTTP $FAKE_CURL_CODE
# (por omisión 200) agregado como lo hace `-w '\n%{http_code}'`.
fake_bin() {
    local d=$1/bin t
    mkdir -p "$d"
    for t in ssh scp qm pct pvesh sshpass ping; do
        printf '#!/bin/sh\nprintf "%%s %%s\\n" %s "$*" >> "$FAKE_LOG"\nexit 0\n' "$t" > "$d/$t"
    done
    cat > "$d/curl" <<'EOF'
#!/bin/sh
printf 'curl %s\n' "$*" >> "$FAKE_LOG"
printf '%s' "${FAKE_CURL_BODY:-{\"data\":null\}}"
case " $* " in *"%{http_code}"*) printf '\n%s' "${FAKE_CURL_CODE:-200}" ;; esac
exit 0
EOF
    chmod +x "$d"/*
    printf '%s\n' "$d"
}

# fake_env FILE: un archivo de entorno del laboratorio con el mismo contrato que $TLANIA_LAB/pve.env,
# que apunta a un nombre reservado que nunca se resuelve, un nodo falso y nombres de almacenamiento falsos.
FAKE_NODE=testnode
export FAKE_NODE
fake_env() {
    cat > "$1" <<'EOF'
PVE_API_HOST=pve.invalid
PVE_API_PORT=8006
PVE_NODE=testnode
PVE_TEST_STORAGE_ISO=isostore
PVE_TEST_STORAGE_DISK=diskstore
pve_auth_header() { printf 'Authorization: PVEAPIToken=fake@test!t=FAKE-SECRET-VALUE\n'; }
pve_ssh() { printf 'pve_ssh %s\n' "$*" >> "$FAKE_LOG"; }
EOF
}
