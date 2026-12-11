import re

import pytest

import headers as H

LANG_FILES = {
    "php": "a.php", "js": "a.js", "ts": "a.ts", "css": "a.css", "scss": "a.scss", "python": "a.py",
    "bash": "a.sh", "perl": "a.pl", "c": "a.c", "cpp": "a.cpp", "java": "A.java", "sql": "a.sql",
    "lua": "a.lua", "html": "a.html", "xml": "a.xml", "yaml": "a.yml", "ini": "a.ini",
    "apache": "httpd.apache", "nginx": "a.nginx", "systemd": "a.service", "asterisk": "etc/asterisk/a.conf",
    "makefile": "Makefile", "dockerfile": "Dockerfile", "markdown": "a.md", "debian": "debian/rules",
    "smarty": "a.tpl",
}


def test_license_rule_later_clause():
    text = "either version 2 of the License, or\n(at your option) any later version."
    f = H.detect_license("GNU General Public License " + text)
    assert (f.status, f.spdx) == ("decided", "GPL-2.0-or-later")


def test_license_rule_version2_without_later_is_only():
    f = H.detect_license("General Public License (GPL) Version 2 (the License)")
    assert (f.status, f.spdx) == ("decided", "GPL-2.0-only")


def test_license_rule_no_text_never_assigned():
    f = H.detect_license("Just a comment about the module")
    assert f.spdx is None and f.status == "none"


def test_license_rule_conflict():
    f = H.detect_license("GNU General Public License version 2 only. Also GNU General Public License version 3 only")
    assert f.status == "conflict" and f.spdx is None


def test_license_rule_gpl_without_version_is_ambiguous():
    f = H.detect_license("This file is distributed under the GPL.")
    assert f.status == "ambiguous" and f.spdx is None


@pytest.mark.parametrize("text,spdx", [
    ("Permission to use, copy, modify, and/or distribute this software for any purpose with or without fee", "ISC"),
    ("Permission is hereby granted, free of charge, to any person obtaining a copy", "MIT"),
    ("GNU Lesser General Public License version 2.1 or (at your option) any later version", "LGPL-2.1-or-later"),
    ("GNU Affero General Public License version 3 or any later version", "AGPL-3.0-or-later"),
    ("SPDX-License-Identifier: Apache-2.0", "Apache-2.0"),
])
def test_license_detection_families(text, spdx):
    assert H.detect_license(text).spdx == spdx


def test_holders_verbatim_and_filtered():
    src = ("/* x\n * Copyright (c) 2009 Kalle Olavi Niemitalo.\n * Copyright (c) 2011 Patrick Matthäi\n"
           " * provided that the above copyright notice and this permission notice appear\n */\ncode\n").encode()
    info = H.analyze(src, "c")
    assert info.holders == ["Copyright (c) 2009 Kalle Olavi Niemitalo.", "Copyright (c) 2011 Patrick Matthäi"]


@pytest.mark.parametrize("lang,rel", LANG_FILES.items())
def test_render_per_language(lang, rel):
    assert H.lang_for(rel, b"") == lang
    block = H.render_modified(lang, "\n", ["Copyright (c) 2009 A. Person"], "GPL-2.0-or-later",
                              "2026", "2026-11-14", "2026-11-27", ("Evert Daniel Romero Garrido", "tlaniapbx@gmail.com"))
    assert "SPDX-FileCopyrightText: Copyright (c) 2009 A. Person" in block
    assert "SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>" in block
    assert "SPDX-License-Identifier: GPL-2.0-or-later" in block
    assert "YYYY" not in block and not re.search(r"\bv?\d+\.\d+\.\d+\b", block)
    # el bloque generado es íntegramente sintaxis de comentario: analizarlo como encabezado encuentra el aviso
    info = H.analyze(("" if lang != "php" else "<?php\n").encode() + block.encode() + b"\n", lang)
    assert info.has_tlania_header
    assert info.license.spdx == "GPL-2.0-or-later"


def test_no_dates_no_line():
    block = H.render_modified("c", "\n", [], "MIT", "2026", None, None, ("E", "e@x"))
    assert "2026-" not in block and "None" not in block and "first modification" not in block


def test_original_header_has_no_original_holders():
    block = H.render_original("python", "\n", "GPL-3.0-or-later", "2026", ("Evert Daniel Romero Garrido", "tlaniapbx@gmail.com"))
    assert "SPDX-License-Identifier: GPL-3.0-or-later" in block and block.startswith("# ")


def test_insert_preserves_prologue_python():
    src = b"#!/usr/bin/env python3\n# -*- coding: utf-8 -*-\n# Copyright 2010 Foo\n# any later version GNU General Public License version 2\nimport os\n"
    info = H.analyze(src, "python")
    out = H.insert_header(src, info, "# NEW\n")
    assert out.startswith(b"#!/usr/bin/env python3\n# -*- coding: utf-8 -*-\n# NEW\n# Copyright 2010 Foo")
    assert out.endswith(b"import os\n")


def test_insert_php_open_tag_bom_crlf():
    src = b"\xef\xbb\xbf<?php\r\n/* Copyright 2010 Foo\r\n GPL */\r\necho 1;\r\n"
    info = H.analyze(src, "php")
    assert info.bom and info.newline == "\r\n"
    block = H.render_modified("php", info.newline, ["Copyright 2010 Foo"], "GPL-2.0-only", "2026", None, None, ("E", "e@x"))
    out = H.insert_header(src, info, block)
    assert out.startswith(b"\xef\xbb\xbf<?php\r\n/*\r\n * SPDX") or b"<?php\r\n/*" in out[:20]
    assert b"\n" not in out.replace(b"\r\n", b"")
    assert out.endswith(b"/* Copyright 2010 Foo\r\n GPL */\r\necho 1;\r\n")


def test_php_without_plain_open_tag_unsupported():
    assert H.analyze(b"<html>\n<?php echo 1; ?>\n", "php").unsupported
    assert H.analyze(b"<?php // x\necho 1;\n", "php").unsupported


def test_xml_declaration_and_doctype_and_charset_and_dockerfile_directive():
    assert H.insert_header(b'<?xml version="1.0"?>\n<a/>\n', H.analyze(b'<?xml version="1.0"?>\n<a/>\n', "xml"), "<!--\nN\n-->\n").startswith(b'<?xml version="1.0"?>\n<!--')
    s = b'@charset "UTF-8";\na{}\n'
    assert H.insert_header(s, H.analyze(s, "css"), "/*\n N\n */\n").startswith(b'@charset "UTF-8";\n/*')
    s = b"# syntax=docker/dockerfile:1\nFROM x\n"
    assert H.insert_header(s, H.analyze(s, "dockerfile"), "# N\n").startswith(b"# syntax=docker/dockerfile:1\n# N")
    s = b"<!DOCTYPE html>\n<html></html>\n"
    assert H.insert_header(s, H.analyze(s, "html"), "<!--\nN\n-->\n").startswith(b"<!DOCTYPE html>\n<!--")


def test_php_attribute_is_not_a_comment():
    info = H.analyze(b"<?php\n#[Attr]\nclass A {}\n", "php")
    assert info.region is None or info.region[0] == info.region[1]


def test_terminator_inside_text_refused():
    with pytest.raises(H.HeaderError):
        H.render_modified("c", "\n", ["Copyright 2010 a */ b"], "MIT", "2026", None, None, ("E", "e@x"))
    with pytest.raises(H.HeaderError):
        H.render_modified("xml", "\n", ["Copyright 2010 a -- b"], "MIT", "2026", None, None, ("E", "e@x"))


def test_no_comment_formats_use_sidecar():
    assert H.lang_for("data/a.json", b"{}") is None
    assert H.lang_for("etc/packetbl.conf", b"x=1\n") is None  # .conf desconocido: nunca se adivina el carácter de comentario
    side = H.render_sidecar("GPL-3.0-or-later", "2026", ("Evert Daniel Romero Garrido", "tlaniapbx@gmail.com"))
    assert side == (b"SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>\n"
                    b"SPDX-License-Identifier: GPL-3.0-or-later\n")


def test_lang_by_shebang_and_extension():
    assert H.lang_for("usr/bin/tool", b"#!/bin/bash\n") == "bash"
    assert H.lang_for("x/agi/tool.agi", b"#!/usr/bin/php\n<?php\n") == "php"
    assert H.lang_for("a/b.pm", b"") == "perl"
    assert H.lang_for("x.unknownext", b"") is None


BOXED = b"""<?php
/* vim: set expandtab tabstop=4 softtabstop=4 shiftwidth=4:
  +----------------------------------------------------------------------+
  | Issabel version 4.0.4                                                |
  +----------------------------------------------------------------------+
  | Copyright (c) 2006 Palosanto Solutions S. A.                         |
  | Copyright (c) 2021 Issabel Foundation                                |
  | Copyright (C) 2009, 2010 Bandwith.com                                |
  +----------------------------------------------------------------------+
  | The contents of this file are subject to the General Public License  |
  | (GPL) Version 2 (the "License"); you may not use this file except in |
  | compliance with the License.                                         |
  +----------------------------------------------------------------------+
  | The Initial Developer of the Original Code is PaloSanto Solutions    |
  +----------------------------------------------------------------------+
  $Id: x.php,v 1.0 Exp $*/
$a = 1;
"""


def test_boxed_holders_extracted_verbatim():
    info = H.analyze(BOXED, "php")
    assert info.holders == [
        "Copyright (c) 2006 Palosanto Solutions S. A.",
        "Copyright (c) 2021 Issabel Foundation",
        "Copyright (C) 2009, 2010 Bandwith.com",
        "The Initial Developer of the Original Code is PaloSanto Solutions",
    ]
    assert info.license.spdx == "GPL-2.0-only"


def test_hash_and_slash_box_variants():
    src = b"#!/bin/sh\n# +------------+\n# | Copyright (c) 2010 Foo Inc. |\n# +------------+\n# * Copyright 2011 Bar\n// Copyright 2012 Baz\n"
    assert H.analyze(src, "bash").holders == ["Copyright (c) 2010 Foo Inc.", "Copyright 2011 Bar"]


def test_modified_header_carries_every_boxed_holder_and_banner():
    info = H.analyze(BOXED, "php")
    blk = H.render_modified("php", "\n", info.holders, "GPL-2.0-only", "2026", "2026-11-14", "2026-11-14",
                            ("Evert Daniel Romero Garrido", "tlaniapbx@gmail.com"), issabel_derived=True)
    for h in info.holders:
        assert "SPDX-FileCopyrightText: " + h + "\n" in blk
    lines = blk.split("\n")
    i = lines.index(" * Tlania PBX")
    assert lines[i + 1:i + 4] == [" * Open Source IP Telephony and Unified Communications",
                                  " * https://github.com/tlaniapbx", " * Based on Issabel 5"]
    assert blk.index("Modifications Copyright") > blk.index("Based on Issabel 5")
    assert blk.index("SPDX-FileCopyrightText") > blk.index("Modifications Copyright")


def test_based_on_issabel_only_for_derived_repos():
    args = ("c", "\n", [], "MIT", "2026", "2026-11-14", "2026-11-14", ("E", "e@x"))
    assert "Based on Issabel 5" not in H.render_modified(*args)
    assert "Tlania PBX" in H.render_modified(*args)
    assert "Based on Issabel 5" in H.render_modified(*args, issabel_derived=True)


ID = ("Evert Daniel Romero Garrido", "tlaniapbx@gmail.com")
ADJ = {
    "php": (b"<?php\n/* Copyright 2010 Foo\n * GNU General Public License version 2 or later */\n$a=1;\n", "php"),
    "python": (b"#!/usr/bin/python3\n# Copyright 2010 Foo\n# GNU General Public License version 2 or later\nimport os\n", "python"),
    "bash": (b"#!/bin/bash\n# Copyright 2010 Foo\n# GNU General Public License version 2 or later\necho 1\n", "bash"),
    "c": (b"/* Copyright 2010 Foo\n * GNU General Public License version 2 or later */\nint x;\n", "c"),
    "xml": (b'<?xml version="1.0"?>\n<!-- Copyright 2010 Foo\n GNU General Public License version 2 or later -->\n<a/>\n', "xml"),
    "html": (b"<!DOCTYPE html>\n<!-- Copyright 2010 Foo\n GNU General Public License version 2 or later -->\n<p/>\n", "html"),
    "sql": (b"-- Copyright 2010 Foo\n-- GNU General Public License version 2 or later\nSELECT 1;\n", "sql"),
    "asterisk": (b"; Copyright 2010 Foo\n; GNU General Public License version 2 or later\n[general]\n", "asterisk"),
}


@pytest.mark.parametrize("key", ADJ)
def test_inserted_block_adjacent_to_original_notice(key):
    src, lang = ADJ[key]
    info = H.analyze(src, lang)
    blk = H.render_modified(lang, "\n", info.holders, "GPL-2.0-or-later", "2026", "2026-11-14", "2026-11-14", ID, issabel_derived=True)
    out = H.insert_header(src, info, blk).decode()
    orig_first = src.decode().split("\n")[[l.lstrip(" ").startswith(("/*", "#", "<!--", "--", ";", " Copyright")) and "Copyright 2010" in l for l in src.decode().split("\n")].index(True)]
    lines = out.split("\n")
    i = lines.index(orig_first)
    assert lines[i - 1].strip() != "", "blank line between inserted block and original notice"
    assert lines[i - 1].strip() in ("*/", "-->", "#", "--", ";") or lines[i - 1].lstrip().startswith(("#", "--", ";")) or lines[i - 1].strip().endswith(("*/", "-->"))


def test_blank_line_kept_after_block_only_when_no_original_notice():
    src = b"int x;\n"
    info = H.analyze(src, "c")
    out = H.insert_header(src, info, H.render_original("c", "\n", "MIT", "2026", ID)).decode()
    assert out.endswith(" */\n\nint x;\n")


def test_license_rule_invalid_version_is_never_an_identifier():
    # "@version 2.6.4" junto a una mención de LGPL es la versión de un script, no la versión de una licencia
    f = H.detect_license("This library is under the LGPL.\n@version 2.6.4\n")
    assert f.spdx != "LGPL-2.6-only" and not (f.spdx or "").startswith("LGPL-2.6")
    assert f.status != "decided"


def test_license_rule_valid_lgpl_version_still_decided():
    f = H.detect_license("GNU Lesser General Public License as published by the Free Software Foundation; "
                       "either version 2.1 of the License, or (at your option) any later version.")
    assert f.spdx == "LGPL-2.1-or-later"

