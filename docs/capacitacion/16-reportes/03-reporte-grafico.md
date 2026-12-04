<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Reporte gráfico

**Para qué sirve.** Ver en una gráfica cuántas llamadas entraron y salieron de una extensión, de una
cola o de una troncal (la conexión con la compañía telefónica) en un periodo. Por ejemplo: «¿cuánto
usó el teléfono de ventas la semana pasada?».

**Dónde está.** Reportes › Reporte Gráfico.

![Reporte gráfico](../../manual/img/ui/reportes/05-reporte-grafico.png)

1. **Fecha de inicio.** Primer día del periodo.
2. **Fecha de fin.** Último día del periodo.
3. **Clasificar por extensión, troncal u otro criterio.** Elija **Extensión (Número)**, **Cola** o
   **Línea Troncal**.
4. **Valor a buscar.** El número de la extensión, el nombre de la cola o el de la troncal. Una extensión
   debe escribirse con números y sin cero al principio.
5. **Genera la gráfica.** Pulse **Mostrar**.
6. **Gráfica de llamadas entrantes y salientes.** Para una extensión es un pastel con las llamadas que
   recibió y las que hizo. Si no hay llamadas en el periodo dice «No hay datos para presentar».
   Debajo hay un enlace **PDF** para descargarla.

> **Nota.** Las fechas salen con el mes en inglés (*Dec*; falla REP-005) y, con llamadas, el pastel
> ocupa todo el ancho y queda más alto que la pantalla (falla REP-006). Los datos son correctos.

## Cómo comprobar que funciona

Escriba una extensión que haya hecho llamadas, elija un periodo que las incluya y pulse **Mostrar**:
debe aparecer el pastel con el título «Número de llamadas extensión» y su número.

## Si algo falla

| Lo que pasa | Qué revisar |
|---|---|
| «No hay datos para presentar» | Amplíe las fechas y revise que el valor esté bien escrito. |
| La gráfica es enorme | Es la falla REP-006; baje la página para verla completa. |

---

[← Anterior](02-logs-de-asterisk.md) · [Inicio](../README.md) · [Reportes](00-reportes.md) · [Siguiente →](04-resumen-por-extension.md)
