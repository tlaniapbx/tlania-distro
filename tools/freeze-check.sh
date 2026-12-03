#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# freeze-check.sh - verificación de congelamiento previa al cambio a público.
#
# Uso:
#   tools/freeze-check.sh [--base URL] TABLE [REPO...]
#   tools/freeze-check.sh --list TABLE
#
# TABLE es una página Markdown con la tabla de digests de docs/release/u7-go-public.md ("Repositories
# and refs"): filas `| # | Repository | Ref set | Refs | main | Digest | ... |`, donde Digest son los
# primeros 12 (o más) dígitos hex de `git ls-remote <url> | sort | sha256sum`. Para cada fila (o
# solo los REPO nombrados) recalcula ese digest para <url> = BASE/<repository> (BASE por omisión
# https://github.com/tlaniapbx; las credenciales vienen de la configuración de git del invocador, los avisos
# están desactivados) y lo compara con la tabla, usando tantos dígitos como da la tabla.
# --list solo imprime "<repository> <digest>" por cada fila analizada (sin red).
#
# Salida: una línea por repositorio
#   SAME <repo> <digest> | CHANGED <repo> want=<table> got=<now> | UNREACHABLE <repo> <url>
# y una última línea "FREEZE OK|FAIL repos=N changed=M" (UNREACHABLE cuenta como cambiado).
# Estado de salida: 0 cada digest se repite, 1 cualquier cambio o remoto inalcanzable, 2 por uso incorrecto, una
# tabla sin filas de digest o un REPO nombrado que no está en la tabla. Solo lectura.

set -u
base=https://github.com/tlaniapbx list=0
usage() { sed -n '2,20p' "$0" >&2; exit 2; }
while [ $# -gt 0 ]; do
    case "$1" in
        --base) [ $# -ge 2 ] || usage; base=${2%/}; shift 2 ;;
        --list) list=1; shift ;;
        -h|--help) sed -n '2,20p' "$0"; exit 0 ;;
        -*) echo "freeze-check: unknown option: $1" >&2; exit 2 ;;
        *) break ;;
    esac
done
[ $# -ge 1 ] || usage
table=$1; shift
[ -r "$table" ] || { echo "freeze-check: cannot read $table" >&2; exit 2; }

# filas: "<repo> <digest>" de | n | repo | set | refs | main | digest | ... |
rows=$(awk -F'|' 'NF >= 8 {
    for (i = 2; i <= 7; i++) gsub(/^[ \t`]+|[ \t`]+$/, "", $i)
    if ($2 ~ /^[0-9]+$/ && $3 ~ /^[A-Za-z0-9._-]+$/ && $7 ~ /^[0-9a-f]{12,64}$/) print $3, $7
}' "$table")
[ -n "$rows" ] || { echo "freeze-check: no digest rows in $table" >&2; exit 2; }
if [ $list -eq 1 ]; then echo "$rows"; exit 0; fi
for r in "$@"; do
    awk -v r="$r" '$1 == r { f = 1 } END { exit !f }' <<<"$rows" || { echo "freeze-check: $r is not in $table" >&2; exit 2; }
done

export GIT_TERMINAL_PROMPT=0 GIT_ASKPASS=/bin/false SSH_ASKPASS=/bin/false
n=0 changed=0
while read -r repo want; do
    if [ $# -gt 0 ]; then
        hit=0; for r in "$@"; do [ "$r" = "$repo" ] && hit=1; done
        [ $hit -eq 1 ] || continue
    fi
    n=$((n + 1)); url=$base/$repo
    if ! refs=$(git ls-remote "$url" 2>/dev/null </dev/null); then
        echo "UNREACHABLE $repo $url"; changed=$((changed + 1)); continue
    fi
    # mismos bytes que `git ls-remote <url> | sort | sha256sum` (la configuración regional del invocador, como en la tabla)
    got=$({ [ -z "$refs" ] || printf '%s\n' "$refs"; } | sort | sha256sum | cut -c1-${#want})
    if [ "$got" = "$want" ]; then echo "SAME $repo $got"; else echo "CHANGED $repo want=$want got=$got"; changed=$((changed + 1)); fi
done <<<"$rows"
if [ $changed -eq 0 ]; then echo "FREEZE OK repos=$n changed=0"; exit 0; fi
echo "FREEZE FAIL repos=$n changed=$changed"
exit 1
