#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# shellcheck disable=SC2015,SC2016  # ok/bad always return 0; literal $ and backticks in fixtures
# lab_vmid_ok (lab/lib/pve.sh): la regla estricta del laboratorio "200 <= VMID <= 249", verificada por una
# función, nunca a ojo. Los seis valores negativos de las reglas estrictas del laboratorio
# deben salir con código distinto de cero e imprimir el
# valor rechazado; 200, 220 y 249 se aceptan. No ejecuta ninguna herramienta de red.
set -u
# shellcheck source=lab/tests/lib.sh
. "$(dirname "$0")/lib.sh"

lib=$LAB_TOP/lab/lib/pve.sh
if [ ! -r "$lib" ]; then
    bad "lab/lib/pve.sh exists"
    summary
    exit 1
fi
# shellcheck source=lab/lib/pve.sh
. "$lib"

for v in 199 250 100 9000 '' 20x; do
    err=$(lab_vmid_ok "$v" 2>&1 >/dev/null)
    rc=$?
    if [ "$rc" -eq 0 ]; then
        bad "lab_vmid_ok '$v' refused (exit 0)"
    elif [[ $err != *"'$v'"* ]]; then
        bad "lab_vmid_ok '$v' prints the refused value (stderr: $err)"
    else
        ok "lab_vmid_ok '$v' refused with exit $rc and names '$v'"
    fi
done

# valores que una verificación descuidada dejaría pasar
for v in 0200 ' 200' '200 ' 2.0e2 -200 '200;rm' 1e3 2000; do
    if lab_vmid_ok "$v" 2>/dev/null; then bad "lab_vmid_ok '$v' refused (exit 0)"
    else ok "lab_vmid_ok '$v' refused"; fi
done

for v in 200 220 249; do
    if out=$(lab_vmid_ok "$v" 2>&1) && [ -z "$out" ]; then ok "lab_vmid_ok $v accepted, silent"
    else bad "lab_vmid_ok $v accepted (output: $out)"; fi
done

summary
