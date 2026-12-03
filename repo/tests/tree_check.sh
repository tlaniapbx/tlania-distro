#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# tree_check.sh: las verificaciones a nivel de árbol de publish_test.sh (lib.sh: tree_checks) sobre un árbol
# publicado hecho en otro lugar, p. ej. el artefacto "tlania-repo-tree" de una ejecución de release.
#   bash repo/tests/tree_check.sh <tree> <public-keyring> <primary-fpr> <testing-snapshot> [other-keyring]
# Necesita gpg, gpgv y sqv (tlania/deb-build:13).
set -u
here=$(cd "$(dirname "$0")" && pwd)
# shellcheck source=repo/tests/lib.sh
. "$here/lib.sh"
if [ $# -lt 4 ] || [ ! -d "$1/debian/dists" ] || [ ! -s "$2" ]; then
    echo "usage: tree_check.sh <tree> <public-keyring> <primary-fpr> <testing-snapshot> [other-keyring]" >&2
    exit 2
fi
tree_checks "$@"
summary
