#!/usr/bin/env python3
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later

"""Compuerta de licencias sin deuda nueva (solo lectura, solo biblioteca estándar; ejecútela como ``python3 -I check.py``).

Las reglas de árbol se aplican al árbol de HEAD y se comparan con una línea base versionada de deuda aceptada:
    d  archivo rastreado sin SPDX-License-Identifier en su comentario inicial y no cubierto por un
          sidecar ``.license``, REUSE.toml o .reuse/dep5
    e  la dirección mal escrita en un archivo rastreado fuera de la lista de permitidos
    f  la línea de copyright/SPDX de Tlania repetida en un mismo encabezado
Las reglas de diff se aplican a ``git diff <merge-base de --base y HEAD> HEAD`` y nunca se llevan a la línea base:
    a  un archivo cuya versión base tenía un identificador SPDX en su comentario inicial y ya no lo tiene
    b  una línea eliminada que es un aviso de copyright o de licencia
    c  un identificador SPDX de la base que ya no está presente en el archivo (identificador cambiado)
    e  la dirección mal escrita en una línea agregada fuera de la lista de permitidos

Códigos de salida: 0 correcto, 1 violaciones nuevas, 2 error de uso o de git. No se escribe nada excepto el archivo nombrado
por --baseline, y solo con --update-baseline.
"""
import argparse
import fnmatch
import json
import os
import re
import subprocess
import sys

WRONG_EMAIL = "tania" + "pbx@gmail.com"  # separada para que este archivo no lleve la cadena literalmente
EMAIL_ALLOW = (
    "tools/license-audit/**", "tools/rewrite-history.sh", "tests/release/rewrite_history_test.sh",
    "docs/legal/**", "docs/release/**", "odd/**", "reports/license-audit/**",
)
HERE = os.path.dirname(os.path.abspath(__file__))
DEFAULT_BASELINE = os.path.join(HERE, "baseline.json")
HEAD_LINES = 80
COMMENT = re.compile(r"^\s*(#|//|/\*|\*|--|;|<!--|\{\*|%|REM\b)")
SPDX = re.compile(r"SPDX-License-Identifier:\s*(.*)")
TOKEN = re.compile(r"[A-Za-z0-9][A-Za-z0-9.+\-]*(?::[A-Za-z0-9.+\-]+)?")
# una línea de aviso comienza con su palabra clave tras un marcador de comentario opcional (la prosa que solo menciona
# una licencia, como una fila de tabla en la documentación, no es un aviso)
NOTICE = re.compile(
    r"^\s*(?:#+|//+|/?\*+|--|;+|<!--|\{\*|%+|REM\b)?\s*"
    r"(?:Copyright\b|\(C\)|\u00a9|SPDX-License-Identifier|SPDX-FileCopyrightText|This program is free software"
    r"|This file is (?:part of|free software)|Licensed under|All rights reserved|Permission is hereby granted"
    r"|(?:the )?GNU (?:Lesser |Affero )?General Public License)", re.I)
TLANIA_NAME = "Evert Daniel Romero Garrido"
ZERO = re.compile(r"^0+$")


class GitError(Exception):
    pass


def git(repo, *args, data=None):
    r = subprocess.run(["git", "-c", "core.quotepath=off", "-C", repo, *args],
                       capture_output=True, input=data)
    if r.returncode:
        raise GitError("git %s: %s" % (" ".join(args[:2]), r.stderr.decode(errors="replace").strip()))
    return r.stdout


def matches(path, patterns):
    return any(fnmatch.fnmatchcase(path, p) for p in patterns)


def _text(data):
    return data.decode("utf-8", "surrogateescape")


def _comment_lines(data):
    """Las líneas entre las primeras HEAD_LINES que son comentarios: líneas que empiezan con un marcador de comentario,
    más toda línea dentro de un bloque multilínea <!-- ... --> (un encabezado HTML/Markdown cuyas
    líneas internas no llevan marcador propio)."""
    out, in_block = [], False
    for line in _text(data).splitlines()[:HEAD_LINES]:
        if in_block:
            out.append(line)
            if "-->" in line:
                in_block = False
        elif COMMENT.match(line):
            out.append(line)
            if line.lstrip().startswith("<!--") and "-->" not in line:
                in_block = True
    return out


def leading_ids(data):
    """Identificadores SPDX (conjunto) encontrados en líneas de comentario dentro de las primeras HEAD_LINES líneas."""
    ids = set()
    for line in _comment_lines(data):
        m = SPDX.search(line)
        if m:
            expr = re.sub(r"(\*/|-->|\*\})\s*$", "", m.group(1)).strip()
            ids.update(t for t in TOKEN.findall(expr) if t not in ("AND", "OR", "WITH"))
    return ids


def duplicate_header(data):
    lines = _comment_lines(data)
    copy = [l.strip() for l in lines if TLANIA_NAME in l
            and re.search(r"Copyright \(C\)|SPDX-FileCopyrightText", l)]
    kinds = {}
    for l in copy:
        k = "spdx" if "SPDX-FileCopyrightText" in l else "c"
        kinds[k] = kinds.get(k, 0) + 1
    ids = [l.strip() for l in lines if SPDX.search(l)]
    return any(v > 1 for v in kinds.values()) or len(ids) != len(set(ids))


# ------------------------------------------------------------------ cobertura REUSE
def _glob_re(pat):
    pat = pat.lstrip("/")
    out, i = [], 0
    while i < len(pat):
        if pat[i] == "\\" and i + 1 < len(pat):
            out.append(re.escape(pat[i + 1])); i += 2
        elif pat[i] == "*":
            out.append(".*"); i += 2 if pat[i:i + 2] == "**" else 1
        else:
            out.append(re.escape(pat[i])); i += 1
    return re.compile("".join(out) + r"\Z")


def reuse_globs(blobs):
    pats = []
    toml = blobs.get("REUSE.toml")
    if toml is not None:
        try:
            import tomllib
            for a in tomllib.loads(_text(toml)).get("annotations", []):
                p = a.get("path", [])
                pats += [p] if isinstance(p, str) else list(p)
        except Exception:  # no hay tomllib (Python < 3.11) o el TOML no es válido: alternativa tolerante
            for m in re.finditer(r"^\s*path\s*=\s*(\[[^\]]*\]|\"[^\"]*\")", _text(toml), re.M):
                pats += re.findall(r"\"([^\"]*)\"", m.group(1))
    dep5 = blobs.get(".reuse/dep5")
    if dep5 is not None:
        for m in re.finditer(r"^Files:\s*(.*(?:\n[ \t]+.*)*)", _text(dep5), re.M):
            pats += m.group(1).split()
    return [_glob_re(p) for p in pats]


def exempt(path):
    return (path.endswith(".license") or path == "REUSE.toml" or path.startswith((".reuse/", "LICENSES/")))


# ------------------------------------------------------------------ lectores de git
def head_blobs(repo):
    """{ruta: bytes} de cada archivo rastreado regular de HEAD (se omiten enlaces simbólicos y submódulos)."""
    entries = []
    for rec in git(repo, "ls-tree", "-r", "-z", "HEAD").split(b"\0"):
        if not rec:
            continue
        meta, path = rec.split(b"\t", 1)
        mode, typ, sha = meta.decode().split()
        if typ == "blob" and mode in ("100644", "100755"):
            entries.append((_text(path), sha))
    if not entries:
        return {}
    out = git(repo, "cat-file", "--batch", data=("\n".join(s for _, s in entries) + "\n").encode())
    blobs, pos = {}, 0
    for path, _ in entries:
        nl = out.index(b"\n", pos)
        _sha, _typ, size = out[pos:nl].split()
        size = int(size)
        blobs[path] = out[nl + 1:nl + 1 + size]
        pos = nl + 1 + size + 1
    return blobs


def parse_patch(patch):
    """Produce (ruta, líneas_eliminadas, líneas_agregadas) por archivo a partir de un parche ``-U0``, contando las longitudes de los hunks."""
    files, cur, old, new = [], None, None, None
    lines = patch.split("\n")
    i = 0
    while i < len(lines):
        l = lines[i]
        if l.startswith("diff --git "):
            cur, old, new = None, None, None
        elif cur is None and l.startswith("--- "):
            old = l[4:]
        elif cur is None and l.startswith("+++ "):
            new = l[4:]
            p = new[2:] if new.startswith("b/") else (old[2:] if old and old.startswith("a/") else None)
            if p is not None:
                cur = [p, [], []]
                files.append(cur)
        elif l.startswith("@@") and cur is not None:
            m = re.match(r"@@ -\d+(?:,(\d+))? \+\d+(?:,(\d+))? @@", l)
            nrem = int(m.group(1)) if m.group(1) is not None else 1
            nadd = int(m.group(2)) if m.group(2) is not None else 1
            while (nrem or nadd) and i + 1 < len(lines):
                i += 1
                t = lines[i]
                if t.startswith("-") and nrem:
                    cur[1].append(t[1:]); nrem -= 1
                elif t.startswith("+") and nadd:
                    cur[2].append(t[1:]); nadd -= 1
        i += 1
    return files


# ------------------------------------------------------------------ reglas
def tree_violations(blobs):
    v = {}
    globs = reuse_globs(blobs)
    for path, data in sorted(blobs.items()):
        if not exempt(path) and not leading_ids(data):
            if (path + ".license") not in blobs and not any(g.match(path) for g in globs):
                v["d|" + path] = "no SPDX-License-Identifier in a leading comment and not covered by REUSE"
        if WRONG_EMAIL.encode() in data and not matches(path, EMAIL_ALLOW):
            v["e|" + path] = "contains the misspelled address %s" % WRONG_EMAIL
        if not exempt(path) and duplicate_header(data):
            v["f|" + path] = "duplicate Tlania header lines"
    return v


def diff_violations(repo, base):
    v = {}
    mb = git(repo, "merge-base", base, "HEAD").decode().strip()
    ns = git(repo, "diff", "-M", "--name-status", "-z", mb, "HEAD").decode(errors="surrogateescape").split("\0")
    deleted = set()  # archivos borrados por completo: ya no se distribuyen, la regla b no aplica
    i = 0
    while i < len(ns) and ns[i]:
        st = ns[i][0]
        if st in "RC":
            old, new, i = ns[i + 1], ns[i + 2], i + 3
        else:
            old = new = ns[i + 1]
            i += 2
        if st == "D":
            deleted.add(old)
        if st in "MRC" and not exempt(new):
            try:
                before = leading_ids(git(repo, "cat-file", "blob", "%s:%s" % (mb, old)))
                after = leading_ids(git(repo, "cat-file", "blob", "HEAD:" + new))
            except GitError:
                continue
            if before and not after:
                v["a|" + new] = "SPDX-License-Identifier removed (was %s)" % ", ".join(sorted(before))
            elif before and before - after:
                v["c|" + new] = "license identifier changed: %s -> %s" % (
                    ", ".join(sorted(before - after)), ", ".join(sorted(after - before)) or "(none)")
    patch = _text(git(repo, "diff", "-U0", "-M", "--no-color", "--no-ext-diff", mb, "HEAD"))
    for path, removed, added in parse_patch(patch):
        if path in deleted:
            continue
        kept = set(l.strip() for l in added)
        for l in removed:
            if NOTICE.match(l) and l.strip() not in kept:
                v["b|%s|%s" % (path, l.strip())] = "notice line removed: %s" % l.strip()[:100]
        if not matches(path, EMAIL_ALLOW) and any(WRONG_EMAIL in l for l in added):
            v["e|%s|added" % path] = "adds the misspelled address %s" % WRONG_EMAIL
    return v


def load_baseline(path):
    if not os.path.exists(path):
        return set()
    with open(path, encoding="utf-8") as f:
        return set(json.load(f).get("violations", []))


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--repo", default=".")
    ap.add_argument("--base", help="base ref; enables the diff rules (a, b, c, e-added)")
    ap.add_argument("--baseline", default=DEFAULT_BASELINE)
    ap.add_argument("--update-baseline", action="store_true",
                    help="write the current tree violations (d, e, f) to --baseline and exit 0")
    a = ap.parse_args(argv)
    try:
        git(a.repo, "rev-parse", "--verify", "HEAD^{commit}")
        tree = tree_violations(head_blobs(a.repo))
        if a.update_baseline:
            with open(a.baseline, "w", encoding="utf-8") as f:
                json.dump({"version": 1, "violations": sorted(tree)}, f, indent=1)
                f.write("\n")
            print("baseline written: %d accepted violations -> %s" % (len(tree), a.baseline))
            return 0
        diff = {}
        if a.base and not ZERO.match(a.base):
            git(a.repo, "rev-parse", "--verify", a.base + "^{commit}")
            diff = diff_violations(a.repo, a.base)
        else:
            print("note: no usable --base, diff rules a b c skipped")
    except GitError as e:
        print("error: %s" % e, file=sys.stderr)
        return 2
    except (OSError, ValueError) as e:
        print("error: %s" % e, file=sys.stderr)
        return 2
    accepted = load_baseline(a.baseline)
    new = {k: m for k, m in tree.items() if k not in accepted}
    new.update(diff)
    for k, m in sorted(new.items()):
        print("VIOLATION %s %s: %s" % (k.split("|")[0], k.split("|")[1], m))
    fixed = sorted(accepted - set(tree))
    print("%d new violation(s); %d accepted by baseline; %d baseline entries no longer apply%s"
          % (len(new), len(accepted & set(tree)), len(fixed),
             " (shrink with --update-baseline)" if fixed else ""))
    return 1 if new else 0


if __name__ == "__main__":
    sys.exit(main())
