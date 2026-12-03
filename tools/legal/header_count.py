#!/usr/bin/env python3
"""Conteo de encabezados de licencia de los repositorios de componentes de Tlania.

Uso: tools/legal/header_count.py <workspace-root> [repo...]

<workspace-root> contiene los repositorios lado a lado (el mismo esquema que coherence.py). Para cada
repositorio con un directorio debian/ (o cada repo indicado) lee los archivos fuente propios
(extensiones .php .sh .py .pl .js .tpl .c .cpp .go .lua .agi), omitiendo toda ruta con un componente
libs/, vendor/, pear/, smarty/, build/, debian/ o .git/, y clasifica el encabezado de licencia encontrado
en las primeras 60 líneas de cada archivo:

    GPL-2       encabezado de la plataforma original "General Public License (GPL) Version 2", o "version 2"
                            sin "any later version"
    GPL-2+      "version 2 ... or (at your option) any later version"
    GPL-3       GNU GPL "version 3" sin "any later version"
    GPL-3+      "version 3 ... or (at your option) any later version" (o "version 3 of the License, or later")
    AGPL-3      GNU Affero GPL versión 3 sin "any later version"
    AGPL-3+     GNU Affero GPL versión 3 o posterior
    LGPL        cualquier encabezado GNU Lesser/Library GPL
    LICENSE-file  "License for all code of this ... module can be found in the license file inside
                            the module directory" (linaje de FreePBX: decide la LICENSE propia del módulo)
    other       otro encabezado de licencia: etiqueta SPDX, "Licensed under", MIT/BSD/Apache/MPL/ISC,
                            "Permission is hereby granted"

Los archivos sin ningún encabezado se cuentan como "none". Imprime una línea por repositorio:
  <repo> files=N GPL-2: n, GPL-2+: n, ... none=N
y una línea final "total". Sale con 0, o 2 por uso incorrecto. Solo biblioteca estándar; los conteos son deterministas para un
árbol dado.
"""
import os, re, sys

EXT = ('.php', '.sh', '.py', '.pl', '.js', '.tpl', '.c', '.cpp', '.go', '.lua', '.agi')
SKIP = {'libs', 'vendor', 'pear', 'smarty', 'build', 'debian', '.git'}
ORDER = ['GPL-2', 'GPL-2+', 'GPL-3', 'GPL-3+', 'AGPL-3', 'AGPL-3+', 'LGPL', 'LICENSE-file', 'other']
LATER = re.compile(r'any\s+later\s+version|version\s+[23]\s+of\s+the\s+License,?\s+or\s+later', re.I)
OTHER = re.compile(r'SPDX.License.Identifier|Licensed under|MIT License|Apache License|BSD|'
                   r'Permission is hereby granted|Mozilla Public License|ISC License', re.I)
POINTER = re.compile(r'license file inside the module directory', re.I)


def classify(head):
    h = re.sub(r'[\s#*/;|\-]+', ' ', head)
    if re.search(r'Affero General Public License', h, re.I):
        return 'AGPL-3+' if LATER.search(h) else 'AGPL-3'
    if re.search(r'(Lesser|Library) General Public License', h, re.I):
        return 'LGPL'
    if re.search(r'General Public License \(GPL\) Version 2', h, re.I):
        return 'GPL-2'
    if re.search(r'General Public License', h, re.I):
        v3 = re.search(r'version 3', h, re.I)
        v2 = re.search(r'version 2', h, re.I)
        if v3 and not (v2 and v2.start() < v3.start()):
            return 'GPL-3+' if LATER.search(h) else 'GPL-3'
        if v2:
            return 'GPL-2+' if LATER.search(h) else 'GPL-2'
        return 'other'
    if POINTER.search(h):
        return 'LICENSE-file'
    if OTHER.search(h):
        return 'other'
    return None


def count(repo_dir):
    c = dict.fromkeys(ORDER, 0)
    c['none'] = files = 0
    for top, dirs, names in os.walk(repo_dir):
        dirs[:] = sorted(d for d in dirs if d not in SKIP)
        for n in sorted(names):
            if not n.endswith(EXT):
                continue
            p = os.path.join(top, n)
            if os.path.islink(p):
                continue
            try:
                with open(p, encoding='utf-8', errors='replace') as f:
                    head = ''.join(line for _, line in zip(range(60), f))
            except OSError:
                continue
            files += 1
            c[classify(head) or 'none'] += 1
    return files, c


def main():
    if len(sys.argv) < 2 or not os.path.isdir(sys.argv[1]):
        print('usage: header_count.py <workspace-root> [repo...]', file=sys.stderr)
        return 2
    root = sys.argv[1]
    repos = sys.argv[2:] or sorted(d for d in os.listdir(root)
                                   if os.path.isdir(os.path.join(root, d, 'debian')))
    tot = dict.fromkeys(ORDER + ['none'], 0)
    tfiles = 0
    for r in repos:
        files, c = count(os.path.join(root, r))
        tfiles += files
        for k in tot:
            tot[k] += c[k]
        parts = ', '.join(f'{k}: {c[k]}' for k in ORDER if c[k])
        print(f'{r} files={files} {parts or "-"} none={c["none"]}')
    parts = ', '.join(f'{k}: {tot[k]}' for k in ORDER if tot[k])
    print(f'total repos={len(repos)} files={tfiles} {parts} none={tot["none"]}')
    return 0


if __name__ == '__main__':
    sys.exit(main())
