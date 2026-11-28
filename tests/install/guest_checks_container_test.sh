#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# shellcheck disable=SC2016  # the stand-ins' bodies expand when they run, not here
# guest_checks_container_test.sh: the container mode of iso/lib/guest-checks.sh (T17.5b), through
# its test hook TLANIA_GUEST_CHECKS=container (only the container-sensitive rows: no leftover
# policy-rc.d, service ssh, service chrony, no failed units, AppArmor enabled, AppArmor DENIED and
# 'invalid opcode' in the kernel log), with a scratch root (TLANIA_GUEST_ROOT) and
# systemd-detect-virt / journalctl / systemctl / dpkg-query stand-ins first in PATH.
#   bash tests/install/guest_checks_container_test.sh
# 1. real guest (no TLANIA_CHECKS_CONTAINER): AppArmor Y, no policy-rc.d, ssh and chrony active,
#    no failed unit, clean kernel log -> 7 PASS, FAIL=0;
# 2. real guest: policy-rc.d present, openssh-server absent, chrony's condition unmet, two
#    failed units (one exit 217), AppArmor N, a DENIED line and an 'invalid opcode' trap -> each
#    of the 7 rows FAILs (the container mode never weakens a real guest);
# 3. TLANIA_CHECKS_CONTAINER=1 where systemd-detect-virt --container says docker: the same bad
#    system gives INFO lines naming the container and the reason, and still FAILs the failed
#    unit that did not exit 217 (only it): PASS=0 FAIL=1;
# 4. container mode with openssh-server installed but ssh inactive, and chrony's condition met
#    but chrony inactive: both FAIL (only the container reasons turn a row into INFO);
# 5. TLANIA_CHECKS_CONTAINER=1 where systemd-detect-virt --container says none: FAIL "outside a
#    container" and the rows are checked as on a real guest.
# Needs bash. No root, no network, no container.
set -u
d=$(cd "$(dirname "$0")/../.." && pwd)
pass=0 failed=0
ok()  { pass=$((pass + 1)); echo "ok   - $*"; }
bad() { failed=$((failed + 1)); echo "FAIL - $*"; }
t=$(mktemp -d); trap 'rm -rf "$t"' EXIT

mkdir -p "$t/bin" "$t/good/sys/module/apparmor/parameters" "$t/bad/sys/module/apparmor/parameters" "$t/bad/usr/sbin"
echo Y > "$t/good/sys/module/apparmor/parameters/enabled"
echo N > "$t/bad/sys/module/apparmor/parameters/enabled"
printf '#!/bin/sh\nexit 101\n' > "$t/bad/usr/sbin/policy-rc.d"
: > "$t/good/kernel.log"
printf '%s\n' 'audit: type=1400 apparmor="DENIED" operation="open" profile="php-fpm" comm="php-fpm8.4"' \
    'traps: asterisk[123] trap invalid opcode ip:7f0 sp:7ff error:0' > "$t/bad/kernel.log"
# journalctl prints the root's kernel.log; systemd-detect-virt prints $VIRT (exit 1 for none);
# systemctl: is-active true for $ACTIVE, --failed lists $FAILED, ConditionResult of chrony is
# $CHRONY_COND, ExecMainStatus is 217 for $U217; dpkg-query prints $SSH_ST (openssh-server)
printf '%s\n' '#!/bin/sh' 'cat "$TLANIA_GUEST_ROOT/kernel.log"' > "$t/bin/journalctl"
printf '%s\n' '#!/bin/sh' 'echo "$VIRT"; [ "$VIRT" != none ]' > "$t/bin/systemd-detect-virt"
printf '%s\n' '#!/bin/sh' 'printf "%s" "$SSH_ST"' > "$t/bin/dpkg-query"
printf '%s\n' '#!/bin/bash' 'case "$*" in' \
    '"is-active --quiet "*) [[ " $ACTIVE " == *" $3 "* ]] ;;' \
    '--failed*) for u in $FAILED; do echo "$u loaded failed failed x"; done ;;' \
    '"show -p ConditionResult --value chrony") echo "$CHRONY_COND" ;;' \
    '"show -p ExecMainStatus --value "*) if [[ " $U217 " == *" $5 "* ]]; then echo 217; else echo 1; fi ;;' \
    '*) exit 1 ;;' 'esac' > "$t/bin/systemctl"
chmod 755 "$t"/bin/*
healthy=(ACTIVE="ssh chrony" FAILED= CHRONY_COND=yes U217= SSH_ST="ii ")
broken=(ACTIVE= FAILED="polkit.service broken.service" CHRONY_COND=no U217=polkit.service SSH_ST="un ")
gc() { # ROOT VIRT CONTAINER_MODE VAR=VALUE...
    local root=$1 virt=$2 mode=$3; shift 3
    env PATH="$t/bin:$PATH" TLANIA_GUEST_CHECKS=container TLANIA_GUEST_ROOT="$t/$root" VIRT="$virt" \
        TLANIA_CHECKS_CONTAINER="$mode" "$@" bash "$d/iso/lib/guest-checks.sh" /dev/null 2>&1
}
has() { grep -q -- "$1" <<< "$out"; }

# 1. real guest, healthy
out=$(gc good none '' "${healthy[@]}"); rc=$?
if [ "$rc" = 0 ] && has '^RESUMEN: PASS=7 FAIL=0$' && ! has '^INFO: not checked'; then
    ok "real guest, healthy: 7 PASS, no container INFO"
else bad "real guest, healthy (rc $rc: $out)"; fi

# 2. real guest, every row bad
out=$(gc bad none '' "${broken[@]}"); rc=$?
if [ "$rc" != 0 ] && has '^RESUMEN: PASS=0 FAIL=7$' && has '^FAIL: no /usr/sbin/policy-rc.d left' &&
    has '^FAIL: service ssh active' && has '^FAIL: service chrony active' &&
    has '^FAIL: failed units: polkit.service broken.service' && has '^FAIL: AppArmor enabled' &&
    has '^FAIL: AppArmor: 1 DENIED' && has "^FAIL: no 'invalid opcode'"; then
    ok "real guest, bad rows: each of the 7 FAILs"
else bad "real guest, bad rows (rc $rc: $out)"; fi

# 3. container mode inside a container: INFO with the reason; a non-217 failed unit still fails
out=$(gc bad docker 1 "${broken[@]}"); rc=$?
if [ "$rc" != 0 ] && has '^RESUMEN: PASS=0 FAIL=1$' && has '^FAIL: failed units: broken.service$' &&
    has '^INFO: container mode (TLANIA_CHECKS_CONTAINER=1, systemd-detect-virt: docker)' &&
    has '^INFO: not checked in a container (docker): no /usr/sbin/policy-rc.d left (d-i never ran; .*present)' &&
    has '^INFO: not checked in a container (docker): service ssh active (openssh-server comes from .*tasksel' &&
    has '^INFO: not checked in a container (docker): service chrony active (.*CAP_SYS_TIME' &&
    has '^INFO: not checked in a container (docker): failed unit polkit.service (exit 217/USER' &&
    has '^INFO: not checked in a container (docker): AppArmor enabled (.*enabled=N)' &&
    has "^INFO: not checked in a container (docker): AppArmor DENIED and 'invalid opcode'"; then
    ok "container mode in a container: INFO lines with the reason, only broken.service FAILs"
else bad "container mode in a container (rc $rc: $out)"; fi

# 4. container mode: ssh installed but inactive, chrony's condition met but inactive
out=$(gc good docker 1 ACTIVE= FAILED= CHRONY_COND=yes U217= SSH_ST="ii "); rc=$?
if [ "$rc" != 0 ] && has '^RESUMEN: PASS=1 FAIL=2$' && has '^FAIL: service ssh active' &&
    has '^FAIL: service chrony active' && has '^PASS: no failed units'; then
    ok "container mode: ssh and chrony without their container reason still FAIL"
else bad "container mode without the container reasons (rc $rc: $out)"; fi

# 5. container mode requested outside a container
out=$(gc bad none 1 "${broken[@]}"); rc=$?
if [ "$rc" != 0 ] && has '^FAIL: TLANIA_CHECKS_CONTAINER=1 outside a container' &&
    has '^RESUMEN: PASS=0 FAIL=8$' && ! has '^INFO: not checked'; then
    ok "container mode outside a container: FAIL, rows checked as on a guest"
else bad "container mode outside a container (rc $rc: $out)"; fi

echo "RESUMEN: PASS=$pass FAIL=$failed"
[ "$failed" = 0 ]
