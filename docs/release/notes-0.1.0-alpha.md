# Tlania 0.1.0 alpha: notas de la versión

Fecha: `2026-12-01` · Versión: `0.1.0-alpha.3` ·
Etiqueta: `v0.1.0-alpha.3` · Canal: `tlania-13-testing`

> **Tlania 0.1.0 alpha es una prueba de concepto, no apta para producción.** Úsela en laboratorio
> o en equipos de prueba. Puede tener errores conocidos (ver [Límites conocidos](#límites-conocidos))
> y cambios incompatibles en versiones siguientes.

Tlania es una distribución de central telefónica (PBX) de software libre basada en Issabel 5, con
Asterisk 24 LTS sobre Debian 13 "trixie" amd64. Se instala desde una ISO sin conexión a Internet o
con un netinstall sobre un Debian 13 ya instalado. Los datos de un Issabel existente pasan a un
Tlania nuevo con exportación e importación (ver [Migración desde Issabel](#migración-desde-issabel)).

Tlania se distribuye con paquetes de Debian 13; Tlania no es Debian ni está respaldada por el
proyecto Debian.

El proyecto vive en [github.com/tlaniapbx](https://github.com/tlaniapbx).

## Lo esencial

| Tema | Resumen |
|---|---|
| Base | Debian 13 "trixie" amd64 sin modificar; paquetes de Tlania en su propio repositorio APT firmado |
| Telefonía | Asterisk 24 LTS (pjproject 2.17 incluido) empaquetado por Tlania (`tlania-asterisk`), solo PJSIP; versión exacta en [Versiones](#versiones) |
| Voz | Mensajes en español de México con la voz de Tania (`tlania-sounds-es-mx`), español por defecto |
| Instalación | ISO sin red y netinstall sobre Debian 13 |
| Pruebas | En máquinas virtuales QEMU y del laboratorio, incluida una fila en un procesador físico x86-64-v2; la prueba de 24 horas de la rc2 sin fallos: 8640 de 8640 llamadas correctas, sin unidades fallidas, sin negaciones de AppArmor y sin errores fatales de PHP (ver [Cómo se probó](#cómo-se-probó)) |
| Nombres | Todo lo que se llamaba `issabel` se llama `tlania` (paquetes, rutas, comandos, servicios, tablas) |
| Nube | Sin servicios de Issabel: Tlania no contacta servidores de Issabel |
| Migración | Desde Issabel: `tlania-export` en el sistema antiguo y `tlania-import` en un Tlania nuevo; no hay actualización en sitio |

## Versiones

La tabla siguiente se genera, no se escribe a mano: `tools/release/version-table.py` la lee del
`packages.tsv` de la raíz de la ISO publicada (recuentos de paquetes por origen y versiones de los
paquetes principales) y de las salidas de `asterisk -V`, `php -v`, `mariadb --version` y `uname -r`
de un sistema instalado desde esa ISO. La versión del producto, la etiqueta, el nombre de la ISO y
su suma SHA-256 salen de los mismos artefactos.

<!-- generado por tools/release/version-table.py: no editar a mano -->
Paquetes de la ISO `tlania-0.1.0-alpha.3-amd64.iso` según `packages.tsv`:

| Origen | Paquetes |
|---|---|
| `debian` | 932 |
| `debian-security` | 35 |
| `tlania` | 39 |
| Total | 1006 |

| Componente | Paquete | Versión | Origen |
|---|---|---|---|
| Metapaquete de Tlania | `tlania` | `0.1.0~alpha3+1` | `tlania` |
| Versión del producto | `tlania-release` | `0.1.0~alpha3+1` | `tlania` |
| Asterisk | `tlania-asterisk` | `24.0.0-11` | `tlania` |
| PHP | `php8.4` | `8.4.28-1~deb13u1` | `debian-security` |
| PHP-FPM | `php8.4-fpm` | `8.4.28-1~deb13u1` | `debian-security` |
| MariaDB | `mariadb-server` | `1:11.8.9+ds-0+deb13u1` | `debian` |
| Núcleo | `linux-image-amd64` | `6.12.118-1` | `debian-security` |
| Roundcube | `roundcube` | `1.6.21+dfsg-0+deb13u1` | `debian-security` |
| Debian (base-files) | `base-files` | `13.8+deb13u8` | `debian` |
| Imagen base de Debian | netinst | `debian-13.8.0-amd64-netinst.iso` | — |
| Snapshot de Debian | — | snapshot.debian.org 20261123T160000Z, trixie Release Sat, 21 Nov 2026 09:15:44 UTC; trixie-security Release Mon, 23 Nov 2026 15:45:44 UTC | — |

Salidas del sistema instalado (ejecución `pve-vm205-card`):

| Comando | Salida |
|---|---|
| `asterisk -V` | `Asterisk 24.0.0` |
| `php -v` | `PHP 8.4.28 (cli) (built: Nov 18 2026 10:55:31) (NTS)` |
| `mariadb --version` | `mariadb from 11.8.9-MariaDB, client 15.2 for debian-linux-gnu (x86_64) using  EditLine wrapper` |
| `uname -r` | `6.12.118+deb13-amd64` |
<!-- fin de la tabla generada -->

Cada paquete `tlania-*` lleva su propia numeración; la versión del producto es la del paquete
`tlania-release`.

La etapa `alpha` se escribe con tilde en los paquetes (`0.1.0~alphaN` para `0.1.0-alpha.N`) para
que la versión estable `0.1.0` siempre se instale como actualización.

Lista completa de paquetes de la ISO con su origen: archivo `packages.tsv` en la raíz de la ISO.
`SOURCES.md`, en la misma raíz, indica dónde está el código fuente de cada uno.

## La voz de Tania

Los mensajes de voz en español de México, locutados con la voz de Tania, llegan como paquetes del
sistema desde su propio repositorio,
[tlania-sounds-es-mx](https://github.com/tlaniapbx/tlania-sounds-es-mx):
`tlania-asterisk-sounds-core-es` y `tlania-asterisk-sounds-extra-es`. Son más de 1,900 mensajes
(saludos, menús, buzón de voz, números, fechas y horas, conferencias, colas, avisos del sistema) en
los formatos que usan los teléfonos y proveedores (GSM, G.711 µ-law y A-law, G.722). Una
instalación nueva contesta en español (`defaultlanguage = es`); el inglés sigue disponible con
`tlania-asterisk-sounds-core-en`.

## Cambios incompatibles respecto de Issabel

### Nombres

| Antes (Issabel) | Ahora (Tlania) |
|---|---|
| Paquetes `issabel-*`, `issabelPBX`, `issabel-control-panel` | `tlania-*`, `tlaniapbx`, `tlania-control-panel` |
| `/etc/issabel.conf`, `/etc/issabelpbx.conf`, `/etc/asterisk/issabelpbx.conf`, `/etc/issabel.key` | `/etc/tlania.conf`, `/etc/tlaniapbx.conf`, `/etc/asterisk/tlaniapbx.conf`, `/etc/tlania.key` |
| `/usr/share/issabel`, `/var/lib/issabel`, `/var/log/issabel`, `/var/log/asterisk/issabelpbx.log` | `/usr/share/tlania`, `/var/lib/tlania`, `/var/log/tlania`, `/var/log/asterisk/tlaniapbx.log` |
| Comandos `issabel-*` (por ejemplo `issabel-admin-passwords`, `/usr/bin/issabel-helper`) | `tlania-*` (`tlania-admin-passwords`, `/usr/bin/tlania-helper`) |
| Servicios `issabel-firewall`, `issabel-portknock`, `issabel-firstboot`, `issabel-geoip-update.timer` | `tlania-firewall`, `tlania-portknock`, `tlania-firstboot`, `tlania-geoip-update.timer` |
| Tablas MariaDB `issabelpbx_settings`, `issabelpbx_log`, `issabelpbx_users`, `issabelpbx_users_settings` | `tlaniapbx_*` (`tlania-import` las renombra) |
| Tabla nftables `inet issabel`, jails `issabel-gui`, acción `nftables-issabel` | `inet tlania`, `tlania-gui`, `nftables-tlania` |
| Respaldos `issabelbackup-*.tar` | `tlaniabackup-*.tar` |
| AGI `issabel-tts.agi`, contexto `issabel-conference-booking` | `tlania-tts.agi`, `tlania-conference-booking` |

Revise los archivos propios (`/etc/asterisk/*_custom.conf`, scripts) que usen los nombres viejos:
`tlania-import` los copia sin editarlos y la exportación los informa en
`report/custom-dialplan.txt`. Lista
completa de nombres: `rename/map.tsv`.

### Sesiones

La cookie de sesión cambia de nombre (`tlaniaSession`) y las sesiones del sistema antiguo no se
migran: después de importar, todos los usuarios web inician sesión una vez más.

### Integraciones

| Cambio | Qué hacer |
|---|---|
| Espacio de nombres SOAP: `urn:tlania:webservices` (antes `cloud.issabel.org/webservices`) | Actualizar los clientes SOAP |
| Doble factor: el emisor del código TOTP pasa a "Tlania" | Nada: es solo la etiqueta; los códigos ya enrolados siguen siendo válidos |
| Agenda de los teléfonos: nombre "Tlania Phonebook - Internal" | Se actualiza al reaprovisionar |

### Funciones de Issabel eliminadas o desactivadas

| Función | En Tlania 0.1.0 alpha |
|---|---|
| Registro en la nube de Issabel (módulo de registro) | Eliminado |
| Registro de tarjetas en el applet de hardware de telefonía | Eliminado (detección local solamente) |
| Repositorio de módulos en línea (`MODULE_REPO`) e identificador de instalación | Vacío por defecto. Los módulos se instalan y actualizan con `apt`; la carga local de módulos sigue funcionando |
| Noticias del panel | Fuente de noticias configurable, por defecto las versiones de Tlania; se puede desactivar |
| Noticias y eventos de Issabel enviados a los teléfonos | Eliminados |
| Detección automática de IP pública (SIP NAT) | Requiere configurar `NAT_IP_DETECTION_URL` (vacío por defecto); la IP externa manual no cambia |
| Listas RBL (packetbl) | Desactivadas por defecto; lista configurable |
| Mapa GeoIP | Se calcula en el servidor con la base local (el navegador ya no consulta servicios externos). Es un mapa plano (jsVectorMap) en lugar del globo de amCharts |
| Diálogo de Patreon del primer arranque | Eliminado |

### Interfaz web

| Cambio | Qué hacer |
|---|---|
| Temas de administración reconstruidos sobre Bootstrap 3.4.1 con CSS propio de Tlania, sin el tema Neon (no redistribuible) | El aspecto puede variar. Las personalizaciones CSS que hagan referencia a archivos `neon-*` dejan de funcionar: rehágalas sobre los temas nuevos |
| Tema `farsi_rtl`: fuente Vazirmatn en lugar de IRANSans | Nada |
| Animaciones de GSAP reemplazadas por transiciones CSS; información emergente de los reportes con jQuery UI | Nada |
| Pie de página "Código fuente / Source code" con la versión del paquete en cada página del administrador de la PBX (`tlaniapbx`) | Nada: es el aviso de código fuente que exige la AGPL a sus módulos ([`LEGAL.md`](../../LEGAL.md)) |

### Sistema

- **Debian 13 y `apt`:** los paquetes de Tlania vienen de su repositorio APT firmado
  (`/etc/apt/sources.list.d/tlania.sources`, canal `tlania-13-testing`) y se actualizan con `apt`
  junto con los de Debian ([Actualizaciones](../manual/14-actualizaciones.md)).
- **Firewall:** el firewall de Tlania (nftables, tabla `inet tlania`) se activa en el primer
  arranque, junto con fail2ban y portknock
  ([Firewall, fail2ban y portknock](../manual/09-firewall-fail2ban-portknock.md)).
- **AppArmor:** queda como lo distribuye Debian; Tlania no añade perfiles propios en esta alfa
  ([AppArmor](../manual/10-apparmor.md)).
- **Servidor web:** Apache corre como `www-data` y la interfaz web corre en un pool propio de
  php-fpm (`tlania`, PHP 8.4) como usuario `asterisk`, por el socket `/run/php/tlania-fpm.sock`.
- **Red:** la administra NetworkManager (en lugar de `ifupdown`); las pantallas de red de la
  interfaz web trabajan sobre él.
- **Hardware:** cualquier procesador x86-64 de 64 bits (amd64); Asterisk se compila sin
  instrucciones de un modelo de CPU concreto, así que no se exige AVX ni un nivel x86-64-v2 o
  superior. Probado en máquinas virtuales con CPU genérica `qemu64` (x86-64-v1), `Nehalem`
  (x86-64-v2) y la CPU del anfitrión, con BIOS, UEFI y UEFI con Secure Boot
  ([Requisitos](../manual/01-requisitos.md)).
- **Sin chan_sip:** Asterisk 24 solo tiene PJSIP; las troncales y extensiones `chan_sip` se
  recrean como PJSIP ([equivalencias](../manual/12-troncales.md#equivalencias-chan_sip--pjsip)).
- **Asterisk tras una actualización:** nunca se reinicia solo; queda la marca «reinicio pendiente»
  y se reinicia a mano en una ventana sin llamadas.
- **Sesión de la interfaz web:** la sesión del administrador vence tras 24 minutos sin actividad
  (valor por defecto de PHP en Debian); después se vuelve a iniciar sesión.
- **Configuración de DAHDI:** `/etc/dahdi`, `/etc/modprobe.d/dahdi.conf` y `/etc/wanpipe`
  pertenecen a `root`. Antes el motor de la PBX los entregaba al usuario web, y `root` ejecuta o lee
  parte de su contenido; desde `tlaniapbx` 2.12.0.36 una actualización los devuelve a `root`, salvo
  `/etc/dahdi/system.conf`. Desde `tlaniapbx` 2.12.0.37 con `tlania-system` 5.0.0.39, la página
  DAHDI de la interfaz web escribe esos archivos a través del asistente privilegiado de
  `tlania-system` (`tlania-helper dahdiconfig`), que valida cada valor; desde `tlaniapbx` 2.12.0.41
  con `tlania-system` 5.0.0.42 también aplica la configuración de los puertos (`dahdi_cfg`) por ese
  asistente.

## Correcciones de última hora

Corregido antes de la publicación, con efecto visible para quien usa el sistema:

| Área | Qué cambia |
|---|---|
| Webmail: descarga en ZIP | El complemento `zipdownload` de Roundcube solo se activa si el PHP de la interfaz web carga la extensión zip; `tlania-email-admin` recomienda `php8.4-zip`. Antes, cada petición del webmail escribía "php-zip extension is required" en el registro (`tlania-email-admin` 5.0.0.30) |
| Webmail: registros y adjuntos | Roundcube escribe sus registros en `/var/log/tlania-webmail` (5.0.0.28) y sube los adjuntos a `/var/lib/tlania-webmail/temp` (5.0.0.29), dos directorios en los que puede escribir el pool de php-fpm, que corre como `asterisk` |
| Migración: `tlania-import --rollback` | El punto de restauración guarda y restaura solo la tabla de nftables de Tlania, `table inet tlania`; las tablas de otros (redes de docker, reglas de iptables-nft, tablas propias del administrador) no se guardan ni se tocan (`tlania-framework` 5.0.0.47). Si la tabla guardada falta o está vacía, el rollback se niega y deja nftables como está, en lugar de borrar la tabla activa (5.0.0.48) |
| Respaldos: restaurar el correo | Restaurar un respaldo de la GUI en otro Tlania vuelve a fijar la entrada del administrador de Cyrus con la contraseña del sistema de destino; antes la restauración terminaba "failed" y no se podían crear cuentas de correo nuevas (`tlania-system` 5.0.0.38) |
| XMPP (prosody) sin `/etc/resolv.conf` | Prosody arranca aunque falte `/etc/resolv.conf` (instalación o arranque sin red): antes se reiniciaba cada 3 segundos hasta tener red; ahora resuelve con los servidores raíz de DNS hasta que se reinicia (`tlania-prosody-auth` 1.0.12; ver [Límites conocidos](#límites-conocidos)) |
| DAHDI | `/etc/dahdi`, `/etc/modprobe.d/dahdi.conf` y `/etc/wanpipe` quedan de `root`, y la página DAHDI de la interfaz web regenera `/etc/dahdi/system.conf`, aplica la configuración de los puertos con `dahdi_cfg` y escribe los archivos de módulos, las opciones de modprobe y `/etc/wanpipe/global.conf` a través del asistente privilegiado de `tlania-system`. Si el asistente rechaza un cambio o `dahdi_cfg` falla, la página lo muestra en un aviso; antes `dahdi_cfg` fallaba sin avisar. El asistente no pierde módulos de `/etc/dahdi/modules`, conserva sus comentarios y rechaza un módulo repetido; la página omite, con un aviso, una opción de modprobe no válida en lugar de bloquear las demás (`tlaniapbx` 2.12.0.37 a 2.12.0.42, `tlania-system` 5.0.0.39 a 5.0.0.42; ver [Sistema](#sistema)). Sin probar con tarjetas (ver [Límites conocidos](#límites-conocidos)) |
| Correo: filtro antispam sin consultas a terceros | SpamAssassin ya no hace pruebas de red por defecto: no consulta listas negras DNS ni otros servicios de terceros, que reciben datos de cada mensaje. Las reglas locales, el filtro bayesiano y la lista automática de remitentes siguen puntuando, pero el filtro detecta menos spam. El administrador puede encender las pruebas de red en `/etc/spamassassin/tlania-network-tests.cf`; una actualización del paquete conserva su cambio (`tlania-email-admin` 5.0.0.32; manual, [Filtro antispam](../manual/11-correo.md#filtro-antispam-spamassassin)) |
| Actualizaciones: `apt-listchanges` sin red | `apt-listchanges` ya no descarga cada hora los registros de cambios de los paquetes desde el servidor de Debian (`metadata.ftp-master.debian.org`); al actualizar sigue mostrando los registros de cambios y las novedades que traen los paquetes (`tlania-release` 0.1.0~alpha3) |
| Teléfonos: menús en el idioma del sistema | Los menús que muestran los teléfonos aprovisionados (servicio XML de la agenda y los servicios del teléfono) usan el idioma configurado en el sistema, con el inglés como respaldo; antes salían siempre en inglés (`tlania-endpointconfig2` 5.0.0.23 y 5.0.0.24) |
| Instalación de módulos con MariaDB en marcha | Si MariaDB ya está en marcha cuando se instalan los módulos (instalación sobre un sistema en marcha), el SQL de un módulo que da permisos a la cuenta `asteriskuser` queda en cola hasta que el primer arranque crea esa cuenta, y se aplica entonces. Antes la instalación de `tlania-pbx` (conferencias) se deshacía y los módulos que dependen de su menú, como `tlania-control-panel`, quedaban pendientes para siempre (`tlania-framework` 5.0.0.49) |
| Webmail: actualización de Roundcube | Una actualización de Roundcube desde Debian (`roundcube-core`) ya no deja `dpkg` a medio configurar: antes su script de instalación fallaba ("Unsupported database driver") y cada `apt-get` posterior terminaba con error. `tlania-email-admin` registra la base de datos del webmail en la configuración de dbconfig-common, también cuando Roundcube y `tlania-email-admin` se instalan en la misma ejecución de apt, y la contraseña del webmail ya no aparece en una línea de comandos. En un sistema afectado: instale `tlania-email-admin` 5.0.0.38 y ejecute `sudo dpkg --configure -a` (`tlania-email-admin` 5.0.0.37 y 5.0.0.38) |
| Buzón de voz por SOAP | Las llamadas SOAP del buzón de voz (WSDL, con y sin autenticación) ya no devuelven el error HTTP 500 causado por un error fatal de PHP 8; las cinco operaciones responden con las mismas formas de antes (`tlania-pbx` 5.0.0.26) |
| Instalación nueva sin extensiones ni usuarios | Las páginas de reinicio de teléfonos, día/noche, gestión de usuarios, colas, teléfonos Digium, PIN de las rutas salientes y el tablero ya no escriben avisos de PHP ni fallan (TypeError) cuando todavía no hay dispositivos ni usuarios; cada recarga de la configuración tampoco (`tlaniapbx` 2.12.0.47 y 2.12.0.48) |
| Instalación de paquetes: bases de datos | `tlania-dbprocess`, `tlania-menumerge` y `tlania-menuremove`, que se ejecutan al instalar, actualizar o quitar un módulo, ya no crean bases de datos vacías de `root` cuando falta una; antes una base vacía podía tomarse por una existente y dejar sin crear las tablas del módulo (`tlania-framework` 5.0.0.55) |
| Interfaz web en español | Más páginas traducidas al español: inicio de sesión, doble factor, asistente y notificaciones; tablero, respaldos y canal beta; extensiones, usuarios, dispositivos, troncales, rutas, buzón de voz, DAHDI, reportes de llamadas, sígueme, directorio, respaldo de la PBX y otros módulos de la PBX; cuentas y dominios de correo; firewall, lista blanca y fail2ban; calendario y libreta de direcciones; configurador de teléfonos (`tlania-framework` 5.0.0.50, `tlania-system` 5.0.0.43, `tlania-pbx` 5.0.0.24, `tlaniapbx` 2.12.0.43 a 2.12.0.46, `tlania-email-admin` 5.0.0.31, `tlania-security` 5.0.0.25, `tlania-agenda` 5.0.0.16, `tlania-endpointconfig2` 5.0.0.23). Algunos textos siguen en inglés |

**Historial de los repositorios.** Antes de publicarlos, el historial de git de los 23 repositorios
del proyecto se reescribió para quitar datos personales y del laboratorio. El código y los paquetes
no cambian; cambian los identificadores de commit (SHA): un SHA citado en un documento anterior a
la publicación no existe en los repositorios públicos. Los commits firmados heredados de los
proyectos de origen conservan su SHA.

## Cómo se probó

En máquinas virtuales QEMU locales se probaron la instalación desde la ISO (BIOS, UEFI y UEFI con
Secure Boot; CPU `qemu64`, `Nehalem` y la del anfitrión), el netinstall sobre un Debian 13 recién
instalado, las baterías de pruebas del sistema instalado, la migración desde Issabel, respaldo y
restauración entre dos sistemas, reinicios y una prueba de funcionamiento continuo con llamadas.

En el laboratorio (D-L181): las mismas pruebas de validación en las máquinas virtuales del
laboratorio, en paralelo con QEMU, incluida una fila en un procesador físico x86-64-v2. Antes
de la versión candidata se hicieron ensayos generales con una ISO solo para el laboratorio,
construida con el código actual; no cuentan como resultado de la versión:

| Ensayo en el laboratorio | Resultado |
|---|---|
| Respaldo de la GUI y restauración en otro sistema recién instalado | Restauración sin errores, comprobaciones del destino sin fallos (cuentas de correo, acceso IMAPS con la cuenta del origen, buzones) y baterías verdes |
| Migración desde Issabel | Exportación, importación de los 11 pasos, comparación sin fallos, páginas web y baterías verdes |
| Reinicios | 3 reinicios y 1 corte de energía en reposo, sin fallos en las comprobaciones ni en las bases de datos |
| Instalación UEFI con la CPU del equipo anfitrión del laboratorio | Comprobaciones del sistema instalado y páginas web sin fallos |
| Instalación sin red | `apt` instala desde los repositorios del disco sin red; encontró el reinicio en bucle de XMPP corregido en [Correcciones de última hora](#correcciones-de-última-hora) |
| Salida de red con la batería completa | Ninguna consulta DNS a nombres de Issabel; encontró dos consultas a terceros (filtro antispam y `apt-listchanges`), corregidas en los paquetes; repetida con la rc2, sin consultas a terceros |

La primera versión candidata (rc1) se probó en el laboratorio y en QEMU: la construcción desde
cero dos veces con el mismo resultado, la instalación en dos máquinas virtuales del laboratorio
con dos pasadas de las baterías, la migración desde Issabel y cuatro filas de CPU del laboratorio
más una de QEMU salieron sin fallos. Las comprobaciones diferidas y la actualización con `apt`
encontraron tres defectos, corregidos en la segunda versión candidata (rc2; ver
[Correcciones de última hora](#correcciones-de-última-hora)).

La versión se validó sobre la rc2: construcción desde cero dos veces con la misma lista de
paquetes; instalación desde la ISO en dos máquinas virtuales del laboratorio (BIOS y UEFI) con dos
pasadas seguidas de todas las baterías sin fallos; instalación sin red; salida de red sin consultas
a Issabel ni a terceros; actualización con `apt` que conserva datos y servicios; migración desde
Issabel; tres reinicios y un corte de energía; respaldo y restauración en otro sistema; y las
filas de CPU en el procesador físico x86-64-v2 del laboratorio y en CPU emuladas, todas en verde.
Prueba de 24 horas con llamadas (el generador de llamadas corre en el mismo sistema probado),
rc2 en un sistema instalado, del 2026-11-29 17:03Z al 2026-11-30 17:03Z (289 muestras,
86398 s), con una llamada cada 10 s a la prueba de eco: 8640 de 8640 llamadas correctas y 0 fallidas;
0 unidades de systemd fallidas, 0 negaciones de AppArmor, 0 errores fatales de PHP, el conjunto de
reglas de nftables sin cambios y logrotate ejecutado. Memoria residente media de las últimas 6 horas
frente a las horas 2 a 8: asterisk +0,3 %, mariadbd +6,2 %, php-fpm 0 %, apache2 +3,9 % (límite
+10 % cada uno). El aumento de mariadbd son páginas del búfer de InnoDB tocadas por los registros de
llamadas (unos 4 kB por llamada, sin cambio sin llamadas); no es una fuga. Una primera prueba se
cortó en la muestra 135 por una caída del equipo del laboratorio y no cuenta.

Sin probar: llamadas por una tarjeta DAHDI (la tarjeta se detecta y se configura, pero no se hizo
ninguna llamada), tarjetas digitales (E1/T1), un procesador físico x86-64-v1 e instalación desde
una memoria USB. La instalación atendida desde la consola sí se probó con la ISO de esta versión.

## Migración desde Issabel

No hay actualización en sitio: los datos de un Issabel pasan a un **Tlania nuevo** en dos pasos, y
el sistema antiguo solo se lee, nunca se modifica. Volver atrás consiste en seguir usándolo.

1. Instale un Tlania nuevo (ISO o netinstall), complete el primer arranque y ponga la misma zona
   horaria que el sistema antiguo.
2. En el sistema antiguo, como `root`: `tlania-export --output /root/tlania-export --dry-run`
   (comprueba sin escribir nada) y después `tlania-export --output /root/tlania-export`. Con
   `--passphrase-file` la exportación sale cifrada.
3. Compruebe la exportación con `sha256sum -c SHA256SUMS` y cópiela al Tlania nuevo.
4. En Tlania, como `root`: `tlania-import --dry-run <directorio>` (imprime lo que haría sin cambiar
   nada), lea el informe y después `tlania-import <directorio>`.
5. `tlania-import --status` muestra los pasos de la importación; todos deben quedar en `done`.
6. Si algo sale mal, `tlania-import --rollback` vuelve al punto de restauración (bases de datos,
   archivos y la tabla `inet tlania` de nftables) y reinicia los servicios que estaban en marcha.

Se migran las bases de datos de la central, los ajustes de la interfaz web, los archivos propios
de `/etc/asterisk`, buzones de voz, grabaciones, correo, certificado, reglas del firewall y archivos
de aprovisionamiento de teléfonos. Las contraseñas internas de Tlania (MariaDB, AMI/ARI) no se
sustituyen. Lo que no se migra se informa en el reporte de la exportación y de la importación.

Requisitos, lista completa de lo que se migra, comprobaciones posteriores y solución de problemas:
manual, [Migración desde Issabel](../manual/07-migracion-desde-issabel.md).

## Límites conocidos

- **Prueba de concepto:** no apta para producción; solo en el canal `tlania-13-testing`.
- **El primer arranque reintenta sin límite:** mientras quede un marcador en
  `/var/lib/tlania-firstboot/`, cada arranque repite el paso que falló (contraseñas de los
  administradores de Cyrus y de la web, scripts de base de datos en cola); solo la instalación de
  la PBX se abandona tras 3 intentos. Mientras falle el paso de las contraseñas, el firewall de
  Tlania no se activa y, en una instalación desatendida, el archivo de respuestas (contraseñas en
  texto plano, solo legible por `root`) sigue en el disco. Revise `journalctl -u tlania-firstboot`
  y la consola, corrija la causa y reinicie; los detalles están en el manual.
- **Primer arranque a medias con una compilación anterior:** en un sistema instalado con
  `tlania-firstboot` 5.0.0.16 o anterior (alpha.2 o antes), un primer arranque que falló a mitad
  pudo dejar sin contraseña al administrador web o al de Cyrus, y actualizar el paquete no lo
  corrige: fíjelas con `sudo change-passwords`.
- **Actualizar desde alpha.2 o rc1:** si una actualización de Roundcube dejó `dpkg` a medio
  configurar, instale `tlania-email-admin` 5.0.0.38 y ejecute `sudo dpkg --configure -a` (ver
  [Correcciones de última hora](#correcciones-de-última-hora)).
- **Corte durante el primer arranque:** si la instalación de la PBX (`install_amp`) se interrumpe
  a mitad, el siguiente intento falla una vez (`Unknown Setting`) y el reintento termina bien; el
  primer arranque reintenta solo.
- **Arranque UEFI en máquinas virtuales:** con el firmware OVMF, el arranque desde la ISO a veces
  no lee el cargador (`Device Error`); reiniciar la máquina virtual lo resuelve.
- **Nombre del servidor de correo:** la instalación desde la ISO se hace sin red y el equipo
  queda como `<equipo>.localdomain` (Postfix `myhostname` y `/etc/mailname` incluidos). Antes de
  enviar correo hacia Internet, fije el nombre completo: `postconf -e myhostname=pbx.ejemplo.com`
  y `systemctl reload postfix`.
- **Sin actualización en sitio:** desde Issabel solo por exportación e importación a un Tlania
  nuevo. Entre compilaciones alpha no se promete otra ruta que `apt full-upgrade`; una compilación
  alpha puede exigir reinstalar.
- **Migración desde Issabel 4 y 5:** de mejor esfuerzo; la exportación se probó en contenedores y
  la importación desde esos sistemas no se ha ensayado.
- **Voz de Tania:** generada con ElevenLabs con un plan de pago que permite redistribuir el audio
  (atribución en el paquete `tlania-sounds-es-mx`). Las locuciones `.wav` y `.sln16` no se incluyen; los tonos y silencios
  solo existen en GSM.
- **Migración, zona horaria y firewall:** ponga en el Tlania nuevo la misma zona horaria que en el
  sistema antiguo antes de importar (el historial de llamadas guarda la hora local sin zona). El
  estado del firewall viaja con los datos: si estaba inactivo en el sistema antiguo, las reglas
  importadas no se cargan hasta activarlo.
- **Integración continua en el Gitea del proyecto:** el CI/CD de Tlania corre en un Gitea propio con `act_runner`,
  no en GitHub Actions (límite K32). Las pruebas de integración de los 22 repositorios y la reconstrucción de los
  paquetes de esta versión corrieron allí sobre los mismos commits, así que en GitHub no hay historial de ejecuciones
  ni insignias de CI.
- **Licencias pendientes de revisión:** el código PEAR bajo PHP-3.0 que forma parte de una obra GPL (el FSF
  considera esa licencia incompatible con la GPL) y los helpers de CodeIgniter (su licencia es el *CodeIgniter License Agreement*, cuya cláusula de
  indemnización la GPL no permite; la siguiente versión los reemplaza por los de CodeIgniter 3.x, bajo MIT),
  quedan como puntos de revisión abiertos (K33). Constan en `THIRD_PARTY.md` y en `debian/copyright`.
- **Paquetes de Asterisk no reproducibles bit a bit:** dos construcciones de los mismos fuentes dan sumas
  distintas en 5 paquetes. El paquete `tlania-asterisk-dahdi` de la ISO es el que construye la
  integración continua, que no depende de `libss7` ni de `libopenr2`, y se instala sin red; una construcción
  desde cero sí depende de ellas (K34).
- **DAHDI experimental, probado con una tarjeta y sin llamadas:** la ISO instala `tlania-dahdi`
  (controladores DAHDI compilados con DKMS, herramientas y el módulo de Asterisk) junto al
  metapaquete `tlania`. Con una Digium TDM410 en el laboratorio, el sistema detecta la tarjeta y
  configura sus cuatro puertos FXO; no se hizo ninguna llamada ni se conectó una línea, y las
  tarjetas digitales (E1/T1) no se han probado. Con DAHDI instalado, el núcleo no se actualiza
  solo (desde `tlania-dahdi` `0.1.0~alpha3+1`). No pulse **Habilitar** en la ventana de
  *Config Hardware DAHDi* de la interfaz web: sobrescribiría `chan_dahdi.conf` y `system.conf`,
  de los que depende `tlania-dahdi`. Pruebe su línea con una llamada antes de depender de ella.
- **Sin probar:** proveedor SIP por Internet, correo hacia Internet, certificado de Let's Encrypt
  desde la interfaz web y la instalación desde una memoria USB en un equipo físico (las pruebas de
  instalación se hicieron en máquinas virtuales).
- **Hardware:** la instalación y las baterías pasaron en el procesador físico x86-64-v2 del
  laboratorio; el nivel x86-64-v1 solo se probó con una CPU emulada (ver
  [Cómo se probó](#cómo-se-probó)). No se ha probado un procesador físico x86-64-v1 y no se ha hecho
  ninguna llamada a la red telefónica pública.
- **Instalación atendida:** todas las instalaciones de prueba de esta versión usaron el disco de
  respuestas; la instalación atendida desde la consola solo se probó una vez, con una ISO anterior,
  en una máquina virtual. Si un diálogo del instalador falla, instale con el disco de respuestas.
- **Prueba de 24 horas de esta versión:** el generador de llamadas SIPp corrió en el mismo sistema
  probado, no en otra máquina; su memoria y su CPU cuentan en las muestras y las llamadas no
  cruzaron una red entre dos equipos. Resultado: 8640 de 8640 llamadas correctas (ver [Cómo se probó](#cómo-se-probó)).
- **Validación pendiente:** con la integración continua de GitHub detenida, no se pudieron hacer
  la publicación de prueba de los paquetes, la conclusión de la integración continua de los
  commits de la versión ni la comparación de reproducibilidad con los paquetes construidos por
  ella; las dos construcciones desde cero las sustituyen para la construcción. No cambia nada en el
  sistema instalado.
- **Rollback de la importación:** `tlania-import --rollback` solo restaura la tabla `inet tlania` de
  nftables; las reglas de otros programas que cambien entre la importación y el rollback no vuelven
  a su estado anterior.
- **Restaurar un respaldo de la GUI en otro Tlania:** se conserva la contraseña del administrador
  de la interfaz web del sistema de destino; `tlania-import` (migración desde Issabel) pone la del
  sistema de origen salvo con `--keep-admin-password`.
- **Filtro antispam sin pruebas de red:** SpamAssassin no consulta listas negras DNS ni otros
  servicios de terceros, así que detecta menos spam que con ellas; el administrador puede
  encenderlas (manual, [Filtro antispam](../manual/11-correo.md#filtro-antispam-spamassassin)).
- **XMPP tras un arranque sin red:** prosody resuelve nombres con los servidores raíz de DNS hasta
  que se reinicia (`sudo systemctl restart prosody`); solo afecta a las consultas de servidor a servidor.
- **Fuera de esta versión:** `callcenter`, `ai_assistant`, `addons`, `ledcontrol`.
- **GeoIP:** el filtrado por país necesita los datos GeoLite2 de MaxMind (clave gratuita).
- **Repositorio en línea:** se activa con la publicación (`https://tlaniapbx.github.io/tlania-repo/debian`);
  hasta entonces `apt-get update` informa que falta el `Release` de `tlania-13-testing` y los
  sistemas instalados no reciben paquetes de Tlania en línea (los de Debian se actualizan igual).
- **Purgar Tlania:** `apt-get purge` conserva a propósito las bases de datos, las contraseñas, el
  certificado y los datos de Asterisk y del correo; la lista y cómo borrarlos está en el manual.

Lista completa: manual, [Límites conocidos](../manual/15-limites-conocidos.md); lista de trabajo
de esta versión, con la fuente de cada punto: [`known-limits-0.1.0-alpha.3.md`](known-limits-0.1.0-alpha.3.md).

## Descarga y verificación

| Archivo | SHA-256 |
|---|---|
| `tlania-0.1.0-alpha.3-amd64.iso` (1 505 886 208 bytes) | `aefd8b0a61bf52d98bab2a43d4d61ef1dadbffc9e87f0e47aa3b6a6f4e878256` |

Descarga: `https://github.com/tlaniapbx/tlania-distro/releases/tag/v0.1.0-alpha.3`. Junto a la ISO se publican `SHA256SUMS` y su firma separada
`SHA256SUMS.asc`. Repositorio APT: `https://tlaniapbx.github.io/tlania-repo/debian`.

### Esta ISO frente a las publicaciones anteriores de la alpha.3

La ISO de esta página es la **tercera** que se publica con la etiqueta `v0.1.0-alpha.3`. Conserva el nombre y la versión; cambia su contenido y, por tanto, su suma. Quien haya descargado una anterior debe volver a descargar y a verificar.

| ISO | SHA-256 | Paquetes | Qué cambió |
|---|---|---|---|
| Primera | `56ceea9477e614d805a77382c60b9e8e851423405ae457bd38e436191904b733` | 977 | — |
| Segunda | `12bfd971184f7f9c165fb8f62498780051e7e97b1e99f3915ebe8f8d64d4d6f6` | 1006 | DAHDI incluido |
| Esta | `aefd8b0a61bf52d98bab2a43d4d61ef1dadbffc9e87f0e47aa3b6a6f4e878256` | 1006 | El núcleo no se actualiza solo cuando DAHDI está instalado |

- **El núcleo queda fuera de las actualizaciones automáticas.** `tlania-dahdi` `0.1.0~alpha3+1` instala `/etc/apt/apt.conf.d/53tlania-dahdi-kernel`, que excluye `linux-image` y `linux-headers` de `unattended-upgrades`. La segunda ISO no lo traía: una actualización de seguridad del núcleo se habría instalado sola (DKMS recompila DAHDI, pero sin que el administrador lo decida). Si se desinstala `tlania-dahdi`, la exclusión solo desaparece con `sudo apt purge tlania-dahdi`. Los cinco paquetes de `tlania-release` pasan a `0.1.0~alpha3+1`; el `+1` es una revisión de empaquetado y el producto sigue siendo «Tlania 0.1.0 alpha». Ningún otro paquete cambia respecto de la segunda ISO. Quien instaló con la segunda ISO recibe la exclusión con `sudo apt update && sudo apt full-upgrade`.
- **DAHDI incluido.** Se instala el paquete `tlania-dahdi` (en el repositorio `tlania-release`), que arrastra `dahdi-dkms`, `dahdi-linux`, `dahdi`, `linux-headers-amd64` y `tlania-asterisk-dahdi`. La ISO lleva `dkms` y las cabeceras del kernel, así que el módulo se compila **sin conexión** durante la instalación. El paquete deja cargados los módulos, una unidad `tlania-dahdi.service` ordenada antes de Asterisk y un `chan_dahdi.conf` mínimo (solo si no existe uno). La unidad termina bien aunque no haya tarjeta. `libss7` y `libopenr2` no hacen falta.
- **Tamaño y contenido.** 1 505 886 208 bytes y 1006 paquetes (39 de Tlania, 932 de Debian, 35 de seguridad), 29 más que la primera, sin ninguno menos. La tercera tiene el mismo tamaño y los mismos 1006 paquetes.
- **Comprobado con una tarjeta.** Instalación atendida en una VM de Proxmox con una Digium Wildcard TDM410 asignada: sistema `running`, 0 unidades fallidas, `dahdi_scan` con el span 1 activo, alarmas `OK` y 4 puertos FXO, y 4 canales FXS Kewlstart en Asterisk; igual tras reiniciar. No se hizo ninguna llamada ni se descolgó hacia una línea telefónica (K6).
- **Procedencia.** La segunda ISO se construyó con la rama `release/alpha3-dahdi` de `tlania-distro` y con `tlania-dahdi` `0.1.0~alpha3` (`tlania-release` `32404e5`). Esta se construyó con la rama `release/alpha3-kernel-hold` de `tlania-distro` y con `tlania-release` `0.1.0~alpha3+1` (commit `36f976e`), todo **posterior** a la etiqueta `v0.1.0-alpha.3`, que **no se movió**: sigue en el commit `fa97c0ac11`. El árbol APT de `tlania-repo` conserva las versiones anteriores de los paquetes junto a las nuevas. Las dos ISO anteriores se conservan aparte como sustituidas.

Clave de firma de Tlania (`SHA256SUMS.asc`, paquetes y repositorio):

```
Primaria:          A6D2 4829 7AB2 E6CE E70A  5C5E 755F C777 9BC9 9E1A  (RSA-4096, vence 2031-11-20)
Subclave de firma: F612 2142 67D8 87A1 4FCB  03FA 8FB5 7350 DD0C F4F7  (RSA-4096, vence 2028-11-20)
```

Verificación paso a paso: manual, [Descarga y verificación](../manual/02-descarga-y-verificacion.md).

## Créditos

Tlania está basada en Issabel 5 (y antes en Elastix y FreePBX 2.x). Tlania es desarrollada por
Evert Daniel Romero Garrido. La voz de Tania fue generada con ElevenLabs a partir de una voz propia
del proyecto; los textos adaptan los mensajes originales de Asterisk (CC BY-SA 3.0). Licencias,
marcas y oferta de código fuente: [`LEGAL.md`](../../LEGAL.md).

## Fuentes

| Dato | Fuente |
|---|---|
| Esquema `0.1.0~alphaN` / `0.1.0-alpha.N`, organización `tlaniapbx`, voz de Tania (más de 1,900 mensajes, formatos), créditos | `README.md` (secciones "La voz de Tania", "Versiones", "Repositorios del proyecto", "Créditos") |
| Canal `tlania-13-testing`, `tlania.sources`, actualización con `apt` | [`14-actualizaciones.md`](../manual/14-actualizaciones.md) |
| URL del repositorio APT | `docs/release/repository.md` ("URL base") |
| Asterisk 24 LTS, pjproject 2.17 | `tlania-asterisk/sources/tlania-asterisk.sha256`; `tlania-asterisk/debian/changelog` |
| PHP 8.4 (`php8.4-fpm`) | [`docs/manual/README.md`](../manual/README.md) ("Convenciones") |
| MariaDB 11.8 | `docs/debian/README.md` (spike S-DB) |
| Límites, comportamientos de Asterisk tras una actualización, corte de `install_amp`, formatos de la voz, purga, sin probar, validación de esta versión | [`15-limites-conocidos.md`](../manual/15-limites-conocidos.md) |
| Tabla de versiones (recuentos por origen, versiones de los paquetes, netinst y snapshot de Debian, salidas del sistema instalado), versión del producto, etiqueta, nombre y SHA-256 de la ISO | `tools/release/version-table.py --fill` sobre el `packages.tsv` y la ISO publicados (`--run` con las salidas de un sistema instalado desde ella); la versión del producto es la del paquete `tlania-release`; `tests/release/version_table_test.sh` |
| Pool `tlania` de php-fpm como `asterisk`, socket `/run/php/tlania-fpm.sock` | `tlania-framework/additionals/etc/php/8.4/fpm/pool.d/tlania.conf` (D28) |
| NetworkManager | `tlania-system/debian/control` (Depends `network-manager`); `tlania-system/setup/paloSantoNetwork.class.php` (`nmcli`); `iso/lib/guest-checks.sh` (servicio activo); `docs/debian/README.md` (spike S-NET, D29) |
| CPU `qemu64`, `Nehalem` y anfitrión con BIOS, UEFI y UEFI con Secure Boot | `odd/tasks/tlania-debian13.md` L84 (matriz de la ISO en QEMU local); [`01-requisitos.md`](../manual/01-requisitos.md) |
| Arranque UEFI con `Device Error`; sin red, `<equipo>.localdomain` en lugar de `myhostname = <equipo>.UNKNOWN` | `odd/tasks/tlania-debian13/fixes.md` FX-07 (abierto), FX-08 (corregido: `iso/late/in-target.sh`, `iso/tests/preseed_test.sh`) |
| Zona horaria y estado del firewall en la migración | `docs/migration/known-limits.md` L8, L12 |
| Sesión de 24 minutos sin actividad | `odd/tasks/tlania-debian13.md` L172 (D-L172); `docs/release/known-limits-0.1.0-alpha.3.md` K12 |
| `/etc/dahdi`, `/etc/modprobe.d/dahdi.conf` y `/etc/wanpipe` de `root`, `tlaniapbx` 2.12.0.36, salvo `system.conf` | `odd/tasks/tlania-debian13/fixes.md` FX-109; `tlaniaPBX/debian/changelog` (2.12.0.35, 2.12.0.36, 2.12.0.37) |
| La página DAHDI escribe los archivos de `root` con `tlania-helper dahdiconfig` (`tlaniapbx` 2.12.0.37, `tlania-system` 5.0.0.39), que valida cada valor; aviso si rechaza; `dahdi_cfg` por el asistente (`tlaniapbx` 2.12.0.41, `tlania-system` 5.0.0.42); módulos, comentarios y repetidos (`tlania-system` 5.0.0.40, 5.0.0.41; `tlaniapbx` 2.12.0.38, 2.12.0.39); opciones de modprobe no válidas omitidas con aviso (2.12.0.38); avisos en español (2.12.0.42) | `odd/tasks/tlania-debian13/fixes.md` FX-110; `odd/tasks/tlania-debian13.md` L183, L184, L186; `tlaniaPBX/debian/changelog` (2.12.0.37 a 2.12.0.42); `tlania-system/debian/changelog` (5.0.0.39 a 5.0.0.42); `docs/release/known-limits-0.1.0-alpha.3.md` K25 |
| Filtro antispam: pruebas de red apagadas (`dns_available no`, `skip_rbl_checks 1`), puntuación local activa, cómo encenderlas, menor detección (`tlania-email-admin` 5.0.0.32) | `odd/tasks/tlania-debian13/fixes.md` FX-112; `odd/tasks/tlania-debian13.md` L187; `tlania-email_admin/debian/changelog` (5.0.0.32); [`11-correo.md`](../manual/11-correo.md#filtro-antispam-spamassassin); `docs/release/known-limits-0.1.0-alpha.3.md` K27 |
| `apt-listchanges` sin red (`no_network=true`), registros de cambios locales al actualizar (`tlania-release` 0.1.0~alpha3) | `odd/tasks/tlania-debian13/fixes.md` FX-113; `odd/tasks/tlania-debian13.md` L187; `tlania-release/debian/changelog` (0.1.0~alpha3) |
| Menús de los teléfonos en el idioma del sistema, inglés de respaldo (`tlania-endpointconfig2` 5.0.0.23, 5.0.0.24) | `tlania-endpointconfig2/debian/changelog` (5.0.0.23, 5.0.0.24); `tlania-endpointconfig2/tests/web_phonesrv_lang_test.php` |
| SQL de módulos que da permisos a `asteriskuser` en cola hasta que existe la cuenta; antes `tlania-pbx` (meetme) se deshacía y `tlania-control-panel` quedaba pendiente (`tlania-framework` 5.0.0.49) | `odd/tasks/tlania-debian13.md` L185, L187; `tlania-framework/debian/changelog` (5.0.0.49) |
| Páginas traducidas al español y versiones de cada paquete; quedan textos en inglés | `tlania-framework/debian/changelog` (5.0.0.50); `tlania-system/debian/changelog` (5.0.0.43); `tlania-pbx/debian/changelog` (5.0.0.24); `tlaniaPBX/debian/changelog` (2.12.0.43 a 2.12.0.46); `tlania-email_admin/debian/changelog` (5.0.0.31); `tlania-security/debian/changelog` (5.0.0.25); `tlania-agenda/debian/changelog` (5.0.0.16); `tlania-endpointconfig2/debian/changelog` (5.0.0.23); `odd/tasks/tlania-debian13.md` L187 (cobertura del español del 84 % al 87 %) |
| Primer arranque: reintentos sin límite (solo `install_amp` tras 3 intentos), firewall sin activar y archivo de respuestas en el disco mientras fallen las contraseñas; a medias con `tlania-firstboot` 5.0.0.16 o anterior, `sudo change-passwords`; la rc2 lleva 5.0.0.19 | `docs/release/known-limits-0.1.0-alpha.3.md` K28, K29; `odd/tasks/tlania-debian13/fixes.md` FX-116, FX-118; `tlania-firstboot/debian/changelog` (5.0.0.15 a 5.0.0.19); `lab/rc-commits.tsv` (a43b0f7) |
| Validación sobre la rc2 (desde cero dos veces, instalación BIOS y UEFI con dos pasadas, sin red, salida de red, actualización con `apt`, migración, reinicios, respaldo y restauración, filas de CPU); instalación atendida sin ejecutar en la rc2 | `odd/tasks/tlania-debian13.md` L192, L193; `docs/installer/results.md` («rc rows (T19.6)»); `docs/baseline/deb13/egress-lab-rc2.md`; `docs/baseline/deb13/battery-lab-rc2.md`; `docs/release/known-limits-0.1.0-alpha.3.md` K2, K8, P12, P13 |
| Prueba de 24 horas de la rc2 con el generador en el mismo sistema; resultado | `odd/tasks/tlania-debian13.md` L191 (D-L191 a), L192; `docs/release/known-limits-0.1.0-alpha.3.md` K30, P3 |
| Validación pendiente por la integración continua detenida (snapshot de prueba, conclusión de CI, comparación de reproducibilidad) | `odd/tasks/tlania-debian13.md` L189, L191, L192; `docs/release/known-limits-0.1.0-alpha.3.md` P11 |
| DAHDI experimental: tarjeta TDM410 detectada y configurada, sin llamada a la red telefónica pública; núcleo excluido de las actualizaciones automáticas | `docs/release/known-limits-0.1.0-alpha.3.md` K1, K6, K25; D33; FX-110 |
| Webmail: `zipdownload`, `php8.4-zip`, `tlania-email-admin` 5.0.0.30 | `odd/tasks/tlania-debian13/fixes.md` FX-96; `tlania-email_admin/debian/changelog` (5.0.0.30) |
| Webmail: `/var/log/tlania-webmail` (5.0.0.28), `/var/lib/tlania-webmail/temp` (5.0.0.29) | `odd/tasks/tlania-debian13/fixes.md` FX-88, FX-89; `tlania-email_admin/setup/usr/lib/tlania-email/tlania-webmail-config` (líneas 20-32, 80-82) |
| Rollback solo con `table inet tlania` (`tlania-framework` 5.0.0.47); se niega con la tabla guardada ausente o vacía (5.0.0.48) | `odd/tasks/tlania-debian13/fixes.md` FX-106; `tlania-framework/debian/changelog` (5.0.0.47, 5.0.0.48); `docs/release/known-limits-0.1.0-alpha.3.md` K11 |
| Restaurar el correo: admin de Cyrus con la contraseña del destino (`tlania-system` 5.0.0.38); se conserva la contraseña de la GUI del destino; `--keep-admin-password` | `odd/tasks/tlania-debian13/fixes.md` FX-108; `odd/tasks/tlania-debian13.md` L175 (D-L175); `tlania-framework/additionals/usr/bin/tlania-import`; `docs/release/known-limits-0.1.0-alpha.3.md` K10 |
| Prosody arranca sin `/etc/resolv.conf` y resuelve con los servidores raíz hasta reiniciarse (`tlania-prosody-auth` 1.0.12); solo consultas de servidor a servidor | `odd/tasks/tlania-debian13/fixes.md` FX-111; `odd/tasks/tlania-debian13.md` L184; `tlania-prosody-auth/debian/changelog` (1.0.12); `docs/release/known-limits-0.1.0-alpha.3.md` K26 |
| Historial reescrito en los 23 repositorios; los commits firmados de origen conservan su SHA | `odd/tasks/tlania-debian13.md` L169, L171, L176, L177 |
| Pruebas en el laboratorio, en paralelo con QEMU, con la fila en un procesador físico x86-64-v2 (redacción final en T20.7, desde `docs/installer/results.md`) | `odd/tasks/tlania-debian13.md` L181 (D-L181, sustituye a D-L163); `docs/release/known-limits-0.1.0-alpha.3.md` K2, K4 |
| Ensayos generales en el laboratorio con la ISO solo para el laboratorio (no son resultado de la versión): respaldo y restauración, migración, reinicios, instalación UEFI con la CPU del anfitrión, instalación sin red | `odd/tasks/tlania-debian13.md` L184 (respaldo y restauración: comprobaciones 9/0, batería verde), L185 (migración: importación 11/11, comparación 0 FAIL, páginas 84/0; reinicios: 3 reinicios y 1 corte, 28/0; VM 204 UEFI/anfitrión 44/0 y páginas 84/0; VM 203 sin red), D-L181 (L181) |
| Ensayo de salida de red: 0 consultas a `issabel.*`, dos nombres de terceros corregidos; repetido con la rc2 sin consultas a terceros | `odd/tasks/tlania-debian13.md` L187 (`lab/pve-egress.sh`, VM 204), L192; `odd/tasks/tlania-debian13/fixes.md` FX-112, FX-113; `docs/baseline/deb13/egress-lab-rc2.md`; `docs/release/known-limits-0.1.0-alpha.3.md` P10 |
| Qué se probó en QEMU: matriz de la ISO, netinstall, baterías, migración, respaldo y restauración, reinicios, funcionamiento continuo con llamadas | `odd/tasks/tlania-debian13.md` L84, L144, L164, L170, L175; `docs/installer/README.md` (matriz QEMU del netinstall) |
| Paquetes `tlania-asterisk-sounds-core-es`/`-extra-es` en `tlania-sounds-es-mx`; `defaultlanguage = es` | `tlania-asterisk/debian/changelog` (24.0.0-7, FX-29); `tlania-asterisk/tests/deb_metadata_test.sh` |
| Migración: `tlania-export`, `tlania-import`, `--dry-run`, `--passphrase-file`, `--status`, `--rollback`, qué se migra | [`07-migracion-desde-issabel.md`](../manual/07-migracion-desde-issabel.md) |
| Firewall nftables, fail2ban, portknock | [`09-firewall-fail2ban-portknock.md`](../manual/09-firewall-fail2ban-portknock.md) |
| AppArmor sin perfiles propios | [`10-apparmor.md`](../manual/10-apparmor.md); [`15-limites-conocidos.md`](../manual/15-limites-conocidos.md) |
| Tabla de nombres, cookie, AGI, contexto, agenda | `rename/map.tsv` (líneas 36-87) |
| SOAP, MODULE_REPO, registro, hardware, RBL, NAT, noticias, emisor TOTP | `odd/tasks/tlania-distro/phase-03-external-endpoints.md` T3.1-T3.11 |
| Temas sin Neon, Vazirmatn, GSAP, jQuery UI, jsVectorMap, pie "Código fuente / Source code" | `docs/baseline/licenses.md`; `odd/tasks/tlania-distro/phase-06-rename-execution.md` T6.6, T6.11 |
| `chan_sip` | [`12-troncales.md`](../manual/12-troncales.md#equivalencias-chan_sip--pjsip) |
| Clave de firma | `docs/release/key-rotation.md` |
| `packages.tsv`, `SOURCES.md`, `SHA256SUMS`, `SHA256SUMS.asc` | `iso/build-iso.sh`; [`02-descarga-y-verificacion.md`](../manual/02-descarga-y-verificacion.md) |
| Prueba de 24 horas de la rc2: llamadas, unidades, AppArmor, PHP, nftables, memoria | `soak.tsv` y `result.txt` del directorio de evidencia `<home>/d13/runs/rc2/t19.7/soak-20261129T170119Z-3879363` (fuera del repositorio) |

## Marcadores pendientes

| Marcador | Lo completa |
|---|---|
| Los marcadores T20.7 «tabla de versiones», «versión del producto», «etiqueta», «nombre de la ISO» y «suma SHA-256 de la ISO» | T20.7, sin escribirlos a mano: `python3 tools/release/version-table.py packages.tsv --iso <ISO publicada> --run <directorio de la ejecución> --fill docs/release/notes-0.1.0-alpha.md` imprime las notas completadas (falla si la ISO no es la que nombra `packages.tsv` o si no coincide con su `SHA256SUMS`); después esta sección queda en «Ninguno» |
| Los marcadores T20.7 «fecha de publicación», «URL de descarga» y «repositorio publicado» | T20.7, a mano, al publicar (no salen de ningún artefacto) |
