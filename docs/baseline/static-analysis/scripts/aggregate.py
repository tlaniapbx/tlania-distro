#!/usr/bin/env python3
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later

"""T4.10: aggregate the raw outputs into counts and the list of ERROR-level items."""
import json, os, re, sys
T = os.environ.get('T') or os.path.join(os.environ.get('TLANIA_LAB') or sys.exit('set TLANIA_LAB to the private lab directory'), 't410')
O = T + '/out'
repos = [l.split()[0] for l in open(T + '/heads.txt')]

def lint_counts(mode):
    c = {}
    for l in open(f'{O}/{mode}/phplint-counts.txt'):
        r, f, e = l.split()
        c[r] = (int(f.split('=')[1]), int(e.split('=')[1]))
    return c

def phpcs(r, v):
    p = f'{O}/phpcompat/{r}-{v}.json'
    if not os.path.exists(p) or os.path.getsize(p) == 0:
        return None, []
    try:
        d = json.load(open(p))
    except ValueError:
        return None, []
    items = []
    for f, fd in d['files'].items():
        for m in fd['messages']:
            items.append((m['type'], f.replace(f'{T}/src/{r}/', ''), m['line'], m['source'], m['message']))
    return (d['totals']['errors'], d['totals']['warnings'], len(d['files'])), items

def shellcheck(r):
    raw = open(f'{O}/shellcheck/{r}.json').read()
    dec = json.JSONDecoder(); i = 0; comments = []
    while i < len(raw):
        while i < len(raw) and raw[i].isspace(): i += 1
        if i >= len(raw): break
        obj, i = dec.raw_decode(raw, i)
        comments += obj['comments'] if isinstance(obj, dict) else obj
    return comments

l83, l85 = lint_counts('php83'), lint_counts('php85')
out = {'repos': {}, 'errors': []}
for r in repos:
    s84, i84 = phpcs(r, '84'); s85, i85 = phpcs(r, '85')
    sc = shellcheck(r)
    sev = {}
    for c in sc: sev[c['level']] = sev.get(c['level'], 0) + 1
    nsh = sum(1 for _ in open(f'{T}/lists/{r}.sh'))
    out['repos'][r] = dict(php_files=l83.get(r, (0, 0))[0], lint83=l83.get(r, (0, 0))[1], lint85=l85.get(r, (0, 0))[1],
                           pc84=s84, pc85=s85, sh_files=nsh, sc=sev)
    for mode in ('php83', 'php85'):
        for l in open(f'{O}/{mode}/phplint-{r}.txt'):
            if l.strip(): out['errors'].append(('php -l ' + mode, r, l.strip()))
    for t, f, ln, src, msg in i85:
        if t == 'ERROR': out['errors'].append(('phpcompat 8.3-8.5', r, f'{f}:{ln} {src}: {msg}'))
    for t, f, ln, src, msg in i84:
        if t == 'ERROR': out['errors'].append(('phpcompat 8.3-8.4', r, f'{f}:{ln} {src}: {msg}'))
    for c in sc:
        if c['level'] == 'error':
            out['errors'].append(('shellcheck', r, f"{c['file']}:{c['line']} SC{c['code']}: {c['message']}"))
json.dump(out, open(O + '/aggregate.json', 'w'), indent=1)
for r, d in out['repos'].items(): print(r, d)
print('ERROR items:', len(out['errors']))
for e in out['errors']: print(' | '.join(e))
