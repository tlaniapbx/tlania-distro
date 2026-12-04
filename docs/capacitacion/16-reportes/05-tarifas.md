<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Facturación: tarifas

**Para qué sirve.** Decir cuánto cuesta un minuto de llamada según los primeros dígitos del número
marcado (el prefijo). Por ejemplo: una tarifa para llamadas a celulares y otra para larga distancia.
Con ellas, el reporte de facturación calcula el costo de las llamadas.

**Dónde está.** Reportes › Facturación › Tarifas.

![Tarifas de facturación](../../manual/img/ui/reportes/08-tarifas.png)

1. **Crea una tarifa por prefijo.** Abre el formulario: prefijo, tarifa por minuto, dígitos ocultos,
   nombre, interconexión (un costo fijo por llamada) y la troncal.
2. **Importa tarifas desde un archivo.** Para cargar muchas tarifas de una vez.
3. **Tarifas definidas.** Prefijo, nombre, tarifa, interconexión, dígitos ocultos, troncal y fecha de
   creación. La central trae una tarifa **Predeterminada** (prefijo `*`, 0.50 por minuto y 1 de
   interconexión) que se usa cuando ninguna otra coincide.
4. **Abre la tarifa.** El enlace **Ver** permite editarla o eliminarla.

> **Importante.** Para crear una tarifa hace falta al menos una troncal habilitada para facturación
> (se habilita en [Configuración](08-configuracion-de-facturacion.md)). Sin ella, la lista de troncales
> queda vacía y al guardar sale «La troncal no está habilitada para tarifación» (falla REP-008).

## Cómo comprobar que funciona

Habilite una troncal, cree una tarifa y revise que aparezca en la tabla.

## Si algo falla

| Lo que pasa | Qué revisar |
|---|---|
| «La troncal no está habilitada para tarifación» | Habilite la troncal en la configuración de facturación. |

---

[← Anterior](04-resumen-por-extension.md) · [Inicio](../README.md) · [Reportes](00-reportes.md) · [Siguiente →](06-reporte-de-facturacion.md)
