<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Reporte de llamadas (CDR)

**Para qué sirve.** Saber quién llamó a quién, cuándo y cuánto duró. Sirve para revisar llamadas
perdidas, controlar el uso de las líneas o atender una queja de un cliente.

**Dónde está.** Reportes › Reporte CDR.

![Filtro del reporte de llamadas](../../manual/img/ui/reportes/01-cdr-filtro.png)

1. **Fecha de inicio.** Desde qué día buscar.
2. **Fecha de fin.** Hasta qué día buscar.
3. **Campo por el que se busca.** Por ejemplo origen (quién llamó) o destino (a quién se llamó).
4. **Texto a buscar.** El número o la extensión.
5. **Estado de la llamada.** Contestada, no contestada, ocupada o todas.
6. **Aplicar el filtro.** Muestra las llamadas que cumplen lo elegido.

![Resultados del reporte de llamadas](../../manual/img/ui/reportes/02-cdr-resultados.png)

1. **Abre el panel de filtro.** Vuelve a mostrar el filtro para cambiar la búsqueda.
2. **Resumen del filtro aplicado.** Recuerda qué fechas y condiciones se están viendo.
3. **Exporta a CSV, Excel o PDF.** Descarga el reporte para guardarlo o enviarlo.
4. **Registros por página.** Cuántas llamadas se ven a la vez.
5. **Tabla de llamadas.** Una fila por llamada: fecha, origen, destino, duración y estado.
6. **Búsqueda rápida en la tabla.** Filtra las filas que ya se ven, escribiendo un número o un nombre.

## Cómo leer una llamada en el reporte

Una sola llamada puede ocupar varias filas. En la imagen, cuando la 103 llamó a la 104 con
**Sígueme** activo, aparecen varias filas con el mismo **ID único**: una por cada teléfono que sonó
(104 y 105). La fila **CONTESTADO** con duración mayor a cero es la del teléfono que atendió; las
demás quedan como **NO CONTESTADO** o con 0 s.

- **Fuente.** Quién llamó (la extensión o el número de afuera).
- **Destino.** A dónde marcó. `*300` es alguien que dejó un mensaje en el buzón 300; `s` es una
  llamada que entró por la línea analógica.
- **Canal destino.** Qué teléfono o línea atendió. `Local/FM…` son los intentos de Sígueme.

> **Nota.** Con la alpha.4 la gráfica de abajo sale en un recuadro blanco en el tema oscuro (falla
> REP-009). Los datos son correctos.

> **Cómo comprobar que funciona.** En la central de prueba se hicieron llamadas entre extensiones,
> al buzón de voz y por la línea analógica; todas aparecieron en el reporte al momento, con su
> duración y su estado.

---

[← Anterior](03-grabaciones-de-llamadas.md) · [Inicio](../README.md) · [Uso diario](00-uso-diario.md) · [Siguiente →](05-llamadas-perdidas.md)
