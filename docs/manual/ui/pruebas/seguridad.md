<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Pruebas de la sección Seguridad

Probado el 2026-12-02 en la central de laboratorio (Debian 13, Tlania 0.1.0 alpha.3 con DAHDI), con el usuario `admin` y un navegador Chromium. Resultado por función: **funciona**, **funciona con nota**, **falla** o **no se probó** (con el motivo). Los objetos que se crearon (reglas, puertos, direcciones) usaron el prefijo `uitest` o direcciones del rango de documentación y se borraron al terminar.

| Página | Función | Resultado | Nota |
|---|---|---|---|
| Auditoría | Abrir y ver el día de hoy | funciona | |
| Auditoría | Mostrar el filtro | funciona | |
| Auditoría | Paginar y descargar | no se probó | La paginación se ve; la descarga no se ejecutó |
| Claves débiles | Abrir y listar | funciona | 1 renglón |
| Claves débiles | Filtro y descarga | no se probó | |
| Configuraciones avanzadas | Abrir | funciona | |
| Configuraciones avanzadas | Contraseñas que no coinciden | funciona | Muestra aviso, no cambia nada |
| Configuraciones avanzadas | Guardar una contraseña nueva | no se probó | Cambiaría la contraseña de la base de datos |
| Certificado HTTPS | Abrir | funciona con nota | Entrando por IP solo muestra el aviso, como está diseñado |
| Certificado HTTPS | Pedir el certificado | no se probó | Requiere un nombre de dominio público |
| Reglas del cortafuegos | Abrir y listar (29 reglas) | funciona | |
| Reglas del cortafuegos | Nueva regla: abrir el formulario | falla (reparado) | SEG-001, SEG-002: etiquetas ilegibles y capa que bloqueaba los clics |
| Reglas del cortafuegos | Crear una regla (entrada, TCP, descartar, rango de documentación) | funciona | Se guardó y apareció en la tabla antes de la regla final |
| Reglas del cortafuegos | Desactivar y volver a activar una regla | funciona | El ícono cambia de estado |
| Reglas del cortafuegos | Editar una regla (abrir y cancelar) | funciona | Tras el arreglo de SEG-002; antes el botón Cancelar era inalcanzable |
| Reglas del cortafuegos | Borrar con confirmación | funciona | |
| Reglas del cortafuegos | Desactivar todo el cortafuegos | no se probó | Podría cortar el acceso a la central de prueba |
| Definir puertos | Listar (2 páginas) | funciona | |
| Definir puertos | Definir un puerto | funciona | Aparece en la última página |
| Definir puertos | Eliminar un puerto | funciona con nota | La confirmación sale en inglés (SEG-004) |
| Lista blanca | Agregar una dirección | funciona | |
| Lista blanca | Dirección no válida | funciona | Muestra aviso de validación |
| Lista blanca | Eliminar con confirmación | funciona | |
| Interfaces del golpeo de puertos | Abrir y listar | funciona | |
| Interfaces del golpeo de puertos | Desproteger una interfaz | no se probó | No había interfaces protegidas |
| Usuarios del golpeo de puertos | Abrir y abrir el formulario de nuevo usuario | funciona | |
| Usuarios del golpeo de puertos | Autorizar y revocar | no se probó | Habría que activar el golpeo |
| GeoIP KEY | Abrir | funciona con nota | Texto mezclado en inglés y una errata (SEG-004) |
| GeoIP KEY | Guardar sin clave | funciona | Muestra *Clave de licencia no válida* |
| GeoIP KEY | Guardar una clave real | no se probó | Requiere una cuenta de MaxMind y red |
| Mapa GeoIP | Abrir | falla | Panel vacío, sin mensaje (SEG-006) |
| Fail2Ban: Administrador | Listar las 5 cárceles | funciona | |
| Fail2Ban: Administrador | Ver el detalle de una cárcel | funciona | Formulario de edición |
| Fail2Ban: Administrador | Modificar o desactivar | no se probó | Podría dejar la central sin protección |
| Fail2Ban: IPs bloqueadas | Listar una IP bloqueada | funciona | Se bloqueó una dirección de documentación desde la consola |
| Fail2Ban: IPs bloqueadas | Desbloquear | funciona con nota | La confirmación sale en inglés (SEG-004) |
| Fail2Ban | Abrir Configuración PBX 6 veces en un minuto | funciona (reparado) | SEG-000 / F-001: antes provocaba el bloqueo del administrador |

Resumen: 37 funciones revisadas; 21 funcionan, 4 funcionan con nota, 2 fallaban y están reparadas en rama (el diálogo de reglas y la apertura repetida de Configuración PBX), 1 falla sin reparar (Mapa GeoIP) y 9 no se probaron por riesgo o por falta de datos o de red.
