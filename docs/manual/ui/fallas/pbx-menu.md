<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Fallas: menú PBX

| id | área | página | pasos | observado | esperado | evidencia | causa sospechosa | reparación propuesta | estado |
|---|---|---|---|---|---|---|---|---|---|
| PBX-001 | PBX menú | Panel del Operador (`menu=control_panel`) | 1. Abrir Panel del Operador. | Parte del texto aparece en inglés: «Connected», «Extensions Online», «Extensions Offline», «Editar Nombre» junto a áreas llamadas «Área 1 – 0 ext». | Toda la pantalla en español, como el resto de la interfaz. | `img/ui/pbx-menu/02-panel-del-operador.png`. | Cadenas del panel (`tlania-control-panel`) sin traducir. | Traducir las cadenas en el catálogo español del panel. | Abierta (baja). Para la próxima ISO. |
| PBX-002 | PBX menú | Configurador de Endpoint (`menu=endpoint_configurator`) | 1. Abrir la página y esperar a que cargue. | La página tarda unos segundos en dibujar la tabla (aplicación Ember) y muestra «No se han descubierto o cargado endpoints». | Un indicador de carga mientras se construye la tabla. | `img/ui/pbx-menu/06-configurador-de-endpoint.png`. | La tabla se pinta tras cargar la aplicación del cliente. | Añadir un indicador de carga. | Abierta (cosmética). Para la próxima ISO. |
