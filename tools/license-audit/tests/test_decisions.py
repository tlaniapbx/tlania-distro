"""--decisions: los archivos de veredicto desbloquean archivos que necesitan decisión de licencia; solo encabezados."""
import json
import os
import subprocess
import sys

import pytest

import audit as A
import headers as H
import validate as V
from conftest import OTHER, TLANIA

HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ONLY = b"/* Copyright (c) 1997 Palosanto\n * General Public License (GPL) Version 2 (the License) */\nint x;\n"
ID = ("Evert Daniel Romero Garrido", "tlaniapbx@gmail.com")
HEAD = "path\tverdict\tevidence\tupstream_path\n"


def run(*args):
    return subprocess.run([sys.executable, "-I", os.path.join(HERE, "audit.py"), *args], capture_output=True, text=True)


def build(repo):
    repo.write("old.c", ONLY)
    repo.commit("import", OTHER, "2017-05-31")
    repo.write("orig.php", "<?php\n$a = 1;\n")
    repo.write("tools/orig.sh", "#!/bin/bash\n# helper: prints hi\necho hi\n")
    repo.write("data/orig.json", "{}\n")
    repo.write("inh.php", "<?php\n$b = 1;\n")
    repo.write("unc.py", "print(1)\n")
    repo.write("unlisted.py", "print(2)\n")
    repo.commit("tlania", TLANIA, "2026-11-20")


def verdicts(tmp_path, rows, name="repo"):
    d = tmp_path / "dec"
    d.mkdir(exist_ok=True)
    (d / (name + ".verdict.tsv")).write_text(HEAD + "".join("\t".join(r) + "\n" for r in rows))
    return str(d)


ROWS = [("orig.php", "ORIGINAL", "no upstream", ""), ("tools/orig.sh", "ORIGINAL", "e", ""),
        ("data/orig.json", "ORIGINAL", "e", ""), ("inh.php", "INHERITED", "same as upstream", "x/inh.php"),
        ("unc.py", "UNCLEAR", "similar", "")]


def cfg_file(tmp_path, derived=True):
    f = tmp_path / "c.yaml"
    f.write_text("issabel_derived_repos: [%s]\n" % ("repo" if derived else "other"))
    return str(f)


def recs(repo, tmp_path, rows=ROWS, derived=True, apply=False):
    cfg = A.CFG.load(cfg_file(tmp_path, derived))
    return {r.path: r for r in A.audit_repo(repo.path, cfg, apply=apply, decisions_dir=verdicts(tmp_path, rows))}


def test_config_decided_original_license():
    assert A.CFG.load(None)["decided_original_license"] == "GPL-2.0-or-later"


def test_without_decisions_everything_stays_blocked(repo, tmp_path):
    build(repo)
    r = {x.path: x for x in A.audit_repo(repo.path, A.CFG.load(None))}
    for p in ("orig.php", "inh.php", "unc.py", "unlisted.py", "data/orig.json"):
        assert r[p].action == "blocked" and "needs-license-decision" in r[p].reason


def test_unlock_original_and_keep_others_blocked(repo, tmp_path):
    build(repo)
    r = recs(repo, tmp_path)
    for p in ("orig.php", "tools/orig.sh", "data/orig.json"):
        assert r[p].action == "planned", (p, r[p].reason)
    assert "inherited-upstream" in r["inh.php"].reason and r["inh.php"].action == "blocked"
    assert "originality-unclear" in r["unc.py"].reason and r["unc.py"].action == "blocked"
    assert r["unlisted.py"].action == "blocked" and "needs-license-decision" in r["unlisted.py"].reason
    assert r["inh.php"].decision == "INHERITED" and r["inh.php"].category == "L"


def test_rendered_header_php_issabel_derived(repo, tmp_path):
    build(repo)
    recs(repo, tmp_path)
    new = dict(A.audit_repo.writes)["orig.php"].decode()
    assert new.startswith("<?php\n/*\n * Tlania PBX\n * Open Source IP Telephony and Unified Communications\n"
                          " * https://github.com/tlaniapbx\n * Based on Issabel 5\n")
    assert " * SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>\n" in new
    assert " * SPDX-License-Identifier: GPL-2.0-or-later\n */\n" in new
    flat = " ".join(l[3:] for l in new.split("\n") if l.startswith(" * "))
    assert "either version 2 of the License, or (at your option) any later version." in flat
    assert "version 3" not in new and "WITHOUT ANY WARRANTY" in new
    assert new.endswith("*/\n\n$a = 1;\n")
    assert "\n\n" not in new.split("*/")[0]          # primer bloque de comentarios contiguo (lo exige la compuerta de la herramienta de renombrado)


def test_not_derived_has_no_issabel_line(repo, tmp_path):
    build(repo)
    recs(repo, tmp_path, derived=False)
    assert "Issabel" not in dict(A.audit_repo.writes)["orig.php"].decode()


def test_adjacent_to_existing_leading_comment_and_shebang(repo, tmp_path):
    build(repo)
    recs(repo, tmp_path)
    new = dict(A.audit_repo.writes)["tools/orig.sh"].decode()
    assert new.startswith("#!/bin/bash\n# Tlania PBX\n")
    assert "# SPDX-License-Identifier: GPL-2.0-or-later\n# helper: prints hi\necho hi\n" in new


def test_sidecar_uses_decided_license(repo, tmp_path):
    build(repo)
    recs(repo, tmp_path)
    side = dict(A.audit_repo.writes)["data/orig.json.license"].decode()
    assert "SPDX-License-Identifier: GPL-2.0-or-later" in side and "2026" in side


def test_apply_then_second_run_plans_zero(repo, tmp_path):
    build(repo)
    d = verdicts(tmp_path, ROWS)
    c = cfg_file(tmp_path)
    before = open(os.path.join(repo.path, "orig.php")).read()
    r = run("--config", c, "--decisions", d, "--apply", repo.path)
    assert r.returncode == 0, r.stderr
    after = open(os.path.join(repo.path, "orig.php")).read()
    assert after.endswith(before.split("<?php\n", 1)[1]) and after.startswith("<?php\n/*")
    assert V.tokens(before.encode(), "php") == V.tokens(after.encode(), "php")
    assert os.path.isfile(os.path.join(repo.path, "data/orig.json.license"))
    assert not os.path.exists(os.path.join(repo.path, "inh.php.license"))
    assert open(os.path.join(repo.path, "inh.php")).read() == "<?php\n$b = 1;\n"
    repo.git("add", "-A")
    repo.git("commit", "-q", "-m", "x")
    r2 = run("--config", c, "--decisions", d, repo.path)
    assert "changes: 0 " in r2.stdout, r2.stdout


def test_cli_summary_counts(repo, tmp_path):
    build(repo)
    r = run("--config", cfg_file(tmp_path), "--decisions", verdicts(tmp_path, ROWS), repo.path)
    assert r.returncode == 0, r.stderr
    assert "decisions: original=3 inherited=1 unclear=1" in r.stdout and "unlisted=1" in r.stdout


def test_verdict_not_for_unblocked_or_missing_path_is_ignored(repo, tmp_path):
    build(repo)
    r = recs(repo, tmp_path, rows=ROWS + [("ghost.php", "ORIGINAL", "e", ""), ("old.c", "ORIGINAL", "e", "")])
    assert "ghost.php" not in r and r["old.c"].action != "planned"


def test_no_verdict_file_for_repo_keeps_blocked(repo, tmp_path):
    build(repo)
    cfg = A.CFG.load(None)
    d = verdicts(tmp_path, ROWS, name="another")
    r = {x.path: x for x in A.audit_repo(repo.path, cfg, decisions_dir=d)}
    assert r["orig.php"].action == "blocked"


def test_verdict_case_and_conflicting_duplicates(repo, tmp_path):
    build(repo)
    r = recs(repo, tmp_path, rows=[("orig.php", "original", "e", ""), ("inh.php", "ORIGINAL", "a", ""),
                                   ("inh.php", "INHERITED", "b", "")])
    assert r["orig.php"].action == "planned"
    assert r["inh.php"].action == "blocked" and "originality-unclear" in r["inh.php"].reason


def test_bad_verdict_or_header_is_an_error(repo, tmp_path):
    build(repo)
    d = verdicts(tmp_path, [("orig.php", "MAYBE", "e", "")])
    r = run("--decisions", d, repo.path)
    assert r.returncode == 2 and "verdict" in r.stderr
    (tmp_path / "dec" / "repo.verdict.tsv").write_text("a\tb\n")
    assert run("--decisions", str(tmp_path / "dec"), repo.path).returncode == 2
    assert run("--decisions", str(tmp_path / "nope"), repo.path).returncode == 2


def test_validate_rejects_license_mismatch_and_code_change():
    old = b"<?php\n$a = 1;\n"
    info = H.analyze(old, "php")
    blk = H.render_decided_original("php", "\n", "GPL-2.0-or-later", "2026", ID, True)
    new = H.insert_header(old, info, blk)
    assert V.validate_change(old, new, "php", expect_license="GPL-2.0-or-later") == []
    assert any("license" in p for p in V.validate_change(old, new, "php", expect_license="GPL-3.0-or-later"))
    assert V.validate_change(old, new.replace(b"$a = 1", b"$a = 2"), "php", expect_license="GPL-2.0-or-later")


def test_decided_template_license_notices():
    b = H.render_decided_original("c", "\n", "GPL-3.0-or-later", "2026", ID)
    assert "either version 3" in b and "Issabel" not in b
    with pytest.raises(H.HeaderError):
        H.render_decided_original("c", "\n", "MIT", "2026", ID)


def test_holder_false_positive_list_item():
    line = "(c) commit count per ref unchanged; the history is not rewritten."
    src = ("#!/bin/bash\n# Verifies history.\n# " + line + "\n# Copyright (c) 2010 Foo Inc.\necho 1\n").encode()
    assert H.analyze(src, "bash").holders == ["Copyright (c) 2010 Foo Inc."]
    # validate tampoco debe exigir que se conserve el elemento de lista
    old = ("#!/bin/bash\n# Verifies history.\n# " + line + "\necho 1\n").encode()
    info = H.analyze(old, "bash")
    blk = H.render_modified("bash", "\n", info.holders, "GPL-2.0-only", "2026", "2026-11-20", "2026-11-20", ID)
    assert info.holders == []
    assert not [p for p in V.validate_change(old, H.insert_header(old, info, blk), "bash") if "holder" in p]


@pytest.mark.parametrize("text", ["(c) 2010 Foo", "(C) Acme 2011", "(c)2012 Bar", "© 2012 X", "Copyright Foo"])
def test_real_holders_still_detected(text):
    src = ("# " + text + "\n# GNU General Public License version 2\necho 1\n").encode()
    assert H.analyze(src, "bash").holders == [text]
