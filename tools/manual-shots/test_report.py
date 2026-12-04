#!/usr/bin/env python3
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
"""Build docs/manual/ui/INFORME-PRUEBAS.md, the short report of the web interface test, from the files
of the test: the map (map.json), the manual pages (ui/NN-*.md), the result tables (ui/pruebas/*.md), the
failures register (via failures_register.py) and the repair list (REPARACIONES.md).

  python3 -I tools/manual-shots/test_report.py --write    # regenerate the report
  python3 -I tools/manual-shots/test_report.py --verify   # the report is up to date with its sources

The block between <!-- pdf:start --> and <!-- pdf:end --> is written by hand after the PDF is built
(its numbers depend on the PDF) and is kept as it is on --write and ignored on --verify.
"""
import importlib.util
import json
import re
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
UI = ROOT / "docs" / "manual" / "ui"
IMG = ROOT / "docs" / "manual" / "img" / "ui"
TARGET = UI / "INFORME-PRUEBAS.md"
PDF_BLOCK = re.compile(r"<!-- pdf:start -->.*?<!-- pdf:end -->", re.S)
AREAS = [("sistema", "Sistema"), ("mi-extension", "Mi extensión"), ("extras", "Extras"), ("pbx-menu", "Menú PBX"),
         ("pbx-a-l", "Módulos PBX a-l"), ("pbx-m-z", "Módulos PBX m-z"), ("reportes", "Reportes"),
         ("agenda", "Agenda"), ("correo", "Correo"), ("seguridad", "Seguridad")]
RESULTS = ["funciona", "con nota", "falla", "sin probar"]


def load_register():
    spec = importlib.util.spec_from_file_location("failures_register", HERE / "failures_register.py")
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod


def result_class(text):
    t = text.strip().lower()
    if t.startswith("funciona con nota"):
        return "con nota"
    if t.startswith("funciona"):
        return "funciona"
    if t.startswith("falla"):
        return "falla"
    if t.startswith(("no prob", "no se prob")):
        return "sin probar"
    raise SystemExit("unknown result %r" % text)


def test_counts():
    table = {}
    for slug, _ in AREAS:
        counts = dict.fromkeys(RESULTS, 0)
        path = UI / "pruebas" / (slug + ".md")
        for line in path.read_text(encoding="utf-8").splitlines():
            if line.startswith("|") and not line.startswith("|---") and not re.match(r"^\| (Página|módulo)", line):
                cells = [c.strip() for c in re.split(r"(?<!\\)\|", line.strip().strip("|"))]
                counts[result_class(cells[2])] += 1
        table[slug] = counts
    return table


def figure_counts():
    figures = {}
    for page in sorted(UI.glob("[0-9][0-9]-*.md")):
        figures[page.name] = len(re.findall(r"^!\[", page.read_text(encoding="utf-8"), re.M))
    return figures


def commits_and_branches():
    text = (UI / "REPARACIONES.md").read_text(encoding="utf-8")
    item = re.compile(r"^- \*\*(tla[\w-]+)\*\* · `(fix/[^`]+)` · commits ((?:`[0-9a-f]{7,8}`(?:, )?)+):", re.M)
    found = item.findall(text)
    commits = sum(len(re.findall(r"`[0-9a-f]{7,8}`", c)) for _, _, c in found)
    # a branch already merged into main of its repository ends its line with **En `main`.**
    merged = len(re.findall(r"^- \*\*tla.*\*\*En `main`\.\*\*\s*$", text, re.M))
    return len(found), commits, len({repo for repo, _, _ in found}), merged


def build(old_pdf_block):
    fr = load_register()
    gestion = json.loads((UI / "fallas" / "gestion.json").read_text(encoding="utf-8"))
    rows = fr.load_rows()
    counted = [r for r in rows if r["id"] not in fr.POINTERS]
    for r in counted:
        r["gravedad"] = gestion["ids"][r["id"]][0]
        r["estado_norm"] = fr.classify(r, gestion)
    mp = json.loads((UI / "map.json").read_text(encoding="utf-8"))
    cnt = mp["counts"]
    tests = test_counts()
    figs = figure_counts()
    pngs = len(list(IMG.rglob("*.png")))
    sidecars = len(list(IMG.rglob("*.json")))
    nbranches, ncommits, nrepos, nmerged = commits_and_branches()

    tot = {k: sum(t[k] for t in tests.values()) for k in RESULTS}
    all_rows = sum(tot.values())
    out = []
    w = out.append
    # REUSE-IgnoreStart
    w("<!--\nSPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>\n"
      "SPDX-License-Identifier: GPL-3.0-or-later\n-->")
    # REUSE-IgnoreEnd
    w("# Informe de la prueba de la interfaz web\n")
    w("Este informe resume la prueba completa de la interfaz web de Tlania hecha el 2026-12-02 en una central de laboratorio "
      "con la ISO con DAHDI de la versión 0.1.0-alpha.3. Sus cifras se calculan con `tools/manual-shots/test_report.py` "
      "a partir de los archivos de esta carpeta; no se escriben a mano.\n")
    w("## Alcance\n")
    w("- **Recorrido:** %s menús, %s páginas de menú y %s páginas de módulos de la PBX (véase el [mapa](map.md))." % (
        cnt.get("menus", "?"), cnt.get("menu_pages", cnt.get("pages", "?")), cnt.get("pbx_modules", cnt.get("modules", "?"))))
    w("- **Manual:** %d capítulos ilustrados, con **%d figuras** (cuadros rojos numerados y lista que explica cada uno). "
      "La carpeta de imágenes tiene %d PNG y %d archivos con los recuadros de cada figura." % (len(figs), sum(figs.values()), pngs, sidecars))
    w("- **Cómo se probó:** con el usuario administrador, sin llamadas reales (PSTN=0: ninguna troncal se registró contra un "
      "proveedor), con una instantánea de la central tomada antes. Todo objeto de prueba lleva el prefijo `uitest` y se borró al terminar.\n")
    w("## Funciones probadas\n")
    w("| Área | Funciona | Con nota | Falla | Sin probar | Total |")
    w("|---|---:|---:|---:|---:|---:|")
    for slug, name in AREAS:
        t = tests[slug]
        w("| %s | %d | %d | %d | %d | %d |" % (name, t["funciona"], t["con nota"], t["falla"], t["sin probar"], sum(t.values())))
    w("| **Total** | **%d** | **%d** | **%d** | **%d** | **%d** |\n" % (tot["funciona"], tot["con nota"], tot["falla"], tot["sin probar"], all_rows))
    w("El detalle por función está en `pruebas/<área>.md`. «Falla» incluye las que ya están reparadas en una rama.\n")
    w("## Fallas\n")
    w("Hay **%d** fallas registradas ([registro](FALLAS.md)):\n" % len(counted))
    w("| Gravedad | Total | Reparadas en rama | En parte | Abiertas | No reproducibles |")
    w("|---|---:|---:|---:|---:|---:|")
    for sev in fr.SEVERITIES:
        sel = [r for r in counted if r["gravedad"] == sev]
        cells = [str(len(sel))] + [str(sum(1 for r in sel if r["estado_norm"] == s)) for s in fr.STATES]
        w("| %s | %s |" % (sev.capitalize(), " | ".join(cells)))
    w("")
    w("Las **%d** reparaciones están en **%d ramas** de %d repositorios, con %d commits: %s "
      "([ramas de reparación](REPARACIONES.md)).\n" % (
          sum(1 for r in counted if r["estado_norm"] in ("reparada", "parcial")), nbranches, nrepos, ncommits,
          "ninguna fusionada todavía" if not nmerged else "%d ya fusionadas a `main` y %d por fusionar" % (nmerged, nbranches - nmerged)))
    w("## Lo que no se pudo probar\n")
    w("%d de las %d filas de prueba quedaron sin probar, siempre con el motivo escrito en su fila. Los motivos se repiten:\n" % (tot["sin probar"], all_rows))
    w("- **Acciones que cortan la central o la dejan inservible:** apagar o reiniciar el servidor, cambiar la dirección de red, "
      "activar el DHCP, cambiar la hora o apagar el cortafuegos y Fail2Ban.")
    w("- **Acciones con efectos fuera de la central:** pedir un certificado, guardar una clave de GeoIP, usar un servidor SMTP real, "
      "enviar correo al exterior y restaurar un respaldo.")
    w("- **Lo que exige llamadas o troncales reales (PSTN=0):** las llamadas, las tarifas y la facturación, y parte de los reportes de llamadas.")
    w("- **Lo que exige datos que la central de prueba no tenía:** buzones de voz con mensajes, teléfonos para reiniciar, "
      "extensión asociada al administrador (Llamadas Perdidas y Resumen salieron vacías).\n")
    w("## Qué debe decidir el responsable\n")
    w("1. **Fusionar las %d ramas de reparación pendientes** a `main` de su repositorio, en el orden de [REPARACIONES.md](REPARACIONES.md). "
      "Hasta entonces la ISO no lleva lo que esas ramas reparan." % (nbranches - nmerged))
    w("2. **Revisar las solicitudes de cambios abiertas** (marcadas **PR** en [REPARACIONES.md](REPARACIONES.md)) y subir las ramas que solo están en los repositorios locales; cada subida genera ejecuciones de integración continua que hay que revisar.")
    w("3. **Las fallas abiertas de gravedad alta**, que no tienen rama: Tlania Meet abre la sala en servidores públicos de terceros (EXT-001), "
      "la pantalla de DAHDI puede sobrescribir `chan_dahdi.conf` y `system.conf` (PBA-004, parte b) y la interfaz de la PBX pide fuentes e iconos "
      "a Internet (PBZ-002). Ordenadas por repositorio en la sección *Para la próxima ISO* del [registro](FALLAS.md).")
    w("4. **La central de laboratorio** tiene copiados a mano los archivos corregidos para comprobar las reparaciones; no hay que "
      "tratarla como referencia de la ISO.\n")
    w("## Cómo reconstruir el manual\n")
    w("```\npython3 -I tools/manual-shots/failures_register.py --write   # registro de fallas\n"
      "python3 -I tools/manual-shots/test_report.py --write         # este informe\n"
      "bash tools/manual-pdf/build.sh --check                       # PDF del manual\n```\n")
    w("Las imágenes se vuelven a sacar con `tools/manual-shots/shots.py` (véase su `README.md`).\n")
    w(old_pdf_block or "<!-- pdf:start -->\n<!-- pdf:end -->")
    return "\n".join(out).rstrip("\n") + "\n"


def main(argv):
    mode = argv[1] if len(argv) > 1 else "--verify"
    old = TARGET.read_text(encoding="utf-8") if TARGET.exists() else ""
    m = PDF_BLOCK.search(old)
    text = build(m.group(0) if m else None)
    if mode == "--write":
        TARGET.write_text(text, encoding="utf-8")
        print("wrote %s" % TARGET.relative_to(ROOT))
        return 0
    strip = lambda s: PDF_BLOCK.sub("", s)
    if not TARGET.exists() or strip(TARGET.read_text(encoding="utf-8")) != strip(text):
        print("INFORME-PRUEBAS.md is not up to date: run --write")
        return 1
    print("ok")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
