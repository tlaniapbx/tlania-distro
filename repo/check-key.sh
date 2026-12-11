#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# check-key.sh: compuerta que ejecuta el workflow de release tras importar la llave de firma y antes de
# firmar cualquier cosa.
#   check-key.sh <huella-de-subclave> [días-mínimos]      (GNUPGHOME = el directorio desechable de firma)
# Falla cuando:
#   - la llave secreta primaria está presente (debe ser un stub, "sec#": solo la subllave va a CI);
#   - no hay ninguna subllave secreta de firma con exactamente esa huella;
#   - esa subllave expira en menos de <min-days> días (por omisión 90, el plazo de rotación de
#     docs/release/key-rotation.md) o está expirada o revocada.
# Imprime solo huellas y fechas, nunca material de llaves.
set -euo pipefail
die() { echo "check-key.sh: $*" >&2; exit 1; }
[ $# -eq 1 ] || [ $# -eq 2 ] || die "usage: check-key.sh <subkey-fingerprint> [min-days]"
want=$(echo "$1" | tr -d ' ' | tr '[:lower:]' '[:upper:]')
days=${2:-90}
[[ $want =~ ^[0-9A-F]{40}$ ]] || die "not a 40-hex fingerprint: $1"
[[ $days =~ ^[0-9]+$ ]] || die "min-days is not a number: $days"
[ -n "${GNUPGHOME:-}" ] || die "GNUPGHOME is not set"

list=$(gpg --batch --with-colons --fixed-list-mode --list-secret-keys 2>/dev/null) || die "no secret keys in GNUPGHOME"
# formato de dos puntos: campo 2 validez, 7 expiración (epoch), 12 capacidades, 15 "#" para un stub
full=$(echo "$list" | awk -F: '$1 == "sec" && $15 != "#" {print "x"}')
[ -z "$full" ] || die "the primary secret key is present (expected sec#: export only the signing subkey)"
row=$(echo "$list" | awk -F: -v w="$want" '
    $1 == "ssb" {r = $0; next}
    $1 == "fpr" && r != "" {if ($10 == w) {print r; exit} r = ""}')
[ -n "$row" ] || die "no secret subkey $want in GNUPGHOME"
IFS=: read -r -a f <<< "$row"
[ "${f[14]:-}" != "#" ] || die "subkey $want is a stub (no secret material)"
case ${f[11]:-} in *s*) ;; *) die "subkey $want cannot sign (capabilities: ${f[11]:-none})" ;; esac
case ${f[1]:-} in e) die "subkey $want is expired" ;; r) die "subkey $want is revoked" ;; esac
exp=${f[6]:-}
if [ -n "$exp" ]; then
    left=$(( (exp - $(date +%s)) / 86400 ))
    [ "$left" -ge "$days" ] || die "subkey $want expires in $left days (< $days): rotate it first (docs/release/key-rotation.md)"
    echo "check-key.sh: subkey $want ok, expires $(date -u -d "@$exp" +%F) ($left days)"
else
    echo "check-key.sh: subkey $want ok, no expiry"
fi
