# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later

"""Procedencia en git: quién modificó cada archivo y cuándo. Solo lectura (únicamente git log)."""
import re
import subprocess
from dataclasses import dataclass, field

SEP = "\x01"
FMT = SEP + "%H\x1f%an\x1f%ae\x1f%aI"


@dataclass
class Provenance:
    commits: int = 0
    tlania_commits: int = 0
    other_commits: int = 0
    first_tlania: str = None   # AAAA-MM-DD del primer commit hecho con la identidad de Tlania
    last_tlania: str = None
    added_by_tlania: bool = None
    history: list = field(default_factory=list, repr=False)   # (fecha, es_tlania)

    def years(self):
        if not self.first_tlania:
            return None
        a, b = self.first_tlania[:4], self.last_tlania[:4]
        return a if a == b else "%s-%s" % (a, b)


def _git(repo, *args):
    r = subprocess.run(["git", "-c", "core.quotepath=off", "-C", repo, *args], capture_output=True)
    if r.returncode != 0:
        return None
    return r.stdout.decode("utf-8", "replace")


def is_tlania(name, email, identity):
    return (name or "").strip().lower() in {n.lower() for n in identity.get("names", [])} or \
        (email or "").strip().lower() in {e.lower() for e in identity.get("emails", [])}


def _summarize(commits, identity):
    p = Provenance()
    for date, name, email in commits:
        t = is_tlania(name, email, identity)
        p.commits += 1
        p.history.append((date, t))
        if t:
            p.tlania_commits += 1
            if p.first_tlania is None or date < p.first_tlania:
                p.first_tlania = date
            if p.last_tlania is None or date > p.last_tlania:
                p.last_tlania = date
        else:
            p.other_commits += 1
    if commits:
        first = min(range(len(commits)), key=lambda i: commits[i][0])
        p.added_by_tlania = is_tlania(commits[first][1], commits[first][2], identity)
    return p


def load_history(repo, identity, similarity=30):
    """Una pasada de ``git log``; se siguen los renombrados (``-M``) trasladando el historial a la nueva ruta.

    Devuelve {ruta: Provenance} para las rutas presentes en HEAD, o None cuando el historial no está disponible.
    """
    out = _git(repo, "log", "--topo-order", "--reverse", "--no-merges", "-M%d%%" % similarity,
               "--name-status", "--format=" + FMT)
    if out is None:
        return None
    lineage = {}
    cur = None
    for line in out.split("\n"):
        if line.startswith(SEP):
            h, name, email, iso = line[1:].split("\x1f")
            cur = (iso[:10], name, email)
            continue
        if not line.strip() or cur is None:
            continue
        parts = line.split("\t")
        st = parts[0]
        if st.startswith("R") and len(parts) >= 3:
            lineage[parts[2]] = lineage.pop(parts[1], []) + [cur]
        elif st.startswith("C") and len(parts) >= 3:
            lineage.setdefault(parts[2], []).append(cur)
        elif st == "D":
            lineage.pop(parts[1], None)
        elif len(parts) >= 2:
            lineage.setdefault(parts[1], []).append(cur)
    return {p: _summarize(c, identity) for p, c in lineage.items()}


def follow_history(repo, path, identity):
    """Historial por archivo con ``git log --follow`` (implementación de referencia de la cadena de renombrados)."""
    out = _git(repo, "log", "--follow", "--format=" + FMT, "--", path)
    if out is None:
        return None
    commits = []
    for line in out.split("\n"):
        if line.startswith(SEP):
            h, name, email, iso = line[1:].split("\x1f")
            commits.append((iso[:10], name, email))
    return _summarize(commits, identity)
