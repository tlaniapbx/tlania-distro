<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Pruebas: Mi extensión

Resultado de cada función de Mi extensión.

Resultados posibles: *funciona*, *funciona con nota*, *falla* y *no probado* (con el motivo). Las páginas están descritas en [`../02-mi-extension.md`](../02-mi-extension.md).

| Página | Función | Resultado | Nota |
|---|---|---|---|
| Ajustes | Mostrar el aviso cuando no hay extensión asociada | funciona |  |
| Ajustes | Enlace «aquí» | falla | Abría la lista de usuarios (MIE-001); corregido en una rama. |
| Formulario de extensión | Mostrar el formulario (con la corrección) | funciona con nota | Se ve sin el tema (MIE-002). |
| Formulario de extensión | Asociar una extensión y guardar | no probado | No había extensiones creadas en esta instalación. |
| Ajustes | Desvíos, no molestar y contraseña de voz | no probado | Solo aparecen cuando el usuario tiene una extensión. |

Total: 5 funciones; 1 funcionan, 1 con nota, 1 fallan, 2 sin probar.
