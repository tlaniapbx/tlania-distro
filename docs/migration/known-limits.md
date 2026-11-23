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
| L1 | tlania-framework (sentencia M5p) + tlaniaPBX `install_amp` | Fuente (a): M5p deja `MODULE_REPO` vacío pero conserva `emptyok=0` del origen; `install_amp` (2.12.0.29, `tlaniapbx_settings_init`) construye `tlaniapbx_conf`, cuya validación llama a `__()`, que no existe fuera de la GUI: `PHP Fatal error: Call to undefined function __()` (`tlaniapbx_conf.class.php:1120`), paso `schema` fallido. | Defecto a corregir antes de publicar. Solución de laboratorio aplicada solo en el CT de prueba: `UPDATE tlaniapbx_settings SET emptyok=1 WHERE keyword='MODULE_REPO'` y volver a ejecutar `tlania-import` (reanuda y completa los pasos de datos). |
| L2 | tlania-framework `tlania-import` (paso `verify`) | Fuente (a): `roundcubedb.session` 0 filas frente a 50 del manifiesto (sesiones caducadas que Roundcube purga); la importación termina con código 1 aunque todos los datos se cargaron. | Defecto: `session` debe tratarse como tabla viva. Hasta entonces, revisar el informe: si es la única diferencia, los datos están completos. |
| L3 | destino Debian (Roundcube) | El destino tiene su propia base `roundcube` (paquete Debian) además de la importada `roundcubedb`; las preferencias y contactos de webmail importados no están en la base que usa Roundcube. | Límite conocido de v1. |
| L4 | tlania-email-admin / Cyrus en Debian | Fuente (b): el inicio de sesión IMAP de la cuenta importada falla en el destino porque Cyrus no ofrece STARTTLS en el puerto 143 (`imapd.conf` sin cambios desde la instalación); la cuenta existe en `/etc/sasldb2`. La etapa `mail` de la batería falla igual con una cuenta nueva creada en el destino (143/STARTTLS y 993). R13 no pasa. | Causa sin aislar (configuración del paquete frente a importación); comprobar el acceso IMAP después de migrar. |
| L5 | Cyrus 3 | El archivo de cuota del buzón cambia de formato y el número de buzones pasa de 1 a 2 en la instantánea. | Esperado por el cambio de versión; no afecta a los mensajes. |
| L6 | contrato `path-map.tsv` frente a `tlania-import` | `/srv/tftp`: los archivos quedan `asterisk:asterisk`, el mapa dice `root:asterisk` (desviación ya registrada en L35); `compare.sh` lo informa como FAIL. | Alinear el contrato o la herramienta. |
| L7 | tlaniaPBX `install_amp` | `tlaniapbx_settings.description` cambia (los textos de la versión nueva) y `install_amp` añade la clave que falte (fuente (a): 240 → 241 filas). | Esperado; `compare.sh` no lo excluye todavía. |
| L8 | cortafuegos | El estado del cortafuegos del origen se conserva: con el cortafuegos del origen inactivo, las reglas importadas no se cargan en el destino. En el ensayo, la regla personalizada además quedó detrás del REJECT final (error del script del operador), así que R14 no se demostró. | Activar el cortafuegos en el origen o en el destino después de migrar y revisar el orden de las reglas. |
| L9 | fuente (c) | Sin ejecutar (ver arriba): dispositivos chan_sip, `Macro()` en dialplan personalizado, MyISAM, juego de caracteres antiguo, spool de Cyrus 2.4, iptables y astdb Berkeley quedan como candidatos sin confirmar. | — |
| L11 | tlania-prosody-auth tras la importación | Fuente (b): la etapa 11 de la batería falla en XMPP (`STARTTLS + SASL PLAIN with the web password` → `not-authorized`) y el usuario de port-knock no se autoriza (R14). | Causa sin aislar; comprobar XMPP y port-knock después de migrar. |
| L10 | repositorio Tlania sin publicar | En el destino, `apt-get update` falla con el `tlania.sources` de fábrica hasta aplicar el paso previo a la publicación de `docs/release/updates.md`. | Solo afecta a los sistemas de prueba anteriores a T20.7. |

## Origen sin cambios (R18)

Fuente (b): `source_unchanged.sh` sobre 70 691 entradas. El control negativo (dos instantáneas sin
exportación) encontró cambios de un sistema vivo que la lista permitida no cubría (astdb, archivos de
llamada de las condiciones de horario, correo local de root, cursor de rsyslog, sockets de Cyrus) y,
alrededor de la exportación real, dos efectos de solo lectura de la propia exportación (índice de
memoria compartida `rpmdb.sqlite-shm` que reescribe `rpm -qa`, y el mtime de `/var/tmp`). Cada uno se
agregó a la lista con su motivo; con ella el control negativo y la comparación antes/después de la
exportación dan PASS. Ningún archivo de datos del origen cambió.
