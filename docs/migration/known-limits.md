# Límites conocidos de la migración y registro del ensayo

Resultado del ensayo de migración (2026-11-22) en el laboratorio Proxmox. Cada límite indica
el comportamiento observado y lo que debe hacer el administrador. Solo figura lo que se observó en una
ejecución; lo no ejecutado se marca como tal.

> **Fuentes heredadas, sin soporte.** La migración vigente parte de Issabel 5. Las fuentes `el10-issabel`, `el10-tlania` y la VM de referencia que aparecen abajo corresponden a la línea AlmaLinux/RPM, archivada y sin soporte; se conservan como registro del ensayo y porque la herramienta de migración y sus pruebas aún las nombran.

## Fuentes ensayadas

| Fuente | Qué se ejecutó | Destino |
|---|---|---|
| (a) respaldos de la VM de referencia (retirada) | camino 2: `tests/migration/t06_to_export.sh` → `tlania-import` (la VM no se tocó) | CT 236, Tlania instalado desde el conjunto `.deb` |
| (b) Tlania EL10 (`el10-final`) | contenedor desechable de la imagen `tlania/controlpanel:alma10` en la máquina de desarrollo (el anfitrión del laboratorio es x86-64-v2 y no arranca EL10), cargado con la batería (`load_source.sh`) y un `LOAD_EXTRA` del operador | CT 235 |
| (c) Issabel 5 (Rocky 8) | ensayo completo no ejecutado: no hay en el laboratorio ni en la máquina de desarrollo un sistema Issabel 5 instalable (sin imagen, sin ISO descargada). Mejor esfuerzo en contenedores (2026-11-23): `tlania-export` en `centos:7` y `rockylinux:8`, y volcados de MariaDB 5.5/10.3 cargados en MariaDB 11.8; ver "Fuente (c): mejor esfuerzo" | — |

## Medidas (para el manual)

| Paso | Fuente (b) | Fuente (a) |
|---|---|---|
| Instalación del conjunto `.deb` + primer arranque en un CT nuevo (4 vCPU, 8 GB, SSD) | ~11 min | ~11 min |
| `tlania-export` (en el origen) | 31 s, 70 955 593 bytes (71 MB) | 61 s (`t06_to_export.sh`, incluye un MariaDB privado), 3,1 MB |
| Transferencia origen → control → destino | 1 s + 7 s | — |
| `tlania-import` | 111 s | 35 s hasta el fallo del paso `schema`; 85 s la reanudación |
| `--rollback` tras una importación fallida | segundos; `compare.sh --exact`: 62 de 62 elementos idénticos | |

## Límites y defectos observados

| # | Componente | Observado | Qué hacer |
|---|---|---|---|
| L1 | tlania-framework (sentencia M5p) + tlaniaPBX `install_amp` | Fuente (a): M5p dejaba `MODULE_REPO` vacío pero conservaba `emptyok=0` del origen; `install_amp` (2.12.0.29) moría con `PHP Fatal error: Call to undefined function __()` (`tlaniapbx_conf.class.php:1120`) en el paso `schema`. | Corregido: M5p pone `emptyok=1` como una instalación nueva (`initial_settings.csv`), e `install_amp` define un `__()` sin traducción, así que un ajuste que no valida queda como estado registrado y `tlaniapbx_settings_init()` lo reescribe; nunca es un error fatal. |
| L2 | tlania-framework `tlania-import` (paso `verify`) | Fuente (a): `roundcubedb.session` 0 filas frente a 50 del manifiesto (sesiones caducadas que Roundcube purga); la importación terminaba con código 1. | Corregido: las tablas de sesión y caché de Roundcube (`session`, `cache*`) solo deben existir; el informe muestra los dos números. |
| L3 | destino Debian (Roundcube) | El destino tiene la base `roundcube` (la crea dbconfig-common del paquete Debian) además de la importada `roundcubedb`. | No es un defecto (comprobado en `tlania/pbx:deb13`): Roundcube usa `roundcubedb`. `RCUBE_CONFIG_PATH=/var/lib/roundcube/config:/etc/tlania/roundcube` llega a PHP-FPM desde Apache (`/mail/`) y a `roundcube-gc`/`roundcube-cleandb` por sus drop-ins; Roundcube carga primero `/etc/roundcube/config.inc.php` (con la base de dbconfig) y después `/etc/tlania/roundcube/config.inc.php`, que gana (`db_dsnw` = `roundcubedb`). La base `roundcube` queda vacía y sin uso; respaldos y migración siguen nombrando `roundcubedb`. |
| L4 | tlania-email-admin / Cyrus en Debian | Fuente (b): Cyrus no ofrecía STARTTLS en 143 ni escuchaba en 993 (`imapd.conf` de cyrus-common con `tls_server_cert`/`tls_server_key` comentados; `imaps`/`pop3s` comentados en `cyrus.conf`); fallaba igual con una cuenta nueva. R13 no pasaba. | Corregido: `tlania-email-config` usa el certificado de la plataforma (`file.tls_cert`, `file.tls_key`) cuando `imapd.conf` no nombra ninguno y activa `imaps` y `pop3s`; `cyrus` entra en el grupo `ssl-cert` (dueño de la clave). |
| L5 | Cyrus 3 | El archivo de cuota del buzón (`domain/.../quota/...`) cambia de formato con la versión de Cyrus. `compare.sh` lo informa como `known L5` (no como FAIL) solo cuando las familias de origen y destino difieren. El paso de 1 a 2 buzones que se veía junto a él no era este límite: era un defecto distinto, el del buzón importado que no se veía por IMAP (ver la tabla de correcciones más abajo). | Esperado por el cambio de versión; no afecta a los mensajes. |
| L6 | contrato `path-map.tsv` frente a `tlania-import` | `/srv/tftp`: los archivos quedaban `asterisk:asterisk`, el mapa decía `root:asterisk`. | Corregido: el mapa dice `asterisk:asterisk` para el contenido (endpointconfig2 copia los archivos de teléfonos como asterisk y el configurador escribe como asterisk); el directorio sigue `root:asterisk` 0775 (tmpfiles.d). |
| L7 | tlaniaPBX `install_amp` | `tlaniapbx_settings.description` cambia (los textos de la versión nueva) y `install_amp` añade la clave que falte (fuente (a): 240 → 241 filas). | Esperado; `compare.sh` informa el cambio de `description` como `known L7` (otras columnas siguen siendo FAIL). |
| L8 | cortafuegos | El estado del cortafuegos del origen se conserva: con el cortafuegos del origen inactivo, las reglas importadas no se cargan en el destino. En el ensayo, la regla personalizada además quedó detrás del REJECT final (error del script del operador), así que R14 no se demostró. | Activar el cortafuegos en el origen o en el destino después de migrar y revisar el orden de las reglas. |
| L9 | fuente (c) | Sin ensayo completo (ver arriba). Lo observado en contenedores y lo que sigue pendiente, candidato por candidato, está en "Fuente (c): mejor esfuerzo" (C1-C9). | Ver C1-C9. |
| L11 | tlania-prosody-auth tras la importación | Fuente (b): XMPP `not-authorized` en la etapa 11: Prosody (usuario `prosody`) no puede leer `acl.db`, que el framework y la importación dejan `asterisk:asterisk` 0640 (también en una instalación nueva). El fallo de port-knock de R14 no es de autorización (el toque se acepta y se registra): falta la regla nft porque el cortafuegos importado está inactivo (L8). | Corregido: el helper `prosodygroup` da a `acl.db` el grupo `prosody` (sin cambiar el modo) en el postinst de tlania-prosody-auth, cada vez que la GUI lo ejecuta y en el paso `services` de `tlania-import`, que además reconstruye el roster con los usuarios importados. La restauración de respaldo de la GUI (tlania-system 5.0.0.32) ejecuta `prosodygroup` después de reemplazar `acl.db` y lo deja en 0640 (antes 0644). |
| L10 | repositorio Tlania sin publicar | En el destino, `apt-get update` falla con el `tlania.sources` de fábrica hasta aplicar el paso previo a la publicación de `docs/release/updates.md`. | Solo afecta a los sistemas de prueba anteriores a la corrección del `tlania.sources` de fábrica. |
| L12 | zona horaria | `tlania-export` y `tlania-import` no migran la zona horaria, y `asteriskcdrdb.cdr.calldate` guarda la hora local sin zona. Fuente (b) en UTC y destino en `America/Mexico_City`: las filas importadas quedaban 6 h "en el futuro" y la comprobación de llamada de la batería (etapa 03, R9) leía una fila del origen (la llamada desviada a 7903 de la etapa 05, con su grabación anterior a la prueba), no la llamada nueva, que sí contestó 7902 y grabó 63 KB (ver la tabla de correcciones de la repetición). | Configurar en el destino la misma zona horaria que el origen antes de importar. En el ensayo, `rehearse.sh` compara las zonas en la etapa `check` (falla si difieren; `ALLOW_TZ_MISMATCH=1` solo avisa) y `load_source.sh` acepta `SOURCE_TZ`. |
| L13 | tlania-framework `tlania-import` (paso `dialplan`) | `asterisk.ampusers.password_sha1` cambia: la importación pone en el usuario `admin` el secreto AMI/ARI del destino (`amiadminpwd` de `/etc/tlania.conf`, `TlaniaImport.class.php`), igual que la restauración de respaldo de la GUI, para que el panel y la GUI sigan hablando con el Asterisk del destino. La contraseña de `admin` del origen deja de valer en el destino. | Esperado; `compare.sh` lo informa como `known L13` solo en la base `asterisk` y solo para esa columna (cualquier otra columna de `ampusers` sigue siendo FAIL). Iniciar sesión con la contraseña de `admin` del destino. |
| L14 | tlaniaPBX (caché de módulos) | `asterisk.module_xml.time` cambia: es la hora a la que tlaniaPBX guardó la lista de módulos en caché (`module.functions.php`), no un dato del administrador. | Esperado; `compare.sh` lo informa como `known L14` solo en la base `asterisk` y solo para esa columna (`module_xml.data` sigue comparándose). |
| L15 | tlania-framework `tlania-import` (paso `dialplan`) | `asterisk.admin.need_reload` cambia de `true` a `false`: el paso `dialplan` de la importación aplica la configuración y lo limpia. | Esperado; `compare.sh` lo informa como `known L15` solo para la fila `need_reload` (`snapshot.sh` `@need_reload`); las demás filas de `admin` se siguen comparando. |

## Origen sin cambios (R18)

Fuente (b): `source_unchanged.sh` sobre 70 691 entradas. El control negativo (dos instantáneas sin
exportación) encontró cambios de un sistema vivo que la lista permitida no cubría (astdb, archivos de
llamada de las condiciones de horario, correo local de root, cursor de rsyslog, sockets de Cyrus) y,
alrededor de la exportación real, dos efectos de solo lectura de la propia exportación (índice de
memoria compartida `rpmdb.sqlite-shm` que reescribe `rpm -qa`, y el mtime de `/var/tmp`). Cada uno se
agregó a la lista con su motivo; con ella el control negativo y la comparación antes/después de la
exportación dan PASS. Ningún archivo de datos del origen cambió.

## Repetición del ensayo en QEMU local (2026-11-23, laboratorio Proxmox caído)

Destino: ISO `tlania-0.1.0-alpha.1` instalada sin atención en QEMU/KVM (BIOS, 2 vCPU, 6 GB, disco en
HDD), comprobaciones del invitado 43/0, después tlania-framework 5.0.0.37, tlaniapbx 2.12.0.30,
tlania-system 5.0.0.32, tlania-email-admin 5.0.0.21 y tlania-prosody-auth 1.0.10 instalados encima;
dos copias (capas qcow2) del mismo disco, una por fuente. Fuente (b): contenedor nuevo de
`tlania/controlpanel:alma10` cargado con `load_source.sh` (etapas 00 01 04 03 05) y un `LOAD_EXTRA` que
además activa el cortafuegos del origen (regla delante del REJECT) y añade un `ignoreip` con
`fb_client`. Fuente (a): `t06_to_export.sh` sobre los respaldos de la VM de referencia.

| Paso | Fuente (b) | Fuente (a) |
|---|---|---|
| `tlania-export` | 27 s, 70 926 975 bytes | 104 s (`t06_to_export.sh`), 3 204 590 bytes |
| Transferencias | 1 s + 1 s | 0 s |
| `tlania-import` | 59 s, los 11 pasos `done` | 50 s, los 11 pasos `done` |

Resultado (b): R1-R7, R10, R12, R14, R15, R17 PASS (R14 por primera vez: regla nft, lista blanca,
`ignoreip` y port-knock con el cortafuegos activo); R11 SKIP (sin escenario automático). Abiertos:
R8 `tlania-name-migration --scan` termina con 2 en el destino (b) (0 en (a)); R9 la llamada
7901→7902 la contesta 7903 porque el desvío de 7902 que crea la etapa 05 en el origen viaja con la
astdb, y su grabación queda en 0 bytes; R13 el correo nuevo se entrega y lee, pero `compare.sh`
marca el archivo de cuota de Cyrus (L5) y el dominio; R16 0 unidades fallidas y 0 denegaciones, la
etapa 11 falla en XMPP `not-authorized`, la restauración de la batería (tablas distintas) y el
aprovisionamiento de teléfonos; R18 fallaba solo por los registros de los UAS de SIPp de la batería
que siguen escribiendo en `/root/tlania-install/t45/w` (agregados a la lista permitida; con ella,
PASS sobre las mismas instantáneas). Fuente (a): 5 bases de aplicación presentes,
`tlaniapbx_settings` 241 filas (L7), `menu.db` y `acl.db` con los mismos recuentos por tabla que el
origen (84 menús, 76 recursos, 0 `REMOVED`), fila de admin idéntica a la del origen (la contraseña del
destino deja de valer), R8 `--scan` 0, R16 0 unidades fallidas y 0 denegaciones; la contraseña de
admin del origen no se conoce, así que el inicio de sesión de R7 no se probó.

## Cuatro correcciones y repetición sobre la fuente (b) (2026-11-23)

Destino: copia nueva (capa qcow2) del mismo disco instalado, zona horaria puesta en UTC como el
origen (L12), `TlaniaImport.class.php` corregido copiado encima de tlania-framework 5.0.0.37 (sin
paquete nuevo), y la exportación (b) conservada del ensayo anterior (la importación se hizo una
hora después de la exportación).

| Defecto | Causa observada | Corrección |
|---|---|---|
| `--scan` (R8) | `--scan` terminaba con 2 (error de uso, no un hallazgo): `probe.sh` pasaba `--sqlite meet.db`, que no existe hasta el primer uso del módulo de reuniones (el origen (b) no la tenía). En el destino, `--scan` da 0 sin clasificar. | `probe.sh` solo pasa los archivos SQLite que existen. Desde EXT-001 (Tlania Meet retirado) tampoco pasa `meet.db`. |
| Llamada de la batería (R9) | El desvío no viajaba (la etapa 05 lo borra con `*73`; la astdb importada no tiene `CF`). La batería leía la fila de CDR más reciente, que era una del origen por la diferencia de zona horaria (L12); la llamada nueva sí la contestó 7902 y su grabación tenía 63 KB. | Límite L12 y comprobación de zonas en `rehearse.sh`/`load_source.sh`. Con zonas iguales, la etapa 03 pasa (contesta `PJSIP/7902`, grabación > 0). |
| Buzón importado (R13) | El buzón importado no se veía por IMAP (`ok:3 -> ok:0`): `postrestore_em_db` creaba un INBOX vacío por id y `reconstruct -P` registraba el vacío después del importado (orden de rutas). | `tlania-import` borra antes de `reconstruct -P` los buzones vacíos que creó y que llevan el nombre de un buzón importado; `compare.sh` marca L5. |
| Estado tras importar (R16) | XMPP pasaba ya en el ensayo (las líneas `not-authorized` son las pruebas negativas). "asterisk tables identical": solo cambia `asterisk.admin`: `need_reload` quedaba `true` tras la importación porque `retrieve_conf` llama a `needreload()` después de que la importación lo pusiera en `false`; la restauración aplica la configuración y lo deja en `false`. Aprovisionamiento: la etapa 11 de la batería busca en `/tftpboot` (ruta EL); en el destino el archivo se genera en `/srv/tftp` (`asterisk:asterisk`) y la descarga TFTP devuelve el mismo archivo. | `tlania-import` pone `need_reload = false` después de `retrieve_conf` y la recarga. La ruta de la batería (`tlaniaPBX/tests/real-server/11_services.sh`) queda pendiente de su dueño. |
| verify | Una importación más de una hora después de la exportación fallaba en `verify` (`astdb: 177 keys, manifest 180`): Asterisk borra al arrancar los contactos `/registrar/` caducados. | `verify` y R12 comparan las claves fuera de `/registrar/` cuando el total difiere. |

Resultado (b) en la repetición: R1-R10, R12-R15, R17 PASS; R11 SKIP; R16 FAIL solo por la etapa 11
(la restauración, importada antes de la corrección de `need_reload`, y `control_panel: live data
shows trunk2`, que espera una troncal que el origen (b) no tiene); R18 no se repitió (no hubo
exportación nueva).

## Fuente (c): mejor esfuerzo (2026-11-23, solo contenedores)

Sin un Issabel 4/5 real no hubo ensayo de extremo a extremo. Lo que sí se ejecutó, en contenedores
de la máquina de desarrollo:

- `tests/tlania_export_test.sh` de tlania-framework (`debian13` 082c89c, 5.0.0.44) como usuario normal
  en `centos:7` (bash 4.2.46, sqlite 3.7.17, PHP 5.4.16, gpg 2.0.22), `rockylinux:8` (bash 4.4.20,
  sqlite 3.26.0, PHP 7.2.24, gpg 2.2.20) y `almalinux:10` (bash 5.2.26, sqlite 3.46.1, PHP 8.3, gpg
  2.4.5): 88 PASS / 0 FAIL en los tres (la sección de MariaDB en vivo se salta: sin `mariadbd`). La
  imagen `rockylinux:8` mínima no trae `find` ni `xargs` y la herramienta falla sin ellos; un Rocky 8
  instalado los trae siempre (`findutils`), así que no es un límite del producto.
- MariaDB 5.5.68 (`centos:7`, Issabel 4) y 10.3.39 (`rockylinux:8`, Issabel 5) con los esquemas de
  Issabel tal como se distribuyen (`cdr` de issabelPBX `framework/SQL/cdr_mysql_table.sql`, `meetme`
  de pbx `setup/db/install/meetme/1_schema.sql`) más una base `utf8` y filas sintéticas con fechas
  cero; volcados con las mismas opciones que `tlania-export` (`mysqldump --default-character-set=utf8mb4
  --single-transaction --skip-lock-tables --routines --triggers --events --databases`) y cargados en
  MariaDB 11.8.9 de Debian 13 con `mariadb --sandbox` (el cliente de `be_mysql_load_untrusted`), la
  base creada antes con el juego de caracteres del origen como hace el paso `mariadb`.

| # | Candidato | Observado | Qué hacer | Estado |
|---|---|---|---|---|
| C1 | Fechas cero y modo estricto (5.5/10.x → 11.8) | Los volcados de 5.5 y de 10.3 cargan sin error; las filas con `0000-00-00 00:00:00` (`cdr.calldate`, `booking.startTime`) se conservan; con el `sql_mode` de 11.8 (`STRICT_TRANS_TABLES,ERROR_FOR_DIVISION_BY_ZERO,NO_AUTO_CREATE_USER,NO_ENGINE_SUBSTITUTION`, sin `NO_ZERO_DATE`) un `INSERT` que usa el valor por defecto cero y un `UPDATE` de una fila con fecha cero terminan con 0; `CHECK TABLE` OK. | Nada. | observado (contenedor); falta con datos de un Issabel real |
| C2 | Juego de caracteres y collation de tablas antiguas | `latin1` sigue `latin1_swedish_ci` y `utf8` pasa a `utf8mb3` (sin conversión, política v1). Volcado de 5.5: las tablas solo declaran `DEFAULT CHARSET` (sin `COLLATE`), así que 11.8 les da su collation por defecto: `utf8mb4_general_ci` del origen → `utf8mb4_uca1400_ai_ci`, `utf8_general_ci` → `utf8mb3_uca1400_ai_ci`. Volcado de 10.3: escribe `COLLATE=` y conserva `utf8mb4_general_ci`/`utf8mb3_general_ci`. | Nada para los recuentos (iguales). Si un módulo propio compara columnas de tablas con collations distintas y MariaDB responde "Illegal mix of collations", igualar la collation de esas tablas con `ALTER TABLE … CONVERT TO`. | observado (contenedor) |
| C3 | Tablas MyISAM | `meetme` (MyISAM `latin1` en el esquema distribuido) se vuelca de 5.5 y 10.3 y se carga en 11.8 como MyISAM con `CHECK TABLE` OK. `tlania-export` marca cada base con tablas no transaccionales con `inconsistent_snapshot` (prueba de exportación, sección en vivo, y fuentes (a)/(b)); `tlania-import` lo repite en el informe y compara esas tablas sin exigir igualdad. | Exportar con poca actividad (de noche) si importan las reservas de conferencias; no se detiene ningún servicio. | observado (contenedor y (a)/(b)) |
| C4 | Herramientas de EL7/EL8 en el origen | `tlania-export` corre con bash 4.2, sqlite 3.7 y gpg 2.0 (ver arriba); la familia `el7`/`el8` se detecta, `source.names` = `issabel` y las rutas `?` del mapa de rutas salen como `skipped absent` (prueba de exportación, casos "source families"). | Ninguna. Confirmar las rutas `?` (`prosody-*`, `fail2ban-ignoreip`, `packetbl-defaults`) con un Issabel real. | observado en raíz falsa; rutas `?` pendientes |
| C5 | Dispositivos y troncales `chan_sip` | No observado: (a) y (b) no tienen `tech=sip`. El código (`TlaniaImport.class.php`, paso `dialplan`, `be_legacy_sip_counts`) escribe en el informe "chan_sip: N devices and M trunks use tech=sip and get no endpoint on Asterisk 24 (convert them: sip2pjsip)"; el paquete tlaniaPBX ejecuta `sip2pjsip` al instalarse. | Convertir a PJSIP (`sip2pjsip` o la GUI) y volver a aplicar la configuración. | pendiente: requiere un Issabel 4/5 con extensiones `chan_sip` (QEMU/laboratorio) |
| C6 | `Macro()` y nombres antiguos en el dialplan propio | En la exportación: `report/custom-dialplan.txt` nombra la línea `Macro(...)` y sale la advertencia `legacy_dialplan` (prueba de exportación en los cuatro contenedores). En la importación el código lo informa ("custom dialplan, port by hand", `be_legacy_dialplan_findings`) y nunca edita `*_custom.conf`; no observado con un dialplan real. | Reescribir `Macro()` como `Gosub()` en `extensions_custom.conf` y recargar. | exportación observada; importación pendiente (fuente real) |
| C7 | Spool de Cyrus 2.4/3.0 | El nombre de buzón de las cabeceras antiguas (rutas `user/…` y `domain/…`, con y sin hash) se deduce de la ruta (`import_cyrus_shadow_test.php`). No observado: `reconstruct -P` de Cyrus 3.10 sobre un spool real de Cyrus 2.4 (EL7) o 3.0 (EL8). | Tras importar, comprobar por IMAP el número de mensajes de cada buzón; si falta alguno, `reconstruct -rf user/<cuenta>@<dominio>` como `cyrus`. | pendiente: requiere un spool real (QEMU/laboratorio) |
| C8 | sasldb de EL7/EL8 (Berkeley DB) | El paso `mail` detecta GNU dbm o Berkeley DB por la cabecera y recrea las cuentas con `saslpasswd2`; solo el caso GNU dbm (EL10) tiene prueba (`tlania_import_test.sh`) y ensayo (fuente (b)). | Si el informe dice "reading the exported sasldb failed", volver a poner la contraseña de cada buzón desde la GUI de correo. | pendiente: sasldb Berkeley real |
| C9 | Reglas de iptables/firewalld de un Issabel de serie y astdb Berkeley (Asterisk 1.8) | En la exportación: `report/firewall.txt` se escribe y la astdb Berkeley se exporta en bruto con `astdb_berkeley` (prueba de exportación, cuatro contenedores). En la importación el código solo informa ("iptables/firewalld state of the source: reported only", "not imported: format … (convert by hand)"). | Recrear las reglas en el firewall de Tlania; volver a crear desvíos, DND y listas negras a mano. | exportación observada; importación pendiente (fuente real) |

Pendiente para cerrar (c) (necesita QEMU o el laboratorio, no contenedores): instalar un Issabel 5
de la ISO pública sobre Rocky 8, cargarlo con `load_source.sh`, exportar, importar en un Tlania nuevo
y repetir R1-R18; con eso se confirman o se corrigen C4-C9 y la fila C8 (fechas cero) de la política
de juego de caracteres de `state-inventory.md`.
