<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->

# Pruebas: módulos de la PBX de la m a la z

Probado en la central de pruebas (VM 205 con la ISO con DAHDI), con un navegador automatizado, 1366x900. Todo elemento creado llevaba el prefijo `uitest` y se borró al terminar; no se registró ninguna troncal ni se hizo ninguna llamada.

| módulo | función | resultado | nota |
|---|---|---|---|
| `miscapps` | Crear, aparecer en la lista, abrir, (editar), borrar | funciona |  |
| `music` | Crear, aparecer en la lista, abrir, (editar), borrar | funciona |  |
| `paging` | Crear, aparecer en la lista, abrir, (editar), borrar | funciona |  |
| `parking` | Crear, aparecer en la lista, abrir, (editar), borrar | funciona |  |
| `queueprio` | Crear, aparecer en la lista, abrir, (editar), borrar | funciona |  |
| `queues` | Crear, aparecer en la lista, abrir, (editar), borrar | funciona |  |
| `ringgroups` | Crear, aparecer en la lista, abrir, (editar), borrar | funciona |  |
| `setcid` | Crear, aparecer en la lista, abrir, (editar), borrar | funciona |  |
| `timegroups` | Crear, aparecer en la lista, abrir, (editar), borrar | funciona |  |
| `tts` | Crear, aparecer en la lista, abrir, (editar), borrar | funciona |  |
| `writequeuelog` | Crear, aparecer en la lista, abrir, (editar), borrar | funciona |  |
| `superfecta` | Crear, aparecer en la lista, abrir, (editar), borrar | funciona |  |
| `ttsadmin` | Crear, aparecer en la lista, abrir, (editar), borrar | funciona |  |
| `miscdests` | Crear, aparecer en la lista, abrir, (editar), borrar (con edición) | funciona |  |
| `pinsets` | Crear, aparecer en la lista, abrir, (editar), borrar (con edición) | funciona |  |
| `timeconditions` | Crear, aparecer en la lista, abrir, (editar), borrar | funciona | con un grupo horario temporal y dos destinos |
| `trunks` | Crear troncal PJSIP, aparecer en la lista, borrar | funciona con nota | hay que rellenar el nombre interno además del nombre (PBZ-007); sin servidor ni registro |
| `trunkbalance` | Crear, aparecer en la lista, abrir, (editar), borrar | funciona | con una troncal temporal |
| `routing` | Crear, aparecer en la lista, abrir, (editar), borrar | funciona | con una troncal temporal y un patrón |
| `managersettings` | Abrir y guardar sin cambios | funciona |  |
| `outroutemsg` | Abrir y guardar sin cambios | funciona |  |
| `phpagiconf` | Abrir y guardar sin cambios | funciona |  |
| `pjsipsettings` | Abrir y guardar sin cambios | funciona |  |
| `queuemetrics` | Abrir y guardar sin cambios | funciona |  |
| `music` | Filtro de búsqueda de la lista (Buscar) | funciona | oculta con un texto sin coincidencias y vuelve a mostrar al borrarlo |
| `parking` | Filtro de búsqueda de la lista (Buscar) | funciona | oculta con un texto sin coincidencias y vuelve a mostrar al borrarlo |
| `paging` | Filtro de búsqueda de la lista (Buscar) | funciona | oculta con un texto sin coincidencias y vuelve a mostrar al borrarlo |
| `modules` | Abrir y revisar el listado | funciona con nota | mensaje en inglés (PBZ-003); no se instaló ni se quitó ningún módulo |
| `phpinfo` | Abrir | funciona |  |
| `printextensions` | Abrir | funciona |  |
| `weakpasswords` | Abrir y leer el resultado | funciona con nota | pantalla de carga larga (PBZ-004) |
| `restart` | Abrir | funciona con nota | pantalla de carga larga (PBZ-004); no se pulsó Reiniciar Teléfonos: no hay teléfonos |
| `sipsettings` | Abrir | funciona con nota | chan_sip no está disponible, la página remite a Configuración PJSIP; pantalla de carga larga (PBZ-004) |
| `recordings` | Abrir y ver las tres pestañas | funciona |  |
| `recordings` | Subir un archivo de audio | no probado de principio a fin | el campo del nombre no está en la pestaña de subida (PBZ-005) |
| `recordings` | Grabar desde el navegador / desde el teléfono | no probado | necesita micrófono o teléfono |
| `vmblast` | Abrir y validar el formulario | funciona | avisa que hay que elegir al menos un buzón |
| `vmblast` | Crear, abrir y borrar un grupo | no probado | la central de pruebas no tiene extensiones con buzón |
| `voicemail` | Abrir y revisar | funciona |  |
| `voicemail` | Guardar | no probado | las casillas Eliminar borran mensajes: no se tocó |
| `(todas)` | Aplicar Cambios (barra superior) | funciona | tras los cambios de prueba la barra desapareció al aplicar |
| `(todas)` | Estilo y diseño a 1366x900 | funciona con nota | el panel de la lista tapa parte del formulario (PBZ-001); las páginas cargan Font Awesome y Google Fonts de internet (PBZ-002) |

Total: 42 filas; 38 funcionan (con o sin nota); 4 sin probar de principio a fin.
