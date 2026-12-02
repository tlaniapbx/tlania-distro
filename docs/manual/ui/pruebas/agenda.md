<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->

# Pruebas de Agenda

Probado en la VM de pruebas con un evento y un contacto de ejemplo, eliminados al terminar. El usuario administrador no tiene extensión asociada.

Resultados: **11** funcionan, **1** con nota, **1** fallan y **3** sin probar.

| Página | Función | Resultado | Nota |
|---|---|---|---|
| Calendario | Cargar el calendario | Funciona | Mes actual, con el día de hoy resaltado. |
| Calendario | Crear un evento | Funciona | Se dibuja en su día y queda guardado en la base de datos. |
| Calendario | Editar un evento | Funciona | Cambiar el nombre y guardar. |
| Calendario | Eliminar un evento | Funciona | Pide confirmación (en inglés: AGE-001) y lo borra. |
| Calendario | Descargar el calendario iCal | Funciona | Descarga `icalout.ics` con el evento. |
| Calendario | Vista de día | Funciona | Muestra el día completo. |
| Calendario | Vista de semana y salto con el calendario pequeño | No probado |  |
| Calendario | Recordatorio por llamada y aviso a invitados | No probado | Requieren una extensión asociada. |
| Calendario | Idioma de la interfaz | Falla | Meses, días y botones en inglés: AGE-001. |
| Libreta de Direcciones | Cargar la página | Funciona | Con el aviso de que el usuario no tiene extensión. |
| Libreta de Direcciones | Crear un contacto | Funciona | Queda en el directorio externo. |
| Libreta de Direcciones | Cambiar entre directorio interno y externo | Funciona | Recarga la página por sí sola. |
| Libreta de Direcciones | Editar un contacto | Funciona | *Editar*, cambiar el apellido y *Guardar*. |
| Libreta de Direcciones | Eliminar un contacto | Funciona | Casilla y botón *Eliminar*, con confirmación en español (sin signos de interrogación: AGE-002). |
| Libreta de Direcciones | Importar desde CSV, filtro por texto, llamar y transferir | No probado | Llamar y transferir requieren una extensión asociada. |
| Libreta de Direcciones | Dirección de la barra | Funciona con nota | Dice `internal` aunque se vea el directorio externo: AGE-003 (estético). |
