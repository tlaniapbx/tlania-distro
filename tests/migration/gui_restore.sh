#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# gui_restore.sh: restauración por la interfaz (origen «a», camino 1), desde la máquina de control:
# el tar generado por el motor de respaldos se envía a un destino Tlania nuevo y se restaura ahí
# con el módulo de respaldos de la interfaz
# (gui_restore_target.sh), then checked against the reference system capture.
#
#   gui_restore.sh --tar TAR --out DIR [--dry-run]
#
# Environment: VM, VMUSER, SSHPASS_FILE (or SSHPASS), VMPORT, VMSSHOPTS as rehearse.sh;
#   GUI_PASS_FILE         0600 file: the fresh target's admin password (required)
#   SOURCE_GUI_PASS_FILE  0600 file: the backup's admin password (R7; SKIP without it)
# Result: DIR/gui-restore.txt (PASS/FAIL/SKIP lines); the target's copies of the tar and the
# password files are removed at the end. Exit 0 no FAIL, 1 a FAIL or a failed step, 2 usage.
set -u
LC_ALL=C; export LC_ALL
# shellcheck source=tests/migration/lib.sh
. "$(dirname "$0")/lib.sh"
umask 077
TAR="" OUT=""
while [ $# -gt 0 ]; do
    case $1 in
        --tar) TAR=${2:-}; shift 2 || exit 2 ;;
        --out) OUT=${2:-}; shift 2 || exit 2 ;;
        --dry-run) DRY_RUN=1; shift ;;
        *) sed -n '2,13p' "$0" | sed 's/^# \{0,1\}//' >&2; exit 2 ;;
    esac
done
# shellcheck disable=SC2015  # C must run when either test fails
[ -n "$TAR" ] && [ -n "$OUT" ] || mig_die "--tar TAR and --out DIR are required"
[ -r "$TAR" ] || [ "$DRY_RUN" = 1 ] || mig_die "backup tar not readable: $TAR"
[ -r "${GUI_PASS_FILE:-}" ] || [ "$DRY_RUN" = 1 ] || mig_die "set GUI_PASS_FILE (the fresh target's admin password)"
case $TAR in "$MIG_REPO"/*) mig_die "the backup holds secrets: keep it outside the repository" ;; esac
mig_host_init target
[ "$DRY_RUN" = 1 ] || mkdir -p "$OUT" || mig_die "cannot create $OUT"
st=$OUT/.gr
mig_local "stage" mkdir -p "$st"
mig_local "stage the tar" cp "$TAR" "$st/$(basename "$TAR")"
mig_local "stage the restore script" cp "$MIG_HERE/gui_restore_target.sh" "$st/"
mig_local "stage the GUI password" cp "${GUI_PASS_FILE:-/dev/null}" "$st/gp"
sgp=""
if [ -n "${SOURCE_GUI_PASS_FILE:-}" ]; then
    mig_local "stage the backup's GUI password" cp "$SOURCE_GUI_PASS_FILE" "$st/sgp"; sgp="--source-gui-pass $RWORK/gr/sgp"
fi
mig_put target "$st" "$RWORK/gr"
mig_local "clean stage" rm -rf "$st"
t0=$(date +%s)
if [ "$DRY_RUN" = 1 ]; then
    mig_root target "GUI upload + restore + baseline assertions" "bash $RWORK/gr/gui_restore_target.sh --tar $RWORK/gr/$(basename "$TAR") --gui-pass $RWORK/gr/gp $sgp; rm -rf $RWORK/gr"
    exit 0
fi
mig_root target "GUI upload + restore + baseline assertions" "bash $RWORK/gr/gui_restore_target.sh --tar $RWORK/gr/$(mig_q "$(basename "$TAR")") --gui-pass $RWORK/gr/gp $sgp; rc=\$?; rm -rf $RWORK/gr; exit \$rc" > "$OUT/gui-restore.txt"
rc=$?
echo "gui_restore: rc $rc in $(($(date +%s) - t0)) s; $(grep -c '^PASS' "$OUT/gui-restore.txt") PASS, $(grep -c '^FAIL' "$OUT/gui-restore.txt") FAIL, $(grep -c '^SKIP' "$OUT/gui-restore.txt") SKIP"
cat "$OUT/gui-restore.txt"
exit $((rc == 0 ? 0 : 1))
