import validate as V
import headers as H

ID = ("Evert Daniel Romero Garrido", "tlaniapbx@gmail.com")
OLD = b"<?php\n/* Copyright 2010 Foo\n   GNU General Public License version 2 or any later version */\n$a = 1; // keep\n"


def good_new():
    info = H.analyze(OLD, "php")
    blk = H.render_modified("php", "\n", ["Copyright 2010 Foo"], "GPL-2.0-or-later", "2026", None, None, ID)
    return H.insert_header(OLD, info, blk)


def test_valid_insertion_passes():
    assert V.validate_change(OLD, good_new(), "php") == []


def test_code_change_rejected_S18():
    new = good_new().replace(b"$a = 1;", b"$a = 2;")
    assert any("token" in p or "insertion" in p for p in V.validate_change(OLD, new, "php"))


def test_original_notice_removed_rejected():
    new = good_new().replace(b"Copyright 2010 Foo\n   GNU", b"GNU")
    assert V.validate_change(OLD, new, "php")


def test_comment_only_edit_in_original_block_rejected():
    new = good_new().replace(b"any later version */", b"version */")
    assert V.validate_change(OLD, new, "php")


def test_insert_must_be_comment_only():
    info = H.analyze(OLD, "php")
    new = H.insert_header(OLD, info, "echo 'x';\n")
    assert any("comment" in p for p in V.validate_change(OLD, new, "php"))


def test_duplicated_header_rejected():
    new = good_new()
    again = H.insert_header(new, H.analyze(new, "php"),
                            H.render_modified("php", "\n", [], "GPL-2.0-or-later", "2026", None, None, ID))
    assert any("duplicate" in p for p in V.validate_change(new, again, "php"))


def test_line_endings_mixed_rejected():
    old = b"<?php\r\n/* Copyright 2010 Foo */\r\necho 1;\r\n"
    new = old.replace(b"<?php\r\n", b"<?php\r\n/*\n * x\n */\n\n")
    assert any("newline" in p for p in V.validate_change(old, new, "php"))


def test_shebang_and_bom_must_stay():
    old = b"#!/bin/sh\n# Copyright 2010 Foo\necho 1\n"
    new = b"# N\n\n" + old
    assert V.validate_change(old, new, "bash")
    old = b"\xef\xbb\xbf<?php\necho 1;\n"
    assert V.validate_change(old, b"\xef\xbb\xbf<?php\n/*\n * N\n */\n\necho 1;\n", "php") == []
    assert V.validate_change(old, b"<?php\n/*\n * N\n */\n\necho 1;\n", "php")


def test_idempotent_second_pass_is_noop():
    new = good_new()
    info = H.analyze(new, "php")
    assert info.has_tlania_header
    assert V.is_idempotent(new, "php")


def test_tokens_ignore_leading_comments_only():
    a = b"<?php\n/* c1 */\n$x = 1; /* inline stays */\n"
    b_ = b"<?php\n/* other */\n/* c2 */\n$x = 1; /* inline stays */\n"
    assert V.tokens(a, "php") == V.tokens(b_, "php")
    assert V.tokens(a, "php") != V.tokens(a.replace(b"stays", b"gone"), "php")


def test_original_holder_not_carried_rejected():
    old = b"<?php\n/*\n  | Copyright (c) 2006 Palosanto Solutions S. A.   |\n  | GNU General Public License version 2 or any later version |\n*/\n$a = 1;\n"
    info = H.analyze(old, "php")
    blk = H.render_modified("php", "\n", [], "GPL-2.0-or-later", "2026", "2026-11-14", "2026-11-14", ID)  # holders lost
    problems = V.validate_change(old, H.insert_header(old, info, blk), "php")
    assert any(p.startswith("original-holder-not-carried") for p in problems)
    ok = H.render_modified("php", "\n", info.holders, "GPL-2.0-or-later", "2026", "2026-11-14", "2026-11-14", ID)
    assert V.validate_change(old, H.insert_header(old, info, ok), "php") == []


def test_two_original_comment_blocks_survive_insertion():
    old = b"<?php\n/* Copyright 2010 Foo */\n\n/* GNU General Public License version 2 or any later version */\n$a = 1;\n"
    info = H.analyze(old, "php")
    blk = H.render_modified("php", "\n", info.holders, "GPL-2.0-or-later", "2026", "2026-11-14", "2026-11-14", ID)
    assert V.validate_change(old, H.insert_header(old, info, blk), "php") == []


def test_blank_line_before_original_notice_rejected():
    info = H.analyze(OLD, "php")
    blk = H.render_modified("php", "\n", ["Copyright 2010 Foo"], "GPL-2.0-or-later", "2026", None, None, ID)
    bad = H.insert_header(OLD, info, blk + "\n")
    assert any("blank line" in p for p in V.validate_change(OLD, bad, "php"))
