<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Resumen por extensión

**Para qué sirve.** Ver, extensión por extensión, cuántas llamadas recibió y cuántas hizo, y cuánto
tiempo hablaron en total. Por ejemplo: saber qué extensiones casi no se usan antes de reasignarlas.

**Dónde está.** Reportes › Resumen.

![Resumen por extensión con el filtro abierto](../../manual/img/ui/reportes/06-resumen-filtro.png)

1. **Flecha que abre el filtro.** Abre y cierra el filtro. El botón **Mostrar Filtro** de su izquierda
   debería hacer lo mismo, pero en esta versión no responde (falla REP-001).
2. **Fecha de inicio.** Primer día del periodo.
3. **Fecha de fin.** Último día del periodo.
4. **Filtrar por.** **Extensión** o **Usuario**.
5. **Valor.** El texto que debe contener la extensión o el usuario. Vacío muestra todas.
6. **Mostrar.** Aplica el filtro.

## Cómo leer la tabla

Cada fila es una extensión, con su nombre de usuario, el número de llamadas entrantes y salientes, el
tiempo total de cada tipo y un enlace de detalles. Solo salen las extensiones que existen en la central.

> **Nota.** El panel del filtro se ve casi transparente sobre la tabla (falla REP-004) y las fechas
> salen con el mes en inglés (falla REP-005). Funcionan igual.

## Cómo comprobar que funciona

Con un periodo que incluya llamadas de prueba entre extensiones, la fila de cada extensión debe mostrar
esas llamadas como entrantes o salientes.

## Si algo falla

| Lo que pasa | Qué revisar |
|---|---|
| La tabla sale vacía | Amplíe el periodo; sin llamadas no hay totales. |

---

[← Anterior](03-reporte-grafico.md) · [Inicio](../README.md) · [Reportes](00-reportes.md) · [Siguiente →](05-tarifas.md)
