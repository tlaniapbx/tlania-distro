#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# shellcheck disable=SC2016  # the stand-ins' bodies expand when they run, not here
# guest_checks_container_test.sh: el modo contenedor de iso/lib/guest-checks.sh, mediante
# su gancho de prueba TLANIA_GUEST_CHECKS=container (solo las filas sensibles al contenedor: sin policy-rc.d
# residual, service ssh, service chrony, sin unidades fallidas, AppArmor habilitado, AppArmor DENIED e
# 'invalid opcode' en el registro del kernel), con una raíz de trabajo (TLANIA_GUEST_ROOT) y
# sustitutos de systemd-detect-virt / journalctl / systemctl / dpkg-query al inicio del PATH.
#   bash tests/install/guest_checks_container_test.sh
# 1. invitado real (sin TLANIA_CHECKS_CONTAINER): AppArmor Y, sin policy-rc.d, ssh y chrony activos,
#    sin unidades fallidas, registro del kernel limpio -> 7 PASS, FAIL=0;
# 2. invitado real: policy-rc.d presente, openssh-server ausente, condición de chrony no cumplida, dos
#    unidades fallidas (una con exit 217), AppArmor N, una línea DENIED y un trap 'invalid opcode' -> cada
#    una de las 7 filas hace FAIL (el modo contenedor nunca debilita un invitado real);
# 3. TLANIA_CHECKS_CONTAINER=1 donde systemd-detect-virt --container dice docker: el mismo sistema
#    malo da líneas INFO que nombran el contenedor y el motivo, y aun así hace FAIL la unidad
#    fallida que no salió con 217 (solo ella): PASS=0 FAIL=1;
# 4. modo contenedor con openssh-server instalado pero ssh inactivo, y la condición de chrony cumplida
#    pero chrony inactivo: ambos FAIL (solo los motivos de contenedor convierten una fila en INFO);
# 5. TLANIA_CHECKS_CONTAINER=1 donde systemd-detect-virt --container dice none: FAIL "outside a
#    container" y las filas se verifican como en un invitado real.
# Necesita bash. Sin root, sin red, sin contenedor.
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
# journalctl imprime el kernel.log de la raíz; systemd-detect-virt imprime $VIRT (exit 1 para none);
# systemctl: is-active es true para $ACTIVE, --failed lista $FAILED, ConditionResult de chrony es
# $CHRONY_COND, ExecMainStatus es 217 para $U217; dpkg-query imprime $SSH_ST (openssh-server)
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

# 1. invitado real, sano
out=$(gc good none '' "${healthy[@]}"); rc=$?
if [ "$rc" = 0 ] && has '^RESUMEN: PASS=7 FAIL=0$' && ! has '^INFO: not checked'; then
    ok "real guest, healthy: 7 PASS, no container INFO"
else bad "real guest, healthy (rc $rc: $out)"; fi

# 2. invitado real, toda fila mala
out=$(gc bad none '' "${broken[@]}"); rc=$?
if [ "$rc" != 0 ] && has '^RESUMEN: PASS=0 FAIL=7$' && has '^FAIL: no /usr/sbin/policy-rc.d left' &&
    has '^FAIL: service ssh active' && has '^FAIL: service chrony active' &&
    has '^FAIL: failed units: polkit.service broken.service' && has '^FAIL: AppArmor enabled' &&
    has '^FAIL: AppArmor: 1 DENIED' && has "^FAIL: no 'invalid opcode'"; then
    ok "real guest, bad rows: each of the 7 FAILs"
else bad "real guest, bad rows (rc $rc: $out)"; fi

# 3. modo contenedor dentro de un contenedor: INFO con el motivo; una unidad fallida distinta de 217 aun así falla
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

# 4. modo contenedor: ssh instalado pero inactivo, condición de chrony cumplida pero inactivo
out=$(gc good docker 1 ACTIVE= FAILED= CHRONY_COND=yes U217= SSH_ST="ii "); rc=$?
if [ "$rc" != 0 ] && has '^RESUMEN: PASS=1 FAIL=2$' && has '^FAIL: service ssh active' &&
    has '^FAIL: service chrony active' && has '^PASS: no failed units'; then
    ok "container mode: ssh and chrony without their container reason still FAIL"
else bad "container mode without the container reasons (rc $rc: $out)"; fi

# 5. modo contenedor solicitado fuera de un contenedor
out=$(gc bad none 1 "${broken[@]}"); rc=$?
if [ "$rc" != 0 ] && has '^FAIL: TLANIA_CHECKS_CONTAINER=1 outside a container' &&
    has '^RESUMEN: PASS=0 FAIL=8$' && ! has '^INFO: not checked'; then
    ok "container mode outside a container: FAIL, rows checked as on a guest"
else bad "container mode outside a container (rc $rc: $out)"; fi

echo "RESUMEN: PASS=$pass FAIL=$failed"
[ "$failed" = 0 ]
