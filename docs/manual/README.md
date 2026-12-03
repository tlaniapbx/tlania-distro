# Manual de Tlania 0.1.0-alpha.3

Tlania es una central telefónica IP (PBX) de software libre, en español, con Asterisk 24 LTS sobre
Debian 13 "trixie" amd64. Este manual explica cómo instalarla, ponerla en marcha, traer los datos
de un Issabel y mantenerla al día.

> **Versión alfa.** Tlania 0.1.0-alpha.3 es una prueba de concepto, no apta para producción. Se
> publica solo en el canal de pruebas (`tlania-13-testing`). Úsela en laboratorio o en equipos de
> prueba; los comentarios y reportes de errores son bienvenidos.

Tlania se distribuye con paquetes de Debian 13; Tlania no es Debian ni está respaldada por el
proyecto Debian.

## Ruta rápida

1. Compruebe que el equipo cumple los [requisitos](01-requisitos.md).
2. [Descargue y verifique](02-descarga-y-verificacion.md) la imagen ISO.
3. [Instale desde la ISO](03-instalacion-iso.md), o con el [netinstall](04-netinstall.md) sobre un
   Debian 13 ya instalado.
4. Siga el [primer arranque](06-primer-arranque.md): contraseñas, certificado y primer acceso web.
5. Revise el [firewall](09-firewall-fail2ban-portknock.md), configure [troncales](12-troncales.md)
   y extensiones, y lea los [límites conocidos](15-limites-conocidos.md).

¿Viene de Issabel? Instale primero un Tlania nuevo y siga la [migración](07-migracion-desde-issabel.md).

## Índice

| # | Página | Para qué sirve |
|---|---|---|
| 1 | [Requisitos y hardware](01-requisitos.md) | CPU, memoria, disco, red, puertos y telefonía analógica |
| 2 | [Descarga y verificación](02-descarga-y-verificacion.md) | Clave de Tlania, firma y suma SHA-256 de la ISO |
| 3 | [Instalación desde la ISO](03-instalacion-iso.md) | Instalador de Debian con los paquetes de Tlania, sin Internet |
| 4 | [Netinstall sobre Debian 13](04-netinstall.md) | Convertir un Debian 13 ya instalado en Tlania |
| 6 | [Primer arranque y primer acceso](06-primer-arranque.md) | Contraseñas, certificado, idioma y comprobaciones |
| 7 | [Migración desde Issabel](07-migracion-desde-issabel.md) | `tlania-export` en el sistema antiguo y `tlania-import` en Tlania |
| 8 | [Respaldo y restauración](08-respaldo-restauracion.md) | Copias de seguridad desde la interfaz web |
| 9 | [Firewall, fail2ban y portknock](09-firewall-fail2ban-portknock.md) | Seguridad de red |
| 10 | [AppArmor](10-apparmor.md) | Estado de AppArmor y qué informar |
| 11 | [Correo](11-correo.md) | Buzones, webmail y envío autenticado |
| 12 | [Troncales](12-troncales.md) | Troncal PJSIP con una pasarela FXO |
| 13 | [WebRTC](13-webrtc.md) | Teléfonos en el navegador |
| 14 | [Actualizaciones con `apt`](14-actualizaciones.md) | Canales, firma y política de actualización |
| 15 | [Límites conocidos](15-limites-conocidos.md) | Qué no incluye o no se ha probado en esta alfa |

No hay página 5: los números se conservan para que los enlaces no cambien.

## Guía de capacitación

Para quien administra la central sin ser técnico hay una guía aparte, paso a paso y con una
imagen por pantalla, que empieza en la instalación y explica cada opción de la PBX: la
[Guía de capacitación](../capacitacion/README.md), también en PDF
([`Tlania-capacitacion.pdf`](../capacitacion/Tlania-capacitacion.pdf)).

## Guía ilustrada de la interfaz web

Recorrido por cada pantalla de la interfaz web, con una imagen por pantalla. En las imágenes, los
cuadros rojos numerados señalan los controles; la lista numerada de debajo explica qué hace cada
uno, con el mismo número. Se hizo probando cada función en una central de laboratorio con la ISO de
esta versión; lo que falló o no se pudo probar está dicho en cada página y reunido en el registro de
fallas.

| Página | Qué cubre |
|---|---|
| [Menú Sistema](ui/01-sistema.md) | La cabecera común, Dashboard, applets, apagar, detector de hardware, respaldos, almacenamiento, red (parámetros, DHCP y ping), usuarios, grupos, permisos, idioma, fecha y hora, temas y moneda |
| [Mi extensión](ui/02-mi-extension.md) | Ajustes personales de la extensión de quien entró |
| [Extras](ui/03-extras.md) | Tlania Meet |
| [Menú PBX](ui/04-pbx-menu.md) | Configuración PBX, panel del operador, correo de voz, grabaciones, conferencia, configurador de endpoint, lotes y QR, y las herramientas (CLI de Asterisk, editor de archivos, Festival) |
| [Módulos de la PBX, de la A a la L](ui/05-pbx-modulos-a-l.md) | Extensiones, IVR, rutas entrantes, conferencias, DAHDI y los demás módulos de la a a la l |
| [Módulos de la PBX, de la M a la Z](ui/06-pbx-modulos-m-z.md) | Colas, troncales, rutas salientes, buzones de voz y los demás módulos de la m a la z |
| [Reportes](ui/07-reportes.md) | Reporte CDR, uso de canales, logs de Asterisk, reporte gráfico, resumen, llamadas perdidas y facturación |
| [Agenda](ui/08-agenda.md) | Calendario y libreta de direcciones |
| [Correo Electrónico](ui/09-correo.md) | Dominios, cuentas, relay, webmail, antispam, SMTP remoto, listas de correo, estadísticas y vacaciones |
| [Seguridad](ui/10-seguridad.md) | Auditoría, cortafuegos, puertos, lista blanca, port knocking, GeoIP y Fail2Ban |

Anexos de la prueba:

- [Mapa de la interfaz web](ui/map.md): todos los menús y páginas, con su ruta y el repositorio dueño del código.
- [Registro de fallas](ui/FALLAS.md): cada falla con sus pasos, la causa, el estado y lo que queda para la próxima ISO.
- [Ramas de reparación](ui/REPARACIONES.md): las correcciones hechas durante la prueba y cómo fusionarlas.
- [Informe de la prueba](ui/INFORME-PRUEBAS.md): alcance, cifras y lo que no se pudo probar.

## Este manual en PDF

El manual completo, con el tema de Tlania, portada, índice y figuras numeradas, está en
[`Tlania-manual.pdf`](Tlania-manual.pdf). Se genera con el mismo Markdown de estas páginas; para
reconstruirlo, desde la raíz del repositorio:

```
bash tools/manual-pdf/build.sh --check
```

La primera vez necesita red para instalar sus dependencias de Python en un entorno propio.

Notas de la versión: [`../release/notes-0.1.0-alpha.md`](../release/notes-0.1.0-alpha.md).
Política de actualizaciones: [`../release/updates.md`](../release/updates.md). Licencias y marcas:
[`../../LEGAL.md`](../../LEGAL.md).

## Convenciones

- Los comandos se ejecutan como `root` (o con `sudo`).
- `<servidor>` es la dirección IP o el nombre del equipo Tlania; `<IP-de-la-pasarela>` y valores
  similares se reemplazan por los de su red.
- Las contraseñas nunca se escriben en la línea de comandos (se verían en `ps`).
- Los menús de la interfaz web se escriben como **Menú → Submenú**, con el nombre que muestra la
  interfaz en español (el idioma por defecto) y, entre paréntesis, el de la interfaz en inglés.
  Algunos campos de formulario de la configuración de la PBX se citan en inglés; con la interfaz
  en español pueden aparecer traducidos.
- Los nombres de servicios son los de Debian 13: `apache2`, `php8.4-fpm`, `mariadb`, `asterisk`,
  `postfix`, `cyrus-imapd`.

## Créditos

Tlania está basada en Issabel 5 (Issabel Foundation), que a su vez deriva de Elastix y de
FreePBX 2.x. La voz de los mensajes en español es la de **Tania**, la VTuber mascota del proyecto.
Tlania es desarrollada por Evert Daniel Romero Garrido; el proyecto vive en
[github.com/tlaniapbx](https://github.com/tlaniapbx).
