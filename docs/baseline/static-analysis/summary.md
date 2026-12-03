# Línea base del análisis estático (antes del renombre)

Tomada el 2026-11-21 sobre los 19 repositorios de componentes en su `main` HEAD (`raw/heads.txt`), como línea base previa al renombre con la que se compara después. Cada repositorio se copió con `git archive HEAD` a un directorio temporal fuera de todos los repositorios; los scripts que produjeron todo lo de aquí están en `scripts/` (`prep.sh`, copia y listas de archivos; `in-container.sh`, php -l y ShellCheck; `aggregate.py`, conteos).

## Herramientas y alcance

| Verificación | Cómo | Alcance |
|---|---|---|
| `php -l` 8.3 | `almalinux:10`, `php-cli` de AppStream = PHP 8.3.36, `php -n -l` por archivo | cada `*.php` versionado |
| `php -l` 8.5 | `almalinux:10` + Remi `php:remi-8.5` = PHP 8.5.13 | los mismos archivos |
| PHPCompatibility | `PBX/tools/phpcs` (PHPCompatibility 10.0.0-alpha2), `--standard=phpcs.xml --report=summary`, testVersion 8.3-8.4 (el xml) y `--runtime-set testVersion 8.3-8.5` | copia completa del repositorio, con las exclusiones del xml (`build/2.5`, `build/4.0`, `vendor`, `libs/smarty`, `libs/tcpdf`) |
| ShellCheck | 0.10.0 de EPEL 10, `-f json1 -S style` | los `*.sh` versionados y los archivos cuyo shebang es `sh`/`bash` |
| gitleaks | 8.30.1, `gitleaks git <repo> --config <repo>/.gitleaks.toml --redact` | historial completo de git de cada repositorio |
| PHPStan | **no se ejecutó**: no está instalado en la máquina ni en las imágenes, y los paquetes de composer no se instalan globalmente para esta tarea | — |

Se excluyen de `php -l` y de ShellCheck: `build/` (árboles de specs heredados) y el código de terceros incluido (`vendor/`, `node_modules/`, `pear/`, `tcpdf/`, `smarty/`, `phpqrcode/`). Conteos de archivos: `raw/file-counts.txt`.

## Resultados

Columnas: archivos PHP revisados; errores de php -l (8.3, 8.5); errores / advertencias de PHPCompatibility para 8.3-8.4 y 8.3-8.5; archivos de shell; hallazgos de ShellCheck por severidad; código de salida de gitleaks (0 = sin fugas).

| Repositorio | HEAD | PHP | lint 8.3 | lint 8.5 | PHPCompat 8.3-8.4 E / A | PHPCompat 8.3-8.5 E / A | sh | SC error | SC warning | SC info | SC style | gitleaks |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| tlania-framework | `25b4a85c7` | 168 | 0 | 0 | 31 / 22 | 31 / 32 | 18 | 2 | 21 | 64 | 37 | 0 |
| tlania-firstboot | `7d85b565a` | 1 | 0 | 0 | 0 / 0 | 0 / 0 | 8 | 0 | 5 | 81 | 3 | 0 |
| tlania-config_helpers | `15f000fba` | 0 | 0 | 0 | 0 / 0 (sin PHP) | 0 / 0 | 5 | 2 | 4 | 24 | 1 | 0 |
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
| tlania-geoip | `f6ac3df51` | 0 | 0 | 0 | 0 / 0 (sin PHP) | 0 / 0 | 9 | 0 | 5 | 11 | 3 | 0 |
| tlania-packetbl | `f4cc1618e` | 0 | 0 | 0 | 0 / 0 (sin PHP) | 0 / 0 | 10 | 1 | 284 | 436 | 243 | 0 |
| tlania-portknock | `a94f07c8d` | 0 | 0 | 0 | 0 / 0 (sin PHP) | 0 / 0 | 4 | 0 | 0 | 7 | 0 | 0 |
| tlania-prosody-auth | `fc3efc563` | 1 | 0 | 0 | 0 / 0 | 0 / 0 | 3 | 0 | 0 | 5 | 0 | 0 |
| tlania-control-panel | `5f7a91de4` | 20 | 0 | 0 | 0 / 0 | 0 / 0 | 4 | 0 | 1 | 9 | 0 | 0 |
| **total** | | 1137 | 0 | 0 | 32 / 47 | 32 / 65 | 151 | 14 | 575 | 1632 | 317 | 0 en todos |

En bruto: `raw/php-lint/` (conteos, versiones, salida de errores: vacía), `raw/phpcompat/<repo>-8.3-8.4.summary.txt`, `<repo>-8.3-8.5.summary.txt` y los informes JSON (`-84.json`, `-85.json`, cada mensaje con su línea), `raw/shellcheck/<repo>.json` (json1, cada comentario), `raw/gitleaks/` (códigos de salida e informes redactados: todos vacíos). "(sin PHP)": phpcs sale con 16, "No files were checked".
Casi todos los números de ShellCheck de tlania-packetbl vienen de `configure` (salida de GNU Autoconf, no código escrito a mano).
Pasar de 8.3-8.4 a 8.3-8.5 solo agrega advertencias (obsolescencias de 8.5), ningún error.

## Cada hallazgo de nivel ERROR, con su nota

php -l: **0 errores** en 8.3 y en 8.5 (1137 archivos cada uno).

### PHPCompatibility (los mismos 32 errores en 8.3-8.4 y en 8.3-8.5)

| # | Repositorio | Hallazgo | Nota |
|---|---|---|---|
| P1 | tlania-framework | `additionals/usr/share/pear/DB/sqlite3.php` líneas 73, 91, 110, 132, 134, 249, 266, 280, 346: `RemovedExtensions.sqliteRemoved` (9) | Falso positivo para el producto: es el controlador sqlite3 de PEAR DB incluido, que la spec no distribuye (su línea de instalación está comentada, `issabel-framework.spec:160`, `%files` :482). Archivo muerto; seguimiento F1. |
| P2 | tlania-framework | `framework/html/pbxapi/lib/base.php:408, 418, 1478`, `lib/test.php:71`, `lib/web.php:442, 534`, `lib/web/pingback.php:46`, `lib/db/sql.php:415, 511`, `lib/db/sql/mapper.php:266`: `ForbiddenBreakContinueOutsideLoop.FatalError` (10) | Falso positivo: es el Fat-Free Framework incluido; un `break` fuera de un bucle es un error fatal en tiempo de compilación y `php -l` 8.3 y 8.5 compilan estos archivos sin error. La regla interpreta mal los `if/else` sin llaves dentro de bucles. |
| P3 | tlania-framework | `pbxapi/lib/base.php:1100` `money_formatDeprecatedRemoved` | Falso positivo: está protegido por `function_exists('money_format') && version_compare(PHP_VERSION,'7.4.0')<0`. |
| P4 | tlania-framework | `pbxapi/lib/base.php:2468, 2469` `magic_quotes_gpc`, `register_globals` eliminados | Falso positivo: `@ini_set(...,0)` sobre directivas eliminadas no hace nada y no avisa. |
| P5 | tlania-framework | `pbxapi/lib/web/pingback.php:85, 120, 143, 147, 150, 153, 156` `xmlrpc_*Removed` (7) | Inalcanzable: es el complemento opcional `Web\Pingback` de Fat-Free, que nada usa en pbxapi (sin referencias fuera del archivo); ext-xmlrpc es PECL desde PHP 8.0. Seguimiento F2 (quitar el complemento sin uso). |
| P6 | tlania-framework | `pbxapi/lib/db/sql.php:550`, `pbxapi/index.php:52` `NewClasses.pdo_mysqlFound` (2) | Falso positivo: `\Pdo\Mysql` solo se usa tras `version_compare(PHP_VERSION,'8.5.0')<0 ... else` y `class_exists('Pdo\Mysql')` (la corrección de la obsolescencia de PHP 8.5). |
| P7 | tlaniaPBX | `framework/amp_conf/htdocs/admin/libraries/pear/PEAR.php:909` `ArgumentFunctionsReportCurrentValue.Changed` | Falso positivo: es PEAR 1.10.18 incluido (código del origen); es informativo sobre la semántica de `func_get_args()` desde PHP 7.0, sin cambio de comportamiento en 8.x. |

### ShellCheck (14 comentarios de nivel error)

| # | Repositorio | Hallazgo | Nota |
|---|---|---|---|
| S1 | tlania-framework | `additionals/usr/local/sbin/motd.sh:52` SC1087 `[ "$IPADDR[@]" = "" ]` | **Defecto real**: se expande a `$IPADDR` seguido del texto `[@]`, que nunca está vacío, así que el mensaje de "sin IP / DHCP" nunca se muestra. Seguimiento F3. |
| S2 | tlania-framework | `motd.sh:56` SC2068 `${IPADDR[@]}` sin comillas | Falso positivo: la división en palabras es intencional (`echo ... \| tr " " "\n"`, una IP por línea). |
| S3 | tlania-config_helpers | `issabel-change-sip:52`, `issabel-change-language:185` SC1102 `$((dialog ...` (2) | Funciona en bash (vuelve a interpretar como sustitución de comando de un subshell una aritmética `$((` fallida) pero es frágil; seguimiento F4 (`$( (dialog ...`). |
| S4 | tlaniaPBX | `tests/real-server/lib.sh:1` SC2148 sin shebang | Falso positivo: es una biblioteca que carga `vm.sh` (bash); solo de pruebas. |
| S5 | tlaniaPBX | `tests/real-server/11_services.sh:392`, `09_cleanup.sh:46, 48` SC1087 (3) | Falso positivo: `$TRUNK[^{}]`, `$PHONE_EXT[/ ]` son un escalar seguido de una expresión de corchetes de regex, como se pretende; solo de pruebas. |
| S6 | tlania-system | `setup/usr/sbin/issabel_migration_fpbx.sh:121, 388`, `issabel_migration.sh:149, 166, 323` SC2045 `for i in $(ls ...)` (5) | **Real, bajo**: falla con nombres de archivo con espacios (nombres de respaldos y configuraciones en el directorio de datos de la migración, normalmente sin espacios). Seguimiento F5 (globs). El código de migración está en la lista de excepciones del renombre, y la corrección conserva su comportamiento. |
| S7 | tlania-packetbl | `configure:24` SC2142 alias con parámetros posicionales | Falso positivo: lo genera GNU Autoconf (bloque de compatibilidad con zsh), no es código escrito a mano. |

gitleaks: salida 0 y 0 hallazgos en los 19 repositorios. PHPStan: no se ejecutó (véase Herramientas).

## Seguimientos (se registran aquí; ninguno bloquea el renombre)

- F1 tlania-framework: borrar `additionals/usr/share/pear/DB/sqlite3.php`, que no se distribuye (o mantenerlo excluido en la configuración de phpcs), para que la línea base no tenga ruido de código incluido.
- F2 tlania-framework: quitar `pbxapi/lib/web/pingback.php` de Fat-Free, que no se usa (necesita ext-xmlrpc, que salió del núcleo de PHP en 8.0).
- F3 tlania-framework: en `motd.sh:52` probar `${#IPADDR[@]} -eq 0` para que pueda aparecer el mensaje de "sin IP".
- F4 tlania-config_helpers: `$( (dialog` en `issabel-change-sip:52` y `issabel-change-language:185`.
- F5 tlania-system: reemplazar `for i in $(ls …)` por globs en `issabel_migration.sh` y `issabel_migration_fpbx.sh`.
- F6 línea base de PHPStan: agregar PHPStan a `tlania-distro/tools/` (composer local del proyecto, como phpcs) y tomar su línea base antes de comparar contra esta.
