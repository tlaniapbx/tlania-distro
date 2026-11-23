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
| L5 | Cyrus 3 | El archivo de cuota del buzón cambia de formato y el número de buzones pasa de 1 a 2 en la instantánea. | Esperado por el cambio de versión; no afecta a los mensajes. |
| L6 | contrato `path-map.tsv` frente a `tlania-import` | `/srv/tftp`: los archivos quedaban `asterisk:asterisk`, el mapa decía `root:asterisk`. | Corregido (T18.5 D6): el mapa dice `asterisk:asterisk` para el contenido (endpointconfig2 copia los archivos de teléfonos como asterisk y el configurador escribe como asterisk); el directorio sigue `root:asterisk` 0775 (tmpfiles.d). |
| L7 | tlaniaPBX `install_amp` | `tlaniapbx_settings.description` cambia (los textos de la versión nueva) y `install_amp` añade la clave que falte (fuente (a): 240 → 241 filas). | Esperado; `compare.sh` no lo excluye todavía. |
| L8 | cortafuegos | El estado del cortafuegos del origen se conserva: con el cortafuegos del origen inactivo, las reglas importadas no se cargan en el destino. En el ensayo, la regla personalizada además quedó detrás del REJECT final (error del script del operador), así que R14 no se demostró. | Activar el cortafuegos en el origen o en el destino después de migrar y revisar el orden de las reglas. |
| L9 | fuente (c) | Sin ejecutar (ver arriba): dispositivos chan_sip, `Macro()` en dialplan personalizado, MyISAM, juego de caracteres antiguo, spool de Cyrus 2.4, iptables y astdb Berkeley quedan como candidatos sin confirmar. | — |
| L11 | tlania-prosody-auth tras la importación | Fuente (b): XMPP `not-authorized` en la etapa 11: Prosody (usuario `prosody`) no puede leer `acl.db`, que el framework y la importación dejan `asterisk:asterisk` 0640 desde T18.6 F6 (también en una instalación nueva). El fallo de port-knock de R14 no es de autorización (el toque se acepta y se registra): falta la regla nft porque el cortafuegos importado está inactivo (L8). | Corregido (T18.5 D4): el helper `prosodygroup` da a `acl.db` el grupo `prosody` (sin cambiar el modo) en el postinst de tlania-prosody-auth, cada vez que la GUI lo ejecuta y en el paso `services` de `tlania-import`, que además reconstruye el roster con los usuarios importados. Pendiente: una restauración de respaldo de la GUI (tlania-system) que reemplace `acl.db` deja el grupo `asterisk` hasta la siguiente ejecución de `prosodygroup`. |
| L10 | repositorio Tlania sin publicar | En el destino, `apt-get update` falla con el `tlania.sources` de fábrica hasta aplicar el paso previo a la publicación de `docs/release/updates.md`. | Solo afecta a los sistemas de prueba anteriores a T20.7. |

## Origen sin cambios (R18)

Fuente (b): `source_unchanged.sh` sobre 70 691 entradas. El control negativo (dos instantáneas sin
exportación) encontró cambios de un sistema vivo que la lista permitida no cubría (astdb, archivos de
llamada de las condiciones de horario, correo local de root, cursor de rsyslog, sockets de Cyrus) y,
alrededor de la exportación real, dos efectos de solo lectura de la propia exportación (índice de
memoria compartida `rpmdb.sqlite-shm` que reescribe `rpm -qa`, y el mtime de `/var/tmp`). Cada uno se
agregó a la lista con su motivo; con ella el control negativo y la comparación antes/después de la
exportación dan PASS. Ningún archivo de datos del origen cambió.
