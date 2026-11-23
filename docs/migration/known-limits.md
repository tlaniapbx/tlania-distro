# Límites conocidos de la migración y registro del ensayo T18.5

Resultado del ensayo de la fase 18 (T18.5, 2026-11-22) en el laboratorio Proxmox. Cada límite indica
el comportamiento observado y lo que debe hacer el administrador. Solo figura lo que se observó en una
ejecución; lo no ejecutado se marca como tal.

## Fuentes ensayadas

| Fuente | Qué se ejecutó | Destino |
|---|---|---|
| (a) respaldos T0.6 de la VM de referencia | camino 2: `tests/migration/t06_to_export.sh` → `tlania-import` (la VM no se tocó) | CT 236, Tlania instalado desde el conjunto `.deb` |
| (b) Tlania EL10 (`el10-final`) | contenedor desechable de la imagen `tlania/controlpanel:alma10` en la máquina de desarrollo (el anfitrión del laboratorio es x86-64-v2 y no arranca EL10), cargado con la batería (`load_source.sh`) y un `LOAD_EXTRA` del operador | CT 235 |
| (c) Issabel 5 (Rocky 8) | no ejecutada: no hay en el laboratorio ni en la máquina de desarrollo un sistema Issabel 5 instalable en el tiempo del ensayo (sin imagen, sin ISO descargada); el camino 5.5/10.x de juego de caracteres y modo estricto sigue sin demostrar | — |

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
| L1 | tlania-framework (sentencia M5p) + tlaniaPBX `install_amp` | Fuente (a): M5p dejaba `MODULE_REPO` vacío pero conservaba `emptyok=0` del origen; `install_amp` (2.12.0.29) moría con `PHP Fatal error: Call to undefined function __()` (`tlaniapbx_conf.class.php:1120`) en el paso `schema`. | Corregido (T18.5 D1): M5p pone `emptyok=1` como una instalación nueva (`initial_settings.csv`), e `install_amp` define un `__()` sin traducción, así que un ajuste que no valida queda como estado registrado y `tlaniapbx_settings_init()` lo reescribe; nunca es un error fatal. |
| L2 | tlania-framework `tlania-import` (paso `verify`) | Fuente (a): `roundcubedb.session` 0 filas frente a 50 del manifiesto (sesiones caducadas que Roundcube purga); la importación terminaba con código 1. | Corregido (T18.5 D2): las tablas de sesión y caché de Roundcube (`session`, `cache*`) solo deben existir; el informe muestra los dos números. |
| L3 | destino Debian (Roundcube) | El destino tiene la base `roundcube` (la crea dbconfig-common del paquete Debian) además de la importada `roundcubedb`. | No es un defecto (T18.5 D5, comprobado en `tlania/pbx:deb13`): Roundcube usa `roundcubedb`. `RCUBE_CONFIG_PATH=/var/lib/roundcube/config:/etc/tlania/roundcube` llega a PHP-FPM desde Apache (`/mail/`) y a `roundcube-gc`/`roundcube-cleandb` por sus drop-ins; Roundcube carga primero `/etc/roundcube/config.inc.php` (con la base de dbconfig) y después `/etc/tlania/roundcube/config.inc.php`, que gana (`db_dsnw` = `roundcubedb`). La base `roundcube` queda vacía y sin uso; respaldos y migración siguen nombrando `roundcubedb`. |
| L4 | tlania-email-admin / Cyrus en Debian | Fuente (b): Cyrus no ofrecía STARTTLS en 143 ni escuchaba en 993 (`imapd.conf` de cyrus-common con `tls_server_cert`/`tls_server_key` comentados; `imaps`/`pop3s` comentados en `cyrus.conf`); fallaba igual con una cuenta nueva. R13 no pasaba. | Corregido (T18.5 D3): `tlania-email-config` usa el certificado de la plataforma (`file.tls_cert`, `file.tls_key`) cuando `imapd.conf` no nombra ninguno y activa `imaps` y `pop3s`; `cyrus` entra en el grupo `ssl-cert` (dueño de la clave). |
| L5 | Cyrus 3 | El archivo de cuota del buzón (`domain/.../quota/...`) cambia de formato con la versión de Cyrus. `compare.sh` lo informa como `known L5` (no como FAIL) solo cuando las familias de origen y destino difieren. El paso de 1 a 2 buzones que se veía junto a él no era este límite: era el defecto FX-35 (abajo). | Esperado por el cambio de versión; no afecta a los mensajes. |
| L6 | contrato `path-map.tsv` frente a `tlania-import` | `/srv/tftp`: los archivos quedaban `asterisk:asterisk`, el mapa decía `root:asterisk`. | Corregido (T18.5 D6): el mapa dice `asterisk:asterisk` para el contenido (endpointconfig2 copia los archivos de teléfonos como asterisk y el configurador escribe como asterisk); el directorio sigue `root:asterisk` 0775 (tmpfiles.d). |
| L7 | tlaniaPBX `install_amp` | `tlaniapbx_settings.description` cambia (los textos de la versión nueva) y `install_amp` añade la clave que falte (fuente (a): 240 → 241 filas). | Esperado; `compare.sh` informa el cambio de `description` como `known L7` (otras columnas siguen siendo FAIL). |
| L8 | cortafuegos | El estado del cortafuegos del origen se conserva: con el cortafuegos del origen inactivo, las reglas importadas no se cargan en el destino. En el ensayo, la regla personalizada además quedó detrás del REJECT final (error del script del operador), así que R14 no se demostró. | Activar el cortafuegos en el origen o en el destino después de migrar y revisar el orden de las reglas. |
| L9 | fuente (c) | Sin ejecutar (ver arriba): dispositivos chan_sip, `Macro()` en dialplan personalizado, MyISAM, juego de caracteres antiguo, spool de Cyrus 2.4, iptables y astdb Berkeley quedan como candidatos sin confirmar. | — |
| L11 | tlania-prosody-auth tras la importación | Fuente (b): XMPP `not-authorized` en la etapa 11: Prosody (usuario `prosody`) no puede leer `acl.db`, que el framework y la importación dejan `asterisk:asterisk` 0640 desde T18.6 F6 (también en una instalación nueva). El fallo de port-knock de R14 no es de autorización (el toque se acepta y se registra): falta la regla nft porque el cortafuegos importado está inactivo (L8). | Corregido (T18.5 D4): el helper `prosodygroup` da a `acl.db` el grupo `prosody` (sin cambiar el modo) en el postinst de tlania-prosody-auth, cada vez que la GUI lo ejecuta y en el paso `services` de `tlania-import`, que además reconstruye el roster con los usuarios importados. La restauración de respaldo de la GUI (tlania-system 5.0.0.32) ejecuta `prosodygroup` después de reemplazar `acl.db` y lo deja en 0640 (antes 0644). |
| L10 | repositorio Tlania sin publicar | En el destino, `apt-get update` falla con el `tlania.sources` de fábrica hasta aplicar el paso previo a la publicación de `docs/release/updates.md`. | Solo afecta a los sistemas de prueba anteriores a T20.7. |
| L12 | zona horaria | `tlania-export` y `tlania-import` no migran la zona horaria, y `asteriskcdrdb.cdr.calldate` guarda la hora local sin zona. Fuente (b) en UTC y destino en `America/Mexico_City`: las filas importadas quedaban 6 h "en el futuro" y la comprobación de llamada de la batería (etapa 03, R9) leía una fila del origen (la llamada desviada a 7903 de la etapa 05, con su grabación anterior a la prueba), no la llamada nueva, que sí contestó 7902 y grabó 63 KB (FX-33). | Configurar en el destino la misma zona horaria que el origen antes de importar. En el ensayo, `rehearse.sh` compara las zonas en la etapa `check` (falla si difieren; `ALLOW_TZ_MISMATCH=1` solo avisa) y `load_source.sh` acepta `SOURCE_TZ`. |
| L13 | tlania-framework `tlania-import` (paso `dialplan`) | `asterisk.ampusers.password_sha1` cambia: la importación pone en el usuario `admin` el secreto AMI/ARI del destino (`amiadminpwd` de `/etc/tlania.conf`, `TlaniaImport.class.php`), igual que la restauración de respaldo de la GUI, para que el panel y la GUI sigan hablando con el Asterisk del destino (FX-48). La contraseña de `admin` del origen deja de valer en el destino. | Esperado; `compare.sh` lo informa como `known L13` solo en la base `asterisk` y solo para esa columna (cualquier otra columna de `ampusers` sigue siendo FAIL). Iniciar sesión con la contraseña de `admin` del destino. |
| L14 | tlaniaPBX (caché de módulos) | `asterisk.module_xml.time` cambia: es la hora a la que tlaniaPBX guardó la lista de módulos en caché (`module.functions.php`), no un dato del administrador (FX-48). | Esperado; `compare.sh` lo informa como `known L14` solo en la base `asterisk` y solo para esa columna (`module_xml.data` sigue comparándose). |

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
`fb_client`. Fuente (a): `t06_to_export.sh` sobre los respaldos T0.6.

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

## Correcciones FX-32..FX-35 y repetición sobre la fuente (b) (2026-11-23)

Destino: copia nueva (capa qcow2) del mismo disco instalado, zona horaria puesta en UTC como el
origen (L12), `TlaniaImport.class.php` corregido copiado encima de tlania-framework 5.0.0.37 (sin
paquete nuevo), y la exportación (b) conservada del ensayo anterior (la importación se hizo una
hora después de la exportación).

| Defecto | Causa observada | Corrección |
|---|---|---|
| FX-32 (R8) | `--scan` terminaba con 2 (error de uso, no un hallazgo): `probe.sh` pasaba `--sqlite meet.db`, que no existe hasta el primer uso del módulo de reuniones (el origen (b) no la tenía). En el destino, `--scan` da 0 sin clasificar. | `probe.sh` solo pasa los archivos SQLite que existen. |
| FX-33 (R9) | El desvío no viajaba (la etapa 05 lo borra con `*73`; la astdb importada no tiene `CF`). La batería leía la fila de CDR más reciente, que era una del origen por la diferencia de zona horaria (L12); la llamada nueva sí la contestó 7902 y su grabación tenía 63 KB. | Límite L12 y comprobación de zonas en `rehearse.sh`/`load_source.sh`. Con zonas iguales, la etapa 03 pasa (contesta `PJSIP/7902`, grabación > 0). |
| FX-35 (R13) | El buzón importado no se veía por IMAP (`ok:3 -> ok:0`): `postrestore_em_db` creaba un INBOX vacío por id y `reconstruct -P` registraba el vacío después del importado (orden de rutas). | `tlania-import` borra antes de `reconstruct -P` los buzones vacíos que creó y que llevan el nombre de un buzón importado; `compare.sh` marca L5. |
| FX-34 (R16) | XMPP pasaba ya en el ensayo (las líneas `not-authorized` son las pruebas negativas). "asterisk tables identical": solo cambia `asterisk.admin`: `need_reload` quedaba `true` tras la importación porque `retrieve_conf` llama a `needreload()` después de que la importación lo pusiera en `false`; la restauración aplica la configuración y lo deja en `false`. Aprovisionamiento: la etapa 11 de la batería busca en `/tftpboot` (ruta EL); en el destino el archivo se genera en `/srv/tftp` (`asterisk:asterisk`) y la descarga TFTP devuelve el mismo archivo. | `tlania-import` pone `need_reload = false` después de `retrieve_conf` y la recarga. La ruta de la batería (`tlaniaPBX/tests/real-server/11_services.sh`) queda pendiente de su dueño. |
| verify | Una importación más de una hora después de la exportación fallaba en `verify` (`astdb: 177 keys, manifest 180`): Asterisk borra al arrancar los contactos `/registrar/` caducados. | `verify` y R12 comparan las claves fuera de `/registrar/` cuando el total difiere. |

Resultado (b) en la repetición: R1-R10, R12-R15, R17 PASS; R11 SKIP; R16 FAIL solo por la etapa 11
(la restauración, importada antes de la corrección de `need_reload`, y `control_panel: live data
shows trunk2`, que espera una troncal que el origen (b) no tiene); R18 no se repitió (no hubo
exportación nueva).
