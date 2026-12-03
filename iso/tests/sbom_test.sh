#!/bin/bash
# sbom_test.sh: iso/sbom.sh escribe un SBOM SPDX 2.3 en JSON e iso/sources-list.sh escribe SOURCES.md
# a partir de la lista de paquetes de la ISO. Necesita bash, awk, sha256sum y python3 (solo verificación de JSON).
#   bash iso/tests/sbom_test.sh
# Formato de packages.tsv (lo escribe la compilación de la ISO): una fila por paquete binario,
# separada por tabuladores: name, version, origin (debian | debian-security | tlania), sha256 del .deb,
# paquete fuente, versión de la fuente; las líneas que comienzan con # son comentarios.
set -u
d=$(cd "$(dirname "$0")/../.." && pwd)
pass=0 failed=0
ok()  { pass=$((pass + 1)); echo "ok   - $*"; }
bad() { failed=$((failed + 1)); echo "FAIL - $*"; }
sbom=$d/iso/sbom.sh
srcl=$d/iso/sources-list.sh

W=$(mktemp -d)
echo "scratch: $W"
h() { printf '%s' "$1" | sha256sum | cut -d' ' -f1; }
{
    printf '# packages.tsv fixture (sbom_test.sh)\n'
    printf 'adduser\t3.152\tdebian\t%s\tadduser\t3.152\n' "$(h a)"
    printf 'libglib2.0-0t64\t2.84.4-3~deb13u5\tdebian-security\t%s\tglib2.0\t2.84.4-3~deb13u5\n' "$(h b)"
    printf 'libc6\t2.41-12+deb13u1\tdebian\t%s\tglibc\t2.41-12+deb13u1\n' "$(h c)"
    printf 'vim\t2:9.1.1230-2+deb13u2\tdebian\t%s\tvim\t2:9.1.1230-2+deb13u2\n' "$(h d)"
    printf 'tlania-framework\t5.0.0.28\ttlania\t%s\ttlania-framework\t5.0.0.28\n' "$(h e)"
    printf 'tlaniapbx\t2.12.0.24\ttlania\t%s\ttlaniapbx\t2.12.0.24\n' "$(h f)"
    printf 'tlania-asterisk-sounds-core-es\t24.0.0-1\ttlania\t%s\ttlania-asterisk\t24.0.0-1\n' "$(h g)"
} > "$W/packages.tsv"
rows=$(grep -vc '^#' "$W/packages.tsv")

if [ ! -f "$sbom" ]; then bad "iso/sbom.sh exists"; fi
if [ ! -f "$srcl" ]; then bad "iso/sources-list.sh exists"; fi
[ "$failed" -eq 0 ] || { echo "$pass passed, $failed failed"; exit 1; }

# --- SBOM ------------------------------------------------------------------------------------
(cd "$W" && SOURCE_DATE_EPOCH=1795300000 bash "$sbom" packages.tsv) > "$W/sbom.log" 2>&1; rc=$?
out=$W/tlania-0.1.0-alpha.3-amd64.spdx.json
if [ $rc -eq 0 ] && [ -s "$out" ]; then ok "sbom.sh packages.tsv -> tlania-0.1.0-alpha.3-amd64.spdx.json"
else bad "sbom.sh packages.tsv -> tlania-0.1.0-alpha.3-amd64.spdx.json (rc=$rc)"; cat "$W/sbom.log"; fi

py() { python3 -I -c "$1" "$out"; }
if py 'import json,sys; json.load(open(sys.argv[1]))' 2>/dev/null; then ok "valid JSON"; else bad "valid JSON"; fi
if py '
import json, sys
d = json.load(open(sys.argv[1]))
assert d["spdxVersion"] == "SPDX-2.3" and d["dataLicense"] == "CC0-1.0" and d["SPDXID"] == "SPDXRef-DOCUMENT"
assert d["name"] == "tlania-0.1.0-alpha.3-amd64"
assert d["documentNamespace"].startswith("https://")
assert d["creationInfo"]["created"] == "2026-11-21T22:26:40Z", d["creationInfo"]["created"]
assert any(c.startswith("Tool: ") for c in d["creationInfo"]["creators"])
' 2>"$W/py.err"; then ok "document header: SPDX-2.3, CC0-1.0, name, namespace, created = SOURCE_DATE_EPOCH"
else bad "document header"; cat "$W/py.err"; fi
n=$(py 'import json,sys; print(len(json.load(open(sys.argv[1]))["packages"]))' 2>/dev/null)
if [ "$n" = "$rows" ]; then ok "one package entry per row ($rows)"; else bad "one package entry per row (rows=$rows, packages=${n:-?})"; fi
if py '
import json, sys, re
d = json.load(open(sys.argv[1]))
rows = [l.rstrip("\n").split("\t") for l in open(sys.argv[1].rsplit("/", 1)[0] + "/packages.tsv") if not l.startswith("#")]
ids = set()
for p, r in zip(d["packages"], rows):
    assert p["name"] == r[0] and p["versionInfo"] == r[1], (p["name"], r)
    assert p["checksums"] == [{"algorithm": "SHA256", "checksumValue": r[3]}], p["checksums"]
    want = "Organization: Tlania" if r[2] == "tlania" else "Organization: Debian"
    assert p["supplier"] == want, p["supplier"]
    assert re.fullmatch(r"SPDXRef-[A-Za-z0-9.-]+", p["SPDXID"]), p["SPDXID"]
    assert p["SPDXID"] not in ids; ids.add(p["SPDXID"])
    assert p["filesAnalyzed"] is False and p["downloadLocation"]
    assert p["sourceInfo"] == "built from source package %s %s" % (r[4], r[5]), p["sourceInfo"]
    purl = [e for e in p["externalRefs"] if e["referenceType"] == "purl"][0]["referenceLocator"]
    assert purl.startswith("pkg:deb/%s/%s@" % ("tlania" if r[2] == "tlania" else "debian", r[0])), purl
rel = [x for x in d["relationships"] if x["relationshipType"] == "DESCRIBES"]
assert len(rel) == len(rows) and all(x["spdxElementId"] == "SPDXRef-DOCUMENT" for x in rel)
' 2>"$W/py.err"; then ok "name/version/sha256/supplier/SPDXID/purl filled for every row; DESCRIBES per package"
else bad "package fields"; cat "$W/py.err"; fi
cp "$out" "$W/first.json"
(cd "$W" && SOURCE_DATE_EPOCH=1795300000 bash "$sbom" packages.tsv) >/dev/null 2>&1
if cmp -s "$out" "$W/first.json"; then ok "deterministic under SOURCE_DATE_EPOCH (identical bytes)"; else bad "deterministic under SOURCE_DATE_EPOCH"; fi
(cd "$W" && bash "$sbom" packages.tsv "$W/other.spdx.json") >/dev/null 2>&1
if [ -s "$W/other.spdx.json" ]; then ok "explicit output path honoured"; else bad "explicit output path honoured"; fi

printf 'broken\trow\n' > "$W/bad.tsv"
if (cd "$W" && bash "$sbom" bad.tsv "$W/bad.json") >/dev/null 2>&1; then bad "a row with missing columns is refused"; else ok "a row with missing columns is refused"; fi
printf 'x\t1.0\tepel\t%s\tx\t1.0\n' "$(h x)" > "$W/origin.tsv"
if (cd "$W" && bash "$sbom" origin.tsv "$W/o.json") >/dev/null 2>&1; then bad "an unknown origin is refused"; else ok "an unknown origin is refused"; fi
printf 'x"y\t1.0\tdebian\t%s\tx\t1.0\n' "$(h x)" > "$W/quote.tsv"
if (cd "$W" && bash "$sbom" quote.tsv "$W/q.json") >/dev/null 2>&1; then bad "a name outside the Debian package charset is refused"
else ok "a name outside the Debian package charset is refused"; fi

# --- SOURCES.md --------------------------------------------------------------------------------
TLANIA_TAG=v0.1.0-alpha.3 bash "$srcl" "$W/packages.tsv" > "$W/SOURCES.md" 2> "$W/srcl.err"; rc=$?
if [ $rc -eq 0 ] && [ -s "$W/SOURCES.md" ]; then ok "sources-list.sh packages.tsv -> SOURCES.md"; else bad "sources-list.sh (rc=$rc)"; cat "$W/srcl.err"; fi
tr=$(grep -cE '^\| [a-z0-9]' "$W/SOURCES.md")
if [ "$tr" = "$rows" ]; then ok "one table row per binary ($rows)"; else bad "one table row per binary (rows=$rows, table=$tr)"; fi
if grep -qF '| libglib2.0-0t64 | 2.84.4-3~deb13u5 | glib2.0 | 2.84.4-3~deb13u5 | debian-security |' "$W/SOURCES.md"; then
    ok "columns binary, version, source package, source version, origin"; else bad "columns binary, version, source package, source version, origin"; fi
if grep -qF 'https://snapshot.debian.org/package/vim/2%3A9.1.1230-2%2Bdeb13u2/' "$W/SOURCES.md" \
   && grep -qF 'https://sources.debian.org/src/glib2.0/2.84.4-3~deb13u5/' "$W/SOURCES.md"; then
    ok "Debian rows point at sources.debian.org and snapshot.debian.org for that exact version"
else bad "Debian rows point at the Debian source archive and snapshot service"; fi
if grep -qF 'https://github.com/tlaniapbx/tlaniaPBX/tree/v0.1.0-alpha.3' "$W/SOURCES.md" \
   && grep -qF 'https://github.com/tlaniapbx/tlania-asterisk/tree/v0.1.0-alpha.3' "$W/SOURCES.md" \
   && grep -qF 'tlania-13-testing' "$W/SOURCES.md"; then
    ok "Tlania rows point at the suite and the tagged repository"
else bad "Tlania rows point at the suite and the tagged repository"; fi
if grep -qF 'Tlania se distribuye con paquetes de Debian 13; Tlania no es Debian ni está respaldada por el proyecto Debian.' "$W/SOURCES.md"; then
    ok "SOURCES.md carries the D23 sentence"; else bad "SOURCES.md carries the D23 sentence"; fi
if grep -qiE 'almalinux|epel|remi' "$W/SOURCES.md"; then bad "no AlmaLinux/EPEL/Remi row"; else ok "no AlmaLinux/EPEL/Remi row"; fi
printf 'tlania-unknown\t1.0\ttlania\t%s\ttlania-unknown\t1.0\n' "$(h u)" > "$W/unk.tsv"
if TLANIA_TAG=v1 bash "$srcl" "$W/unk.tsv" >/dev/null 2>&1; then bad "a Tlania source with no known repository is refused"
else ok "a Tlania source with no known repository is refused"; fi
if bash "$srcl" "$W/packages.tsv" >/dev/null 2>&1; then bad "Tlania rows without TLANIA_TAG are refused"; else ok "Tlania rows without TLANIA_TAG are refused"; fi

echo "$pass passed, $failed failed"
[ "$failed" -eq 0 ]
