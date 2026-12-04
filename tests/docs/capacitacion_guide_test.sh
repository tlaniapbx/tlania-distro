#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# capacitacion_guide_test.sh: estructura de la guía de capacitación (docs/capacitacion), según su ESTILO.md.
#   bash tests/docs/capacitacion_guide_test.sh [GUIDE_DIR]
# Exit 0 cuando todas las revisiones pasan, 1 en otro caso.
d=$(cd "$(dirname "$0")/../.." && pwd)
exec python3 -I "$d/tests/docs/capacitacion_guide_test.py" "${1:-$d/docs/capacitacion}"
