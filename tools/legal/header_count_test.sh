#!/bin/bash
# shellcheck disable=SC2015  # ok/ko always return 0
# Prueba de tools/legal/header_count.py: un archivo de fixture por forma de encabezado, directorios omitidos,
# error de uso. Construye su espacio de trabajo de fixtures en un directorio mktemp (se elimina al salir).
set -u
here=$(cd "$(dirname "$0")" && pwd)
t=$(mktemp -d); trap 'rm -rf "$t"' EXIT
fail=0
ok() { echo "PASS: $1"; }
ko() { echo "FAIL: $1"; fail=1; }

r=$t/ws/repo-a; mkdir -p "$r/debian" "$r/src" "$r/libs" "$r/vendor/x"
cat > "$r/src/elastix.php" <<'EOF'
<?php
/*
  | The contents of this file are subject to the General Public License  |
  | (GPL) Version 2 (the "License"); you may not use this file except in |
*/
EOF
printf '# either version 2 of the License, or\n# (at your option) any later version.\n# GNU General Public License\n' > "$r/src/a.sh"
printf '// GNU General Public License, either version 3 of the License, or\n// (at your option) any later version.\n' > "$r/src/b.js"
printf '/* GNU General Public License, either version 3 of the License, or later. */\n' > "$r/src/f3.php"
printf '# GNU Affero General Public License version 3\n' > "$r/src/c.py"
printf '# GNU Affero General Public License, version 3 or any later version\n' > "$r/src/d.py"
printf '/* GNU Lesser General Public License */\n' > "$r/src/e.c"
printf "// License for all code of this module can be found in the license file inside the module directory\n" > "$r/src/m.php"
printf '/* SPDX-License-Identifier: MIT */\n' > "$r/src/s.js"
printf 'echo hello\n' > "$r/src/none.sh"
printf 'not counted\n' > "$r/src/readme.txt"
printf '/* GPL (GPL) Version 2 General Public License */\n' > "$r/libs/skip.php"
printf '/* skipped */\n' > "$r/vendor/x/skip.js"
mkdir -p "$t/ws/no-debian"; printf 'x\n' > "$t/ws/no-debian/x.sh"

out=$(python3 "$here/header_count.py" "$t/ws"); rc=$?
want='repo-a files=10 GPL-2: 1, GPL-2+: 1, GPL-3+: 2, AGPL-3: 1, AGPL-3+: 1, LGPL: 1, LICENSE-file: 1, other: 1 none=1'
[ $rc -eq 0 ] && ok "exit 0" || ko "exit $rc"
grep -qxF "$want" <<<"$out" && ok "one file per form, libs/ and vendor/ skipped" || ko "row: $out"
grep -q '^no-debian' <<<"$out" && ko "repository without debian/ counted" || ok "repository without debian/ not counted"
grep -q '^total repos=1 files=10 ' <<<"$out" && ok "total line" || ko "total: $out"
python3 "$here/header_count.py" "$t/ws" no-debian | grep -qx 'no-debian files=1 - none=1' \
    && ok "named repository counted" || ko "named repository"
python3 "$here/header_count.py" >/dev/null 2>&1; rc=$?
[ $rc -eq 2 ] && ok "no argument: usage, exit 2" || ko "no argument: exit $rc"
[ $fail -eq 0 ] && echo "ALL PASS"
exit $fail
