#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# shellcheck disable=SC2015  # ok/bad always return 0
# lab/iso-answers.sh with a relative RUNDIR: the run directory is bind-mounted into the
# xorriso container, and docker takes a non-absolute -v source for a named volume (an empty
# /r, so xorriso fails with "Cannot determine attributes of source file '/r/media'"). The
# script must mount the absolute path of RUNDIR. docker is a fake (DOCKER) that records its
# arguments and behaves like docker for a relative source; no container runs.
set -u
# shellcheck source=lab/tests/lib.sh
. "$(dirname "$0")/lib.sh"

script=$LAB_TOP/lab/iso-answers.sh
W=$(mktemp -d)
trap 'rm -rf "$W"' EXIT
export FAKE_LOG=$W/log
cat > "$W/docker" <<'EOF'
#!/bin/bash
printf 'docker %s\n' "$*" >> "$FAKE_LOG"
src=
while [ $# -gt 0 ]; do
    case $1 in -v) src=${2%%:*}; shift 2 ;; *) shift ;; esac
done
case $src in
    /*) : > "$src/answers.iso" ;;
    *) echo "xorriso : FAILURE : Cannot determine attributes of source file '/r/media'" >&2; exit 5 ;;
esac
EOF
chmod +x "$W/docker"

mkdir "$W/cwd"
out=$(cd "$W/cwd" && DOCKER=$W/docker bash "$script" rel-run 2>&1)
rc=$?
if [ "$rc" -eq 0 ] && [ -f "$W/cwd/rel-run/answers.iso" ]; then
    ok "relative RUNDIR: exit 0 and rel-run/answers.iso written"
else
    bad "relative RUNDIR: exit $rc, output: $out"
fi
if grep -q -- "-v $W/cwd/rel-run:/r " "$FAKE_LOG" 2>/dev/null; then
    ok "relative RUNDIR is bind-mounted by its absolute path ($W/cwd/rel-run:/r)"
else
    bad "bind mount of the absolute RUNDIR (docker log: $(cat "$FAKE_LOG" 2>/dev/null))"
fi

# an absolute RUNDIR keeps working the same way
: > "$FAKE_LOG"
out=$(DOCKER=$W/docker bash "$script" "$W/abs-run" 2>&1)
rc=$?
if [ "$rc" -eq 0 ] && grep -q -- "-v $W/abs-run:/r " "$FAKE_LOG" && [ -f "$W/abs-run/answers.iso" ]; then
    ok "absolute RUNDIR: exit 0, mounted as given"
else
    bad "absolute RUNDIR: exit $rc, output: $out, docker log: $(cat "$FAKE_LOG")"
fi

summary
