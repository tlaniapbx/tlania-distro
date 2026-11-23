# Manual de Tlania 0.1.0 alpha

Tlania es una distribución de central telefónica (PBX) con Asterisk 24 LTS sobre Debian 13
"trixie" amd64. Este manual explica cómo instalarla, ponerla en marcha, migrar los datos de un
sistema anterior y mantenerla al día.

> **Tlania 0.1.0 alpha es una prueba de concepto, no apta para producción.** Se publica solo en el
> canal de pruebas (`tlania-13-testing`). Úsela en laboratorio o en equipos de prueba.

Tlania se distribuye con paquetes de Debian 13; Tlania no es Debian ni está respaldada por el
proyecto Debian.

## Ruta rápida

1. Comprobar que el equipo cumple los [requisitos](01-requisitos.md).
2. [Descargar y verificar](02-descarga-y-verificacion.md) la imagen ISO.
3. [Instalar desde la ISO](03-instalacion-iso.md) (o con el [netinstall](04-netinstall.md) sobre
   un Debian 13 ya instalado).
4. Seguir el [primer arranque](06-primer-arranque.md): contraseñas, certificado y primer acceso web.
5. Revisar el [firewall](09-firewall-fail2ban-portknock.md), configurar [troncales](12-troncales.md)
   y extensiones, y leer los [límites conocidos](15-limites-conocidos.md).

## Índice

| # | Página | Para qué sirve | Estado |
|---|---|---|---|
| 1 | [Requisitos y hardware](01-requisitos.md) | CPU, memoria, disco, red | Pendiente de verificación |
| 2 | [Descarga y verificación](02-descarga-y-verificacion.md) | Clave de Tlania, firma y suma SHA-256 | Parcial (nombre y tamaño de la ISO pendientes) |
| 3 | [Instalación desde la ISO](03-instalacion-iso.md) | Instalador de Debian con los paquetes de Tlania | Pendiente de verificación |
| 4 | [Netinstall](04-netinstall.md) | Instalar sobre Debian 13 | Pendiente de verificación |
| 6 | [Primer arranque y primer acceso](06-primer-arranque.md) | Contraseñas, certificado, comprobaciones | Revisada |
| 7 | [Migración desde Issabel](07-migracion-desde-issabel.md) | `tlania-export` en el sistema antiguo, `tlania-import` en Tlania | Parcial (ensayo T18.5; Issabel 4/5 sin ensayar) |
| 8 | [Respaldo y restauración](08-respaldo-restauracion.md) | Copias de seguridad | Pendiente de verificación |
| 9 | [Firewall, fail2ban y portknock](09-firewall-fail2ban-portknock.md) | Seguridad de red | Revisada |
| 10 | [AppArmor](10-apparmor.md) | Estado de AppArmor y qué informar | Revisada |
| 11 | [Correo](11-correo.md) | Buzones, webmail, envío autenticado | Revisada |
| 12 | [Troncales](12-troncales.md) | Troncal PJSIP con una pasarela FXO | Pendiente de verificación |
| 13 | [WebRTC](13-webrtc.md) | Teléfonos en el navegador | Pendiente de verificación |
| 14 | [Actualizaciones](14-actualizaciones.md) | `apt`, canales y política de actualización | Revisada |
| 15 | [Límites conocidos](15-limites-conocidos.md) | Qué no incluye o no se probó en esta alfa | Revisada (se amplía con la fase 19) |

La página 5 (instalación remota) se eliminó: el instalador de Debian no ofrece el modo remoto que
describía. Los demás números se conservan para que los enlaces no cambien.

Notas de la versión: [`../release/notes-0.1.0-alpha.md`](../release/notes-0.1.0-alpha.md).
Política de actualizaciones: [`../release/updates.md`](../release/updates.md). Licencias y marcas:
[`../../LEGAL.md`](../../LEGAL.md).

## Convenciones

- Los comandos se ejecutan como `root` (o con `sudo`).
- `<servidor>` es la dirección IP o el nombre del equipo Tlania; `<IP-de-la-pasarela>` y valores
  similares se reemplazan por los de su red.
- Las contraseñas nunca se escriben en la línea de comandos (se verían en `ps`).
- Los nombres de paquetes, comandos, rutas y servicios son los de Tlania 0.1.0 alpha
  (`tlania-*`) sobre Debian 13 (por ejemplo `apache2`, `php8.4-fpm`, `mariadb`).
- Una página marcada **Pendiente de verificación** todavía describe la línea anterior del proyecto
  y no vale para Debian 13; el bloque del principio de esa página dice qué evidencia falta.

## Fuentes

| Dato | Fuente |
|---|---|
| Base Debian 13 "trixie" amd64 + Asterisk 24 LTS | `odd/tasks/tlania-debian13.md` D22 |
| Frase sobre Debian | `odd/tasks/tlania-debian13.md` D23 |
| "Tlania 0.1.0 alpha", prueba de concepto | `odd/tasks/tlania-debian13.md` D20 (heredada); `tlania-release/src/tlania.issue:1` |
| Solo el canal `tlania-13-testing` en la alfa | `odd/tasks/tlania-debian13.md` D21, D35; `tlania-release/src/tlania.sources:6-7` |
| Página 5 eliminada, 10 pasa a AppArmor, 7 pasa a migración | `odd/tasks/tlania-debian13/phase-20-publication.md` T20.1 (tabla por página) |
| Nombres de unidades de Debian | `tlania-config_helpers/platform/platform.d/debian13.conf:11-15` |

## Créditos

Tlania está basada en Issabel (y antes en Elastix). Modernización y distribución Tlania: Evert
Daniel Romero Garrido.

## Marcadores pendientes

Ninguno.
