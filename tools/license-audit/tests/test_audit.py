import hashlib
import json
import os
import subprocess
import sys

import audit as A
from conftest import OTHER, TLANIA

G2L = ("/* Copyright (C) 2010 Palosanto Solutions S. A.\n * GNU General Public License as published by the Free Software Foundation; either version 2\n"
       " * of the License, or (at your option) any later version. */\n")
HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def tree_digest(path):
    out = hashlib.sha256()
    for root, dirs, files in os.walk(path):
        dirs[:] = sorted(d for d in dirs if d != ".git")
        for f in sorted(files):
            p = os.path.join(root, f)
            out.update(p.encode())
            out.update(b"L" + os.readlink(p).encode() if os.path.islink(p) else open(p, "rb").read() + str(os.stat(p).st_mode).encode())
    return out.hexdigest()


def build(repo):
    repo.write("lib/a.php", "<?php\n" + G2L + "$a = 1;\n")
    repo.write("lib/b.c", G2L + "int x;\n", mode=0o755)
    repo.write("lib/crlf.php", "<?php\r\n" + G2L.replace("\n", "\r\n") + "echo 1;\r\n")
    repo.write("untouched.c", G2L + "int u;\n")
    repo.write("lib/nohdr.sh", "#!/bin/bash\necho hi\n")
    repo.write("img/logo.png", b"\x89PNG\r\n\x1a\n\x00\x01")
    repo.write("data/x.json", "{}\n")
    repo.commit("import", OTHER, "2017-05-31")
    os.symlink("a.php", os.path.join(repo.path, "lib", "link.php"))
    repo.commit("link", OTHER, "2017-06-01")
    repo.write("lib/a.php", "<?php\n" + G2L + "$a = 2;\n")
    repo.write("lib/b.c", G2L + "int y;\n", mode=0o755)
    repo.write("lib/crlf.php", "<?php\r\n" + G2L.replace("\n", "\r\n") + "echo 2;\r\n")
    repo.commit("tlania edits", TLANIA, "2026-11-14")
    repo.write("lib/nohdr.sh", "#!/bin/bash\necho hello\n")
    repo.write("lib/new.py", "print(1)\n")
    repo.write("data/y.json", "{}\n")
    repo.write("data/y.json", "{}\n")
    repo.commit("tlania new", TLANIA, "2026-11-20")


def run(*args):
    return subprocess.run([sys.executable, "-I", os.path.join(HERE, "audit.py"), *args], capture_output=True, text=True)


def test_dry_run_is_default_and_changes_nothing(repo, tmp_path):
    build(repo)
    before = tree_digest(repo.path)
    out = tmp_path / "out"
    r = run("--patch-dir", str(out), "--report-dir", str(out), repo.path)
    assert r.returncode == 0, r.stderr
    assert tree_digest(repo.path) == before
    assert repo.git("status", "--porcelain") == ""
    patch = (out / "repo.patch").read_text()
    assert "lib/a.php" in patch and "lib/new.py" in patch and "untouched.c" not in patch
    assert "YYYY-MM-DD" not in patch and "2026-11-14" in patch
    # el parche se aplica sin conflictos (solo verificación)
    subprocess.run(["git", "-C", repo.path, "apply", "--check", str(out / "repo.patch")], check=True)


def test_apply_only_B_C_and_preserves_everything(repo, tmp_path):
    build(repo)
    mode_b = os.stat(os.path.join(repo.path, "lib/b.c")).st_mode
    png = open(os.path.join(repo.path, "img/logo.png"), "rb").read()
    r = run("--apply", repo.path)
    assert r.returncode == 0, r.stderr
    changed = set(repo.git("status", "--porcelain", "-uall").split("\n")) - {""}
    paths = {l[3:] for l in changed}
    assert paths == {"lib/a.php", "lib/b.c", "lib/crlf.php", "lib/new.py", "data/y.json.license"}
    assert os.stat(os.path.join(repo.path, "lib/b.c")).st_mode == mode_b
    assert open(os.path.join(repo.path, "img/logo.png"), "rb").read() == png
    assert os.path.islink(os.path.join(repo.path, "lib/link.php"))
    crlf = open(os.path.join(repo.path, "lib/crlf.php"), "rb").read()
    assert crlf.startswith(b"<?php\r\n/*\r\n") and b"\n" not in crlf.replace(b"\r\n", b"")
    a = open(os.path.join(repo.path, "lib/a.php")).read()
    assert a.startswith("<?php\n") and "SPDX-License-Identifier: GPL-2.0-or-later" in a
    assert "SPDX-FileCopyrightText: Copyright (C) 2010 Palosanto Solutions S. A." in a
    assert "Evert Daniel Romero Garrido <tlaniapbx@gmail.com>" in a and "$a = 2;" in a
    assert "SPDX-License-Identifier: GPL-3.0-or-later" in open(os.path.join(repo.path, "lib/new.py")).read()
    # todo el código sin cambios, solo adiciones en el diff
    diff = repo.git("diff", "--numstat")
    assert all(line.split("\t")[1] == "0" for line in diff.strip().split("\n") if line)


def test_second_run_is_idempotent(repo, tmp_path):
    build(repo)
    run("--apply", repo.path)
    repo.commit("headers", TLANIA, "2026-11-28")
    digest = tree_digest(repo.path)
    r = run("--apply", repo.path)
    assert r.returncode == 0
    assert tree_digest(repo.path) == digest
    assert repo.git("status", "--porcelain") == ""
    assert "changes: 0" in r.stdout


def test_categories_and_blocked_stable_across_runs(repo, tmp_path):
    build(repo)
    repo.write("lib/nohdr2.h", "#define X 1\n")   # un archivo heredado sin encabezado permanece en L
    repo.commit("more", OTHER, "2026-11-21")
    first = run("--report-dir", str(tmp_path / "r1"), repo.path).stdout
    run("--apply", repo.path)
    repo.commit("headers", TLANIA, "2026-11-28")
    second = run("--report-dir", str(tmp_path / "r2"), repo.path)
    assert "blocked/rejected: 0" in second.stdout and "changes: 0" in second.stdout
    c = lambda d: {f["path"]: f["category"] for f in json.loads((tmp_path / d / "repo.json").read_text())["files"]}
    c1, c2 = c("r1"), c("r2")
    assert all(c1[k] == c2[k] for k in c1)


def test_refuses_output_dir_inside_repo(repo):
    build(repo)
    r = run("--patch-dir", os.path.join(repo.path, "patches"), repo.path)
    assert r.returncode != 0 and "inside" in r.stderr
    assert not os.path.exists(os.path.join(repo.path, "patches"))


def test_apply_and_dry_run_are_exclusive(repo):
    build(repo)
    assert run("--apply", "--dry-run", repo.path).returncode != 0


def test_apply_refuses_dirty_tree(repo):
    build(repo)
    repo.write("lib/a.php", "<?php\n" + G2L + "$a = 3;\n")
    r = run("--apply", repo.path)
    assert r.returncode != 0 and "dirty" in r.stderr


def test_reports_json_csv_spdx(repo, tmp_path):
    build(repo)
    out = tmp_path / "rep"
    r = run("--report-dir", str(out), repo.path)
    assert r.returncode == 0, r.stderr
    j = json.loads((out / "repo.json").read_text())
    cats = {f["path"]: f["category"] for f in j["files"]}
    assert cats["lib/a.php"] == "B" and cats["lib/new.py"] == "C" and cats["untouched.c"] == "A"
    assert cats["lib/nohdr.sh"] == "L" and cats["img/logo.png"] == "E"
    assert j["summary"]["by_category"]["B"] == 3
    csv = (out / "repo.csv").read_text().splitlines()
    assert csv[0].startswith("path,category,license")
    spdx = json.loads((out / "repo.spdx.json").read_text())
    assert spdx["spdxVersion"] == "SPDX-2.3"
    fl = {f["fileName"]: f for f in spdx["files"]}
    assert fl["./untouched.c"]["licenseInfoInFiles"] == ["GPL-2.0-or-later"]
    assert fl["./lib/nohdr.sh"]["licenseInfoInFiles"] == ["NOASSERTION"]


def test_validation_failure_blocks_apply(repo, monkeypatch):
    build(repo)
    import headers
    orig = headers.insert_header
    monkeypatch.setattr(headers, "insert_header", lambda d, i, b: orig(d, i, b).replace(b"$a = 2;", b"$a = 9;"))
    recs = A.audit_repo(repo.path, A.CFG.load(None), apply=True)
    a = [r for r in recs if r.path == "lib/a.php"][0]
    assert a.action == "rejected" and "token" in " ".join(a.problems) or a.problems
    assert "$a = 2;" in open(os.path.join(repo.path, "lib/a.php")).read()


def test_latin1_holder_and_no_trailing_newline_roundtrip(repo, tmp_path):
    hdr = b"/* Copyright (c) 2011 Patrick Matth\xe4i\n * GNU General Public License version 2 or any later version */\nint x;"
    repo.write("a.c", hdr)
    repo.commit("import", OTHER, "2017-05-31")
    repo.write("a.c", hdr + b" /* edit */")
    repo.commit("edit", TLANIA, "2026-11-14")
    out = tmp_path / "p"
    r = run("--patch-dir", str(out), repo.path)
    assert r.returncode == 0, r.stderr
    subprocess.run(["git", "-C", repo.path, "apply", "--check", str(out / "repo.patch")], check=True)
    assert run("--apply", repo.path).returncode == 0
    new = open(os.path.join(repo.path, "a.c"), "rb").read()
    assert b"SPDX-FileCopyrightText: Copyright (c) 2011 Patrick Matth\xe4i\n" in new
    assert new.endswith(hdr[hdr.index(b"/* Copyright"):] + b" /* edit */")


def test_gpl2_only_repo_blocks_original_license_decision(repo, tmp_path):
    only = b"/* Copyright (c) 1997 Palosanto\n * General Public License (GPL) Version 2 (the License) */\nint x;\n"
    repo.write("old.c", only)
    repo.commit("import", OTHER, "2017-05-31")
    repo.write("new.py", "print(1)\n")
    repo.commit("tlania", TLANIA, "2026-11-20")
    out = tmp_path / "rep"
    r = run("--report-dir", str(out), repo.path)
    j = json.loads((out / "repo.json").read_text())
    rec = {f["path"]: f for f in j["files"]}
    assert rec["old.c"]["license"] == "GPL-2.0-only"
    assert rec["new.py"]["category"] == "C" and rec["new.py"]["action"] == "blocked"
    assert "needs-license-decision" in rec["new.py"]["reason"]


BOX = ("<?php\n/*\n  +--------------------------+\n  | Copyright (c) 2006 Palosanto Solutions S. A.   |\n"
       "  | GNU General Public License version 2 or any later version |\n  +--------------------------+\n*/\n$a = 1;\n")


def test_boxed_header_applied_with_holder_banner_and_issabel_line(repo, tmp_path):
    repo.write("a.php", BOX)
    repo.commit("import", OTHER, "2017-05-31")
    repo.write("a.php", BOX.replace("$a = 1", "$a = 2"))
    repo.commit("edit", TLANIA, "2026-11-14")
    cfgf = tmp_path / "c.yaml"
    cfgf.write_text("issabel_derived_repos: [repo]\n")
    assert run("--config", str(cfgf), "--apply", repo.path).returncode == 0
    new = open(os.path.join(repo.path, "a.php")).read()
    assert "SPDX-FileCopyrightText: Copyright (c) 2006 Palosanto Solutions S. A.\n" in new
    assert " * Tlania PBX\n" in new and "Based on Issabel 5" in new


def test_holder_not_carried_is_blocked_not_silent(repo, monkeypatch):
    repo.write("a.php", BOX)
    repo.commit("import", OTHER, "2017-05-31")
    repo.write("a.php", BOX.replace("$a = 1", "$a = 2"))
    repo.commit("edit", TLANIA, "2026-11-14")
    import headers
    orig = headers.render_modified
    monkeypatch.setattr(headers, "render_modified", lambda lang, nl, holders, *a, **k: orig(lang, nl, [], *a, **k))
    rec = [r for r in A.audit_repo(repo.path, A.CFG.load(None)) if r.path == "a.php"][0]
    assert rec.action == "blocked" and "original-holder-not-carried" in rec.reason
