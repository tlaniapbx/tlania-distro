"""Clasificación de los archivos rastreados en categorías A-M y la acción que permite cada una.

A heredado, sin modificar por Tlania        B heredado, modificado por Tlania (elegible)
C original de Tlania (elegible)             D código de terceros incluido (vendored)
E medios / recursos binarios                F generado, minificado, archivos de bloqueo
G textos de licencia y legales              H documentación
I datos, enlaces simbólicos, submódulos, vacío    J empaquetado de Debian
K metadatos del repositorio (CI, archivos de git)   L licencia u origen desconocido (nunca se asigna)
M contradicción entre las evidencias de licencia (nunca se asigna)
"""
import os
import re
from dataclasses import dataclass, field

import headers as H

CATEGORIES = "ABCDEFGHIJKLM"
GPL3_COMPATIBLE_BLOCKERS = {"GPL-2.0-only"}


@dataclass
class RepoContext:
    name: str = ""
    trust_history: bool = True
    license_files: dict = field(default_factory=dict)   # directorio -> familia de licencia como "GPL-3.0"


@dataclass
class FileRecord:
    path: str
    category: str = "L"
    reason: str = ""
    license: str = None
    license_status: str = "none"
    holders: list = field(default_factory=list)
    action: str = "none"      # none | insert-header | sidecar | blocked | rejected
    eligible: bool = False
    lang: str = None
    first_tlania: str = None
    last_tlania: str = None
    tlania_commits: int = 0
    other_commits: int = 0
    problems: list = field(default_factory=list)
    sha1: str = None
    decision: str = None      # veredicto de --decisions (ORIGINAL | INHERITED | UNCLEAR), cuando se aplicó uno
    info: object = field(default=None, repr=False)
    prov: object = field(default=None, repr=False)

    def as_dict(self):
        return {
            "path": self.path, "category": self.category, "reason": self.reason, "license": self.license,
            "license_status": self.license_status, "holders": self.holders, "action": self.action,
            "eligible": self.eligible, "language": self.lang, "first_tlania": self.first_tlania,
            "last_tlania": self.last_tlania, "tlania_commits": self.tlania_commits,
            "other_commits": self.other_commits, "problems": self.problems,
            **({"decision": self.decision} if self.decision else {}),
        }


def license_file_family(data):
    """'GPL-3.0' / 'GPL-2.0' / 'AGPL-3.0' ... de un archivo de licencia, o None cuando no es una única licencia GNU."""
    t = re.sub(r"\s+", " ", data[:6000].decode("utf-8", "replace"))
    m = re.search(r"GNU (AFFERO |LESSER |LIBRARY )?GENERAL PUBLIC LICENSE Version (\d(?:\.\d)?)", t, re.I)
    if not m:
        return None
    fam = {"AFFERO": "AGPL", "LESSER": "LGPL", "LIBRARY": "LGPL"}.get((m.group(1) or "").strip().upper(), "GPL")
    v = m.group(2)
    return "%s-%s" % (fam, v if "." in v else v + ".0")


def _glob_any(path, pats):
    return any(H.glob_match(path, p) for p in pats or [])


def _contradicts(spdx, family):
    """La licencia de encabezado ``spdx`` no puede distribuirse bajo un archivo de licencia de módulo de la ``family``."""
    m = re.match(r"(A?L?GPL)-(\d\.\d)-(only|or-later)", spdx or "")
    f = re.match(r"(A?L?GPL)-(\d\.\d)", family or "")
    if not m or not f:
        return False
    if m.group(1) != f.group(1):
        return True
    hv, fv = float(m.group(2)), float(f.group(2))
    return hv != fv if m.group(3) == "only" else hv > fv


def _module_license(path, ctx):
    d = os.path.dirname(path)
    while d:
        if d in ctx.license_files:
            return ctx.license_files[d]
        d = os.path.dirname(d)
    return None


def _non_source(path, data, mode, cfg):
    parts = path.split("/")
    base = parts[-1]
    ext = os.path.splitext(base)[1].lower()
    if mode in ("120000", "160000"):
        return "I", "symlink-or-submodule"
    if not data:
        return "I", "empty-file"
    if _glob_any(path, cfg.get("vendored_globs")):
        return "D", "vendored-third-party"
    if base in cfg.get("legal_names", []) or _glob_any(path, cfg.get("legal_globs")):
        return "G", "legal-text"
    if parts[0] == "debian":
        return "J", "debian-packaging"
    if _glob_any(path, cfg.get("meta_globs")):
        return "K", "repository-metadata"
    if _glob_any(path, cfg.get("generated_globs")):
        return "F", "generated"
    if ext in cfg.get("media_extensions", []) or b"\x00" in data[:8192]:
        return "E", "media-or-binary"
    if ext in cfg.get("docs_extensions", []):
        return "H", "documentation"
    if ext in cfg.get("data_extensions", []):
        return "I", "data-format"
    return None


def classify_file(path, data, mode, prov, cfg, ctx):
    rec = FileRecord(path=path, prov=prov)
    if prov:
        rec.first_tlania, rec.last_tlania = prov.first_tlania, prov.last_tlania
        rec.tlania_commits, rec.other_commits = prov.tlania_commits, prov.other_commits
    ns = _non_source(path, data, mode, cfg)
    if ns:
        rec.category, rec.reason = ns
        return rec
    lang = H.lang_for(path, data, cfg.get("language_globs"))
    rec.lang = lang
    holder_pats = cfg["identity"].get("holder_patterns")
    info = H.analyze(data, lang, holder_pats, cfg.get("header_scan_lines", 80))
    rec.info = info
    if info.unsupported == "binary":
        rec.category, rec.reason = "E", "media-or-binary"
        return rec
    rec.holders = list(info.holders)
    rec.license, rec.license_status = info.license.spdx, info.license.status
    if _glob_any(path, cfg.get("contradiction_globs", {}).get(ctx.name)):
        rec.category, rec.reason = "M", "configured-contradiction"
        return rec
    if info.unsupported:
        rec.category, rec.reason = "L", "unsupported:" + info.unsupported
        return rec
    tl_rx = re.compile("|".join(holder_pats or [H.TLANIA_NAME]), re.I)
    notice = bool(info.region and info.notice_text and H.NOTICE_RX.search(info.notice_text))
    if lang is None and info.notice_in_head:
        rec.category, rec.reason = "L", "unparsed-notice"
        return rec
    if lang is not None and not notice and info.notice_in_head:
        rec.category, rec.reason = "L", "unparsed-notice"
        return rec
    third_party = [h for h in info.holders if not tl_rx.search(h)]
    if notice:
        if info.has_tlania_header:
            modified = "Modifications Copyright" in info.notice_text
            rec.category = "B" if (modified or third_party) else "C"
            rec.reason, rec.eligible = "already-compliant", rec.category in cfg["eligible_categories"]
            return rec
        st = info.license.status
        if st == "conflict":
            rec.category, rec.reason = "M", "conflicting-license-text"
            return rec
        if st == "pointer":
            rec.category, rec.reason = "L", "license-pointer"
            return rec
        if st != "decided":
            rec.category, rec.reason = "L", "license-text-not-decidable" if st == "ambiguous" else "notice-without-license"
            return rec
        fam = _module_license(path, ctx)
        if fam and _contradicts(info.license.spdx, fam):
            rec.category, rec.reason = "M", "header-contradicts-module-license:%s" % fam
            return rec
        if info.holders and not third_party:
            rec.category, rec.reason = "C", "tlania-holder-header"
            rec.eligible, rec.action = "C" in cfg["eligible_categories"], "insert-header"
            return rec
        if prov is None:
            rec.category, rec.reason = "L", "provenance-unavailable"
            return rec
        if prov.tlania_commits == 0:
            rec.category, rec.reason = "A", "inherited-unmodified"
            return rec
        rec.category, rec.reason = "B", "inherited-modified"
        rec.eligible = "B" in cfg["eligible_categories"]
        rec.action = "insert-header" if rec.eligible else "none"
        return rec
    # sin encabezado alguno: nunca se asigna una licencia a algo que puede ser heredado
    if prov is None:
        rec.category, rec.reason = "L", "provenance-unavailable"
    elif prov.tlania_commits > 0 and prov.other_commits == 0 and ctx.trust_history and prov.added_by_tlania:
        rec.category, rec.reason = "C", "no-header-only-tlania-commits"
        rec.eligible = "C" in cfg["eligible_categories"]
        rec.action = ("insert-header" if lang else "sidecar") if rec.eligible else "none"
    else:
        rec.category = "L"
        rec.reason = "no-header-inherited-or-untrusted-history" if prov.other_commits or not ctx.trust_history else "no-header-no-tlania-history"
    return rec


def resolve_original_license(records, setting):
    """Licencia para archivos originales de Tlania sin encabezado; None significa que se requiere una decisión documentada."""
    if setting and setting != "auto":
        return setting
    seen = {r.license for r in records if r.category in ("A", "B") and r.license}
    if seen & GPL3_COMPATIBLE_BLOCKERS:
        return None
    return "GPL-3.0-or-later"
