# Static analysis baseline (pre-rename, T4.10)

Taken 2026-11-21 on the 19 component repos at their `main` HEAD (`raw/heads.txt`), as the pre-rename
baseline T6.9 compares against. Each repo was snapshotted with `git archive HEAD` into a scratch
directory outside every repo; the scripts that produced everything here are in `scripts/`
(`prep.sh` snapshot and file lists, `in-container.sh` php -l and ShellCheck, `aggregate.py` counts).

## Tools and scope

| Check | How | Scope |
|---|---|---|
| `php -l` 8.3 | `almalinux:10`, AppStream `php-cli` = PHP 8.3.36, `php -n -l` per file | every tracked `*.php` |
| `php -l` 8.5 | `almalinux:10` + Remi `php:remi-8.5` = PHP 8.5.13 | same files |
| PHPCompatibility | `PBX/tools/phpcs` (PHPCompatibility 10.0.0-alpha2), `--standard=phpcs.xml --report=summary`, testVersion 8.3-8.4 (the xml) and `--runtime-set testVersion 8.3-8.5` | whole repo snapshot, the xml's excludes (`build/2.5`, `build/4.0`, `vendor`, `libs/smarty`, `libs/tcpdf`) |
| ShellCheck | 0.10.0 from EPEL 10, `-f json1 -S style` | tracked `*.sh` and files whose shebang is `sh`/`bash` |
| gitleaks | 8.30.1, `gitleaks git <repo> --config <repo>/.gitleaks.toml --redact` | full git history of each repo |
| PHPStan | **not run**: not installed on the machine nor in the images, and composer packages are not installed globally for this task | — |

Excluded from `php -l` and ShellCheck: `build/` (legacy spec trees) and vendored third-party code
(`vendor/`, `node_modules/`, `pear/`, `tcpdf/`, `smarty/`, `phpqrcode/`). File counts: `raw/file-counts.txt`.

## Results

Columns: PHP files linted; php -l errors (8.3, 8.5); PHPCompatibility errors / warnings for 8.3-8.4
and 8.3-8.5; shell files; ShellCheck findings by severity; gitleaks exit code (0 = no leak).

| Repo | HEAD | PHP | lint 8.3 | lint 8.5 | PHPCompat 8.3-8.4 E / W | PHPCompat 8.3-8.5 E / W | sh | SC error | SC warning | SC info | SC style | gitleaks |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| tlania-framework | `25b4a85c7` | 168 | 0 | 0 | 31 / 22 | 31 / 32 | 18 | 2 | 21 | 64 | 37 | 0 |
| tlania-firstboot | `7d85b565a` | 1 | 0 | 0 | 0 / 0 | 0 / 0 | 8 | 0 | 5 | 81 | 3 | 0 |
| tlania-config_helpers | `15f000fba` | 0 | 0 | 0 | 0 / 0 (no PHP) | 0 / 0 | 5 | 2 | 4 | 24 | 1 | 0 |
| tlaniaPBX | `f07905d75` | 610 | 0 | 0 | 1 / 20 | 1 / 22 | 44 | 4 | 190 | 738 | 29 | 0 |
| tlania-pbx | `9f6c63490` | 41 | 0 | 0 | 0 / 5 | 0 / 11 | 4 | 0 | 0 | 4 | 0 | 0 |
| tlania-system | `f11038102` | 68 | 0 | 0 | 0 / 0 | 0 / 0 | 8 | 5 | 48 | 148 | 0 | 0 |
| tlania-security | `9acd148df` | 64 | 0 | 0 | 0 / 0 | 0 / 0 | 5 | 0 | 1 | 7 | 1 | 0 |
| tlania-email_admin | `836686830` | 52 | 0 | 0 | 0 / 0 | 0 / 0 | 8 | 0 | 1 | 23 | 0 | 0 |
| tlania-reports | `212e7fd91` | 49 | 0 | 0 | 0 / 0 | 0 / 0 | 3 | 0 | 1 | 9 | 0 | 0 |
| tlania-agenda | `ffa5781cc` | 21 | 0 | 0 | 0 / 0 | 0 / 0 | 3 | 0 | 3 | 8 | 0 | 0 |
| tlania-endpointconfig2 | `f87322708` | 23 | 0 | 0 | 0 / 0 | 0 / 0 | 3 | 0 | 3 | 11 | 0 | 0 |
| tlania-my_extension | `75c63454f` | 9 | 0 | 0 | 0 / 0 | 0 / 0 | 3 | 0 | 1 | 9 | 0 | 0 |
| tlania-extras | `3d73adef1` | 6 | 0 | 0 | 0 / 0 | 0 / 0 | 3 | 0 | 1 | 7 | 0 | 0 |
| tlania-storage | `92373ec35` | 4 | 0 | 0 | 0 / 0 | 0 / 0 | 6 | 0 | 6 | 31 | 0 | 0 |
| tlania-geoip | `f6ac3df51` | 0 | 0 | 0 | 0 / 0 (no PHP) | 0 / 0 | 9 | 0 | 5 | 11 | 3 | 0 |
| tlania-packetbl | `f4cc1618e` | 0 | 0 | 0 | 0 / 0 (no PHP) | 0 / 0 | 10 | 1 | 284 | 436 | 243 | 0 |
| tlania-portknock | `a94f07c8d` | 0 | 0 | 0 | 0 / 0 (no PHP) | 0 / 0 | 4 | 0 | 0 | 7 | 0 | 0 |
| tlania-prosody-auth | `fc3efc563` | 1 | 0 | 0 | 0 / 0 | 0 / 0 | 3 | 0 | 0 | 5 | 0 | 0 |
| tlania-control-panel | `5f7a91de4` | 20 | 0 | 0 | 0 / 0 | 0 / 0 | 4 | 0 | 1 | 9 | 0 | 0 |
| **total** | | 1137 | 0 | 0 | 32 / 47 | 32 / 65 | 151 | 14 | 575 | 1632 | 317 | 0 in all |

Raw: `raw/php-lint/` (counts, versions, error output: empty), `raw/phpcompat/<repo>-8.3-8.4.summary.txt`,
`<repo>-8.3-8.5.summary.txt` and the JSON reports (`-84.json`, `-85.json`, every message with line),
`raw/shellcheck/<repo>.json` (json1, every comment), `raw/gitleaks/` (exit codes and redacted reports:
all empty). "(no PHP)": phpcs exits 16, "No files were checked".
tlania-packetbl's ShellCheck numbers come almost all from `configure` (GNU Autoconf output, not hand code).
Moving from 8.3-8.4 to 8.3-8.5 adds only warnings (deprecations in 8.5), no error.

## Every ERROR-level finding, with its note

php -l: **0 errors** in 8.3 and in 8.5 (1137 files each).

### PHPCompatibility (the same 32 errors in 8.3-8.4 and 8.3-8.5)

| # | Repo | Finding | Note |
|---|---|---|---|
| P1 | tlania-framework | `additionals/usr/share/pear/DB/sqlite3.php` lines 73, 91, 110, 132, 134, 249, 266, 280, 346: `RemovedExtensions.sqliteRemoved` (9) | False positive for the product: vendored PEAR DB sqlite3 driver that the spec does not ship (its install line is commented out, `issabel-framework.spec:160`, `%files` :482). Dead file; follow-up F1. |
| P2 | tlania-framework | `framework/html/pbxapi/lib/base.php:408, 418, 1478`, `lib/test.php:71`, `lib/web.php:442, 534`, `lib/web/pingback.php:46`, `lib/db/sql.php:415, 511`, `lib/db/sql/mapper.php:266`: `ForbiddenBreakContinueOutsideLoop.FatalError` (10) | False positive: vendored Fat-Free Framework; `break` outside a loop is a compile-time fatal error and `php -l` 8.3 and 8.5 compile these files without error. The sniff misreads brace-less `if/else` inside loops. |
| P3 | tlania-framework | `pbxapi/lib/base.php:1100` `money_formatDeprecatedRemoved` | False positive: guarded by `function_exists('money_format') && version_compare(PHP_VERSION,'7.4.0')<0`. |
| P4 | tlania-framework | `pbxapi/lib/base.php:2468, 2469` `magic_quotes_gpc`, `register_globals` removed | False positive: `@ini_set(...,0)` on removed directives is a silent no-op. |
| P5 | tlania-framework | `pbxapi/lib/web/pingback.php:85, 120, 143, 147, 150, 153, 156` `xmlrpc_*Removed` (7) | Not reachable: F3's optional `Web\Pingback` plugin, used by nothing in pbxapi (no reference outside the file); ext-xmlrpc is PECL since PHP 8.0. Follow-up F2 (drop the unused plugin). |
| P6 | tlania-framework | `pbxapi/lib/db/sql.php:550`, `pbxapi/index.php:52` `NewClasses.pdo_mysqlFound` (2) | False positive: `\Pdo\Mysql` is used only behind `version_compare(PHP_VERSION,'8.5.0')<0 ... else` and `class_exists('Pdo\Mysql')` (the PHP 8.5 deprecation fix). |
| P7 | tlaniaPBX | `framework/amp_conf/htdocs/admin/libraries/pear/PEAR.php:909` `ArgumentFunctionsReportCurrentValue.Changed` | False positive: vendored PEAR 1.10.18 (upstream code); informational about `func_get_args()` semantics since PHP 7.0, no behaviour change on 8.x. |

### ShellCheck (14 error-level comments)

| # | Repo | Finding | Note |
|---|---|---|---|
| S1 | tlania-framework | `additionals/usr/local/sbin/motd.sh:52` SC1087 `[ "$IPADDR[@]" = "" ]` | **Real defect**: expands to `$IPADDR` followed by the text `[@]`, never empty, so the "no IP / DHCP" message is never shown. Follow-up F3. |
| S2 | tlania-framework | `motd.sh:56` SC2068 unquoted `${IPADDR[@]}` | False positive: word splitting is intended (`echo ... | tr " " "\n"` one IP per line). |
| S3 | tlania-config_helpers | `issabel-change-sip:52`, `issabel-change-language:185` SC1102 `$((dialog ...` (2) | Works in bash (it re-parses a failed `$((` arithmetic as a command substitution of a subshell) but fragile; follow-up F4 (`$( (dialog ...`). |
| S4 | tlaniaPBX | `tests/real-server/lib.sh:1` SC2148 no shebang | False positive: a library sourced by `vm.sh` (bash); test-only. |
| S5 | tlaniaPBX | `tests/real-server/11_services.sh:392`, `09_cleanup.sh:46, 48` SC1087 (3) | False positive: `$TRUNK[^{}]`, `$PHONE_EXT[/ ]` are a scalar followed by a regex bracket expression, intended; test-only. |
| S6 | tlania-system | `setup/usr/sbin/issabel_migration_fpbx.sh:121, 388`, `issabel_migration.sh:149, 166, 323` SC2045 `for i in $(ls ...)` (5) | **Real, low**: breaks on file names with spaces (backup/config names under the migration data dir, normally without spaces). Follow-up F5 (globs). Migration code is on the S9 allowlist, the fix keeps its behaviour. |
| S7 | tlania-packetbl | `configure:24` SC2142 alias with positional parameters | False positive: generated by GNU Autoconf (zsh compatibility block), not hand code. |

gitleaks: exit 0 and 0 findings in all 19 repos. PHPStan: not run (see Tools).

## Follow-ups (filed here; none blocks the rename)

- F1 tlania-framework: delete the unshipped `additionals/usr/share/pear/DB/sqlite3.php` (or keep it excluded in the phpcs config) so the baseline has no vendored noise.
- F2 tlania-framework: drop F3's unused `pbxapi/lib/web/pingback.php` (needs ext-xmlrpc, removed from PHP 8.0 core).
- F3 tlania-framework: `motd.sh:52` test `${#IPADDR[@]} -eq 0` so the no-IP message can appear.
- F4 tlania-config_helpers: `$( (dialog` in `issabel-change-sip:52` and `issabel-change-language:185`.
- F5 tlania-system: replace `for i in $(ls …)` with globs in `issabel_migration.sh` and `issabel_migration_fpbx.sh`.
- F6 PHPStan baseline: add PHPStan to `tlania-distro/tools/` (project-local composer, like phpcs) and take its baseline before T6.9.
