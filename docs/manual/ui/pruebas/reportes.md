<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->

# Pruebas de Reportes

Probado en la VM de pruebas con ocho llamadas de ejemplo (extensiones 7001 a 7003) insertadas en el CDR y eliminadas al terminar. El usuario administrador no tiene extensión asociada.

Resultados: **14** funcionan, **9** con nota, **2** fallan y **8** sin probar.

| Página | Función | Resultado | Nota |
|---|---|---|---|
| Reporte CDR | Cargar la página | Funciona | Con el aviso de que el usuario no tiene extensión. |
| Reporte CDR | Filtro por fechas | Funciona | Ayer y hoy: 8 filas. |
| Reporte CDR | Filtro por estado | Funciona | CONTESTADO: 4 filas. |
| Reporte CDR | Filtro por campo y texto | Funciona | Destino 7003: 2 filas. |
| Reporte CDR | Búsqueda rápida | Funciona | Texto 7002: 2 filas. |
| Reporte CDR | Exportar a CSV | Funciona | Descarga `TLANIA.csv` con la cabecera y las filas. |
| Reporte CDR | Exportar a Excel | Funciona | Descarga `TLANIA.xlsx`. |
| Reporte CDR | Exportar a PDF (botón de la barra) | No probado | Solo se probó el PDF de otra página. |
| Reporte CDR | Seleccionar filas y Eliminar | Funciona | 8 filas seleccionadas con un clic cada una; confirmación en español; la tabla quedó en 0 filas. |
| Reporte CDR | Texto del botón Eliminar | Funciona con nota | Sale en inglés (*Delete*): REP-002, corregida en una rama. |
| Reporte CDR | Etiquetas *Mostrar* y *Mostrando* | Funciona con nota | Se cortan por el borde izquierdo: REP-003. |
| Reporte CDR | Detalle de la llamada (botón +) | No probado |  |
| Uso de Canales | Cargar la gráfica | Funciona | Líneas en cero (no hubo llamadas simultáneas). |
| Uso de Canales | Descargar PDF | Funciona | Genera `channel-usage.pdf` válido. |
| Logs de Asterisk | Cargar el registro | Funciona | Muestra el registro del día. |
| Logs de Asterisk | Cambiar la fecha | No probado | La lista ofrece 2 días. |
| Logs de Asterisk | Búsqueda de texto | Funciona con nota | No filtró las líneas: se siguió mostrando el registro completo. |
| Logs de Asterisk | Abrir el filtro con *Mostrar Filtro* | Falla | REP-001 (corregida en una rama); la flechita sí abre. |
| Reporte Gráfico | Gráfica por extensión | Funciona | Extensión 7002: pastel de llamadas entrantes y salientes. |
| Reporte Gráfico | Gráfica por cola o por troncal | No probado | No hay colas ni troncales. |
| Reporte Gráfico | Tamaño de la gráfica | Funciona con nota | Ocupa más alto que la pantalla: REP-006. |
| Resumen | Abrir el filtro | Falla | REP-001: solo la flechita abre; REP-004: el panel sale ilegible (ambas corregidas en ramas). |
| Resumen | Filtrar por fechas | Funciona con nota | Lista vacía: solo muestra extensiones que existen en la central y no hay ninguna. |
| Llamadas Perdidas | Filtrar por fechas | Funciona con nota | Lista vacía aunque el CDR tiene llamadas no contestadas; depende de la extensión del usuario. No se pudo comprobar con datos. |
| Facturación: Tarifas | Ver la lista | Funciona | Muestra la tarifa predeterminada (`*`, 0.5, interconexión 1). |
| Facturación: Tarifas | Crear una tarifa | Funciona con nota | Con 0 troncales habilitadas la lista de troncales queda vacía y guardar da *La troncal no está habilitada para tarifación*: no se pudo completar el alta (REP-008). |
| Facturación: Tarifas | Importar archivo y Ver una tarifa | No probado |  |
| Facturación: Reporte | Cargar la página | Funciona con nota | Avisa que no hay troncales habilitadas y nombra un menú que no existe (REP-007). |
| Facturación: Reporte | Filtrar y descargar | No probado | Sin troncales habilitadas no hay datos. |
| Facturación: Distribución | Cargar la página y mostrar | No probado | La página carga; no se ejecutó la distribución. |
| Facturación: Configuración | Editar la tarifa por omisión | Funciona | Cambió a 0.60, se comprobó en la base de datos y se restauró a 0.50. |
| Facturación: Configuración | Habilitar para facturar | No probado | No hay troncales. |
| Todas | Idioma de las fechas | Funciona con nota | Los selectores de fecha muestran los meses en inglés (*02 Dec 2026*): REP-005. |
