<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Pruebas: Sistema

Resultado de cada función del menú Sistema, probada en la interfaz web de la ISO de la alpha.3 con DAHDI.

Resultados posibles: *funciona*, *funciona con nota*, *falla* y *no probado* (con el motivo). Las páginas están descritas en [`../01-sistema.md`](../01-sistema.md).

| Página | Función | Resultado | Nota |
|---|---|---|---|
| Dashboard | Carga y muestra los applets con datos reales | funciona | Recursos, procesos, discos, gráfico y actividad. |
| Dashboard | Obtener reporte de directorios | funciona | Muestra el espacio por directorio; tarda unos segundos. |
| Dashboard | Botón Ayuda | funciona | Abre la ventana de ayuda aparte (ver SIS-009). |
| Dashboard | Botón Notas | funciona | Muestra la nota adhesiva «Click aquí para dejar una nota». |
| Dashboard | Iconos para actualizar cada applet | no probado | No se probaron uno a uno. |
| Cabecera | Menús desplegables de las ocho categorías | funciona | Cada uno lista sus páginas. |
| Cabecera | Buscador de módulos (`Ctrl+K`) | funciona | Abre el cuadro y filtra las pantallas. |
| Cabecera | Cambio de tema claro u oscuro | funciona | Se probó con un usuario de prueba; el cambio se recuerda. |
| Cabecera | Menú de información | funciona | Versión, Sitio Web, Documentación y Acerca de. |
| Cabecera | Notificaciones | funciona | Sin notificaciones; muestra el panel vacío. |
| Cabecera | Menú del usuario (se abre) | funciona | Cambiar clave de Tlania y Cerrar Sesión. |
| Cabecera | Cambiar clave y Cerrar Sesión | no probado | No se ejecutaron para no cortar la sesión de prueba. |
| Administrador de Applets | Mostrar la lista | funciona |  |
| Administrador de Applets | Quitar un applet y guardar | funciona | Desaparece del Dashboard del usuario; se restauró después. |
| Administrador de Applets | Seleccionar/Deseleccionar Todo | no probado |  |
| Apagar | Mostrar la pantalla | funciona con nota | Diseño poco cuidado (SIS-005). |
| Apagar | Apagar y Reiniciar | no probado | Detendría el servidor de laboratorio. |
| Detector de Hardware | Estado de puertos | funciona | Detecta la Wildcard TDM410P y sus 4 puertos FXO. |
| Detector de Hardware | Detectar Nuevo Hardware | funciona | Muestra «Detectando Hardware…» y devuelve el estado. |
| Detector de Hardware | Opciones avanzadas | funciona | Muestra las tres opciones; no se ejecutó ninguna. |
| Detector de Hardware | Legibilidad de los paneles | funciona con nota | Texto ilegible sobre el tema oscuro: corregido (SIS-001); la leyenda sigue cortada (SIS-002). |
| Canal Beta | Mostrar el interruptor | funciona |  |
| Canal Beta | Activar o desactivar | no probado | Modifica las fuentes de actualización. |
| Respaldar/Restaurar | Crear un respaldo con un componente | funciona | Archivo `tlaniabackup-*.tar` de unos 60 KB en el directorio de respaldos. |
| Respaldar/Restaurar | Procesar sin marcar componentes | falla | Dice «Hecho» y no crea nada (SIS-006). |
| Respaldar/Restaurar | Lista de respaldos | funciona | Nombre y fecha. |
| Respaldar/Restaurar | Descargar un respaldo | funciona | El archivo descargado tiene el mismo tamaño que el del servidor. |
| Respaldar/Restaurar | Eliminar un respaldo | funciona | Pide confirmación y lo quita de la lista. |
| Respaldar/Restaurar | Componentes de la lista | funciona con nota | Incluye productos que Tlania no tiene (SIS-007). |
| Respaldar/Restaurar | Barra de controles | funciona con nota | Controles superpuestos (SIS-003). |
| Respaldar/Restaurar | Programación automática, Upload, Restaurar y Respaldo FTP | no probado | Restaurar modifica el sistema; FTP necesita un servidor. |
| Almacenamiento | Mostrar la tabla | funciona con nota | Vacía sin unidades externas; mensaje genérico (SIS-008). |
| Almacenamiento | Montar y formatear una unidad | no probado | No había unidades externas. |
| Parámetros de Red | Mostrar los valores y las interfaces | funciona |  |
| Parámetros de Red | Editar y guardar | no probado | Puede cortar el acceso a la interfaz. |
| Servidor DHCP | Validación de los campos vacíos | funciona | Tres errores correctos con su texto. |
| Servidor DHCP | Guardar y Activar DHCP | no probado | Un servidor DHCP en la red de laboratorio causaría conflictos. |
| Lista de Clientes DHCP | Mostrar la tabla | funciona | Vacía: el servidor no está activo. |
| Asignar Dirección IP a Host | Crear una reserva | funciona | Con valores de documentación. |
| Asignar Dirección IP a Host | La reserva aparece en la lista | funciona |  |
| Asignar Dirección IP a Host | Eliminar la reserva | funciona | Pide confirmación. |
| Ping & Tracepath | Ping al propio equipo | funciona | Muestra las cuatro respuestas y el resumen. |
| Ping & Tracepath | Tracepath | no probado | Se ejecutó pero no se revisó su salida. |
| Ping & Tracepath | Resultado en un marco blanco | funciona con nota | No sigue el tema (SIS-004). |
| Usuarios | Validación con el formulario vacío | funciona | «Error de Validación» con los campos que faltan. |
| Usuarios | Contraseñas que no coinciden | funciona | «Las contraseñas están vacías o no concuerdan». |
| Usuarios | Crear un usuario | funciona | Aparece en la lista y puede entrar. |
| Usuarios | Abrir un usuario para editarlo | funciona | Muestra el formulario con sus datos. |
| Usuarios | Guardar cambios de un usuario | no probado |  |
| Usuarios | Eliminar un usuario | funciona | Pide confirmación. |
| Grupos | Validación con el formulario vacío | funciona |  |
| Grupos | Crear un grupo | funciona |  |
| Grupos | Abrir un grupo | funciona |  |
| Grupos | Eliminar un grupo | funciona | Pide confirmación. |
| Permisos de Grupo | Mostrar los permisos del grupo Administrador | funciona con nota | Casillas de grupo con otro estilo (SIS-010). |
| Permisos de Grupo | Guardar cambios | no probado | Cambia los accesos de todos. |
| Idioma | Cambiar a inglés y volver a español | funciona | Con el usuario de prueba; el cambio se aplica al guardar. |
| Fecha/Hora | Mostrar fecha, hora y zona | funciona |  |
| Fecha/Hora | Aplicar cambios | no probado | Cambia la hora de todo el sistema. |
| Temas | Mostrar los temas | funciona | tania3, tania2, tania y farsi_rtl. |
| Temas | Cambiar el tema | no probado | Cambiaría la apariencia de las pruebas. |
| Moneda | Mostrar la lista | funciona |  |
| Moneda | Guardar otra moneda | no probado | El valor es global. |
| Ayuda | Abrir la ventana de ayuda | funciona con nota | Índice en inglés y contenido antiguo (SIS-009). |

Total: 64 funciones; 40 funcionan, 8 con nota, 1 fallan, 15 sin probar.
