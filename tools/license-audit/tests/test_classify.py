import classify as C
import config as CFG
import headers as H
import provenance as P

G2L = "/* Copyright (C) 2010 Palosanto Solutions S. A.\n * GNU General Public License as published by the Free Software Foundation; either version 2\n * of the License, or (at your option) any later version. */\n"


def prov(t=0, o=0, first="2026-11-14", last="2026-11-20"):
    return P.Provenance(commits=t + o, tlania_commits=t, other_commits=o, added_by_tlania=(o == 0),
                        first_tlania=first if t else None, last_tlania=last if t else None)


def cls(path, data, p, mode="100644", ctx=None):
    cfg = CFG.load(None)
    ctx = ctx or C.RepoContext(name="r", trust_history=True, license_files={})
    return C.classify_file(path, data, mode, p, cfg, ctx)


def test_A_inherited_unmodified():
    r = cls("a.c", (G2L + "int x;\n").encode(), prov(0, 3))
    assert (r.category, r.license, r.action) == ("A", "GPL-2.0-or-later", "none")


def test_B_inherited_modified_is_eligible():
    r = cls("a.c", (G2L + "int x;\n").encode(), prov(2, 3))
    assert r.category == "B" and r.action == "insert-header" and r.eligible


def test_C_original_tlania_no_header():
    r = cls("a.py", b"print(1)\n", prov(2, 0))
    assert r.category == "C" and r.action == "insert-header" and r.eligible


def test_C_requires_trusted_history():
    ctx = C.RepoContext(name="r", trust_history=False, license_files={})
    assert cls("a.py", b"print(1)\n", prov(2, 0), ctx=ctx).category == "L"


def test_L_no_header_inherited_never_assigned():
    r = cls("a.py", b"print(1)\n", prov(1, 4))
    assert r.category == "L" and r.license is None and r.action == "none"


def test_L_provenance_unavailable():
    assert cls("a.py", b"print(1)\n", None).category == "L"


def test_L_ambiguous_license_text():
    r = cls("a.c", b"/* Copyright 2010 Foo. Released under the GPL. */\nint x;\n", prov(1, 1))
    assert r.category == "L" and r.license is None


def test_L_pointer_header():
    r = cls("a.php", b"<?php\n/* License for all code of this FreePBX module can be found in the license file inside the module directory */\n", prov(1, 1))
    assert r.category == "L" and r.reason == "license-pointer"


def test_M_conflict_in_header():
    d = b"/* Copyright 2010 Foo. GNU General Public License version 2 only; GNU General Public License version 3 only. */\n"
    assert cls("a.c", d, prov(1, 1)).category == "M"


def test_M_module_license_contradiction():
    ctx = C.RepoContext(name="r", trust_history=True, license_files={"core": "GPL-3.0"})
    hdr = b"/* Copyright 2010 Foo. GNU General Public License version 2 of the License, only */\n"
    assert cls("core/etc/a.c", hdr, prov(1, 1), ctx=ctx).category == "M"
    ok = (G2L + "int x;\n").encode()   # v2 o posterior es compatible con un archivo de licencia v3
    assert cls("core/etc/a.c", ok, prov(1, 1), ctx=ctx).category == "B"


def test_M_configured_path():
    cfg = CFG.load(None)
    cfg["contradiction_globs"] = {"r": ["core/etc/*.conf"]}
    ctx = C.RepoContext(name="r", trust_history=True, license_files={})
    r = C.classify_file("core/etc/http.conf", b"; x\n", "100644", prov(1, 1), cfg, ctx)
    assert r.category == "M"


def test_non_source_categories():
    assert cls("framework/html/libs/smarty/Smarty.php", b"<?php\n", prov(1, 1)).category == "D"
    assert cls("LICENSE", b"GNU GENERAL PUBLIC LICENSE\n", prov(1, 1)).category == "G"
    assert cls("NOTICE", b"x\n", prov(1, 1)).category == "G"
    assert cls("docs/a.md", b"# x\n", prov(1, 0)).category == "H"
    assert cls("img/a.png", b"\x89PNG\r\n\x1a\n\x00", prov(1, 0)).category == "E"
    assert cls("sound/a.wav", b"RIFF", prov(1, 0)).category == "E"
    assert cls("debian/rules", b"#!/usr/bin/make -f\n", prov(1, 0)).category == "J"
    assert cls(".github/workflows/x.yml", b"on: push\n", prov(1, 0)).category == "K"
    assert cls("a/package-lock.json", b"{}\n", prov(1, 0)).category == "F"
    assert cls("a/x.min.js", b"x", prov(1, 0)).category == "F"
    assert cls("a/data.csv", b"a,b\n", prov(1, 0)).category == "I"
    assert cls("a/link", b"x", prov(1, 0), mode="120000").category == "I"
    assert not cls("docs/a.md", b"# x\n", prov(1, 0)).eligible


def test_already_compliant_no_action():
    blk = H.render_modified("c", "\n", ["Copyright (C) 2010 Foo"], "GPL-2.0-or-later", "2026", None, None, ("Evert Daniel Romero Garrido", "tlaniapbx@gmail.com"))
    r = cls("a.c", (blk + "\n/* Copyright (C) 2010 Foo\n GNU General Public License version 2, or any later version */\nint x;\n").encode(), prov(1, 1))
    assert r.category == "B" and r.action == "none" and r.reason == "already-compliant"


def test_original_license_resolution():
    recs = [C.FileRecord(path="a", category="A", license="GPL-2.0-only"), C.FileRecord(path="b", category="B", license="MIT")]
    assert C.resolve_original_license(recs, "auto") is None   # hay código GPL-2.0-only: se necesita una decisión documentada
    assert C.resolve_original_license(recs[1:], "auto") == "GPL-3.0-or-later"
    assert C.resolve_original_license(recs, "GPL-2.0-or-later") == "GPL-2.0-or-later"


def test_B_without_original_holder_lines_stays_B_after_header():
    src = b"/* GNU General Public License as published by the Free Software Foundation; either version 2\n * of the License, or (at your option) any later version. */\nint x;\n"
    r1 = cls("a.c", src, prov(1, 1))
    assert r1.category == "B"
    info = H.analyze(src, "c")
    blk = H.render_modified("c", "\n", [], r1.license, "2026", "2026-11-14", "2026-11-14", ("Evert Daniel Romero Garrido", "tlaniapbx@gmail.com"))
    r2 = cls("a.c", H.insert_header(src, info, blk), prov(1, 1))
    assert (r2.category, r2.action) == ("B", "none")
