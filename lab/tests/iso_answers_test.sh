#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# shellcheck disable=SC2015  # ok/bad always return 0
# lab/iso-answers.sh con un RUNDIR relativo: el directorio de ejecución se monta por bind en el
# contenedor de xorriso, y docker toma una fuente -v no absoluta como un volumen con nombre (un
# /r vacío, así xorriso falla con "Cannot determine attributes of source file '/r/media'"). El
# script debe montar la ruta absoluta de RUNDIR. docker es un falso (DOCKER) que registra sus
# argumentos y se comporta como docker ante una fuente relativa; no se ejecuta ningún contenedor.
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

# un RUNDIR absoluto sigue funcionando igual
: > "$FAKE_LOG"
out=$(DOCKER=$W/docker bash "$script" "$W/abs-run" 2>&1)
rc=$?
if [ "$rc" -eq 0 ] && grep -q -- "-v $W/abs-run:/r " "$FAKE_LOG" && [ -f "$W/abs-run/answers.iso" ]; then
    ok "absolute RUNDIR: exit 0, mounted as given"
else
    bad "absolute RUNDIR: exit $rc, output: $out, docker log: $(cat "$FAKE_LOG")"
fi

summary
