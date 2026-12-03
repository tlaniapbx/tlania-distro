#!/usr/bin/env python3
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later

"""tlania license-audit: clasifica los archivos rastreados, planifica cambios que solo tocan encabezados, reporta. Simulación por omisión.

  python3 -I tools/license-audit/audit.py [--config FILE] [--patch-dir DIR] [--report-dir DIR]
                                          [--apply] [--allow-dirty] REPO [REPO ...]

No se escribe nada dentro de un repositorio salvo que se indique --apply, y entonces solo para las
categorías elegibles (B, C por omisión) y solo después de que validate.py demuestre que el cambio es una inserción pura de
líneas de comentario (tokens de código sin cambios, avisos originales preservados, sin encabezado duplicado).
"""
import argparse
import difflib
import hashlib
import os
import subprocess
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

import classify as C          # noqa: E402
import config as CFG          # noqa: E402
import headers as H           # noqa: E402
import provenance as P        # noqa: E402
import report as R            # noqa: E402
import validate as V          # noqa: E402

LICENSE_NAMES = ("LICENSE", "LICENCE", "COPYING")


def git(repo, *args):
    r = subprocess.run(["git", "-c", "core.quotepath=off", "-C", repo, *args], capture_output=True)
    if r.returncode:
        raise SystemExit("git %s failed in %s: %s" % (" ".join(args), repo, r.stderr.decode("utf-8", "replace").strip()))
    return r.stdout


def tracked(repo):
    out = git(repo, "ls-files", "-s", "-z").decode("utf-8", "surrogateescape")
    files = []
    for ent in out.split("\0"):
        if ent:
            meta, _, path = ent.partition("\t")
            files.append((path, meta.split()[0]))
    return files


def read_file(repo, path, mode):
    full = os.path.join(repo, path)
    if mode == "120000":
        return os.readlink(full).encode("utf-8", "surrogateescape")
    if mode == "160000" or not os.path.isfile(full):
        return b""
    with open(full, "rb") as f:
        return f.read()


def identity_tuple(cfg):
    return (cfg["identity"]["name"], cfg["identity"]["email"])


def _years_dates(prov):
    if prov is None or not prov.first_tlania:
        return None, None, None
    return prov.years(), prov.first_tlania, prov.last_tlania


VERDICTS = ("ORIGINAL", "INHERITED", "UNCLEAR")
VERDICT_COLUMNS = ["path", "verdict", "evidence", "upstream_path"]


def load_verdicts(decisions_dir, repo_name):
    """{ruta: veredicto} desde ``<decisions_dir>/<repo_name>.verdict.tsv`` ({} cuando el repositorio no tiene archivo).

    Columnas: path, verdict, evidence, upstream_path. Una ruta listada más de una vez con veredictos
    distintos es UNCLEAR (falla de forma cerrada). Un archivo mal formado es un error, nunca se omite en silencio."""
    f = os.path.join(decisions_dir, repo_name + ".verdict.tsv")
    if not os.path.isfile(f):
        return {}
    with open(f, encoding="utf-8", errors="surrogateescape", newline="") as fh:
        lines = fh.read().split("\n")
    header = [c.strip() for c in lines[0].rstrip("\r").split("\t")] if lines else []
    if header[:4] != VERDICT_COLUMNS:
        raise SystemExit("%s: header must be %s" % (f, "<TAB>".join(VERDICT_COLUMNS)))
    out = {}
    for n, line in enumerate(lines[1:], 2):
        line = line.rstrip("\r")
        if not line.strip():
            continue
        cols = line.split("\t")
        verdict = cols[1].strip().upper() if len(cols) > 1 else ""
        if not cols[0] or verdict not in VERDICTS:
            raise SystemExit("%s:%d: invalid row or verdict %r (expected one of %s)" % (f, n, verdict, "/".join(VERDICTS)))
        path = cols[0]
        out[path] = verdict if out.get(path, verdict) == verdict else "UNCLEAR"
    return out


def plan_change(rec, data, original_license, cfg, tracked_paths, repo_name="", decided=False):
    """Devuelve ("insert", new_bytes) / ("sidecar", (path, bytes)) / (None, motivo).

    ``decided``: el archivo fue desbloqueado por un veredicto ORIGINAL de --decisions y ``original_license`` es la
    clave de configuración ``decided_original_license``; el encabezado entonces lleva el aviso corto correspondiente."""
    ident = identity_tuple(cfg)
    years, first, last = _years_dates(rec.prov)
    if rec.action == "sidecar":
        side = rec.path + ".license"
        if side in tracked_paths:
            return None, "sidecar-exists"
        lic = original_license
        if not lic:
            return None, "needs-license-decision"
        if not years:
            return None, "no-verifiable-years"
        return "sidecar", (side, H.render_sidecar(lic, years, ident))
    info = rec.info
    if not years:
        return None, "no-verifiable-years"
    try:
        if rec.category == "B":
            block = H.render_modified(rec.lang, info.newline, rec.holders, None if info.has_spdx else rec.license,
                                      years, first, last, ident,
                                      issabel_derived=repo_name in (cfg.get("issabel_derived_repos") or []))
        elif decided:
            block = H.render_decided_original(rec.lang, info.newline, original_license, years, ident,
                                              issabel_derived=repo_name in (cfg.get("issabel_derived_repos") or []))
        else:
            lic = rec.license or original_license
            if not lic:
                return None, "needs-license-decision"
            block = H.render_original(rec.lang, info.newline, lic, years, ident)
    except H.HeaderError as e:
        return None, "unsafe-header-text: %s" % e
    return "insert", H.insert_header(data, info, block)


def make_patch(path, old, new):
    """diff unificado estilo git (bytes) para un archivo; ``old`` None significa un archivo nuevo."""
    a = [] if old is None else old.decode("utf-8", "surrogateescape").splitlines(True)
    b = new.decode("utf-8", "surrogateescape").splitlines(True)
    out = ["diff --git a/%s b/%s\n" % (path, path)]
    if old is None:
        out.append("new file mode 100644\n")
    diff = difflib.unified_diff(a, b, "/dev/null" if old is None else "a/" + path, "b/" + path, n=3, lineterm="\n")
    in_hunk = False
    for line in diff:
        in_hunk = in_hunk or line.startswith("@@")
        out.append(line)
        if in_hunk and line[:1] in " +-" and not line.endswith("\n"):
            out.append("\n\\ No newline at end of file\n")
    return "".join(out).encode("utf-8", "surrogateescape")


def audit_repo(repo, cfg, apply=False, allow_dirty=False, decisions_dir=None):
    repo = os.path.realpath(repo)
    name = os.path.basename(repo)
    rcfg = (cfg.get("repos") or {}).get(name) or {}
    files = tracked(repo)
    tracked_paths = {p for p, _ in files}
    identity = {"names": cfg["identity"]["git_names"], "emails": cfg["identity"]["git_emails"]}
    history = P.load_history(repo, identity, cfg.get("rename_similarity", 30))
    data_of, lic_files = {}, {}
    for path, mode in files:
        data = read_file(repo, path, mode)
        data_of[path] = data
        base = os.path.basename(path)
        if "/" in path and base.split(".")[0].upper() in LICENSE_NAMES:
            fam = C.license_file_family(data)
            if fam:
                lic_files[os.path.dirname(path)] = fam
    ctx = C.RepoContext(name=name, trust_history=rcfg.get("trust_history", True), license_files=lic_files)
    recs = []
    for path, mode in files:
        prov = history.get(path) if history is not None else None
        if history is not None and prov is None:
            prov = P.Provenance()          # rastreado pero nunca en un commit: no hay historial que reclamar
        rec = C.classify_file(path, data_of[path], mode, prov, cfg, ctx)
        rec.sha1 = hashlib.sha1(data_of[path]).hexdigest() if mode not in ("120000", "160000") else None
        recs.append(rec)
    original = C.resolve_original_license(recs, rcfg.get("original_license", cfg.get("original_license", "auto")))
    patches, writes = [], []
    verdicts = load_verdicts(decisions_dir, name) if decisions_dir else {}
    decided_license = cfg.get("decided_original_license")
    stats = {"original": 0, "inherited": 0, "unclear": 0, "unlisted": 0, "ignored": 0}
    blocked_paths = set()
    for rec in recs:
        if rec.action not in ("insert-header", "sidecar"):
            continue
        data = data_of[rec.path]
        # --decisions: solo se busca un archivo C sin encabezado que necesita una decisión de licencia
        unlockable = bool(decisions_dir) and original is None and rec.category == "C" and rec.license is None
        decided = False
        if unlockable:
            blocked_paths.add(rec.path)
            verdict = verdicts.get(rec.path)
            if verdict is None:
                stats["unlisted"] += 1
            else:
                rec.decision = verdict
                stats[verdict.lower()] += 1
                if verdict != "ORIGINAL":
                    rec.category, rec.eligible, rec.action = "L", False, "blocked"
                    rec.reason = "inherited-upstream" if verdict == "INHERITED" else "originality-unclear"
                    continue
                if decided_license:
                    decided = True
        kind, res = plan_change(rec, data, decided_license if decided else original, cfg, tracked_paths, name, decided=decided)
        if kind is None and res == "sidecar-exists":
            rec.action, rec.reason = "none", "already-compliant (sidecar)"
            continue
        if kind is None:
            rec.action, rec.reason = "blocked", "%s (%s)" % (rec.reason, res)
            continue
        if kind == "insert":
            problems = V.validate_change(data, res, rec.lang, expect_license=decided_license if decided else None)
            if problems:
                rec.problems = problems
                miss = [p for p in problems if p.startswith("original-holder-not-carried")]
                rec.action = "blocked" if miss else "rejected"
                if miss:
                    rec.reason = "original-holder-not-carried (%s)" % rec.reason
                continue
            patches.append(make_patch(rec.path, data, res))
            writes.append((rec.path, res))
        else:
            side, sdata = res
            patches.append(make_patch(side, None, sdata))
            writes.append((side, sdata))
        rec.action = "planned"
    if apply:
        dirty = git(repo, "status", "--porcelain", "--untracked-files=no").decode().strip()
        if dirty and not allow_dirty:
            raise SystemExit("refusing --apply: repository %s has uncommitted tracked changes (dirty); commit or stash first" % name)
        for path, new in writes:
            full = os.path.join(repo, path)
            with open(full, "wb") as f:     # en el mismo lugar: conserva el modo del archivo y los atributos del inodo
                f.write(new)
        for rec in recs:
            if rec.action == "planned":
                rec.action = "applied"
    stats["ignored"] = sum(1 for p in verdicts if p not in blocked_paths)
    audit_repo.patches, audit_repo.writes, audit_repo.decision_stats = patches, writes, stats if decisions_dir else None
    return recs


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("repos", nargs="+", help="repository working trees (never upstream or third-party clones)")
    ap.add_argument("--config")
    ap.add_argument("--dry-run", action="store_true", help="default: report and plan, write nothing in the repos")
    ap.add_argument("--apply", action="store_true", help="write header changes for eligible categories only")
    ap.add_argument("--allow-dirty", action="store_true")
    ap.add_argument("--patch-dir", help="write <repo>.patch with every planned change (outside the repos)")
    ap.add_argument("--report-dir", help="write <repo>.json, .csv and .spdx.json (outside the repos)")
    ap.add_argument("--decisions", metavar="DIR", help="directory with <repo-dir-name>.verdict.tsv files (path, verdict, "
                    "evidence, upstream_path): ORIGINAL unlocks needs-license-decision files")
    ap.add_argument("--formats", default="json,csv,spdx")
    a = ap.parse_args(argv)
    if a.apply and a.dry_run:
        ap.error("--apply and --dry-run are mutually exclusive")
    if a.decisions and not os.path.isdir(a.decisions):
        sys.stderr.write("error: --decisions %s is not a directory\n" % a.decisions)
        return 2
    cfg = CFG.load(a.config)
    repos = [os.path.realpath(r) for r in a.repos]
    for d in (a.patch_dir, a.report_dir):
        if d:
            rd = os.path.realpath(d)
            for r in repos:
                if rd == r or rd.startswith(r + os.sep):
                    sys.stderr.write("error: output directory %s is inside repository %s\n" % (d, r))
                    return 2
    for repo in repos:
        if not os.path.isdir(os.path.join(repo, ".git")) and not os.path.isfile(os.path.join(repo, ".git")):
            sys.stderr.write("error: %s is not a git working tree\n" % repo)
            return 2
        try:
            recs = audit_repo(repo, cfg, apply=a.apply, allow_dirty=a.allow_dirty, decisions_dir=a.decisions)
        except SystemExit as e:
            sys.stderr.write("error: %s\n" % e)
            return 2
        name = os.path.basename(repo)
        s = R.summary(recs)
        changes = sum(1 for r in recs if r.action in ("planned", "applied"))
        if a.patch_dir and audit_repo.patches:
            os.makedirs(a.patch_dir, exist_ok=True)
            with open(os.path.join(a.patch_dir, name + ".patch"), "wb") as f:
                f.write(b"".join(audit_repo.patches))
        if a.report_dir:
            R.write_all(a.report_dir, name, recs, {"mode": "apply" if a.apply else "dry-run"}, a.formats.split(","))
        cats = " ".join("%s=%d" % kv for kv in s["by_category"].items())
        blocked = sum(1 for r in recs if r.action in ("blocked", "rejected"))
        print("%s: files=%d %s | changes: %d (%s) blocked/rejected: %d" % (
            name, s["files"], cats, changes, "applied" if a.apply else "dry-run", blocked))
        ds = audit_repo.decision_stats
        if ds is not None:
            print("%s: decisions: original=%d inherited=%d unclear=%d unlisted=%d ignored-rows=%d" % (
                name, ds["original"], ds["inherited"], ds["unclear"], ds["unlisted"], ds["ignored"]))
    return 0


if __name__ == "__main__":
    sys.exit(main())
