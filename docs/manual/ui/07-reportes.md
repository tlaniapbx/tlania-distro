<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->

# Reportes

El menú **Reportes** reúne los informes de la central: las llamadas registradas, el uso de canales, el registro de Asterisk, los resúmenes por extensión y la facturación. Casi todos se consultan con un **filtro** de fechas y, algunos, de texto. Los informes leen los registros de llamadas (CDR) que Asterisk guarda en la base de datos de la central: con la central recién instalada y sin llamadas, las tablas aparecen vacías y las gráficas sin datos.

Las figuras de este capítulo se tomaron en una central de pruebas con **ocho llamadas de ejemplo** entre las extensiones 7001, 7002 y 7003, creadas solo para este manual. Cada figura lleva cuadros rojos numerados; la lista que sigue a la figura describe, con el mismo número, el control marcado.

## Reporte CDR

Menú *Reportes > Reporte CDR*. El Reporte CDR (*Call Detail Records*) muestra una fila por llamada, con su origen, destino, canales, estado y duración. Por omisión enseña las llamadas de hoy. Se puede exportar a CSV y a Excel, y borrar las filas que ya no se necesiten. Debajo de la tabla hay una gráfica de llamadas por estado.

Pulse **Mostrar Filtro** para abrir el filtro. Además de los campos marcados, el filtro tiene el **límite** de filas (de 1 000 a 100 000), el **grupo de timbrado** y una casilla para mostrar la duración en segundos.

![Reporte CDR: panel de filtro.](../img/ui/reportes/01-cdr-filtro.png)

1. **Fecha de inicio.** Primer día del periodo. Se elige con el calendario o se escribe en el formato `dd Mes aaaa`. Por omisión es hoy.
2. **Fecha de fin.** Último día del periodo.
3. **Campo por el que se busca.** Destino, fuente, canal de origen, código de cuenta, canal de destino, DID o campo de usuario.
4. **Texto a buscar.** El valor que se busca en el campo elegido.
5. **Estado.** Todos, contestado, ocupado, fallido o no contestado.
6. **Filtrar.** Aplica el filtro y recarga la tabla.

Con el periodo de ayer y hoy, la tabla muestra las ocho llamadas de ejemplo. Cada fila tiene a la izquierda un botón **+** para ver el detalle de la llamada (no se probó), y la columna *ID único* aparece enmascarada en esta figura.

![Reporte CDR: llamadas del periodo.](../img/ui/reportes/02-cdr-resultados.png)

1. **Mostrar Filtro.** Abre el panel de la figura anterior.
2. **Filtro aplicado.** Recuerda qué filtro produjo la tabla: fechas, destino, estado, grupo de timbrado y límite.
3. **Exportar.** *CSV* y *Excel* descargan un archivo con las filas filtradas (`TLANIA.csv`, `TLANIA.xlsx`). Junto a ellos está el botón **Eliminar** (rojo): borra las filas que se hayan seleccionado, previa confirmación.
4. **Registros por página.** 10, 25, 50 o 100.
5. **Tabla de llamadas.** Fecha, fuente, grupo de timbrado, destino, canal de origen, código de cuenta, canal de destino, estado, duración, ID único, campo de usuario y DID. Un clic sobre una fila la selecciona.
6. **Buscar.** Filtra al instante las filas ya cargadas, sin volver a consultar la base.

## Uso de Canales

Menú *Reportes > Uso de Canales*. Gráfica de líneas con el número de canales en uso minuto a minuto, separado por tecnología. Sirve para saber cuántas llamadas simultáneas tuvo la central y si se acerca al límite de canales.

Con la central sin llamadas, las líneas quedan en cero.

![Uso de canales por tecnología.](../img/ui/reportes/03-uso-de-canales.png)

1. **Gráfica.** Una línea por tecnología: *Total*, *DAHDI*, *SIP*, *IAX*, *H323* y *Local*.
2. **PDF.** Descarga la gráfica en un archivo PDF (`channel-usage.pdf`).

## Logs de Asterisk

Menú *Reportes > Logs de Asterisk*. Muestra el registro de Asterisk de un día, línea por línea, sin necesidad de entrar por consola.

El registro se muestra con una letra de ancho fijo. En la prueba, escribir un texto en el cuadro de búsqueda y pulsar *Buscar siguiente* no filtró las líneas: el registro siguió mostrándose completo.

![Registro de Asterisk.](../img/ui/reportes/04-logs-de-asterisk.png)

1. **Mostrar Filtro.** Abre el filtro: la **fecha** del registro (la lista ofrece los días disponibles), un cuadro de **búsqueda** y el botón *Buscar siguiente*. En esta versión se abre con la flechita de al lado del botón (falla REP-001).
2. **Filtro aplicado.** Indica la fecha que se está viendo.
3. **Registro.** Las líneas de Asterisk con su fecha, nivel (`VERBOSE`, `WARNING`...) y mensaje.

## Reporte Gráfico

Menú *Reportes > Reporte Gráfico*. Dibuja las llamadas de un periodo para una extensión, una cola o una línea troncal. Para una extensión muestra un pastel con las llamadas entrantes y las salientes.

Con la extensión 7002 y las llamadas de ejemplo, la página dibuja el pastel *Número de llamadas extensión 7002*. Sin datos para el valor indicado, muestra *No hay datos para presentar*. El valor de una extensión debe ser numérico y no puede empezar con cero. En esta versión la gráfica ocupa todo el ancho de la tarjeta y queda más alta que la pantalla (falla REP-006).

![Reporte gráfico.](../img/ui/reportes/05-reporte-grafico.png)

1. **Fecha de inicio.**
2. **Fecha de fin.**
3. **Clasificar por.** *Extensión (Número)*, *Cola* o *Línea Troncal*.
4. **Valor.** El número de extensión, el nombre de la cola o el nombre de la troncal que se quiere graficar.
5. **Mostrar.** Genera la gráfica.
6. **Gráfica.** Pastel de llamadas entrantes (morado) y salientes (azul) de la extensión. Debajo hay un enlace **PDF** para descargarla.

## Resumen

Menú *Reportes > Resumen*. Totales de llamadas entrantes y salientes **por extensión** en un periodo, con el tiempo total de cada tipo. Solo lista las extensiones que existen en la central.

Las columnas de la tabla son: extensión, nombre de usuario, número de llamadas entrantes, número de llamadas salientes, tiempo total de entrantes, tiempo total de salientes y un enlace de detalles.

![Resumen por extensión: filtro abierto.](../img/ui/reportes/06-resumen-filtro.png)

1. **Flecha del filtro.** Abre y cierra el filtro. El botón *Mostrar Filtro* que está a su izquierda debería hacer lo mismo pero, en esta versión, no responde (falla REP-001).
2. **Fecha de inicio.**
3. **Fecha de fin.**
4. **Filtrar por.** *Extensión* o *Usuario*.
5. **Valor.** El texto que debe contener la extensión o el usuario.
6. **Mostrar.** Aplica el filtro.

## Llamadas Perdidas

Menú *Reportes > Llamadas Perdidas*. Lista las llamadas que no se contestaron, con el tiempo desde la última llamada y el número de intentos. En la central de pruebas la lista salió vacía aunque había llamadas *no contestadas* en el CDR, porque el usuario administrador no tiene una extensión asociada; no se pudo comprobar con datos.

Las columnas son: fecha, origen, destino, tiempo desde la última llamada, número de intentos y estado.

![Llamadas perdidas.](../img/ui/reportes/07-llamadas-perdidas.png)

1. **Fecha de inicio.**
2. **Fecha de fin.**
3. **Campo del filtro.** *Origen* o *Destino*.
4. **Valor.** El número que se busca.
5. **Mostrar.** Aplica el filtro.

## Facturación: Tarifas

Menú *Reportes > Facturación > Tarifas*. Las tarifas definen cuánto cuesta un minuto según el prefijo marcado. La central trae una tarifa **predeterminada** (`*`) de 0.50 por minuto con 1 de interconexión, que se aplica cuando ninguna otra coincide.

Para crear una tarifa hace falta que exista al menos una **línea troncal habilitada para facturación** (se habilita en *Configuración de Facturación*). Sin troncales, la lista de troncales del formulario queda vacía y al guardar aparece *La troncal no está habilitada para tarifación*.

![Tarifas de facturación.](../img/ui/reportes/08-tarifas.png)

1. **Crear Nueva Tarifa.** Abre el formulario: prefijo, tarifa por minuto, dígitos ocultos (0 a 10), nombre, interconexión y línea troncal.
2. **Importar Archivo.** Importa tarifas desde un archivo (no se probó).
3. **Tabla.** Prefijo, nombre, tarifa, interconexión, dígitos ocultos, línea troncal y fecha de creación.
4. **Ver.** Abre la tarifa para editarla o eliminarla.

## Facturación: Reporte de Facturación

Menú *Reportes > Facturación > Reporte de Facturación*. Calcula el costo de las llamadas del periodo aplicando las tarifas definidas. Solo considera las troncales habilitadas para facturación; sin ellas la página lo indica.

Las columnas son: fecha, tarifa aplicada, valor de la tarifa, fuente, destino, canal de destino, código de cuenta, duración y costo, y al final un resumen de gastos. En la central de pruebas no había troncales habilitadas para facturación y la página lo avisa, remitiendo a *Reportes > Tarifación > Configuración* (el menú real se llama *Facturación*, falla REP-007).

![Reporte de facturación.](../img/ui/reportes/09-reporte-de-facturacion.png)

1. **Mostrar Filtro.** Abre el filtro de fechas y destino (con la flechita, falla REP-001).
2. **Descargar.** Exporta el reporte.
3. **Filtro aplicado.** El periodo que se está viendo.
4. **Resumen de gastos.** Suma del costo de las llamadas del periodo.

## Facturación: Distribución de Destinos

Menú *Reportes > Facturación > Distribución de Destinos*. Muestra cómo se reparten las llamadas entre los destinos, según un criterio a elegir.

El resultado aparece debajo del filtro.

![Distribución de destinos.](../img/ui/reportes/10-distribucion-de-destinos.png)

1. **Fecha de inicio.**
2. **Fecha de fin.**
3. **Criterio.** *Distribución por Duración*, *por Número de Llamadas* o *por Costo*.
4. **Mostrar.** Genera la distribución.

## Facturación: Configuración

Menú *Reportes > Facturación > Configuración de Facturación*. Fija los valores por omisión de la facturación y elige qué troncales se facturan.

Los cambios se aplican al pulsar *Guardar*, que aparece en lugar de *Editar* mientras se edita.

![Configuración de facturación.](../img/ui/reportes/11-configuracion-de-facturacion.png)

1. **Editar.** Hace editables los dos valores por omisión.
2. **Tarifa por omisión.** Costo por minuto cuando ninguna tarifa coincide (0.50 de fábrica).
3. **Tarifa de conexión por omisión.** Costo fijo por llamada (1 de fábrica).
4. **Habilitar para facturar.** Habilita la facturación para las troncales que se elijan en la tabla inferior (*Línea troncal*); en la central de pruebas la tabla estaba vacía porque no hay troncales.
