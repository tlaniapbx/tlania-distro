<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Facturación: reporte de facturación

**Para qué sirve.** Calcular cuánto costaron las llamadas de un periodo aplicando las
[tarifas](05-tarifas.md). Por ejemplo: sacar el gasto telefónico del mes.

**Antes de empezar.** Una troncal habilitada para facturación y al menos una tarifa. Sin troncales, la
página lo avisa.

**Dónde está.** Reportes › Facturación › Reporte de Facturación.

![Reporte de facturación](../../manual/img/ui/reportes/09-reporte-de-facturacion.png)

1. **Filtro por fecha y destino.** Se abre con la flechita de al lado de **Mostrar Filtro** (falla REP-001).
2. **Descarga el reporte.** Guarda el reporte en un archivo.
3. **Filtro en uso.** El periodo que está viendo.
4. **Total del costo.** La suma del costo de las llamadas del periodo (resumen de gastos).

Cuando hay datos, la tabla muestra fecha, tarifa aplicada, valor, origen, destino, duración y costo.

> **Nota.** El aviso de «sin troncales» nombra un menú que no existe (*Reportes › Tarifación ›
> Configuración*). El menú correcto es **Reportes › Facturación › Configuración de Facturación**
> (falla REP-007).

## Si algo falla

| Lo que pasa | Qué revisar |
|---|---|
| Aviso de que no hay troncales habilitadas | Habilítelas en [Configuración](08-configuracion-de-facturacion.md). |
| El total sale en cero | Revise el periodo y que existan tarifas. |

---

[← Anterior](05-tarifas.md) · [Inicio](../README.md) · [Reportes](00-reportes.md) · [Siguiente →](07-distribucion-de-destinos.md)
