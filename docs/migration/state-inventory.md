# Inventario del estado que hay que migrar

Lista todo el estado persistente de un sistema de origen (bases de datos, archivos, secretos, correo) y dice qué ocurre con cada elemento al migrar a Tlania sobre Debian 13: se copia, se regenera, solo se informa o no se migra. Se elaboró a partir del mapa de renombre, la capa de plataforma, el código de la rama `debian13` y los respaldos de un sistema de referencia, leídos sin copiar ningún secreto.

Contratos que acompañan a este inventario (se editan juntos y solo por quien mantiene la migración; ninguna herramienta los modifica):
- [`path-map.tsv`](path-map.tsv): una fila por ruta o base de datos con su `item_id`, las rutas de origen por familia, la ruta en Debian, la clave de la capa de plataforma, propietario:grupo, modo y manejador. Este documento explica cada fila; el TSV es lo que leen las herramientas.
- [`manifest-v1.md`](manifest-v1.md): estructura de una exportación y campos de `manifest.json`.
- `tests/migration/inventory_check.sh`: comprueba el TSV contra la capa de plataforma y la cobertura de la sección 15 (0 sin clasificar).

> **Fuentes heredadas, sin soporte.** La migración vigente parte de Issabel 5. Las familias `el7`, `el8`, `el10-issabel` y `el10-tlania` y la VM de referencia describen sistemas heredados (línea AlmaLinux/RPM archivada) que ya no tienen soporte; se conservan porque el mapa de rutas, el manifiesto y sus pruebas aún las usan.

## 1. Convenciones

**Familias de origen** (columnas `src_*` del mapa de rutas y campo `source.family` del manifiesto):

| Familia | Sistema | Nombres | Estado de la evidencia |
|---|---|---|---|
| `el7` | Issabel 4 sobre CentOS 7 | `issabel` | mejor esfuerzo; rutas tomadas del código de backupengine y de la auditoría; `?` = por confirmar con la fuente (c) |
| `el8` | Issabel 5 sobre Rocky 8 | `issabel` | ídem |
| `el10-issabel` | Issabel modernizado sobre AlmaLinux 10, antes del renombre | `issabel` | VM de referencia retirada (línea base 2026-11-20) y sus respaldos |
| `el10-tlania` | Línea RPM de Tlania (`el10-final`) | `tlania` | capa de prueba `tlania-config_helpers/tests/fixtures/platform.d/test-el10.conf` |

**Ruta en Debian.** Cuando la fila tiene clave de capa, la ruta de Debian es el valor de esa clave en `tlania-config_helpers/platform/platform.d/debian13.conf` (o una ruta debajo de él); el valor no se escribe a mano en ningún otro sitio y `inventory_check.sh` lo compara. Las filas sin clave usan una ruta que es igual en EL y en Debian.

**Manejador** (columna `handler`):
- `copiar`: se exporta (archivo en `files/`, `sqlite/`, `mariadb/` o `astdb/`) y la importación lo instala en la ruta de Debian con el propietario por nombre y el modo de la fila (invariante 4).
- `regenerar`: no se copia; el sistema nuevo lo produce (paquete, `install_amp`/`retrieve_conf`, helper que lo escribe a partir de datos importados). Puede exportarse solo como informe.
- `informar`: se exporta como informe o archivo de consulta y la importación lo lista; nunca lo instala.

**Modo.** `0NNN` para un archivo; `0DDD/0FFF` para un árbol: la importación aplica el modo del archivo exportado enmascarado por estos valores (directorios/archivos), sin bits setuid/setgid/sticky.

**Fuentes de recuentos.** (a) respaldos de la VM de referencia (medido aquí, offline); (b) invitado EL10 desechable; (c) Issabel 5 sobre Rocky 8. (b) se llenó con el manifiesto de la exportación del ensayo de migración (sección 2); (c) no se ejecutó (`known-limits.md` L9): sus celdas dicen "no registrado".

## 2. MariaDB

Exportación: un volcado por base de datos no del sistema (`mariadb-dump`/`mysqldump --single-transaction --routines --triggers --events --databases <db>`), recuentos de filas por tabla en la misma ejecución; las tablas no transaccionales generan la advertencia `inconsistent_snapshot` (manifiesto). Importación: `be_mysql_load_untrusted` (tlania-system `backupengine:3826`), vistas con `DEFINER` eliminadas (`be_mysql_strip_definer_views` :3988), cuentas recreadas con las contraseñas del sistema nuevo (`be_restore_mysql_accounts` :4011); después, las sentencias que renombran las tablas del prefijo original al prefijo `tlaniapbx_*` y las filas de datos con nombres del producto anterior, que se ejecutan antes de las migraciones de esquema de los módulos y de `install_amp` (así `install_amp` no crea una segunda tabla `tlaniapbx_settings`). Valores del servidor en ambos lados: MariaDB 11.8, `utf8mb4`/`utf8mb4_uca1400_ai_ci`, `sql_mode` `STRICT_TRANS_TABLES,ERROR_FOR_DIVISION_BY_ZERO,NO_AUTO_CREATE_USER,NO_ENGINE_SUBSTITUTION` (`mariadb.txt:2-4`; la prueba de MariaDB sobre Debian 13 comprobó que son idénticos en AlmaLinux 10 y trixie).

Recuentos de la fuente (a), medidos sobre `mysqldump-all.sql.gz` de los respaldos de la VM de referencia (tablas, filas, motor, collation; la comprobación cruzada `issabelpbx_settings` = 240 coincide con `mariadb.txt:19`).

Columna (b): `manifest.json` de la exportación de la fuente (b) del ensayo de migración en QEMU local (`tlania-export` 5.0.0.30, `created_utc` 2026-11-23T02:40:43Z, familia `el10-tlania`, AlmaLinux 10.2, MariaDB 11.8.8, servidor `utf8mb4`/`utf8mb4_uca1400_ai_ci`, mismo `sql_mode` que arriba); copias idénticas del manifiesto en los directorios del ensayo `t185q/b/run` y de la repetición tras las cuatro correcciones, `fx32/r1` (`cmp` sin diferencias; son nombres de directorios de resultados). Por base: tablas, filas en la exportación, motor y collation. La importación de esa exportación cargó las cinco bases con recuentos iguales al manifiesto (`import.out`: `asterisk: loaded, 120 tables, 1137 rows, counts equal to the manifest`, y lo mismo para las otras cuatro). La instantánea de comparación del origen se tomó 4 minutos antes de la exportación y da `cel` 169 (no 205): las tablas vivas crecen entre medias. Columna (c): no registrado (fuente no ejecutada).

| Ítem | Base de datos | Tablas (a) | Filas (a) | Motor (a) | Charset/collation (a) | (b) | (c) | Manejador | Evidencia |
|---|---|---|---|---|---|---|---|---|---|
| `mariadb-asterisk` | `asterisk` | 121 | 914 | 120 InnoDB, 1 MyISAM (`fax_details`) | 120 `utf8mb4_uca1400_ai_ci`, 1 `latin1_swedish_ci` (`fax_details`) | 120 tablas, 1137 filas; 119 InnoDB + 1 MyISAM (`fax_details`); 119 `utf8mb4_uca1400_ai_ci` + 1 `latin1_swedish_ci` (`fax_details`); `tlaniapbx_settings` 241 | no registrado | copiar + renombres de tablas y filas | `mariadb.txt:7`; `backupengine:98` |
| `mariadb-asteriskcdrdb` | `asteriskcdrdb` | 2 (`cdr` 886, `cel` 9271) | 10157 | InnoDB | `utf8mb4_uca1400_ai_ci` | 2 tablas (`cdr` 9, `cel` 205), 214 filas; InnoDB; `utf8mb4_uca1400_ai_ci` | no registrado | copiar; `cdr`/`cel` tablas vivas (≥) | `mariadb.txt:8`; `backupengine:103` |
| `mariadb-endpointconfig` | `endpointconfig` | 9 | 835 | InnoDB | base y tablas `utf8mb3`/`utf8mb3_uca1400_ai_ci` | 9 tablas, 825 filas; InnoDB; base y tablas `utf8mb3`/`utf8mb3_uca1400_ai_ci` | no registrado | copiar | `mariadb.txt:9`; `backupengine:346` |
| `mariadb-meetme` | `meetme` | 5 | 0 | MyISAM (las 5) | `latin1_swedish_ci` (las 5) | 5 tablas, 0 filas; MyISAM (las 5); base `utf8mb4_uca1400_ai_ci`, tablas `latin1_swedish_ci` (las 5) | no registrado | copiar | `mariadb.txt:11`; `backupengine:525` |
| `mariadb-roundcubedb` | `roundcubedb` | 17 | 53 | InnoDB | `utf8mb4_unicode_ci` | 17 tablas, 1 fila; InnoDB; `utf8mb4_unicode_ci` | no registrado | copiar; esquema de Roundcube actualizado a 1.6.21 por su propio script | `mariadb.txt:14`; `backupengine:262`; `tlania-webmail-config:57` (el nombre `roundcubedb` se mantiene en Debian) |
| `mariadb-asteriskrealtime` | `asteriskrealtime` | — (no existe en (a)) | — | — | — | ausente (`skipped`: `absent`) | no registrado | copiar si existe | `backupengine:108`; `tlania-firstboot/compat-dbscripts/02-asteriskuser-password.sql` |
| `mariadb-call_center` | `call_center` | — | — | — | — | ausente (`skipped`: `absent`) | no registrado | informar (módulo fuera de alcance) | `backupengine:377` |
| `mariadb-qstats` | `qstats` (Asternic) | — | — | — | — | ausente (`skipped`: `absent`) | no registrado | informar (módulo fuera de alcance) | `backupengine:387` |
| `mariadb-sugarcrm` | `sugarcrm` | — | — | — | — | ausente (`skipped`: `absent`) | no registrado | informar (módulo fuera de alcance) | `backupengine:408` |
| `mariadb-vtigercrm510` | `vtigercrm510` | — | — | — | — | ausente (`skipped`: `absent`) | no registrado | informar (módulo fuera de alcance) | `backupengine:418` |
| `mariadb-mya2billing` | `mya2billing` | — | — | — | — | ausente (`skipped`: `absent`) | no registrado | informar (módulo fuera de alcance) | `backupengine:428` |

Reglas:
- Cualquier otra base de datos no del sistema que aparezca en el origen se exporta y la importación la lista como "informar" con la advertencia del manifiesto; nunca se carga sin una fila en el mapa de rutas.
- Esquemas del sistema (`information_schema`, `performance_schema`, `mysql`, `sys`): no se exportan (lista `SYSTEM_DBS` de la herramienta del puente). Las cuentas de la aplicación se recrean (sección 11).
- Propietario y modo: no aplican (datos dentro de MariaDB); los archivos del servidor los gestiona el paquete de Debian.
- Sensibilidad: `asterisk` contiene secretos de extensiones y troncales (`sip`, `pjsip`, `iax`; 105 filas en `sip` en (a)) y `ampusers`; `roundcubedb` contiene sesiones y preferencias de los usuarios del webmail. El volcado se trata como secreto (exportación 0600, cifrado opcional).
- Formato: (a) y (b) ya son 11.8/utf8mb4, salvo `meetme` y `asterisk.fax_details` (MyISAM/latin1) y `endpointconfig` (utf8mb3). Política de v1: la subsección "Política de juego de caracteres y modo estricto" de abajo. El camino 5.5/10.x → 11.8 solo lo ejercita la fuente (c), no ejecutada.
- Verificación: recuentos por tabla importados = manifiesto (tablas vivas `cdr`, `cel`, `queue_log`: ≥); `mariadb-check` limpio; R3/R4/R8 del ensayo de migración.

### Política de juego de caracteres y modo estricto (v1)

Escrita a partir de lo que hace el código (tlania-framework `a39f7e0`, tlania-system `20d4004`), de la prueba de MariaDB y de los manifiestos de las fuentes (a) y (b); la fuente (c) no se ejecutó.

| # | Regla | Código | Observado |
|---|---|---|---|
| C1 | La exportación habla con MariaDB en `utf8mb4`: el cliente de consultas y `mariadb-dump`/`mysqldump` llevan `--default-character-set=utf8mb4`, así que cada volcado empieza con `SET NAMES utf8mb4` y escribe el texto de cada columna convertido a utf8mb4; la definición de cada tabla conserva su juego de caracteres declarado (`DEFAULT CHARSET=…`). | `tlania-export:334` (`dbq`), `:640` (volcado) | (b): `SET NAMES utf8mb4` en la línea 11 de los cinco volcados; `meetme.sql:53` `ENGINE=MyISAM DEFAULT CHARSET=latin1`; `endpointconfig.sql:36` `DEFAULT CHARSET=utf8mb3` |
| C2 | El manifiesto registra el juego de caracteres, la collation y el `sql_mode` del servidor, el juego de caracteres y la collation de cada base, y la collation y el motor de cada tabla. | `tlania-export:338-340` (catálogo), `:783-785`, `:796-797`, `:806` (manifiesto) | (b): sección 2, columna (b) |
| C3 | Cada tabla cuya collation no empieza por `utf8mb4` produce la advertencia `non_utf8mb4` de su base; cada motor no transaccional (distinto de InnoDB, XtraDB, TokuDB, RocksDB), `inconsistent_snapshot`. Nunca son errores. | `tlania-export:376-380` | (b): `non_utf8mb4` en `asterisk` (`fax_details`), `endpointconfig` (9 tablas) y `meetme` (5 tablas); `inconsistent_snapshot` en `asterisk` y `meetme` |
| C4 | La importación borra la base y la vuelve a crear vacía con el juego de caracteres y la collation de la base de origen tomados del manifiesto (solo si el nombre es `[A-Za-z0-9_]+`), y carga el volcado con el cliente sin privilegios en modo `--sandbox`, sin opción de juego de caracteres: la conexión usa el `SET NAMES utf8mb4` del volcado. | `TlaniaImport.class.php:1160-1166`; tlania-system `backupengine:4023-4031` (`be_mysql_load_untrusted`) | (b): `endpointconfig` creada `utf8mb3`/`utf8mb3_uca1400_ai_ci` como en el origen (`CREATE DATABASE` del volcado, línea 23) |
| C5 | Sin conversión en v1: ninguna sentencia `ALTER TABLE … CONVERT TO` ni `ALTER DATABASE` en la importación; cada advertencia `non_utf8mb4` e `inconsistent_snapshot` se repite en el informe con el texto `(v1: no conversion)`. | `TlaniaImport.class.php:1182-1184`; `grep 'CONVERT TO\|ALTER TABLE\|ALTER DATABASE'` sin resultados en ese archivo | (b): `import.out:14-18` |
| C6 | Comprobación de la carga: los recuentos por tabla deben ser iguales a los del manifiesto; una tabla ausente o una tabla transaccional no viva con otro número hace fallar el paso `mariadb`; las tablas vivas y las no transaccionales solo se anotan. | `TlaniaImport.class.php:1169-1180` | (b): las cinco bases con recuentos iguales (`import.out:9-13`) |
| C7 | Modo estricto: el destino tiene `STRICT_TRANS_TABLES,ERROR_FOR_DIVISION_BY_ZERO,NO_AUTO_CREATE_USER,NO_ENGINE_SUBSTITUTION` (comprobado en la prueba de MariaDB); durante la carga, el propio volcado cambia el `sql_mode` de la sesión a `NO_AUTO_VALUE_ON_ZERO` y lo restaura al final, así que las comprobaciones estrictas no se aplican a las filas cargadas. La importación no cambia el `sql_mode` (ninguna referencia en `TlaniaImport.class.php` ni en `backupengine`). | comportamiento de `mariadb-dump`; `grep -n 'SQL_MODE\|sql_mode'` sin resultados en esos dos archivos | (b): `asterisk.sql:16` (`SET … SQL_MODE='NO_AUTO_VALUE_ON_ZERO'`) y `:4919` (restaurado) |
| C8 | Fechas cero y otros valores que el modo estricto rechazaría en una versión 5.5/10.x: no registrado (requieren la fuente (c)). Tras la carga, una aplicación que vuelva a escribir esas filas sí recibe el modo estricto del servidor. | — | no registrado |

Consecuencia para el administrador: las tablas `latin1`/`utf8mb3` siguen así en Tlania; la importación las lista y no las convierte. Ninguna prueba de v1 ejerce una conversión.

## 3. SQLite (`/var/www/db/*.db`)

Exportación: `sqlite3 <db> ".backup '<copia>'"` + `pragma integrity_check` por archivo; solo archivos regulares que terminan en `.db` (los `settings.db.bak-*` y `settings_2026Nov18_210350` de la VM no se exportan: `handmade.md` "Leftovers"). Importación: los archivos `copiar` sustituyen a los del sistema nuevo; `menu.db`/`acl.db` reciben después una pasada de `tlania-menumerge`. Propietario/modo: EL `asterisk:asterisk`, directorio `0777` en la VM (`users.txt:9`, hallazgo de la línea base); Debian directorio `asterisk:asterisk 0755` (`tlania-framework/debian/tlania-framework.postinst:14`), archivos según la tabla.

Recuentos de la fuente (a), medidos sobre `sqlite-db.tgz` de los respaldos de la VM de referencia (todas con `integrity_check` = `ok`). En (a) hay 20 archivos, no 21: `fax.db` no existe en la VM (módulo de fax no instalado); la lista original lo incluía entre los de datos.

| Ítem | Archivo | Tablas (a) | Filas (a) | Clase | Quién lo escribe (path:line) | Debian propietario/modo | Sensible |
|---|---|---|---|---|---|---|---|
| `sqlite-acl` | `acl.db` | 15 | 377 | datos | framework `paloSantoACL.class.php`; `backupengine:448` | `asterisk:asterisk 0644` | sí: `acl_user.md5_password`, `password_hash` (sección 11) |
| `sqlite-address_book` | `address_book.db` | 1 | 0 | datos | `backupengine:509` | ídem | datos personales |
| `sqlite-calendar` | `calendar.db` | 1 | 0 | datos | `backupengine:498` | ídem | no |
| `sqlite-control_panel_design` | `control_panel_design.db` | 2 | 15 | datos | `backupengine:530` | ídem | no |
| `sqlite-email` | `email.db` | 8 | 58 | datos | `backupengine:262` | ídem | sí: `accountuser.password` heredado, `email_list.password` |
| `sqlite-fax` | `fax.db` | — (ausente en (a)) | — | datos | `backupengine:226-237` | `asterisk:asterisk 0666` (hylafax escribe como `uucp`) | no |
| `sqlite-FTP` | `FTP.db` | 2 | 0 | **datos** (reclasificado) | `modules/backup_restore/libs/paloSantoFTPBackup.class.php:96-98` (`serverFTP`), `:252-264` (`automatic_backup`) | `asterisk:asterisk 0644` | sí: `serverFTP.password` |
| `sqlite-iptables` | `iptables.db` | 8 | 60 | datos | tlania-security `setup/db/install/iptables/1_schema.sql`; `TlaniaF2Bservice.class.php:61` (tabla `jails`) | ídem | no |
| — (`meet.db`) | `meet.db` | 1 | 1 | **no se migra**: Tlania Meet se retiró (EXT-001); la exportación lo informa como `unknown_sqlite` y la importación no lo copia | `sqlite-schema.txt:338`; `sqlite-issabel-rows.txt:14-16` | — | no |
| `sqlite-menu` | `menu.db` | 1 | 84 | datos (+ renombre de filas, grupo Q2) | `backupengine:448`; `sqlite-issabel-rows.txt:17-18` | ídem | no |
| `sqlite-network` | `network.db` | 1 | 0 | datos | `modules/dhcp_by_mac/configs/default.conf.php:27` | ídem | no |
| `sqlite-rate` | `rate.db` | 1 | 1 | datos | tlania-reports `modules/billing_rates/configs/default.conf.php:27` | ídem | no |
| `sqlite-settings` | `settings.db` | 1 | 7 | datos (+ renombre de filas, grupo Q1) | framework `configs/default.conf.php`; `sqlite-issabel-rows.txt:23-24` | ídem | no |
| `sqlite-trunk` | `trunk.db` | 4 | 18 | datos | tlania-pbx `setup/installer.php:64` | ídem | no |
| `sqlite-samples` | `samples.db` | 4 | 2833 | regenerado/volátil | framework `libs/paloSantoSampler.class.php:76` (serie temporal del panel) | ídem | no |
| `sqlite-dashboard` | `dashboard.db` | 3 | 44 | regenerado | `modules/dashboard/libs/paloSantoApplets.class.php:94` (disposición por usuario; los ids siguen al conjunto de applets instalado) | ídem | no |
| `sqlite-attacks` | `attacks.db` | 1 | 42 | volátil | tlania-security `action.d/nftables-tlania.conf:12` (registro de bloqueos) | ídem | no |
| `sqlite-countries` | `countries.db` | 2 | 248 | regenerado | tlania-security `setup/db/install/countries/1_schema.sql` (datos fijos del paquete) | ídem | no |
| `sqlite-dhcp_client` | `dhcp_client.db` | 0 | 0 | volátil | `modules/dhcp_clientlist` (vista de concesiones; sin tablas en la VM, `sqlite-schema.txt:170`) | ídem | no |
| `sqlite-hardware_detector` | `hardware_detector.db` | 5 | 0 | informado (DAHDI) | `modules/hardware_detector/configs/default.conf.php:26` | — | no |
| `sqlite-register` | `register.db` | 1 | 0 | informado | `tlania-framework.spec:547-550` (registro eliminado; el archivo ya no se lee) | — | datos personales |

Reglas:
- Clasificación inicial (supuesto) frente a lo leído: se confirman `samples`, `dashboard`, `attacks`, `countries`, `dhcp_client` como regenerados/volátiles; `hardware_detector` y `register` pasan a "informado" (no hay módulo que los lea en Tlania para importar); `FTP` pasa a **datos** porque guarda el servidor FTP de respaldos remotos (con contraseña) y el estado del respaldo automático.
- Claves cruzadas: `iptables.db` `portknock_user_auth.id_user` apunta a `acl.db` `acl_user.id` (`sqlite-schema.txt:320`); los dos archivos se importan juntos y sin renumerar. `dashboard.db` y `address_book.db` usan nombres de usuario de `acl.db`.
- Archivo presente en el origen sin fila en el mapa de rutas (módulo de terceros): se exporta, la importación lo informa y no lo instala.
- Verificación: `pragma integrity_check` = `ok` en el destino; recuentos por tabla = manifiesto, salvo menú/ACL (= origen menos los recursos de módulos ausentes, cada uno nombrado en el informe); R7, R8 del ensayo de migración.

## 4. `/etc/asterisk`

Origen y destino `/etc/asterisk` (sin clave de capa; directorio `asterisk:asterisk 0775` en Debian por `dpkg-statoverride`, `tlania-asterisk/debian/tlania-asterisk.postinst:11`). En (a): 204 archivos, 32 con el marcador de generado.

| Clase | Regla (en este orden) | Manejador | Evidencia |
|---|---|---|---|
| generado | el archivo contiene `auto-generated by IssabelPBX` o `auto-generated by TlaniaPBX` | regenerar (`asterisk-etc-generated`): nunca se copia | `retrieve_conf:307,880-885`; map.tsv fila `auto-generated by IssabelPBX` (P7) |
| generado sin marcador | `res_fax.conf`, `res_fax_digium.conf`, `musiconhold_additional.conf`, `chan_dahdi_groups.conf` (los escriben módulos sin cabecera) | regenerar | `fax/functions.inc.php:799,808`; `music/install.php:34`; `dahdiconfig/page.dahdi.php:50` |
| regenerado con secreto nuevo | `manager.conf` (usuario de AMI de `install_amp` + `change_ami_password`), `tlaniapbx.conf`/`issabelpbx.conf` | regenerar; si difiere del de serie se informa | `install_amp:817-842`; `postrestore_as_db` (`backupengine:2777`) |
| datos del administrador | `*_custom.conf`, `*_custom_post.conf`, `*_custom_general.conf`, `*_custom_*.conf` **excepto** las configuraciones de módulos de Asterisk `cdr_custom.conf`, `cel_custom.conf`, `cdr_sqlite3_custom.conf`, `cel_sqlite3_custom.conf`; `extensions_override_issabelpbx.conf` → `extensions_override_tlaniapbx.conf`; `voicemail.conf` (la GUI lo reescribe en su sitio, sin cabecera, e incluye los PIN de buzón) | copiar (`asterisk-etc-custom`) | `voicemail.function.php:65-82`; `core/etc/extensions.conf:29`; (a): `extensions_custom.conf` y `extensions_override_issabelpbx.conf` no vacíos |
| valor por defecto del paquete | todo lo demás (muestras de Asterisk, plantillas de `install_amp`, `extensions_override_issabel.conf` del paquete pbx, `keys/`) | no se copia; los archivos que existan en el origen se listan en `report/etc-asterisk.txt` con su clase | `handmade.md` "Files owned by no package"; `docs/modernization/install-el10/12-pruebas-modulos.md:251` |

Notas:
- `extensions_custom.conf` y cualquier `*_custom*.conf` pueden llamar a nombres renombrados (`issabel-tts.agi`, `issabel-conference-booking`; map.tsv `ext`) o usar `Macro()`/chan_sip: se informan (`be_legacy_dialplan_findings`, `backupengine:2705`) en `report/custom-dialplan.txt`, nunca se editan.
- `*.rpmsave`/`*.rpmnew`: se listan en `report/config-leftovers.txt`.
- Verificación: el sha256 de cada archivo copiado en el destino = manifiesto; ningún archivo con el marcador en `files/asterisk-etc-custom.tar`; `asterisk -rx 'dialplan reload'` sin errores nuevos.

## 5. Asterisk: astdb, spool, sonidos, MOH, AGI

| Ítem | EL (todas las familias) | Debian | Formato | EL propietario/modo → Debian | Exportación | Importación | Verificación | Sensible | Evidencia |
|---|---|---|---|---|---|---|---|---|---|
| `astdb` | `/var/lib/asterisk/astdb.sqlite3` | igual | SQLite (Asterisk ≥ 10); Berkeley (1.8): mejor esfuerzo | `asterisk:asterisk 0664` → igual | `.backup` + `integrity_check` (ver el manifiesto) | sustituye el archivo con Asterisk detenido | claves = manifiesto (54 en (a)); familia de muestra (R12) | desvíos, DND, `AMPUSER` | `backupengine:114-118` |
| `asterisk-voicemail` | `/var/spool/asterisk/voicemail` | igual | sin cambio | `asterisk:asterisk` → `asterisk:asterisk 0775/0664` (statoverride `0755` en el directorio raíz) | `files/asterisk-voicemail.tar` | `be_install_items` como `asterisk` | archivos y bytes por buzón (R5) | grabaciones personales | `backupengine:160-170` |
| `asterisk-monitor` | `/var/spool/asterisk/monitor` | igual | sin cambio | ídem | tar; `--skip monitor` para ítems grandes | ídem | lista + sha256 | grabaciones de llamadas | `backupengine:149-159` |
| `asterisk-sounds-custom` | `/var/lib/asterisk/sounds/custom` | igual | sin cambio | ídem | tar | ídem | lista + sha256 (R6, R10) | no | `backupengine:171-181` |
| `asterisk-moh` | `/var/lib/asterisk/moh` | igual | sin cambio | ídem | tar | ídem | lista + sha256 (R6) | no | `backupengine:182-199` |
| `asterisk-mohmp3` | `/var/lib/asterisk/mohmp3` (si existe) | igual | sin cambio | ídem | tar | ídem | ídem | no | `backupengine:186-192` |
| `asterisk-agi-bin` | `/var/lib/asterisk/agi-bin` | igual | sin cambio | `asterisk:asterisk` → `0775/0775` | tar | solo archivos ausentes en el destino (semántica `dirkeep`, `backupengine:2472`) | lista de añadidos en el informe | puede contener credenciales en scripts del administrador | `backupengine:126-131` |
| `fax-pdf` | `/var/www/faxes` | igual | sin cambio | `asterisk:asterisk` → `0775/0664` | tar (opcional) | ídem | lista + sha256 | documentos | `backupengine:240-254` |
| `asterisk-keys` | `/etc/asterisk/keys` | — | — | — | informe | informar | — | clave privada | `handmade-raw/unowned.txt` |
| `gui-modules-extra` | `/var/www/html/admin/modules` | — | — | — | informe: módulos que no pertenecen a un paquete de Tlania | informar | — | no | `backupengine:120-125` |

## 6. Correo (Cyrus → Cyrus 3.10, sasldb, Postfix)

| Ítem | EL7/EL8 | EL10 | Debian (clave) | Formato | Propietario/modo EL → Debian | Exportación | Importación | Verificación | Sensible | Evidencia |
|---|---|---|---|---|---|---|---|---|---|---|
| `mail-sasldb` | `/etc/sasldb2` | `/etc/sasl2/sasldb2` | `/etc/sasldb2` (`file.sasldb`) | EL8: Berkeley DB; EL10: **GNU dbm** (medido en (a) con `file`); Debian 13: **Berkeley DB 5.3** (`libsasldb.so.2` enlaza `libdb-5.3.so`; medido 2026-11-21) | `root:mail 0640` → `root:sasl 0640` (`group.sasldb`) | copia del archivo | `be_email_fix_sasldb` (`backupengine:3253`); conversión GNU dbm → Berkeley DB (ver P2, resuelto): `python3-gdbm` lee cada registro `usuario\0reino\0userPassword` y `saslpasswd2 -p -c -u <reino> <usuario>` lo vuelve a crear con la contraseña por stdin | inicio de sesión IMAP con la contraseña del origen (R13) | **sí**: contraseñas de buzón (solo aquí desde email_admin 5.0.0-12) | `backupengine:273-281,692-696`; prueba de correo, sección "SASL" |
| `mail-spool` | `/var/spool/imap` (Cyrus 2.4/3.0, `user/<nombre>`) | `/var/spool/imap` (3.8, `uuid/`) | `/var/spool/cyrus/mail` (`dir.cyrus_partition`) | Cyrus 3.10, rutas `uuid/<h>/<h>/<uniqueid>/` | `cyrus:mail 0700/0600` → igual | tar en vivo, advertencia `live_spool`; `--skip mail-spool` | `reconstruct -P` por `cyrus.header`, `reconstruct -r -f -V max`, cuota (`postrestore_em_mailbox`, `backupengine:3649`) | mensajes por buzón y sha256 de un cuerpo (R13) | correo | `backupengine:287-311,3582-3603`; prueba de correo, sección "Spool and metadata paths" |
| `mail-cyrus-domain` | `/var/lib/imap/domain` | ídem | `/var/lib/cyrus/domain` (`dir.cyrus_lib`) | sin cambio (sieve, suscripciones) | `cyrus:mail 0700/0600` → igual | tar | como `cyrus` | lista | no | `backupengine:312-326` |
| `postfix-relay-networks` | `/etc/postfix/network_table` | ídem | igual | texto | `root:root 0644` → igual | copia | aplicado de nuevo con `relayconfig` (valida cada red) | `postconf mynetworks` | no | `relayconfig:31-34` |
| `postfix-remote-smtp` | `/etc/postfix/sasl/passwd` | ídem | igual | texto + mapa lmdb | `root:root 0600` → igual | copia | aplicado con `remotesmtp --password-stdin` (genera el mapa) | envío por el relé | **sí**: contraseña del SMTP remoto | `remotesmtp:34-39` |
| `mail-cron` | `/etc/cron.d/vacations`, `/etc/cron.d/checkSpamFolder.cron` | ídem | igual | — | `root:root 0644` | no | regenerado por `vacationconfig`/`spamconfig` desde `email.db` | archivo presente si hay vacaciones/antispam | no | `vacationconfig:52`; `spamconfig:88` |
| `mail-config` | `/etc/postfix`, `/etc/imapd.conf`, `/etc/cyrus.conf` | ídem | igual (Debian: `cyrus-common` conffiles) | — | — | no | regenerado por `tlania-email-config` con los datos de `email.db` | `postconf -n`, LMTP entregado | no | prueba de correo "Resultado" 1-6 |

`mailboxes.db` y las demás bases de Cyrus en `/var/lib/imap` no se copian: `reconstruct -P` las vuelve a crear.

## 7. TLS

| Ítem | EL | Debian (clave) | Propietario/modo EL → Debian | Manejador | Verificación | Sensible | Evidencia |
|---|---|---|---|---|---|---|---|
| `tls-cert` | `/etc/pki/tls/certs/localhost.crt` | `/etc/ssl/tlania/tlania.crt` (`file.tls_cert`) | `root:root 0644` → igual | copiar | huella servida por Apache = origen (R15) | no | `handmade.md` |
| `tls-key` | `/etc/pki/tls/private/localhost.key` | `/etc/ssl/tlania/tlania.key` (`file.tls_key`) | `root:root 0600` → `root:ssl-cert 0640` (`group.tls_key`) | copiar | la clave corresponde al certificado | **sí** | |
| `tls-letsencrypt` | `/etc/letsencrypt` | igual | `root:root` → `0755/0644` como máscara (los `0700`/`0600` se conservan) | copiar; `ssl_certbot` vuelve a apuntar el vhost | `certbot certificates` | **sí** | `ssl_certbot:51-52` |
| `prosody-cert`, `prosody-key` | `/etc/pki/prosody/{issabel,tlania}.{crt,key}` | `/etc/ssl/tlania/prosody.{crt,key}` (`file.prosody_cert`, `file.prosody_key`) | → `root:ssl-cert` | regenerar (el paquete de prosody-auth los crea) | prosody arranca | sí (clave) | `handmade.md` |

El certificado que sirve Apache en el origen se lee de `SSLCertificateFile` del vhost SSL (`file.apache_ssl_vhost`: EL `/etc/httpd/conf.d/ssl.conf`); si apunta a `/etc/letsencrypt/live/…`, el ítem `tls-letsencrypt` lo cubre y `tls-cert`/`tls-key` llevan el autofirmado. `/etc/pki/tls/certs/postfix.pem` y su clave (certificado de serie del paquete postfix de EL) no se migran.

## 8. Firewall, port-knock, fail2ban

| Ítem | EL | Debian | Manejador | Importación | Verificación | Evidencia |
|---|---|---|---|---|---|---|
| reglas, puertos, lista blanca, usuarios de port-knock, jails | filas de `iptables.db` (`filter`, `port`, `whitelist`, `portknock_eth`, `portknock_user_auth`, `jails`) | igual (`sqlite-iptables`) | copiar | `fwconfig --load` construye `table inet tlania`; comprobación previa de una regla SSH para la conexión actual | R14 | tlania-security `setup/db/`; `sqlite-schema.txt:276-335` |
| `firewall-nft` | `table inet issabel` / `inet tlania` | `table inet tlania` | regenerar | `fwconfig --load` | `nft list table inet tlania` | map.tsv `inet issabel`, `issabel_input` (P7) |
| `fail2ban-ignoreip` | `/etc/fail2ban/jail.d/issabel.conf` (el10-issabel), `tlania.conf` (el10-tlania), `?` (el7/el8) | `/etc/fail2ban/jail.d/tlania.conf` (`root:root 0644`) | copiar solo la clave `ignoreip` de cada jail | `fb_client setjail <jail> --ignoreip=…` (único escritor del archivo, `fb_client:17-27`) | `ignoreip` contiene las entradas del origen (R14) | map.tsv `jail.d/issabel.conf` (P7); `handmade.md` (la VM tenía dos direcciones del laboratorio añadidas por la GUI) |
| `firewall-legacy` | `iptables-save` (el7), firewalld (el8/el10) | — | informar | `report/firewall.txt`; no se convierte (límite conocido) | — | `firewall.txt` |
| `geoip-key` | `/etc/geoip_key.conf` | igual, `root:root 0600` | copiar | — | `geoip-update` usa MaxMind | `manage_geoip_key:27,87` |

## 9. Aprovisionamiento, TFTP, DHCP, red

| Ítem | EL | Debian (clave) | Propietario/modo EL → Debian | Manejador | Evidencia |
|---|---|---|---|---|---|
| `tftp-root` | `/tftpboot` | `/srv/tftp` (`dir.tftp_root`) | `root:root` (restoreown de backupengine) → contenido `asterisk:asterisk` 0664 (el directorio `root:asterisk` 0775; corregido en el ensayo de migración) | copiar | `backupengine:351-368` (todavía ruta fija `/tftpboot`) |
| `mariadb-endpointconfig` | base de datos | igual | — | copiar | sección 2 |
| `sqlite-network` (reservas DHCP por MAC) | `network.db` | igual | sección 3 | copiar; la configuración de Kea se regenera | sección 3 |
| `network-identity` | `/etc/sysconfig/network-scripts` (el7/el8), `/etc/NetworkManager/system-connections` (el10) | — | — | informar (`report/network.txt`); nunca se aplica (la red de Debian la gestiona NetworkManager) | paso de esquema de la importación |

Verificación: `tftp-root`, lista de archivos y sha256 = manifiesto bajo `/srv/tftp`, el teléfono de prueba descarga su configuración por TFTP; `network-identity`, la configuración de red del destino no cambia (R17). Sensible: las configuraciones de teléfonos en `/tftpboot` llevan los secretos SIP de las extensiones.

## 10. Configuración del sistema con secretos y estado de paquetes (regenerado)

| Ítem | EL | Debian | Manejador | Qué se informa | Evidencia |
|---|---|---|---|---|---|
| `tlania-conf` | `/etc/issabel.conf` / `/etc/tlania.conf` | `/etc/tlania.conf` | regenerar | nombres de las claves presentes, nunca los valores | map.tsv P7 |
| `tlaniapbx-conf` | `/etc/issabelpbx.conf` | `/etc/tlaniapbx.conf` | regenerar | — | map.tsv P7 |
| `asterisk-tlaniapbx-conf` | `/etc/asterisk/issabelpbx.conf` | `/etc/asterisk/tlaniapbx.conf` | regenerar | — | map.tsv P7 |
| `amportal-conf` | `/etc/amportal.conf` | igual | regenerar | — | `retrieve_conf:831` |
| `odbc-ini` | `/etc/odbc.ini` | igual | regenerar | — | `handmade.md`; prueba de MariaDB, sección "ODBC" |
| `module-versions` | `/usr/share/{issabel,tlania}/module_installer` | `/var/lib/tlania/modules/<pkg>.version` | regenerar a partir de `packages[]` del manifiesto (paso de esquema de la importación) | — | map.tsv `/usr/share/issabel` (P7); `debian/tlania-module-sync:6,42` |
| `queued-db-scripts` | `/var/spool/issabel-mysqldbscripts` | — | informar; un `*_delete.sql` en cola genera la advertencia `queued_db_scripts` y nunca se ejecuta | — | map.tsv P7 |
| `dahdi-etc`, `sqlite-hardware_detector` | `/etc/dahdi`, `hardware_detector.db` | — | informar (DAHDI) | archivo de consulta | `backupengine:200-223` |
| `packetbl-defaults` | `/etc/sysconfig/packetbl` | `/etc/default/packetbl` | informar (diferencias con el de serie) | — | `packetbl.service:9` |
| `gui-backups` | `/var/www/backup/issabelbackup-*.tar` | — | informar (nombre y tamaño; se pueden subir a la GUI nueva, que acepta ambos nombres) | — | `backupengine:77`, `:738`; map.tsv `issabelbackup-` (P7) |
| `crontabs`, `cron-d-admin` | `/var/spool/cron`, archivos de `/etc/cron.d` sin paquete | — | informar (`report/crontabs.txt`) | — | inventario inicial |

## 11. Secretos y formatos de contraseña

Ningún valor secreto se copia en este documento ni en un informe o registro. Regla por fila: **dato** (se lleva tal cual), **nuevo** (se sustituye por el valor del sistema nuevo), **regenerado** (se crea uno nuevo).

| Secreto | Dónde (EL) | Formato | Regla | Evidencia |
|---|---|---|---|---|
| Usuarios de la GUI | `acl.db` `acl_user.md5_password` (heredado) / `acl_user.password_hash` | MD5 hexadecimal / `pbkdf2_sha256$<iteraciones>$<sal>$<derivado>` | dato (las filas MD5 se actualizan en el siguiente inicio de sesión); `--keep-admin-password` conserva el `admin` del sistema nuevo | `paloSantoACL.class.php:811-830`; `tlania-framework/tests/web_password_hash_test.php` |
| `mysqlrootpwd` | `/etc/issabel.conf` | texto | nuevo (root de MariaDB de Debian: socket + contraseña, comprobado en la prueba de MariaDB) | `tlania-admin-passwords` |
| `cyrususerpwd` | `/etc/issabel.conf` | texto | nuevo; la cuenta `cyrus` de sasldb se reescribe con él | `tlania-admin-passwords` |
| `amiadminpwd` / secreto de AMI y ARI | `/etc/issabel.conf`, `manager.conf`, `ari.conf`, `issabelpbx_settings` `AMPMGRPASS` | texto | nuevo: `postrestore_as_db` lo aplica desde `/etc/tlania.conf` | `backupengine:2777` (líneas del plan inicial: :2713-:2735) |
| `pbxapijwtsecret` | `/etc/issabel.conf` | Base64 ≥ 32 bytes | regenerado (invalida los tokens emitidos por el origen) | `pbxapi/index.php:42-48` |
| `AMPDBPASS` (usuario `asteriskuser`) | `/etc/issabelpbx.conf`, `/etc/amportal.conf` | texto | nuevo; cuenta recreada por `be_restore_mysql_accounts` | `backupengine:4011` |
| Contraseña de `roundcube@localhost` | `config.inc.php` de Roundcube | hexadecimal de 32 | nuevo (`tlania-webmail-config:69-95`) | — |
| Secretos de extensiones y troncales | `asterisk` (`sip`, `pjsip`, `iax`, `trunks`), `ampusers` | texto | dato (R9: registro con los secretos del origen) | sección 2 |
| PIN de buzón de voz | `voicemail.conf` | texto numérico | dato (R11) | sección 4 |
| Contraseñas de buzones de correo | sasldb (`userPassword`); `email.db` `accountuser.password` en respaldos anteriores a 5.0.0-12 | texto dentro de la base sasldb | dato; ver Pendiente P2 | `backupengine:273-276,3505` |
| Contraseña de listas de correo | `email.db` `email_list.password` | texto | dato | `sqlite-schema.txt:183-189` |
| Contraseña del SMTP remoto | `/etc/postfix/sasl/passwd` | texto | dato | sección 6 |
| Contraseña del FTP de respaldos | `FTP.db` `serverFTP.password` | texto | dato | sección 3 |
| Clave de MaxMind | `/etc/geoip_key.conf` | `LICENSE_KEY=…` | dato | sección 8 |
| Clave privada TLS | `/etc/pki/tls/private/localhost.key`, `/etc/letsencrypt` | PEM | dato | sección 7 |
| `/etc/issabel.key` | `/etc/issabel.key` | clave de registro | no se migra (registro eliminado) | `tlania-framework.spec:547-550` |
| Frase de paso de la exportación | archivo `--passphrase-file` | texto | nunca se guarda | `manifest-v1.md` |

## 12. Unidades, usuarios y grupos

- Unidades systemd y temporizadores: regenerados por los paquetes de Tlania (nombres `tlania-*`, map.tsv P7). El estado habilitado del origen se informa (`report/units-enabled.txt`; en la VM: `issabel-firewall`, `issabel-portknock`, `issabel-firstboot`, `amportal-reload`, `issabel-geoip-update.timer`, `storage.path`, `units.txt`); la importación habilita solo lo que siga de los datos importados (firewall, port-knock con filas en `portknock_eth`) y lo informa.
- Usuarios y grupos: se instalan por nombre, nunca por uid/gid. EL: `asterisk` uid 990 (`users.txt:2`), grupo `apache`, `cyrus:mail`, sasldb grupo `mail`. Debian: `asterisk` con id dinámico de `systemd-sysusers` y miembro de `www-data` (`tlania-asterisk.sysusers`), `cyrus:mail` (+ `sasl`), sasldb grupo `sasl`, `postfix` en `mail` y `sasl`, clave TLS grupo `ssl-cert`.

## 13. Solo se informa

`mariadb-call_center`, `mariadb-qstats`, `mariadb-sugarcrm`, `mariadb-vtigercrm510`, `mariadb-mya2billing` (módulos fuera de alcance), `sqlite-hardware_detector`, `sqlite-register`, `asterisk-keys`, `gui-modules-extra`, `firewall-legacy`, `dahdi-etc` (DAHDI), `packetbl-defaults`, `network-identity`, `crontabs`, `cron-d-admin`, `gui-backups`, `queued-db-scripts`; además FOP2 (`/usr/local/fop2/fop2settings.db`, `backupengine:393`, software de terceros) y los archivos `fw_fop` (`backupengine:466`). Todos aparecen en el informe de `--dry-run` y en el informe final de la importación.

## 14. Lo que no se migra (con su motivo)

| Qué | Motivo |
|---|---|
| Usuarios del sistema operativo, `/etc/passwd`, claves SSH del host | el sistema nuevo tiene los suyos; los servicios usan cuentas creadas por los paquetes |
| Estado de SELinux (módulo CIL `issabel`, tipo `issabel_f2b_exec_t`, `file_contexts.local`) | Debian usa AppArmor sin perfil propio de Tlania |
| Lista de paquetes RPM | solo como informe (`report/packages.txt`) y para fijar las versiones de los módulos |
| Dialplan generado y demás configuración generada | se regenera (`retrieve_conf`, `install_amp`) |
| Estado de firewalld / iptables de un Issabel de serie | se informa; las reglas de Tlania salen de `iptables.db` |
| Esquema `mysql` de MariaDB y sus cuentas (la línea base muestra `root@%`, `mariadb.txt:27`, eliminado al migrar) | las cuentas de la aplicación se recrean con las contraseñas nuevas, sin `root@%` |
| Sesiones y cookies (`issabelSession`, `issabel-session:`, `$_SESSION['issabel_user']`) | un nuevo inicio de sesión es obligatorio |
| `templates_c`, cachés, `/var/log/issabel`, `/var/log/asterisk/*` incluido `issabelpbx.log` | regenerables o registros |
| Marcador y respaldos del puente (`/var/lib/tlania/migrating`, `/var/lib/tlania/migration-backup`), `/var/lib/issabel` | pertenecen al puente RPM archivado |
| Árboles de los paquetes (`/usr/share/issabel`, `/usr/libexec/issabelpbx`, `/usr/bin/issabel-helper`) | los instalan los paquetes de Tlania |
| Configuración de PHP, Apache, php-fpm, sudoers, logrotate, `my.cnf`, `/etc/systemd/system`, `/etc/prosody`, `/etc/vsftpd`, `/etc/sasl2/smtpd.conf`, `postfix.pem` | archivos del sistema o del paquete; en Debian se usan drop-ins |
| `/etc/issabel.key`, `register.db` | registro eliminado; `register.db` se informa |
| Módulos fuera de alcance (callcenter, ai_assistant, addons, ledcontrol) | sus bases de datos se informan |
| Configuración de DAHDI | se informa |
| Bases de datos del sistema de Cyrus (`mailboxes.db`, `deliver.db`, …) | `reconstruct` las crea |

## 15. Cobertura

Cada fila `P7` de `rename/map.tsv`, cada ruta de `ETC_PATHS` del script de migración del archivo EL10 (véase la etiqueta `el10-bridge-final`) y cada componente de la lista de respaldo de backupengine (tlania-system `debian13`, `backupengine:88-540`) tiene una fila aquí con su clase: `migrado`, `regenerado`, `informado` o `no migrado`. `tests/migration/inventory_check.sh` extrae las tres listas de sus fuentes y falla si falta alguna.

| Fuente | Entrada | Clase | Ítem o motivo |
|---|---|---|---|
| P7 | `/etc/issabel.conf` | regenerado | `tlania-conf` |
| P7 | `/etc/issabelpbx.conf` | regenerado | `tlaniapbx-conf` |
| P7 | `/etc/asterisk/issabelpbx.conf` | regenerado | `asterisk-tlaniapbx-conf` |
| P7 | `/etc/issabel.key` | no migrado | registro eliminado |
| P7 | `/usr/share/issabel` | regenerado | árbol del paquete; versiones de módulos en `module-versions` |
| P7 | `/usr/libexec/issabelpbx` | no migrado | árbol del paquete |
| P7 | `/usr/bin/issabel-helper` | no migrado | binario del paquete |
| P7 | `/var/log/issabel` | no migrado | registros |
| P7 | `/var/log/asterisk/issabelpbx.log` | no migrado | registro |
| P7 | `/var/lib/issabel` | no migrado | estado del puente |
| P7 | `/var/spool/issabel-mysqldbscripts` | informado | `queued-db-scripts` |
| P7 | `issabelpbx_settings` | migrado | `mariadb-asterisk` + renombre de tabla (M1) |
| P7 | `issabelpbx_log` | migrado | `mariadb-asterisk` + M2 |
| P7 | `issabelpbx_users` | migrado | `mariadb-asterisk` + M3 si existe |
| P7 | `issabelpbx_users_settings` | migrado | `mariadb-asterisk` + M4 si existe |
| P7 | `_issabelutils` | migrado | `sqlite-menu`, `sqlite-acl` + Q2 |
| P7 | `_issabelpanel` | migrado | `sqlite-menu`, `sqlite-acl` + Q2 |
| P7 | `issabel_version_release` | migrado | `sqlite-settings` + Q1 |
| P7 | `uissabel` | migrado | `sqlite-settings` + Q1 |
| P7 | `Issabel Meet` | no migrado | Meet se retiró (EXT-001): `tlania-menuremove` quita la entrada (fusión de menús de `tlania-import`, restauración del `backupengine`) |
| P7 | `'issabelpbx'` | migrado | `mariadb-asterisk` + M6 |
| P7 | `issabelSession` | no migrado | sesión: nuevo inicio de sesión |
| P7 | `issabel-session:` | no migrado | sesión |
| P7 | `$_SESSION['issabel_user']` | no migrado | sesión |
| P7 | `auto-generated by IssabelPBX` | regenerado | `asterisk-etc-generated` (el marcador clasifica `/etc/asterisk`) |
| P7 | `issabelbackup-` | informado | `gui-backups` |
| P7 | `inet issabel` | regenerado | `firewall-nft` |
| P7 | `issabel_input` | regenerado | `firewall-nft` |
| P7 | `(module issabel` | no migrado | SELinux (Debian usa AppArmor) |
| P7 | `issabel_f2b_exec_t` | no migrado | SELinux (Debian usa AppArmor) |
| P7 | `issabel-firewall.service` | regenerado | unidades (sección 12) |
| P7 | `issabel-firstboot.service` | regenerado | unidades (sección 12) |
| P7 | `issabel-portknock.service` | regenerado | unidades (sección 12) |
| P7 | `issabel-geoip-update.timer` | regenerado | unidades (sección 12) |
| P7 | `issabeldialer.service` | no migrado | callcenter fuera de alcance |
| P7 | `jail.d/issabel.conf` | migrado | `fail2ban-ignoreip` |
| P7 | `issabel-gui` | regenerado | jail del paquete tlania-security |
| P7 | `nftables-issabel` | regenerado | acción del paquete tlania-security |
| P7 | `authentication = "issabel"` | regenerado | configuración del paquete prosody-auth |
| ETC_PATHS | `etc/issabel.conf` | regenerado | `tlania-conf` |
| ETC_PATHS | `etc/issabel.key` | no migrado | registro eliminado |
| ETC_PATHS | `etc/issabelpbx.conf` | regenerado | `tlaniapbx-conf` |
| ETC_PATHS | `etc/amportal.conf` | regenerado | `amportal-conf` |
| ETC_PATHS | `etc/asterisk` | migrado | `asterisk-etc-custom` (solo datos del administrador); el resto `asterisk-etc-generated` |
| ETC_PATHS | `etc/odbc.ini` | regenerado | `odbc-ini` |
| ETC_PATHS | `etc/odbcinst.ini` | no migrado | archivo de odbc-mariadb en Debian |
| ETC_PATHS | `etc/httpd/conf` | no migrado | Apache de Debian + drop-ins |
| ETC_PATHS | `etc/httpd/conf.d` | no migrado | ídem; el certificado servido lo cubre `tls-cert` |
| ETC_PATHS | `etc/php.ini` | no migrado | PHP de Debian + drop-ins |
| ETC_PATHS | `etc/php.d` | no migrado | ídem |
| ETC_PATHS | `etc/php-fpm.d` | no migrado | pool `tlania` del paquete |
| ETC_PATHS | `etc/fail2ban` | migrado | `fail2ban-ignoreip` (solo `ignoreip`) |
| ETC_PATHS | `etc/sudoers.d` | no migrado | archivo del paquete |
| ETC_PATHS | `etc/cron.d` | informado | `cron-d-admin`; `mail-cron` regenerado |
| ETC_PATHS | `etc/logrotate.d` | no migrado | archivos de los paquetes |
| ETC_PATHS | `etc/postfix` | migrado | `postfix-relay-networks`, `postfix-remote-smtp`; el resto `mail-config` |
| ETC_PATHS | `etc/imapd.conf` | regenerado | `mail-config` |
| ETC_PATHS | `etc/cyrus.conf` | regenerado | `mail-config` |
| ETC_PATHS | `etc/sasl2` | migrado | `mail-sasldb` (EL10); `smtpd.conf` regenerado |
| ETC_PATHS | `etc/pki/prosody` | regenerado | `prosody-cert`, `prosody-key` |
| ETC_PATHS | `etc/pki/tls/certs/localhost.crt` | migrado | `tls-cert` |
| ETC_PATHS | `etc/pki/tls/private/localhost.key` | migrado | `tls-key` |
| ETC_PATHS | `etc/pki/tls/certs/postfix.pem` | no migrado | certificado de serie del paquete postfix de EL |
| ETC_PATHS | `etc/pki/tls/private/postfix.key` | no migrado | ídem |
| ETC_PATHS | `etc/prosody` | no migrado | configuración del paquete |
| ETC_PATHS | `etc/dahdi` | informado | `dahdi-etc` |
| ETC_PATHS | `etc/vsftpd` | no migrado | Debian `/etc/vsftpd.conf` lo escribe el paquete (`file.vsftpd_conf`) |
| ETC_PATHS | `etc/my.cnf` | no migrado | MariaDB de Debian |
| ETC_PATHS | `etc/my.cnf.d` | no migrado | ídem |
| ETC_PATHS | `etc/sysconfig/packetbl` | informado | `packetbl-defaults` |
| ETC_PATHS | `etc/systemd/system` | no migrado | enlaces de habilitación; estado informado (sección 12) |
| ETC_PATHS | `etc/selinux/targeted/contexts/files/file_contexts.local` | no migrado | SELinux (Debian usa AppArmor) |
| backupengine | `as_db` | migrado | `mariadb-asterisk`, `mariadb-asteriskcdrdb`, `mariadb-asteriskrealtime`, `astdb`, `asterisk-agi-bin`; `gui-modules-extra` informado |
| backupengine | `as_config_files` | migrado | `asterisk-etc-custom` |
| backupengine | `as_monitor` | migrado | `asterisk-monitor` |
| backupengine | `as_voicemail` | migrado | `asterisk-voicemail` |
| backupengine | `as_sounds` | migrado | `asterisk-sounds-custom` |
| backupengine | `as_mohmp3` | migrado | `asterisk-moh`, `asterisk-mohmp3` |
| backupengine | `as_dahdi` | informado | `dahdi-etc` |
| backupengine | `fx_db` | migrado | `sqlite-fax` |
| backupengine | `fx_pdf` | migrado | `fax-pdf` |
| backupengine | `em_db` | migrado | `mariadb-roundcubedb`, `sqlite-email`, `mail-sasldb` |
| backupengine | `em_mailbox` | migrado | `mail-spool`, `mail-cyrus-domain` |
| backupengine | `ep_db` | migrado | `mariadb-endpointconfig` |
| backupengine | `ep_config_files` | migrado | `tftp-root` |
| backupengine | `callcenter_db` | informado | `mariadb-call_center` |
| backupengine | `asternic_db` | informado | `mariadb-qstats` |
| backupengine | `FOP2_settings_db` | informado | FOP2, software de terceros (sección 13) |
| backupengine | `sugar_db` | informado | `mariadb-sugarcrm` |
| backupengine | `vtiger_db` | informado | `mariadb-vtigercrm510` |
| backupengine | `a2billing_db` | informado | `mariadb-mya2billing` |
| backupengine | `mysql_db` | no migrado | esquema `mysql` (sección 14) |
| backupengine | `menus_permissions` | migrado | `sqlite-menu`, `sqlite-acl` |
| backupengine | `fop_config` | informado | `fw_fop` no existe en Tlania (sección 13) |
| backupengine | `calendar_db` | migrado | `sqlite-calendar` |
| backupengine | `address_db` | migrado | `sqlite-address_book` |
| backupengine | `conference_db` | migrado | `mariadb-meetme` |
| backupengine | `eop_db` | migrado | `sqlite-control_panel_design` |

## 16. Hallazgos e incoherencias

1. Números de línea desplazados: la descripción inicial de esta migración citaba `backupengine` con 4040 líneas; en `debian13` (tlania-system `0c7dd47`) tiene 4182 y los anclajes se movieron (`be_safe_extract` :986 → :1067, `be_install_items` :1402 → :1483, `be_mysql_load_untrusted` :3684 → :3826, `postrestore_as_db` :2654 → :2777, `be_is_valid_backup_filename` :657 → :738; los componentes van de :88 a :540, las bases opcionales de :373 a :447). Este documento cita las líneas actuales.
2. `backupengine:351-358` (`ep_config_files`) todavía tiene `/tftpboot` fijo, mientras la capa dice `dir.tftp_root=/srv/tftp` y solo se movió la plantilla de respaldo de tlaniaPBX: un respaldo restaurado en Debian escribiría en `/tftpboot`. Pendiente de corregir en el mismo archivo (el ensayo de migración corrigió después la propiedad de `/srv/tftp`, ver `known-limits.md`).
3. Modo de sasldb: la prueba de correo midió `/etc/sasldb2` `-rw-rw---- root:sasl` (0660) en trixie y el comentario de `debian13.conf` dice 0660; el producto fuerza `0640` (`be_email_fix_sasldb`, `backupengine:3251-3260`). El mapa de rutas usa `0640` (el valor que escribe el producto).
4. SQLite: el plan inicial contaba 21 archivos en `sqlite-issabel-rows.txt`; el archivo lista 20 (sin `fax.db`). `FTP.db` no es volátil (sección 3).
5. `/etc/asterisk`: la regla "`*_custom.conf` = datos del administrador" atrapa cuatro configuraciones de módulos de Asterisk (`cdr_custom.conf`, `cel_custom.conf`, `cdr_sqlite3_custom.conf`, `cel_sqlite3_custom.conf`), no vacías en (a); se excluyen por nombre (sección 4).
6. Mapa de renombre: archivos persistidos cuyo nombre cambia y que no tienen fila `P7` en `rename/map.tsv` (los cubre solo la regla genérica): `/etc/asterisk/extensions_override_issabelpbx.conf` (datos del administrador), `/etc/pki/prosody/issabel.{crt,key}` (`handmade.md` los marca "migration moves them"), `/etc/fail2ban/jail.d/issabel-webmail.conf`, el marcador `#issabel-disabled:` de `/etc/cyrus.conf` (`handmade.md`: "migration keeps reading the old marker") y los archivos `*.issabel-orig` (`main.cf`, `imapd.conf`, `cyrus.conf`). Ninguno se copia tal cual (sección 4 y 6); si se quiere la lista P7 completa, son candidatos a filas nuevas.
7. Respaldos de backupengine de EL10 (`issabelbackup-*.tar`): llevan `sasldb2` en formato GNU dbm (medido en (a)); la página 7 anterior del manual (sustituida después por [`07-migracion-desde-issabel.md`](https://github.com/tlaniapbx/tlania-docs/blob/main/docs/manual/07-migracion-desde-issabel.md)) ya advertía que el sasldb Berkeley de EL8 no se lee en EL10. Medido 2026-11-21 (P2): `sasl2-bin` de trixie no lee el sasldb GNU dbm de EL10 (`BDB0641 __db_meta_setup: unexpected file type or format`); la conversión con `python3-gdbm` + `saslpasswd2 -p` recreó 1 de 1 usuario del respaldo de la VM de referencia y `sasldblistusers2` lee el resultado.
8. `meetme` (5 tablas) y `asterisk.fax_details` son MyISAM/`latin1` en (a) y `endpointconfig` es `utf8mb3`: la advertencia `inconsistent_snapshot` aparecerá siempre en la fuente (a), y la lista de tablas no `utf8mb4` no estará vacía.

## 17. Pendiente (no medible sin el laboratorio)

- P1 Recuentos de las fuentes (b) y (c) (secciones 2 y 3): se llenan con los manifiestos del ensayo de migración.
  **MariaDB (b) resuelto (2026-11-22):** columna (b) de la sección 2 a partir del manifiesto del ensayo. Siguen sin registrar: (c) (fuente no ejecutada) y la columna (b) de SQLite.
- P2 ¿Lee `sasldblistusers2` de trixie un `sasldb2` GNU dbm de EL10 y uno Berkeley de EL7/EL8? Si no lo lee, las contraseñas de buzón de un origen EL10 (guardadas solo en sasldb) no se pueden recuperar con las herramientas de Debian; candidato: exportar además un volcado portable del archivo hecho en el origen (`gdbm_dump` en EL10, si está instalado) y recrear las cuentas con `saslpasswd2 -p` en la importación. Había que medirlo antes de escribir el paso `mail` de la importación.
  **Resuelto para EL10 (2026-11-21):** trixie no lee el GNU dbm (`BDB0641 ... unexpected file type or format`); la importación convierte cada registro con `python3-gdbm` + `saslpasswd2 -p -c` (contraseña por stdin, nunca en argv): 1 de 1 usuario del respaldo de la VM de referencia recreado y legible. Sigue sin medir el sasldb Berkeley de EL7/EL8 (Debian enlaza Berkeley DB 5.3).
- P3 Rutas de el7/el8 marcadas `?` en el mapa de rutas (`prosody-*`, `fail2ban-ignoreip`, `packetbl-defaults`): confirmar con la fuente (c).
- P4 Propietario/modo reales de los archivos de `/var/www/db`, `/etc/asterisk` y los spools en (b) y (c): esta tabla da los de backupengine y de la línea base de directorios.
- P5 Política de juego de caracteres y modo estricto: depende de los manifiestos de las tres fuentes.
  **Escrita (2026-11-22)** para (a) y (b): sección 2, "Política de juego de caracteres y modo estricto (v1)"; los rechazos del modo estricto de 5.5/10.x (C8) siguen sin registrar hasta la fuente (c).
