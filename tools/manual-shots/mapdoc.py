#!/usr/bin/env python3
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
"""mapdoc.py: builds docs/manual/ui/map.json and map.md (Spanish) from a crawl, descriptions and owners.

  python3 -I tools/manual-shots/mapdoc.py --crawl crawl.json --owners owners.json \\
      --out-json docs/manual/ui/map.json --out-md docs/manual/ui/map.md
Descriptions: tools/manual-shots/menu-descriptions.json and pbx-descriptions.json (id -> one line).
The output holds relative paths only, never the address of the site.
"""
import argparse
import json
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent


def _pbx_href(p):
    return p["href"]


def needs_check(p):
    """A page the area test must look at first: no heading, or no form and no table."""
    why = []
    if not p.get("heading"):
        why.append("sin encabezado")
    if not p.get("forms") and not p.get("tables"):
        why.append("sin formularios ni tablas")
    if p.get("php_errors"):
        why.append("errores de PHP")
    if p.get("js_errors"):
        why.append("errores de JavaScript")
    return why


def build(crawl, menu_desc, owners, pbx_desc):
    by_href = {p["href"]: p for p in crawl["pages"]}
    menus = []
    for cat in crawl["tree"]:
        groups = []
        for g in cat["groups"]:
            pages = []
            for l in g["links"]:
                pg = by_href.get(l["href"], {})
                mid = pg.get("menu") or l["href"].split("menu=")[-1]
                pages.append({
                    "menu": mid, "name": l["name"], "href": l["href"],
                    "owner": ", ".join(owners["menu"].get(mid, [])) or "sin identificar",
                    "description": menu_desc.get(mid, ""),
                    "heading": pg.get("heading", ""), "forms": pg.get("forms", 0), "tables": pg.get("tables", 0),
                    "ms": pg.get("ms", 0), "check": needs_check(pg) if pg else ["sin recorrer"],
                })
            groups.append({"eyebrow": g["eyebrow"], "pages": pages})
        menus.append({"name": cat["name"], "head": cat["head"], "groups": groups})
    pbx = []
    for p in crawl.get("pbx_modules", []):
        pbx.append({
            "display": p["display"], "name": p["link_text"], "href": _pbx_href(p),
            "owner": owners["pbx"].get(p["display"], "sin identificar"),
            "description": pbx_desc.get(p["display"], ""), "heading": p["heading"],
            "forms": p["forms"], "tables": p["tables"], "ms": p["ms"], "check": needs_check(p),
        })
    npages = sum(len(g["pages"]) for m in menus for g in m["groups"])
    return {"generated": crawl["generated"], "menus": menus, "pbx_modules": pbx,
            "counts": {"menus": len(menus), "pages": npages, "pbx_modules": len(pbx)}}


def render(data):
    c = data["counts"]
    # REUSE-IgnoreStart
    header = ["<!--", "SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>",
              "SPDX-License-Identifier: GPL-3.0-or-later", "-->"]
    # REUSE-IgnoreEnd
    out = [
        *header,
        "# Mapa de la interfaz web de Tlania", "",
        f"Recorrido del {data['generated']} sobre la ISO con DAHDI: {c['menus']} menús, {c['pages']} páginas de menú y "
        f"{c['pbx_modules']} páginas de módulos de la PBX. Las rutas son relativas al sitio. La descripción es inicial: "
        "cada área la confirma al probar su página y la corrige en su página del manual. La columna «A revisar» marca "
        "las páginas que el recorrido encontró sin encabezado o sin formularios ni tablas.", "",
    ]
    for m in data["menus"]:
        out += [f"## {m['name']}", "", f"Página de la categoría: `{m['head']}`", ""]
        for g in m["groups"]:
            if g["eyebrow"]:
                out += [f"### {g['eyebrow']}", ""]
            out += ["| Página | Ruta | Repositorio | Descripción | A revisar |", "|---|---|---|---|---|"]
            for p in g["pages"]:
                out.append(f"| {p['name']} | `{p['href']}` | {p['owner']} | {p['description']} | {', '.join(p['check'])} |")
            out.append("")
    out += ["## Módulos de la PBX (dentro de Configuración PBX)", "",
            "Se abren en el marco interno de `index.php?menu=pbxadmin`; la ruta es la del marco.", "",
            "| Módulo | Ruta | Módulo de código | Descripción | A revisar |", "|---|---|---|---|---|"]
    for p in data["pbx_modules"]:
        out.append(f"| {p['name']} | `{p['href']}` | {p['owner']} | {p['description']} | {', '.join(p['check'])} |")
    out.append("")
    return "\n".join(out)


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    ap.add_argument("--crawl", required=True)
    ap.add_argument("--owners", required=True)
    ap.add_argument("--out-json", required=True)
    ap.add_argument("--out-md", required=True)
    ap.add_argument("--menu-descriptions", default=str(HERE / "menu-descriptions.json"))
    ap.add_argument("--pbx-descriptions", default=str(HERE / "pbx-descriptions.json"))
    a = ap.parse_args(argv)
    load = lambda p: json.loads(Path(p).read_text(encoding="utf-8"))  # noqa: E731
    data = build(load(a.crawl), load(a.menu_descriptions), load(a.owners), load(a.pbx_descriptions))
    Path(a.out_json).parent.mkdir(parents=True, exist_ok=True)
    Path(a.out_json).write_text(json.dumps(data, indent=1, ensure_ascii=False) + "\n", encoding="utf-8")
    Path(a.out_md).write_text(render(data), encoding="utf-8")
    c = data["counts"]
    print(f"mapdoc: {c['menus']} menus, {c['pages']} pages, {c['pbx_modules']} PBX modules")
    return 0


if __name__ == "__main__":
    sys.exit(main())
