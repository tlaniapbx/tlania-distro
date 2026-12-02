<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->

# Fallas de Correo

Cada falla tiene un identificador, los pasos para reproducirla, lo observado, lo esperado, la evidencia, la causa sospechosa (con archivo y línea cuando se conoce) y su estado. Las rutas de evidencia son relativas a esta carpeta.

| id | área | página | pasos | observado | esperado | evidencia | causa sospechosa | reparación propuesta | estado |
|---|---|---|---|---|---|---|---|---|---|
| COR-001 | Correo | Listas de Correo | 1. Abrir *Correo Electrónico > Listas de Correo*. | El aviso dice *Mailman no está empaquetado para EL10*, un sistema que Tlania no usa. | Un aviso que no nombre otro sistema operativo. | `../../img/ui/correo/10-listas-de-correo.png` | `modules/email_list/index.php` línea 84 y los archivos de idioma. | Quitar el nombre del sistema del aviso. | **Corregida** en tlania-email_admin, rama `fix/ui-email-list-message`, commit `19c208d`, con prueba `tests/email_list_message_test.php`. La función sigue sin estar disponible (Mailman no está empaquetado). |
| COR-002 | Correo | Vacaciones | 1. Abrir *Correo Electrónico > Vacaciones*. | El enlace *Escoger otra cuenta de correo* aparece con el texto recortado y un contorno extraño. | Enlace legible. | `../../img/ui/correo/12-vacaciones.png` | Estilo del enlace `#getEmails` dentro de la celda del formulario. | Quitar el contorno y el recorte del enlace. | Abierta. |
| COR-003 | Correo | Vacaciones | 1. Habilitar la respuesta. 2. Pulsar *Desactivar mensaje de vacaciones*. | El aviso dice *Mensaje de vacaciones ha sido desabilitado*. | *deshabilitado*. | Texto del aviso. | `modules/vacations/lang/es.lang` línea 42. | Corregir la palabra. | **Corregida** en tlania-email_admin, rama `fix/ui-vacations-typo`, commit `d592153`, con prueba `tests/vacations_message_test.php`. |
| COR-004 | Correo | Estadísticas | 1. Entregar un mensaje a una cuenta. 2. Abrir *Estadísticas*. | Las dos gráficas dicen *Nada que mostrar todavía*. | Mostrar el mensaje entregado, o explicar cuándo habrá datos. | `../../img/ui/correo/11-estadisticas.png` | No investigada: puede que las estadísticas se calculen a partir de un registro que se procesa más tarde. | Investigar de dónde salen los datos y cuándo se actualizan. | Abierta (por investigar). |
