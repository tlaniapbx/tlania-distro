#!/bin/bash
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# manual_shots_test.sh: tests of tools/manual-shots (T1 of odd/tasks/tlania-manual-ui.md).
#   bash tests/docs/manual_shots_test.sh
# MANUAL_SHOTS_PYTHON names a Python with Pillow, PyYAML and Playwright (default: the lab venv, then
# python3). Without Playwright or Chromium the browser tests are skipped, the image tests still run;
# without Pillow the whole test is skipped (exit 0), as on a CI image that has no imaging library.
d=$(cd "$(dirname "$0")/../.." && pwd)
py=${MANUAL_SHOTS_PYTHON:-}
if [ -z "$py" ]; then
    if [ -x "$HOME/tlania-lab/venv-shots/bin/python" ]; then py=$HOME/tlania-lab/venv-shots/bin/python; else py=python3; fi
fi
"$py" -I -c 'import PIL' 2>/dev/null || { echo "manual_shots_test: SKIP (Pillow is not installed for $py)"; exit 0; }
exec "$py" -I "$d/tests/docs/manual_shots_test.py"
