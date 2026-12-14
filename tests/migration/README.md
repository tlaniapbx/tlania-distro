# Arnés del ensayo de migración

Scripts del ensayo de migración: un
sistema RPM de origen se exporta con `tlania-export`, la exportación se importa con `tlania-import`
en un Tlania nuevo y se compara el antes y el después. Los contratos son
`docs/migration/{state-inventory.md,manifest-v1.md,path-map.tsv}`; ningún script los modifica.

Nada de este directorio contiene direcciones, credenciales ni datos del laboratorio: el destino y
las contraseñas llegan solo por el entorno. Los datos de prueba de los autotests son sintéticos.

## Archivos

| Archivo | Dónde se ejecuta | Función |
|---|---|---|
| `rehearse.sh` | máquina de control | etapas del ensayo (abajo); `--dry-run` imprime cada acción sin ejecutar nada |
| `load_source.sh` | máquina de control | carga la fuente (b) con la batería real y escribe `expected.env` |
| `snapshot.sh` | origen y destino, como root | instantánea de solo lectura del estado migrable, por ítem del mapa de rutas |
| `compare.sh` | máquina de control | comparación antes/después: un veredicto PASS/FAIL/SKIP por ítem del mapa de rutas |
| `source_unchanged.sh` | origen, como root | prueba de que la exportación no cambió nada en el origen (R18) |
| `probe.sh` | origen y destino, como root | hechos para R1-R18 (recuentos, inicio de sesión en la GUI, nft, TLS, unidades) |
| `assert_import.sh` | máquina de control | R1-R18 a partir de `expected.env` y del directorio de resultados |
| `t06_to_export.sh` | máquina de control, usuario normal | camino 2 de la fuente (a): respaldos de la VM de referencia → exportación de formato 1 |
| `gui_restore.sh` | máquina de control | camino 1 de la fuente (a): el tar de backupengine de la VM de referencia se sube y se restaura con el módulo de respaldos de la GUI en un Tlania nuevo (`gui_restore_target.sh`) y se comprueba contra la captura del sistema de referencia |
| `gui_restore_target.sh` | destino, como root | subida (`uploadbk`), restauración (`process=Process`, sondeo de `restore_status`) y aserciones: upload, restore, A1 5 bases, A2 `tlaniapbx_settings` 240 (241 = límite L7), A3 sin `issabelpbx_*`, A4/A5 filas de `menu.db`/`acl.db` iguales a las del respaldo (cada id ausente nombrado), R7, R8, R16 |
| `vm_pin.sh` | destino, como root | R11: `*97` con el PIN del origen reproduce un mensaje importado |
| `stubs/tlania-import` | destino | sustituto de `tlania-import` con la interfaz de abajo; no cambia nada |
| `lib.sh` | — | funciones comunes (SSH, sudo, modo de ensayo en seco) |
| `inventory_check.sh` | máquina de control | coherencia de los contratos de migración (mapa de rutas, inventario y manifiesto) |
| `*_test.sh` | cualquier máquina, sin red | autotests |

## Uso

Variables (como `tlaniaPBX/tests/real-server/vm.sh`):

| Variable | Uso |
|---|---|
| `VM`, `VMUSER`, `SSHPASS_FILE` (o `SSHPASS`), `VMPORT`, `VMSSHOPTS` | destino Tlania |
| `SRC`, `SRCUSER`, `SRC_SSHPASS_FILE` (por defecto `SSHPASS_FILE`), `SRCPORT`, `SRCSSHOPTS` | sistema de origen |
| `VMID`, `SRC_VMID` | identificadores de invitado asignados por quien dirige el ensayo; fuera de 200-249 se rechazan (`lab/lib.sh`) |
| `TLANIA_EXPORT_BIN` | `tlania-export` que se copia al origen (por defecto, el del clon de tlania-framework) |
| `TLANIA_IMPORT_BIN` | `tlania-import` local que se copia al destino en lugar de `/usr/bin/tlania-import` |
| `EXPORT_PASSPHRASE_FILE`, `EXPORT_SKIP`, `IMPORT_OPTS` | cifrado, `--skip` de la exportación, opciones de la importación |
| `EXPECTED`, `SECRETS`, `IMAP_ACCOUNTS` | `expected.env`, `secrets.env` (0600) y cuentas IMAP (0600, `dirección<TAB>contraseña`) |
| `BATTERY`, `TLANIA_INSTALL_DIR` | `vm.sh` de la batería y su directorio de trabajo |
| `VM_BOX` | buzón de R11 (por defecto 7902, la segunda extensión de la batería); su PIN se lee del `voicemail.conf` del origen y solo viaja en un archivo 0600 |
| `ROLLBACK_SECRETS` | (etapa `rollback`) archivo 0600 `GUI_ADMIN_PASSWORD=` con la contraseña propia del Tlania nuevo: después de `--rollback` el inicio de sesión en la GUI se comprueba y su veredicto va a `rollback.txt` (SKIP sin la variable) |
| `ROLLBACK_TCMAINT=1` | (etapa `rollback`) después del fallo inyectado pone en cola un archivo de llamada `tc-maint` (`schedtc.php`, como el plan de marcado de timeconditions) con el estado importado; la cola `/var/spool/asterisk/outgoing` y la cuarentena `rollback-outgoing-*` se listan en `rollback-spool.out` |
| `GUI_PASS_FILE`, `SOURCE_GUI_PASS_FILE` | (`gui_restore.sh`) contraseña de admin del Tlania nuevo y la del respaldo (R7) |
| `ALLOW_TZ_MISMATCH=1` | la etapa `check` solo avisa (en lugar de fallar) si la zona horaria del origen y la del destino difieren (límite conocido L12) |
| `SOURCE_TZ` | (`load_source.sh`) zona horaria IANA que se pone en el origen antes de cargarlo, normalmente la del destino |

```
VM=… VMUSER=… SSHPASS_FILE=… SRC=… SRCUSER=… tests/migration/rehearse.sh --out DIR load
VM=… VMUSER=… SSHPASS_FILE=… SRC=… SRCUSER=… tests/migration/rehearse.sh --out DIR
tests/migration/rehearse.sh --dry-run            # imprime cada acción; sin red
```

Etapas por defecto: `check tools snap-src unchanged-before export unchanged-after fetch push
snap-pre import-dry import snap-dst compare probe battery assert report`. `load` (carga de la
fuente) y `rollback` (en lugar de `import`, sobre un destino nuevo) se piden de forma explícita.
El directorio de resultados recibe `timings.tsv` (paso, segundos, bytes: exportación,
transferencias, importación), `unchanged.txt`, `compare.txt`, `rollback.txt`, `assert.txt` y
`summary.txt`. La copia local de la exportación se borra después de enviarla (contiene secretos)
salvo con `KEEP_EXPORT=1`; el destino conserva la suya en `/var/tmp/tlania-rehearsal/export` para
`tlania-import --dry-run` en la prueba de la página del manual.

## Instantánea y comparación

`snapshot.sh` escribe TSV ordenados sin ningún valor secreto (solo recuentos y sumas):
filas por tabla y `COUNT(col):SUM(CRC32(col))` por columna de MariaDB; filas y sha256 por columna
de SQLite; sha256 por clave de la astdb; archivos con tipo, modo, propietario, tamaño y sha256 por
ítem del mapa de rutas; recuentos (usuarios de sasldb, buzones y mensajes de Cyrus, mensajes de
buzón de voz por buzón, inicio de sesión IMAP, conjuntos de líneas, entradas `ignoreip`). Con
`--system` añade `/var/www/db`, `/etc/asterisk`, unidades, `nft list ruleset` e identidad de red
para la prueba de reversión.

Reglas de `compare.sh` (detalle en la cabecera del script):
- `regenerar` e `informar` → SKIP con el motivo; ítem ausente en el origen → SKIP.
- MariaDB: mismas tablas (después del renombre de las tablas del prefijo original al prefijo `tlaniapbx_*`), mismas filas (tablas vivas `cdr`, `cel`,
  `queue_log`: ≥) y la misma suma de cada columna que las sentencias de renombre no escriben (columna
  `touches` de `statements.tsv`).
- SQLite: `menu.db`/`acl.db` siguen a `tlania-menumerge`: cada id del origen existe en el destino,
  fue renombrado por Q2a/Q2d o figura en `--removed` (líneas `REMOVED` del informe de importación).
- Archivos: contenido igual (salvo sasldb, que cambia de formato, y los ítems que se aplican con un
  asistente, comparados por líneas); propietario del mapa de rutas; modo del mapa (árbol
  `0DDD/0FFF`: modo de origen enmascarado; archivo único: exacto); el spool de correo se compara por
  contenido de cada mensaje porque Cyrus 3 cambia la estructura de directorios.
- Límites conocidos (`docs/migration/known-limits.md`): una diferencia esperada se imprime como
  `known L<n>` y no es FAIL, solo donde el límite aplica: L5 (archivo de cuota de Cyrus cuando las
  familias de origen y destino difieren) y L7 (`tlaniapbx_settings.description`). `assert_import.sh`
  acepta en R4 y R8 la clave de L7 que añade `install_amp` (240 → 241) solo cuando el informe de
  importación lo dice (`tlaniapbx_settings: 241 rows (imported 240)`) y la diferencia es una fila.
- `--exact`: las dos instantáneas de la prueba de reversión deben ser idénticas.

`source_unchanged.sh` compara sha256, modo, propietario y mtime de cada archivo de los sistemas de
archivos locales del origen; solo pueden cambiar las rutas de su lista `ALLOWED` (datos de MariaDB,
registros, `/run`, cola de Postfix, `samples.db`), cada una con su motivo. El control negativo (dos
instantáneas sin exportación) debe pasar en el laboratorio antes de dar por buena R18.

## Interfaz que el arnés espera de `tlania-import`

El arnés llama a la herramienta así (la herramienta real está en tlania-framework); `stubs/tlania-import` implementa la interfaz sin cambiar nada:

```
tlania-import [--dry-run] [--passphrase-file FILE] [--keep-admin-password] EXPORT
tlania-import --status
tlania-import --rollback
```

- `EXPORT`: directorio de formato 1 o el archivo `tlania-export-<UTC>.tar.gpg`. Instalada como
  `/usr/bin/tlania-import` (paquete tlania-framework, igual que `tlania-export`).
- Códigos de salida: `0` terminado (o `--dry-run` sin rechazos); `1` rechazo o paso fallido, el
  mensaje lo nombra; `2` uso incorrecto o no es root.
- Pasos, en este orden (las sentencias de renombre corren antes del esquema de los módulos), nombres válidos para `TLANIA_IMPORT_FAIL_AT=<paso>`:
  `restore-point mariadb names schema sqlite files mail dialplan firewall services verify`.
- Informe por la salida estándar, una línea por hecho, separado por tabuladores:
  - `STEP<TAB><paso><TAB><done|failed|skipped|would-run>[<TAB>detalle]`
  - `ITEM<TAB><item_id><TAB><load|rename|copy|regenerate|report|skipped><TAB><detalle>`; los
    ítems `network-identity` y `crontabs` aparecen con `report` (R17)
  - `REMOVED<TAB><id del recurso de menú/ACL><TAB><módulo>` por cada recurso eliminado porque su
    módulo no está instalado en Tlania (lo lee `compare.sh --removed`)
  - `WARNING<TAB><código><TAB><item_id|-><TAB><texto>` por cada advertencia del manifiesto
- Ningún secreto en el informe.

La migración de nombres fija además su interfaz: `compare.sh` lee `statements.tsv` (renombres y columna `touches`) y
`probe.sh` ejecuta `/usr/share/tlania/migration/tlania-name-migration --scan` para R8 (salida 0 =
0 coincidencias sin clasificar).

## Lo que solo puede hacerse en el laboratorio

- Ejecutar `rehearse.sh` contra las fuentes (b) y (c) y contra los Tlania nuevos (VMID asignados
  por quien dirige el ensayo) y registrar tiempos y tamaños.
- `load_source.sh`: la batería crea extensiones, objetos, una llamada con CDR y grabación, un
  mensaje de buzón de voz y entradas de desvío/DND. El buzón de correo con mensajes, la regla de
  firewall y la entrada de lista blanca, el usuario de port-knock, el segundo usuario de la GUI y la
  grabación personalizada del IVR los crea un script `LOAD_EXTRA` del operador (no versionado), y
  `secrets.env` (`GUI_ADMIN_PASSWORD`, `GUI_USER2_PASSWORD`) lo escribe el operador.
- R11 (reproducción del buzón con el PIN del origen): la etapa `battery` ejecuta `vm_pin.sh` antes
  de las etapas de la batería, mientras el buzón solo tiene los mensajes importados: un canal Local
  a `*97` envía por DTMF el buzón, el PIN del origen y `1`, y el registro de Asterisk debe mostrar la
  reproducción de un mensaje que ya existía antes de la llamada (`battery.tsv` `vm_pin`). El PIN de
  prueba pasa por el argumento de `asterisk -rx` y queda en el registro de Asterisk del destino de
  prueba; nunca en la salida del arnés.
- La zona horaria se lee de `/etc/localtime` (o `/etc/timezone`), nunca con `timedatectl`: este
  arranca `systemd-timedated`, cuyos directorios `PrivateTmp` desaparecen dentro de la ventana de
  R18 cuando el servicio termina por inactividad.
- Los detectores de `probe.sh` para R7 (formulario de inicio de sesión y enlaces `menu=`) y R14
  (formato de `nft list ruleset`) están escritos sin haberse ejecutado contra un Tlania real.
- `t06_to_export.sh` usa los datos reales de los respaldos de la VM de referencia: el resultado contiene secretos y debe quedar
  fuera de cualquier repositorio (el script se niega a escribir dentro de este).

## Autotests (sin red, sin root)

```
tests/migration/compare_test.sh          # snapshot.sh + compare.sh: datos iguales y diferencias plantadas
tests/migration/source_unchanged_test.sh # control negativo y cambios plantados
tests/migration/assert_import_test.sh    # R1-R18 con entradas sintéticas
tests/migration/rehearse_test.sh         # --dry-run contra un destino falso, stub de tlania-import
tests/migration/vm_pin_test.sh           # R11 con un CLI de Asterisk falso
tests/migration/gui_restore_target_test.sh # camino 1 con una GUI y un MariaDB falsos; gui_restore.sh --dry-run
```

Necesitan bash, coreutils, findutils, awk (gawk o mawk), sqlite3 y python3; `compare_test.sh`
añade una sección con un MariaDB privado cuando existen `mariadbd` y `mariadb-install-db`.
