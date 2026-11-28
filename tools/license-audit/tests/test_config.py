# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later

import config as CFG


def test_default_config_loads_and_has_official_identity():
    cfg = CFG.load(None)
    assert cfg["identity"]["email"] == "tlaniapbx@gmail.com"
    assert cfg["identity"]["name"] == "Evert Daniel Romero Garrido"
    assert cfg["eligible_categories"] == ["B", "C"]


def test_fallback_parser_matches_pyyaml():
    yaml = __import__("pytest").importorskip("yaml")
    text = open(CFG.DEFAULT_PATH, encoding="utf-8").read()
    assert CFG.mini_yaml(text) == yaml.safe_load(text)


def test_mini_yaml_basics():
    assert CFG.mini_yaml("a: 1\nb: [x, 'y z']\nc:\n  - p\n  - q\nd:\n  e: true\n  f: null  # c\n") == {
        "a": 1, "b": ["x", "y z"], "c": ["p", "q"], "d": {"e": True, "f": None}}
