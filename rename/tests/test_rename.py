# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later

"""Pruebas de tlania-rename y de la compuerta de código fuente.

Ejecución: python3 -I -m unittest discover -s tlania-distro/rename/tests -v
Cada prueba construye un repositorio git desechable bajo un directorio mktemp y ejecuta
la herramienta por su línea de comandos, como lo hacen el proceso padre y CI.
"""
import json
import os
import shutil
import stat
import subprocess
import sys
import tempfile
import unittest

HERE = os.path.dirname(os.path.abspath(__file__))
RENAME_DIR = os.path.dirname(HERE)
TOOL = os.path.join(RENAME_DIR, 'tlania-rename')
MAP = os.path.join(RENAME_DIR, 'map.tsv')
KEEP = os.path.join(RENAME_DIR, 'keep.txt')
GATE_DIR = os.path.join(RENAME_DIR, 'gate')

GIT_ENV = dict(os.environ, GIT_AUTHOR_NAME='t', GIT_AUTHOR_EMAIL='t@example.invalid',
               GIT_COMMITTER_NAME='t', GIT_COMMITTER_EMAIL='t@example.invalid',
               GIT_CONFIG_GLOBAL=os.devnull, GIT_CONFIG_NOSYSTEM='1')


def git(repo, *args):
    return subprocess.run(['git', '-C', repo, *args], check=True, capture_output=True, env=GIT_ENV).stdout


class RepoCase(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.mkdtemp(prefix='tlania-rename-test.')
        self.repo = os.path.join(self.tmp, 'repo')
        os.mkdir(self.repo)
        git(self.repo, 'init', '-q', '-b', 'main')

    def tearDown(self):
        shutil.rmtree(self.tmp, ignore_errors=True)

    def write(self, path, data, mode=None):
        full = os.path.join(self.repo, path)
        os.makedirs(os.path.dirname(full), exist_ok=True)
        with open(full, 'wb') as fh:
            fh.write(data.encode() if isinstance(data, str) else data)
        if mode is not None:
            os.chmod(full, mode)

    def read(self, path):
        with open(os.path.join(self.repo, path), 'rb') as fh:
            return fh.read().decode('utf-8', 'replace')

    def commit(self):
        git(self.repo, 'add', '-A')
        git(self.repo, 'commit', '-q', '-m', 'fixture')

    def run_tool(self, *args, keep=None, expect=None):
        cmd = [sys.executable, '-I', TOOL, '--map', MAP, '--keep', keep or KEEP, *args, self.repo]
        p = subprocess.run(cmd, capture_output=True, text=True, env=GIT_ENV)
        if expect is not None:
            self.assertEqual(p.returncode, expect, p.stdout + p.stderr)
        return p

    def dry(self, keep=None):
        out = os.path.join(self.tmp, 'dry.json')
        self.run_tool('--dry-run', '--json', out, keep=keep, expect=0)
        with open(out) as fh:
            return json.load(fh)['repos'][0]

    def apply(self, keep=None, expect=0):
        rep = os.path.join(self.tmp, 'apply.json')
        p = self.run_tool('--apply', '--report', rep, keep=keep, expect=expect)
        if expect == 0:
            with open(rep) as fh:
                return json.load(fh)
        return p

    def fixture_keep(self, extra):
        path = os.path.join(self.tmp, 'keep-fixture.txt')
        with open(KEEP) as src, open(path, 'w') as dst:
            dst.write(src.read() + '\n' + extra + '\n')
        return path


class ContentRules(RepoCase):
    def test_case_preservation(self):
        self.write('a.php', "<?php\n$x = 'Issabel issabel ISSABEL IssabelPBX issabelPBX issabelpbx ISSABELPBX Issabelpbx';\n")
        self.commit()
        self.apply()
        self.assertEqual(self.read('a.php'),
                         "<?php\n$x = 'Tlania tlania TLANIA TlaniaPBX tlaniaPBX tlaniapbx TLANIAPBX Tlaniapbx';\n")

    def test_longest_match_first(self):
        self.write('README.md', 'build panel-issabel5 and issabel-control-panel; issabelpbx_conf\n')
        self.commit()
        self.apply()
        self.assertEqual(self.read('README.md'), 'build tlania-control-panel and tlania-control-panel; tlaniapbx_conf\n')

    def test_english_article_only_at_word_start(self):
        self.write('a.lang', '"Install an Issabel module" => "x", "Jordan Issabel" => "y", "An IssabelPBX" => "z"\n')
        self.commit()
        self.apply()
        self.assertEqual(self.read('a.lang'), '"Install a Tlania module" => "x", "Jordan Tlania" => "y", "A TlaniaPBX" => "z"\n')

    def test_stop_wins_over_article_token(self):
        # R3: la frase con artículo ("an" + nombre con 5) debe ir a la parada del nombre con 5 (decisión explícita), no al token del artículo
        self.write('a.txt', 'install an Issabel5 server; an issabel5 box\n')
        self.commit()
        rep = self.dry()
        self.assertEqual(rep['unclassified_hits'], 2)
        self.assertTrue(all(u['why'].startswith('stop:') for u in rep['unclassified']), rep['unclassified'])
        self.assertEqual(rep['changes'], 0)

    def test_explicit_token_covering_a_stop_still_renames(self):
        self.write('a.txt', 'cd panel-issabel5\n')
        self.commit()
        self.apply()
        self.assertEqual(self.read('a.txt'), 'cd tlania-control-panel\n')

    def test_map_rejects_shadowed_token(self):
        bad = os.path.join(self.tmp, 'bad.tsv')
        with open(bad, 'w') as fh:
            fh.write('kind\tfrom\tto\tscope\tpersisted\treason\n'
                     'token\tIssabel\tTlania\tall\t-\tgeneric\n'
                     'token\tIssabelPBX\tTlaniaPBX\tall\t-\tshadowed by the shorter rule above\n')
        self.write('a.txt', 'x\n')
        self.commit()
        p = subprocess.run([sys.executable, '-I', TOOL, '--map', bad, '--keep', KEEP, '--dry-run', self.repo],
                           capture_output=True, text=True, env=GIT_ENV)
        self.assertEqual(p.returncode, 2)
        self.assertIn('shadow', p.stderr)

    def test_header_block_kept_code_renamed(self):
        self.write('lib.php', "<?php\n/*\n  Copyright (C) 2017 Issabel Foundation\n  Issabel version 5.0\n*/\n"
                              "$p = '/usr/share/issabel/x';\n// issabel helper call\n")
        self.write('fw.sh', "#!/bin/bash\n# issabel-firewall: start the issabel nft table\nnft add table inet issabel\n")
        self.commit()
        self.apply()
        self.assertEqual(self.read('lib.php'), "<?php\n/*\n  Copyright (C) 2017 Issabel Foundation\n  Issabel version 5.0\n*/\n"
                                               "$p = '/usr/share/tlania/x';\n// tlania helper call\n")
        # un comentario inicial que no es una línea de licencia/créditos se renombra
        self.assertEqual(self.read('fw.sh'), "#!/bin/bash\n# tlania-firewall: start the tlania nft table\nnft add table inet tlania\n")

    def test_changelog_cutoff(self):
        spec = ("Name: issabel-x\nRequires: issabel-framework >= 5\n%description\nx\n%changelog\n"
                "* Tue Dec 01 2026 Evert <e@example.invalid> 1.0-2\n- New issabel entry after the cutoff\n\n"
                "* Mon Jan 05 2026 Evert <e@example.invalid> 1.0-1\n- Old issabel entry\n")
        self.write('issabel-x.spec', spec)
        self.commit()
        keep = self.fixture_keep('rule changelog before=2026-11-22  # test: only entries before the cutoff are history')
        self.apply(keep=keep)
        out = self.read('tlania-x.spec')
        self.assertIn('Name: tlania-x\nRequires: tlania-framework >= 5\n', out)
        self.assertIn('- New tlania entry after the cutoff', out)
        self.assertIn('- Old issabel entry', out)

    def test_changelog_default_keeps_all(self):
        self.write('x.spec', "Name: issabel-x\n%changelog\n* Tue Dec 01 2026 E <e@example.invalid> 1-1\n- issabel\n")
        self.commit()
        self.apply()
        self.assertEqual(self.read('x.spec'), "Name: tlania-x\n%changelog\n* Tue Dec 01 2026 E <e@example.invalid> 1-1\n- issabel\n")

    def test_obsoletes_provides_conflicts_kept(self):
        self.write('p.spec', "Name: issabel-geoip\nObsoletes: issabel-geoip-devel < 1.0\nProvides: issabel-geoip = 1\n"
                             "Conflicts: elastix-geoip issabel-old\nRequires: issabel-framework\n")
        self.commit()
        self.apply()
        self.assertEqual(self.read('p.spec'), "Name: tlania-geoip\nObsoletes: issabel-geoip-devel < 1.0\nProvides: issabel-geoip = 1\n"
                                              "Conflicts: elastix-geoip issabel-old\nRequires: tlania-framework\n")

    def test_binary_skip_by_content_not_extension(self):
        blob = b'\x89PNG\x00\x00issabel\x00'
        self.write('img/logo.txt', blob)                     # contenido binario, extensión de texto
        self.write('SQL/upgrade.db', "INSERT INTO issabelpbx_settings VALUES ('x');\n")   # texto, extensión que parece binaria
        self.write('i18n/es/amp.mo', b'\xde\x12\x04\x95\x00\x00issabel')
        self.commit()
        rep = self.dry()
        self.apply()
        with open(os.path.join(self.repo, 'img/logo.txt'), 'rb') as fh:
            self.assertEqual(fh.read(), blob)
        self.assertEqual(self.read('SQL/upgrade.db'), "INSERT INTO tlaniapbx_settings VALUES ('x');\n")
        self.assertIn('i18n/es/amp.mo', rep['mo_regenerate'])
        self.assertIn('img/logo.txt', rep['binary_with_hits'])

    def test_urls_and_hosts_kept(self):
        src = ("see https://www.issabel.org/issabel-download and rbl.issabel.guru, mail a@issabel.com\n"
               "upstream https://github.com/IssabelFoundation/issabelPBX.git by Issabel Foundation\n"
               "secret=issabel789 ; distro basada en Issabel\n")
        self.write('doc.txt', src)
        self.commit()
        self.apply()
        self.assertEqual(self.read('doc.txt'), src)

    def test_tania_and_isabel_untouched(self):
        src = "themes/tania/ tania2 tania3 isabel Isabel\n"
        self.write('themes/tania2/x.css', src)
        self.commit()
        rep = self.apply()
        self.assertEqual(self.read('themes/tania2/x.css'), src)
        self.assertEqual(rep['repos'][0]['changes'], 0)

    def test_po_msgid_follows_caller(self):
        self.write('page.php', "<?php echo _('Issabel settings');\n")
        self.write('LICENSE', "Kept file mentions _('Issabel credits') verbatim\n")
        self.write('i18n/es/amp.po', 'msgid "Issabel settings"\nmsgstr "Ajustes de Issabel"\n\n'
                                     'msgid "Issabel credits"\nmsgstr "Creditos de Issabel"\n')
        self.commit()
        rep = self.apply()
        self.assertEqual(self.read('page.php'), "<?php echo _('Tlania settings');\n")
        po = self.read('i18n/es/amp.po')
        self.assertIn('msgid "Tlania settings"\nmsgstr "Ajustes de Tlania"', po)
        # quien llama a este msgid está en un archivo conservado: el msgid no debe cambiar
        self.assertIn('msgid "Issabel credits"', po)
        self.assertIn('i18n/es/amp.po:4', rep['repos'][0]['po_msgid_kept'])


class VerifierProbes(RepoCase):
    """Pruebas de regresión de la verificación independiente (lote de correcciones)."""

    def test_credits_with_markdown_link_or_html_anchor_kept(self):
        md = ('Tlania, basada en [Issabel](https://www.issabel.org/ "Sitio de Issabel").\n'
              'Tlania, basada en [Issabel](https://www.issabel.org).\n')
        tpl = ('<span data-tl-keep>TLANIA · basado en <a href="http://www.issabel.org" target="_blank" '
               'rel="noopener">Issabel</a> {$ISSABEL_LICENSED}</span>\n'
               '<span data-tl-keep>basado en <a href="http://www.issabel.org">Issabel</a></span>\n')
        self.write('README.md', md)
        self.write('themes/x/_common/login.tpl', tpl)
        self.commit()
        self.apply()
        self.assertEqual(self.read('README.md'), md)
        self.assertEqual(self.read('themes/x/_common/login.tpl'), tpl.replace('{$ISSABEL_LICENSED}', '{$TLANIA_LICENSED}'))

    def test_length_dependent_literal_is_unclassified(self):
        self.write('lib.php', "<?php\nif (substr($n, 0, 8) == 'issabel-') echo 1;\n"
                              "foreach ($a as $line) if (strpos($line, 'add rule inet issabel input ') === 0) $r[] = substr($line, 28);\n"
                              "$x = 'issabel';\n")
        self.commit()
        rep = self.dry()
        self.assertEqual(rep['unclassified_hits'], 2)
        self.assertEqual(sorted(rep['length_dependent']), ['lib.php:2', 'lib.php:3'])
        self.assertTrue(all(u['why'] == 'length-dependent' for u in rep['unclassified']))
        p = self.apply(expect=1)
        self.assertIn('unclassified', p.stderr)
        rep2 = os.path.join(self.tmp, 'ld.json')
        self.run_tool('--apply', '--allow-length-dependent', '--report', rep2, expect=0)
        self.assertIn("substr($n, 0, 8) == 'tlania-'", self.read('lib.php'))
        with open(rep2) as fh:
            self.assertEqual(sorted(json.load(fh)['repos'][0]['length_dependent']), ['lib.php:2', 'lib.php:3'])

    def test_split_host_literals_kept(self):
        src = ("<?php\nif ($v === 'www.'.'issabel'.'.org') echo 2;\n"
               "$h = 'cloud.issabel'.'.org';\n$k = 'issabel';\n")
        self.write('b.php', src)
        self.commit()
        self.apply()
        self.assertEqual(self.read('b.php'), src.replace("$k = 'issabel'", "$k = 'tlania'"))

    def test_tests_asserting_kept_spec_lines_kept(self):
        line = ('check "spec: retires issabel-geoip-devel" grep -Eq '
                "'^Obsoletes:[[:space:]]*issabel-geoip-devel' <<<\"$BODY\"\n")
        self.write('tests/packaging_test.sh', line + 'echo issabel\n')
        self.commit()
        self.apply()
        self.assertEqual(self.read('tests/packaging_test.sh'), line + 'echo tlania\n')

    def test_header_is_only_the_first_comment_block(self):
        self.write('b.php', "<?php\n/* Copyright 2018 Issabel Foundation */\n\n/*\n"
                            " * opts['issabelpbx_auth'] - true (default) - authorize\n */\n")
        self.write('c.php', "<?php\n/*\n * opts['issabelpbx_auth'] - true (default) - authorize\n */\n")
        self.write('d.sh', "#!/bin/bash\n# | Copyright Issabel Foundation |\n\n# | issabel table version 2 |\n")
        self.commit()
        self.apply()
        self.assertEqual(self.read('b.php'), "<?php\n/* Copyright 2018 Issabel Foundation */\n\n/*\n"
                                             " * opts['tlaniapbx_auth'] - true (default) - authorize\n */\n")
        self.assertIn("opts['tlaniapbx_auth']", self.read('c.php'))
        self.assertEqual(self.read('d.sh'), "#!/bin/bash\n# | Copyright Issabel Foundation |\n\n# | tlania table version 2 |\n")

    def test_migration_reader_lines_kept(self):
        src = ("#!/bin/bash\n"
               "    sed -i -e s/freepbx_settings/issabelpbx_settings/g $DATADIR/backup/mysqldb_asterisk/asterisk.sql\n"
               "    sed -i -e s/freepbx_log/issabelpbx_log/g $DATADIR/backup/mysqldb_asterisk/asterisk.sql\n"
               "    if grep -qE 'id=\"elastix\" ver=\"4|id=\"issabelpbx\" ver=\"2.11' $DATADIR/backup/versions.xml\n"
               "    TABLES=$(grep \"^LOCK TABLES\" $MYSQLFILE | grep -v 'TABLES `issabelpbx_settings' | xargs)\n")
        self.write('setup/usr/sbin/issabel_migration.sh', src + 'echo issabel\n')
        self.commit()
        self.apply()
        self.assertEqual(self.read('setup/usr/sbin/tlania_migration.sh'), src + 'echo tlania\n')

    def test_old_repository_names_kept(self):
        src = "repos (`Issabel.repo`, `Issabel5.repo`) and issabel-cinco-beta, [issabel-cinco]\n"  # README.md: documentación
        self.write('README.md', src)
        self.commit()
        self.apply()
        self.assertEqual(self.read('README.md'), src)

    def test_only_legacy_build_trees_kept_build_50_is_live(self):
        self.write('issabelPBX.spec', 'cp build/5.0/files/issabelpbx.logrotate %{buildroot}/etc/logrotate.d/\n')
        self.write('build/5.0/files/issabelpbx.logrotate', '/var/log/asterisk/issabelpbx.log {\n')
        self.write('build/4.0/issabel-x.spec', 'Name: issabel-x\n')
        self.commit()
        self.apply()
        self.assertIn('build/5.0/files/tlaniapbx.logrotate', self.read('tlaniaPBX.spec'))
        self.assertEqual(self.read('build/5.0/files/tlaniapbx.logrotate'), '/var/log/asterisk/tlaniapbx.log {\n')
        self.assertEqual(self.read('build/4.0/issabel-x.spec'), 'Name: issabel-x\n')

    def test_old_repo_ids_kept_in_docs_renamed_in_code(self):
        self.write('docs/x.md', 'el repositorio `issabel-cinco-beta`\n')
        self.write('priv/betachannel', "<?php\ndefine('BETA_REPO', 'issabel-cinco-beta');\n")
        self.commit()
        self.apply()
        self.assertEqual(self.read('docs/x.md'), 'el repositorio `issabel-cinco-beta`\n')
        self.assertIn("'tlania-cinco-beta'", self.read('priv/betachannel'))

    def test_vendor_and_publisher_become_tlania(self):
        self.write('x.spec', "# Copyright Issabel Foundation\nName: issabel-x\nVendor: Issabel Foundation\n")
        self.write('module.xml', "<module>\n<publisher>Issabel Foundation</publisher>\n"
                                 "<info>Credits: Issabel Foundation</info>\n</module>\n")
        self.commit()
        self.apply()
        self.assertEqual(self.read('x.spec'), "# Copyright Issabel Foundation\nName: tlania-x\nVendor: Tlania\n")
        self.assertEqual(self.read('module.xml'), "<module>\n<publisher>Tlania</publisher>\n"
                                                  "<info>Credits: Issabel Foundation</info>\n</module>\n")


class Names(RepoCase):
    def test_file_and_dir_rename_deepest_first(self):
        self.write('setup/usr/share/issabel/issabel-helper/issabel.conf', 'k=issabel\n')
        self.write('setup/usr/share/issabel/other.txt', 'plain\n')
        self.commit()
        rep = self.apply()
        self.assertTrue(os.path.isfile(os.path.join(self.repo, 'setup/usr/share/tlania/tlania-helper/tlania.conf')))
        self.assertTrue(os.path.isfile(os.path.join(self.repo, 'setup/usr/share/tlania/other.txt')))
        self.assertFalse(os.path.exists(os.path.join(self.repo, 'setup/usr/share/issabel')))
        status = git(self.repo, 'status', '--porcelain').decode()
        self.assertIn('R  setup/usr/share/issabel/other.txt -> setup/usr/share/tlania/other.txt', status)
        self.assertEqual(rep['repos'][0]['renames'], 2)

    def test_spec_files_path_consistency(self):
        self.write('issabel-a.spec', "Name: issabel-a\n%install\ncp -a setup/usr/share/issabel %{buildroot}/usr/share/\n"
                                     "%files\n/usr/share/issabel/x.php\n%config /etc/issabel.conf\n")
        self.write('setup/usr/share/issabel/x.php', '<?php\n')
        self.write('setup/etc/issabel.conf', 'a=1\n')
        self.commit()
        self.apply()
        spec = self.read('tlania-a.spec')
        self.assertIn('%files\n/usr/share/tlania/x.php\n%config /etc/tlania.conf\n', spec)
        self.assertTrue(os.path.exists(os.path.join(self.repo, 'setup/usr/share/tlania/x.php')))
        self.assertTrue(os.path.exists(os.path.join(self.repo, 'setup/etc/tlania.conf')))

    def test_spec_files_conflict_refuses_apply(self):
        self.write('a.spec', "Name: a\n%files\n/usr/share/issabel/x.php\n")
        self.write('setup/usr/share/issabel/x.php', '<?php\n')
        self.commit()
        keep = self.fixture_keep(r'line (?i)/usr/share/issabel/x\.php in=a.spec  # test: keeps a %files path')
        rep = self.dry(keep=keep)
        self.assertTrue(rep['errors'])
        p = self.apply(keep=keep, expect=1)
        self.assertIn('refus', p.stderr.lower())
        self.assertTrue(os.path.exists(os.path.join(self.repo, 'setup/usr/share/issabel/x.php')))

    def test_kept_file_keeps_only_its_own_name(self):
        # R3: una entrada de keep de tipo `file` (aquí **/LICENSE*) conserva el nombre y el contenido del archivo, no sus directorios padre
        self.write('issabel-x/LICENSE', 'Copyright Issabel Foundation; issabel\n')
        self.write('issabel-x/a.txt', 'issabel\n')
        self.write('issabel-x.spec', "Name: issabel-x\n%files\n/usr/share/doc/issabel-x/LICENSE\n"
                                     "/usr/share/doc/issabel-x/a.txt\n")
        self.commit()
        rep = self.dry()
        self.assertEqual(rep['errors'], [])
        self.assertEqual(rep['unclassified_hits'], 0)
        self.apply()
        self.assertEqual(self.read('tlania-x/LICENSE'), 'Copyright Issabel Foundation; issabel\n')
        self.assertEqual(self.read('tlania-x/a.txt'), 'tlania\n')
        self.assertFalse(os.path.exists(os.path.join(self.repo, 'issabel-x')))
        self.assertIn('/usr/share/doc/tlania-x/LICENSE\n', self.read('tlania-x.spec'))

    def test_tree_keep_keeps_directory_names(self):
        # una entrada de árbol (dir/**) sigue conservando el directorio que nombra
        self.write('tests/no_issabel/keep.txt', 'issabel\n')
        self.commit()
        rep = self.apply()
        self.assertTrue(os.path.isfile(os.path.join(self.repo, 'tests/no_issabel/keep.txt')))
        self.assertEqual(rep['repos'][0]['renames'], 0)

    def test_symlink_target_renamed(self):
        self.write('setup/usr/share/issabel/tool', '#!/bin/sh\n', mode=0o755)
        os.makedirs(os.path.join(self.repo, 'setup/usr/bin'))
        os.symlink('../share/issabel/tool', os.path.join(self.repo, 'setup/usr/bin/issabel-tool'))
        self.commit()
        self.apply()
        link = os.path.join(self.repo, 'setup/usr/bin/tlania-tool')
        self.assertTrue(os.path.islink(link))
        self.assertEqual(os.readlink(link), '../share/tlania/tool')
        self.assertTrue(os.path.isfile(link))

    def test_file_mode_preserved(self):
        self.write('setup/usr/bin/issabel-run', '#!/bin/sh\necho issabel\n', mode=0o755)
        self.write('conf/issabel.ini', 'issabel=1\n', mode=0o640)
        self.commit()
        self.apply()
        m1 = os.stat(os.path.join(self.repo, 'setup/usr/bin/tlania-run')).st_mode
        m2 = os.stat(os.path.join(self.repo, 'conf/tlania.ini')).st_mode
        self.assertEqual(stat.S_IMODE(m1), 0o755)
        self.assertEqual(stat.S_IMODE(m2), 0o640)
        self.assertEqual(self.read('setup/usr/bin/tlania-run'), '#!/bin/sh\necho tlania\n')


class Workflow(RepoCase):
    def test_idempotent_second_run_zero_changes(self):
        self.write('setup/usr/share/issabel/a.php', "<?php\n$x='IssabelPBX';\n")
        self.write('x.spec', "Name: issabel-x\nProvides: issabel-x\n")
        self.commit()
        first = self.apply()
        self.assertGreater(first['repos'][0]['changes'], 0)
        self.commit()
        second = self.apply()
        self.assertEqual(second['repos'][0]['changes'], 0)
        self.assertEqual(git(self.repo, 'status', '--porcelain'), b'')

    def test_refuses_dirty_tree(self):
        self.write('a.txt', 'issabel\n')
        self.commit()
        self.write('a.txt', 'issabel changed\n')
        p = self.run_tool('--apply', expect=2)
        self.assertIn('dirty', p.stderr)
        self.assertEqual(self.read('a.txt'), 'issabel changed\n')
        self.write('a.txt', 'issabel\n')
        self.write('new-untracked.txt', 'x\n')
        self.run_tool('--apply', expect=2)

    def test_dry_run_report_and_unclassified_block_apply(self):
        self.write('a.php', "<?php\n// Copyright Issabel\n$a='issabel';\n$b='iSsAbEl';\n$c='Issabel5-new';\n")
        self.write('setup/issabel.conf', 'x\n')
        self.commit()
        rep = self.dry()
        self.assertEqual(self.read('a.php').count('issabel'), 1)          # la simulación no cambia nada
        self.assertEqual(rep['renames'], 1)
        self.assertEqual(rep['unclassified_hits'], 2)
        unc = ' '.join(u['text'] for u in rep['unclassified'])
        self.assertIn('iSsAbEl', unc)
        self.assertIn('Issabel5', unc)
        self.assertGreaterEqual(rep['allowlisted_hits'], 1)
        self.assertEqual(rep['hits_by_class'].get('php'), 4)
        p = self.apply(expect=1)
        self.assertIn('unclassified', p.stderr)
        self.assertTrue(os.path.exists(os.path.join(self.repo, 'setup/issabel.conf')))

    def test_apply_writes_report(self):
        self.write('a.txt', 'issabel\n')
        self.commit()
        rep = self.apply()
        self.assertEqual(rep['tool'], 'tlania-rename')
        self.assertRegex(rep['version'], r'^\d+\.\d+\.\d+$')
        self.assertEqual(len(rep['map_sha256']), 64)
        self.assertEqual(len(rep['keep_sha256']), 64)
        r = rep['repos'][0]
        for key in ('renames', 'changes', 'renamed_hits', 'allowlisted_hits', 'unclassified_hits', 'hits_by_class'):
            self.assertIn(key, r)
        self.assertEqual(r['renamed_hits'], 1)
        # la ubicación por omisión del reporte está dentro de .git, nunca en el árbol
        self.write('b.txt', 'issabel\n')
        self.commit()
        self.run_tool('--apply', expect=0)
        self.assertTrue(os.path.isfile(os.path.join(self.repo, '.git', 'rename-report.json')))

    def test_check_mode_counts_every_non_kept_hit(self):
        self.write('a.php', "<?php\n// Copyright Issabel Foundation\n$x='issabel';\n")
        self.write('issabel-b.sh', 'echo hi\n')
        self.commit()
        p = self.run_tool('--check', expect=1)
        self.assertIn('2 issabel hit', p.stdout)
        self.apply()
        self.commit()
        self.run_tool('--check', expect=0)


class RealRules(unittest.TestCase):
    def test_real_map_and_keep_load(self):
        p = subprocess.run([sys.executable, '-I', TOOL, '--map', MAP, '--keep', KEEP, '--validate'],
                           capture_output=True, text=True)
        self.assertEqual(p.returncode, 0, p.stdout + p.stderr)

    def test_keep_entry_without_reason_rejected(self):
        with tempfile.TemporaryDirectory() as d:
            bad = os.path.join(d, 'keep.txt')
            with open(bad, 'w') as fh:
                fh.write('file LICENSE\n')
            p = subprocess.run([sys.executable, '-I', TOOL, '--map', MAP, '--keep', bad, '--validate'],
                               capture_output=True, text=True)
            self.assertEqual(p.returncode, 2)
            self.assertIn('reason', p.stderr)

    def test_gate_copies_in_sync(self):
        for src, dst in ((KEEP, 'keep.txt'), (TOOL, 'no_issabel_check.py')):
            with open(src, 'rb') as a, open(os.path.join(GATE_DIR, dst), 'rb') as b:
                self.assertEqual(a.read(), b.read(), f'gate/{dst} is stale: run tlania-rename --export-gate rename/gate')


class Gate(RepoCase):
    def test_source_gate_red_then_green(self):
        self.write('a.php', "<?php\n$x='issabel';\n")
        self.write('LICENSE', 'Issabel Foundation\n')
        self.commit()
        gate = os.path.join(GATE_DIR, 'no_issabel_test.sh')
        p = subprocess.run(['bash', gate, self.repo], capture_output=True, text=True, env=GIT_ENV)
        self.assertEqual(p.returncode, 1, p.stdout + p.stderr)
        self.assertIn('1 issabel hit', p.stdout)
        self.apply()
        self.commit()
        p = subprocess.run(['bash', gate, self.repo], capture_output=True, text=True, env=GIT_ENV)
        self.assertEqual(p.returncode, 0, p.stdout + p.stderr)


RPM_GATE = os.path.join(GATE_DIR, 'no_issabel_rpm.sh')
CLEAN_PKG = {
    'name': 'tlania-framework\n',
    'files': '/usr/bin/tlania-migrate-from-issabel\n/usr/share/doc/tlania-migrate-from-issabel/README\n'
             '/usr/share/tlania/x.php\n',
    'scripts': 'postinstall scriptlet (using /bin/sh):\n/usr/bin/tlania-migrate-from-issabel --check || :\n',
    'requires': 'php-cli\ntlania-firstboot >= 5.0\n',
    'provides': 'tlania-framework = 5.0.0-27\nissabel-framework = 5.0.0-27\nissabelPBX = 2.11\n'
                'issabel-framework < 5.0.0-27\nelastix-framework\n',
    'header': 'Tlania framework, based on Issabel\nBasada en Issabel (Issabel Foundation)\n'
              'https://github.com/IssabelFoundation/framework\nhttps://www.issabel.org/\n',
}


class RpmGate(unittest.TestCase):
    """Compuerta de paquetes en modo fixture: salida de consulta de rpm capturada, sin necesitar rpm."""

    def setUp(self):
        self.tmp = tempfile.mkdtemp(prefix='tlania-rpm-gate-test.')

    def tearDown(self):
        shutil.rmtree(self.tmp, ignore_errors=True)

    def pkg(self, dirname, **over):
        d = os.path.join(self.tmp, dirname)
        os.mkdir(d)
        for k, v in dict(CLEAN_PKG, **over).items():
            if v is not None:
                with open(os.path.join(d, k), 'w') as fh:
                    fh.write(v)
        return d

    def gate(self, *args):
        return subprocess.run(['bash', RPM_GATE, *args], capture_output=True, text=True)

    def test_clean_package_passes(self):
        # permitidos: Obsoletes/Provides de paquetes antiguos, la ruta y el scriptlet de la herramienta de migración, créditos y hosts del encabezado conservados
        p = self.gate('--fixture', self.pkg('clean'))
        self.assertEqual(p.returncode, 0, p.stdout + p.stderr)
        self.assertIn('0 issabel hit(s) in 1 package(s)', p.stdout)

    def test_leftover_path_fails(self):
        p = self.gate('--fixture', self.pkg('clean'),
                      self.pkg('bad', files=CLEAN_PKG['files'] + '/usr/share/issabel/y.php\n'))
        self.assertEqual(p.returncode, 1, p.stdout + p.stderr)
        self.assertIn('[files] /usr/share/issabel/y.php', p.stdout)
        self.assertIn('1 issabel hit(s) in 2 package(s)', p.stdout)

    def test_tool_name_does_not_exempt_the_rest_of_the_line(self):
        # R1-001: solo el token del nombre de la herramienta está exento, no toda la línea
        p = self.gate('--fixture', self.pkg('bad',
                      files=CLEAN_PKG['files'] + '/usr/share/issabel/tlania-migrate-from-issabel\n',
                      scripts='/usr/bin/tlania-migrate-from-issabel /etc/issabel.conf\n'))
        self.assertEqual(p.returncode, 1, p.stdout + p.stderr)
        self.assertIn('[files] /usr/share/issabel/tlania-migrate-from-issabel', p.stdout)
        self.assertIn('[scripts] /usr/bin/tlania-migrate-from-issabel /etc/issabel.conf', p.stdout)
        self.assertIn('2 issabel hit(s)', p.stdout)

    def test_old_rbl_upgrade_reader_and_meet_host_pass(self):
        # packetbl %post desactiva la RBL antigua en los sistemas actualizados;
        # tlania-extras describe el host de Meet de terceros
        p = self.gate('--fixture', self.pkg('ok',
                      scripts="sed -i 's/^\\(.*rbl\\.issabel\\.guru.*\\)$/# Issabel RBL, off (Tlania) \\1/' /etc/packetbl.conf\n",
                      header=CLEAN_PKG['header'] + 'Video rooms on the https://issabel.video service\n'))
        self.assertEqual(p.returncode, 0, p.stdout + p.stderr)

    def test_other_issabel_text_in_scripts_still_fails(self):
        p = self.gate('--fixture', self.pkg('bad', scripts='rm -f /etc/issabel.conf  # Issabel RBL\n'))
        self.assertEqual(p.returncode, 1, p.stdout + p.stderr)

    def test_other_sections_fail(self):
        p = self.gate('--fixture', self.pkg('bad', name='issabel-x\n', requires='issabel-firstboot\n',
                                            provides=CLEAN_PKG['provides'] + 'config(issabel.conf)\n',
                                            header=CLEAN_PKG['header'] + 'The Issabel GUI\n'))
        self.assertEqual(p.returncode, 1, p.stdout + p.stderr)
        for sec in ('name', 'requires', 'provides', 'header'):
            self.assertIn(f'[{sec}]', p.stdout)
        self.assertIn('4 issabel hit(s)', p.stdout)

    def test_usage_and_missing_input_exit_2(self):
        self.assertEqual(self.gate().returncode, 2)
        self.assertEqual(self.gate('--fixture').returncode, 2)
        self.assertEqual(self.gate('--fixture', os.path.join(self.tmp, 'nope')).returncode, 2)
        p = self.gate('--fixture', self.pkg('partial', scripts=None))
        self.assertEqual(p.returncode, 2, p.stdout + p.stderr)
        self.assertIn('scripts', p.stderr)

    @unittest.skipUnless(shutil.which('rpm') and shutil.which('rpmbuild'), 'needs rpm and rpmbuild')
    def test_live_rpms(self):
        top = os.path.join(self.tmp, 'rpmbuild')
        rpms = []
        for name, files in (('tlania-ok', '/usr/bin/tlania-migrate-from-issabel'),
                            ('tlania-bad', '/usr/share/issabel/y.php')):
            spec = os.path.join(self.tmp, name + '.spec')
            with open(spec, 'w') as fh:
                fh.write(f'Name: {name}\nVersion: 1\nRelease: 1\nSummary: test, based on Issabel\nLicense: GPLv2\n'
                         f'BuildArch: noarch\nObsoletes: issabel-x < 2\nProvides: issabel-x = 1\n'
                         f'%description\ntest\n%install\nmkdir -p %{{buildroot}}{os.path.dirname(files)}\n'
                         f'touch %{{buildroot}}{files}\n%files\n{files}\n')
            subprocess.run(['rpmbuild', '-bb', '--define', f'_topdir {top}', spec], check=True, capture_output=True)
            rpms.append(os.path.join(top, 'RPMS', 'noarch', f'{name}-1-1.noarch.rpm'))
        self.assertEqual(self.gate(rpms[0]).returncode, 0)
        p = self.gate(*rpms)
        self.assertEqual(p.returncode, 1, p.stdout + p.stderr)
        self.assertIn('[files] /usr/share/issabel/y.php', p.stdout)
        cap = os.path.join(self.tmp, 'cap')
        self.assertEqual(self.gate('--capture', rpms[1], cap).returncode, 0)
        self.assertEqual(self.gate('--fixture', cap).returncode, 1)


if __name__ == '__main__':
    unittest.main()
