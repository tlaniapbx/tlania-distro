<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Facturación: configuración

**Para qué sirve.** Fijar los precios que se usan cuando ninguna tarifa coincide y elegir qué troncales
(las conexiones con la compañía telefónica) se facturan. Es el primer paso para usar las
[tarifas](05-tarifas.md) y el [reporte de facturación](06-reporte-de-facturacion.md).

**Dónde está.** Reportes › Facturación › Configuración de Facturación.

![Configuración de facturación](../../manual/img/ui/reportes/11-configuracion-de-facturacion.png)

1. **Edita los valores por omisión.** Pulse **Editar** para poder cambiar los dos valores siguientes;
   mientras edita, el botón cambia a **Guardar**.
2. **Tarifa por omisión.** Costo por minuto cuando ninguna tarifa coincide (0.50 de fábrica).
3. **Tarifa de conexión por omisión.** Costo fijo por llamada (1 de fábrica).
4. **Habilita la facturación en una troncal.** Marque las troncales que se van a facturar en la tabla
   «Línea troncal» y pulse el botón de habilitar. Si la tabla está vacía, la central no tiene troncales.

## Cómo comprobar que funciona

Cambie la tarifa por omisión, pulse **Guardar** y vuelva a entrar: debe verse el valor nuevo.

## Si algo falla

| Lo que pasa | Qué revisar |
|---|---|
| La tabla de troncales está vacía | Primero cree una troncal en la central. |

---

[← Anterior](07-distribucion-de-destinos.md) · [Inicio](../README.md) · [Reportes](00-reportes.md) · [Siguiente →](../17-extras/00-extras.md)
