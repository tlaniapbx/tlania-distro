<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Ramas de reparación de la interfaz web

Durante la prueba de la interfaz se repararon 34 fallas del [registro](FALLAS.md) (33 completas y una en parte) en **28 ramas** de 9 repositorios, con 43 commits. Cada rama tiene su prueba, que falla sobre `main` y pasa en la rama, y se comprobó además en la central de laboratorio. Las 10 primeras ya están fusionadas en `main` de su repositorio (marcadas **En `main`**; comprobado el 2026-12-04). Las 12 siguientes están subidas a GitHub, cada una con su solicitud de cambios abierta y sin fusionar (marcadas **PR**). Las 6 últimas, `fix/pbx-busy-prompt-name`, `fix/pbxapi-php8-writes`, `fix/ui-cdr-chart-dark`, `fix/ui-monitoring-chart-dark`, `fix/security-knock-authorize-notice` y `fix/security-knock-client-local-ip`, solo están en los repositorios locales. Hasta que se fusionen, la ISO no lleva ninguna de las 18 pendientes.

Las rutas de los repositorios son locales de quien hizo la prueba; aquí solo se da el repositorio, la rama y los commits.

## Resumen

- **tlania-framework** · `fix/ui-admin-directoryindex` · commits `c964644`: F-001: Fail2Ban bloqueaba al administrador 12 horas al abrir Configuración PBX. **Prueba:** `tests/web_dropins_test.sh`; pasa; necesita el repositorio hermano `tlania-config_helpers` al lado. **En `main`.**
- **tlania-framework** · `fix/ui-filter-button` · commits `bf0de96`, `c085a7b`: REP-001: el botón *Mostrar Filtro* no hacía nada; REP-004: el panel del filtro salía blanco y casi transparente. **Prueba:** `tests/grid_filter_button_test.php`; pasa. **En `main`.**
- **tlania-framework** · `fix/ui-theme-modal-content` · commits `b42da6c`, `ae1de5d`: SEG-001: diálogos de Bootstrap ilegibles; SEG-002 (parte): la capa oscura se tragaba los clics. **Prueba:** `tests/theme_modal_test.sh`; pasa. **En `main`.**
- **tlania-framework** · `fix/ui-userextension-id` · commits `9586af0`: MIE-001: el enlace de Mi extensión abría la lista de usuarios. **Prueba:** `tests/userlist_userextension_test.php`; pasa. **En `main`.**
- **tlania-security** · `fix/ui-sec-rules-modal-top` · commits `567311c`: SEG-002 (parte): el diálogo de reglas se desplazaba 283 px. **Prueba:** `tests/sec_rules_modal_test.sh`; pasa. **En `main`.**
- **tlania-system** · `fix/ui-hardware-dark-panels` · commits `ed4f8aa`: SIS-001: texto ilegible en el Detector de Hardware. **Prueba:** `tests/hardware_detector_theme_test.sh`; pasa. **En `main`.**
- **tlania-reports** · `fix/ui-cdr-i18n` · commits `e89837d`: REP-002: botón y aviso del Reporte CDR en inglés. **Prueba:** `tests/cdr_toolbar_i18n_test.php`; pasa. **En `main`.**
- **tlania-email_admin** · `fix/ui-email-list-message` · commits `19c208d`: COR-001: el aviso de Listas de Correo nombraba EL10. **Prueba:** `tests/email_list_message_test.php`; pasa. **En `main`.**
- **tlania-email_admin** · `fix/ui-vacations-typo` · commits `d592153`: COR-003: «desabilitado» en el mensaje de Vacaciones. **Prueba:** `tests/vacations_message_test.php`; pasa. **En `main`.**
- **tlaniaPBX** · `fix/ui-pbx-a-l` · commits `175f3bbc`, `151ab064`, `a2e2e28e`, `cc52dfd6`: PBA-001: avisos de PHP en DAHDI; PBA-004 (parte a): tilde; PBA-006: un `%s` suelto; PBA-005: el control de flujo con índice 0 no tenía *Eliminar*. **Prueba:** `tests/dahdiconfig_analog_view_test.php`, `tests/dahdiconfig_es_catalog_test.php`, `tests/customappsreg_es_catalog_test.php`, `tests/daynight_action_bar_test.php`; pasan las 4. **En `main`.**
- **tlania-framework** · `fix/ui-change-password-dialog` · commits `f030ed1`: F-002: el botón *Actualizar* del diálogo de cambio de clave quedaba bajo el borde. **Prueba:** `tests/theme_modal_test.sh`; pasa. **PR #18 abierta.**
- **tlaniaPBX** · `fix/pbx-spanish-defaults` · commits `4e6e6f70`: PBA-008: el aviso de entrada de las salas de conferencia en inglés; PBA-009: Texto a Voz proponía `en-US`. **Prueba:** `tests/spanish_defaults_test.sh`; pasa. **PR #26 abierta.**
- **tlania-framework** · `fix/ui-pbx-alt-table-stripe` · commits `4341cfb`, `a043ea8`: PBA-011: la fila *Puertos FXS* de la pantalla de DAHDI salía crema sobre lila. **Prueba:** `tests/theme_tables_test.sh`; pasa. **PR #19 abierta.**
- **tlaniaPBX** · `fix/pbx-one-touch-record` · commits `4731399a`: PBA-010: el código `*1` (grabación a demanda) no grababa porque llamaba a `Macro`. **Prueba:** `tests/one_touch_record_test.php`; pasa. **PR #25 abierta.**
- **tlaniaPBX** · `fix/pbx-voicemail-email-es` · commits `c2630a22`: PBA-012: el correo del buzón de voz llegaba en inglés y con el enlace `AMPWEBADDRESS` sin cambiar. **Prueba:** `tests/voicemail_email_template_test.php`; pasa. **PR #27 abierta.**
- **tlaniaPBX** · `fix/pbx-es-yes-accent` · commits `ba31a48c`, `17b8016f`: PBA-013: «si» sin tilde en los interruptores sí/no de nueve catálogos. **Prueba:** `tests/es_yes_accent_test.php`; pasa. **PR #24 abierta.**
- **tlania-agenda** · `fix/agenda-calendar-spanish` · commits `427cca9`: AGE-001: meses, días, botones y aviso de borrar del calendario en inglés. **Prueba:** `tests/calendar_spanish_test.php`; pasa. **PR #8 abierta.**
- **tlania-control-panel** · `fix/ui-control-panel-spanish` · commits `635eb7f`: PBX-001: textos del Panel del Operador en inglés y áreas 4 a 9 sin acento. **Prueba:** `tests/panel_spanish_test.php`; pasa. **PR #8 abierta.**
- **tlania-security** · `fix/security-fail2ban-spanish` · commits `808e479`: SEG-009: la columna «Country» y la confirmación de desbloqueo de IPs Bloqueadas en inglés. **Prueba:** `tests/fb_banned_spanish_test.php`; pasa. **PR #11 abierta.**
- **tlania-system** · `fix/system-network-fqdn` · commits `c06c9c6`, `51ace09`, `f7da70f`, `a049a09`, `9ebf06c`, `1467fc2`: SIS-011: el formulario de Parámetros de Red traía el nombre corto y su validación impedía guardar; SIS-012: al guardar, `hostname -f` pasaba a responder `localhost`. **Prueba:** `tests/network_dhcp_test.php`; pasa. Cuatro revisiones de Gentle AI aprobadas. Las observaciones de la primera (alias de `127.0.1.1` perdidos, `/etc/hosts` sin línea `127.0.0.1`, mayúsculas) y de la segunda (nombre corto primero, otras líneas `127.0.1.1`) se corrigieron en `f7da70f` y `a049a09`. Las sugerencias de la tercera (líneas con sangría; pruebas de mayúsculas, comentarios y orden) se atendieron en `9ebf06c` y `1467fc2`. **PR #14 abierta**; `9ebf06c` y `1467fc2` todavía no están subidos.
- **tlania-framework** · `fix/ui-pbx-file-input` · commits `44996db`: PBZ-008: el botón «Escoja un archivo...» de Música en espera salía crema sobre blanco. **Prueba:** `tests/theme_file_input_test.sh`; pasa. En la central se aplicó encima de `fix/ui-pbx-alt-table-stripe`, que toca el mismo archivo en otra parte. **PR #20 abierta.**
- **tlaniaPBX** · `fix/pbx-daynight-typo` · commits `24599e17`: PBA-014: «encencido» en el modo anulado de Control de flujo de llamadas. **Prueba:** `tests/daynight_spanish_test.php`; pasa. **PR #23 abierta.**
- **tlaniaPBX** · `fix/pbx-busy-prompt-name` · commits `a8949205`: F-005: sin troncal libre se oía «todos los circuitos están ocupados» y luego silencio, porque el plan de marcado pedía `pls-try-call-later`, que no existe. **Prueba:** `tests/busy_prompt_test.php`; pasa.
- **tlania-framework** · `fix/pbxapi-php8-writes` · commits `f4047b2`, `ba5a48b`, `90f5a76`, `23e844a`: F-004: las escrituras de la API REST `pbxapi` (crear extensiones, troncales y rutas entrantes, y borrar) fallaban en PHP 8 y con MariaDB en modo estricto. **Prueba:** `tests/pbxapi_writes_php8_test.php`; pasa. En la central se crearon y borraron una extensión, troncales y una ruta entrante por la API, sin restos.
- **tlania-reports** · `fix/ui-cdr-chart-dark` · commits `5bde65a`: REP-009: el gráfico del Reporte CDR tenía fondo blanco fijo y texto oscuro en el tema oscuro. **Prueba:** `tests/chart_theme_test.sh`; pasa.
- **tlania-pbx** · `fix/ui-monitoring-chart-dark` · commits `85277fe`: PBX-003: el mismo fondo blanco fijo en el gráfico de Monitoreo. **Prueba:** `tests/chart_theme_test.sh`; pasa.
- **tlania-security** · `fix/security-knock-authorize-notice` · commits `c7cc8ef`: SEG-010: nada avisaba de que un usuario recién autorizado no puede tocar hasta que vuelva a iniciar sesión. **Prueba:** `tests/portknock_authorize_notice_test.php`; pasa.
- **tlania-security** · `fix/security-knock-client-local-ip` · commits `f5af06f`: SEG-011: el cliente de ejemplo ponía en el paquete la dirección pública que le daba `checkip.dyndns.com`, y el toque desde la red local fallaba. **Prueba:** `tests/portknock_client_test.sh` y `portknock-client_test.go`; pasan.

Las pruebas se ejecutaron una vez sobre cada rama. Las 18 ramas pendientes salen del `main` actual de su repositorio y avanzan en rápido.

## Orden y dependencias

1. **Las 10 ramas marcadas En `main` ya se fusionaron**, incluidas las dos de SEG-002 (`fix/ui-theme-modal-content` de tlania-framework y `fix/ui-sec-rules-modal-top` de tlania-security), que debían ir juntas.
2. **Las 12 ramas con PR** no dependen una de otra. Las cinco de tlaniaPBX (`fix/pbx-spanish-defaults`, `fix/pbx-one-touch-record`, `fix/pbx-voicemail-email-es`, `fix/pbx-es-yes-accent` y `fix/pbx-daynight-typo`) tocan archivos distintos. De las tres de tlania-framework, `fix/ui-change-password-dialog` toca otro archivo; `fix/ui-pbx-alt-table-stripe` y `fix/ui-pbx-file-input` cambian partes distintas de `tania-pbx.css` y se fusionan sin conflicto en cualquier orden. Las de tlania-agenda (`fix/agenda-calendar-spanish`), tlania-control-panel (`fix/ui-control-panel-spanish`), tlania-security (`fix/security-fail2ban-spanish`) y tlania-system (`fix/system-network-fqdn`) son independientes.
3. **Las 6 ramas locales** tampoco dependen de otras. `fix/pbx-busy-prompt-name` y `fix/pbx-one-touch-record` cambian partes distintas de `core/functions.inc.php` y se fusionan sin conflicto (comprobado con `git merge-tree`). Las dos de tlania-security tocan archivos distintos de `fix/security-fail2ban-spanish`.
4. **Después de fusionar**, hay que generar los paquetes de esos repositorios y reconstruir la ISO; en la ISO actual los archivos corregidos no están.

## Lo que no es una rama de reparación

- **Fallas abiertas**: están en [FALLAS.md](FALLAS.md), sección *Para la próxima ISO*, con la propuesta de cada una. Las de gravedad alta son Tlania Meet (EXT-001), la advertencia sobre `tlania-dahdi` en la pantalla de DAHDI (PBA-004, parte b) y las fuentes e iconos que se piden a Internet (PBZ-002).
- **Archivos copiados a mano en la central de laboratorio**: para comprobar las reparaciones se copiaron archivos corregidos a la central 205, con copia de seguridad de los originales. La fuente de verdad son los commits de estas ramas, no esos archivos.
