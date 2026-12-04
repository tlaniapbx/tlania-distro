<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->

# Fallas de Agenda

Cada falla tiene un identificador, los pasos para reproducirla, lo observado, lo esperado, la evidencia, la causa sospechosa (con archivo y línea cuando se conoce) y su estado. Las rutas de evidencia son relativas a esta carpeta.

| id | área | página | pasos | observado | esperado | evidencia | causa sospechosa | reparación propuesta | estado |
|---|---|---|---|---|---|---|---|---|---|
| AGE-001 | Agenda | Calendario | 1. Abrir *Agenda > Calendario*. 2. Abrir un evento y pulsar *Eliminar*. | Meses, días y botones en inglés (*December 2026*, *MON*, *today*, *month*, *week*, *day*), y el aviso de eliminar dice *Are you sure this event should be removed?*. | Todo en español. | `../../img/ui/agenda/ev-age-001.png` | `modules/calendar/themes/default/js/fullcalendar.js` líneas 63-69 (nombres de meses y días fijos en inglés) y `javascript.js` línea 365 (aviso escrito en inglés). | Pasar los nombres de meses y días y los textos de los botones desde el archivo de idioma, y traducir el aviso. | **Reparada** en la rama `fix/agenda-calendar-spanish` de `tlania-agenda` (commit `427cca9`), con la prueba nueva `tests/calendar_spanish_test.php`, que falla sobre `main` y pasa en la rama. Verificada en la central de laboratorio: calendario grande y pequeño en español y aviso «¿Seguro que desea eliminar este evento?». Verificada de nuevo el 2026-12-04 en la segunda central de laboratorio (VM 110, alpha.4 reinstalada desde la ISO, con paquetes de laboratorio `+lab1`). |
| AGE-002 | Agenda | Libreta de Direcciones | 1. Marcar un contacto. 2. Pulsar *Eliminar*. | El aviso dice *Estás seguro de eliminar el contacto.* sin signos de interrogación. | *¿Estás seguro de eliminar el contacto?* | Texto del aviso. | `modules/address_book/lang/es.lang` línea 27. | Corregir la frase. | Abierta. |
| AGE-003 | Agenda | Libreta de Direcciones | 1. Elegir *Externo* en el filtro. | La dirección de la barra queda en `select_directory_type=internal` aunque se vea el directorio externo. | La dirección refleja el directorio mostrado. | Observación en pantalla. | El formulario se envía por POST con el valor externo mientras la dirección conserva el valor anterior. | Enviar el filtro por GET o actualizar la dirección. Solo es estético. | Abierta. |
