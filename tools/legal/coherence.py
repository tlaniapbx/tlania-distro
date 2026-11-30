#!/usr/bin/env python3
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later

"""License coherence check of the Tlania workspace (T20.3, FX-72).

Usage: tools/legal/coherence.py <workspace-root>

<workspace-root> is the directory that holds the Tlania repositories side by side
(tlania-distro and every repository with a debian/copyright). For each repository it checks:

- debian/copyright is DEP-5, has exactly one "Files: *" paragraph whose License equals the
  "debian/copyright" column of tlania-distro/docs/baseline/licenses.md, and every license of the
  "SPDX for the spec" expression is used by some Files paragraph;
- every License short name is an SPDX id (Expat for MIT) and has its license text;
- every Files pattern matches a file, and every path listed in THIRD_PARTY.md exists and is
  covered by a specific Files paragraph (or carries the repository license);
- NOTICE carries the D23 sentence, its License: line equals licenses.md, and neither NOTICE nor
  debian/copyright names a former platform (AlmaLinux, EL10, RPM, Remi, .spec);
- tlaniaPBX: the five AGPL modules have their own Files paragraphs.

Prints one "DISCREPANCY <repo>: <message>" line per problem and a summary line
"repos=N thirdparty_paths=N discrepancies=N"; exits 0 when there is none, 1 otherwise, 2 on usage.
Tested by tools/legal/coherence_test.sh.
"""
import fnmatch, os, re, sys

if len(sys.argv) != 2 or not os.path.isdir(sys.argv[1]):
    print('usage: coherence.py <workspace-root>', file=sys.stderr)
    sys.exit(2)
ROOT = sys.argv[1]
DISTRO = os.path.join(ROOT, 'tlania-distro')
SPDX_OK = {  # SPDX ids used by Tlania packages (+ Expat, the DEP-5 name of MIT)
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
    """DEP-5 'X with Y exception' -> SPDX 'X WITH <id of Y>'."""
    return re.sub(r'\s+with\s+(\S+)\s+exception\b',
                  lambda m: ' WITH ' + DEP5_EXC.get(m.group(1), m.group(1) + '-exception'), expr)

def norm(expr):
    expr = spdx(expr)
    return re.sub(r'\s+', ' ', re.sub(r'\b(and|or|with)\b', lambda m: m.group(1).upper(), expr.strip(), flags=re.I))

def atoms(expr):
    """License names of an expression; 'X WITH E' stays one atom (DEP-5 names its paragraph that way)."""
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

# --- licenses.md table: Repo | ... | SPDX for the spec | debian/copyright | Notes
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
    # a THIRD_PARTY row whose license is the repository license may stay under "Files: *"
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
    # published text names only the current platform
    for name in ('NOTICE', 'debian/copyright'):
        for n, line in enumerate(open(os.path.join(base, name), encoding='utf-8'), 1):
            if re.search(r'AlmaLinux|\bEL ?10\b|\bS?RPMS?\b|\brpms\b|\bRemi\b|\.spec\b', line, re.I):
                bad(repo, f'{name}:{n} names a former platform: {line.strip()[:80]}')
    # NOTICE: D23 sentence and License: line
    notice = open(os.path.join(base, 'NOTICE'), encoding='utf-8').read()
    if D23 not in notice:
        bad(repo, 'NOTICE lacks the D23 sentence')
    for m in re.finditer(r'^License: (.+)$', notice, re.M):
        if expected and norm(m.group(1)) != norm(expected):
            bad(repo, f'NOTICE License "{m.group(1)}" != licenses.md "{expected}"')
    # short names valid and each has its text
    for p in files + list(standalone.values()):
        first = p['License'].split('\n')[0].strip()
        inline = '\n' in p['License']
        for a in atoms(first):
            lid, _, exc = a.partition(' WITH ')
            if lid not in SPDX_OK and not lid.startswith('LicenseRef-'):  # LicenseRef-* is the SPDX form for a custom license
                bad(repo, f'License short name "{lid}" is not an SPDX id (Files: {p.get("Files", "-")[:60]})')
            if exc and exc not in EXC_OK:
                bad(repo, f'exception "{exc}" is not an SPDX exception id')
            if 'Files' in p and not inline and a not in {spdx(k) for k in standalone}:
                bad(repo, f'"{a}" (Files: {p["Files"][:60]}) has no license text paragraph')
    # every Files pattern matches something in the tree
    tree = []
    for d, dirs, fs in os.walk(base):
        dirs[:] = [x for x in dirs if x not in ('.git', 'ci-out')]
        tree += [os.path.relpath(os.path.join(d, f), base) for f in fs]
    for p in files if not os.path.isdir(os.path.join(base, 'sources')) else []:
        for pat in p['Files'].split():
            if not any(fnmatch.fnmatchcase(t, pat) for t in tree):
                bad(repo, f'Files pattern "{pat}" matches no file')
    # THIRD_PARTY.md paths covered by a specific stanza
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
