# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later

"""Cargador de configuración: config.yaml mediante PyYAML cuando está disponible, si no un pequeño analizador de un subconjunto de YAML."""
import copy
import os
import re

DEFAULT_PATH = os.path.join(os.path.dirname(os.path.abspath(__file__)), "config.yaml")


def _scalar(s):
    s = s.strip()
    if s == "":
        return None
    if s[0] in "'\"" and s[-1] == s[0] and len(s) >= 2:
        inner = s[1:-1]
        return inner.replace("''", "'") if s[0] == "'" else inner.encode().decode("unicode_escape") if "\\" in inner else inner
    if s.startswith("["):
        return _flow_list(s)
    if s.startswith("{"):
        return _flow_map(s)
    low = s.lower()
    if low in ("true", "yes"):
        return True
    if low in ("false", "no"):
        return False
    if low in ("null", "~"):
        return None
    if re.fullmatch(r"-?\d+", s):
        return int(s)
    return s


def _split_flow(inner):
    parts, depth, cur, q = [], 0, "", None
    for ch in inner:
        if q:
            cur += ch
            if ch == q:
                q = None
        elif ch in "'\"":
            q = ch
            cur += ch
        elif ch in "[{":
            depth += 1
            cur += ch
        elif ch in "]}":
            depth -= 1
            cur += ch
        elif ch == "," and depth == 0:
            parts.append(cur)
            cur = ""
        else:
            cur += ch
    if cur.strip():
        parts.append(cur)
    return parts


def _flow_list(s):
    return [_scalar(p) for p in _split_flow(s.strip()[1:-1])]


def _flow_map(s):
    out = {}
    for p in _split_flow(s.strip()[1:-1]):
        k, _, v = p.partition(":")
        out[_scalar(k)] = _scalar(v)
    return out


def _strip_comment(line):
    q = None
    for i, ch in enumerate(line):
        if q:
            if ch == q:
                q = None
        elif ch in "'\"":
            q = ch
        elif ch == "#" and (i == 0 or line[i - 1] in " \t"):
            return line[:i]
    return line


def _split_key(text):
    if text[:1] in "'\"":
        end = text.index(text[0], 1)
        return text[1:end], text[end + 1:].lstrip()[1:]
    k, _, v = text.partition(":")
    return k.strip(), v


def mini_yaml(text):
    """Analiza el subconjunto de YAML que usa config.yaml: mapas anidados, listas de bloque/flujo, escalares."""
    rows = []
    for raw in text.split("\n"):
        line = _strip_comment(raw).rstrip()
        if line.strip():
            rows.append((len(line) - len(line.lstrip(" ")), line.strip()))

    def block(i, indent):
        if rows[i][1].startswith("- "):
            out = []
            while i < len(rows) and rows[i][0] == indent and rows[i][1].startswith("- "):
                out.append(_scalar(rows[i][1][2:]))
                i += 1
            return out, i
        out = {}
        while i < len(rows) and rows[i][0] == indent:
            k, v = _split_key(rows[i][1])
            i += 1
            if v.strip():
                out[k] = _scalar(v)
            elif i < len(rows) and rows[i][0] > indent:
                out[k], i = block(i, rows[i][0])
            elif i < len(rows) and rows[i][0] == indent and rows[i][1].startswith("- "):
                out[k], i = block(i, indent)
            else:
                out[k] = None
        return out, i

    return block(0, rows[0][0])[0] if rows else {}


def load(path=None):
    """Carga la configuración (valores por omisión del config.yaml incluido, luego sobrescrituras opcionales)."""
    def read(p):
        text = open(p, encoding="utf-8").read()
        try:
            import yaml
            return yaml.safe_load(text) or {}
        except ImportError:
            return mini_yaml(text)

    cfg = read(DEFAULT_PATH)
    if path and os.path.abspath(path) != DEFAULT_PATH:
        cfg = _merge(cfg, read(path))
    return copy.deepcopy(cfg)


def _merge(base, over):
    for k, v in over.items():
        base[k] = _merge(base[k], v) if isinstance(v, dict) and isinstance(base.get(k), dict) else v
    return base
