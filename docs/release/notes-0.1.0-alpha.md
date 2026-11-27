# Tlania 0.1.0 alpha: notas de la versión

Fecha: `<<T20.7: fecha de publicación>>` · Versión: `<<T20.7: versión del producto>>` ·
Etiqueta: `<<T20.7: etiqueta>>` · Canal: `tlania-13-testing`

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
| Pruebas | En máquinas virtuales QEMU; las pruebas en el laboratorio, incluida una fila en un procesador físico x86-64-v2, están en curso (ver [Cómo se probó](#cómo-se-probó)) |
| Nombres | Todo lo que se llamaba `issabel` se llama `tlania` (paquetes, rutas, comandos, servicios, tablas) |
| Nube | Sin servicios de Issabel: Tlania no contacta servidores de Issabel |
| Migración | Desde Issabel: `tlania-export` en el sistema antiguo y `tlania-import` en un Tlania nuevo; no hay actualización en sitio |

## Versiones

La tabla siguiente se genera, no se escribe a mano: `tools/release/version-table.py` la lee del
`packages.tsv` de la raíz de la ISO publicada (recuentos de paquetes por origen y versiones de los
paquetes principales) y de las salidas de `asterisk -V`, `php -v`, `mariadb --version` y `uname -r`
de un sistema instalado desde esa ISO. La versión del producto, la etiqueta, el nombre de la ISO y
su suma SHA-256 salen de los mismos artefactos.

<<T20.7: tabla de versiones>>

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
  `tlania-system` (`tlania-helper dahdiconfig`), que valida cada valor.

## Correcciones de última hora

Corregido antes de la publicación, con efecto visible para quien usa el sistema:

| Área | Qué cambia |
|---|---|
| Webmail: descarga en ZIP | El complemento `zipdownload` de Roundcube solo se activa si el PHP de la interfaz web carga la extensión zip; `tlania-email-admin` recomienda `php8.4-zip`. Antes, cada petición del webmail escribía "php-zip extension is required" en el registro (`tlania-email-admin` 5.0.0.30) |
| Webmail: registros y adjuntos | Roundcube escribe sus registros en `/var/log/tlania-webmail` (5.0.0.28) y sube los adjuntos a `/var/lib/tlania-webmail/temp` (5.0.0.29), dos directorios en los que puede escribir el pool de php-fpm, que corre como `asterisk` |
| Migración: `tlania-import --rollback` | El punto de restauración guarda y restaura solo la tabla de nftables de Tlania, `table inet tlania`; las tablas de otros (redes de docker, reglas de iptables-nft, tablas propias del administrador) no se guardan ni se tocan (`tlania-framework` 5.0.0.47). Si la tabla guardada falta o está vacía, el rollback se niega y deja nftables como está, en lugar de borrar la tabla activa (5.0.0.48) |
| Respaldos: restaurar el correo | Restaurar un respaldo de la GUI en otro Tlania vuelve a fijar la entrada del administrador de Cyrus con la contraseña del sistema de destino; antes la restauración terminaba "failed" y no se podían crear cuentas de correo nuevas (`tlania-system` 5.0.0.38) |
| XMPP (prosody) sin `/etc/resolv.conf` | Prosody arranca aunque falte `/etc/resolv.conf` (instalación o arranque sin red): antes se reiniciaba cada 3 segundos hasta tener red; ahora resuelve con los servidores raíz de DNS hasta que se reinicia (`tlania-prosody-auth` 1.0.12; ver [Límites conocidos](#límites-conocidos)) |
| DAHDI | `/etc/dahdi`, `/etc/modprobe.d/dahdi.conf` y `/etc/wanpipe` quedan de `root`, y la página DAHDI de la interfaz web regenera `/etc/dahdi/system.conf` y escribe los archivos de módulos, las opciones de modprobe y `/etc/wanpipe/global.conf` a través del asistente privilegiado de `tlania-system`; si rechaza un cambio, la página lo muestra en un aviso (`tlaniapbx` 2.12.0.37, `tlania-system` 5.0.0.39; ver [Sistema](#sistema)). Sin probar con tarjetas (ver [Límites conocidos](#límites-conocidos)) |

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

En curso en el laboratorio (D-L181): las mismas pruebas de validación en las máquinas virtuales
del laboratorio, en paralelo con QEMU, incluida una fila en un procesador físico x86-64-v2. El
resultado final se escribe al publicar. Sin probar: tarjetas DAHDI, un procesador físico
x86-64-v1 e instalación desde una memoria USB.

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
- **Sin DAHDI en 0.1.0 alpha:** ninguna tarjeta telefónica (FXO/FXS, E1/T1) se ha probado con
  puertos reales; no se distribuye ningún paquete de controladores DAHDI y DAHDI no forma parte del
  metapaquete `tlania`. La página DAHDI de la interfaz web escribe los archivos de configuración de
  `root` a través del asistente privilegiado de `tlania-system`, también sin probar con una
  tarjeta. Use pasarelas SIP.
- **Sin probar:** proveedor SIP por Internet, correo hacia Internet, certificado de Let's Encrypt
  desde la interfaz web y la instalación desde una memoria USB en un equipo físico (las pruebas de
  instalación se hicieron en máquinas virtuales).
- **Hardware real en curso en el laboratorio (D-L181):** las pruebas con resultados registrados se
  hicieron en QEMU; la fila en un procesador físico x86-64-v2 está en curso en el laboratorio (ver
  [Cómo se probó](#cómo-se-probó)). No se ha probado un procesador físico x86-64-v1 y no se ha hecho
  ninguna llamada a la red telefónica pública.
- **Rollback de la importación:** `tlania-import --rollback` solo restaura la tabla `inet tlania` de
  nftables; las reglas de otros programas que cambien entre la importación y el rollback no vuelven
  a su estado anterior.
- **Restaurar un respaldo de la GUI en otro Tlania:** se conserva la contraseña del administrador
  de la interfaz web del sistema de destino; `tlania-import` (migración desde Issabel) pone la del
  sistema de origen salvo con `--keep-admin-password`.
- **XMPP tras un arranque sin red:** prosody resuelve nombres con los servidores raíz de DNS hasta
  que se reinicia (`sudo systemctl restart prosody`); solo afecta a las consultas de servidor a servidor.
- **Fuera de esta versión:** `callcenter`, `ai_assistant`, `addons`, `ledcontrol`.
- **GeoIP:** el filtrado por país necesita los datos GeoLite2 de MaxMind (clave gratuita).
- **Repositorio en línea:** se activa con la publicación (`<<T20.7: repositorio publicado>>`);
  hasta entonces `apt-get update` informa que falta el `Release` de `tlania-13-testing` y los
  sistemas instalados no reciben paquetes de Tlania en línea (los de Debian se actualizan igual).
- **Purgar Tlania:** `apt-get purge` conserva a propósito las bases de datos, las contraseñas, el
  certificado y los datos de Asterisk y del correo; la lista y cómo borrarlos está en el manual.

Lista completa: manual, [Límites conocidos](../manual/15-limites-conocidos.md); lista de trabajo
de esta versión, con la fuente de cada punto: [`known-limits-0.1.0-alpha.3.md`](known-limits-0.1.0-alpha.3.md).

## Descarga y verificación

| Archivo | SHA-256 |
|---|---|
| `<<T20.7: nombre de la ISO>>` | `<<T20.7: suma SHA-256 de la ISO>>` |

Descarga: `<<T20.7: URL de descarga>>`. Junto a la ISO se publican `SHA256SUMS` y su firma separada
`SHA256SUMS.asc`. Repositorio APT: `https://tlaniapbx.github.io/tlania-repo/debian`.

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
| Límites, comportamientos de Asterisk tras una actualización, corte de `install_amp`, formatos de la voz, purga, sin probar, validación en curso en el laboratorio | [`15-limites-conocidos.md`](../manual/15-limites-conocidos.md) |
| Tabla de versiones (recuentos por origen, versiones de los paquetes, netinst y snapshot de Debian, salidas del sistema instalado), versión del producto, etiqueta, nombre y SHA-256 de la ISO | `tools/release/version-table.py --fill` sobre el `packages.tsv` y la ISO publicados (`--run` con las salidas de un sistema instalado desde ella); la versión del producto es la del paquete `tlania-release`; `tests/release/version_table_test.sh` |
| Pool `tlania` de php-fpm como `asterisk`, socket `/run/php/tlania-fpm.sock` | `tlania-framework/additionals/etc/php/8.4/fpm/pool.d/tlania.conf` (D28) |
| NetworkManager | `tlania-system/debian/control` (Depends `network-manager`); `tlania-system/setup/paloSantoNetwork.class.php` (`nmcli`); `iso/lib/guest-checks.sh` (servicio activo); `docs/debian/README.md` (spike S-NET, D29) |
| CPU `qemu64`, `Nehalem` y anfitrión con BIOS, UEFI y UEFI con Secure Boot | `odd/tasks/tlania-debian13.md` L84 (matriz de la ISO en QEMU local); [`01-requisitos.md`](../manual/01-requisitos.md) |
| Arranque UEFI con `Device Error`; sin red, `<equipo>.localdomain` en lugar de `myhostname = <equipo>.UNKNOWN` | `odd/tasks/tlania-debian13/fixes.md` FX-07 (abierto), FX-08 (corregido: `iso/late/in-target.sh`, `iso/tests/preseed_test.sh`) |
| Zona horaria y estado del firewall en la migración | `docs/migration/known-limits.md` L8, L12 |
| Sesión de 24 minutos sin actividad | `odd/tasks/tlania-debian13.md` L172 (D-L172); `docs/release/known-limits-0.1.0-alpha.3.md` K12 |
| `/etc/dahdi`, `/etc/modprobe.d/dahdi.conf` y `/etc/wanpipe` de `root`, `tlaniapbx` 2.12.0.36, salvo `system.conf` | `odd/tasks/tlania-debian13/fixes.md` FX-109; `tlaniaPBX/debian/changelog` (2.12.0.35, 2.12.0.36, 2.12.0.37) |
| La página DAHDI escribe los archivos de `root` con `tlania-helper dahdiconfig` (`tlaniapbx` 2.12.0.37, `tlania-system` 5.0.0.39), que valida cada valor; aviso si rechaza | `odd/tasks/tlania-debian13/fixes.md` FX-110; `odd/tasks/tlania-debian13.md` L183; `tlaniaPBX/debian/changelog` (2.12.0.37); `tlania-system/debian/changelog` (5.0.0.39); `docs/release/known-limits-0.1.0-alpha.3.md` K25 |
| Sin DAHDI en 0.1.0 alpha, sin paquete de controladores, sin llamada a la red telefónica pública | `docs/release/known-limits-0.1.0-alpha.3.md` K1, K6, K25; D33; FX-110 |
| Webmail: `zipdownload`, `php8.4-zip`, `tlania-email-admin` 5.0.0.30 | `odd/tasks/tlania-debian13/fixes.md` FX-96; `tlania-email_admin/debian/changelog` (5.0.0.30) |
| Webmail: `/var/log/tlania-webmail` (5.0.0.28), `/var/lib/tlania-webmail/temp` (5.0.0.29) | `odd/tasks/tlania-debian13/fixes.md` FX-88, FX-89; `tlania-email_admin/setup/usr/lib/tlania-email/tlania-webmail-config` (líneas 20-32, 80-82) |
| Rollback solo con `table inet tlania` (`tlania-framework` 5.0.0.47); se niega con la tabla guardada ausente o vacía (5.0.0.48) | `odd/tasks/tlania-debian13/fixes.md` FX-106; `tlania-framework/debian/changelog` (5.0.0.47, 5.0.0.48); `docs/release/known-limits-0.1.0-alpha.3.md` K11 |
| Restaurar el correo: admin de Cyrus con la contraseña del destino (`tlania-system` 5.0.0.38); se conserva la contraseña de la GUI del destino; `--keep-admin-password` | `odd/tasks/tlania-debian13/fixes.md` FX-108; `odd/tasks/tlania-debian13.md` L175 (D-L175); `tlania-framework/additionals/usr/bin/tlania-import`; `docs/release/known-limits-0.1.0-alpha.3.md` K10 |
| Prosody arranca sin `/etc/resolv.conf` y resuelve con los servidores raíz hasta reiniciarse (`tlania-prosody-auth` 1.0.12); solo consultas de servidor a servidor | `odd/tasks/tlania-debian13/fixes.md` FX-111; `odd/tasks/tlania-debian13.md` L184; `tlania-prosody-auth/debian/changelog` (1.0.12); `docs/release/known-limits-0.1.0-alpha.3.md` K26 |
| Historial reescrito en los 23 repositorios; los commits firmados de origen conservan su SHA | `odd/tasks/tlania-debian13.md` L169, L171, L176, L177 |
| Pruebas en el laboratorio en curso, en paralelo con QEMU, con la fila en un procesador físico x86-64-v2 (redacción final en T20.7, desde `docs/installer/results.md`) | `odd/tasks/tlania-debian13.md` L181 (D-L181, sustituye a D-L163); `docs/release/known-limits-0.1.0-alpha.3.md` K2, K4 |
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

## Marcadores pendientes

| Marcador | Lo completa |
|---|---|
| Los marcadores T20.7 «tabla de versiones», «versión del producto», «etiqueta», «nombre de la ISO» y «suma SHA-256 de la ISO» | T20.7, sin escribirlos a mano: `python3 tools/release/version-table.py packages.tsv --iso <ISO publicada> --run <directorio de la ejecución> --fill docs/release/notes-0.1.0-alpha.md` imprime las notas completadas (falla si la ISO no es la que nombra `packages.tsv` o si no coincide con su `SHA256SUMS`); después esta sección queda en «Ninguno» |
| Los marcadores T20.7 «fecha de publicación», «URL de descarga» y «repositorio publicado» | T20.7, a mano, al publicar (no salen de ningún artefacto) |
