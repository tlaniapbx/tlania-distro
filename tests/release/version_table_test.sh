#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# shellcheck disable=SC2015,SC2016  # ok/bad always return 0; Markdown backticks in expected text, not command substitution
# version_table_test.sh: tools/release/version-table.py imprime la tabla de versiones de las notas de release
# a partir del packages.tsv de una ISO (conteos por origen, versiones de componentes clave, netinst y snapshot)
# y, con --run, las salidas capturadas del invitado; sin ellas dice que la tabla se basa en las versiones
# de paquetes. Nunca imprime la ruta local del pool del encabezado.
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

# --fill: los marcadores de artefacto de las notas de release se llenan desde packages.tsv y la ISO.
# Fixture: el encabezado y las filas de componentes del packages.tsv real de la ISO candidata 0.1.0-alpha.2
# (compilada el 2026-11-23), copiados tal cual (separados por tabuladores); la ISO es un archivo de relleno.
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
cat >"$tmp/packages.tsv" <<'TSV'
# packages.tsv: every package on tlania-0.1.0-alpha.2-amd64.iso (T17.1b), one row per .deb, tab-separated:
# name, version, origin (debian | debian-security | tlania), sha256, source, source version
# netinst: debian-13.8.0-amd64-netinst.iso sha512 825d85a068532854f81c2d99a1890d8dfa969beeafd2ace976d86fb22ca5a3b0e4012f8b681682e668db3b883bd5f4e3dcdbdb2685f945a27aef0230558eaadb
# debian: snapshot.debian.org 20261123T160000Z, trixie Release Sat, 21 Nov 2026 09:15:44 UTC; trixie-security Release Mon, 23 Nov 2026 14:12:46 UTC
# tlania: local pool pool-in (build-host path not recorded)
# install set: tlania
# pool publications: aptly tlania-iso-20261123T221211Z, debian-iso-20261123T221211Z
base-files	13.8+deb13u8	debian	f5a0546098f38bad5843380521781fe7214e5a283d3bed63f79c505545f262af	base-files	13.8+deb13u8
linux-image-amd64	6.12.118-1	debian-security	1ecc6404fe1a87c42c47875ea2d29f908dda96f9c2b1e675f52e8ba7c3db473a	linux-signed-amd64	6.12.118+1
mariadb-server	1:11.8.9+ds-0+deb13u1	debian	0995f9607243a5ef203a95446ab86b9b6306c9fdee63b25c9645e75be5905f3b	mariadb	1:11.8.9+ds-0+deb13u1
php8.4	8.4.28-1~deb13u1	debian-security	b2646fe5e0ade9fb7322ff3ca1e90e6fb86e6cd9e97ad0a78f038b7c30616d96	php8.4	8.4.28-1~deb13u1
php8.4-fpm	8.4.28-1~deb13u1	debian-security	5e5fae88368670fc0cc6357ef8abfa7dcfb2532670953daff745eeb121141c16	php8.4	8.4.28-1~deb13u1
roundcube	1.6.21+dfsg-0+deb13u1	debian-security	8ccc7e48e3eee70e7620698ccf892e444c76cc2fe83b45bb354284db54401963	roundcube	1.6.21+dfsg-0+deb13u1
tlania	0.1.0~alpha2	tlania	4c2cfc7646c2a6a75d718bd4d310893d66125876599643e940db949206bc81c1	tlania-release	0.1.0~alpha2
tlania-asterisk	24.0.0-11	tlania	a374025d7f645ec754b7ae06b70253dd18e3ca9b1779700801eff77619e90d97	tlania-asterisk	24.0.0-11
tlania-release	0.1.0~alpha2	tlania	088d4e18df0422030989d65ed9cd5201997534d86a52b13bbb3bf980cf2cdb0e	tlania-release	0.1.0~alpha2
TSV
mkdir "$tmp/iso"
printf 'stand-in ISO\n' >"$tmp/iso/tlania-0.1.0-alpha.2-amd64.iso"
isosum=$(sha256sum "$tmp/iso/tlania-0.1.0-alpha.2-amd64.iso" | cut -d' ' -f1)
cat >"$tmp/notes.md" <<'MD'
Fecha: `<<T20.7: fecha de publicación>>` · Versión: `<<T20.7: versión del producto>>` · Etiqueta: `<<T20.7: etiqueta>>`

<<T20.7: tabla de versiones>>

| `<<T20.7: nombre de la ISO>>` | `<<T20.7: suma SHA-256 de la ISO>>` |
Descarga: `<<T20.7: URL de descarga>>`.
MD
out=$(cd "$tmp" && python3 "$gen" packages.tsv --iso iso/tlania-0.1.0-alpha.2-amd64.iso --fill notes.md 2>"$tmp/err"); rc=$?
err=$(cat "$tmp/err")
[ "$rc" = 0 ] && ok "--fill: exit 0" || bad "--fill: exit $rc: $err"
has "$out" 'Versión: `0.1.0-alpha.2`' "product version from tlania-release 0.1.0~alpha2"
# una revisión de empaquetado "+N" de tlania-release es la misma versión de producto; "+" necesita dígitos
sed 's/^tlania-release\t0\.1\.0~alpha2\t/tlania-release\t0.1.0~alpha2+1\t/' "$tmp/packages.tsv" >"$tmp/packages-rev.tsv"
outr=$(cd "$tmp" && python3 "$gen" packages-rev.tsv --iso iso/tlania-0.1.0-alpha.2-amd64.iso --fill notes.md 2>&1)
has "$outr" 'Versión: `0.1.0-alpha.2`' "product version from the packaging revision 0.1.0~alpha2+1"
has "$outr" 'Etiqueta: `v0.1.0-alpha.2`' "tag from the packaging revision"
sed 's/^tlania-release\t0\.1\.0~alpha2\t/tlania-release\t0.1.0~alpha2+x\t/' "$tmp/packages.tsv" >"$tmp/packages-bad.tsv"
if (cd "$tmp" && python3 "$gen" packages-bad.tsv --iso iso/tlania-0.1.0-alpha.2-amd64.iso --fill notes.md) >/dev/null 2>&1; then
    bad "version 0.1.0~alpha2+x accepted"; else ok "version 0.1.0~alpha2+x refused"; fi
has "$out" 'Etiqueta: `v0.1.0-alpha.2`' "tag from the product version"
has "$out" '| `tlania-0.1.0-alpha.2-amd64.iso` | `'"$isosum"'` |' "ISO name and its SHA-256"
has "$out" '<!-- generado por tools/release/version-table.py: no editar a mano -->' "table block opens"
has "$out" '<!-- fin de la tabla generada -->' "table block closes"
has "$out" '| `debian` | 2 |' "alpha.2 rows: count of debian"
has "$out" '| `debian-security` | 4 |' "alpha.2 rows: count of debian-security"
has "$out" '| Total | 9 |' "alpha.2 rows: total"
has "$out" '| Asterisk | `tlania-asterisk` | `24.0.0-11` | `tlania` |' "alpha.2 tlania-asterisk row"
has "$out" '| MariaDB | `mariadb-server` | `1:11.8.9+ds-0+deb13u1` | `debian` |' "alpha.2 mariadb-server row"
has "$out" '`debian-13.8.0-amd64-netinst.iso`' "alpha.2 netinst"
has "$out" 'Fecha: `<<T20.7: fecha de publicación>>`' "a marker no artifact holds is kept"
has "$out" 'Descarga: `<<T20.7: URL de descarga>>`.' "the download URL marker is kept"
hasnt "$out" '<<T20.7: tabla de versiones>>' "the table marker is replaced"
hasnt "$out" '<<T20.7: suma SHA-256' "the checksum marker is replaced"
has "$err" '<<T20.7: fecha de publicación>>' "the markers left are listed on stderr"
hasnt "$out" "$tmp" "no absolute path in the filled notes"

cp "$tmp/iso/tlania-0.1.0-alpha.2-amd64.iso" "$tmp/iso/tlania-0.1.0-alpha.3-amd64.iso"
out=$(cd "$tmp" && python3 "$gen" packages.tsv --iso iso/tlania-0.1.0-alpha.3-amd64.iso --fill notes.md 2>&1); rc=$?
[ "$rc" = 2 ] && ok "--fill with an ISO other than the one in packages.tsv: exit 2" || bad "ISO mismatch: exit $rc"
has "$out" 'tlania-0.1.0-alpha.2-amd64.iso' "the ISO named by packages.tsv is quoted"

printf '%064d  tlania-0.1.0-alpha.2-amd64.iso\n' 0 >"$tmp/iso/SHA256SUMS"
out=$(cd "$tmp" && python3 "$gen" packages.tsv --iso iso/tlania-0.1.0-alpha.2-amd64.iso --fill notes.md 2>&1); rc=$?
[ "$rc" = 2 ] && ok "--fill with a SHA256SUMS that disagrees with the ISO: exit 2" || bad "SHA256SUMS mismatch: exit $rc"
has "$out" 'SHA256SUMS' "the disagreeing SHA256SUMS is named"
printf '%s  tlania-0.1.0-alpha.2-amd64.iso\n' "$isosum" >"$tmp/iso/SHA256SUMS"
out=$(cd "$tmp" && python3 "$gen" packages.tsv --iso iso/tlania-0.1.0-alpha.2-amd64.iso --fill notes.md 2>&1); rc=$?
[ "$rc" = 0 ] && ok "--fill with an agreeing SHA256SUMS: exit 0" || bad "SHA256SUMS agree: exit $rc: $out"

out=$(cd "$tmp" && python3 "$gen" packages.tsv --fill notes.md 2>&1); rc=$?
[ "$rc" = 2 ] && ok "--fill without --iso: exit 2" || bad "--fill without --iso: exit $rc"

# Una compilación SOLO DE LABORATORIO (build-iso.sh --lab-key: tlania-<v>-lab-only-amd64.iso, lab-only-packages.tsv,
# lab-only-SHA256SUMS) nunca llena las notas de release; el rechazo explica por qué.
mkdir "$tmp/lab"
sed '1s/tlania-0.1.0-alpha.2-amd64.iso/tlania-0.1.0-alpha.2-lab-only-amd64.iso/' "$tmp/packages.tsv" >"$tmp/lab/lab-only-packages.tsv"
printf 'stand-in lab ISO\n' >"$tmp/lab/tlania-0.1.0-alpha.2-lab-only-amd64.iso"
(cd "$tmp/lab" && sha256sum tlania-0.1.0-alpha.2-lab-only-amd64.iso >lab-only-SHA256SUMS)
out=$(cd "$tmp/lab" && python3 "$gen" lab-only-packages.tsv --iso tlania-0.1.0-alpha.2-lab-only-amd64.iso --fill "$tmp/notes.md" 2>&1); rc=$?
[ "$rc" = 2 ] && ok "--fill with a LAB ONLY ISO: exit 2" || bad "lab-only ISO: exit $rc"
has "$out" 'LAB ONLY' "the lab-only refusal names the LAB ONLY build"
hasnt "$out" 'Etiqueta' "the lab-only refusal prints no notes"
out=$(cd "$tmp/lab" && python3 "$gen" lab-only-packages.tsv 2>&1); rc=$?
[ "$rc" = 0 ] && has "$out" '`tlania-0.1.0-alpha.2-lab-only-amd64.iso`' "the table alone still reads a lab-only packages.tsv" || bad "lab-only table: exit $rc"

# Las notas de release mismas. Se llenaron al publicarse, así que no queda ningún marcador en
# ellas: --fill no encuentra nada que reemplazar y las imprime tal cual, y la tabla de versiones que
# llevan es un único bloque generado (nunca el marcador, nunca filas escritas a mano fuera del bloque) cuyo
# total es la suma de sus filas por origen.
notes=$d/docs/release/notes-0.1.0-alpha.md
out=$(cd "$tmp" && python3 "$gen" packages.tsv --iso iso/tlania-0.1.0-alpha.2-amd64.iso \
      --fill "$notes" 2>/dev/null); rc=$?
[ "$rc" = 0 ] && ok "notes-0.1.0-alpha.md: --fill exit 0" || bad "notes: --fill exit $rc"
left=$(grep -o '<<T20\.7: [^>]*>>' "$notes" | LC_ALL=C sort -u | tr '\n' ' ')
[ -z "$left" ] && [ "$out" = "$(cat "$notes")" ] \
    && ok "notes: published, no marker left and --fill changes nothing" || bad "notes: markers left: ${left:-none, but --fill changed the published notes}"
block=$(awk '/^<!-- generado por tools\/release\/version-table.py: no editar a mano -->$/ { opened++; on = 1; next }
             /^<!-- fin de la tabla generada -->$/ { closed++; on = 0; next }
             on { print }
             END { print "blocks " opened + 0 " " closed + 0 }' "$notes")
sum=$(awk -F'|' '/^\| `(debian|debian-security|tlania)` \| [0-9]+ \|$/ { s += $3 } END { print s + 0 }' <<<"$block")
[ "$sum" -gt 0 ] && has "$block" "| Total | $sum |" "notes: the version table is generated into the notes" \
    || bad "notes: the version table is generated into the notes: missing the rows per origin"
[ "$(tail -n 1 <<<"$block")" = "blocks 1 1" ] && [ "$(grep -c '^| Total | ' "$notes")" = 1 ] \
    && ok "notes: the version table is one generated block, not hand-written numbers" || bad "notes: the generated table block is missing, repeated, not closed, or a Total row sits outside it"

echo "RESUMEN: PASS=$pass FAIL=$failed"
[ "$failed" = 0 ]
