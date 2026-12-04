<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Uso de canales

**Para qué sirve.** Ver cuántas llamadas había al mismo tiempo en la central. Un canal es una «línea»
ocupada: cada llamada en curso usa uno o más. Por ejemplo: si recepción se queja de que «no entran
llamadas» a las 10:00, la gráfica muestra si en ese momento se llenaron las líneas.

**Dónde está.** Reportes › Uso de Canales.

![Uso de canales por tecnología](../../manual/img/ui/reportes/03-uso-de-canales.png)

1. **Gráfica de canales en uso por tipo.** Una línea por tipo de conexión: **Total**, **DAHDI** (la
   línea analógica), **SIP** (los teléfonos y troncales por Internet), **IAX**, **H323** y **Local**.
   Muestra minuto a minuto cuántos canales estuvieron en uso.
2. **Descarga la gráfica en PDF.** Guarda la gráfica en un archivo para enviarla o imprimirla.

## Cómo comprobar que funciona

Haga una llamada entre dos extensiones y recargue la página: la línea **Total** debe subir mientras
dura la llamada. Con la central sin llamadas, todas las líneas quedan en cero.

## Si algo falla

| Lo que pasa | Qué revisar |
|---|---|
| Todo está en cero | Todavía no hubo llamadas, o la central acaba de iniciar. |

---

[← Anterior](00-reportes.md) · [Inicio](../README.md) · [Reportes](00-reportes.md) · [Siguiente →](02-logs-de-asterisk.md)
