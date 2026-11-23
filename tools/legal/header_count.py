#!/usr/bin/env python3
"""License header count of the Tlania component repositories (T1.2, regenerated in T20.5d).

Usage: tools/legal/header_count.py <workspace-root> [repo...]

<workspace-root> holds the repositories side by side (the same layout as coherence.py). For each
repository with a debian/ directory (or each named repo) it reads first-party source files
(extensions .php .sh .py .pl .js .tpl .c .cpp .go .lua .agi), skipping every path with a component
libs/, vendor/, pear/, smarty/, build/, debian/ or .git/, and classifies the license header found
in the first 60 lines of each file:

  GPL-2       Elastix/Issabel header "General Public License (GPL) Version 2", or "version 2"
              without "any later version"
  GPL-2+      "version 2 ... or (at your option) any later version"
  GPL-3       GNU GPL "version 3" without "any later version"
  GPL-3+      "version 3 ... or (at your option) any later version" (or "version 3 of the License, or later")
  AGPL-3      GNU Affero GPL version 3 without "any later version"
  AGPL-3+     GNU Affero GPL version 3 or later
  LGPL        any GNU Lesser/Library GPL header
  LICENSE-file  "License for all code of this ... module can be found in the license file inside
              the module directory" (FreePBX lineage: the module's own LICENSE decides)
  other       another license header: SPDX tag, "Licensed under", MIT/BSD/Apache/MPL/ISC,
              "Permission is hereby granted"

Files without any header are counted as "none". Prints one line per repository:
  <repo> files=N GPL-2: n, GPL-2+: n, ... none=N
and a final "total" line. Exit 0, or 2 on usage. Stdlib only; the counts are deterministic for a
given tree.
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
