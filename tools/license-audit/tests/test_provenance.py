# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later

import provenance as P
from conftest import OTHER, TLANIA

IDENT = {"names": ["Evert Daniel Romero Garrido"], "emails": ["tlaniapbx@gmail.com", "taniapbx@gmail.com"]}


def test_dates_come_from_tlania_commits_only(repo):
    repo.write("a.php", "<?php\n1;\n")
    repo.commit("import", OTHER, "2017-05-31")
    repo.write("a.php", "<?php\n2;\n")
    repo.commit("tlania 1", TLANIA, "2026-11-14")
    repo.write("a.php", "<?php\n3;\n")
    repo.commit("tlania 2", ("Evert Daniel Romero Garrido", "taniapbx@gmail.com"), "2026-11-27")
    repo.write("b.php", "<?php\n")
    repo.commit("only others", OTHER, "2018-01-01")
    h = P.load_history(repo.path, IDENT)
    a = h["a.php"]
    assert (a.first_tlania, a.last_tlania, a.tlania_commits, a.other_commits) == ("2026-11-14", "2026-11-27", 2, 1)
    b = h["b.php"]
    assert b.tlania_commits == 0 and b.first_tlania is None and b.other_commits == 1


def test_rename_history_followed(repo):
    body = "line %d\n" * 1
    repo.write("old/a.php", "".join("<?php // line %d\n" % i for i in range(30)))
    repo.commit("import", OTHER, "2017-05-31")
    repo.git("mv", "old/a.php", "new/a.php") if (repo.write("new/.keep", "") or True) else None
    repo.commit("move", TLANIA, "2026-11-16")
    h = P.load_history(repo.path, IDENT)
    assert h["new/a.php"].other_commits == 1 and h["new/a.php"].tlania_commits == 1
    f = P.follow_history(repo.path, "new/a.php", IDENT)
    assert (f.other_commits, f.tlania_commits, f.first_tlania) == (1, 1, "2026-11-16")


def test_not_a_repo_is_unavailable(tmp_path):
    assert P.load_history(str(tmp_path), IDENT) is None
