#!/usr/bin/env python3
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later

"""Imprime la tabla de versiones de las notas de la versión a partir del packages.tsv de una ISO.

Uso: version-table.py PACKAGES_TSV [--run RUN_DIR] [--iso ISO --fill NOTES]

PACKAGES_TSV es el packages.tsv en la raíz de una ISO de Tlania: líneas de encabezado con '#'
(nombre de la ISO, netinst, snapshot de Debian) y filas separadas por tabuladores: name, version,
origin (debian | debian-security | tlania), sha256, source, source version.

RUN_DIR (opcional) es un directorio de ejecución de instalación de la ISO con las salidas capturadas del
invitado: asterisk-V.txt (`asterisk -V`), php-v.txt (`php -v`),
mariadb-version.txt (`mariadb --version`), uname-r.txt (`uname -r`; también se lee
una línea `uname -r: X` de versions.txt). Las salidas ausentes se reportan como
no capturadas; entonces la tabla se apoya solo en las versiones de los paquetes.

La salida es Markdown en español (el idioma de las notas de la versión). Nunca
imprime la ruta local del pool del encabezado, solo los datos propios de la ISO.

--fill NOTES (necesita --iso) imprime NOTES con los marcadores que responden los
artefactos publicados ya rellenados, y lista en stderr los marcadores que quedaron:
    <<RELLENAR: tabla de versiones>>      la tabla anterior, entre comentarios de bloque generado
    <<RELLENAR: nombre de la ISO>>        basename de ISO
    <<RELLENAR: suma SHA-256 de la ISO>>  SHA-256 de ISO
    <<RELLENAR: versión del producto>>    versión de tlania-release, 0.1.0~alpha3 -> 0.1.0-alpha.3
    <<RELLENAR: etiqueta>>                v + la versión del producto
ISO debe ser la ISO que nombra packages.tsv y llevar esa versión del producto; un
SHA256SUMS junto a ISO debe coincidir con ella. Cualquier discrepancia sale con 2. Una ISO LAB ONLY
(tlania-<version>-lab-only-amd64.iso de build-iso.sh --lab-key) se rechaza
con exit 2: las notas toman la compilación de lanzamiento de la rc, cuyos nombres son los
nombres de lanzamiento (tlania-<version>-amd64.iso, packages.tsv, SHA256SUMS).
"""
import argparse
import hashlib
import os
import re
import sys

ORIGINS = ("debian", "debian-security", "tlania")

# filas (etiqueta, paquete) de la tabla de componentes, en orden.
COMPONENTS = (
    ("Metapaquete de Tlania", "tlania"),
    ("Versión del producto", "tlania-release"),
    ("Asterisk", "tlania-asterisk"),
    ("PHP", "php8.4"),
    ("PHP-FPM", "php8.4-fpm"),
    ("MariaDB", "mariadb-server"),
    ("Núcleo", "linux-image-amd64"),
    ("Roundcube", "roundcube"),
    ("Debian (base-files)", "base-files"),
)

# (etiqueta, archivo del directorio de ejecución que contiene la salida de ese comando)
GUEST = (
    ("`asterisk -V`", "asterisk-V.txt"),
    ("`php -v`", "php-v.txt"),
    ("`mariadb --version`", "mariadb-version.txt"),
    ("`uname -r`", "uname-r.txt"),
)


def die(msg):
    print("version-table: " + msg, file=sys.stderr)
    sys.exit(2)


def read_tsv(path):
    headers, rows = [], {}
    counts = {o: 0 for o in ORIGINS}
    try:
        f = open(path, encoding="utf-8")
    except OSError as e:
        die("cannot read %s: %s" % (path, e.strerror))
    with f:
        for n, line in enumerate(f, 1):
            line = line.rstrip("\n")
            if not line:
                continue
            if line.startswith("#"):
                headers.append(line[1:].strip())
                continue
            cols = line.split("\t")
            if len(cols) < 6:
                die("%s:%d: expected 6 tab-separated columns, got %d" % (path, n, len(cols)))
            name, version, origin = cols[0], cols[1], cols[2]
            if origin not in counts:
                die("%s:%d: unknown origin %r" % (path, n, origin))
            counts[origin] += 1
            rows[name] = (version, origin)
    if not rows:
        die("%s: no package rows" % path)
    return headers, rows, counts


def header_value(headers, key):
    for h in headers:
        if h.startswith(key + ":"):
            return h[len(key) + 1:].strip()
    return None


def iso_name(headers):
    for h in headers:
        m = re.search(r"every package on (\S+\.iso)", h)
        if m:
            return m.group(1)
    return None


def first_line(path):
    try:
        with open(path, encoding="utf-8", errors="replace") as f:
            for line in f:
                line = line.strip()
                if line and not line.startswith("Warning: Permanently added"):
                    return line
    except OSError:
        return None
    return None


def guest_outputs(run):
    out = []
    for label, fname in GUEST:
        value = first_line(os.path.join(run, fname))
        if value is None and fname == "uname-r.txt":
            try:
                with open(os.path.join(run, "versions.txt"), encoding="utf-8",
                          errors="replace") as f:
                    for line in f:
                        if line.startswith("uname -r:"):
                            value = line.split(":", 1)[1].strip()
                            break
            except OSError:
                pass
        out.append((label, value))
    return out


def md(text):
    return text.replace("|", "\\|")


def version_table(headers, rows, counts, run):
    total = sum(counts.values())
    lines = []
    iso = iso_name(headers)
    lines.append("Paquetes de la ISO%s según `packages.tsv`:" % (" `%s`" % iso if iso else ""))
    lines.append("")
    lines.append("| Origen | Paquetes |")
    lines.append("|---|---|")
    for o in ORIGINS:
        lines.append("| `%s` | %d |" % (o, counts[o]))
    lines.append("| Total | %d |" % total)
    lines.append("")

    lines.append("| Componente | Paquete | Versión | Origen |")
    lines.append("|---|---|---|---|")
    for label, pkg in COMPONENTS:
        if pkg in rows:
            version, origin = rows[pkg]
            lines.append("| %s | `%s` | `%s` | `%s` |" % (label, pkg, md(version), origin))
        else:
            lines.append("| %s | `%s` | no está en la ISO | — |" % (label, pkg))
    netinst = header_value(headers, "netinst")
    if netinst:
        lines.append("| Imagen base de Debian | netinst | `%s` | — |" % md(netinst.split()[0]))
    snapshot = header_value(headers, "debian")
    if snapshot:
        lines.append("| Snapshot de Debian | — | %s | — |" % md(snapshot))
    lines.append("")

    guest = guest_outputs(run) if run else [(label, None) for label, _ in GUEST]
    captured = [(label, value) for label, value in guest if value]
    missing = [label for label, value in guest if not value]
    if captured:
        lines.append("Salidas del sistema instalado (ejecución `%s`):" %
                     os.path.basename(os.path.normpath(run)))
        lines.append("")
        lines.append("| Comando | Salida |")
        lines.append("|---|---|")
        for label, value in captured:
            lines.append("| %s | `%s` |" % (label, md(value)))
        lines.append("")
    if missing:
        lines.append("No capturado en un sistema instalado: %s; las versiones de esos "
                     "componentes son las de los paquetes de `packages.tsv`." % ", ".join(missing))
    return "\n".join(lines).rstrip("\n")


def product_version(deb_version):
    """La versión de Debian de tlania-release como versión del producto: 0.1.0~alpha3 -> 0.1.0-alpha.3.

    Un "+N" final es una revisión de empaquetado de la misma versión del producto (0.1.0~alpha3+1).
    """
    m = re.fullmatch(r"(\d+\.\d+\.\d+)(?:~(alpha|beta|rc)(\d+))?(?:\+\d+)?", deb_version)
    if not m:
        die("tlania-release version %r is not <x.y.z> or <x.y.z>~<alpha|beta|rc><n>, "
            "optionally followed by +<n>" % deb_version)
    return m.group(1) + ("-%s.%s" % (m.group(2), m.group(3)) if m.group(2) else "")


def sha256_file(path):
    h = hashlib.sha256()
    try:
        with open(path, "rb") as f:
            for chunk in iter(lambda: f.read(1 << 20), b""):
                h.update(chunk)
    except OSError as e:
        die("cannot read %s: %s" % (path, e.strerror))
    return h.hexdigest()


def iso_facts(headers, rows, iso):
    name = os.path.basename(iso)
    if name.endswith("-lab-only-amd64.iso"):
        die("%s is a LAB ONLY ISO (build-iso.sh --lab-key); the release notes take the "
            "release ISO tlania-<version>-amd64.iso with its packages.tsv and SHA256SUMS" % name)
    listed = iso_name(headers)
    if listed != name:
        die("%s is not the ISO packages.tsv describes (%s)" % (name, listed or "no ISO name in its header"))
    if "tlania-release" not in rows:
        die("packages.tsv has no tlania-release row: no product version")
    version = product_version(rows["tlania-release"][0])
    if name != "tlania-%s-amd64.iso" % version:
        die("%s does not carry the product version %s of tlania-release" % (name, version))
    digest = sha256_file(iso)
    sums = os.path.join(os.path.dirname(iso) or ".", "SHA256SUMS")
    if os.path.exists(sums):
        with open(sums, encoding="utf-8") as f:
            listed_sums = [l.split() for l in f if l.strip()]
        for cols in listed_sums:
            if len(cols) == 2 and cols[1].lstrip("*") == name and cols[0].lower() != digest:
                die("SHA256SUMS next to the ISO gives %s for %s, the ISO is %s" % (cols[0], name, digest))
    return name, digest, version


def fill(notes_path, table, name, digest, version):
    try:
        with open(notes_path, encoding="utf-8") as f:
            text = f.read()
    except OSError as e:
        die("cannot read %s: %s" % (notes_path, e.strerror))
    block = ("<!-- generado por tools/release/version-table.py: no editar a mano -->\n%s\n"
             "<!-- fin de la tabla generada -->" % table)
    values = {
        "tabla de versiones": block,
        "nombre de la ISO": name,
        "suma SHA-256 de la ISO": digest,
        "versión del producto": version,
        "etiqueta": "v" + version,
    }
    for key, value in values.items():
        text = text.replace("<<RELLENAR: %s>>" % key, value)
    left = sorted(set(re.findall(r"<<RELLENAR: [^>]*>>", text)))
    if left:
        print("version-table: markers left to fill by hand: " + ", ".join(left), file=sys.stderr)
    return text


def main():
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("packages_tsv")
    ap.add_argument("--run", help="ISO install run dir with captured guest outputs")
    ap.add_argument("--iso", help="the published ISO (name and SHA-256 for --fill)")
    ap.add_argument("--fill", metavar="NOTES", help="print NOTES with the artifact markers filled")
    args = ap.parse_args()

    if args.fill and not args.iso:
        die("--fill needs --iso")
    headers, rows, counts = read_tsv(args.packages_tsv)
    table = version_table(headers, rows, counts, args.run)
    if not args.fill:
        print(table)
        return
    name, digest, version = iso_facts(headers, rows, args.iso)
    sys.stdout.write(fill(args.fill, table, name, digest, version))


if __name__ == "__main__":
    main()
