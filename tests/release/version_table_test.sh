#!/bin/bash
# shellcheck disable=SC2015  # ok/bad always return 0
# version_table_test.sh: tools/release/version-table.py prints the release-notes version table
# from an ISO's packages.tsv (counts per origin, key component versions, netinst and snapshot)
# and, with --run, the guest's captured outputs; without them it says the table rests on the
# package versions. It never prints the local pool path of the header.
#   bash tests/release/version_table_test.sh
set -u
d=$(cd "$(dirname "$0")/../.." && pwd)
gen=$d/tools/release/version-table.py
fx=$d/tests/release/fixtures/version-table
pass=0 failed=0
ok()  { pass=$((pass + 1)); echo "ok   - $*"; }
bad() { failed=$((failed + 1)); echo "FAIL - $*"; }
has() { grep -qF -- "$2" <<<"$1" && ok "$3" || bad "$3: missing '$2'"; }
hasnt() { grep -qF -- "$2" <<<"$1" && bad "$3: found '$2'" || ok "$3"; }

out=$(python3 "$gen" "$fx/packages.tsv" 2>&1); rc=$?
[ "$rc" = 0 ] && ok "packages.tsv only: exit 0" || bad "packages.tsv only: exit $rc: $out"
has "$out" 'tlania-9.9.9-alpha.1-amd64.iso' "ISO name from the header"
has "$out" '| `debian` | 2 |' "count of origin debian"
has "$out" '| `debian-security` | 3 |' "count of origin debian-security"
has "$out" '| `tlania` | 3 |' "count of origin tlania"
has "$out" '| Total | 8 |' "total count"
has "$out" '| Asterisk | `tlania-asterisk` | `24.9.9-1` | `tlania` |' "tlania-asterisk row"
has "$out" '| PHP | `php8.4` | `8.4.99-1~deb13u1` | `debian-security` |' "php8.4 row"
has "$out" '| MariaDB | `mariadb-server` | `1:11.8.99+ds-0+deb13u1` | `debian` |' "mariadb-server row"
has "$out" '| Núcleo | `linux-image-amd64` | `6.12.999-1` | `debian-security` |' "linux-image-amd64 row"
has "$out" '| Metapaquete de Tlania | `tlania` | `9.9.9~alpha1` | `tlania` |' "tlania row"
has "$out" '| Roundcube | `roundcube` | no está en la ISO |' "a component missing from the ISO is reported"
has "$out" '`debian-13.9.0-amd64-netinst.iso`' "netinst from the header"
has "$out" 'snapshot.debian.org 20990101T000000Z' "Debian snapshot from the header"
has "$out" 'No capturado en un sistema instalado: `asterisk -V`, `php -v`, `mariadb --version`, `uname -r`' \
    "without --run every guest output is reported as not captured"
hasnt "$out" 'pool-in' "the local pool path of the header is not printed"

out=$(python3 "$gen" "$fx/packages.tsv" --run "$fx/run" 2>&1); rc=$?
[ "$rc" = 0 ] && ok "with --run: exit 0" || bad "with --run: exit $rc: $out"
has "$out" 'ejecución `run`' "the run dir is named by its basename"
has "$out" '| `asterisk -V` | `Asterisk 24.9.9 built by fixture` |' "asterisk -V output"
has "$out" '| `php -v` | `PHP 8.4.99 (cli) (built: Jan  1 2099) (NTS)` |' "first line of php -v"
has "$out" '| `uname -r` | `6.12.999+deb13-amd64` |' "uname -r from versions.txt, ssh warning skipped"
has "$out" 'No capturado en un sistema instalado: `mariadb --version`;' "only the missing output is reported"
hasnt "$out" "$fx" "no absolute fixture path in the output"

out=$(python3 "$gen" "$fx/bad-columns.tsv" 2>&1); rc=$?
[ "$rc" = 2 ] && ok "a row with fewer than 6 columns: exit 2" || bad "bad columns: exit $rc"
has "$out" 'expected 6 tab-separated columns' "the bad row is named"
out=$(python3 "$gen" "$fx/missing.tsv" 2>&1); rc=$?
[ "$rc" = 2 ] && ok "a missing packages.tsv: exit 2" || bad "missing file: exit $rc"

echo "RESUMEN: PASS=$pass FAIL=$failed"
[ "$failed" = 0 ]
