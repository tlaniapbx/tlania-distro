#!/usr/bin/env python3
"""Inventory of 'issabel' occurrences per class (T5.1, read-only)."""
import os, re, subprocess, sys, json, collections

MIG = os.path.join(os.environ.get('TLANIA_LAB') or sys.exit('set TLANIA_LAB to the private lab directory'), 'migrate')
UMB = os.path.expanduser('~/github/Tlania/tlania-distro')
OUT = sys.argv[1]
REPOS = sorted(d for d in os.listdir(MIG) if os.path.isdir(os.path.join(MIG, d, '.git')))

WORD = re.compile(r'issabel', re.I)
ELASTIX = re.compile(r'elastix', re.I)

VENDOR = re.compile(r'(^|/)(smarty|tcpdf|pear|jquery[^/]*|node_modules|oauth-php|geoip-api-c|jscalendar|chart\.js|'
                    r'font-icons|phpqrcode|amcharts|fonts?|font-awesome)(/|$)|pbxapi/lib/|\.min\.(js|css)$|'
                    r'chartjs-plugin|Sortable\.min|jquery\.[\w.-]+\.js$|codemirror', re.I)
BINEXT = {'png', 'gif', 'jpg', 'jpeg', 'webp', 'wav', 'gsm', 'ulaw', 'woff', 'woff2', 'ttf', 'eot', 'ico', 'mo',
          'pdf', 'gz', 'tgz', 'zip', 'bz2', 'xz', 'swf', 'jar', 'sln', 'sln16', 'g722', 'mp3', 'otf'}
LICENSE = re.compile(r'(^|/)(LICEN[CS]E[^/]*|COPYING[^/]*|NOTICE[^/]*|THIRD_PARTY[^/]*)$', re.I)

def git_files(repo_dir, sub=None):
    cmd = ['git', '-C', repo_dir, 'ls-files', '-z'] + ([sub] if sub else [])
    return [f for f in subprocess.run(cmd, capture_output=True).stdout.decode().split('\0') if f]

def excluded_reason(path):
    if path.startswith('build/') or re.match(r'^[^/]+/build/(2\.5|4\.0|6\.0)/', path):
        return 'legacy-build'
    if VENDOR.search(path):
        return 'vendored'
    if LICENSE.search(path):
        return 'license'
    ext = path.rsplit('.', 1)[-1].lower() if '.' in os.path.basename(path) else ''
    if ext in BINEXT:
        return 'binary'
    return None

COMMENT_START = re.compile(r'^\s*(/\*|\*|//|#|;|--|<!--|\||\{\*|dnl\b|rem\b)', re.I)

def header_lines(lines):
    """Indexes of the leading comment block (license/copyright header)."""
    idx = set()
    in_block = False
    for i, l in enumerate(lines[:120]):
        s = l.strip()
        if in_block:
            idx.add(i)
            if '*/' in s or '-->' in s or '*}' in s:
                in_block = False
            continue
        if not s or s.startswith('<?php') or s.startswith('#!') or s == '<?':
            if s.startswith('<?php') and '/*' in s:
                idx.add(i); in_block = '*/' not in s.split('/*', 1)[1]
            continue
        if s.startswith('/*') or s.startswith('<!--') or s.startswith('{*'):
            idx.add(i)
            in_block = not ('*/' in s[2:] or '-->' in s[4:] or '*}' in s[2:])
            continue
        if COMMENT_START.match(l):
            idx.add(i)
            continue
        break
    return idx

HEADERISH = re.compile(r'copyright|\(c\)|©|license|licen[cs]ia|foundation|palosanto|version\s+\d|www\.issabel|'
                       r'issabel\s+\d|codificaci|author|autor|\$Id|gpl|\+-{5,}|\|\s|free software|part of|hope that it|warranty|redistribut|gnu', re.I)

# ---------------- classification -----------------
R = {
 'url_external': re.compile(r'issabel\.(org|com|guru|net|info)|github\.com/IssabelFoundation|sourceforge\.net/projects/issabel|'
                            r'issabel-[\w.]*\.(org|com)|@issabel', re.I),
 'selinux': re.compile(r'issabel\w*_t\b|semodule|semanage|restorecon|chcon|selinux|\.(te|fc|if|cil)\b|policy_module|'
                       r'gen_require|type_transition|allow\s+\w+_t', re.I),
 'systemd': re.compile(r'issabel[\w@.-]*\.(service|timer|socket|target|path|slice)\b|systemctl|systemd|WantedBy|ExecStart', re.I),
 'fail2ban': re.compile(r'fail2ban|f2b|\bjail\b|banaction|actionban|failregex', re.I),
 'nft_firewall': re.compile(r'\bnft\b|nftables|table\s+(inet|ip|ip6)\s|\bipset\b|iptables|\bchain\s', re.I),
 'mariadb_tables': re.compile(r'issabelpbx_(settings|users_settings|users)\b|issabelpbx_log\b(?!\s*\()', re.I),
 'asterisk': re.compile(r'\bDB(_DELETE|_DELTREE|_EXISTS)?\(|database\s+(put|get|del|deltree|show)|exten\s*=>|same\s*=>|'
                        r'^\s*\[[\w-]*issabel[\w-]*\]|macro-|Gosub|ext_\w+\(|AGI\(|\.agi\b|manager\.conf|\bAMI\b|'
                        r'_custom\.conf|#include|astdb|\bcontext\b|Dial\(|extensions[\w_]*\.conf|ActionID|Action:|'
                        r'UserEvent|\bEvent:', re.I),
 'wire_api': re.compile(r'pbxapi|X-Issabel|/issabel-endpointconfig|provision|\btftp\b|wsdl|soap|header\(\s*[\'"][\w-]+:|'
                        r'Authorization|Bearer|REQUEST_URI|/api/|/rest/|\brest\b', re.I),
 'fs_paths': re.compile(r'(/etc|/usr|/var|/run|/opt|/tmp|/home|/srv|/lib)/[^\s\'"`;,)]*issabel|issabel[\w.-]*\.(conf|key|ini|db)\b|'
                        r'(^|[\s\'"=])/?issabel[\w-]*/', re.I),
 'php_session_cookie': re.compile(r'\$_SESSION\[[^\]]*issabel|setcookie\([^)]*issabel|\$_COOKIE\[[^\]]*issabel|session_name\(', re.I),
 'php_constants_globals': re.compile(r'\bISSABEL[A-Z0-9_]*\b|(?i:define\(\s*[\'"]\w*issabel|\$GLOBALS\[[\'"]\w*issabel|global\s+\$\w*issabel|\$\w*issabel\w*)'),
 'php_classes_functions': re.compile(r'(class|interface|trait|new|extends|implements|function)\s+\w*issabel\w*|\w*issabel\w*\s*::|'
                                     r'\b\w*issabel\w*\s*\(', re.I),
}

def path_flags(path):
    p = path.lower()
    return {
        'spec': p.endswith('.spec'),
        'i18n_lang': '/lang/' in p and p.endswith('.lang') or '/i18n/' in p and p.endswith('.php'),
        'po': p.endswith('.po') or p.endswith('.pot'),
        'selinux': p.endswith(('.te', '.fc', '.if', '.cil')) or '/selinux/' in p,
        'systemd': p.endswith(('.service', '.timer', '.socket', '.path', '.target')) or '/systemd/' in p,
        'fail2ban': 'fail2ban' in p,
        'nft': p.endswith('.nft') or 'nftables' in p,
        'sql': p.endswith('.sql') or '/setup/db/' in p,
        'menuxml': p.endswith('menu.xml'),
        'asterisk': p.endswith(('.agi', '.ami')) or '/asterisk/' in p or ('/etc/' in p and p.endswith('.conf') and 'httpd' not in p),
        'cron': '/cron' in p,
        'sudoers': 'sudoers' in p,
        'httpd': '/httpd/' in p,
        'logrotate': 'logrotate' in p,
        'tests': p.startswith('tests/') or '/tests/' in p,
        'docs': p.endswith(('.md', '.txt', '.rst', '.adoc')) or '/docs/' in p or os.path.basename(p).startswith('readme'),
        'tpl': p.endswith('.tpl'),
        'js': p.endswith('.js'),
        'css': p.endswith(('.css', '.scss', '.less')),
        'hlp': p.endswith('.hlp') or '/help/' in p,
        'php': p.endswith(('.php', '.module', '.inc', '.class')),
        'shell': p.endswith(('.sh', '.bash')),
        'py': p.endswith('.py'),
        'xml': p.endswith('.xml'),
        'html': p.endswith(('.html', '.htm')),
        'csv': p.endswith('.csv'),
        'docker': p.startswith('docker/') or 'dockerfile' in p or 'compose' in p,
        'ci': p.startswith('.github/'),
    }

SQLITE_DBS = {'acl', 'menu', 'settings', 'calendar', 'address_book', 'email', 'control_panel_design', 'trunk', 'rate',
              'iptables', 'countries', 'dashboard', 'ftp', 'hardware_detector', 'network', 'dhcp_client', 'meet',
              'attacks', 'samples', 'register', 'fax', 'dhcp'}

def sqlite_or_maria(path):
    m = re.search(r'/setup/db/(install|update)/([^/]+)/', path)
    if m:
        return 'sqlite' if m.group(2).lower() in SQLITE_DBS else 'mariadb'
    return 'mariadb'

LANG_KV = re.compile(r'^\s*(["\'])(.*?)(?<!\\)\1\s*=>\s*(["\'])(.*)$')
COMMENT_LINE = re.compile(r'^\s*(#|//|\*|/\*|;|--|<!--|\{\*)')

def classify(repo, path, line, f, in_changelog):
    if f['spec']:
        return 'spec_fields'
    if f['po']:
        if line.startswith('#:'): return 'i18n_po_refs'
        if line.startswith('#'): return 'i18n_po_comments'
        if re.match(r'^\s*"[\w-]+: ', line) and in_changelog == 'pohdr': return 'i18n_po_header'
        return {'msgid': 'i18n_po_msgid', 'msgstr': 'i18n_po_msgstr'}.get(in_changelog, 'i18n_po_other')
    if f['i18n_lang']:
        m = LANG_KV.match(line)
        if m:
            return 'i18n_keys' if WORD.search(m.group(2)) else 'i18n_values'
        return 'i18n_values'
    if R['url_external'].search(line):
        return 'url_external'
    if f['selinux'] or R['selinux'].search(line):
        return 'selinux'
    if f['fail2ban'] or R['fail2ban'].search(line):
        return 'fail2ban'
    if f['nft'] or R['nft_firewall'].search(line):
        return 'nft_firewall'
    if f['systemd'] or R['systemd'].search(line):
        return 'systemd'
    if R['mariadb_tables'].search(line):
        return 'mariadb_tables'
    if f['menuxml']:
        return 'sqlite_rows'
    if path.endswith('initial_settings.csv'):
        return 'mariadb_rows'
    if path.endswith('upgradefromfpbx.db'):
        return 'mariadb_rows'
    if f['sql']:
        return 'sqlite_rows' if sqlite_or_maria(path) == 'sqlite' else 'mariadb_rows'
    if f['sudoers'] or f['cron'] or f['httpd'] or f['logrotate']:
        return 'fs_paths'
    if f['docs']:
        return 'docs'
    if f['tests']:
        return 'tests'
    if R['php_session_cookie'].search(line):
        return 'php_session_cookie'
    if f['asterisk'] or R['asterisk'].search(line):
        return 'asterisk'
    if R['wire_api'].search(line):
        return 'wire_api'
    if R['fs_paths'].search(line):
        return 'fs_paths'
    if f['hlp']:
        return 'ui_help_text'
    if f['tpl']:
        return 'smarty_vars' if re.search(r'\{[$#][^}]*issabel', line, re.I) else 'smarty_text'
    if f['js']:
        return 'js'
    if f['css']:
        return 'css'
    if f['php'] or f['xml'] or f['html'] or f['csv'] or f['py'] or f['shell'] or True:
        if COMMENT_LINE.match(line):
            return 'code_comments'
        if f['php']:
            if R['php_constants_globals'].search(line):
                return 'php_constants_globals'
            if R['php_classes_functions'].search(line):
                return 'php_classes_functions'
            return 'php_strings_ui'
        if f['shell'] or f['py']:
            return 'scripts_other'
        if f['docker'] or f['ci']:
            return 'ci_docker'
        return 'other'

EXTERNAL = re.compile(r'backup|provision|endpointconfig|tftp|cron|crontab|\.tar|restore', re.I)
FSPATH_TOKEN = re.compile(r'(?:/etc|/usr|/var|/run|/opt|/tmp|/lib)/[^\s\'"`;,)<>|]*issabel[^\s\'"`;,)<>|]*', re.I)

rows = collections.defaultdict(list)       # class -> [(repo,path,line,match,occ)]
allow = collections.defaultdict(list)      # reason -> rows
names = []                                 # (repo, path, component)
variants = collections.Counter()
variant_examples = {}
elastix = []
ambig = collections.defaultdict(list)
fstokens = collections.Counter()
fsrepos = collections.defaultdict(set)
external = []

VARIANT = re.compile(r'[A-Za-z0-9_]*issabel[A-Za-z0-9_]*', re.I)

def norm_variant(tok):
    # reducir un token a su núcleo "issabel..." conservando las mayúsculas y minúsculas originales
    m = re.search(r'(issabel(pbx|5|le)?)', tok, re.I)
    return m.group(1)

def scan(repo, base, files):
    for path in files:
        full = os.path.join(base, path)
        if os.path.islink(full) or not os.path.isfile(full):
            continue
        reason = excluded_reason(path)
        for comp in path.split('/'):
            if WORD.search(comp):
                (allow['names-' + reason] if reason else names).append((repo, path, comp))
        try:
            data = open(full, 'rb').read()
        except OSError:
            continue
        if b'\0' in data[:8192] and not reason:
            reason = 'binary'
        if reason == 'binary':
            if WORD.search(data.decode('latin-1')):
                allow['binary'].append((repo, path, 0, '(binary)', len(WORD.findall(data.decode('latin-1')))))
            continue
        text = data.decode('utf-8', 'replace')
        if not WORD.search(text) and not ELASTIX.search(text):
            continue
        lines = text.split('\n')
        hdr = header_lines(lines)
        f = path_flags(path)
        in_cl = False
        postate = None
        seen_msgid = False
        first = lines[0] if lines else ''
        if not f['php'] and ('php' in first[:40] and (first.startswith('#!') or first.startswith('<?'))):
            f['php'] = True
        if '.' not in os.path.basename(path) and first.startswith('#!') and re.search(r'sh\b|bash', first):
            f['shell'] = True
        for i, line in enumerate(lines):
            if f['spec'] and re.match(r'^%changelog', line):
                in_cl = True
            elif f['spec'] and in_cl and re.match(r'^%\w', line) and not line.startswith('%changelog'):
                in_cl = False
            if f['po']:
                if re.match(r'^\s*msgid', line):
                    postate = 'pohdr' if (not seen_msgid and re.match(r'^\s*msgid\s+""\s*$', line)) else 'msgid'
                    seen_msgid = True
                elif re.match(r'^\s*msgstr', line): postate = 'pohdr' if postate == 'pohdr' else 'msgstr'
                elif not line.startswith('"'): postate = postate if postate == 'pohdr' and not line.strip() == '' else None
            if ELASTIX.search(line) and not reason:
                elastix.append((repo, path, i + 1, line.strip()[:200], len(ELASTIX.findall(line))))
            occ = len(WORD.findall(line))
            if not occ:
                continue
            rec = (repo, path, i + 1, line.strip()[:240], occ)
            if reason:
                allow[reason].append(rec); continue
            if in_cl:
                allow['changelog'].append(rec); continue
            if i in hdr and HEADERISH.search(line):
                allow['header'].append(rec); continue
            if f['spec'] and re.match(r'^\s*(Obsoletes|Provides|Conflicts)\s*:', line):
                allow['spec-obsoletes-provides'].append(rec); continue
            cls = classify(repo, path, line, f, postate if f['po'] else in_cl)
            rows[cls].append(rec)
            for tok in VARIANT.findall(line):
                v = norm_variant(tok)
                variants[v] += 1
                variant_examples.setdefault(v, f'{repo}/{path}:{i+1}')
            for tok in FSPATH_TOKEN.findall(line):
                t = tok.rstrip('.:')
                fstokens[t] += 1; fsrepos[t].add(repo)
            if EXTERNAL.search(line) or EXTERNAL.search(path):
                external.append(rec + (cls,))
            lw = line
            if re.search(r'panel-issabel|issabel-control-panel', lw, re.I): ambig['panel-issabel5'].append(rec)
            if re.search(r'issabel\s*5|issabel5', lw, re.I): ambig['Issabel5 / version string'].append(rec)
            if re.search(r'issabelle|issabela\b|isabel\b', lw, re.I): ambig['issabelle-like words'].append(rec)
            if re.search(r'issabel_logo|issabel[\w-]*\.(png|svg|gif|ico)', lw, re.I): ambig['logo assets (D15)'].append(rec)
            if re.search(r'IssabelFoundation|Issabel Foundation', lw): ambig['IssabelFoundation outside headers'].append(rec)
            if re.search(r'issabel_migration|from.issabel|issabel\s*5\s*backup|issabelbackup', lw, re.I): ambig['migration/backup readers (S9)'].append(rec)

for repo in REPOS:
    scan(repo, os.path.join(MIG, repo), git_files(os.path.join(MIG, repo)))
scan('tlania-distro', UMB, git_files(UMB, 'docker'))

os.makedirs(OUT, exist_ok=True)
def dump(name, recs, cols=5):
    with open(os.path.join(OUT, name + '.txt'), 'w') as fh:
        for r in recs:
            fh.write('\t'.join(str(x).replace('\t', ' ') for x in r[:4]) + ('\t' + r[5] if len(r) > 5 else '') + '\n')

summary = {}
for cls, recs in sorted(rows.items()):
    dump(cls, recs)
    files = {(r[0], r[1]) for r in recs}
    summary[cls] = {'occ': sum(r[4] for r in recs), 'lines': len(recs), 'files': len(files),
                    'repos': sorted({r[0] for r in recs}),
                    'examples': [f'{r[0]}/{r[1]}:{r[2]}' for r in recs[:: max(1, len(recs) // 3)][:3]]}
with open(os.path.join(OUT, 'file_dir_names.txt'), 'w') as fh:
    for r, p, c in names:
        fh.write(f'{r}\t{p}\t0\t{c}\n')
summary['file_dir_names'] = {'occ': len(names), 'files': len({(r, p) for r, p, c in names}),
                             'dirs': len({(r, p.split(c)[0] + c) for r, p, c in names if not p.endswith(c)}),
                             'repos': sorted({r for r, p, c in names})}
for reason, recs in sorted(allow.items()):
    with open(os.path.join(OUT, 'allowlist_' + reason + '.txt'), 'w') as fh:
        for r in recs:
            fh.write('\t'.join(str(x).replace('\t', ' ') for x in r[:4]) + '\n')
    summary['allow:' + reason] = {'occ': sum(r[4] if len(r) > 4 else 1 for r in recs), 'files': len({(r[0], r[1]) for r in recs})}
dump('elastix', elastix)
summary['elastix'] = {'occ': sum(r[4] for r in elastix), 'files': len({(r[0], r[1]) for r in elastix})}
dump('external_holders', external)
summary['external_holders'] = {'lines': len(external), 'files': len({(r[0], r[1]) for r in external})}
for k, recs in ambig.items():
    dump('ambiguous_' + re.sub(r'\W+', '_', k).strip('_'), recs)
    summary['ambig:' + k] = {'lines': len(recs), 'files': len({(r[0], r[1]) for r in recs}),
                             'examples': [f'{r[0]}/{r[1]}:{r[2]}' for r in recs[:3]]}
with open(os.path.join(OUT, 'fs_path_tokens.txt'), 'w') as fh:
    for t, n in fstokens.most_common():
        fh.write(f'{n}\t{t}\t{",".join(sorted(fsrepos[t]))}\n')
summary['variants'] = dict(variants.most_common())
summary['variant_examples'] = variant_examples
json.dump(summary, open(os.path.join(OUT, '_summary.json'), 'w'), indent=1)
tot = sum(v['occ'] for k, v in summary.items() if isinstance(v, dict) and 'occ' in v and ':' not in k and k not in ('elastix', 'file_dir_names'))
print('classified content occ', tot)
