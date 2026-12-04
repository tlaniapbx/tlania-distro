<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Fallas: menú PBX

| id | área | página | pasos | observado | esperado | evidencia | causa sospechosa | reparación propuesta | estado |
|---|---|---|---|---|---|---|---|---|---|
| PBX-001 | PBX menú | Panel del Operador (`menu=control_panel`) | 1. Abrir Panel del Operador. | Parte del texto aparece en inglés: «Connected», «Extensions Online» y «Extensions Offline». | Toda la pantalla en español, como el resto de la interfaz. | `img/ui/pbx-menu/02-panel-del-operador.png`. | Cadenas fijas en `tlania-control-panel`, `control_panel/themes/default/panel.tpl` (líneas 11, 17 y 21), sin pasar por el catálogo de idiomas. | Pasar esas cadenas por el sistema de traducción del panel. | Abierta (baja). Para la próxima ISO. |
| PBX-002 | PBX menú | Configurador de Endpoint (`menu=endpoint_configurator`) | 1. Abrir la página y esperar a que cargue. | La tabla (aplicación en el navegador) tarda unos segundos en dibujarse y no hay indicador de carga. | Un indicador de carga mientras se construye la tabla. | `img/ui/pbx-menu/06-configurador-de-endpoint.png`. | No verificada: la tabla se pinta tras cargar la aplicación del cliente. | Añadir un indicador de carga. | Abierta (cosmética). Para la próxima ISO. |
| PBX-003 | PBX menú | Grabaciones (`menu=monitoring`) | 1. Tener al menos una llamada grabada. 2. Abrir PBX › Grabaciones en el tema oscuro. | Debajo de la tabla, la gráfica de llamadas sale en un recuadro blanco brillante que rompe el tema oscuro. | La gráfica con el fondo y los colores de texto del tema. | Central de laboratorio alpha.4 (2026-12-04), con dos grabaciones del código `*1`. | `tlania-pbx/modules/monitoring/themes/default/datatables.tpl:59` fija `#myChart { background-color: white }`; las etiquetas de Chart.js usan su gris por omisión, pensado para fondo blanco. | Quitar el fondo fijo y tomar del tema el fondo del lienzo y el color de las etiquetas y la cuadrícula de Chart.js (`Chart.defaults`), en los dos temas. | Abierta (baja). |
