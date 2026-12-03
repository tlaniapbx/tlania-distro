#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# build.sh: build docs/manual/Tlania-manual.pdf from the Markdown pages of the manual, with the
# Tlania theme (see tools/manual-pdf/THEME.md).
#   bash tools/manual-pdf/build.sh                       build with the defaults
#   bash tools/manual-pdf/build.sh --check               build, then verify the PDF
#   bash tools/manual-pdf/build.sh --check-only FILE     verify an existing PDF
#   bash tools/manual-pdf/build.sh --print-python        print the interpreter of the tool venv
# Options (see build.py --help): --manual-dir DIR --out FILE --version V --date YYYY-MM-DD
#   --audit-dir DIR (term and allow lists of tools/audit-personal-data.sh; default
#   $TLANIA_AUDIT_DIR, then ~/tlania-lab/audit when it exists).
# The Python packages are pinned in requirements.txt and installed once into
# $TLANIA_PDF_VENV (default ~/.cache/tlania-manual-pdf/venv); that step needs network. The
# system tools pdfinfo, pdffonts, pdftotext and pdfimages (poppler-utils) are needed by --check.
here=$(cd "$(dirname "$0")" && pwd)
repo=$(cd "$here/../.." && pwd)
venv=${TLANIA_PDF_VENV:-${XDG_CACHE_HOME:-$HOME/.cache}/tlania-manual-pdf/venv}
stamp=$venv/.requirements.sha256

want=$(sha256sum < "$here/requirements.txt" | cut -d' ' -f1)
if [ ! -x "$venv/bin/python" ] || [ "$(cat "$stamp" 2> /dev/null)" != "$want" ]; then
    python3 -m venv "$venv" > /dev/null 2>&1 || { echo "build.sh: cannot create the venv $venv (python3 -m venv)" >&2; exit 2; }
    "$venv/bin/pip" install -q --disable-pip-version-check -r "$here/requirements.txt" > /dev/null 2>&1 \
        || { echo "build.sh: pip could not install requirements.txt (network needed once)" >&2; exit 2; }
    printf '%s\n' "$want" > "$stamp"
fi
if [ "${1:-}" = "--print-python" ]; then echo "$venv/bin/python"; exit 0; fi
exec "$venv/bin/python" -I "$here/build.py" --repo "$repo" "$@"
