<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Grupos horarios

**Para qué sirve.** Un grupo horario describe un horario: «lunes a viernes de 9:00 a 18:00», o «25 de
diciembre». Por sí solo no hace nada; lo usa la condición horaria para decidir a dónde va la llamada.

> **¿Qué es un grupo horario?** Es la respuesta a la pregunta «¿cuándo estamos abiertos?». Puede
> tener varias filas, por ejemplo una para lunes a viernes y otra para el sábado por la mañana.

**Dónde está.** PBX › Configuración PBX › Aplicaciones › Grupos horarios.

## Paso a paso: horario de lunes a viernes de 9 a 18

1. Pulse **Añadir**. En **Descripción** escriba «Horario de oficina».
2. En **Hora de inicio** elija 09 : 00 y en **Hora de fin** 18 : 00.
3. En **Día de la semana de inicio** elija lunes y en **Día de la semana de fin** viernes.
4. Deje con «-» los días del mes y los meses: así vale todos los meses.
5. Pulse **Enviar** y después **Aplicar cambios**.

## Las opciones de la pantalla

![Grupos horarios, parte 1](../img/pbx/timegroups-01.png)

1. **Descripción.** El nombre del grupo horario, el que verá después en la condición horaria.
2. **Nombre.** Sección **Nueva hora**: un nombre opcional para esta fila de horario, por ejemplo
   «Semana».
3. **Hora de inicio.** Hora y minuto en que empieza el horario.
4. **Hora de fin.** Hora y minuto en que termina el horario.
5. **Día de la semana de inicio.** Primer día de la semana del horario, por ejemplo lunes.
6. **Día de la semana de fin.** Último día de la semana del horario, por ejemplo viernes.
7. **Día del mes de inicio.** Primer día del mes, si el horario es para fechas concretas (por ejemplo
   un feriado). Con «-» vale cualquier día.
8. **Día del mes de fin.** Último día del mes de esas fechas. Con «-» vale cualquier día.
9. **Mes de inicio.** Primer mes del horario. Con «-» vale cualquier mes.
10. **Mes de fin.** Último mes del horario. Con «-» vale cualquier mes.

> **Consejo.** Para los feriados, cree otro grupo horario (por ejemplo «Feriados» con día y mes) y una
> condición horaria propia que se revise antes que la del horario de oficina.

---

[← Anterior](06-musica-en-espera.md) · [Inicio](../README.md) · [El PBX: llamadas que entran](00-llamadas-entrantes.md) · [Siguiente →](08-condiciones-horarias.md)
