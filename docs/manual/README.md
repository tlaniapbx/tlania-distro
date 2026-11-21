# Manual de Tlania 0.1.0 alpha

Tlania es una distribución de central telefónica (PBX) basada en Issabel, construida para
AlmaLinux OS 10. Este manual explica cómo instalarla, ponerla en marcha, migrar desde Issabel y
mantenerla al día.

> **Tlania 0.1.0 alpha es una prueba de concepto, no apta para producción.** Se publica solo en el
> canal `testing`. Úsela en laboratorio o en equipos de prueba.

Tlania se distribuye con paquetes de AlmaLinux OS 10; Tlania no es AlmaLinux OS ni está
respaldada por la AlmaLinux OS Foundation.

## Ruta rápida

1. Comprobar que el equipo cumple los [requisitos](01-requisitos.md).
2. [Descargar y verificar](02-descarga-y-verificacion.md) la imagen ISO.
3. [Instalar desde la ISO](03-instalacion-iso.md) (o con el [netinstall](04-netinstall.md) sobre
   un AlmaLinux 10 ya instalado).
4. Seguir el [primer arranque](06-primer-arranque.md): contraseñas, firewall y primer acceso web.
5. Configurar [troncales](12-troncales.md) y extensiones; revisar los [límites conocidos](15-limites-conocidos.md).

## Índice

| # | Página | Para qué sirve |
|---|---|---|
| 1 | [Requisitos y hardware](01-requisitos.md) | CPU, memoria, disco, red |
| 2 | [Descarga y verificación](02-descarga-y-verificacion.md) | SHA-256 y firma con la clave de Tlania |
| 3 | [Instalación desde la ISO](03-instalacion-iso.md) | Modo texto (predeterminado) y gráfico |
| 4 | [Netinstall](04-netinstall.md) | Instalar sobre un AlmaLinux 10 existente |
| 5 | [Instalación remota](05-instalacion-remota.md) | `inst.rdp` (EL10 no tiene VNC) |
| 6 | [Primer arranque y primer acceso](06-primer-arranque.md) | Contraseñas, idioma, firewall |
| 7 | [Actualización desde Issabel](07-actualizacion-desde-issabel.md) | Escenarios soportados |
| 8 | [Respaldo y restauración](08-respaldo-restauracion.md) | Copias de seguridad |
| 9 | [Firewall, fail2ban y portknock](09-firewall-fail2ban-portknock.md) | Seguridad de red |
| 10 | [SELinux](10-selinux.md) | Modo `enforcing` y diagnóstico |
| 11 | [Correo](11-correo.md) | Buzones, webmail, envío autenticado |
| 12 | [Troncales](12-troncales.md) | Troncal PJSIP con una pasarela FXO (Grandstream GXW410x) |
| 13 | [WebRTC](13-webrtc.md) | Teléfonos en el navegador |
| 14 | [Actualizaciones](14-actualizaciones.md) | `dnf`, canales `stable` y `testing` |
| 15 | [Límites conocidos](15-limites-conocidos.md) | Qué no incluye o no se probó en esta alfa, sin DAHDI |

Notas de la versión: [`../release/notes-0.1.0-alpha.md`](../release/notes-0.1.0-alpha.md). Licencias y marcas:
[`../../LEGAL.md`](../../LEGAL.md).

## Convenciones

- Los comandos se ejecutan como `root`.
- `<servidor>` es la dirección IP o el nombre del equipo Tlania; `<IP-de-la-pasarela>` y
  valores similares se reemplazan por los de su red.
- Las contraseñas nunca se escriben en la línea de comandos (se verían en `ps`).
- Los nombres de paquetes, comandos, rutas y servicios son los de Tlania 0.1.0 alpha (`tlania-*`). Los
  documentos de laboratorio citados como fuente usan todavía los nombres de Issabel; la
  equivalencia está en `rename/map.tsv`.
- `<<T7.x>>`, `<<T11.7>>` y similares son marcadores de borrador: datos que se completan cuando
  terminan las tareas de la migración (fase 7), el repositorio (fase 8), las pruebas finales
  (fase 10) o la publicación (fase 11). Cada página los lista al final.

## Créditos

Tlania está basada en Issabel (y antes en Elastix). Modernización y distribución Tlania: Evert
Daniel Romero Garrido.
