<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Registro de fallas de la interfaz web

Fallas encontradas al probar la interfaz web de Tlania en la ISO: primero en la central de laboratorio 205, con tarjeta DAHDI, y desde el 2026-12-04 también en una segunda central sin tarjeta, con una troncal SIP hacia una pasarela. Cada falla lleva los pasos para reproducirla, lo observado, lo esperado, la imagen de evidencia, la causa (con archivo y línea cuando se conoce), la reparación y su estado. Este archivo se genera con `tools/manual-shots/failures_register.py` a partir de `fallas/*.md` y `fallas/gestion.json`; no se edita a mano.

**Estados.** *Reparada en rama*: la corrección existe, tiene prueba y se comprobó en la central de laboratorio, pero no estará en la ISO hasta que la rama se fusione a `main` (véase `REPARACIONES.md`). *Reparada en parte*: una parte está reparada y otra sigue abierta. *Abierta*: documentada para la próxima ISO. *No reproducible*: se vio una vez y no se pudo repetir.

**Gravedad.** Alta: pérdida de función, riesgo de datos, de seguridad o de privacidad, o bloqueo. Media: función degradada o contenido ilegible que afecta al uso. Baja: texto, ortografía o estética.

## Resumen

Total: **83** fallas (42 reparadas en rama, 1 reparada en parte, 39 abiertas, 1 no reproducible).
SEG-000 solo remite a F-001 y no se cuenta dos veces.

| Área | Total | Reparadas en rama | En parte | Abiertas | No reproducibles |
|---|---:|---:|---:|---:|---:|
| Transversal | 6 | 5 | 0 | 1 | 0 |
| Sistema | 12 | 3 | 0 | 9 | 0 |
| Mi extensión | 2 | 1 | 0 | 1 | 0 |
| Extras | 2 | 0 | 0 | 2 | 0 |
| Menú PBX | 4 | 3 | 0 | 1 | 0 |
| Módulos PBX a-l | 14 | 10 | 1 | 3 | 0 |
| Módulos PBX m-z | 13 | 5 | 0 | 8 | 0 |
| Reportes | 11 | 6 | 0 | 5 | 0 |
| Agenda | 3 | 1 | 0 | 2 | 0 |
| Correo | 4 | 2 | 0 | 2 | 0 |
| Seguridad | 12 | 6 | 0 | 5 | 1 |
| **Total** | **83** | **42** | **1** | **39** | **1** |

| Gravedad | Total | Reparadas en rama | En parte | Abiertas | No reproducibles |
|---|---:|---:|---:|---:|---:|
| Alta | 7 | 4 | 1 | 2 | 0 |
| Media | 23 | 17 | 0 | 6 | 0 |
| Baja | 53 | 21 | 0 | 31 | 1 |

## Para la próxima ISO

Lo que sigue abierto (o abierto en parte), de más a menos grave y agrupado por repositorio. Una falla que afecta a dos repositorios aparece bajo los dos.

### Prioridad alta

- **EXT-001** (tlania-extras): `index.php?menu=meet` — Permitir configurar la dirección de un MiroTalk propio, avisar al usuario y mantenerlo desactivado por defecto en instalaciones sin Internet.
- **PBA-004** (tlaniaPBX): Config Hardware DAHDi (`display=dahdi`) — Añadir a la ventana la advertencia sobre `tlania-dahdi` y decidir si el módulo debe ofrecer habilitar la escritura: hoy pulsar Habilitar sobrescribiría `chan_dahdi.conf` y `system.conf`.
- **PBZ-002** (tlaniaPBX): Todas las páginas del marco de la PBX — Incluir Font Awesome 4.7 y Noto Sans en `assets/` con su licencia y apuntar el encabezado a esos archivos; el test `no_external_endpoints_test.sh` ya existe.

### tlania-agenda

- **AGE-002** (baja): Libreta de Direcciones — Corregir la frase.
- **AGE-003** (baja): Libreta de Direcciones — Enviar el filtro por GET o actualizar la dirección.

### tlania-email_admin

- **COR-002** (baja): Vacaciones — Quitar el contorno y el recorte del enlace.
- **COR-004** (baja): Estadísticas — Investigar de dónde salen los datos y cuándo se actualizan.

### tlania-endpointconfig2

- **PBX-002** (baja): Configurador de Endpoint (`menu=endpoint_configurator`) — Añadir un indicador de carga.

### tlania-extras

- **EXT-001** (alta): `index.php?menu=meet` — Permitir configurar la dirección de un MiroTalk propio, avisar al usuario y mantenerlo desactivado por defecto en instalaciones sin Internet.
- **EXT-002** (baja): `index.php?menu=meet` — Ajustar el diseño del formulario.

### tlania-framework

- **MIE-002** (baja): `index.php?menu=userlist&action=edit_userExtension&rawmode=yes` — Cargar los estilos del tema en esa plantilla.
- **REP-005** (baja): Todas las páginas con selector de fecha — Cargar los nombres de mes del selector de fechas desde el idioma activo, o usar un formato numérico.
- **SIS-009** (baja): `/help/` (botón *Ayuda*) — Regenerar la ayuda con capturas nuevas; este manual puede ser la base.

### tlania-reports

- **REP-003** (baja): Reporte CDR — Revisar el relleno izquierdo de `.dataTables_length` y `.dataTables_info`.
- **REP-006** (baja): Reporte Gráfico — Limitar el alto del lienzo (por ejemplo `max-height` o la opción `maintainAspectRatio`).
- **REP-007** (baja): Reporte de Facturación — Cambiar el texto del aviso y su traducción.
- **REP-008** (baja): Facturación: Tarifas — Mostrar el motivo cuando la lista de troncales esté vacía y enlazar a *Configuración de Facturación*.

### tlania-security

- **SEG-005** (media): Fail2Ban > Administrador — Documentarlo en el manual y valorar que el primer arranque pida una red de confianza.
- **SEG-003** (baja): Reglas del cortafuegos (mensajes) — Quitar esos desplazamientos y comprobar que el mensaje se ve con la página desplazada.
- **SEG-004** (baja): Definir puertos, IPs bloqueadas, GeoIP KEY — Añadirlas al archivo de idioma `es` y corregir las erratas.
- **SEG-006** (baja): Mapa GeoIP — Mostrar un aviso con el enlace a GeoIP KEY.
- **SEG-007** (baja): Diálogo de reglas — Estilar `.chosen-container` y `.chosen-single` con los tokens.

### tlania-storage

- **SIS-008** (baja): `index.php?menu=storage` — Mensaje propio del módulo.

### tlania-system

- **SIS-006** (media): `index.php?menu=backup_restore` — Validar la selección y mostrar «Elija al menos una opción».
- **SIS-002** (baja): `index.php?menu=hardware_detector` — Quitar la altura fija o dejar que el panel crezca.
- **SIS-003** (baja): `index.php?menu=backup_restore` — Revisar el CSS de la barra del módulo.
- **SIS-004** (baja): `index.php?menu=ping` — Aplicar los estilos del tema al marco.
- **SIS-005** (baja): `index.php?menu=shutdown` — Rediseñar la pantalla con los componentes del tema.
- **SIS-007** (baja): `index.php?menu=backup_restore` — Quitar los componentes que no existen y comprobar que el respaldo no los pida.
- **SIS-010** (baja): `index.php?menu=dashboard`; `index.php?menu=group_permission` — Corregir la cadena, ocultar o resolver el applet de noticias y unificar el estilo de las casillas.

### tlaniaPBX

- **PBA-004** (alta): Config Hardware DAHDi (`display=dahdi`) — Añadir a la ventana la advertencia sobre `tlania-dahdi` y decidir si el módulo debe ofrecer habilitar la escritura: hoy pulsar Habilitar sobrescribiría `chan_dahdi.conf` y `system.conf`.
- **PBZ-002** (alta): Todas las páginas del marco de la PBX — Incluir Font Awesome 4.7 y Noto Sans en `assets/` con su licencia y apuntar el encabezado a esos archivos; el test `no_external_endpoints_test.sh` ya existe.
- **F-003** (media): `/admin/config.php` abierto directamente (fuera del marco de Tlania) — Elegir la vía (inyectar el tema de Tlania en header.php o fijar BRAND_CSS_ALT_MAINSTYLE y BRAND_IMAGE_TANGO_LEFT).
- **PBA-007** (media): Config Hardware DAHDi (`display=dahdi`), `/etc/dahdi/system.conf` — Decidir la región de tonos por omisión: mx fijo o tomada del país de la instalación; la prueba dahdiconfig_default_language_test.php fija hoy us.
- **PBZ-001** (media): Cualquier módulo con lista a la derecha (`music`, `ringgroups`, `queues`, `parking`...) — Reservar margen derecho en el contenido mientras la lista está visible, o plegarla por debajo de 1500 px.
- **PBZ-005** (media): `display=recordings`, pestaña Subir grabación — Comprobar a mano si un usuario puede subir un archivo; si no, mostrar el campo en la pestaña de subida.
- **PBA-002** (baja): Configuración de extensiones (`display=extensionsettings`) — Mostrar un mensaje cuando la lista de extensiones esté vacía.
- **PBA-003** (baja): Módulos con panel lateral (Lista de bloqueo, Extensiones y otros) — Plegar el panel por defecto por debajo de cierto ancho, o reservarle una columna.
- **PBZ-003** (baja): `display=modules` — Añadir la traducción en el catálogo español y dejar que el test compare la cadena original.
- **PBZ-004** (baja): `display=restart`, `sipsettings`, `weakpasswords` — Quitar la capa en cuanto el marco carga, y mover el análisis de contraseñas a una llamada aparte.
- **PBZ-006** (baja): `display=managersettings` y otras — Corregir las cadenas en el catálogo español.
- **PBZ-007** (baja): `display=trunks&tech=PJSIP` — Copiar el nombre al campo interno o mejorar el mensaje.
- **PBZ-011** (baja): `display=trunks` (lista lateral) — Mostrar el nombre completo o recortarlo con «…» y un `title`.

## Detalle de las fallas

### Transversal

#### F-001 · alta · Reparada en rama

- **Página:** `index.php?menu=pbxadmin` (Configuración PBX)
- **Repositorio:** tlania-framework
- **Pasos:** 1. Entrar como administrador. 2. Abrir Configuración PBX de 3 a 5 veces seguidas en unos minutos.
- **Observado:** Cada apertura dejaba dos líneas `AH01797: client denied by server configuration` en el registro de errores de Apache (`/admin/index.cgi` e `index.pl`). Fail2Ban las contaba en la jaula `apache-auth` y **bloqueaba la dirección del propio administrador durante 12 horas** (pérdida total de acceso web, SSH y ping a la central desde ese equipo).
- **Esperado:** Abrir la página no debe generar errores ni bloqueos.
- **Evidencia:** Registro de Apache y de Fail2Ban del 2026-12-02 (entradas a las 00:02, 00:04 y 00:06 y bloqueo a las 00:06:50). Tras la reparación: 6 aperturas en un minuto sin ninguna línea nueva de `AH01797` y sin bloqueo.
- **Causa:** Apache **suma** las directivas `DirectoryIndex` de un mismo contexto en lugar de sustituirlas. La lista de Debian (`index.html index.cgi index.pl index.php ...`) quedaba delante de la nuestra, y `admin/.htaccess` empieza con `Deny from all`: `index.cgi` e `index.pl` no existen, pero caen bajo la denegación y producen el error. `tlania.conf` sí alcanza a `/admin`; la sospecha inicial de que no llegaba era falsa.
- **Reparación:** `DirectoryIndex disabled` antes de la lista propia, en `additionals/etc/apache2/conf-available/tlania.conf` de `tlania-framework`. Se deja la jaula `apache-auth` como está: protege de escáneres y la causa ya no se produce.
- **Estado:** Reparada en la rama `fix/ui-admin-directoryindex` de `tlania-framework` (commit `c964644`), con la comprobación nueva de `tests/web_dropins_test.sh`, que falla sobre `main` y pasa en la rama. Verificada en la central de laboratorio.

#### F-002 · media · Reparada en rama

- **Página:** Menú del usuario › Cambiar clave (`a.setadminpassword`, cualquier página)
- **Repositorio:** tlania-framework
- **Pasos:** 1. Con la ventana a 1366x900, abrir el menú del usuario (arriba a la derecha). 2. Elegir cambiar la clave.
- **Observado:** El diálogo «Cambiar clave de Tlania» mide 160 px: el formulario necesita 209 px y solo se ven 140; el botón «Actualizar» queda 20 px por debajo del borde y solo se alcanza desplazando dentro del diálogo, cosa que nadie ve.
- **Esperado:** El diálogo muestra los tres campos y el botón sin desplazarse.
- **Evidencia:** Medido en la central de laboratorio alpha.4 (2026-12-03): botón a 572 px, borde del diálogo a 552 px. Con 240 px: botón a 532 px, borde a 592 px.
- **Causa:** `ShowModalPopUP(arrData['title'], 380, 160, ...)` en `framework/html/libs/js/base.js:212` fija la altura; el contenido usa `top:40px; bottom:20px` (base.js:134-135).
- **Reparación:** Altura 240 en esa llamada (o calcularla del contenido).
- **Estado:** Reparada en la rama `fix/ui-change-password-dialog` de `tlania-framework` (commit `f030ed1`), con la comprobación nueva de `tests/theme_modal_test.sh`, que falla sobre `main` y pasa en la rama. Verificada en la central de laboratorio. Verificada de nuevo el 2026-12-04 en la segunda central de laboratorio (VM 110, alpha.4 reinstalada desde la ISO, con paquetes de laboratorio `+lab1`).

#### F-003 · media · Abierta

- **Página:** `/admin/config.php` abierto directamente (fuera del marco de Tlania)
- **Repositorio:** tlaniaPBX
- **Pasos:** 1. Entrar como administrador. 2. Abrir `https://<central>/admin/config.php` en una pestaña nueva.
- **Observado:** La PBX se ve con el tema morado y el logotipo de Issabel, no con el aspecto de Tlania. Dentro de *PBX › Configuración PBX* se ve bien.
- **Esperado:** El mismo aspecto de Tlania, entre por el menú o directo.
- **Evidencia:** Capturas de la guía de capacitación del 2026-12-03 (los pasos se rehicieron dentro del marco por esta razón).
- **Causa:** El aspecto de Tlania se inyecta solo en el marco (`tlania-framework/framework/html/themes/tania3/js/tania.js:60-70` carga `tania-pbx.css`, que depende de `html[data-tlania-theme]`). Sin el marco, `tlaniaPBX/framework/amp_conf/htdocs/admin/views/header.php:46-51` carga `assets/css/mainstyle.css` (morado) porque `BRAND_CSS_ALT_MAINSTYLE` está vacío (`framework/initial_settings.csv:127`), y el logotipo es `BRAND_IMAGE_TANGO_LEFT = images/tango.png` (`initial_settings.csv:136`).
- **Reparación:** Que `header.php` cargue `tania-fonts.css`, `tania-tokens.css` y `tania-pbx.css` y ponga `data-tlania-theme` cuando la página no está en el marco, o fijar `BRAND_CSS_ALT_MAINSTYLE` y `BRAND_IMAGE_TANGO_LEFT` a recursos de Tlania.
- **Estado:** Abierta (media, imagen de marca). Necesita decidir cuál de las dos vías; toca `tlaniaPBX` y `tlania-framework`.

#### F-004 · media · Reparada en rama

- **Página:** API REST `pbxapi` (`/pbxapi/...`)
- **Repositorio:** tlania-framework
- **Pasos:** 1. Pedir un token. 2. `PUT /extensions/<n>`, `POST /trunks` o `POST /inboundroutes` con datos válidos.
- **Observado:** `PUT /extensions` responde 500 «Undefined array key callerid_override.emergency» (después «voicemail.enabled») y deja la extensión a medio crear (usuario sin dispositivo); `POST /trunks` responde 409 «Field 'trunkid' doesn't have a default value»; `POST /inboundroutes` responde 500 «Undefined array key 0».
- **Esperado:** Las escrituras crean el objeto o devuelven un error de validación sin dejar datos a medias.
- **Evidencia:** Laboratorio alpha.4, 2026-12-03 (VM 205).
- **Causa:** Código de PHP 7 en PHP 8: el manejador de errores de `lib/base.php` convierte los avisos de claves faltantes en errores (`pbxapi/controllers/extensions.php`, `trunks.php`, `inboundroutes.php`, `pbxapi/models/rest.php:361`); `trunks` no asigna `trunkid`.
- **Reparación:** Dar valores por omisión a los campos opcionales, asignar `trunkid` y probar cada escritura de la API en PHP 8.
- **Estado:** Reparada en la rama `fix/pbxapi-php8-writes` de `tlania-framework` (commits `f4047b2`, `ba5a48b`, `90f5a76` y `23e844a`), con la prueba nueva `tests/pbxapi_writes_php8_test.php`, que falla sobre `main` y pasa en la rama. Además de PHP 8, la central usa MariaDB en modo estricto: la rama da valor a `trunkid`, `flags` y `mohclass`, corrige los borrados y quita filas viejas de un `trunkid` reutilizado. Verificada en la central de laboratorio: por la API se creó y borró una extensión, troncales y una ruta entrante, sin errores ni restos. Verificada de nuevo el 2026-12-04 en la segunda central de laboratorio (VM 110, alpha.4 reinstalada desde la ISO, con paquetes de laboratorio `+lab1`).

#### F-005 · baja · Reparada en rama

- **Página:** Ruta saliente sin troncal libre (`macro-outisbusy`)
- **Repositorio:** tlaniaPBX
- **Pasos:** 1. Marcar a la calle cuando todas las troncales de la ruta están ocupadas o con alarma.
- **Observado:** Se oye «todos los circuitos están ocupados» y luego nada: el aviso `pls-try-call-later` («intente más tarde») no existe en la central, ni en español ni en inglés.
- **Esperado:** Los dos avisos completos.
- **Evidencia:** `/etc/asterisk/extensions_additional.conf` (contexto `macro-outisbusy`) y búsqueda en `/var/lib/asterisk/sounds`, 2026-12-04.
- **Causa:** El generador del plan de marcado pide `pls-try-call-later` (`tlaniaPBX/core/functions.inc.php` en `macro-outisbusy` y seis lugares de `outroutemsg/functions.inc.php`), un aviso que ningún paquete de sonidos de la ISO trae. Los sonidos base de Asterisk lo llaman `please-try-call-later`, y ese sí está instalado en español y en inglés.
- **Reparación:** Usar `please-try-call-later` en los dos módulos.
- **Estado:** Reparada en la rama `fix/pbx-busy-prompt-name` de `tlaniaPBX` (commit `a8949205`), con la prueba nueva `tests/busy_prompt_test.php`, que falla sobre `main` y pasa en la rama. Verificada en la central de laboratorio: tras regenerar el plan de marcado, una llamada de prueba reprodujo `all-circuits-busy-now` y `please-try-call-later` en español. Verificada de nuevo el 2026-12-04 en la segunda central de laboratorio (VM 110, alpha.4 reinstalada desde la ISO, con paquetes de laboratorio `+lab1`).

#### F-006 · alta · Reparada en rama

- **Página:** Instalación desde la ISO en un equipo con BIOS (SeaBIOS)
- **Repositorio:** tlania-distro
- **Pasos:** 1. Arrancar la ISO 0.1.0-alpha.4 en una máquina virtual con firmware BIOS (SeaBIOS). 2. Elegir la instalación automática.
- **Observado:** La instalación se detiene en «Configuración de grub-pc» y pide el dispositivo donde instalar GRUB.
- **Esperado:** La instalación termina sin preguntas y deja GRUB en el disco principal.
- **Evidencia:** Segunda central de laboratorio (VM 110, alpha.4, 2026-12-04); sin imagen.
- **Causa:** `iso/preseed/preseed.cfg` no responde `grub-installer/bootdev`; con BIOS (grub-pc) el instalador de Debian lo pregunta.
- **Reparación:** Agregar `d-i grub-installer/bootdev string default` al preseed.
- **Estado:** Reparada en la rama `fix/iso-preseed-grub-bootdev` de `tlania-distro` (commit `89d68c2`, PR #35), con la prueba nueva `tests/install/preseed_bootloader_test.sh`, que falla sobre `main` y pasa en la rama. Falta comprobarla con una ISO reconstruida.

### Sistema

#### SIS-001 · media · Reparada en rama

- **Página:** `index.php?menu=hardware_detector`
- **Repositorio:** tlania-system
- **Pasos:** 1. Entrar como administrador. 2. Abrir Sistema → Detector de Hardware.
- **Observado:** Los paneles del span y de la leyenda salen con fondo claro y el texto claro del tema no se lee; el panel parece vacío.
- **Esperado:** Texto legible sobre el tema oscuro.
- **Evidencia:** [04-detector-hardware.png](../img/ui/sistema/04-detector-hardware.png) (con la corrección)
- **Causa:** `modules/hardware_detector/themes/default/listPorts.tpl` fija `background-color:white` y `#EFEFEF` en línea.
- **Reparación:** Fondos translúcidos que sirven para el tema claro y el oscuro, y tamaño de letra con unidad.
- **Estado:** corregida en rama `fix/ui-hardware-dark-panels` de tlania-system (ed4f8aa), con prueba `tests/hardware_detector_theme_test.sh`

#### SIS-002 · baja · Abierta

- **Página:** `index.php?menu=hardware_detector`
- **Repositorio:** tlania-system
- **Pasos:** Abrir la pantalla.
- **Observado:** El título «Estado de puertos» y el último elemento de la leyenda («Control de Hardware») salen cortados por el borde derecho y el inferior de su panel.
- **Esperado:** La leyenda completa dentro de su panel.
- **Evidencia:** [04-detector-hardware.png](../img/ui/sistema/04-detector-hardware.png)
- **Causa:** Altura y ancho fijos de la leyenda en `listPorts.tpl` (no investigado a fondo).
- **Reparación:** Quitar la altura fija o dejar que el panel crezca.
- **Estado:** abierta

#### SIS-003 · baja · Abierta

- **Página:** `index.php?menu=backup_restore`
- **Repositorio:** tlania-system
- **Pasos:** Abrir la pantalla.
- **Observado:** Los botones *Upload* y *Establecer Respaldo Automático* y su lista de frecuencia se superponen en la barra de controles.
- **Esperado:** Controles alineados y sin tapar.
- **Evidencia:** [06-respaldar-restaurar.png](../img/ui/sistema/06-respaldar-restaurar.png)
- **Causa:** Hoja de estilos del módulo no adaptada al tema (no investigado).
- **Reparación:** Revisar el CSS de la barra del módulo.
- **Estado:** abierta

#### SIS-004 · baja · Abierta

- **Página:** `index.php?menu=ping`
- **Repositorio:** tlania-system
- **Pasos:** Escribir una dirección y pulsar *Ping*.
- **Observado:** El resultado aparece en un marco con fondo blanco y letra negra, distinto del tema oscuro.
- **Esperado:** Resultado con los colores del tema.
- **Evidencia:** [28-ping-resultado.png](../img/ui/sistema/28-ping-resultado.png)
- **Causa:** `modules/ping/generate.php` devuelve una página sin tema (no investigado).
- **Reparación:** Aplicar los estilos del tema al marco.
- **Estado:** abierta

#### SIS-005 · baja · Abierta

- **Página:** `index.php?menu=shutdown`
- **Repositorio:** tlania-system
- **Pasos:** Abrir la pantalla.
- **Observado:** Las opciones *Apagar* y *Reiniciar* salen con casillas diminutas dentro de una tabla clara y el botón *Proceder...* aparece encima de las opciones.
- **Esperado:** Opciones visibles y el botón después.
- **Evidencia:** [03-apagar.png](../img/ui/sistema/03-apagar.png)
- **Causa:** Plantilla heredada (no investigado).
- **Reparación:** Rediseñar la pantalla con los componentes del tema.
- **Estado:** abierta

#### SIS-006 · media · Abierta

- **Página:** `index.php?menu=backup_restore`
- **Repositorio:** tlania-system
- **Pasos:** 1. Pulsar *Crear un respaldo...*. 2. Pulsar *Procesar* sin marcar nada.
- **Observado:** Aparece el aviso «Hecho» y no se crea ningún archivo.
- **Esperado:** Un aviso de que hay que elegir al menos un componente.
- **Evidencia:** [23-respaldo-componentes.png](../img/ui/sistema/23-respaldo-componentes.png)
- **Causa:** `process_backup()` en `modules/backup_restore/index.php` no comprueba que haya componentes marcados.
- **Reparación:** Validar la selección y mostrar «Elija al menos una opción».
- **Estado:** abierta

#### SIS-007 · baja · Abierta

- **Página:** `index.php?menu=backup_restore`
- **Repositorio:** tlania-system
- **Pasos:** Pulsar *Crear un respaldo...*.
- **Observado:** La lista ofrece componentes de productos que Tlania no incluye: Call Center CE Database, Asterisk Call Center Stats Database, FOP2 User Settings, Base de Datos SugarCRM, Base de Datos VtigerCRM y EOP.
- **Esperado:** Solo componentes que existen en Tlania.
- **Evidencia:** [23-respaldo-componentes.png](../img/ui/sistema/23-respaldo-componentes.png)
- **Causa:** Lista heredada de versiones anteriores (`Array_Options()`).
- **Reparación:** Quitar los componentes que no existen y comprobar que el respaldo no los pida.
- **Estado:** abierta

#### SIS-008 · baja · Abierta

- **Página:** `index.php?menu=storage`
- **Repositorio:** tlania-storage
- **Pasos:** Abrir la pantalla en un servidor sin unidades externas.
- **Observado:** La tabla sale vacía con «Ningún registro coincide con el criterio de filtrado seleccionado», que parece un error de filtro.
- **Esperado:** Un mensaje como «No hay unidades externas conectadas» que explique que solo se listan unidades USB y microSD.
- **Evidencia:** [07-almacenamiento.png](../img/ui/sistema/07-almacenamiento.png)
- **Causa:** El módulo usa el mensaje genérico de la tabla.
- **Reparación:** Mensaje propio del módulo.
- **Estado:** abierta

#### SIS-009 · baja · Abierta

- **Página:** `/help/` (botón *Ayuda*)
- **Repositorio:** tlania-framework
- **Pasos:** Pulsar *Ayuda* en cualquier pantalla.
- **Observado:** El índice de la ayuda está en inglés (System, Email, Reports…) aunque la interfaz esté en español, y el texto lleva imágenes de versiones anteriores del producto (por ejemplo de otra marca y otro hardware).
- **Esperado:** Ayuda en el idioma de la interfaz y con imágenes de Tlania.
- **Evidencia:** [31-ayuda.png](../img/ui/sistema/31-ayuda.png)
- **Causa:** Contenido de ayuda heredado de Issabel.
- **Reparación:** Regenerar la ayuda con capturas nuevas; este manual puede ser la base.
- **Estado:** abierta

#### SIS-010 · baja · Abierta

- **Página:** `index.php?menu=dashboard`; `index.php?menu=group_permission`
- **Repositorio:** tlania-system
- **Pasos:** Abrir las pantallas.
- **Observado:** En el Dashboard se lee «Ultimo acceso» sin acento y el applet *Anuncios* dice «No está instalado el soporte de noticias (SimplePie)» en una instalación nueva. En Permisos de Grupo las casillas de las filas de grupo son cuadrados blancos grandes distintos de las demás.
- **Esperado:** Texto correcto y estilo uniforme.
- **Evidencia:** [01-dashboard.png](../img/ui/sistema/01-dashboard.png), [15-permisos-de-grupo.png](../img/ui/sistema/15-permisos-de-grupo.png)
- **Causa:** Cadenas de idioma y CSS (no investigado).
- **Reparación:** Corregir la cadena, ocultar o resolver el applet de noticias y unificar el estilo de las casillas.
- **Estado:** abierta

#### SIS-011 · alta · Reparada en rama

- **Página:** `index.php?menu=network_parameters`
- **Repositorio:** tlania-system
- **Pasos:** 1. Abrir Sistema → Red → Parámetros de Red. 2. Pulsar *Editar Parámetros de Red*. 3. Cambiar el DNS secundario y pulsar *Guardar*.
- **Observado:** El campo Host llega con el nombre corto (`tlania`) y el guardado siempre responde «Error de Validación… Host (Ex. host.example.com)»: en una instalación nueva no se puede cambiar ningún dato de red sin escribir antes el nombre completo.
- **Esperado:** El formulario propone el nombre completo (`tlania.localdomain`) y guarda.
- **Evidencia:** `docs/capacitacion/img/pasos/red-01-editar.png` (con la corrección)
- **Causa:** `paloNetwork::obtener_configuracion_red()` lee `/proc/sys/kernel/hostname`, que en Debian guarda el nombre corto; el nombre completo está en la línea `127.0.1.1` de `/etc/hosts`.
- **Reparación:** Completar el nombre corto con su entrada de `/etc/hosts`.
- **Estado:** corregida en rama `fix/system-network-fqdn` de tlania-system (c06c9c6), con prueba en `tests/network_dhcp_test.php`. Verificado en la central: el formulario trae `tlania.localdomain` y guarda. Verificada de nuevo el 2026-12-04 en la segunda central de laboratorio (VM 110, alpha.4 reinstalada desde la ISO, con paquetes de laboratorio `+lab1`).

#### SIS-012 · media · Reparada en rama

- **Página:** `index.php?menu=network_parameters`
- **Repositorio:** tlania-system
- **Pasos:** 1. Guardar los Parámetros de Red. 2. En la central, ejecutar `hostname -f`.
- **Observado:** Después de guardar, `hostname -f` responde `localhost`: el nombre completo quedó en la línea `127.0.0.1` de `/etc/hosts`, detrás de `localhost`.
- **Esperado:** `hostname -f` sigue respondiendo el nombre completo.
- **Evidencia:** Consola de la central de laboratorio, 2026-12-04.
- **Causa:** `nc_set_hostname()` de `netconfig` reescribía la línea `127.0.0.1` con el nombre.
- **Reparación:** Usar la forma de Debian: `127.0.0.1` solo para `localhost` y `127.0.1.1 <nombre completo> <nombre corto>`, reemplazando la línea `127.0.1.1` que ya exista.
- **Estado:** corregida en rama `fix/system-network-fqdn` de tlania-system (51ace09), con prueba en `tests/network_dhcp_test.php`. Verificado en la central: `hostname -f` da `tlania.localdomain`; Asterisk y Postfix siguen activos. Verificada de nuevo el 2026-12-04 en la segunda central de laboratorio (VM 110, alpha.4 reinstalada desde la ISO, con paquetes de laboratorio `+lab1`): se guardaron los parámetros de red sin cambios, la red siguió activa y `hostname -f` respondió `tlania.localdomain`. Efectos secundarios observados: `hostname` pasó a dar el nombre completo, `/etc/hosts` ganó `localhost.localdomain` y la búsqueda de DNS quedó en `localdomain`.

### Mi extensión

#### MIE-001 · media · Reparada en rama

- **Página:** `index.php?menu=myex_config`
- **Repositorio:** tlania-framework
- **Pasos:** 1. Entrar con un usuario sin extensión asociada. 2. Abrir Mi extensión → Ajustes. 3. Pulsar el enlace «aquí».
- **Observado:** La ventana abre la lista de usuarios y no el formulario para asociar una extensión: el servidor responde 302 a `?menu=userlist`.
- **Esperado:** El formulario de edición del usuario que entró.
- **Evidencia:** [01-ajustes.png](../img/ui/mi-extension/01-ajustes.png), [02-formulario-extension.png](../img/ui/mi-extension/02-formulario-extension.png)
- **Causa:** `editUser_userExtension()` guarda el identificador del usuario como entero y `editUser()` lo valida con `ctype_digit()`, que en PHP 8 es falso para un entero (`framework/html/modules/userlist/index.php`).
- **Reparación:** Guardar el identificador como cadena de dígitos.
- **Estado:** corregida en rama `fix/ui-userextension-id` de tlania-framework (9586af0), con prueba `tests/userlist_userextension_test.php`; comprobada en la VM

#### MIE-002 · baja · Abierta

- **Página:** `index.php?menu=userlist&action=edit_userExtension&rawmode=yes`
- **Repositorio:** tlania-framework
- **Pasos:** Abrir el formulario desde el enlace «aquí».
- **Observado:** La ventana se ve sin el tema de Tlania: fondo blanco, tipografía y controles antiguos.
- **Esperado:** La ventana con el tema.
- **Evidencia:** [02-formulario-extension.png](../img/ui/mi-extension/02-formulario-extension.png)
- **Causa:** La plantilla `edit_userExtension.tpl` no carga la hoja de estilos del tema (no investigado).
- **Reparación:** Cargar los estilos del tema en esa plantilla.
- **Estado:** abierta

### Extras

#### EXT-001 · alta · Abierta

- **Página:** `index.php?menu=meet`
- **Repositorio:** tlania-extras
- **Pasos:** Pulsar *Iniciar* (aun con la lista de correos vacía).
- **Observado:** Se abre una ventana nueva en servidores externos de terceros (un dominio de videoconferencias y el MiroTalk público) con una sala nueva. Hace falta Internet y la reunión pasa por ese servicio.
- **Esperado:** Una sala en un servidor propio, o un aviso claro de que usa un servicio externo y que se puede desactivar.
- **Evidencia:** [01-tlania-meet.png](../img/ui/extras/01-tlania-meet.png)
- **Causa:** El módulo apunta a servidores públicos (*Powered by MiroTalk*).
- **Reparación:** Permitir configurar la dirección de un MiroTalk propio, avisar al usuario y mantenerlo desactivado por defecto en instalaciones sin Internet.
- **Estado:** abierta

#### EXT-002 · baja · Abierta

- **Página:** `index.php?menu=meet`
- **Repositorio:** tlania-extras
- **Pasos:** Abrir la pantalla.
- **Observado:** Las etiquetas «Enviar emails de invitación a:» e «Id de Conferencia:» quedan tapadas en parte por sus campos.
- **Esperado:** Etiquetas completas.
- **Evidencia:** [01-tlania-meet.png](../img/ui/extras/01-tlania-meet.png)
- **Causa:** CSS del módulo (no investigado).
- **Reparación:** Ajustar el diseño del formulario.
- **Estado:** abierta

### Menú PBX

#### PBX-001 · baja · Reparada en rama

- **Página:** Panel del Operador (`menu=control_panel`)
- **Repositorio:** tlania-control-panel
- **Pasos:** 1. Abrir Panel del Operador.
- **Observado:** Parte del texto aparece en inglés: «Connected», «Extensions Online» y «Extensions Offline».
- **Esperado:** Toda la pantalla en español, como el resto de la interfaz.
- **Evidencia:** [02-panel-del-operador.png](../img/ui/pbx-menu/02-panel-del-operador.png).
- **Causa:** Cadenas fijas en `tlania-control-panel`, `control_panel/themes/default/panel.tpl` (líneas 11, 17 y 21), sin pasar por el catálogo de idiomas.
- **Reparación:** Pasar esas cadenas por el sistema de traducción del panel.
- **Estado:** **Reparada** en la rama `fix/ui-control-panel-spanish` de `tlania-control-panel` (commit `635eb7f`), con la prueba nueva `tests/panel_spanish_test.php`, que falla sobre `main` y pasa en la rama. También quedaron en español «Line1/Line2», «Queue», «Agents», «Answered», «Abandoned» y las áreas 4 a 9. Verificada en la central de laboratorio con una llamada 103 → 105. Verificada de nuevo el 2026-12-04 en la segunda central de laboratorio (VM 110, alpha.4 reinstalada desde la ISO, con paquetes de laboratorio `+lab1`).

#### PBX-002 · baja · Abierta

- **Página:** Configurador de Endpoint (`menu=endpoint_configurator`)
- **Repositorio:** tlania-endpointconfig2
- **Pasos:** 1. Abrir la página y esperar a que cargue.
- **Observado:** La tabla (aplicación en el navegador) tarda unos segundos en dibujarse y no hay indicador de carga.
- **Esperado:** Un indicador de carga mientras se construye la tabla.
- **Evidencia:** [06-configurador-de-endpoint.png](../img/ui/pbx-menu/06-configurador-de-endpoint.png).
- **Causa:** No verificada: la tabla se pinta tras cargar la aplicación del cliente.
- **Reparación:** Añadir un indicador de carga.
- **Estado:** Abierta (cosmética). Para la próxima ISO.

#### PBX-003 · baja · Reparada en rama

- **Página:** Grabaciones (`menu=monitoring`)
- **Repositorio:** tlania-pbx
- **Pasos:** 1. Tener al menos una llamada grabada. 2. Abrir PBX › Grabaciones en el tema oscuro.
- **Observado:** Debajo de la tabla, la gráfica de llamadas sale en un recuadro blanco brillante que rompe el tema oscuro.
- **Esperado:** La gráfica con el fondo y los colores de texto del tema.
- **Evidencia:** Central de laboratorio alpha.4 (2026-12-04), con dos grabaciones del código `*1`.
- **Causa:** `tlania-pbx/modules/monitoring/themes/default/datatables.tpl:59` fija `#myChart { background-color: white }`; las etiquetas de Chart.js usan su gris por omisión, pensado para fondo blanco.
- **Reparación:** Quitar el fondo fijo y tomar del tema el fondo del lienzo y el color de las etiquetas y la cuadrícula de Chart.js (`Chart.defaults`), en los dos temas.
- **Estado:** Reparada en la rama `fix/ui-monitoring-chart-dark` de `tlania-pbx` (commits `85277fe` y `f15dc2f`), con la prueba nueva `tests/chart_theme_test.sh`. Verificada en la central de laboratorio con el tema oscuro y al cambiar de tema sin recargar. Verificada de nuevo el 2026-12-04 en la segunda central de laboratorio (VM 110, alpha.4 reinstalada desde la ISO, con paquetes de laboratorio `+lab1`).

#### PBX-004 · baja · Reparada en rama

- **Página:** Grabaciones (`menu=monitoring`)
- **Repositorio:** tlania-pbx
- **Pasos:** 1. Abrir PBX › Grabaciones. 2. Mirar la gráfica, la barra de botones, la tabla vacía y la línea del filtro aplicado.
- **Observado:** La leyenda de la gráfica dice «Deleted» y «ALL», el botón «Delete» y la fecha del filtro («04 Dec 2026») salen en inglés, la tabla vacía dice «1 al 1 de 1», el filtro muestra el campo crudo «src» y se recorta la primera letra de «Mostrar» y «Mostrando».
- **Esperado:** Todo en español, la tabla vacía sin filas contadas y los controles completos.
- **Evidencia:** Segunda central de laboratorio (VM 110, alpha.4, 2026-12-04); sin imagen.
- **Causa:** Textos fijos en `modules/monitoring/themes/default/js/javascript.js`; `index.php` pasaba `null` como datos (DataTables contaba una fila vacía), mostraba el nombre interno del campo y la fecha con el mes del selector; los controles de DataTables desbordaban el contenedor.
- **Reparación:** Pasar a JavaScript las etiquetas traducidas, enviar un arreglo vacío, traducir el campo y el mes, y ajustar el CSS de los controles.
- **Estado:** Reparada en la rama `fix/ui-monitoring-legend-spanish` de `tlania-pbx` (commits `59179e7` y `12263f6`, PR #12, apilada sobre la PR #11), con la prueba nueva `tests/monitoring_legend_es_test.sh`. Verificada en la segunda central de laboratorio (VM 110).

### Módulos PBX a-l

#### PBA-001 · media · Reparada en rama

- **Página:** Config Hardware DAHDi (`display=dahdi`)
- **Repositorio:** tlaniaPBX
- **Pasos:** 1. Abrir Configuración PBX. 2. Abrir Config Hardware DAHDi.
- **Observado:** Cada carga deja cuatro avisos de PHP por puerto en `/var/log/asterisk/tlaniapbx.log`: `Undefined variable $span` y `Trying to access array offset on null`.
- **Esperado:** La página no debe generar avisos.
- **Evidencia:** Registro `tlaniapbx.log` de la VM 205 (8 repeticiones de cada aviso tras dos cargas).
- **Causa:** `dahdiconfig/views/dahdi_analog_settings.php:44-46`: un bloque de ganancia (`rxgain`/`txgain`) está dentro de un comentario HTML `<!-- -->`; PHP ejecuta el código aunque esté dentro de ese comentario.
- **Reparación:** Eliminar el bloque muerto.
- **Estado:** Reparada en `tlaniaPBX`, rama `fix/ui-pbx-a-l`, commit `175f3bbc`, con la prueba `tests/dahdiconfig_analog_view_test.php`. Verificada en la VM 205: 0 avisos al recargar.

#### PBA-002 · baja · Abierta

- **Página:** Configuración de extensiones (`display=extensionsettings`)
- **Repositorio:** tlaniaPBX
- **Pasos:** 1. Abrir el módulo en una central sin extensiones.
- **Observado:** Solo aparece el título; el cuerpo de la página queda vacío, sin mensaje. Con una extensión creada la tabla aparece.
- **Esperado:** Un aviso del tipo «No hay extensiones» o la tabla vacía con sus encabezados.
- **Evidencia:** [34-extensionsettings.png](../img/ui/pbx-a-l/34-extensionsettings.png) (vacía) y `38-extensionsettings-con-extensiones.png` (con datos).
- **Causa:** `extensionsettings/page.extensionsettings.php` construye la tabla dentro del bucle de extensiones del módulo `core`; sin extensiones no escribe nada.
- **Reparación:** Mostrar un mensaje cuando la lista de extensiones esté vacía.
- **Estado:** Abierta (baja). Para la próxima ISO.

#### PBA-003 · baja · Abierta

- **Página:** Módulos con panel lateral (Lista de bloqueo, Extensiones y otros)
- **Repositorio:** tlaniaPBX
- **Pasos:** 1. Abrir un módulo con lista con la ventana a 1366 píxeles de ancho.
- **Observado:** El panel lateral derecho (Añadir, buscador y lista) se dibuja encima del formulario y tapa la parte derecha de los campos y del título; el botón `»` lo pliega.
- **Esperado:** Formulario y panel sin superposición; el panel debería abrir plegado en pantallas medianas.
- **Evidencia:** [07-blacklist.png](../img/ui/pbx-a-l/07-blacklist.png), `37-extensions-edit.png`.
- **Causa:** No verificada: la hoja de estilos que posiciona `nav.rnav` no se revisó.
- **Reparación:** Plegar el panel por defecto por debajo de cierto ancho, o reservarle una columna.
- **Estado:** Abierta (baja, ergonomía). Para la próxima ISO.

#### PBA-004 · alta · Reparada en parte

- **Página:** Config Hardware DAHDi (`display=dahdi`)
- **Repositorio:** tlaniaPBX
- **Pasos:** 1. Abrir el módulo.
- **Observado:** (a) La ventana decía «DAHDI esta desactivado» sin tilde. (b) Remite a `dahdi_genconfig`, que Tlania no usa; pulsar **Habilitar** sobrescribiría `chan_dahdi.conf` y `system.conf`, de los que depende el servicio `tlania-dahdi`.
- **Esperado:** (a) Texto sin errores. (b) Una advertencia que explique la convivencia con `tlania-dahdi`; por defecto el módulo no escribe.
- **Evidencia:** [04-dahdi.png](../img/ui/pbx-a-l/04-dahdi.png).
- **Causa:** (a) `dahdiconfig/i18n/es_ES/LC_MESSAGES/dahdiconfig.po:373`. (b) Texto de `dahdiconfig/page.dahdi.php:186`, heredado.
- **Reparación:** (a) Corregir la tilde. (b) Añadir a la ventana la advertencia sobre `tlania-dahdi` y decidir si el módulo debe ofrecer habilitar la escritura en Tlania.
- **Estado:** (a) Reparada en `tlaniaPBX`, rama `fix/ui-pbx-a-l`, commit `151ab064`, con la prueba `tests/dahdiconfig_es_catalog_test.php`. (b) Abierta (media: riesgo de sobrescribir la configuración al pulsar Habilitar); documentado en el manual.

#### PBA-005 · media · Reparada en rama

- **Página:** Control de flujo de llamadas (`display=daynight`)
- **Repositorio:** tlaniaPBX
- **Pasos:** 1. Crear un control de flujo (el primero tiene índice 0). 2. Abrirlo desde el panel lateral.
- **Observado:** La barra de acciones muestra Enviar, Restaurar y Volver, sin botón Eliminar: el elemento de índice 0 no se puede borrar desde la interfaz.
- **Esperado:** Botón Eliminar en todo elemento guardado.
- **Evidencia:** Pantalla de edición del control de flujo (botones: Enviar, Restaurar, Volver).
- **Causa:** `daynight/page.daynight.php` pasa `$extdisplay` a `form_action_bar()`, que lee el valor `"0"` como falso («elemento nuevo») y dibuja Restaurar en lugar de Eliminar.
- **Reparación:** Pasar una clave no vacía para todo índice guardado, sin tocar el ayudante compartido (74 llamadas).
- **Estado:** Reparada en `tlaniaPBX`, rama `fix/ui-pbx-a-l`, commit `cc52dfd6`, con la prueba `tests/daynight_action_bar_test.php`. Verificada en la VM 205: el elemento se eliminó desde la interfaz.

#### PBA-006 · baja · Reparada en rama

- **Página:** Aviso de extensión en uso (visto en Conferencias)
- **Repositorio:** tlaniaPBX
- **Pasos:** 1. Crear una extensión personalizada 9990. 2. Crear una conferencia con el mismo número.
- **Observado:** El aviso dice «La extensión 9990 ya está siendo utilizada por: Extensión personalizada: %suitest exten», con un `%s` literal.
- **Esperado:** «… Extensión personalizada: uitest exten».
- **Evidencia:** Ventana de aviso al guardar la conferencia.
- **Causa:** `customappsreg/i18n/es_ES/LC_MESSAGES/customappsreg.po`: `"Custom Extension: "` (sin `%s`) está traducido como `"Extensión personalizada: %s"`; el código solo concatena la descripción.
- **Reparación:** Quitar el `%s` de la traducción.
- **Estado:** Reparada en `tlaniaPBX`, rama `fix/ui-pbx-a-l`, commit `a2e2e28e`, con la prueba `tests/customappsreg_es_catalog_test.php`.

#### PBA-007 · media · Abierta

- **Página:** Config Hardware DAHDi (`display=dahdi`), `/etc/dahdi/system.conf`
- **Repositorio:** tlaniaPBX
- **Pasos:** 1. Instalar alpha.4 con una tarjeta analógica. 2. Leer `/etc/dahdi/system.conf`.
- **Observado:** `loadzone = us` y `defaultzone = us`: la central genera los tonos de Estados Unidos (invitación a marcar, ocupado, llamada en espera) aunque la instalación es para México.
- **Esperado:** Tonos del país de la instalación (`mx` para México).
- **Evidencia:** Central de laboratorio alpha.4 con TDM410P (2026-12-03). Se cambió a mano a `mx` y se aplicó con `dahdi_cfg`; la tarjeta siguió en `OK`.
- **Causa:** El valor por omisión es `us` en `dahdiconfig/includes/dahdi_cards.class.php:39-41` y `dahdiconfig/install.php:36` y `:292`; la prueba `framework/tests/dahdiconfig_default_language_test.php:88` lo fija a propósito. La opción `mx` ya existe en la pantalla (`views/dahdi_system_settings.php:47`).
- **Reparación:** Decidir el valor por omisión: `mx` fijo, o tomarlo del país elegido en la instalación o el primer arranque. En sistemas existentes hay que actualizar la fila `tone_region` de `dahdi_advanced`. Mientras tanto, la guía explica cómo cambiarlo.
- **Estado:** Abierta (media). Decisión de producto pendiente: no se cambió el valor por omisión.

#### PBA-008 · baja · Reparada en rama

- **Página:** Conferencias (`display=conferences`)
- **Repositorio:** tlaniaPBX
- **Pasos:** 1. Crear la sala 800 con PIN. 2. Llamar a la sala desde una extensión y escribir el PIN.
- **Observado:** Quien llama oye los avisos en español, pero el aviso de entrada de la sala (`confbridge-join`, canal anunciador) sale en inglés.
- **Esperado:** Todos los avisos de la sala en español.
- **Evidencia:** Registro de Asterisk de la central de laboratorio (2026-12-03 23:51): `<CBAnn/800-...> Playing 'confbridge-join.gsm' (language 'en')`. Tras la reparación (23:58): `language 'es'`.
- **Causa:** ConfBridge toma el idioma del anunciador del perfil de sala, no del canal de quien llama (`app_confbridge.c:1653-1655`), y su valor por omisión es `en`. El generador deja `[default_bridge]` sin `language` (`conferences/functions.inc.php:25`).
- **Reparación:** Escribir `language = es` en `[default_bridge]`, como `asterisk.conf` `defaultlanguage = es`.
- **Estado:** Reparada en la rama `fix/pbx-spanish-defaults` de `tlaniaPBX` (commit `4e6e6f70`), con la prueba nueva `tests/spanish_defaults_test.sh`, que falla sobre `main` y pasa en la rama. Verificada en la central de laboratorio. Verificada de nuevo el 2026-12-04 en la segunda central de laboratorio (VM 110, alpha.4 reinstalada desde la ISO, con paquetes de laboratorio `+lab1`).

#### PBA-009 · baja · Reparada en rama

- **Página:** Anuncios (`display=announcement`)
- **Repositorio:** tlaniaPBX
- **Pasos:** 1. Abrir Anuncios para crear uno nuevo. 2. Mirar *Texto a Voz › Idioma*.
- **Observado:** El idioma propuesto es `en-US` en una central en español.
- **Esperado:** `es-ES` por omisión; al editar, el idioma guardado.
- **Evidencia:** Formulario de la central de laboratorio (2026-12-03). Tras la reparación propone `es-ES`.
- **Causa:** `page.announcement.php:18` deja `$tts_lang` vacío en un registro nuevo y la lista muestra su primera opción, `en-US`.
- **Reparación:** Proponer `es-ES` cuando no viene del formulario; la edición sigue leyendo el valor guardado (`page.announcement.php:76`).
- **Estado:** Reparada en la rama `fix/pbx-spanish-defaults` de `tlaniaPBX` (commit `4e6e6f70`), con la prueba nueva `tests/spanish_defaults_test.sh`. Verificada en la central de laboratorio. Verificada de nuevo el 2026-12-04 en la segunda central de laboratorio (VM 110, alpha.4 reinstalada desde la ISO, con paquetes de laboratorio `+lab1`).

#### PBA-010 · media · Reparada en rama

- **Página:** Grabación al momento (código de función `*1`, módulo `core`)
- **Repositorio:** tlaniaPBX
- **Pasos:** 1. Llamar de la 103 a la 104 y contestar. 2. Marcar `*1` durante la llamada.
- **Observado:** No se graba nada: no aparece archivo en `/var/spool/asterisk/monitor` ni se oye el pitido de inicio.
- **Esperado:** Un pitido y la grabación de la llamada, que después se escucha en *Reportes*.
- **Evidencia:** Central de laboratorio alpha.4 (2026-12-04 01:03), con softphones baresip. `core show application Macro`: no registrada. Con la línea cambiada a `Gosub(macro-one-touch-record,s,1)` el código responde; la primera prueba no grabó porque la extensión 103 tenía *Grabación a Demanda* en *Deshabilitar* (el script contesta `ON_DEMAND_SETTING_DISABLED`). Con *Habilitar*, sonó el pitido y quedó `exten-104-103-….wav` en *PBX › Grabaciones*.
- **Causa:** `core/functions.inc.php:2224` escribe `apprecord => *1,caller,Macro,one-touch-record`, y Asterisk 21 y posteriores no tienen `app_macro` (el resto del dialplan ya usa `Gosub`, ver `ext_macro` en `libraries/extensions.class.php:971`).
- **Reparación:** Escribir `Gosub(macro-one-touch-record,s,1)` en ese `addApplicationMap`.
- **Estado:** Reparada en la rama `fix/pbx-one-touch-record` de `tlaniaPBX` (commit `4731399a`), con la prueba nueva `tests/one_touch_record_test.php`, que falla sobre `main` y pasa en la rama. Verificada en la central de laboratorio: `retrieve_conf` escribe la línea nueva y `*1` grabó. Verificada de nuevo el 2026-12-04 en la segunda central de laboratorio (VM 110, alpha.4 reinstalada desde la ISO, con paquetes de laboratorio `+lab1`): solo la configuración, sin llamada.

#### PBA-011 · baja · Reparada en rama

- **Página:** Config Hardware DAHDi (`display=dahdi`), tabla *Hardware análogo*
- **Repositorio:** tlania-framework
- **Pasos:** 1. Abrir Config Hardware DAHDi y pulsar *Deshabilitar*. 2. Mirar la fila *Puertos FXS*.
- **Observado:** En el tema oscuro la fila sale con fondo lila claro y letras color crema: casi no se lee.
- **Esperado:** La fila con el rayado del tema, legible en los dos temas.
- **Evidencia:** Central de laboratorio alpha.4 (2026-12-04). Fondo calculado `rgb(238, 230, 255)` y texto `rgb(247, 235, 221)`.
- **Causa:** `mainstyle.css:434` del PBX pinta `.alt_table tr:nth-child(even)` de `#eee6ff`, y el tema `tania3` solo cambiaba las tablas `.table.is-striped`.
- **Reparación:** Darle a `.alt_table` el rayado del tema en `tania-pbx.css`.
- **Estado:** Reparada en la rama `fix/ui-pbx-alt-table-stripe` de `tlania-framework` (commits `4341cfb` y `a043ea8`), con la prueba nueva `tests/theme_tables_test.sh`, que falla sobre `main` y pasa en la rama. Verificada en la central de laboratorio. En la segunda central de laboratorio (VM 110, 2026-12-04) no se pudo probar del todo porque no tiene tarjeta DAHDI; la fila vacía «Puertos FXS» se lee bien en el tema oscuro.

#### PBA-012 · media · Reparada en rama

- **Página:** Extensiones (`display=extensions`), correo del buzón de voz
- **Repositorio:** tlaniaPBX
- **Pasos:** 1. Poner una *Dirección de email* en el buzón de una extensión y *Enviar mensajes adjuntos* en *sí*. 2. Dejarle un mensaje de voz. 3. Abrir el correo.
- **Observado:** El correo llega con el audio, pero en inglés: asunto «[PBX]: New message 2 in mailbox 300», remitente «Asterisk PBX» y el enlace literal `http://AMPWEBADDRESS/index.php?menu=voicemail`, que no abre nada.
- **Esperado:** El aviso en español, con remitente de Tlania y sin enlaces rotos.
- **Evidencia:** Central de laboratorio alpha.4 (2026-12-04): buzón 300 → `recepcion@oficina.example`, entregado por postfix a Cyrus y visto en el Webmail.
- **Causa:** `tlaniaPBX/framework/amp_conf/astetc/vm_email.inc` es la plantilla original en inglés; `apply_conf.sh` solo reescribe enlaces que terminan en `/recordings`, así que `AMPWEBADDRESS` queda sin cambiar.
- **Reparación:** Plantilla en español con `charset=utf-8`, `fromstring`, `emailsubject` y `emaildateformat`, sin el enlace.
- **Estado:** Reparada en la rama `fix/pbx-voicemail-email-es` de `tlaniaPBX` (commit `c2630a22`), con la prueba nueva `tests/voicemail_email_template_test.php`, que falla sobre `main` y pasa en la rama. Verificada en la central de laboratorio: el correo llegó en español con acentos y el audio adjunto. Verificada de nuevo el 2026-12-04 en la segunda central de laboratorio (VM 110, alpha.4 reinstalada desde la ISO, con paquetes de laboratorio `+lab1`): solo la plantilla, sin enviar un correo real.

#### PBA-013 · baja · Reparada en rama

- **Página:** Extensiones (`display=extensions`) y otros formularios del PBX
- **Repositorio:** tlaniaPBX
- **Pasos:** 1. Abrir una extensión y bajar a *Buzón de voz*.
- **Observado:** Los interruptores dicen «si / no»; sin tilde, «si» significa otra cosa. Lo mismo pasa con «Si» en Ajustes SIP e IAX, Estacionamiento, Voceo, Fax, DAHDI y Archivos de registro.
- **Esperado:** «sí / no».
- **Evidencia:** Central de laboratorio alpha.4 (2026-12-04).
- **Causa:** Nueve catálogos `es_ES` traducen `yes`/`Yes` como `si`/`Si`.
- **Reparación:** Corregir esas traducciones.
- **Estado:** Reparada en la rama `fix/pbx-es-yes-accent` de `tlaniaPBX` (commits `ba31a48c` y `17b8016f`), con la prueba nueva `tests/es_yes_accent_test.php`, que falla sobre `main` y pasa en la rama. Verificada en la central de laboratorio con `amp.po` compilado. En la segunda central de laboratorio (VM 110, 2026-12-04) seguía «Si» en Archivos de registro (`logfiles.po`, `msgid "On"`); se corrigió en el commit `1214d9fb` de la misma rama y la prueba se amplió. Verificada allí: 0 «Si» y 22 «Sí».

#### PBA-014 · baja · Reparada en rama

- **Página:** Control de flujo de llamadas (`display=daynight`)
- **Repositorio:** tlaniaPBX
- **Pasos:** 1. Abrir Aplicaciones › Control de flujo de llamadas. 2. Desplegar **Modo actual**.
- **Observado:** La segunda opción dice «Anulado (Rojo/BLF encencido)».
- **Esperado:** «Anulado (Rojo/BLF encendido)».
- **Evidencia:** `docs/capacitacion/img/pasos/diaynoche-04-anulado.png` (con la corrección)
- **Causa:** Errata en `daynight/i18n/es_ES/LC_MESSAGES/daynight.po`.
- **Reparación:** Corregir la traducción.
- **Estado:** **reparado en rama** `fix/pbx-daynight-typo` (tlaniaPBX, 24599e17), con prueba en `tests/daynight_spanish_test.php`. Verificado en la central. Verificada de nuevo el 2026-12-04 en la segunda central de laboratorio (VM 110, alpha.4 reinstalada desde la ISO, con paquetes de laboratorio `+lab1`).

### Módulos PBX m-z

#### PBZ-001 · media · Abierta

- **Página:** Cualquier módulo con lista a la derecha (`music`, `ringgroups`, `queues`, `parking`...)
- **Repositorio:** tlaniaPBX
- **Pasos:** 1. Abrir el módulo con la ventana a 1366x900.
- **Observado:** El panel de la derecha (Añadir, Buscar y la lista) queda encima del formulario y tapa la parte derecha de los campos y de las filas.
- **Esperado:** El formulario se ve entero y el panel queda a su lado, o se pliega.
- **Evidencia:** [05-music.png](../img/ui/pbx-m-z/05-music.png), `19-ringgroups.png`
- **Causa:** `nav.rnav` va pegado a la derecha sobre un contenido que ocupa todo el ancho; el tema no reserva margen.
- **Reparación:** Reservar margen derecho en el contenido mientras la lista está visible, o plegarla por debajo de 1500 px.
- **Estado:** abierta

#### PBZ-002 · alta · Abierta

- **Página:** Todas las páginas del marco de la PBX
- **Repositorio:** tlaniaPBX
- **Pasos:** 1. Abrir cualquier página y mirar las peticiones de red.
- **Observado:** La página pide Font Awesome a `maxcdn.bootstrapcdn.com` y la fuente Noto Sans a `fonts.googleapis.com`.
- **Esperado:** Ninguna petición a internet: una central puede no tener salida y no debe avisar a terceros.
- **Evidencia:** Peticiones de red de la prueba de borrado (no hay imagen).
- **Causa:** `framework/amp_conf/htdocs/admin/views/header.php:43` y `:54-56`.
- **Reparación:** Incluir Font Awesome 4.7 y Noto Sans en `assets/` con su licencia y apuntar el encabezado a esos archivos; el test `no_external_endpoints_test.sh` ya existe.
- **Estado:** abierta

#### PBZ-003 · baja · Abierta

- **Página:** `display=modules`
- **Repositorio:** tlaniaPBX
- **Pasos:** 1. Abrir Administración de módulos.
- **Observado:** «Online module updates are disabled: modules are updated with apt.» aparece en inglés en una interfaz en español.
- **Esperado:** Mensaje en español.
- **Evidencia:** [04-modules.png](../img/ui/pbx-m-z/04-modules.png)
- **Causa:** `framework/amp_conf/htdocs/admin/page.modules.php:1235`: la cadena no tiene traducción al español en `i18n`; `framework/tests/module_repo_offline_test.php:117` fija la cadena en inglés.
- **Reparación:** Añadir la traducción en el catálogo español y dejar que el test compare la cadena original.
- **Estado:** abierta

#### PBZ-004 · baja · Abierta

- **Página:** `display=restart`, `sipsettings`, `weakpasswords`
- **Repositorio:** tlaniaPBX
- **Pasos:** 1. Abrir la página y mirar durante unos segundos.
- **Observado:** Una capa gris con la mascota cubre la página varios segundos antes de mostrar el contenido (en `weakpasswords` el análisis ocurre al cargar).
- **Esperado:** El contenido aparece enseguida, o se avisa de que se está trabajando.
- **Evidencia:** Capturas hechas con espera: `18-restart.png`, `22-sipsettings.png`, `32-weakpasswords.png`.
- **Causa:** La capa de carga del tema se mantiene hasta que acaba la carga de la página, incluidas peticiones lentas.
- **Reparación:** Quitar la capa en cuanto el marco carga, y mover el análisis de contraseñas a una llamada aparte.
- **Estado:** abierta

#### PBZ-005 · media · Abierta

- **Página:** `display=recordings`, pestaña Subir grabación
- **Repositorio:** tlaniaPBX
- **Pasos:** 1. Elegir la pestaña Subir grabación. 2. Elegir un archivo WAV. 3. Buscar el campo del nombre.
- **Observado:** El campo del nombre de la grabación no es visible en esa pestaña, así que la subida no se pudo completar en la prueba automática.
- **Esperado:** Un campo de nombre a la vista junto al archivo.
- **Evidencia:** Sin imagen: no se pudo reproducir con certeza.
- **Causa:** Sin determinar: el campo `rname` está en otra pestaña.
- **Reparación:** Comprobar a mano si un usuario puede subir un archivo; si no, mostrar el campo en la pestaña de subida.
- **Estado:** abierta (sin confirmar)

#### PBZ-006 · baja · Abierta

- **Página:** `display=managersettings` y otras
- **Repositorio:** tlaniaPBX
- **Pasos:** 1. Abrir y leer los textos de ayuda.
- **Observado:** Erratas en la ayuda: «via http/https», «on el Epoch».
- **Esperado:** Texto correcto en español.
- **Evidencia:** [01-managersettings.png](../img/ui/pbx-m-z/01-managersettings.png)
- **Causa:** Catálogos de traducción heredados.
- **Reparación:** Corregir las cadenas en el catálogo español.
- **Estado:** abierta

#### PBZ-007 · baja · Abierta

- **Página:** `display=trunks&tech=PJSIP`
- **Repositorio:** tlaniaPBX
- **Pasos:** 1. Rellenar solo el nombre de la troncal. 2. Enviar.
- **Observado:** «Nombre de línea troncal no válido» sin decir qué campo falta: hay dos campos de nombre y el que falla es el nombre interno.
- **Esperado:** Un aviso que nombre el campo, o que el nombre interno se rellene solo con el de la troncal.
- **Evidencia:** [27-trunks.png](../img/ui/pbx-m-z/27-trunks.png)
- **Causa:** `core/page.trunks.php:2027` y `:2040`: `warnInvalid(theForm.channelid, msgInvalidTrunkName)` también para PJSIP.
- **Reparación:** Copiar el nombre al campo interno o mejorar el mensaje.
- **Estado:** abierta

#### PBZ-008 · media · Reparada en rama

- **Página:** `display=music&extdisplay=<categoría>`
- **Repositorio:** tlania-framework
- **Pasos:** 1. Abrir PBX › Configuración PBX › Configuración › Música en espera. 2. Elegir una categoría. 3. Mirar el selector «Enviar archivo WAV o MP3».
- **Observado:** El botón «Escoja un archivo...» sale con fondo casi blanco y el texto crema del tema: no se lee, y no se entiende cómo elegir el audio.
- **Esperado:** Botón con el fondo y el texto del tema.
- **Evidencia:** `docs/capacitacion/img/pasos/moh-02-archivo.png` (con la corrección)
- **Causa:** El tema `tania3` no pinta el `.file-cta` de Bulma, que conserva su fondo `#f5f5f5`.
- **Reparación:** Pintar `.file-cta` y `.file-name` con los colores del tema en `tania-pbx.css`.
- **Estado:** corregida en rama `fix/ui-pbx-file-input` de tlania-framework (44996db), con prueba en `tests/theme_file_input_test.sh`. Verificado en la central. Verificada de nuevo el 2026-12-04 en la segunda central de laboratorio (VM 110, alpha.4 reinstalada desde la ISO, con paquetes de laboratorio `+lab1`).

#### PBZ-009 · media · Reparada en rama

- **Página:** `display=trunks` (troncal PJSIP)
- **Repositorio:** tlaniaPBX
- **Pasos:** 1. Abrir una troncal PJSIP. 2. Mirar el campo «Contraseña».
- **Observado:** La contraseña de la troncal se ve en claro mientras se escribe y al abrir el formulario.
- **Esperado:** Un campo de contraseña, que oculte el valor.
- **Evidencia:** Segunda central de laboratorio (VM 110, alpha.4, 2026-12-04); sin imagen.
- **Causa:** `core/page.trunks.php:1177`: `<input type="text" … name="pjsip_secret">`.
- **Reparación:** Usar `type="password"` (con opción de mostrarla, si se quiere).
- **Estado:** Reparada en la rama `fix/pbx-trunk-form-secret` de `tlaniaPBX` (commits `8ddbc344` y `a2198034`, PR #29), con las pruebas nuevas `tests/trunk_form_secret_test.php` y `tests/trunk_route_es_catalog_test.php`. Verificada en la segunda central de laboratorio (VM 110): el campo es `type=password` y conserva su valor.

#### PBZ-010 · baja · Reparada en rama

- **Página:** `display=trunks`
- **Repositorio:** tlaniaPBX
- **Pasos:** 1. Guardar una troncal sin CallerID saliente.
- **Observado:** La confirmación termina en «…Desea continuar?», sin el signo de apertura.
- **Esperado:** «¿Desea continuar?».
- **Evidencia:** Segunda central de laboratorio (VM 110, alpha.4, 2026-12-04); sin imagen.
- **Causa:** `framework/amp_conf/htdocs/admin/i18n/es_ES/LC_MESSAGES/amp.po:2117` (`msgstr` de «Do you still want to continue?»).
- **Reparación:** Agregar «¿» en la traducción.
- **Estado:** Reparada en la rama `fix/pbx-trunk-form-secret` de `tlaniaPBX` (commits `8ddbc344` y `a2198034`, PR #29), con las pruebas nuevas `tests/trunk_form_secret_test.php` y `tests/trunk_route_es_catalog_test.php`. Verificada en la segunda central de laboratorio (VM 110): «¿Desea continuar?».

#### PBZ-011 · baja · Abierta

- **Página:** `display=trunks` (lista lateral)
- **Repositorio:** tlaniaPBX
- **Pasos:** 1. Crear una troncal de nombre largo, por ejemplo «Pasarela Grandstream». 2. Mirar la lista de troncales a la derecha.
- **Observado:** La lista corta el nombre: «Pasarela Grands (pjsip)».
- **Esperado:** El nombre completo, o cortado con «…» y el nombre entero al pasar el puntero.
- **Evidencia:** Segunda central de laboratorio (VM 110, alpha.4, 2026-12-04); sin imagen.
- **Causa:** Sin investigar: la lista lateral de troncales recorta el nombre.
- **Reparación:** Mostrar el nombre completo o recortarlo con «…» y un `title`.
- **Estado:** abierta

#### PBZ-012 · baja · Reparada en rama

- **Página:** `display=routing` (ruta saliente)
- **Repositorio:** tlaniaPBX
- **Pasos:** 1. Abrir o crear una ruta saliente. 2. Buscar la opción de grabación.
- **Observado:** Dice «Grabación de LLamadas», con dos mayúsculas.
- **Esperado:** «Grabación de llamadas».
- **Evidencia:** Segunda central de laboratorio (VM 110, alpha.4, 2026-12-04); sin imagen.
- **Causa:** `callrecording/i18n/es_ES/LC_MESSAGES/callrecording.po:111`.
- **Reparación:** Corregir la traducción.
- **Estado:** Reparada en la rama `fix/pbx-trunk-form-secret` de `tlaniaPBX` (commits `8ddbc344` y `a2198034`, PR #29), con las pruebas nuevas `tests/trunk_form_secret_test.php` y `tests/trunk_route_es_catalog_test.php`. Verificada en la segunda central de laboratorio (VM 110): «Grabación de llamadas».

#### PBZ-013 · baja · Reparada en rama

- **Página:** `display=trunks` (troncal PJSIP)
- **Repositorio:** tlaniaPBX
- **Pasos:** 1. Desactivar la autenticación de una troncal PJSIP. 2. Mirar el campo de usuario.
- **Observado:** El texto de ayuda del campo usa la cadena de origen 'Authetication disabled', mal escrita, que no encuentra traducción.
- **Esperado:** «Autenticación desactivada».
- **Evidencia:** Código fuente, 2026-12-04; sin imagen.
- **Causa:** `core/page.trunks.php:1834`: `__('Authetication disabled')`.
- **Reparación:** Corregir la cadena de origen a 'Authentication disabled' y agregar su traducción.
- **Estado:** Reparada en la rama `fix/pbx-trunk-form-secret` de `tlaniaPBX` (commits `8ddbc344` y `a2198034`, PR #29), con las pruebas nuevas `tests/trunk_form_secret_test.php` y `tests/trunk_route_es_catalog_test.php`. Verificada en la segunda central de laboratorio (VM 110): la cadena de origen es «Authentication disabled» y sigue traducida como «Autenticación desactivada».

### Reportes

#### REP-001 · media · Reparada en rama

- **Página:** Resumen, Llamadas Perdidas, Logs de Asterisk, Reporte de Facturación, Libreta de Direcciones y otras páginas con tabla
- **Repositorio:** tlania-framework
- **Pasos:** 1. Abrir la página. 2. Pulsar el botón *Mostrar Filtro*.
- **Observado:** No pasa nada: el panel de filtro solo se abre con la flechita de al lado.
- **Esperado:** El botón *Mostrar Filtro* abre y cierra el filtro.
- **Evidencia:** [ev-rep-001.png](../img/ui/reportes/ev-rep-001.png)
- **Causa:** `framework/html/themes/tania3/_common/_list.tpl`: el manejador de clic estaba solo en `#neo-table-filter-button-arrow`.
- **Reparación:** Dar id al botón y enlazar ambos controles al mismo manejador (hecho en las cuatro plantillas del tema).
- **Estado:** **Corregida** en tlania-framework, rama `fix/ui-filter-button`, commit `bf0de96`, con prueba `tests/grid_filter_button_test.php`; comprobada en la VM de pruebas.

#### REP-002 · baja · Reparada en rama

- **Página:** Reporte CDR
- **Repositorio:** tlania-reports
- **Pasos:** 1. Abrir el Reporte CDR con la interfaz en español.
- **Observado:** El botón rojo de la barra dice *Delete* y el aviso sin filas seleccionadas dice *No row(s) selected*.
- **Esperado:** Los textos salen en español.
- **Evidencia:** [02-cdr-resultados.png](../img/ui/reportes/02-cdr-resultados.png)
- **Causa:** `modules/cdrreport/themes/default/js/javascript.js` línea 51: textos escritos en inglés aunque `lang/es.lang` los traduce.
- **Reparación:** Pasar los textos desde la plantilla, como ya se hace con el mensaje de confirmación.
- **Estado:** **Corregida** en tlania-reports, rama `fix/ui-cdr-i18n`, commit `e89837d`, con prueba `tests/cdr_toolbar_i18n_test.php`; comprobada en la VM.

#### REP-003 · baja · Abierta

- **Página:** Reporte CDR
- **Repositorio:** tlania-reports
- **Pasos:** 1. Abrir el Reporte CDR con datos.
- **Observado:** Las palabras *Mostrar* y *Mostrando registros...* aparecen cortadas por el borde izquierdo (*ostrar*).
- **Esperado:** Texto completo.
- **Evidencia:** [02-cdr-resultados.png](../img/ui/reportes/02-cdr-resultados.png)
- **Causa:** Hoja de estilos de DataTables del módulo (`modules/cdrreport/themes/default/css/1_datatables.min.css`) frente a `tania.css` línea 431: el contenedor recorta su primer carácter.
- **Reparación:** Revisar el relleno izquierdo de `.dataTables_length` y `.dataTables_info`.
- **Estado:** Abierta.

#### REP-004 · media · Reparada en rama

- **Página:** Resumen, Llamadas Perdidas, Logs de Asterisk y demás páginas con filtro
- **Repositorio:** tlania-framework
- **Pasos:** 1. Abrir el filtro con la flechita.
- **Observado:** El panel es una caja blanca casi transparente que tapa la tabla; sus etiquetas claras no se leen y queda cortado por la tarjeta.
- **Esperado:** Panel con los colores del tema, dentro del flujo de la página.
- **Evidencia:** [ev-rep-004.png](../img/ui/reportes/ev-rep-004.png)
- **Causa:** `framework/html/themes/tania3/table.css` líneas 94-106: `#neo-table-header-filterrow` es una caja flotante blanca del tema claro (`position: absolute`, `background-color: #fff`, `opacity: 0.94`).
- **Reparación:** Sobrescribirla en `tania.css` con los colores del tema y `position: static`.
- **Estado:** **Corregida** en tlania-framework, rama `fix/ui-filter-button`, commit `c085a7b`, con prueba; comprobada en el navegador.

#### REP-005 · baja · Abierta

- **Página:** Todas las páginas con selector de fecha
- **Repositorio:** tlania-framework
- **Pasos:** 1. Abrir cualquier filtro de fechas (Reporte CDR, Vacaciones, Reporte Gráfico).
- **Observado:** Las fechas salen con el mes en inglés: *02 Dec 2026*.
- **Esperado:** Mes en español: *02 dic 2026*.
- **Evidencia:** [12-vacaciones.png](../img/ui/correo/12-vacaciones.png)
- **Causa:** `framework/html/libs/paloSantoForm.class.php` línea 515: formato `dd M yy` y el selector de fechas no tiene los nombres de mes en español.
- **Reparación:** Cargar los nombres de mes del selector de fechas desde el idioma activo, o usar un formato numérico.
- **Estado:** Abierta.

#### REP-006 · baja · Abierta

- **Página:** Reporte Gráfico
- **Repositorio:** tlania-reports
- **Pasos:** 1. Elegir una extensión con llamadas. 2. Pulsar *Mostrar*.
- **Observado:** El pastel ocupa todo el ancho de la tarjeta y es más alto que la pantalla.
- **Esperado:** Gráfica de tamaño acotado.
- **Evidencia:** [ev-rep-006.png](../img/ui/reportes/ev-rep-006.png)
- **Causa:** El lienzo de la gráfica toma el ancho completo del contenedor sin altura máxima.
- **Reparación:** Limitar el alto del lienzo (por ejemplo `max-height` o la opción `maintainAspectRatio`).
- **Estado:** Abierta.

#### REP-007 · baja · Abierta

- **Página:** Reporte de Facturación
- **Repositorio:** tlania-reports
- **Pasos:** 1. Abrir la página sin troncales habilitadas.
- **Observado:** El aviso remite a *Reportes > Tarifación > Configuración*.
- **Esperado:** El aviso nombra el menú real: *Reportes > Facturación > Configuración de Facturación*.
- **Evidencia:** [09-reporte-de-facturacion.png](../img/ui/reportes/09-reporte-de-facturacion.png)
- **Causa:** Texto del aviso en el módulo `billing_report` de tlania-reports con el nombre antiguo del menú.
- **Reparación:** Cambiar el texto del aviso y su traducción.
- **Estado:** Abierta.

#### REP-008 · baja · Abierta

- **Página:** Facturación: Tarifas
- **Repositorio:** tlania-reports
- **Pasos:** 1. Pulsar *Crear Nueva Tarifa*. 2. Llenar prefijo, tarifa y nombre. 3. Guardar.
- **Observado:** La lista *Línea Troncal* está vacía y al guardar sale *La troncal no está habilitada para tarifación*.
- **Esperado:** Un aviso que explique que primero hay que habilitar una troncal para facturar, o la forma de hacerlo desde ahí.
- **Evidencia:** [08-tarifas.png](../img/ui/reportes/08-tarifas.png)
- **Causa:** Validación del formulario sin un caso específico para «no hay troncales habilitadas».
- **Reparación:** Mostrar el motivo cuando la lista de troncales esté vacía y enlazar a *Configuración de Facturación*.
- **Estado:** Abierta.

#### REP-009 · baja · Reparada en rama

- **Página:** Reporte CDR (`menu=cdrreport`)
- **Repositorio:** tlania-reports
- **Pasos:** 1. Tener llamadas en el periodo. 2. Abrir Reportes › Reporte CDR en el tema oscuro.
- **Observado:** Debajo de la tabla, la gráfica de llamadas sale en un recuadro blanco brillante que rompe el tema oscuro.
- **Esperado:** La gráfica con el fondo y los colores de texto del tema.
- **Evidencia:** Central de laboratorio alpha.4 (2026-12-04), [02-cdr-resultados.png](../img/ui/reportes/02-cdr-resultados.png).
- **Causa:** `tlania-reports/modules/cdrreport/themes/default/datatables.tpl:61` fija `#myChart{background-color:white}`; es la misma regla que PBX-003 en Grabaciones. Quitarla sola no basta: Chart.js dibuja ejes y leyendas en gris oscuro, que no se leerían sobre el fondo oscuro.
- **Reparación:** Quitar el fondo fijo y dar a Chart.js los colores del tema (texto y rejilla) en los dos módulos; conviene repararla junto con PBX-003.
- **Estado:** Reparada en la rama `fix/ui-cdr-chart-dark` de `tlania-reports` (commits `5bde65a` y `93cdcae`), con la prueba nueva `tests/chart_theme_test.sh`. Verificada en la central de laboratorio con el tema oscuro y al cambiar de tema sin recargar. Verificada de nuevo el 2026-12-04 en la segunda central de laboratorio (VM 110, alpha.4 reinstalada desde la ISO, con paquetes de laboratorio `+lab1`).

#### REP-010 · baja · Reparada en rama

- **Página:** Reporte CDR (`menu=cdrreport`)
- **Repositorio:** tlania-reports
- **Pasos:** 1. Abrir Reportes › Reporte CDR. 2. Mirar la línea del filtro aplicado.
- **Observado:** La fecha del filtro sale con el mes en inglés (por ejemplo, «04 Dec 2026»).
- **Esperado:** El mes abreviado en español.
- **Evidencia:** Segunda central de laboratorio (VM 110, alpha.4, 2026-12-04); sin imagen.
- **Causa:** `modules/cdrreport/index.php:347` escribe la fecha tal como la entrega el selector (`d M Y`); es el mismo caso que PBX-004 en Grabaciones.
- **Reparación:** Traducir el mes con el catálogo de idioma, como en Grabaciones.
- **Estado:** Reparada en la rama `fix/ui-cdr-filter-date-spanish` de `tlania-reports` (commit `5d69426`, PR #11), con la prueba nueva `tests/cdr_filter_date_i18n_test.php`. Verificada en la segunda central de laboratorio (VM 110): «04 dic 2026».

#### REP-011 · baja · Reparada en rama

- **Página:** Reporte CDR (`menu=cdrreport`)
- **Repositorio:** tlania-reports
- **Pasos:** 1. Abrir Reportes › Reporte CDR. 2. Mirar los controles de la tabla.
- **Observado:** Se corta la primera letra de «Mostrar 10 registros» y de «Mostrando registros…».
- **Esperado:** Los textos completos.
- **Evidencia:** Segunda central de laboratorio (VM 110, alpha.4, 2026-12-04); sin imagen.
- **Causa:** Filas `.row` de Bootstrap (margen de -15px) dentro de columnas `.nopadding`; es la misma causa que en PBX-004.
- **Reparación:** Quitar el margen negativo de esas filas en el módulo.
- **Estado:** Reparada en la rama `fix/ui-cdr-length-clip` de `tlania-reports` (commit `f29da5f`, PR #12, apilada sobre `fix/ui-cdr-chart-dark`, PR #10), con la prueba nueva `tests/cdr_length_clip_test.php`. Verificada en la segunda central de laboratorio (VM 110).

### Agenda

#### AGE-001 · media · Reparada en rama

- **Página:** Calendario
- **Repositorio:** tlania-agenda
- **Pasos:** 1. Abrir *Agenda > Calendario*. 2. Abrir un evento y pulsar *Eliminar*.
- **Observado:** Meses, días y botones en inglés (*December 2026*, *MON*, *today*, *month*, *week*, *day*), y el aviso de eliminar dice *Are you sure this event should be removed?*.
- **Esperado:** Todo en español.
- **Evidencia:** [ev-age-001.png](../img/ui/agenda/ev-age-001.png)
- **Causa:** `modules/calendar/themes/default/js/fullcalendar.js` líneas 63-69 (nombres de meses y días fijos en inglés) y `javascript.js` línea 365 (aviso escrito en inglés).
- **Reparación:** Pasar los nombres de meses y días y los textos de los botones desde el archivo de idioma, y traducir el aviso.
- **Estado:** **Reparada** en la rama `fix/agenda-calendar-spanish` de `tlania-agenda` (commit `427cca9`), con la prueba nueva `tests/calendar_spanish_test.php`, que falla sobre `main` y pasa en la rama. Verificada en la central de laboratorio: calendario grande y pequeño en español y aviso «¿Seguro que desea eliminar este evento?». Verificada de nuevo el 2026-12-04 en la segunda central de laboratorio (VM 110, alpha.4 reinstalada desde la ISO, con paquetes de laboratorio `+lab1`).

#### AGE-002 · baja · Abierta

- **Página:** Libreta de Direcciones
- **Repositorio:** tlania-agenda
- **Pasos:** 1. Marcar un contacto. 2. Pulsar *Eliminar*.
- **Observado:** El aviso dice *Estás seguro de eliminar el contacto.* sin signos de interrogación.
- **Esperado:** *¿Estás seguro de eliminar el contacto?*
- **Evidencia:** Texto del aviso.
- **Causa:** `modules/address_book/lang/es.lang` línea 27.
- **Reparación:** Corregir la frase.
- **Estado:** Abierta.

#### AGE-003 · baja · Abierta

- **Página:** Libreta de Direcciones
- **Repositorio:** tlania-agenda
- **Pasos:** 1. Elegir *Externo* en el filtro.
- **Observado:** La dirección de la barra queda en `select_directory_type=internal` aunque se vea el directorio externo.
- **Esperado:** La dirección refleja el directorio mostrado.
- **Evidencia:** Observación en pantalla.
- **Causa:** El formulario se envía por POST con el valor externo mientras la dirección conserva el valor anterior.
- **Reparación:** Enviar el filtro por GET o actualizar la dirección. Solo es estético.
- **Estado:** Abierta.

### Correo

#### COR-001 · baja · Reparada en rama

- **Página:** Listas de Correo
- **Repositorio:** tlania-email_admin
- **Pasos:** 1. Abrir *Correo Electrónico > Listas de Correo*.
- **Observado:** El aviso dice *Mailman no está empaquetado para EL10*, un sistema que Tlania no usa.
- **Esperado:** Un aviso que no nombre otro sistema operativo.
- **Evidencia:** [10-listas-de-correo.png](../img/ui/correo/10-listas-de-correo.png)
- **Causa:** `modules/email_list/index.php` línea 84 y los archivos de idioma.
- **Reparación:** Quitar el nombre del sistema del aviso.
- **Estado:** **Corregida** en tlania-email_admin, rama `fix/ui-email-list-message`, commit `19c208d`, con prueba `tests/email_list_message_test.php`. La función sigue sin estar disponible (Mailman no está empaquetado).

#### COR-002 · baja · Abierta

- **Página:** Vacaciones
- **Repositorio:** tlania-email_admin
- **Pasos:** 1. Abrir *Correo Electrónico > Vacaciones*.
- **Observado:** El enlace *Escoger otra cuenta de correo* aparece con el texto recortado y un contorno extraño.
- **Esperado:** Enlace legible.
- **Evidencia:** [12-vacaciones.png](../img/ui/correo/12-vacaciones.png)
- **Causa:** Estilo del enlace `#getEmails` dentro de la celda del formulario.
- **Reparación:** Quitar el contorno y el recorte del enlace.
- **Estado:** Abierta.

#### COR-003 · baja · Reparada en rama

- **Página:** Vacaciones
- **Repositorio:** tlania-email_admin
- **Pasos:** 1. Habilitar la respuesta. 2. Pulsar *Desactivar mensaje de vacaciones*.
- **Observado:** El aviso dice *Mensaje de vacaciones ha sido desabilitado*.
- **Esperado:** *deshabilitado*.
- **Evidencia:** Texto del aviso.
- **Causa:** `modules/vacations/lang/es.lang` línea 42.
- **Reparación:** Corregir la palabra.
- **Estado:** **Corregida** en tlania-email_admin, rama `fix/ui-vacations-typo`, commit `d592153`, con prueba `tests/vacations_message_test.php`.

#### COR-004 · baja · Abierta

- **Página:** Estadísticas
- **Repositorio:** tlania-email_admin
- **Pasos:** 1. Entregar un mensaje a una cuenta. 2. Abrir *Estadísticas*.
- **Observado:** Las dos gráficas dicen *Nada que mostrar todavía*.
- **Esperado:** Mostrar el mensaje entregado, o explicar cuándo habrá datos.
- **Evidencia:** [11-estadisticas.png](../img/ui/correo/11-estadisticas.png)
- **Causa:** No investigada: puede que las estadísticas se calculen a partir de un registro que se procesa más tarde.
- **Reparación:** Investigar de dónde salen los datos y cuándo se actualizan.
- **Estado:** Abierta (por investigar).

### Seguridad

#### SEG-000 · alta · Reparada en rama

- **Página:** Configuración PBX (F-001)
- **Repositorio:** tlania-framework
- **Pasos:** 1. Entrar como administrador. 2. Abrir Configuración PBX de 3 a 5 veces.
- **Observado:** Cada carga dejaba `AH01797` para `/admin/index.cgi` e `index.pl` y Fail2Ban bloqueaba al administrador 12 horas.
- **Esperado:** Abrir la página no debe generar errores ni bloqueos.
- **Evidencia:** Registro de Apache y de Fail2Ban del 2026-12-02.
- **Causa:** Apache **suma** las directivas `DirectoryIndex` de un mismo contexto: la lista de Debian (`index.html index.cgi index.pl index.php …`) quedaba delante de la de `tlania.conf`, y `admin/.htaccess` niega esos archivos. (La causa sospechada en F-001, que `tlania.conf` no llegaba a `/admin`, no era cierta.)
- **Reparación:** `DirectoryIndex disabled` antes de la lista propia en `tlania.conf`.
- **Estado:** **reparado en rama** `fix/ui-admin-directoryindex` (tlania-framework, c964644), con prueba en `tests/web_dropins_test.sh`. Verificado: 6 aperturas en un minuto, 0 líneas nuevas, 0 bloqueos

#### SEG-001 · media · Reparada en rama

- **Página:** Reglas del cortafuegos > Nueva Regla (todos los diálogos Bootstrap)
- **Repositorio:** tlania-framework
- **Pasos:** 1. Abrir Reglas del Cortafuegos. 2. Pulsar Nueva Regla.
- **Observado:** El diálogo tiene fondo blanco y las etiquetas (Tráfico, Interfaz, Dirección Origen…) son crema sobre blanco: casi no se leen.
- **Esperado:** Diálogo con el tema oscuro y texto legible.
- **Evidencia:** [seg-001-dialogo-antes.png](../img/ui/seguridad/fallas/seg-001-dialogo-antes.png)
- **Causa:** `bootstrap.css` pinta `.modal-content` de blanco; el tema `tania3` solo cambia el color del texto y no sobrescribe `.modal-content` (sí sobrescribe el `.modal-card-body` de Bulma).
- **Reparación:** Sobrescribir `.modal-content`, `.modal-header` y `.modal-footer` con los tokens del tema.
- **Estado:** **reparado en rama** `fix/ui-theme-modal-content` (tlania-framework, b42da6c y ae1de5d), con prueba en `tests/theme_modal_test.sh`

#### SEG-002 · alta · Reparada en rama

- **Página:** Reglas del cortafuegos > Nueva Regla y Editar
- **Repositorio:** tlania-framework + tlania-security
- **Pasos:** 1. Abrir una regla. 2. Intentar pulsar Guardar o Cancelar.
- **Observado:** El diálogo se ve atenuado, aparece 283 px más abajo y su capa oscura **intercepta todos los clics**: no se podía guardar ni cancelar con el ratón.
- **Esperado:** El diálogo debe poder usarse.
- **Evidencia:** Prueba automática: `<div class="modal-backdrop fade in"> intercepts pointer events` al pulsar Guardar.
- **Causa:** `.neo-module-content` conserva una `transform` (la animación `tl-rise` usa `fill-mode: both`) y un `container-type: inline-size`: es un contexto de apilamiento y el bloque contenedor de los hijos `position: fixed`, así que el diálogo quedaba bajo la capa que Bootstrap añade al `body`. Además `sec_rules` desplaza el diálogo con `.css('top', $(window).scrollTop())`, un truco de Bootstrap antiguo.
- **Reparación:** Mover cada diálogo al `body` al abrirlo (`tlania-shell.js`), darle estilos propios fuera de `.main-content` y quitar el desplazamiento por `scrollTop` en `sec_rules`.
- **Estado:** **reparado en rama** `fix/ui-theme-modal-content` (tlania-framework, ae1de5d) y `fix/ui-sec-rules-modal-top` (tlania-security, 567311c). Los dos cambios van juntos. Verificado con clics reales: crear, editar, cancelar, activar y borrar

#### SEG-003 · baja · Abierta

- **Página:** Reglas del cortafuegos (mensajes)
- **Repositorio:** tlania-security
- **Pasos:** 1. Desplazar la página hacia abajo. 2. Borrar o activar una regla.
- **Observado:** Sin verificar: los mensajes de confirmación (`toastr`) podrían salir fuera de la pantalla.
- **Esperado:** El mensaje debe verse.
- **Evidencia:** 
- **Causa:** `sec_rules/themes/default/js/javascript.js` usa `toastr[...](...).css('top', $(window).scrollTop())` en 11 lugares: el mismo truco que SEG-002.
- **Reparación:** Quitar esos desplazamientos y comprobar que el mensaje se ve con la página desplazada.
- **Estado:** abierta (sospecha, no verificada)

#### SEG-004 · baja · Abierta

- **Página:** Definir puertos, IPs bloqueadas, GeoIP KEY
- **Repositorio:** tlania-security
- **Pasos:** Eliminar un puerto; desbloquear una IP; abrir GeoIP KEY.
- **Observado:** Las confirmaciones salen en inglés (*Are you sure you wish to delete the port(s).?*, *…unban the record(s).?*). En GeoIP KEY hay texto mezclado (*License Key obtenida de maxmind.com*) y las erratas *obteber* y *aqui*.
- **Esperado:** Todo en español.
- **Evidencia:** [14-geoip-clave.png](../img/ui/seguridad/14-geoip-clave.png)
- **Causa:** Cadenas sin traducir o escritas a mano en el módulo.
- **Reparación:** Añadirlas al archivo de idioma `es` y corregir las erratas.
- **Estado:** abierta

#### SEG-005 · media · Abierta

- **Página:** Fail2Ban > Administrador
- **Repositorio:** tlania-security
- **Pasos:** Abrir la lista de cárceles.
- **Observado:** La lista blanca de fábrica solo tiene `127.0.0.1` y `::1`. La dirección del administrador no está protegida, y por eso F-001 lo bloqueaba.
- **Esperado:** La dirección de administración debería poder protegerse con facilidad.
- **Evidencia:** [16-fail2ban-administrador.png](../img/ui/seguridad/16-fail2ban-administrador.png)
- **Causa:** Valor por defecto del módulo.
- **Reparación:** Documentarlo en el manual y valorar que el primer arranque pida una red de confianza.
- **Estado:** abierta (decisión de diseño)

#### SEG-006 · baja · Abierta

- **Página:** Mapa GeoIP
- **Repositorio:** tlania-security
- **Pasos:** Abrir la página sin clave de GeoIP.
- **Observado:** Panel vacío, sin mapa ni mensaje.
- **Esperado:** Un mensaje que diga que falta la clave o los datos de GeoIP.
- **Evidencia:** [15-geoip-mapa.png](../img/ui/seguridad/15-geoip-mapa.png)
- **Causa:** La página no comprueba que exista la base de datos de GeoIP.
- **Reparación:** Mostrar un aviso con el enlace a GeoIP KEY.
- **Estado:** abierta

#### SEG-007 · baja · Abierta

- **Página:** Diálogo de reglas
- **Repositorio:** tlania-security
- **Pasos:** Abrir Nueva Regla.
- **Observado:** Los desplegables de Chosen (tráfico, interfaz, protocolo, acción) siguen claros sobre el diálogo oscuro. Es solo estético.
- **Esperado:** Desplegables con el tema oscuro.
- **Evidencia:** [06-regla-nueva.png](../img/ui/seguridad/06-regla-nueva.png)
- **Causa:** El estilo de Chosen no usa los tokens del tema.
- **Reparación:** Estilar `.chosen-container` y `.chosen-single` con los tokens.
- **Estado:** abierta

#### SEG-008 · baja · No reproducible

- **Página:** Reglas del cortafuegos > Nueva Regla
- **Repositorio:** tlania-security
- **Pasos:** Elegir TCP y guardar enseguida.
- **Observado:** Una vez se guardó la regla con los puertos HTTP/HTTP en vez de CUALQUIERA.
- **Esperado:** Los puertos que muestra el formulario.
- **Evidencia:** 
- **Causa:** No se reprodujo: la base de datos guarda lo que envía el formulario (otra regla creada igual guardó `ANY`/`ANY`). Probable carrera de mi guion al rellenar el formulario mientras se cargaba la lista de puertos.
- **Reparación:** Comprobar si al elegir el protocolo la lista de puertos se rellena de forma asíncrona y cambia el valor elegido.
- **Estado:** no reproducible

#### SEG-009 · baja · Reparada en rama

- **Página:** Fail2Ban > IPs Bloqueadas
- **Repositorio:** tlania-security
- **Pasos:** 1. Provocar un bloqueo (5 registros SIP con contraseña equivocada). 2. Abrir IPs Bloqueadas. 3. Marcar la IP y pulsar Desbloquear.
- **Observado:** La columna dice «Country» y la confirmación «Are you sure you wish to unban the record(s).?», en inglés.
- **Esperado:** Columna «País» y confirmación en español.
- **Evidencia:** `docs/capacitacion/img/pasos/f2b-01-bloqueada.png`
- **Causa:** `es.lang` traducía «Country» como «Country» y no tenía la cadena de la confirmación, que `deleteList` pasa por `_tr()`.
- **Reparación:** Agregar las dos cadenas a `es.lang` (y la confirmación a `en.lang`).
- **Estado:** **reparado en rama** `fix/security-fail2ban-spanish` (tlania-security, 808e479), con prueba en `tests/fb_banned_spanish_test.php`. Verificado en la central: «País» y «¿Seguro que desea desbloquear las direcciones marcadas?». Verificada de nuevo el 2026-12-04 en la segunda central de laboratorio (VM 110, alpha.4 reinstalada desde la ISO, con paquetes de laboratorio `+lab1`).

#### SEG-010 · media · Reparada en rama

- **Página:** Usuarios Golpeo de Puertos
- **Repositorio:** tlania-security
- **Pasos:** 1. Autorizar al usuario admin para HTTPS. 2. Proteger la interfaz. 3. Tocar con la clave de admin antes de que admin vuelva a iniciar sesión.
- **Observado:** El toque se rechaza: `acl_user.md5_password` de admin sigue vacío hasta su siguiente inicio de sesión.
- **Esperado:** Que la autorización baste, o que la pantalla avise que el usuario debe entrar una vez o cambiar su clave.
- **Evidencia:** `acl.db` antes y después del inicio de sesión (longitud 0 → 32)
- **Causa:** `paloSantoACL::_storePassword` solo guarda `md5(password)` al iniciar sesión o cambiar la clave de un usuario ya autorizado; autorizar no puede calcularlo porque no conoce la clave.
- **Reparación:** Mostrar el aviso al autorizar (la guía ya lo explica).
- **Estado:** Reparada en la rama `fix/security-knock-authorize-notice` de `tlania-security` (commit `c7cc8ef`), con la prueba nueva `tests/portknock_authorize_notice_test.php`. Verificada en la central de laboratorio: con un usuario autorizado sin clave, la lista muestra el aviso con su nombre. Verificada de nuevo el 2026-12-04 en la segunda central de laboratorio (VM 110, alpha.4 reinstalada desde la ISO, con paquetes de laboratorio `+lab1`).

#### SEG-011 · media · Reparada en rama

- **Página:** Cliente de ejemplo del golpeo de puertos
- **Repositorio:** tlania-security
- **Pasos:** 1. Compilar `/usr/src/portknock-client-sample/portknock-client.go`. 2. Tocar desde una computadora de la red local.
- **Observado:** El cliente obtiene su dirección de `http://checkip.dyndns.com/` (la IP pública) y la pone en el paquete; el validador exige que sea la dirección de origen, así que en la red local el toque se rechaza. Además consulta un servicio externo.
- **Esperado:** Un cliente que use la dirección local de salida, o que permita indicarla, sin servicios externos.
- **Evidencia:** `setup/usr/src/portknock-client-sample/portknock-client.go` líneas 37-56; `tlania-portknock-validate`: `$ipFuente !== $params[1]`
- **Causa:** Diseño heredado para tocar desde internet.
- **Reparación:** Opción `-ip` y, por omisión, la dirección local del socket hacia el servidor. Probado con un cliente equivalente: el toque desde la LAN abrió HTTPS.
- **Estado:** Reparada en la rama `fix/security-knock-client-local-ip` de `tlania-security` (commits `f5af06f`, `868b91d` y `4e0ea54`): opción `-ip` y, por omisión, la dirección local del socket; ya no consulta `checkip.dyndns.com`. Pruebas nuevas `tests/portknock_client_test.sh` y `portknock-client_test.go` (descifran el paquete como el validador). El toque real con este cliente no se repitió en la central, porque exige activar el golpeo de puertos en una interfaz; el cliente equivalente sí abrió HTTPS desde la LAN. Verificada de nuevo el 2026-12-04 en la segunda central de laboratorio (VM 110, alpha.4 reinstalada desde la ISO, con paquetes de laboratorio `+lab1`): solo el código instalado, sin un toque real.

#### SEG-012 · baja · Reparada en rama

- **Página:** Fail2Ban > IPs Bloqueadas
- **Repositorio:** tlania-security
- **Pasos:** 1. Abrir IPs Bloqueadas. 2. Leer la nota al pie de la tabla.
- **Observado:** La nota «Geolocation data provided either by…» sale en inglés.
- **Esperado:** La nota en español.
- **Evidencia:** Segunda central de laboratorio (VM 110, alpha.4, 2026-12-04); sin imagen.
- **Causa:** `modules/sec_fb_banned/index.php` escribía la nota sin pasarla por `_tr()`.
- **Reparación:** Pasar la nota por `_tr()` y agregarla a `es.lang` y `en.lang`.
- **Estado:** Reparada en la rama `fix/security-geoip-note-spanish` de `tlania-security` (commit `9a0d08d`, PR #14, apilada sobre la PR #11), con la comprobación nueva en `tests/fb_banned_spanish_test.php`. Verificada en la segunda central de laboratorio (VM 110).
