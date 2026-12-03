"""Verificaciones de seguridad de un cambio planificado. Un cambio pasa solo cuando es una inserción pura de líneas de comentario."""
import re

import headers as H

SPDX_TAG = "SPDX-License-Identifier:"


def _analysis(data, lang):
    return H.analyze(data, lang)


def tokens(data, lang):
    """Tokens separados por espacios del archivo con el prólogo conservado y la región de comentarios inicial eliminada."""
    info = _analysis(data, lang)
    if info.unsupported:
        return None
    text = info.text
    end = info.region[1] if info.region else info.insert_at
    return (text[:info.prologue_end] + text[end:]).split()


def _comment_only(inserted, lang):
    """Verdadero cuando cada línea de ``inserted`` es un comentario (o está en blanco) en el lenguaje."""
    spec = H.LANGS[lang]
    text = inserted.replace("\r\n", "\n")
    if spec["kind"] == "block":
        s = text.strip()
        return s.startswith(spec["open"]) and s.endswith(spec["close"].strip()) and \
            s.count(spec["close"].strip()) == 1
    pre = spec["prefix"].strip()
    return all(l.strip() == "" or l.lstrip().startswith(pre) for l in text.split("\n"))


def validate_change(old, new, lang, expect_license=None):
    """Devuelve la lista de problemas (vacía cuando el cambio es seguro).

    ``expect_license`` se define para archivos desbloqueados mediante --decisions: el bloque insertado debe llevar
    exactamente ese identificador SPDX (el cambio sigue siendo una inserción pura de comentarios como cualquier otro)."""
    problems = []
    if old == new:
        return problems
    if lang is None:
        return ["no comment language for an in-place change"]
    d = len(new) - len(old)
    if d <= 0:
        return ["new content is not longer than the old: only insertion is allowed"]
    oi = _analysis(old, lang)
    if oi.unsupported:
        return ["original file unsupported: %s" % oi.unsupported]
    bom_len = len(H.BOM) if oi.bom else 0
    # el único punto de inserción legal: después del prólogo y de las líneas en blanco que lo siguen
    i = bom_len + len(oi.text[:oi.insert_at].encode("utf-8", "surrogateescape"))
    if new[:i] != old[:i] or new[i + d:] != old[i:]:
        return ["not a pure insertion at the header position: original bytes were changed, moved or removed"]
    inserted = new[i:i + d]
    if (new.startswith(H.BOM)) != oi.bom:
        problems.append("BOM changed")
    ins = inserted.decode("utf-8", "surrogateescape")
    if not _comment_only(ins, lang):
        problems.append("inserted text is not comment-only")
    if oi.region and oi.region[1] > oi.region[0] and re.search(r"(\r?\n){2}$", ins):
        problems.append("blank line between the inserted header and the original notice")
    if oi.newline == "\r\n":
        if ins.replace("\r\n", "").count("\n"):
            problems.append("newline style: bare LF inserted into a CRLF file")
    elif oi.newline == "\n" and "\r" in ins:
        problems.append("newline style: CR inserted into an LF file")
    if ins.count(SPDX_TAG) > 1 or (oi.has_tlania_header and inserted):
        problems.append("duplicate Tlania header")
    ni = _analysis(new, lang)
    if new.count(SPDX_TAG.encode()) > old.count(SPDX_TAG.encode()) + 1:
        problems.append("duplicate SPDX-License-Identifier")
    # los avisos originales siguen todos presentes (se deduce de la inserción pura; se verifica de forma explícita)
    if oi.region and oi.notice_text and oi.text[oi.region[0]:oi.region[1]] not in ni.text:
        problems.append("original notice not preserved")
    if expect_license is not None:
        ids = re.findall(r"SPDX-License-Identifier:\s*(\S+)", ins)
        if ids != [expect_license]:
            problems.append("decided license mismatch: inserted %s, expected %s" % (ids or "none", expect_license))
    problems += _holders_carried(oi, ins)
    ta, tb = tokens(old, lang), tokens(new, lang)
    if ta is None or tb is None or ta != tb:
        problems.append("code token difference after stripping comments")
    return problems


def is_idempotent(data, lang):
    """Una segunda ejecución no debe encontrar nada que hacer: el archivo ya lleva el encabezado de Tlania."""
    return _analysis(data, lang).has_tlania_header


_RAW_HOLDER = re.compile(r"^(?:@copyright|copyright|\(c\)|\u00a9|theinitialdeveloperoftheoriginalcodeis)", re.I)
_TLANIA = re.compile(r"Evert Daniel Romero Garrido|tlaniapbx@gmail\.com|taniapbx@gmail\.com|\bTlania\b", re.I)


def _norm(s):
    return re.sub(r"[\s|*#/;+\-<>!{}=]", "", s).lower()


def _holders_carried(oi, inserted):
    """Independent of headers.analyze: every holder line of the original notice must reappear in an
    SPDX-FileCopyrightText line of the inserted block (Tlania's own holder lines are exempt)."""
    carried = [_norm(m.group(1)) for m in re.finditer(r"SPDX-FileCopyrightText:([^\n]*)", inserted)]
    out = []
    for raw in oi.notice_text.split("\n"):
        n = _norm(raw)
        if not n or not _RAW_HOLDER.match(n) or re.match(r"copyright(notice|holders?|owners?)", n):
            continue
        if n.startswith("(c)") and not re.match(H.PAREN_C, H._strip_markers(raw).strip(), re.I):
            continue        # elemento de lista "(c) ..." sin año: no es un titular (misma regla que headers.analyze)
        if _TLANIA.search(raw):
            continue
        if not any(n.rstrip("\r") in c or c in n for c in carried if c):
            out.append("original-holder-not-carried: %s" % raw.strip())
    return out
