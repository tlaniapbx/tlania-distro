# Límites conocidos de Tlania 0.1.0 alpha

Tlania 0.1.0 alpha es una **prueba de concepto, no apta para producción**. Esta página dice qué
problemas conocidos tiene esta alfa, qué no incluye, qué no se ha podido probar y cómo se validó
esta versión.

## Problemas conocidos de esta alfa

| Tema | Detalle |
|---|---|
| Corte durante la instalación de la PBX en el primer arranque | Si `install_amp` se interrumpe a mitad (por ejemplo, un corte de luz), el siguiente intento falla una vez (`Unknown Setting`); el reintento siguiente termina bien. El primer arranque reintenta solo ([Primer arranque](06-primer-arranque.md)) |
| El primer arranque reintenta sin límite un paso que falla | Mientras quede un marcador en `/var/lib/tlania-firstboot/`, cada arranque reintenta el paso que falló, sin límite de intentos: la contraseña del administrador de Cyrus, la contraseña del administrador web y los scripts de base de datos que quedaron en `/var/spool/tlania-mysqldbscripts` (solo la instalación de la PBX se abandona tras 3 intentos). Si falla la creación del certificado, se avisa en la consola, pero no se reintenta. Mientras falle el paso de las contraseñas, el firewall de Tlania queda sin activar y, en una instalación desatendida, `/etc/tlania-firstboot.answers` (dueño `root`, modo `0600`, contraseñas en texto plano) sigue en el disco; se borra cuando el primer arranque termina. Para recuperarse: revise `journalctl -u tlania-firstboot` y los mensajes de la consola (tty1), corrija la causa y reinicie; el siguiente arranque completa solo lo que falta. Los scripts de base de datos se pueden reintentar con `sudo tlania-admin-passwords --apply-spool`. Cuando `/var/lib/tlania-firstboot/` queda vacío, el primer arranque terminó; solo entonces cambie las contraseñas con `sudo change-passwords` (antes, el siguiente arranque vuelve a fijar el paso pendiente) ([Primer arranque](06-primer-arranque.md#si-algo-falla)) |
| Primer arranque a medias con `tlania-firstboot` 5.0.0.16 o anterior | Solo en sistemas instalados con una compilación anterior (alpha.2 o antes; esta versión lleva 5.0.0.19). Si un paso falló después de fijar la contraseña de MariaDB, esas versiones daban el primer arranque por terminado y la contraseña del administrador web nunca se fijaba (con 5.0.0.17 o anterior, tampoco la del administrador de Cyrus si falló ese paso). Actualizar el paquete no lo corrige: fije las contraseñas con `sudo change-passwords`, que cambia la de root de MariaDB, la del administrador de Cyrus y la del administrador web |
| Actualizar un sistema instalado desde alpha.2 o rc1: Roundcube | En esos sistemas, una actualización de Roundcube (`roundcube-core`) podía dejar `dpkg` a medio configurar («Unsupported database driver») y cada `apt-get` posterior terminaba con error. Corregido en `tlania-email-admin` 5.0.0.37 y 5.0.0.38. En un sistema afectado: instale `tlania-email-admin` 5.0.0.38 o posterior y después ejecute `sudo dpkg --configure -a` |
| Voz de Tania (locuciones en español) | Generada con ElevenLabs con un plan de pago que permite redistribuir el audio (atribución en el paquete `tlania-sounds-es-mx`). Las locuciones `.wav` y `.sln16` del set no se incluyen; los tonos y silencios solo existen en GSM ([Primer arranque](06-primer-arranque.md#idioma)) |
| Arranque UEFI desde el CD | En el primer arranque UEFI desde el CD, el firmware a veces no lee el cargador del disco («Device Error») y el instalador no aparece. Reiniciar el equipo lo resuelve: el siguiente intento arranca normal ([Instalación desde la ISO](03-instalacion-iso.md#si-algo-falla)) |
| Instalación sin red | Si se instala con la red desactivada, el instalador no pregunta el dominio y el equipo queda como `<equipo>.localdomain` (en `/etc/hosts`, en `myhostname` de Postfix y en `/etc/mailname`). Sirve para el correo local, pero no para enviar a Internet: antes, fije el nombre completo con `sudo postconf -e myhostname=<nombre.completo>` y `sudo systemctl reload postfix` ([Correo](11-correo.md)) |
| XMPP (prosody) tras un arranque sin red | Si el equipo arranca sin red, prosody usa los servidores raíz de DNS (root hints) para resolver nombres hasta que se reinicia, porque lee la configuración de DNS una sola vez al iniciar. Afecta solo a las consultas de servidor a servidor. Cuando la red esté disponible, reinícielo con `sudo systemctl restart prosody` |
| Sin actualización en sitio | No hay actualización en sitio desde Issabel: los datos pasan con exportación e importación a un Tlania nuevo; el sistema antiguo solo se lee ([Migración](07-migracion-desde-issabel.md)) |
| Entre compilaciones alpha | No se promete otra ruta de actualización que `apt full-upgrade`; una compilación alpha puede exigir reinstalar ([Actualizaciones](14-actualizaciones.md)) |
| API REST (`pbxapi`) | Las escrituras (crear extensiones, troncales o rutas entrantes) fallan en PHP 8 y una extensión puede quedar a medio crear. Configure desde la interfaz web ([fallas de la interfaz](ui/FALLAS.md), F-004). Reparado en la rama `fix/pbxapi-php8-writes` de `tlania-framework`, todavía no incluida en la ISO |
| Aviso «intente más tarde» | Cuando no hay troncal libre se oye «todos los circuitos están ocupados» y después silencio: el plan de marcado pide `pls-try-call-later`, que no existe (F-005). Reparado en la rama `fix/pbx-busy-prompt-name` de `tlaniaPBX`, todavía no incluida en la ISO |
| `apt-get update` antes de publicar el repositorio | Hasta que se publique el repositorio de Tlania con la primera versión no existe ninguna suite en `https://tlaniapbx.github.io/tlania-repo/debian`: `apt-get update` informa que falta el `Release` de `tlania-13-testing` y sale con error. Los paquetes de Debian se actualizan igual. Es lo esperado y se corrige solo al publicar; mientras tanto, la estrofa `tlania-13-testing` de `/etc/apt/sources.list.d/tlania.sources` se puede poner en `Enabled: no` y volver a `Enabled: yes` (o activarla desde **Sistema → Canal Beta**) después de la publicación ([Actualizaciones](14-actualizaciones.md)) |

## DAHDI en 0.1.0 alpha

- **Experimental: una tarjeta probada con una línea.** La ISO instala `tlania-dahdi`, que trae
  los controladores DAHDI (se compilan durante la instalación, sin conexión), sus herramientas y
  el módulo de Asterisk. En el laboratorio, una Digium TDM410 se detectó y sus cuatro puertos FXO
  quedaron configurados, también después de reiniciar. Con la alpha.4 se conectó una línea
  analógica a un puerto: una llamada saliente a un celular, por una troncal DAHDI creada desde
  la interfaz web, sonó en el teléfono de destino, y `fxotune` dejó los cuatro puertos con los
  valores de fábrica, que eran los de menor eco. Las llamadas entrantes por la línea y las tarjetas
  digitales (E1/T1) no se han probado: pruebe su línea con una llamada antes de depender de ella.
- **La línea analógica no avisa cuándo contestan.** En cuanto termina de marcar, la central da la
  llamada por contestada: el reporte de llamadas la marca como contestada y cuenta su duración
  desde ese momento, aunque nadie conteste. Tómelo en cuenta si cobra o mide llamadas por la línea
  analógica.
- **No pulse Habilitar en *Config Hardware DAHDi*.** La ventana que abre ese módulo de la interfaz
  web ofrece habilitar la escritura de la configuración; si se acepta, sobrescribe
  `chan_dahdi.conf` y `system.conf`, de los que depende `tlania-dahdi`. Deje **Deshabilitar**.
- **El núcleo no se actualiza solo con DAHDI instalado** ([Actualizaciones](14-actualizaciones.md)).
  Para actualizarlo: `sudo apt full-upgrade`, compruebe con `sudo dkms status` que `dahdi` figura
  para el núcleo nuevo y entonces reinicie. Las instalaciones hechas con la primera ISO que traía
  DAHDI reciben esta exclusión al actualizar `tlania-dahdi` a `0.1.0~alpha3+1`.
- Los archivos de configuración de DAHDI son de `root`: `/etc/dahdi` (salvo
  `/etc/dahdi/system.conf`), `/etc/modprobe.d/dahdi.conf` y `/etc/wanpipe`. Desde `tlaniapbx`
  2.12.0.37 con `tlania-system` 5.0.0.39, la página DAHDI de la interfaz web los escribe a través
  del asistente privilegiado de `tlania-system` (`tlania-helper dahdiconfig`), que valida cada
  valor; desde `tlaniapbx` 2.12.0.41 con `tlania-system` 5.0.0.42 también aplica la configuración
  de los puertos (`dahdi_cfg`) por ese asistente. Si el asistente rechaza un cambio o `dahdi_cfg`
  falla, la página lo muestra en un aviso. Este camino de escritura no se ha probado con una tarjeta.
- Con Secure Boot activo, los módulos DKMS firmados localmente necesitan registrar una clave MOK.
- Alternativa: pasarelas SIP ([Troncales](12-troncales.md)).

## Sin probar

| Área | Estado |
|---|---|
| Proveedor SIP por Internet | Sin probar |
| Correo hacia Internet | Sin probar (falta un relay de salida) |
| Migración desde Issabel 4 (CentOS 7) e Issabel 5 (Rocky Linux 8) | Mejor esfuerzo: la exportación se probó en contenedores; la importación desde esos sistemas no se ha ensayado ([Migración](07-migracion-desde-issabel.md#sistemas-de-origen)) |
| Tarjetas DAHDI | Una tarjeta analógica detectada y configurada; llamada saliente por una línea analógica probada; llamadas entrantes y tarjetas digitales sin probar ([DAHDI en 0.1.0 alpha](#dahdi-en-010-alpha)) |
| Certificado de Let's Encrypt desde la interfaz web | Sin probar ([WebRTC](13-webrtc.md#certificado)) |
| Grabación de la ISO en una memoria USB y arranque en un equipo físico | Sin probar; las pruebas de instalación se hicieron en máquinas virtuales |
| Procesador físico x86-64-v1 | Sin probar: el nivel x86-64-v1 solo se probó con una CPU emulada; el procesador físico x86-64-v2 del laboratorio pasó la instalación y las baterías ([Requisitos](01-requisitos.md#cpu)) |
| Instalación atendida desde la consola | Probada con la ISO de esta versión en máquinas virtuales (arranque UEFI). Si un diálogo del instalador falla, instale con el disco de respuestas ([Instalación desde la ISO](03-instalacion-iso.md)) |
| Llamadas a la red telefónica pública | Saliente por una tarjeta DAHDI probada; entrante y por un proveedor SIP sin probar |

<a id="validación-en-curso-en-el-laboratorio"></a>

## Validación de esta versión

Los paquetes se probaron en contenedores `debian:13`, en máquinas virtuales QEMU locales y en las
máquinas virtuales del laboratorio, incluida una fila en un procesador físico x86-64-v2
([Requisitos](01-requisitos.md#cpu)). Sobre la versión candidata que se publica salieron en verde:
la construcción desde cero dos veces con la misma lista de paquetes; la instalación desde la ISO
(BIOS y UEFI) con dos pasadas seguidas de la batería completa de pruebas del servidor real
(extensiones, llamadas, troncal, WebRTC, correo, port knock), las páginas web y sus pruebas
funcionales; la instalación sin red; la salida de red sin consultas a Issabel ni a terceros; la
actualización con `apt` desde un repositorio de prueba, que conserva datos y servicios; la
migración desde Issabel; tres reinicios y un corte de energía; respaldo y restauración en otro
sistema; y la tabla de procesadores probados. AppArmor: el recuento de denegaciones (ninguna nueva durante las baterías) vale en
las máquinas virtuales, no dentro de un contenedor ([AppArmor](10-apparmor.md)).

| Prueba | Cómo se hizo en esta versión |
|---|---|
| Prueba de resistencia de 24 horas | El generador de llamadas SIPp (una llamada corta a la prueba de eco cada 10 segundos) corre en el mismo servidor que se prueba, no en una máquina aparte: su memoria y su CPU cuentan en las mediciones del servidor y las llamadas no pasan por la red entre dos equipos. Resultado en un sistema instalado de rc2 (máquina virtual del laboratorio), 24 horas del 2026-11-29 17:03Z al 2026-11-30 17:03Z, con 289 muestras: 8640 de 8640 llamadas correctas y 0 fallidas; 0 unidades de systemd fallidas, 0 denegaciones de AppArmor y 0 errores fatales de PHP; el conjunto de reglas de nftables no cambió y logrotate se ejecutó. La memoria media de las últimas 6 horas frente a las horas 2 a 8 creció +0,3 % en asterisk, +6,2 % en mariadbd, 0 % en php-fpm y +3,9 % en apache2 (límite +10 % en cada uno); el aumento de mariadbd son páginas del búfer de InnoDB tocadas por los registros de llamadas (unos 4 kB por llamada, sin crecer sin llamadas), no una fuga. Una primera prueba se cortó en la muestra 135 al caer el servidor del laboratorio y no cuenta. |
| Instalación atendida desde la consola | Ejecutada con la ISO de esta versión en máquinas virtuales (arranque UEFI) |
| Integración continua | Con la integración continua de GitHub detenida, no se pudieron hacer la publicación de prueba de los paquetes, la conclusión de la integración continua de los commits de la versión ni la comparación de reproducibilidad con los paquetes construidos por ella; las dos construcciones desde cero las sustituyen para la construcción. No cambia nada en el sistema instalado |
| Actualización con `apt` contra el repositorio publicado | Se confirma con la publicación del repositorio |

## Componentes fuera de Tlania 0.1.0 alpha

| Componente | Motivo |
|---|---|
| `callcenter`, `ai_assistant`, `addons`, `ledcontrol` | Fuera de alcance de esta versión |
| Servicios en línea del proyecto original (registro, repositorio de módulos en línea, noticias) | Eliminados: Tlania no contacta servidores externos por su cuenta. Los módulos de la PBX se instalan y actualizan con `apt` |
| Perfiles de AppArmor propios | Ninguno en esta alfa; AppArmor queda como lo distribuye Debian |

## Comportamientos conocidos

| Tema | Detalle |
|---|---|
| GeoIP | El filtrado por país necesita los datos GeoLite2 de MaxMind (clave gratuita); sin ellos las reglas por país se omiten con un aviso y el resto del firewall carga |
| Asterisk tras una actualización | Nunca se reinicia solo: `needrestart -b` lo informa (`NEEDRESTART-SVC: asterisk.service`) y se reinicia a mano ([Actualizaciones](14-actualizaciones.md#reiniciar-asterisk-a-mano)) |
| Filtro antispam (SpamAssassin) | Las pruebas de red vienen apagadas: el filtro no consulta listas negras DNS ni otros servicios de terceros, que recibirían datos de cada mensaje. Las reglas locales, el filtro bayesiano y la lista automática de remitentes siguen puntuando, pero se detecta menos spam. Se pueden encender ([Correo](11-correo.md#filtro-antispam-spamassassin)) |
| Desinstalar un módulo | `remove` lo quita de la interfaz y conserva sus datos; solo `purge` los borra |
| Sesión de la interfaz web | La sesión del administrador vence tras 24 minutos sin actividad (valor por defecto de PHP en Debian); después se vuelve a iniciar sesión |

## Lo que queda después de purgar Tlania

`apt-get purge` de todos los paquetes de Tlania borra los paquetes, sus archivos y los datos de
sus módulos, pero conserva a propósito los datos y las contraseñas que se crearon durante el primer
arranque o con el uso de la central: un paquete solo borra lo que él mismo creó, y una
reinstalación los vuelve a usar.

| Qué queda | Contenido |
|---|---|
| Bases de datos MariaDB `asterisk`, `asteriskcdrdb`, `roundcube`, `roundcubedb`, `meetme` | configuración de la PBX, registro de llamadas, teléfonos, correo web, conferencias |
| (La base `endpointconfig` se borra al purgar `tlania-endpointconfig2`.) | |
| Usuarios MariaDB `asteriskuser@localhost` y `roundcube@localhost` | cuentas de acceso a esas bases |
| `/etc/tlania.conf`, `/etc/amportal.conf`, `/etc/tlaniapbx.conf` | contraseñas de la instalación |
| `/etc/ssl/tlania/*` | certificado y clave del sitio HTTPS |
| `/etc/sasldb2` | cuentas de correo (SASL) |
| `/etc/asterisk`, `/var/lib/asterisk`, `/var/spool/asterisk`, `/var/log/asterisk` | configuración, grabaciones, buzones de voz y registros de Asterisk |
| Buzones de Cyrus (`/var/spool/cyrus`, `/var/lib/cyrus`) | correo de los usuarios |
| Directorios vacíos `/root/.spamassassin`, `/srv/tftp`, `/usr/share/tlania`, `/var/www/db`, `/var/www/html` | sin contenido |

Si MariaDB ya estaba detenida o se quitó en la misma desinstalación, la purga no puede borrar las
bases de los módulos: lo avisa ("database … NOT deleted") y esas bases quedan con las demás de la
tabla.

La purga con `--autoremove` quita además dos rutas del sistema base, por paquetes de Debian que
se van con Tlania: `/etc/apparmor.d/disable` (se recupera con
`sudo apt-get install --reinstall apparmor`) y `/usr/lib/firmware/regulatory.db`, que solo se usa
con Wi-Fi (`sudo apt-get install wireless-regdb`).

Para borrarlo todo (no se puede deshacer; solo si no se quiere conservar nada):

```bash
sudo mariadb -e "DROP DATABASE IF EXISTS asterisk; DROP DATABASE IF EXISTS asteriskcdrdb;
  DROP DATABASE IF EXISTS endpointconfig; DROP DATABASE IF EXISTS roundcube;
  DROP DATABASE IF EXISTS roundcubedb; DROP DATABASE IF EXISTS meetme;
  DROP USER IF EXISTS 'asteriskuser'@'localhost'; DROP USER IF EXISTS 'roundcube'@'localhost';"
sudo rm -f /etc/tlania.conf /etc/amportal.conf /etc/tlaniapbx.conf /etc/sasldb2
sudo rm -rf /etc/ssl/tlania /etc/asterisk /var/lib/asterisk /var/spool/asterisk /var/log/asterisk \
  /var/spool/cyrus /var/lib/cyrus
```
