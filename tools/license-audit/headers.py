# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later

"""Detección y generación de encabezados.

Todo opera sobre bytes decodificados con ``utf-8``/``surrogateescape``, de modo que cualquier archivo se reconstruye byte por
byte. La única mutación que este módulo puede expresar es una inserción pura de líneas de comentario al inicio de
el archivo, después del prólogo (BOM, shebang, línea de codificación, etiqueta de apertura de PHP, declaración XML, ...).
"""
import fnmatch
import os
import re
from dataclasses import dataclass, field

TEMPLATE_DIR = os.path.join(os.path.dirname(os.path.abspath(__file__)), "templates")
BOM = b"\xef\xbb\xbf"


class HeaderError(ValueError):
    pass


# ---------------------------------------------------------------- lenguajes
# kind: block (open/mid/close) o line (prefix); regions: sintaxis de comentarios reconocidas al inicio del archivo.
_C = dict(kind="block", open="/*", mid=" * ", close=" */", blocks=[("/*", "*/")], lines=("//",))
_HASH = dict(kind="line", prefix="# ", blocks=[], lines=("#",))
_XML = dict(kind="block", open="<!--", mid="  ", close="-->", blocks=[("<!--", "-->")], lines=())

LANGS = {
    "php": dict(_C, lines=("//", "#"), prologue="php"),
    "js": dict(_C, prologue="shebang"), "ts": dict(_C, prologue="shebang"),
    "css": dict(_C, lines=(), prologue="charset"), "scss": dict(_C, prologue="charset"),
    "c": dict(_C), "cpp": dict(_C), "java": dict(_C),
    "python": dict(_HASH, prologue="python"),
    "bash": dict(_HASH, prologue="shebang"), "perl": dict(_HASH, prologue="shebang"),
    "sql": dict(kind="line", prefix="-- ", blocks=[("/*", "*/")], lines=("--",)),
    "lua": dict(kind="line", prefix="-- ", blocks=[], lines=("--",), prologue="shebang"),
    "html": dict(_XML, prologue="doctype"), "xml": dict(_XML, prologue="xml"),
    "yaml": dict(_HASH, prologue="yaml"),
    "ini": dict(kind="line", prefix="; ", blocks=[], lines=(";", "#")),
    "apache": dict(_HASH), "nginx": dict(_HASH), "systemd": dict(_HASH),
    "asterisk": dict(kind="line", prefix="; ", blocks=[], lines=(";",)),
    "makefile": dict(_HASH), "dockerfile": dict(_HASH, prologue="dockerfile"),
    "markdown": dict(_XML, prologue="frontmatter"), "debian": dict(_HASH, prologue="shebang"),
    "smarty": dict(kind="block", open="{*", mid="  ", close="*}", blocks=[("{*", "*}")], lines=()),
    "po": dict(_HASH),
}

EXT = {
    ".php": "php", ".inc": "php", ".phtml": "php", ".js": "js", ".mjs": "js", ".ts": "ts", ".css": "css",
    ".scss": "scss", ".c": "c", ".h": "c", ".cpp": "cpp", ".cc": "cpp", ".hpp": "cpp", ".cxx": "cpp",
    ".java": "java", ".py": "python", ".sh": "bash", ".bash": "bash", ".pl": "perl", ".pm": "perl",
    ".sql": "sql", ".lua": "lua", ".html": "html", ".htm": "html", ".xml": "xml", ".svg": "xml",
    ".xsl": "xml", ".yml": "yaml", ".yaml": "yaml", ".ini": "ini", ".service": "systemd",
    ".timer": "systemd", ".socket": "systemd", ".target": "systemd", ".mk": "makefile",
    ".md": "markdown", ".tpl": "smarty", ".po": "po", ".pot": "po", ".nft": "bash",
    ".apache": "apache", ".nginx": "nginx",
    ".agi": None,  # decidido por el shebang
}
DEFAULT_LANGUAGE_GLOBS = {"**/asterisk/**/*.conf": "asterisk", "**/etc/asterisk/*.conf": "asterisk"}
NAMES = {"Makefile": "makefile", "GNUmakefile": "makefile", "Dockerfile": "dockerfile"}
DEBIAN_FILES = {"rules", "postinst", "postrm", "preinst", "prerm", "config"}
SHEBANG = [("php", "php"), ("python", "python"), ("perl", "perl"), ("node", "js"), ("lua", "lua"),
           ("bash", "bash"), ("sh", "bash"), ("zsh", "bash"), ("dash", "bash"), ("ash", "bash"),
           ("make", "makefile")]


def _glob_re(pat):
    out, i = "", 0
    while i < len(pat):
        if pat.startswith("**/", i):
            out += "(?:.*/)?"
            i += 3
        elif pat.startswith("**", i):
            out += ".*"
            i += 2
        elif pat[i] == "*":
            out += "[^/]*"
            i += 1
        elif pat[i] == "?":
            out += "[^/]"
            i += 1
        else:
            out += re.escape(pat[i])
            i += 1
    return re.compile("^" + out + "$")


def glob_match(path, pat):
    return bool(_glob_re(pat).match(path))


def lang_for(relpath, data, language_globs=None):
    """Lenguaje de comentarios de un archivo, o None cuando no se conoce una sintaxis de comentarios segura (sidecar)."""
    for pat, lang in {**(language_globs or {}), **{k: v for k, v in DEFAULT_LANGUAGE_GLOBS.items() if k not in (language_globs or {})}}.items():
        if glob_match(relpath, pat):
            return lang
    base = os.path.basename(relpath)
    if base in NAMES:
        return NAMES[base]
    parts = relpath.split("/")
    if "debian" in parts[:-1] and base in DEBIAN_FILES:
        return "debian"
    ext = os.path.splitext(base)[1].lower()
    if ext in EXT and EXT[ext]:
        return EXT[ext]
    if ext == "" or ext == ".agi":
        m = re.match(rb"#!\s*(\S+)(?:\s+(\S+))?", data[:200])
        if m:
            prog = os.path.basename(m.group(1).decode("latin-1"))
            if prog == "env" and m.group(2):
                prog = os.path.basename(m.group(2).decode("latin-1"))
            for key, lang in SHEBANG:
                if prog == key or (key in ("python", "perl", "php", "lua", "node") and prog.startswith(key)):
                    return lang
    return None


# ---------------------------------------------------------------- detección de licencia
@dataclass
class LicenseFinding:
    spdx: str = None
    status: str = "none"   # decided | none | ambiguous | conflict | pointer
    evidence: str = ""


_WS = re.compile(r"\s+")
_LATER = re.compile(r"any\s+later\s+version|\bor\s+later\b|or\s+\(at\s+your\s+option\)\s+(?:any\s+)?later|or,?\s+at\s+your\s+option,?\s+any\s+later", re.I)
_VER = re.compile(r"version\s+(\d(?:\.\d)?)", re.I)
_FAMILIES = [
    ("AGPL", re.compile(r"affero\s+general\s+public\s+licen[sc]e", re.I)),
    ("LGPL", re.compile(r"(?:lesser|library)\s+general\s+public\s+licen[sc]e|\bLGPL\b", re.I)),
    ("GPL", re.compile(r"general\s+public\s+licen[sc]e|\bGNU\s+GPL\b|\bGPL\b", re.I)),
]
_POINTER = re.compile(r"license\s+file\s+inside\s+the\s+module\s+directory|can\s+be\s+found\s+in\s+the\s+license\s+file", re.I)
_PERMISSIVE = [
    ("ISC", re.compile(r"permission\s+to\s+use,\s+copy,\s+modify,\s+and/or\s+distribute\s+this\s+software\s+for\s+any\s+purpose", re.I)),
    ("MIT", re.compile(r"permission\s+is\s+hereby\s+granted,\s+free\s+of\s+charge", re.I)),
    ("Apache-2.0", re.compile(r"apache\s+license,?\s+version\s+2\.0", re.I)),
    ("MPL-2.0", re.compile(r"mozilla\s+public\s+license,?\s+v(?:ersion|\.)?\s*2\.0", re.I)),
]
_SPDX_ID = re.compile(r"SPDX-License-Identifier:\s*([^\r\n]+?)\s*(?:\*/|-->|\*\})?\s*$", re.M)


# Existen identificadores SPDX solo para estas versiones; cualquier otra (por ejemplo "@version 2.6.4" junto a
# una mención de LGPL) es otro tipo de número de versión y no debe convertirse en un identificador.
_VALID_VERSIONS = {"GPL": {"1.0", "2.0", "3.0"}, "LGPL": {"2.0", "2.1", "3.0"}, "AGPL": {"1.0", "3.0"}}


def _valid_version(fam, version):
    v = version if "." in version else version + ".0"
    return v in _VALID_VERSIONS.get(fam, {v})


def _suffix(version, later):
    return "%s-%s" % (version if "." in version else version + ".0", "or-later" if later else "only")


def detect_license(text):
    """Regla de licencia: decide el texto del encabezado. Sin texto, no hay licencia."""
    t = _WS.sub(" ", text)
    m = _SPDX_ID.search(text)
    if m:
        return LicenseFinding(m.group(1).strip(), "decided", "SPDX-License-Identifier tag")
    if _POINTER.search(t):
        return LicenseFinding(None, "pointer", "license is in the module license file")
    found = []   # (familia, spdx o None)
    for fam, rx in _FAMILIES:
        for fm in rx.finditer(t):
            if fam == "GPL" and re.search(r"(?:lesser|library|affero)", t[max(0, fm.start() - 12):fm.start() + 40], re.I):
                continue
            window = t[fm.end():fm.end() + 220]
            vers = _VER.findall(window)
            if not vers:
                found.append((fam, None, fm.group(0)))
                continue
            v = vers[0]
            if not _valid_version(fam, v):
                found.append((fam, None, fm.group(0)))     # no es una versión de licencia: indecidible
                continue
            later = bool(_LATER.search(window[: _first_end(window, v)]))
            found.append((fam, "%s-%s" % (fam, _suffix(v, later)), window[:60]))
    for spdx, rx in _PERMISSIVE:
        if rx.search(t):
            found.append(("PERM", spdx, spdx))
    if re.search(r"redistribution\s+and\s+use\s+in\s+source\s+and\s+binary\s+forms", t, re.I):
        if re.search(r"neither\s+the\s+name", t, re.I):
            found.append(("PERM", "BSD-3-Clause", "bsd"))
        else:
            found.append(("PERM", None, "bsd-ambiguous"))
    if not found:
        return LicenseFinding()
    ids = {f[1] for f in found if f[1]}
    unknown = [f for f in found if not f[1]]
    if len(ids) > 1:
        return LicenseFinding(None, "conflict", ", ".join(sorted(ids)))
    if _different_versions(found):
        return LicenseFinding(None, "conflict", "several versions in one header")
    if len(ids) == 1 and not (unknown and not _covered(unknown, found)):
        return LicenseFinding(ids.pop(), "decided", "header text")
    return LicenseFinding(None, "ambiguous", "license named without a decidable version")


def _first_end(window, v):
    i = window.lower().find("version " + v.lower())
    # la cláusula pertenece a esta mención: hasta el siguiente 'General Public' o 100 caracteres después de la versión
    nxt = re.search(r"general\s+public", window[i + 8:], re.I)
    return min(len(window), i + 8 + (nxt.start() if nxt else 140))


def _different_versions(found):
    fams = {}
    for fam, spdx, _ in found:
        if spdx and fam in ("GPL", "LGPL", "AGPL"):
            fams.setdefault(fam, set()).add(spdx)
    return any(len(v) > 1 for v in fams.values())


def _covered(unknown, found):
    # una mención desnuda de "GPL" es válida cuando la misma familia también tiene una versión decidida en otra parte
    decided = {f[0] for f in found if f[1]}
    return all(f[0] in decided for f in unknown)


# ---------------------------------------------------------------- análisis
@dataclass
class HeaderInfo:
    lang: str = None
    bom: bool = False
    newline: str = "\n"
    text: str = ""
    prologue_end: int = 0         # desplazamiento en el texto después del prólogo
    insert_at: int = 0            # dónde iría un nuevo bloque de encabezado (después del prólogo y las líneas en blanco)
    region: tuple = None          # desplazamientos (inicio, fin) de la región de comentarios inicial
    notice_text: str = ""
    holders: list = field(default_factory=list)
    license: LicenseFinding = field(default_factory=LicenseFinding)
    has_spdx: bool = False
    has_tlania_header: bool = False
    notice_in_head: bool = False  # palabras clave de aviso en las primeras líneas, se hayan analizado o no como encabezado
    unsupported: str = None


# un aviso real, no un comentario que solo menciona la palabra "license"
NOTICE_RX = re.compile(r"copyright\s*(?:\(c\)|\u00a9|:|\d)|\(c\)\s*\d|\u00a9|SPDX-|licensed\s+under|warranty|general\s+public\s+licen|"
                       r"permission\s+is\s+hereby|permission\s+to\s+use|redistribution\s+and\s+use|"
                       r"license\s+file\s+inside|all\s+rights\s+reserved", re.I)
# "(c)" solo no es un marcador de titular (también numera elementos de lista): necesita un año, o un
# nombre capitalizado con un año a menos de 12 caracteres, justo después. "Copyright" y el signo (c) no necesitan nada más.
PAREN_C = r"\(c\)(?=\s*(?:\d{4}|(?-i:[A-Z])[^\d]{0,11}\d{4}))"
_HOLDER = re.compile(r"^\s*(?:@copyright\s+|copyright\b|" + PAREN_C + r"|\u00a9|the\s+initial\s+developer\s+of\s+the\s+original\s+code\s+is\b)", re.I)
_HOLDER_NOT = re.compile(r"^\s*copyright\s+(?:notice|holders?|owners?|law|statement|and\s+permission)|^\s*copyright\s*$", re.I)
_MARK_IN = re.compile(r"^\s*(?:/\*+|\*+(?!/)|//+|#+|;+|--+|<!--|\{\*)\s?")
_MARK_OUT = re.compile(r"\s*(?:\*/|-->|\*\})\s*$")
TLANIA_NAME = "Evert Daniel Romero Garrido"


def _lines(text):
    parts = text.split("\n")
    out = [p + "\n" for p in parts[:-1]]
    if parts[-1]:
        out.append(parts[-1])
    return out


def _strip_markers(line):
    s = line.rstrip("\r\n")
    s = _MARK_OUT.sub("", s)
    for _ in range(3):
        t = _MARK_IN.sub("", s)
        if t == s:
            break
        s = t
    if re.fullmatch(r"\s*\+[-=+ ]*\+?\s*", s):      # borde de recuadro  +-----+
        return ""
    s = re.sub(r"^\s*\|\s?", "", s)                     # lados de recuadro  | texto |
    s = re.sub(r"\s*\|\s*$", "", s)
    return s.rstrip()


def _prologue(lines, lang):
    """Índice de la primera línea tras el prólogo, o (None, motivo)."""
    kind = LANGS[lang].get("prologue")
    i = 0
    n = len(lines)
    first = lines[0] if n else ""
    if kind in ("shebang", "python", "php", "yaml") and first.startswith("#!"):
        i = 1
    if kind == "php":
        if i < n and re.fullmatch(r"<\?php[ \t]*\r?\n", lines[i]):
            return i + 1, None
        return None, "php-open-tag-not-alone-on-first-line"
    if kind == "python":
        while i < min(n, 2) and re.match(r"[ \t\f]*#.*?coding[:=]\s*[-\w.]+", lines[i]):
            i += 1
        return i, None
    if kind == "dockerfile":
        while i < n and re.match(r"#\s*(?:syntax|escape|check)\s*=", lines[i], re.I):
            i += 1
        return i, None
    if kind == "yaml":
        while i < n and lines[i].startswith(("%YAML", "%TAG")):
            i += 1
        return i, None
    if kind == "charset":
        return (1 if n and lines[0].startswith("@charset") else 0), None
    if kind == "xml":
        if n and lines[0].startswith("<?xml"):
            j = 0
            while j < n and "?>" not in lines[j]:
                j += 1
            return (j + 1 if j < n else None), (None if j < n else "unterminated-xml-declaration")
        return 0, None
    if kind == "doctype":
        return (1 if n and re.match(r"\s*<!doctype", lines[0], re.I) and ">" in lines[0] else 0), None
    if kind == "frontmatter":
        if n and lines[0].rstrip() == "---":
            for j in range(1, n):
                if lines[j].rstrip() in ("---", "..."):
                    return j + 1, None
            return None, "unterminated-front-matter"
        return 0, None
    return i, None


def _region(lines, start, lang, offsets):
    """Región de comentarios inicial desde el índice de línea ``start``: lista de (primera_línea, última_línea_exclusiva)."""
    spec = LANGS[lang]
    blocks = spec["blocks"]
    prefixes = spec["lines"]
    k = start
    n = len(lines)
    out = []
    while k < n:
        s = lines[k].strip()
        if not s:
            j = k
            while j < n and not lines[j].strip():
                j += 1
            if j < n and out is not None and (_starts_comment(lines[j], blocks, prefixes, lang)):
                k = j
                continue
            break
        started = False
        for o, c in blocks:
            if s.startswith(o):
                started = True
                j, pos = k, lines[k].index(o) + len(o)
                while True:
                    idx = lines[j].find(c, pos)
                    if idx >= 0:
                        break
                    j += 1
                    pos = 0
                    if j >= n:
                        raise HeaderError("unterminated comment")
                rest = lines[j][idx + len(c):].strip()
                out.append((k, j + 1))
                k = j + 1
                if rest:
                    return out, True
                break
        if started:
            continue
        if _is_line_comment(s, prefixes, lang):
            j = k
            while j < n and _is_line_comment(lines[j].strip(), prefixes, lang):
                j += 1
            out.append((k, j))
            k = j
            continue
        break
    return out, False


def _is_line_comment(s, prefixes, lang):
    for p in prefixes:
        if s.startswith(p):
            if lang == "php" and p == "#" and s.startswith("#["):
                return False
            return True
    return False


def _starts_comment(line, blocks, prefixes, lang):
    s = line.strip()
    return any(s.startswith(o) for o, _ in blocks) or _is_line_comment(s, prefixes, lang)


def _identity_rx(identity_patterns):
    return re.compile("|".join(identity_patterns) if identity_patterns else TLANIA_NAME, re.I)


def analyze(data, lang, holder_patterns=None, scan_lines=80):
    info = HeaderInfo(lang=lang)
    if b"\x00" in data[:8192]:
        info.unsupported = "binary"
        return info
    info.bom = data.startswith(BOM)
    raw = data[len(BOM):] if info.bom else data
    text = raw.decode("utf-8", "surrogateescape")
    info.text = text
    crlf, lf = text.count("\r\n"), text.count("\n")
    info.newline = "\r\n" if lf and crlf * 2 > lf else "\n"
    if lang is None:
        head = "\n".join(text.split("\n")[:scan_lines])
        info.notice_in_head = bool(NOTICE_RX.search(head))
        return info
    lines = _lines(text)
    offs = [0]
    for l in lines:
        offs.append(offs[-1] + len(l))
    p, why = _prologue(lines, lang)
    if p is None:
        info.unsupported = why
        return info
    info.prologue_end = offs[p]
    s = p
    while s < len(lines) and not lines[s].strip():
        s += 1
    info.insert_at = offs[s]
    try:
        blocks, trailing = _region(lines, s, lang, offs)
    except HeaderError:
        info.unsupported = "unterminated-comment"
        return info
    if blocks:
        info.region = (offs[blocks[0][0]], offs[blocks[-1][1]])
        info.notice_text = "".join("".join(lines[a:b]) for a, b in blocks)
    else:
        info.region = (info.insert_at, info.insert_at)
    stripped = [_strip_markers(l) for l in info.notice_text.split("\n")]
    info.holders = list(dict.fromkeys(
        t.strip() for t in stripped if t.strip() and _HOLDER.match(t) and not _HOLDER_NOT.match(t)))
    info.license = detect_license("\n".join(stripped))
    info.has_spdx = "SPDX-License-Identifier:" in info.notice_text
    rx = _identity_rx(holder_patterns or [TLANIA_NAME, r"tlaniapbx@gmail\.com"])
    info.has_tlania_header = bool(
        info.has_spdx and re.search(r"SPDX-FileCopyrightText:[^\n]*", info.notice_text)
        and any(rx.search(m.group(0)) for m in re.finditer(r"SPDX-FileCopyrightText:[^\n]*", info.notice_text)))
    head = "\n".join(text.split("\n")[:scan_lines])
    info.notice_in_head = bool(NOTICE_RX.search(info.notice_text)) or bool(NOTICE_RX.search(head))
    return info


# ---------------------------------------------------------------- generación
def _load_template(name):
    with open(os.path.join(TEMPLATE_DIR, name), encoding="utf-8") as f:
        return [l.rstrip("\n") for l in f]


def _expand(template, values):
    """Expande una plantilla: una línea con un marcador vacío se descarta; {original_holders} se expande a varios."""
    out = []
    for line in template:
        if line == "{original_holders}":
            out.extend(values.get("original_holders") or [])
            continue
        if line == "{license_notice}":
            out.extend(values.get("license_notice") or [])
            continue
        names = re.findall(r"\{(\w+)\}", line)
        if any(not values.get(n) for n in names):
            continue
        out.append(re.sub(r"\{(\w+)\}", lambda m: values[m.group(1)], line))
    # se colapsan las rachas de líneas en blanco, se recortan los bordes
    res = []
    for l in out:
        if l == "" and (not res or res[-1] == ""):
            continue
        res.append(l)
    while res and res[-1] == "":
        res.pop()
    return res


def _wrap(lang, lines, nl):
    spec = LANGS[lang]
    for l in lines:
        if spec["kind"] == "block":
            if spec["close"].strip() in l:
                raise HeaderError("comment terminator inside header text: %r" % l)
        if lang in ("html", "xml", "markdown") and "--" in l:
            raise HeaderError("'--' is not allowed inside an XML comment: %r" % l)
        if "\n" in l or "\r" in l:
            raise HeaderError("newline inside header line")
    if spec["kind"] == "block":
        body = [(spec["mid"] + l).rstrip() if l else spec["mid"].rstrip() for l in lines]
        if lang in ("html", "xml", "markdown", "smarty"):
            out = [spec["open"]] + body + [spec["close"]]
        else:
            out = [spec["open"]] + body + [spec["close"]]
    else:
        pre = spec["prefix"]
        out = [(pre + l) if l else pre.rstrip() for l in lines]
    return nl.join(out) + nl


def _years(first_year, last_year):
    return first_year if first_year == last_year else "%s-%s" % (first_year, last_year)


def render_modified(lang, nl, holders, license, years, first, last, identity, issabel_derived=False):
    values = dict(based_on="Based on Issabel 5" if issabel_derived else None, author_name=identity[0], author_email=identity[1], years=years, first_date=first,
                  last_date=last, license=license, original_holders=["SPDX-FileCopyrightText: " + h for h in holders])
    return _wrap(lang, _expand(_load_template("modified.txt"), values), nl)


def render_original(lang, nl, license, years, identity):
    values = dict(author_name=identity[0], author_email=identity[1], years=years, license=license)
    return _wrap(lang, _expand(_load_template("original.txt"), values), nl)


def _notice_lines(license):
    name = "notice-%s.txt" % license
    if not re.fullmatch(r"[A-Za-z0-9.+-]+", license or "") or not os.path.isfile(os.path.join(TEMPLATE_DIR, name)):
        raise HeaderError("no short notice template for license %r" % license)
    return _load_template(name)


def render_decided_original(lang, nl, license, years, identity, issabel_derived=False):
    """Encabezado de Tlania original para un archivo desbloqueado mediante --decisions: banner, línea de atribución opcional del proyecto base,
    línea de copyright, el aviso corto que corresponde a ``license``, etiquetas SPDX."""
    values = dict(based_on="Based on Issabel 5" if issabel_derived else None, author_name=identity[0],
                  author_email=identity[1], years=years, license=license, license_notice=_notice_lines(license))
    return _wrap(lang, _expand(_load_template("original_decided.txt"), values), nl)


def render_sidecar(license, years, identity):
    values = dict(author_name=identity[0], author_email=identity[1], years=years, license=license)
    return ("\n".join(_expand(_load_template("sidecar.txt"), values)) + "\n").encode("utf-8")


def insert_header(data, info, block, newline=None):
    """Devuelve ``data`` con ``block`` insertado (+ una línea en blanco cuando no sigue ningún aviso) en ``info.insert_at`` (inserción pura)."""
    nl = newline or info.newline
    off = len((BOM if info.bom else b"")) + len(info.text[:info.insert_at].encode("utf-8", "surrogateescape"))
    # directamente adyacente a una región de comentarios inicial existente (las herramientas que leen "el primer bloque de comentarios" deben
    # seguir viendo el aviso original dentro de él); una línea en blanco solo separa un encabezado del código
    adjacent = bool(info.region and info.region[1] > info.region[0])
    ins = (block + ("" if adjacent else nl)).encode("utf-8", "surrogateescape")
    return data[:off] + ins + data[off:]
