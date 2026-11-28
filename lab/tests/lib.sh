# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# shellcheck shell=bash
# shellcheck disable=SC2016,SC2034  # fake scripts expand at run time; LAB_TOP is for the tests
# Shared helpers of the lab/ tests (sourced, never executed).
#
# The lab tests never contact the Proxmox lab or any network host: every network tool
# (curl, ssh, scp, qm, pct, pvesh, sshpass, ping) is replaced by a fake on PATH that only
# records its arguments in $FAKE_LOG, and the lab environment file is a fake written here.

pass=0
failed=0
ok()  { pass=$((pass + 1)); echo "ok   - $*"; }
bad() { failed=$((failed + 1)); echo "FAIL - $*"; }

summary() {
    echo "$pass passed, $failed failed"
    [ "$failed" -eq 0 ]
}

LAB_TOP=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)

# fake_bin DIR: fake network tools in DIR/bin, each appends "<tool> <args>" to $FAKE_LOG.
# curl answers from $FAKE_CURL_BODY (default {"data":null}) with HTTP $FAKE_CURL_CODE
# (default 200) appended the way `-w '\n%{http_code}'` does.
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

# fake_env FILE: a lab environment file with the same contract as $TLANIA_LAB/pve.env,
# pointing at a reserved, never-resolvable name, a fake node and fake storage names.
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
