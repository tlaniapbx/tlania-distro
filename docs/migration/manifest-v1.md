# Formato de exportación v1 (`manifest.json`)

Contrato de T18.1b (`odd/tasks/tlania-debian13/phase-18-migration.md`): lo escribe `tlania-export` (T18.2) en el sistema antiguo y lo lee `tlania-import` (T18.3); el arnés de T18.5 y la restauración de backupengine (T18.4) usan los mismos nombres de ítem. Lo edita solo el orquestador (invariante 1 de la fase). Los ítems, rutas, propietarios y manejadores vienen de [`path-map.tsv`](path-map.tsv); su descripción, de [`state-inventory.md`](state-inventory.md).

Una exportación es una **entrada no confiable** para la importación (invariante 3): ningún campo de este archivo autoriza a escribir fuera de la ruta de Debian que da el mapa de rutas para el ítem, y el manifiesto nunca contiene un valor secreto.

## 1. Estructura

```
<DIR>/                          directorio 0700 root; cada archivo 0600 root
  manifest.json                 este contrato
  SHA256SUMS                    sha256 de cada archivo de la exportación salvo él mismo
  mariadb/<db>.sql              un volcado por base de datos no del sistema
  sqlite/<nombre>.db            copia .backup de cada /var/www/db/*.db (mismo nombre de archivo)
  astdb/astdb.sqlite3           copia .backup de la astdb (formato "sqlite")
  astdb.txt                     solo con formato "cli-text" (Asterisk sin astdb SQLite)
  astdb/astdb                   solo con formato "berkeley-raw" (Asterisk 1.8)
  files/<item_id>.tar           un tar por ítem de archivos del mapa de rutas (copiar o informar)
  report/packages.txt           paquetes instalados (rpm -qa), ordenados
  report/units-enabled.txt      unidades habilitadas (systemctl list-unit-files --state=enabled)
  report/firewall.txt           nft list ruleset; iptables-save o firewall-cmd --list-all-zones si existen
  report/network.txt            identidad de red: nombre de host, interfaces, direcciones, rutas, DNS
  report/crontabs.txt           crontabs de usuarios y archivos de /etc/cron.d sin paquete
  report/custom-dialplan.txt    hallazgos de be_legacy_dialplan_findings sobre los archivos de datos de /etc/asterisk
  report/etc-asterisk.txt       cada archivo de /etc/asterisk con su clase (generado / datos / defecto)
  report/config-leftovers.txt   *.rpmsave, *.rpmnew y *.issabel-orig encontrados
```

Reglas:
- Ningún otro archivo existe en `<DIR>`. Los directorios `mariadb/`, `sqlite/`, `astdb/`, `files/` y `report/` pueden faltar si no tienen contenido.
- Con `--passphrase-file F` el resultado es un único archivo `tlania-export-<UTC>.tar.gpg` (`<UTC>` = `YYYYMMDDTHHMMSSZ`): `gpg --symmetric` de un tar de `<DIR>` cuyos miembros son las rutas relativas de arriba; no queda ninguna copia sin cifrar. La importación lo descifra bajo `/var/tmp` y continúa como con un directorio.
- `files/<item_id>.tar`: formato POSIX (`tar --format=posix`, con `--acls --xattrs` cuando el origen los admite). Para un ítem de directorio, los miembros son relativos a la ruta de origen del ítem (sin `/` inicial, sin `..`, sin `./`); para un ítem de archivo único, un solo miembro con el nombre base del archivo de origen. Solo archivos regulares y directorios: los enlaces simbólicos, enlaces duros, dispositivos, FIFO y sockets no se archivan y generan la advertencia `special_file_skipped`. El propietario registrado en el tar es informativo: la importación instala con el propietario y el modo de la fila del mapa de rutas (invariante 4).
- `mariadb/<db>.sql`: salida de `mariadb-dump`/`mysqldump --single-transaction --routines --triggers --events --databases <db>` (incluye `CREATE DATABASE`/`USE`), UTF-8, sin comprimir.
- `SHA256SUMS`: formato de `sha256sum` (`<64 hex en minúsculas><dos espacios><ruta relativa>`), una línea por archivo, ordenado por ruta en orden de bytes (`LC_ALL=C`), incluye `manifest.json`. Se comprueba con `(cd <DIR> && sha256sum -c SHA256SUMS)`.

## 2. Codificación de `manifest.json`

- UTF-8 sin BOM, un objeto JSON (RFC 8259). Lo escribe una función de bash (sin `jq` ni python en el origen): las cadenas escapan `"` y `\`, y los caracteres de control U+0000-U+001F como `\b`, `\f`, `\n`, `\r`, `\t` o `\u00XX`; los enteros se escriben sin comillas; `true`, `false` y `null` sin comillas.
- Orden de las claves: el de este documento (los lectores no dependen de él). Las listas se ordenan: `databases`, `sqlite`, `packages` por `name`; `files` por `item`; `tables` por `name`; `warnings` en orden de emisión.
- Compatibilidad: los lectores de `format` 1 ignoran los campos que no conocen; un escritor de `format` 1 nunca elimina ni cambia el tipo de un campo de este documento. Un cambio incompatible es `format` 2, que la importación v1 rechaza.

## 3. Campos

Tipos: `int` (entero ≥ 0 salvo que se diga otra cosa), `str`, `bool`, `sha256` (`str` de 64 hexadecimales en minúsculas), `relpath` (`str`, ruta relativa a `<DIR>` sin `..`), `abspath` (`str`, ruta absoluta del origen), `utc` (`str` `YYYY-MM-DDTHH:MM:SSZ`), `item` (`str`, un `item_id` de `path-map.tsv`). "o `null`" significa que el campo existe y vale `null` cuando no se puede saber.

### Nivel superior

| Campo | Tipo | Obligatorio | Descripción |
|---|---|---|---|
| `format` | `int` | sí | siempre `1` |
| `tool_version` | `str` | sí | versión de `tlania-export` que escribió la exportación (la del paquete tlania-framework, p. ej. `5.0.0.9`) |
| `created_utc` | `utc` | sí | inicio de la exportación |
| `source` | objeto | sí | sistema de origen (abajo) |
| `versions` | objeto | sí | versiones de los componentes del origen (abajo) |
| `mariadb` | objeto | sí | servidor y bases de datos (abajo) |
| `sqlite` | lista | sí | una entrada por `/var/www/db/*.db` cuyo ítem no es `regenerar` (puede estar vacía); los `regenerar` presentes van a `skipped` con `not-applicable` |
| `files` | lista | sí | una entrada por `files/<item_id>.tar` |
| `astdb` | objeto o `null` | sí | `null` si el origen no tiene astdb |
| `packages` | lista | sí | paquetes instalados |
| `warnings` | lista | sí | advertencias (sección 4) |
| `skipped` | lista | sí | ítems no exportados y por qué |
| `reports` | lista | sí | archivos de `report/` |
| `encrypted` | `bool` | sí | `true` si la exportación se entregó cifrada (`--passphrase-file`) |

### `source`

| Campo | Tipo | Descripción |
|---|---|---|
| `family` | `str` | `el7`, `el8`, `el10-issabel` o `el10-tlania`: elige la columna `src_*` del mapa de rutas. Mayor de `VERSION_ID` 7 → `el7`; 8 → `el8`; ≥ 9 → `el10-<names>` (9 lleva además la advertencia `untested_source`) |
| `os_id` | `str` | `ID` de `/etc/os-release` (`centos`, `rocky`, `almalinux`, …) |
| `os_version` | `str` | `VERSION_ID` de `/etc/os-release` |
| `arch` | `str` | `uname -m` |
| `names` | `str` | `issabel` si existe `/etc/issabel.conf` y no `/etc/tlania.conf`; si no, `tlania`. Con `issabel` la importación aplica las sentencias de D7/D18 (T18.4); con `tlania`, no |

### `versions`

| Campo | Tipo | Descripción |
|---|---|---|
| `gui_package` | `str` | nombre del paquete de la GUI (`issabel-framework` o `tlania-framework`) |
| `gui` | `str` o `null` | su versión-release (`rpm -q --qf '%{VERSION}-%{RELEASE}'`) |
| `asterisk` | `str` o `null` | `asterisk -V` sin el prefijo `Asterisk ` |
| `mariadb` | `str` o `null` | `SELECT VERSION()` |
| `php` | `str` o `null` | `php -r 'echo PHP_VERSION;'` |
| `cyrus` | `str` o `null` | versión del paquete `cyrus-imapd` |

### `mariadb`

| Campo | Tipo | Descripción |
|---|---|---|
| `character_set_server` | `str` | `@@character_set_server` |
| `collation_server` | `str` | `@@collation_server` |
| `sql_mode` | `str` | `@@sql_mode` |
| `databases` | lista | una entrada por base de datos no del sistema (todas, tengan o no fila en el mapa de rutas) |
| `databases[].name` | `str` | nombre de la base de datos |
| `databases[].item` | `item` o `null` | `mariadb-<name>` si existe en el mapa de rutas; si no, `null` y la advertencia `unknown_database` |
| `databases[].file` | `relpath` | `mariadb/<name>.sql` |
| `databases[].sha256` | `sha256` | del volcado |
| `databases[].bytes` | `int` | tamaño del volcado |
| `databases[].character_set` | `str` | juego de caracteres por defecto de la base de datos |
| `databases[].collation` | `str` | collation por defecto de la base de datos |
| `databases[].tables[].name` | `str` | tabla (las vistas no se listan) |
| `databases[].tables[].engine` | `str` | `information_schema.tables.engine` |
| `databases[].tables[].collation` | `str` | `information_schema.tables.table_collation` |
| `databases[].tables[].rows` | `int` | `SELECT COUNT(*)` en la misma ejecución (no la estimación de `table_rows`) |
| `databases[].tables[].live` | `bool` | `true` para `asteriskcdrdb.cdr`, `asteriskcdrdb.cel` y `asterisk.queue_log`: la importación compara con ≥ |

### `sqlite[]`

| Campo | Tipo | Descripción |
|---|---|---|
| `name` | `str` | nombre del archivo (`acl.db`) |
| `item` | `item` o `null` | `sqlite-<nombre sin .db>` si existe en el mapa de rutas; si no, `null` y la advertencia `unknown_sqlite` |
| `file` | `relpath` | `sqlite/<name>` |
| `sha256` | `sha256` | de la copia |
| `bytes` | `int` | tamaño de la copia |
| `integrity` | `str` | resultado de `pragma integrity_check` sobre la copia; la exportación solo termina con `ok` en todas |
| `tables[].name` | `str` | tabla (sin `sqlite_%`) |
| `tables[].rows` | `int` | `SELECT COUNT(*)` sobre la copia |

### `files[]`

| Campo | Tipo | Descripción |
|---|---|---|
| `item` | `item` | fila del mapa de rutas (manejador `copiar` o `informar`) |
| `source_path` | `abspath` | la columna `src_<family>` de esa fila, como se leyó en el origen |
| `file` | `relpath` | `files/<item>.tar` |
| `sha256` | `sha256` | del tar |
| `bytes` | `int` | tamaño del tar |
| `entries` | `int` | número de miembros (archivos y directorios) |
| `content_bytes` | `int` | suma de los tamaños de los archivos regulares archivados (la base de la comprobación de espacio) |

### `astdb`

| Campo | Tipo | Descripción |
|---|---|---|
| `item` | `item` | siempre `astdb` |
| `format` | `str` | `sqlite` (copia `.backup` de `astdb.sqlite3` + `integrity_check`; preferido, funciona con Asterisk en marcha), `cli-text` (salida de `asterisk -rx 'database show'`, solo si no hay archivo SQLite), `berkeley-raw` (archivo `astdb` de Asterisk 1.8, mejor esfuerzo) |
| `file` | `relpath` | `astdb/astdb.sqlite3`, `astdb.txt` o `astdb/astdb` |
| `sha256` | `sha256` | del archivo |
| `bytes` | `int` | tamaño |
| `keys` | `int` o `null` | `SELECT COUNT(*) FROM astdb` (`sqlite`), líneas de clave (`cli-text`), `null` (`berkeley-raw`) |

### `packages[]`, `warnings[]`, `skipped[]`, `reports[]`

| Campo | Tipo | Descripción |
|---|---|---|
| `packages[].name` | `str` | `%{NAME}` |
| `packages[].version` | `str` | `%{VERSION}-%{RELEASE}`; la importación fija con él `/var/lib/tlania/modules/<pkg>.version` (paso de esquema de T18.3) y rechaza un origen más nuevo que el destino |
| `warnings[].code` | `str` | código de la sección 4 |
| `warnings[].item` | `item` o `null` | ítem afectado |
| `warnings[].text` | `str` | explicación en inglés para el informe; nunca un secreto |
| `skipped[].item` | `item` | ítem del mapa de rutas no exportado |
| `skipped[].reason` | `str` | `option` (`--skip <item>`), `absent` (la ruta de origen no existe; solo para ítems opcionales) o `not-applicable` (el manejador es `regenerar`; no se listan uno por uno, solo cuando el ítem existe y el administrador podría esperarlo) |
| `reports[].file` | `relpath` | `report/<nombre>.txt` |
| `reports[].sha256` | `sha256` | del archivo |

Coherencia que comprueba la importación antes de cualquier paso (cada fallo es un rechazo con nombre):
1. `format` = 1.
2. Cada archivo de `<DIR>` salvo `SHA256SUMS` aparece exactamente una vez en `SHA256SUMS`, y cada línea de `SHA256SUMS` coincide con el archivo.
3. Cada `file` del manifiesto existe y su `sha256` es el de `SHA256SUMS`; ningún archivo de `<DIR>` (salvo `manifest.json` y `SHA256SUMS`) queda sin entrada en el manifiesto.
4. Cada `item` no nulo existe en el `path-map.tsv` de la versión instalada de Tlania; un ítem con manejador `regenerar` nunca trae archivo.
5. Los miembros de cada tar cumplen las reglas de `be_safe_extract` (tlania-system `backupengine:1067`).

## 4. Códigos de salida de `tlania-export`

| Código | Significado |
|---|---|
| `0` | exportación escrita (o `--dry-run` encontró todas las precondiciones cumplidas) |
| `1` | una precondición se rechazó; el mensaje la nombra y no queda nada a medias (sistema Debian, origen no EL, falta `/etc/issabel.conf` y `/etc/tlania.conf`, `DIR` no vacío o inválido, MariaDB sin credenciales o sin respuesta, espacio libre menor que el doble de los datos, `sqlite3` ausente o copia que no pasa `integrity_check`, fallo de un volcado, un conteo o un archivo, frase de cifrado o `gpg` ausentes) |
| `2` | uso incorrecto (opción o ítem desconocido, falta un valor) o no se ejecutó como root |
| `130`, `143` | interrumpida: queda `DIR.partial` (0700) y nunca un archivo de credenciales |

## 5. Códigos de advertencia

La importación repite cada advertencia en su informe; un código desconocido se muestra tal cual y nunca es fatal.

| Código | Ítem | Cuándo |
|---|---|---|
| `inconsistent_snapshot` | `mariadb-<db>` | la base de datos tiene tablas no transaccionales (MyISAM, Aria): el volcado no es una instantánea consistente; el texto nombra las tablas. Ningún servicio se detiene ni se bloquea ninguna tabla |
| `non_utf8mb4` | `mariadb-<db>` | tablas cuya collation no empieza por `utf8mb4`; el texto las nombra (política de v1: sin conversión) |
| `unknown_database` | `null` | base de datos sin fila en el mapa de rutas (se exporta, no se importa) |
| `unknown_sqlite` | `null` | archivo `*.db` sin fila en el mapa de rutas |
| `live_spool` | `mail-spool` | spool de correo copiado con Cyrus en marcha (los índices se reconstruyen al importar) |
| `astdb_cli_text` | `astdb` | astdb exportada como texto de la CLI (valores con espacios finales o con ` : ` pueden no recuperarse exactos) |
| `astdb_berkeley` | `astdb` | astdb de Asterisk 1.8 en formato Berkeley: archivo en bruto, mejor esfuerzo |
| `item_absent` | ítem | ruta de origen de un ítem opcional inexistente (también listado en `skipped`) |
| `special_file_skipped` | ítem | miembros no archivados por no ser archivos regulares ni directorios; el texto da su número y el primer nombre |
| `config_leftovers` | `null` | `report/config-leftovers.txt` no está vacío |
| `legacy_dialplan` | `asterisk-etc-custom` | `report/custom-dialplan.txt` no está vacío (`Macro()`, chan_sip, nombres renombrados como `issabel-tts.agi`) |
| `queued_db_scripts` | `queued-db-scripts` | hay scripts de base de datos en cola (`*_delete.sql` incluidos); nunca se ejecutan |
| `untested_source` | `null` | familia u sistema fuera de la matriz probada (CentOS 7, Rocky 8, AlmaLinux 10) |
| `secrets_in_clear` | `null` | exportación sin `--passphrase-file`: contiene hashes de contraseñas y secretos en claro |

## 6. Ejemplo

Sistema ficticio `el10-issabel` reducido a pocas tablas y archivos (las sumas son ilustrativas; las formas y los nombres son los reales). `inventory_check.sh` comprueba que el bloque es JSON válido y que cada `item` existe en el mapa de rutas.

<!-- example-begin -->
```json
{
  "format": 1,
  "tool_version": "5.0.0.9",
  "created_utc": "2026-12-01T10:15:00Z",
  "source": {
    "family": "el10-issabel",
    "os_id": "almalinux",
    "os_version": "10.1",
    "arch": "x86_64",
    "names": "issabel"
  },
  "versions": {
    "gui_package": "issabel-framework",
    "gui": "5.0.0-19",
    "asterisk": "24.0.0",
    "mariadb": "11.8.8-MariaDB",
    "php": "8.5.1",
    "cyrus": "3.8.6-1.el10"
  },
  "mariadb": {
    "character_set_server": "utf8mb4",
    "collation_server": "utf8mb4_uca1400_ai_ci",
    "sql_mode": "STRICT_TRANS_TABLES,ERROR_FOR_DIVISION_BY_ZERO,NO_AUTO_CREATE_USER,NO_ENGINE_SUBSTITUTION",
    "databases": [
      {
        "name": "asterisk",
        "item": "mariadb-asterisk",
        "file": "mariadb/asterisk.sql",
        "sha256": "b90b1da92ad40946a5fc684dc5f74f2b65a14101f2b8b41aa0216b50e8c0d987",
        "bytes": 1048576,
        "character_set": "utf8mb4",
        "collation": "utf8mb4_uca1400_ai_ci",
        "tables": [
          {"name": "devices", "engine": "InnoDB", "collation": "utf8mb4_uca1400_ai_ci", "rows": 1, "live": false},
          {"name": "fax_details", "engine": "MyISAM", "collation": "latin1_swedish_ci", "rows": 5, "live": false},
          {"name": "issabelpbx_settings", "engine": "InnoDB", "collation": "utf8mb4_uca1400_ai_ci", "rows": 240, "live": false},
          {"name": "users", "engine": "InnoDB", "collation": "utf8mb4_uca1400_ai_ci", "rows": 1, "live": false}
        ]
      },
      {
        "name": "asteriskcdrdb",
        "item": "mariadb-asteriskcdrdb",
        "file": "mariadb/asteriskcdrdb.sql",
        "sha256": "e164d2e844c3d6ba052f35ddbb5de0405cf2546503c4196a1a31cf3dc3a07870",
        "bytes": 3145728,
        "character_set": "utf8mb4",
        "collation": "utf8mb4_uca1400_ai_ci",
        "tables": [
          {"name": "cdr", "engine": "InnoDB", "collation": "utf8mb4_uca1400_ai_ci", "rows": 886, "live": true},
          {"name": "cel", "engine": "InnoDB", "collation": "utf8mb4_uca1400_ai_ci", "rows": 9271, "live": true}
        ]
      }
    ]
  },
  "sqlite": [
    {
      "name": "acl.db",
      "item": "sqlite-acl",
      "file": "sqlite/acl.db",
      "sha256": "c8672fe70b89a8c97f53ed2014c8d181ded4d957c950913c7e29cb19f15e1d08",
      "bytes": 77824,
      "integrity": "ok",
      "tables": [
        {"name": "acl_resource", "rows": 84},
        {"name": "acl_user", "rows": 2}
      ]
    },
    {
      "name": "menu.db",
      "item": "sqlite-menu",
      "file": "sqlite/menu.db",
      "sha256": "979bf8cbd44a1a7bb16dae7d8f2ee7ec11731a14bbae30e62508b45f8db04f09",
      "bytes": 8192,
      "integrity": "ok",
      "tables": [
        {"name": "menu", "rows": 84}
      ]
    }
  ],
  "files": [
    {
      "item": "asterisk-voicemail",
      "source_path": "/var/spool/asterisk/voicemail",
      "file": "files/asterisk-voicemail.tar",
      "sha256": "e40499a2790f29a975562ad5891f9ceef3948229b3756553879691257afd90e6",
      "bytes": 40960,
      "entries": 12,
      "content_bytes": 31744
    },
    {
      "item": "mail-sasldb",
      "source_path": "/etc/sasl2/sasldb2",
      "file": "files/mail-sasldb.tar",
      "sha256": "df7c59625eaeff3c400d5a06a5469f2aec1cf2c315e2c4f5f3f2c1c7df26cfa7",
      "bytes": 20480,
      "entries": 1,
      "content_bytes": 16384
    }
  ],
  "astdb": {
    "item": "astdb",
    "format": "sqlite",
    "file": "astdb/astdb.sqlite3",
    "sha256": "f3b812516f9a2fb3206012f87a7f93e3455a98054efbcd3b7fc5d634f4a94fbf",
    "bytes": 36864,
    "keys": 54
  },
  "packages": [
    {"name": "asterisk", "version": "24.0.0-1.el10"},
    {"name": "issabel-framework", "version": "5.0.0-19"},
    {"name": "issabelPBX", "version": "2.11.0-60"}
  ],
  "warnings": [
    {"code": "inconsistent_snapshot", "item": "mariadb-asterisk", "text": "non-transactional tables dumped without a lock: fax_details (MyISAM)"},
    {"code": "non_utf8mb4", "item": "mariadb-asterisk", "text": "tables not in utf8mb4: fax_details (latin1_swedish_ci)"},
    {"code": "item_absent", "item": "fax-pdf", "text": "/var/www/faxes does not exist"},
    {"code": "secrets_in_clear", "item": null, "text": "export written without --passphrase-file: it holds password hashes and secrets in clear text"}
  ],
  "skipped": [
    {"item": "fax-pdf", "reason": "absent"},
    {"item": "asterisk-monitor", "reason": "option"}
  ],
  "reports": [
    {"file": "report/packages.txt", "sha256": "10d82452c37016746d3ec1b81fa8cd33f840ca0b296b9285f7658b7dee7b12dc"}
  ],
  "encrypted": false
}
```
<!-- example-end -->

`SHA256SUMS` del ejemplo, ordenado por ruta en orden de bytes como lo escribe `tlania-export` (`manifest.json` incluido, `SHA256SUMS` no; la importación no depende del orden):

```
f3b812516f9a2fb3206012f87a7f93e3455a98054efbcd3b7fc5d634f4a94fbf  astdb/astdb.sqlite3
e40499a2790f29a975562ad5891f9ceef3948229b3756553879691257afd90e6  files/asterisk-voicemail.tar
df7c59625eaeff3c400d5a06a5469f2aec1cf2c315e2c4f5f3f2c1c7df26cfa7  files/mail-sasldb.tar
1e18c986fbea93aac8a896c5d9804c8563d32e649020601b9af215c292d24973  manifest.json
b90b1da92ad40946a5fc684dc5f74f2b65a14101f2b8b41aa0216b50e8c0d987  mariadb/asterisk.sql
e164d2e844c3d6ba052f35ddbb5de0405cf2546503c4196a1a31cf3dc3a07870  mariadb/asteriskcdrdb.sql
10d82452c37016746d3ec1b81fa8cd33f840ca0b296b9285f7658b7dee7b12dc  report/packages.txt
c8672fe70b89a8c97f53ed2014c8d181ded4d957c950913c7e29cb19f15e1d08  sqlite/acl.db
979bf8cbd44a1a7bb16dae7d8f2ee7ec11731a14bbae30e62508b45f8db04f09  sqlite/menu.db
```

## 7. Decisiones de T18.1 que fija este contrato

- **T18.1-D1** El mapa de rutas incluye también las bases de datos (pseudo-ruta `mariadb:<db>`), de modo que la importación decide cada ítem desde un solo archivo; el manejador es `copiar`, `regenerar` o `informar` y no hay un cuarto valor.
- **T18.1-D2** La exportación toma todos los `/var/www/db/*.db` y todas las bases de datos no del sistema, tengan fila o no, **salvo los ítems `regenerar`**, que nunca traen archivo (regla de coherencia 4) y aparecen en `skipped` con `not-applicable`; lo que no tiene fila se informa (`unknown_sqlite`, `unknown_database`) y nunca se instala. (Aclarado 2026-11-21: la versión anterior decía "todos" sin excepción y contradecía la regla 4; T18.2 siguió la regla 4.)
- **T18.1-D3** La astdb se exporta por defecto como copia `.backup` de `astdb.sqlite3` (formato `sqlite`) y no como `astdb.txt`: la salida de `database show` rellena claves y valores con espacios (`%-50s: %-25s`) y no se puede invertir sin pérdida; el texto queda solo para un Asterisk sin astdb SQLite. Cambia la casilla de T18.2 "astdb: `asterisk -rx 'database show'` a `astdb.txt` …" y la estructura de T18.1b (`astdb.txt` → `astdb/astdb.sqlite3`).
- **T18.1-D4** Los informes `report/etc-asterisk.txt` y `report/config-leftovers.txt` se añaden a la lista de la fase; `warnings`, `skipped`, `reports`, `item`, `content_bytes`, `source.family`, `versions.gui_package` y `databases[].character_set/collation` se añaden a los campos de la fase.
