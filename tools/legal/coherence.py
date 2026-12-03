#!/usr/bin/env python3
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later

"""Verificación de coherencia de licencias del espacio de trabajo de Tlania.

Uso: tools/legal/coherence.py <workspace-root>

<workspace-root> es el directorio que contiene los repositorios de Tlania lado a lado
(tlania-distro y cada repositorio con un debian/copyright). Para cada repositorio verifica:

- debian/copyright es DEP-5, tiene exactamente un párrafo "Files: *" cuya License es igual a la
    columna "debian/copyright" de tlania-distro/docs/baseline/licenses.md, y cada licencia de la
    expresión "SPDX for the spec" se usa en algún párrafo Files;
- cada nombre corto de License es un id SPDX (Expat para MIT) y tiene su texto de licencia;
- cada patrón Files coincide con un archivo, y cada ruta listada en THIRD_PARTY.md existe y está
    cubierta por un párrafo Files específico (o lleva la licencia del repositorio);
- NOTICE lleva la oración legal acordada, su línea License: es igual a licenses.md, y ni NOTICE ni
    debian/copyright nombran una plataforma anterior (AlmaLinux, EL10, RPM, Remi, .spec);
- tlaniaPBX: los cinco módulos AGPL tienen sus propios párrafos Files.

Imprime una línea "DISCREPANCY <repo>: <message>" por problema y una línea de resumen
"repos=N thirdparty_paths=N discrepancies=N"; sale con 0 cuando no hay ninguna, 1 en otro caso, 2 por uso incorrecto.
Probado por tools/legal/coherence_test.sh.
"""
import fnmatch, os, re, sys

if len(sys.argv) != 2 or not os.path.isdir(sys.argv[1]):
    print('usage: coherence.py <workspace-root>', file=sys.stderr)
    sys.exit(2)
ROOT = sys.argv[1]
DISTRO = os.path.join(ROOT, 'tlania-distro')
SPDX_OK = {  # ids SPDX usados por los paquetes de Tlania (+ Expat, el nombre DEP-5 de MIT)
    'GPL-2.0-only', 'GPL-2.0-or-later', 'GPL-3.0-only', 'GPL-3.0-or-later', 'GPL-1.0-or-later',
    'AGPL-3.0-only', 'AGPL-3.0-or-later', 'LGPL-2.1-only', 'LGPL-2.1-or-later', 'LGPL-3.0-only',
    'LGPL-3.0-or-later', 'Expat', 'Apache-2.0', 'BSD-2-Clause', 'BSD-3-Clause', 'ISC', 'OFL-1.1',
    'CC-BY-SA-3.0', 'CC-BY-4.0', 'CC-BY-2.5',
    'Bitstream-Vera', 'HPND', 'PHP-3.0', 'TU-Berlin-1.0', 'X11-distribute-modifications-variant',
    'FSFULLR', 'FSFUL'}
EXC_OK = {'Asterisk-linking-protocols-exception', 'Autoconf-exception-generic',
          'Autoconf-exception-generic-3.0', 'Autoconf-exception-2.0', 'Autoconf-exception-3.0'}
D23 = 'Tlania is distributed with packages of Debian 13. Tlania is not Debian and is not\nendorsed by the Debian project.'
problems = []

def bad(repo, msg):
    problems.append(f'{repo}: {msg}')

DEP5_EXC = {'Asterisk-linking-protocols': 'Asterisk-linking-protocols-exception',
            'Autoconf': 'Autoconf-exception-generic'}

def spdx(expr):
    """DEP-5 'X with Y exception' -> SPDX 'X WITH <id de Y>'."""
    return re.sub(r'\s+with\s+(\S+)\s+exception\b',
                  lambda m: ' WITH ' + DEP5_EXC.get(m.group(1), m.group(1) + '-exception'), expr)

def norm(expr):
    expr = spdx(expr)
    return re.sub(r'\s+', ' ', re.sub(r'\b(and|or|with)\b', lambda m: m.group(1).upper(), expr.strip(), flags=re.I))

def atoms(expr):
    """Nombres de licencia de una expresión; 'X WITH E' sigue siendo un solo átomo (DEP-5 nombra así su párrafo)."""
    return [a.strip('() ') for a in re.split(r'\s+(?:and|or)\s+', spdx(expr.strip()), flags=re.I) if a.strip('() ')]

def paragraphs(path):
    text = open(path, encoding='utf-8').read()
    paras = []
    for block in re.split(r'\n\s*\n', text):
        fields, cur = {}, None
        for line in block.split('\n'):
            if not line.strip():
                continue
            if line[0] in ' \t':
                if cur:
                    fields[cur] += '\n' + line.strip()
                continue
            m = re.match(r'([A-Za-z-]+):\s?(.*)', line)
            if m:
                cur = m.group(1)
                fields[cur] = m.group(2)
        if fields:
            paras.append(fields)
    return paras

# --- tabla de licenses.md: Repo | ... | SPDX for the spec | debian/copyright | Notes
rows = {}
lic = open(os.path.join(DISTRO, 'docs/baseline/licenses.md'), encoding='utf-8').read().split('\n')
hdr = None
for line in lic:
    if not line.startswith('|'):
        hdr = None if not line.strip() else hdr
        continue
    cells = [c.strip() for c in line.strip().strip('|').split('|')]
    if 'SPDX for the spec' in cells:
        hdr = cells
        continue
    if not hdr or set(line) <= set('|-: '):
        continue
    r = dict(zip(hdr, cells))
    m = re.findall(r'`([^`]+)`', r.get('debian/copyright', ''))
    if len(m) != 2:
        bad('licenses.md', f'row "{cells[0]}" has no `repo` · `Files: * license` in column debian/copyright')
        continue
    spdx_m = re.search(r'`([^`]+)`', r['SPDX for the spec'])
    rows[m[0]] = (spdx_m.group(1) if spdx_m else None, m[1])

repos = sorted(d for d in os.listdir(ROOT)
               if os.path.isfile(os.path.join(ROOT, d, 'debian/copyright')))
for repo in repos:
    if repo not in rows:
        bad(repo, 'no row in docs/baseline/licenses.md')
for repo in sorted(set(rows) - set(repos)):
    bad('licenses.md', f'row names {repo}, which has no debian/copyright')

checked = 0

def braces(p):
    m = re.search(r'\{([^}]*)\}', p)
    if not m:
        return [p]
    return [y for x in m.group(1).split(',') for y in braces(p[:m.start()] + x + p[m.end():])]

def star_ok(cells, star):
    # una fila de THIRD_PARTY cuya licencia es la licencia del repositorio puede permanecer bajo "Files: *"
    lic_cell = ' '.join(cells[1:-1])
    return any(a in lic_cell for a in atoms(star['License'].split('\n')[0]))
for repo in repos:
    base = os.path.join(ROOT, repo)
    paras = paragraphs(os.path.join(base, 'debian/copyright'))
    if 'Format' not in paras[0]:
        bad(repo, 'first paragraph is not a DEP-5 header')
    files = [p for p in paras if 'Files' in p]
    standalone = {p['License'].split('\n')[0].strip(): p for p in paras if 'License' in p and 'Files' not in p and 'Format' not in p}
    star = [p for p in files if p['Files'].split() == ['*']]
    expected, star_expected = rows.get(repo, (None, None))
    used = {a for p in files for a in atoms(p['License'].split('\n')[0])}
    if len(star) != 1:
        bad(repo, 'needs exactly one "Files: *" paragraph')
    elif expected is None:
        bad(repo, 'licenses.md row has no SPDX expression')
    else:
        star_lic = star[0]['License'].split('\n')[0]
        if norm(star_lic) != norm(star_expected):
            bad(repo, f'Files: * License "{star_lic}" != licenses.md debian/copyright column "{star_expected}"')
        for a in atoms(star_lic):
            if a not in atoms(expected):
                bad(repo, f'Files: * license "{a}" is not in the licenses.md SPDX expression "{expected}"')
        for a in atoms(expected):
            if a not in used:
                bad(repo, f'licenses.md SPDX license "{a}" is used by no Files paragraph')
    # el texto publicado nombra solo la plataforma actual
    for name in ('NOTICE', 'debian/copyright'):
        for n, line in enumerate(open(os.path.join(base, name), encoding='utf-8'), 1):
            if re.search(r'AlmaLinux|\bEL ?10\b|\bS?RPMS?\b|\brpms\b|\bRemi\b|\.spec\b', line, re.I):
                bad(repo, f'{name}:{n} names a former platform: {line.strip()[:80]}')
    # NOTICE: la oración legal acordada y la línea License:
    notice = open(os.path.join(base, 'NOTICE'), encoding='utf-8').read()
    if D23 not in notice:
        bad(repo, 'NOTICE lacks the D23 sentence')
    for m in re.finditer(r'^License: (.+)$', notice, re.M):
        if expected and norm(m.group(1)) != norm(expected):
            bad(repo, f'NOTICE License "{m.group(1)}" != licenses.md "{expected}"')
    # nombres cortos válidos y cada uno tiene su texto
    for p in files + list(standalone.values()):
        first = p['License'].split('\n')[0].strip()
        inline = '\n' in p['License']
        for a in atoms(first):
            lid, _, exc = a.partition(' WITH ')
            if lid not in SPDX_OK and not lid.startswith('LicenseRef-'):  # LicenseRef-* es la forma SPDX para una licencia personalizada
                bad(repo, f'License short name "{lid}" is not an SPDX id (Files: {p.get("Files", "-")[:60]})')
            if exc and exc not in EXC_OK:
                bad(repo, f'exception "{exc}" is not an SPDX exception id')
            if 'Files' in p and not inline and a not in {spdx(k) for k in standalone}:
                bad(repo, f'"{a}" (Files: {p["Files"][:60]}) has no license text paragraph')
    # cada patrón Files coincide con algo del árbol
    tree = []
    for d, dirs, fs in os.walk(base):
        dirs[:] = [x for x in dirs if x not in ('.git', 'ci-out')]
        tree += [os.path.relpath(os.path.join(d, f), base) for f in fs]
    for p in files if not os.path.isdir(os.path.join(base, 'sources')) else []:
        for pat in p['Files'].split():
            if not any(fnmatch.fnmatchcase(t, pat) for t in tree):
                bad(repo, f'Files pattern "{pat}" matches no file')
    # rutas de THIRD_PARTY.md cubiertas por un stanza específico
    tp = os.path.join(base, 'THIRD_PARTY.md')
    if os.path.isfile(tp):
        text = open(tp, encoding='utf-8').read()
        prefix = ''
        m = re.search(r'Paths are relative to `([^`]+)`', text)
        if m:
            prefix = m.group(1)
        alias = {}
        m = re.search(r'`([^`]+/)` stands for `([^`]+)`', text)
        if m:
            alias[m.group(1)] = m.group(2)
        in_path_table = False
        for line in text.split('\n'):
            if not line.startswith('|'):
                in_path_table = False
                continue
            if set(line) <= set('|-: '):
                continue
            cells = [c.strip() for c in line.strip().strip('|').split('|')]
            if cells[-1] == 'Path':
                in_path_table = True
                continue
            if not in_path_table:
                continue
            last_dir = ''
            for raw in re.findall(r'`([^`]+)`', cells[-1]):
                for a, full in alias.items():
                    if raw.startswith(a):
                        raw = full + raw[len(a):]
                if '/' not in raw and last_dir:
                    raw = last_dir + raw
                last_dir = raw.rsplit('/', 1)[0] + '/' if '/' in raw.rstrip('/') else ''
                probes = []
                for pre in ('', prefix):
                    for g in braces(pre + raw):
                        g = g.rstrip('/')
                        probes += [t for t in tree if fnmatch.fnmatchcase(t, g) or t.startswith(g + '/')
                                   or any(fnmatch.fnmatchcase(t, g + '/' + x) for x in ('*',))]
                    if probes:
                        break
                if not probes:
                    bad(repo, f'THIRD_PARTY.md path "{raw}" not found in the tree')
                    continue
                checked += 1
                own = star and star_ok(cells, star[0])
                for t in probes:
                    if not any(fnmatch.fnmatchcase(t, pat) for p in files if p['Files'].split() != ['*']
                               for pat in p['Files'].split()) and not own:
                        bad(repo, f'THIRD_PARTY.md path "{t}" ({cells[0][:40]}) not covered by a specific Files stanza')
    if repo == 'tlaniaPBX':
        for mod, want in (('callforward', 'AGPL-3.0-or-later'), ('sipsettings', 'AGPL-3.0-or-later'),
                          ('userman', 'AGPL-3.0-or-later'), ('iaxsettings', 'AGPL-3.0-only'),
                          ('managersettings', 'AGPL-3.0-only')):
            if not any(f'{mod}/*' in p['Files'].split() and p['License'].split('\n')[0].strip() == want for p in files):
                bad(repo, f'AGPL module {mod} has no "Files: {mod}/*" stanza with {want}')

for p in problems:
    print('DISCREPANCY', p)
print(f'repos={len(repos)} thirdparty_paths={checked} discrepancies={len(problems)}')
sys.exit(1 if problems else 0)
