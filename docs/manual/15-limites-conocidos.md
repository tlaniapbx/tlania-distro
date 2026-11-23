# Límites conocidos de Tlania 0.1.0 alpha

Tlania 0.1.0 alpha es una **prueba de concepto, no apta para producción**. Esta página dice qué
problemas conocidos tiene esta alfa, qué no incluye, qué no se ha podido probar y qué falta por
validar en el laboratorio. Se amplía con los resultados de la validación final (fase 19).

## Problemas conocidos de esta alfa

| Tema | Detalle |
|---|---|
| Corte durante la instalación de la PBX en el primer arranque | Si `install_amp` se interrumpe a mitad (por ejemplo, un corte de luz), el siguiente intento falla una vez (`Unknown Setting`); el reintento siguiente termina bien. El primer arranque reintenta solo ([Primer arranque](06-primer-arranque.md)) |
| Voz de Tania (locuciones en español) | Generada con ElevenLabs; la confirmación de que el plan de la cuenta permite redistribuir el audio está pendiente (T20.3). Las locuciones `.wav` y `.sln16` del set no se incluyen; los tonos y silencios solo existen en GSM ([Primer arranque](06-primer-arranque.md#idioma)) |
| Sin actualización en sitio | No hay actualización en sitio desde Issabel ni desde la línea anterior de Tlania a Debian 13: los datos pasan con exportación e importación a un Tlania nuevo; el sistema antiguo solo se lee ([Migración](07-actualizacion-desde-issabel.md)) |
| Entre compilaciones alpha | No se promete otra ruta de actualización que `apt full-upgrade`; una compilación alpha puede exigir reinstalar ([Actualizaciones](14-actualizaciones.md)) |

## DAHDI: opcional y experimental

- DAHDI no forma parte del metapaquete `tlania`: es opcional, experimental y no bloquea la versión.
- El `dahdi-dkms` 3.1.0 de Debian 13 compila sobre el núcleo 6.12 y el controlador `wctdm24xxp`
  carga, pero **ninguna tarjeta se ha probado todavía** con puertos reales: la tarjeta del
  laboratorio no se pudo asignar a una máquina virtual (problema del equipo anfitrión).
- Con Secure Boot activo, los módulos DKMS firmados localmente necesitan registrar una clave MOK.
- Alternativa probada en la línea anterior: pasarelas SIP ([Troncales](12-troncales.md)).

## Sin probar

| Área | Estado |
|---|---|
| Proveedor SIP por Internet | Sin probar |
| Correo hacia Internet | Sin probar (falta un relay de salida) |
| Migración desde Issabel 5 (CentOS 7 / Rocky 8) | Mejor esfuerzo; las diferencias se documentan cuando termine el ensayo |
| Tarjetas DAHDI | Ver arriba |

## Validación pendiente en el laboratorio

Hasta ahora los paquetes se probaron en contenedores `debian:13` y en instalaciones automáticas
con QEMU. Lo siguiente solo se confirma en máquinas virtuales del laboratorio (fase 19):

- la batería completa de pruebas del servidor real (extensiones, llamadas, troncal, WebRTC, correo,
  port knock);
- AppArmor: dentro de un contenedor no está disponible, así que el recuento de denegaciones solo
  vale en una máquina física o virtual ([AppArmor](10-apparmor.md));
- la actualización con `apt` contra el repositorio publicado;
- los comportamientos conservados de la interfaz (panel de operador, configurador de teléfonos,
  grabaciones del sistema).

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
| Asterisk tras una actualización | Nunca se reinicia solo: queda la marca «reinicio pendiente» y se reinicia a mano |
| Desinstalar un módulo | `remove` lo quita de la interfaz y conserva sus datos; solo `purge` los borra |

## Lo que queda después de purgar Tlania

`apt-get purge` de todos los paquetes de Tlania borra los paquetes, sus archivos y los datos de
sus módulos, pero conserva a propósito los datos y las contraseñas que se crearon durante el primer
arranque o con el uso de la central: un paquete solo borra lo que él mismo creó, y una
reinstalación los vuelve a usar.

| Qué queda | Contenido |
|---|---|
| Bases de datos MariaDB `asterisk`, `asteriskcdrdb`, `endpointconfig`, `roundcube`, `roundcubedb`, `meetme` | configuración de la PBX, registro de llamadas, teléfonos, correo web, conferencias |
| Usuarios MariaDB `asteriskuser@localhost` y `roundcube@localhost` | cuentas de acceso a esas bases |
| `/etc/tlania.conf`, `/etc/amportal.conf`, `/etc/tlaniapbx.conf` | contraseñas de la instalación |
| `/etc/ssl/tlania/*` | certificado y clave del sitio HTTPS |
| `/etc/sasldb2` | cuentas de correo (SASL) |
| `/etc/asterisk`, `/var/lib/asterisk`, `/var/spool/asterisk`, `/var/log/asterisk` | configuración, grabaciones, buzones de voz y registros de Asterisk |
| Buzones de Cyrus (`/var/spool/cyrus`, `/var/lib/cyrus`) | correo de los usuarios |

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

## Fuentes

| Dato | Fuente |
|---|---|
| Fallo único tras `install_amp` interrumpido | `odd/tasks/tlania-debian13.md` L48 ("Open (queued)") |
| Sin actualización en sitio a Debian 13 | `odd/tasks/tlania-debian13.md` A8, D22; `odd/tasks/tlania-debian13/phase-18-migration.md:4` |
| Sin ruta prometida entre compilaciones alpha | `docs/release/updates.md:70-71` |
| DAHDI opcional, experimental, no bloqueante | `odd/tasks/tlania-debian13.md` D33; `odd/tasks/tlania-debian13/phase-16-apt-repo-release.md` T16.1 (metapaquete sin DAHDI) |
| `dahdi-dkms` 3.1.0 compila, `wctdm24xxp` carga, tarjeta sin asignar, MOK con Secure Boot | `docs/debian/spikes/S-DAHDI.md` (Resultado, Decisión) |
| Proveedor SIP y correo hacia Internet sin probar | `odd/tasks/tlania-debian13/phase-20-publication.md` T20.1 (filas 11 y 15) |
| Issabel 5 como mejor esfuerzo | `odd/tasks/tlania-debian13/phase-18-migration.md:4,227` |
| Pruebas en contenedores y QEMU; batería de laboratorio pendiente | `odd/tasks/tlania-debian13.md` L32, L42, L48; `phase-19-validation.md` T19.2 |
| AppArmor no disponible en contenedores | `docs/debian/spikes/S-APPARMOR.md:15-16`; `tlaniaPBX/tests/real-server/10_platform.sh:39,54` |
| Verificaciones diferidas de la interfaz | `odd/tasks/tlania-debian13/phase-19-validation.md:103` |
| Fuera de alcance | `odd/tasks/tlania-debian13.md` D14 |
| Sin servicios en línea; módulos con `apt` | `odd/tasks/tlania-debian13.md` D12; L30 (`MODULE_REPO` vacío) |
| AppArmor sin perfiles propios | `odd/tasks/tlania-debian13.md` D32 |
| GeoIP con GeoLite2 | `tlania-security/README.md:39-41` |
| Asterisk sin reinicio automático | `odd/tasks/tlania-debian13.md` D46 |
| `remove` conserva datos, `purge` los borra | `odd/tasks/tlania-debian13.md` D40 |
| Lo que queda después de purgar (contraseñas incluidas, a propósito) | `odd/tasks/tlania-debian13.md` D40; prueba de costura T15.5 (`tests/deb/seam.sh`, fases `purge-all` y `purge-order`); `docs/debian/packaging-guide.md` §5.11 |

## Marcadores pendientes

| Marcador | Lo completa |
|---|---|
| Lista final a partir de las condiciones de salida de la fase 19, frase sobre DAHDI con hardware, comportamientos conservados comprobados de nuevo | T19.2, T19.4, condiciones de salida de la fase 19 |
