#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# rewrite-history.sh - reescritura del historial SOLO SOBRE COPIAS ESPEJO: nunca hace push.
#
# Qué hace la reescritura, con git-filter-repo, sobre cada ref de cada espejo:
#   P1  cada número de teléfono nombrado por un término PHONE o por --phone-id   -> <phone>          (contenido, mensajes)
#   P2  el correo institucional del propietario (véase abajo)                    -> el correo del proyecto (contenido, mensajes)
#       y, en los metadatos de autor/committer/tagger, un mailmap a "<project name> <project e-mail>"
#   P3  el login personal de GitHub (el término <person-login>)                  -> tlaniapbx        (contenido, mensajes)
# Los commits de cualquier otra persona conservan su identidad byte por byte. Los commits vacíos y degenerados se conservan
# (--prune-empty never, --prune-degenerate never), así que la cuenta de commits por ref no cambia.
# Los blobs binarios (un NUL en los primeros 8 KiB) nunca se editan; --verify lista los que aún contienen
# un término (p. ej. el llavero de publicación).
#
# Uso:
#   tools/rewrite-history.sh --mirror-dir DIR [--prepare SRC_ROOT] [--rewrite] [--verify] [options]
# Acciones (cualquier combinación, se ejecutan en este orden):
#   --prepare SRC_ROOT  para cada repositorio, se lee SRC_ROOT/<repo> (nunca se escribe) y se hacen dos copias
#                       bare: DIR/<repo>.orig.git (las refs del remoto "official" como
#                       ramas, refs/remotes/official/* -> refs/heads/*, más refs/tags/*; se conserva como
#                       el estado previo) y DIR/<repo>.git (un espejo de esa, la que se reescribe).
#                       DIR/<repo>.lease registra los SHA previos (los valores de --force-with-lease).
#   --rewrite           ejecuta git-filter-repo en cada DIR/<repo>.git; rechaza un espejo que tenga un
#                       remoto configurado o que ya fue reescrito. El mapa commit viejo->nuevo se
#                       copia a DIR/maps/<repo>.commit-map (y .ref-map).
#   --verify            compara DIR/<repo>.orig.git con DIR/<repo>.git; reporta en DIR/report/:
#                       (a) P1-P3 restantes en blobs de texto, objetos commit y tag (debe ser 0; se listan los blobs binarios
#                           que contienen un término) y tools/audit-personal-data.sh sobre cada
#                           punta y el historial (los hallazgos cuyo valor es un valor P1/P3 deben ser 0);
#                       (b) por punta de rama/tag, cada blob modificado es igual al blob anterior con las mismas
#                           sustituciones aplicadas, mismas rutas y modos;
#                       (c) conteo de commits por ref sin cambios; (d) identidades ajenas al propietario (autor,
#                       committer, tagger, con conteos) sin cambios, y el propietario solo como identidad del proyecto;
#                       (e) tipos de tag sin cambios, cada tag se resuelve al commit mapeado, los mensajes de tag
#                           son iguales a los anteriores con los reemplazos; (f) el mapa de commits cubre cada commit anterior.
#                       Estado de salida 1 cuando falla una verificación.
# Opciones:
#   --terms FILE       archivo de términos de tools/audit-personal-data.sh (por omisión: $AUDIT_TERMS_FILE);
#                      categorías usadas: PERSON con placeholders <person> (nombre del propietario), <person-org>
#                      (dominio institucional), <person-login> (login); PHONE (P1). Repetible.
#   --allow FILE       archivo de permitidos que --verify pasa a tools/audit-personal-data.sh.
#   --phone-id ID      un teléfono P1 por su id de valor (primeros 10 dígitos hex del SHA-256 del valor,
#                      tal como lo imprime tools/audit-personal-data.sh); el valor se busca en los blobs de texto
#                      de las copias .orig.git. Repetible.
#   --repos "A B ..."  repositorios (por omisión: tlania-distro y repo/components.list).
#   --project-email E  el correo de la identidad del proyecto (por omisión taniapbx@gmail.com); su nombre es el
#                      nombre de autor más frecuente con ese correo en las copias .orig.git.
#   --login-to NAME    reemplazo del login (por omisión tlaniapbx).
# El correo institucional no se escribe en ninguna parte: es todo correo de identidad cuyo nombre coincide con
# <person> y cuya dirección coincide con <person-org>, distinto del correo del proyecto.
# Las expresiones de filter-repo y los archivos mailmap se generan en cada ejecución en un directorio mktemp -d
# (modo 0700) y se eliminan al salir; no se imprime ningún valor de un término. DIR debe estar fuera de todo
# repositorio y se crea con modo 0700. No hay modo de push: el push es un paso aparte.
set -euo pipefail
umask 077

die() { echo "rewrite-history: $*" >&2; exit 2; }
here=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
dir="" src="" do_rewrite=0 do_verify=0 repos="" allow="" project_email=taniapbx@gmail.com login_to=tlaniapbx
terms=() phone_ids=()
[ -n "${AUDIT_TERMS_FILE:-}" ] && terms=("$AUDIT_TERMS_FILE")
terms_given=0
while [ $# -gt 0 ]; do
    case "$1" in
        --mirror-dir) dir=${2:-}; shift 2 ;;
        --prepare) src=${2:-}; [ -n "$src" ] || die "--prepare needs SRC_ROOT"; shift 2 ;;
        --rewrite) do_rewrite=1; shift ;;
        --verify) do_verify=1; shift ;;
        --terms) [ "$terms_given" = 1 ] || terms=(); terms_given=1; terms+=("${2:-}"); shift 2 ;;
        --allow) allow=${2:-}; shift 2 ;;
        --phone-id) [[ ${2:-} =~ ^[0-9a-f]{10}$ ]] || die "--phone-id needs 10 hex digits"; phone_ids+=("$2"); shift 2 ;;
        --repos) repos=${2:-}; shift 2 ;;
        --project-email) project_email=${2:-}; shift 2 ;;
        --login-to) login_to=${2:-}; shift 2 ;;
        -h|--help) sed -n '2,50p' "$0"; exit 0 ;;
        *) die "unknown argument: $1 (see --help)" ;;
    esac
done
[ -n "$dir" ] || die "--mirror-dir DIR is required (see --help)"
[ -n "$src" ] || [ "$do_rewrite" = 1 ] || [ "$do_verify" = 1 ] || die "no action: give --prepare, --rewrite and/or --verify"
[ "${#terms[@]}" -gt 0 ] || die "no terms file: give --terms FILE or set AUDIT_TERMS_FILE"
for f in "${terms[@]}" ${allow:+"$allow"}; do [ -r "$f" ] || die "cannot read $f"; done
[[ $login_to =~ ^[A-Za-z0-9-]+$ ]] || die "--login-to must be a GitHub account name"
[[ $project_email =~ ^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+$ ]] || die "--project-email is not an e-mail address"
if [ -z "$repos" ]; then
    repos="tlania-distro $(grep -v '^[[:space:]]*#' "$here/repo/components.list" | tr '\n' ' ')"
fi
read -r -a repo_list <<< "$repos"
fr=${GIT_FILTER_REPO:-$(command -v git-filter-repo || true)}
[ -z "$fr" ] && [ -x "$HOME/.local/bin/git-filter-repo" ] && fr=$HOME/.local/bin/git-filter-repo

mkdir -p "$dir"; chmod 0700 "$dir"; dir=$(cd "$dir" && pwd)
if git -C "$dir" rev-parse --git-dir > /dev/null 2>&1; then die "$dir is inside a git repository: use a directory outside every repository"; fi
tmp=$(mktemp -d); chmod 0700 "$tmp"
trap 'rm -rf "$tmp"' EXIT

# ---- Auxiliar en Python: reglas, búsqueda de teléfonos, verificación ----------------------------------------
cat > "$tmp/rh.py" <<'PY'
import collections, hashlib, json, os, re, subprocess, sys

def die(msg):
    print("rewrite-history: " + msg, file=sys.stderr); sys.exit(2)

def git(gd, *args, inp=None):
    return subprocess.run(["git", "--git-dir=" + gd, *args], input=inp, capture_output=True, check=True).stdout

def vid(v):
    return hashlib.sha256(v if isinstance(v, bytes) else v.encode()).hexdigest()[:10]

def load_terms(files):
    out = []
    for f in files:
        with open(f, encoding="utf-8") as fh:
            for line in fh:
                line = line.rstrip("\n")
                if re.match(r"^\s*(#|$)", line): continue
                p = line.split("\t")
                if len(p) < 2: continue
                cat, rx, ph = p[0], p[1], (p[2] if len(p) > 2 else "")
                try: c = re.compile(rx.encode())
                except re.error as e: die("a %s term (%s) is not a Python regex: %s" % (cat, ph or "-", e))
                out.append((cat, rx, ph, c))
    return out

def reachable(gd):
    """{sha: path} of every object reachable from any ref (path '' for commits)."""
    objs = {}
    for line in git(gd, "rev-list", "--objects", "--all").split(b"\n"):
        if not line: continue
        sha, _, path = line.partition(b" ")
        objs.setdefault(sha.decode(), path.decode("utf-8", "replace"))
    for line in git(gd, "for-each-ref", "--format=%(objectname)", "refs/tags").split(b"\n"):
        if line: objs.setdefault(line.decode(), "")
    return objs

def iter_objects(gd, shas):
    p = subprocess.Popen(["git", "--git-dir=" + gd, "cat-file", "--batch"], stdin=subprocess.PIPE, stdout=subprocess.PIPE)
    import threading
    def feed():
        for s in shas: p.stdin.write(s.encode() + b"\n")
        p.stdin.close()
    t = threading.Thread(target=feed); t.start()
    while True:
        h = p.stdout.readline()
        if not h: break
        sha, typ, size = h.split()
        data = p.stdout.read(int(size)); p.stdout.read(1)
        yield sha.decode(), typ.decode(), data
    t.join(); p.wait()

def is_binary(b): return b"\0" in b[:8192]

def identities(gd):
    c = collections.Counter()
    fmt = "%an%x00%ae%x00%cn%x00%ce"
    for line in git(gd, "log", "--all", "--format=" + fmt).decode("utf-8", "replace").split("\n"):
        if not line: continue
        an, ae, cn, ce = line.split("\0")
        c[("author", an, ae)] += 1; c[("committer", cn, ce)] += 1
    for line in git(gd, "for-each-ref", "--format=%(objecttype)%00%(taggername)%00%(taggeremail)", "refs/tags").decode("utf-8", "replace").split("\n"):
        if not line: continue
        t, n, e = line.split("\0")
        if t == "tag": c[("tagger", n, e.strip("<>"))] += 1
    return c

PHONE = re.compile(rb"(?<![\w.:/#=%-])\+?\d{7,15}(?![\w.:/%-])")

def cmd_rules(a):
    # rules OUT PROJECT_EMAIL LOGIN_TO MIRRORDIR "REPOS" "PHONE_IDS" TERMS...
    out, pmail, login_to, mdir, repos, pids, terms = a[0], a[1], a[2], a[3], a[4].split(), a[5].split(), a[6:]
    t = load_terms(terms)
    by = {ph: c for cat, rx, ph, c in t if cat == "PERSON"}
    for need in ("<person>", "<person-org>", "<person-login>"):
        if need not in by: die("the terms file has no PERSON term with placeholder " + need)
    login_rx = [rx for cat, rx, ph, c in t if cat == "PERSON" and ph == "<person-login>"]
    phone_rx = [rx for cat, rx, ph, c in t if cat == "PHONE"]
    origs = [os.path.join(mdir, r + ".orig.git") for r in repos]
    for o in origs:
        if not os.path.isdir(o): die("missing %s: run --prepare first" % o)
    ids = collections.Counter()
    for o in origs: ids.update(identities(o))
    inst = sorted({e for (_, n, e) in ids if by["<person>"].search(n.encode()) and by["<person-org>"].search(e.encode()) and e.lower() != pmail.lower()})
    foreign = sorted({e for (_, n, e) in ids if by["<person-org>"].search(e.encode()) and not by["<person>"].search(n.encode())})
    if foreign: die("%d identity e-mail(s) at the institutional domain belong to someone else: decide by hand" % len(foreign))
    if not inst: die("no institutional e-mail of the owner found in the identities")
    names = collections.Counter({n: k for (role, n, e), k in ids.items() if role == "author" and e.lower() == pmail.lower()})
    if not names: die("no commit authored with the project e-mail: cannot derive the project name")
    pname = names.most_common(1)[0][0]
    phones = set()
    if pids:
        want = set(pids)
        for o in origs:
            objs = reachable(o)
            for sha, typ, data in iter_objects(o, list(objs)):
                if typ != "blob" or is_binary(data): continue
                for m in PHONE.finditer(data):
                    if vid(m.group()) in want: phones.add(m.group().lstrip(b"+").decode())
        found = {vid(p) for p in phones} | {vid("+" + p) for p in phones}
        missing = [i for i in pids if i not in found]
        if missing: die("--phone-id not found in any text blob: " + " ".join(missing))
    lines = []
    for e in inst:
        lines.append("regex:(?i)(?<![A-Za-z0-9._%%+-])%s(?![A-Za-z0-9-])==>%s" % (re.escape(e), pmail))
    for p in sorted(phones):
        lines.append("regex:(?<!\\d)%s(?!\\d)==><phone>" % re.escape(p))
    for rx in phone_rx:
        lines.append("regex:(?<!\\d)(?:%s)(?!\\d)==><phone>" % rx)
    for rx in login_rx:
        lines.append("regex:%s==>%s" % (rx, login_to))
    for l in lines:
        if l.count("==>") != 1 or "\n" in l: die("a generated expression cannot be written safely")
    with open(os.path.join(out, "expressions.txt"), "w") as f: f.write("\n".join(lines) + "\n")
    with open(os.path.join(out, "mailmap"), "w") as f:
        for e in inst: f.write("%s <%s> <%s>\n" % (pname, pmail, e))
    scan = {"P1": [re.escape(p) for p in sorted(phones)] + phone_rx,
            "P2": ["(?i)" + re.escape(e) for e in inst],
            "P3": login_rx,
            "owner_name": [rx for cat, rx, ph, c in t if cat == "PERSON" and ph == "<person>"],
            "inst": inst, "project": [pname, pmail],
            "ids_p1": sorted({vid(p) for p in phones} | {vid("+" + p) for p in phones})}
    with open(os.path.join(out, "scan.json"), "w") as f: json.dump(scan, f)
    print("rules: %d institutional e-mail(s), %d phone value(s) + %d PHONE term(s), %d login term(s), project identity from %d author name(s)"
          % (len(inst), len(phones), len(phone_rx), len(login_rx), len(names)))

def load_rules(rdir):
    rules = []
    with open(os.path.join(rdir, "expressions.txt"), "rb") as f:
        for line in f:
            line = line.rstrip(b"\r\n")
            if not line: continue
            pat, rep = line.rsplit(b"==>", 1)
            assert pat.startswith(b"regex:")
            rules.append((re.compile(pat[6:]), rep))
    return rules

def apply(rules, data):
    for rx, rep in rules: data = rx.sub(rep, data)
    return data

def term_scan(gd, scan, objs=None):
    """counts of P1-P3 in text blobs and in commit/tag objects; list of binary blobs with a hit; P3 values ids"""
    rx = {k: [re.compile(r.encode()) for r in scan[k]] for k in ("P1", "P2", "P3")}
    objs = objs if objs is not None else reachable(gd)
    text, meta, binary, p3ids = collections.Counter(), collections.Counter(), [], set()
    for sha, typ, data in iter_objects(gd, list(objs)):
        for k, lst in rx.items():
            n = sum(len(r.findall(data)) for r in lst)
            if not n: continue
            if k == "P3":
                for r in lst: p3ids.update(vid(m.group()) for m in r.finditer(data))
            if typ == "blob":
                if is_binary(data): binary.append((objs.get(sha, ""), k, sha))
                else: text[k] += n
            elif typ in ("commit", "tag"): meta[k] += n
    return text, meta, binary, p3ids

def tree(gd, rev):
    out = {}
    for e in git(gd, "ls-tree", "-r", "-z", "--full-tree", rev).split(b"\0"):
        if not e: continue
        meta, path = e.split(b"\t", 1)
        mode, typ, sha = meta.split()
        out[path] = (mode, typ, sha.decode())
    return out

def refs(gd):
    r = {}
    for line in git(gd, "for-each-ref", "--format=%(refname) %(objectname) %(objecttype)", "refs/heads", "refs/tags").decode().split("\n"):
        if line:
            n, s, t = line.split(); r[n] = (s, t)
    return r

def cmd_verify(a):
    # verify RULESDIR REPO ORIG NEW MAPFILE REPORT
    rdir, repo, orig, new, mapfile, report = a
    scan = json.load(open(os.path.join(rdir, "scan.json")))
    rules = load_rules(rdir)
    res, lines = [], []
    def check(name, ok, detail=""):
        res.append(ok); lines.append("%s %s %s" % ("PASS" if ok else "FAIL", name, detail))
    cmap = {}
    with open(mapfile) as f:
        for line in f:
            p = line.split()
            if len(p) == 2 and p[0] != "old": cmap[p[0]] = p[1]
    ro, rn = refs(orig), refs(new)
    check("refs", set(ro) == set(rn), "before=%d after=%d" % (len(ro), len(rn)))
    old_commits = set(git(orig, "rev-list", "--all").decode().split())
    check("(f) commit-map", old_commits <= set(cmap), "commits=%d mapped=%d unchanged=%d" % (len(old_commits), len(old_commits & set(cmap)), sum(1 for c in old_commits if cmap.get(c) == c)))
    cache, changed_total, all_bad = {}, 0, set()
    for ref in sorted(set(ro) & set(rn)):
        oc = git(orig, "rev-parse", ref + "^{commit}").decode().strip()
        nc = git(new, "rev-parse", ref + "^{commit}").decode().strip()
        check("tip %s maps" % ref, cmap.get(oc) == nc)
        co = git(orig, "rev-list", "--count", ref).decode().strip(); cn = git(new, "rev-list", "--count", ref).decode().strip()
        check("(c) count %s" % ref, co == cn, "before=%s after=%s" % (co, cn))
        to, tn = tree(orig, oc), tree(new, nc)
        same_paths = set(to) == set(tn) and all(to[p][:2] == tn[p][:2] for p in to)
        diff = {p: (to[p][2], tn[p][2]) for p in to if p in tn and to[p][1] == b"blob" and to[p][2] != tn[p][2]}
        todo = sorted({k for k in diff.values() if k not in cache})
        if todo:
            od = {s: d for s, _, d in iter_objects(orig, [k[0] for k in todo])}
            nd = {s: d for s, _, d in iter_objects(new, [k[1] for k in todo])}
            for k in todo: cache[k] = (not is_binary(od[k[0]])) and apply(rules, od[k[0]]) == nd[k[1]]
        bad = sorted(p.decode("utf-8", "replace") for p, k in diff.items() if not cache[k])
        all_bad.update(bad); changed_total += len(diff)
        check("(b) tree %s" % ref, same_paths and not bad, "changed-blobs=%d" % len(diff))
    if all_bad: lines.append("     blobs not explained by the replacements: " + " ".join(sorted(all_bad)[:20]))
    # (d) identities
    io, inew = identities(orig), identities(new)
    inst = {e.lower() for e in scan["inst"]}; pname, pmail = scan["project"]
    owner_rx = [re.compile(r.encode()) for r in scan["owner_name"]]
    def owner(n, e): return e.lower() in inst or e.lower() == pmail.lower() or any(r.search(n.encode()) for r in owner_rx)
    no = collections.Counter({k: v for k, v in io.items() if not owner(k[1], k[2])})
    nn = collections.Counter({k: v for k, v in inew.items() if not owner(k[1], k[2])})
    check("(d) non-owner identities", no == nn, "distinct before=%d after=%d (fields %d/%d)" % (len({k[1:] for k in no}), len({k[1:] for k in nn}), sum(no.values()), sum(nn.values())))
    own_after = {(k[1], k[2]) for k in inew if owner(k[1], k[2])}
    inst_before = sum(v for k, v in io.items() if k[2].lower() in inst)
    check("(d) owner only as the project identity", own_after <= {(pname, pmail)},
          "institutional fields before=%d after=%d; project fields before=%d after=%d" % (
              inst_before, sum(v for k, v in inew.items() if k[2].lower() in inst),
              sum(v for k, v in io.items() if k[2].lower() == pmail.lower()), sum(v for k, v in inew.items() if k[2].lower() == pmail.lower())))
    # (e) tags
    for ref, (s, t) in sorted(ro.items()):
        if not ref.startswith("refs/tags/") or ref not in rn: continue
        ns, nt = rn[ref]
        ok = t == nt
        if ok and t == "tag":
            od = next(iter_objects(orig, [s]))[2]; nd = next(iter_objects(new, [ns]))[2]
            ohead, _, omsg = od.partition(b"\n\n"); nhead, _, nmsg = nd.partition(b"\n\n")
            oo = git(orig, "rev-parse", ref + "^{}").decode().strip(); nn_ = git(new, "rev-parse", ref + "^{}").decode().strip()
            name_ok = [l for l in ohead.split(b"\n") if l.startswith(b"tag ")] == [l for l in nhead.split(b"\n") if l.startswith(b"tag ")]
            ok = name_ok and cmap.get(oo) == nn_ and apply(rules, omsg) == nmsg
        check("(e) tag %s" % ref, ok, "type=%s->%s" % (t, nt))
    # (a) terms left
    tb, mb, _, p3before = term_scan(orig, scan)
    ta, ma, binary, p3after = term_scan(new, scan)
    for k in ("P1", "P2", "P3"):
        check("(a) %s text+metadata" % k, ta[k] == 0 and ma[k] == 0, "before text=%d meta=%d; after text=%d meta=%d" % (tb[k], mb[k], ta[k], ma[k]))
    for path, k, sha in sorted(set(binary)):
        lines.append("BINARY %s %s blob=%s (not editable by --replace-text)" % (k, path, sha[:12]))
    with open(os.path.join(report, repo + ".pids"), "w") as f:
        f.write("\n".join(sorted(set(scan["ids_p1"]) | p3before)) + "\n")
    with open(os.path.join(report, repo + ".verify"), "w") as f: f.write("\n".join(lines) + "\n")
    print("%s %s checks=%d failed=%d changed-blobs=%d binary-leftovers=%d" % ("PASS" if all(res) else "FAIL", repo, len(res), res.count(False), changed_total, len(set(binary))))
    sys.exit(0 if all(res) else 1)

{"rules": cmd_rules, "verify": cmd_verify}[sys.argv[1]](sys.argv[2:])
PY
py() { python3 -I "$tmp/rh.py" "$@"; }

# ---- --prepare ---------------------------------------------------------------------------------
if [ -n "$src" ]; then
    src=$(cd "$src" && pwd)
    for r in "${repo_list[@]}"; do
        s=$src/$r o=$dir/$r.orig.git m=$dir/$r.git
        [ -d "$s/.git" ] || [ -f "$s/HEAD" ] || die "$s is not a git repository"
        [ -e "$o" ] || [ -e "$m" ] && die "$o or $m exists: use a new --mirror-dir"
        head=$(git -C "$s" symbolic-ref -q refs/remotes/official/HEAD || true)
        [ -n "$head" ] || die "$r: refs/remotes/official/HEAD is not set (git remote set-head official -a)"
        git init -q --bare "$o"
        git -C "$o" fetch -q --no-tags "$s" '+refs/remotes/official/*:refs/heads/*' '+refs/tags/*:refs/tags/*'
        git -C "$o" update-ref -d refs/heads/HEAD 2> /dev/null || true
        git -C "$o" symbolic-ref HEAD "refs/heads/${head#refs/remotes/official/}"
        git -C "$o" for-each-ref --format='%(objectname) %(refname)' refs/heads refs/tags > "$dir/$r.lease"
        git clone -q --mirror "$o" "$m"
        git -C "$m" config --remove-section remote.origin
        echo "prepared $r: $(grep -c ' refs/heads/' "$dir/$r.lease") branches, $(grep -c ' refs/tags/' "$dir/$r.lease") tags, $(git -C "$o" rev-list --all | wc -l) commits"
    done
fi

# ---- reglas (a partir de los términos y las identidades de .orig.git) ---------------------------------------
py rules "$tmp" "$project_email" "$login_to" "$dir" "${repo_list[*]}" "${phone_ids[*]:-}" "${terms[@]}"

# ---- --rewrite ---------------------------------------------------------------------------------
if [ "$do_rewrite" = 1 ]; then
    # shellcheck disable=SC2015  # C must run when either test fails
    [ -n "$fr" ] && [ -x "$fr" ] || die "git-filter-repo not found (PATH, GIT_FILTER_REPO or ~/.local/bin)"
    mkdir -p "$dir/maps"
    for r in "${repo_list[@]}"; do
        m=$dir/$r.git
        [ -d "$m" ] || die "missing $m: run --prepare first"
        [ "$(git -C "$m" rev-parse --is-bare-repository)" = true ] || die "$m is not a bare mirror"
        git -C "$m" config --get-regexp '^remote\.' > /dev/null && die "$m has a remote configured: refusing (mirrors only)"
        [ -e "$m/filter-repo/commit-map" ] && die "$m was already rewritten"
        (cd "$m" && "$fr" --force --quiet --replace-text "$tmp/expressions.txt" --replace-message "$tmp/expressions.txt" \
            --mailmap "$tmp/mailmap" --prune-empty never --prune-degenerate never) > "$tmp/fr.log" 2>&1 ||
            { tail -5 "$tmp/fr.log" >&2; die "$r: git-filter-repo failed"; }
        git -C "$m" config --get-regexp '^remote\.' > /dev/null && die "$m gained a remote"
        cp "$m/filter-repo/commit-map" "$dir/maps/$r.commit-map"
        cp "$m/filter-repo/ref-map" "$dir/maps/$r.ref-map"
        echo "rewritten $r: $(($(wc -l < "$dir/maps/$r.commit-map") - 1)) commits in the map"
    done
fi

# ---- --verify ----------------------------------------------------------------------------------
if [ "$do_verify" = 1 ]; then
    rep=$dir/report; mkdir -p "$rep"
    cat "${terms[@]}" > "$tmp/audit-terms.txt"
    fail=0
    for r in "${repo_list[@]}"; do
        o=$dir/$r.orig.git m=$dir/$r.git map=$dir/maps/$r.commit-map
        [ -f "$map" ] || { echo "FAIL $r: not rewritten (no $map)"; fail=1; continue; }
        py verify "$tmp" "$r" "$o" "$m" "$map" "$rep" || fail=1
        # (a) tools/audit-personal-data.sh sobre cada punta distinta y el historial del espejo reescrito
        : > "$rep/$r.audit"
        for c in $(git -C "$m" for-each-ref --format='%(if)%(*objectname)%(then)%(*objectname)%(else)%(objectname)%(end)' refs/heads refs/tags | sort -u); do
            "$here/tools/audit-personal-data.sh" --rev "$m" "$c" --terms "$tmp/audit-terms.txt" ${allow:+--allow "$allow"} --label "$r:${c:0:10}" >> "$rep/$r.audit" ||
                { echo "FAIL $r: audit-personal-data.sh --rev failed"; fail=1; }
        done
        "$here/tools/audit-personal-data.sh" --history "$m" --terms "$tmp/audit-terms.txt" ${allow:+--allow "$allow"} --label "$r:history" >> "$rep/$r.audit" ||
            { echo "FAIL $r: audit-personal-data.sh --history failed"; fail=1; }
        hits=$(grep -av '^SUMMARY' "$rep/$r.audit" | grep -aoE ' v=[0-9a-f]{10} ' | sed 's/ v=//; s/ //' | grep -cxFf "$rep/$r.pids" || true)
        total=$(awk '/^SUMMARY .* TOTAL /{split($4,a,"="); s+=a[2]} END{print s+0}' "$rep/$r.audit")
        if [ "$hits" = 0 ]; then echo "PASS $r (a) audit: 0 findings with a P1/P3 value (all findings: $total)"
        else echo "FAIL $r (a) audit: $hits findings with a P1/P3 value"; fail=1; fi
    done
    exit "$fail"
fi
