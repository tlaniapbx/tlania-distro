# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later

"""Pruebas de ci/check.py, la compuerta de licencias sin deuda nueva, contra repositorios git temporales."""
import json
import os
import subprocess
import sys

import pytest

from conftest import OTHER, TLANIA

CHECK = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "ci", "check.py")
WRONG = "tania" + "pbx@gmail.com"  # la dirección mal escrita que la compuerta debe mantener fuera
GPL2 = "# Copyright (C) 2010 Someone\n# SPDX-License-Identifier: GPL-2.0-only\n"
TL = ("# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>\n"
      "# SPDX-License-Identifier: GPL-3.0-or-later\n")


def run(repo, *args, base="main"):
    cmd = [sys.executable, "-I", CHECK, "--repo", repo.path,
           "--baseline", os.path.join(repo.path, "..", "baseline.json")]
    if base:
        cmd += ["--base", base]
    r = subprocess.run(cmd + list(args), capture_output=True, text=True)
    return r.returncode, r.stdout + r.stderr


def rules(out):
    return {line.split()[1] for line in out.splitlines() if line.startswith("VIOLATION ")}


@pytest.fixture
def base(repo):
    repo.write("a.py", GPL2 + "x = 1\n")
    repo.write("b.py", TL + "y = 1\n")
    repo.commit("base", OTHER, "2020-01-01")
    repo.git("checkout", "-q", "-b", "work")
    return repo


def change(repo, rel, text):
    repo.write(rel, text)
    repo.commit("change " + rel, TLANIA, "2026-11-21")


def test_clean_pr_passes(base):
    change(base, "c.py", TL + "z = 1\n")
    code, out = run(base)
    assert code == 0, out


def test_rule_a_spdx_removed(base):
    change(base, "a.py", "# Copyright (C) 2010 Someone\nx = 1\n")
    code, out = run(base)
    assert code == 1 and "a" in rules(out), out


def test_rule_b_copyright_line_removed(base):
    change(base, "a.py", "# SPDX-License-Identifier: GPL-2.0-only\nx = 1\n")
    code, out = run(base)
    assert code == 1 and "b" in rules(out) and "a" not in rules(out), out


def test_rule_b_ignores_a_deleted_file(base):
    # Un archivo borrado por completo deja de distribuirse: sus avisos no cuentan como eliminados.
    os.remove(os.path.join(base.path, "b.py"))
    base.commit("delete b.py", TLANIA, "2026-11-21")
    code, out = run(base)
    assert code == 0 and "b" not in rules(out), out


def test_rule_b_still_flags_a_kept_file_next_to_a_deleted_one(base):
    os.remove(os.path.join(base.path, "b.py"))
    base.write("a.py", "# SPDX-License-Identifier: GPL-2.0-only\nx = 1\n")
    base.commit("delete b.py, edit a.py", TLANIA, "2026-11-21")
    code, out = run(base)
    assert code == 1 and "VIOLATION b a.py" in out and "b.py" not in out, out


def test_rule_c_identifier_changed(base):
    change(base, "a.py", GPL2.replace("GPL-2.0-only", "MIT") + "x = 1\n")
    code, out = run(base)
    assert code == 1 and "c" in rules(out), out


def test_rule_c_adding_an_identifier_keeps_the_original(base):
    change(base, "a.py", GPL2 + "# SPDX-License-Identifier: GPL-3.0-or-later\nx = 1\n")
    code, out = run(base)
    assert code == 0, out


def test_rule_d_new_file_without_spdx_fails(base):
    change(base, "new.py", "print(1)\n")
    code, out = run(base)
    assert code == 1 and "d" in rules(out), out


def test_rule_d_sidecar_or_reuse_toml_covers_new_file(base):
    base.write("logo.bin", "\x00\x01")
    base.write("logo.bin.license", TL)
    base.write("data/x.json", "{}")
    base.write("REUSE.toml", 'version = 1\n[[annotations]]\npath = "data/**"\n'
               'SPDX-FileCopyrightText = "2026 X"\nSPDX-License-Identifier = "CC0-1.0"\n')
    base.commit("covered", TLANIA, "2026-11-21")
    code, out = run(base)
    assert code == 0, out


def test_rule_e_wrong_email_in_added_line(base):
    change(base, "c.py", TL + "# contact " + WRONG + "\n")
    code, out = run(base)
    assert code == 1 and "e" in rules(out), out


def test_rule_e_allowlist_for_tool_and_history_tests(base):
    change(base, "tools/license-audit/x.py", TL + "# " + WRONG + "\n")
    code, out = run(base)
    assert code == 0, out


def test_rule_e_allowlist_for_audit_reports(base):
    # los reportes de auditoría documentan la dirección mal escrita como hallazgo
    change(base, "reports/license-audit/x.py", TL + "# wrong address: " + WRONG + "\n")
    code, out = run(base)
    assert code == 0, out


def test_rule_e_still_flags_other_paths(base):
    change(base, "docs/other.md", "contact " + WRONG + "\n")
    code, out = run(base)
    assert code == 1 and "e" in rules(out), out


HTML_HEADER = ("<!--\nCopyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>\n\n"
               "SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>\n"
               "SPDX-License-Identifier: GPL-3.0-or-later\n-->\n\n")


def test_rule_d_multiline_html_comment_header_counts(base):
    change(base, "doc.md", HTML_HEADER + "# Title\n")
    code, out = run(base)
    assert code == 0, out


def test_rule_a_spdx_removed_from_multiline_html_comment(base):
    base.git("checkout", "-q", "main")
    change(base, "doc.md", HTML_HEADER + "# Title\n")
    base.git("checkout", "-q", "work")
    base.git("merge", "-q", "main")
    change(base, "doc.md", HTML_HEADER.replace("SPDX-License-Identifier: GPL-3.0-or-later\n", "") + "# Title\n")
    code, out = run(base)
    assert code == 1 and "a" in rules(out), out


def test_rule_d_spdx_text_outside_a_comment_still_fails(base):
    change(base, "doc.md", "# Title\n\nSPDX-License-Identifier: GPL-3.0-or-later\n")
    code, out = run(base)
    assert code == 1 and "d" in rules(out), out


def test_rule_f_duplicate_tlania_header(base):
    change(base, "c.py", TL + TL + "z = 1\n")
    code, out = run(base)
    assert code == 1 and "f" in rules(out), out


def test_baseline_absorbs_existing_debt_only(base):
    base.write("old.py", "print(0)\n")
    base.commit("debt", TLANIA, "2026-11-21")
    code, out = run(base, base=None)
    assert code == 1 and "d" in rules(out)
    code, out = run(base, "--update-baseline", base=None)
    assert code == 0, out
    data = json.load(open(os.path.join(base.path, "..", "baseline.json")))
    assert data["violations"] == ["d|old.py"]
    code, out = run(base, base=None)
    assert code == 0, out
    change(base, "newer.py", "print(2)\n")
    code, out = run(base, base=None)
    assert code == 1 and "newer.py" in out and "old.py" not in out


def test_baseline_never_hides_diff_rules(base):
    change(base, "a.py", "x = 1\n")
    run(base, "--update-baseline")
    code, out = run(base)
    assert code == 1 and "a" in rules(out), out


def test_unknown_base_is_an_error(base):
    code, out = run(base, base="nope")
    assert code == 2


def test_gate_never_writes_to_the_repository(base):
    change(base, "c.py", "print(1)\n")
    before = base.git("status", "--porcelain", "--ignored")
    run(base)
    assert base.git("status", "--porcelain", "--ignored") == before
