<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Condiciones horarias

**Para qué sirve.** La condición horaria mira el reloj y envía la llamada por un camino u otro: en
horario de oficina, al menú de voz; fuera de horario, al aviso de cerrado o al buzón.

**Dónde está.** PBX › Configuración PBX › Aplicaciones › Condiciones horarias.

## Paso a paso: abierto o cerrado

1. Pulse **Añadir**. En **Nombre de la condición horaria** escriba «Abierto o cerrado».
2. En **Grupo horario** elija «Horario de oficina».
3. En **Destino si la hora coincide** elija **IVR** › «Menú principal».
4. En **Destino si la hora no coincide** elija **Anuncios** › «Aviso cerrado».
5. Pulse **Enviar** y después **Aplicar cambios**.
6. En la ruta entrante, elija esta condición como destino.

## Las opciones de la pantalla

![Condiciones horarias, parte 1](../img/pbx/timeconditions-01.png)

1. **Nombre de la condición horaria.** Un nombre corto para reconocerla, por ejemplo «Abierto o
   cerrado».
2. **Grupo horario.** El horario que se revisa, creado en [Grupos horarios](07-grupos-horarios.md). Si no
   elige ninguno, la llamada siempre va al destino «si la hora no coincide».
3. **Destino si la hora coincide.** A dónde va la llamada dentro del horario (oficina abierta).
4. **Destino si la hora no coincide.** A dónde va la llamada fuera del horario (oficina cerrada).

---

[← Anterior](07-grupos-horarios.md) · [Inicio](../README.md) · [El PBX: llamadas que entran](00-llamadas-entrantes.md) · [Siguiente →](09-control-de-flujo-de-llamadas-dia-noche.md)
