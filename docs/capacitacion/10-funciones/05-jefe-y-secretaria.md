<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Jefe y secretaria

**Para qué sirve.** Filtra las llamadas de un jefe: cuando alguien marca la extensión del jefe, la
llamada suena primero en el teléfono de la secretaria, que decide si la pasa. Ejemplo: el gerente
general no quiere interrupciones; su asistente atiende todas sus llamadas y solo pasa las
importantes.

**Dónde está.** PBX › Configuración PBX › Aplicaciones › Jefe Secretaria.

## Paso a paso: crear un grupo de jefe y secretaria

1. Abra **Jefe Secretaria** y elija agregar un grupo nuevo.
2. En **Etiqueta del grupo** escriba, por ejemplo, «Gerencia».
3. Escriba la extensión del jefe en **Jefes** y la de la secretaria en **Secretarias** (al menos una
   de cada una).
4. Si hay personas que deben poder llamar al jefe directamente, escriba sus extensiones en
   **Subjefes**.
5. Pulse **Enviar** y después **Aplicar cambios**.
6. El filtro se enciende con `*153` y se apaga con `*154` (vea «Códigos de función»).

## Las opciones de la pantalla

![Jefe y secretaria, parte 1](../img/pbx/bosssecretary-01.png)

1. **Etiqueta del grupo.** Un nombre para reconocer el grupo, por ejemplo «Gerencia».
2. **Opciones generales: Jefes, Secretarias y Subjefes.** Tres casillas donde se escriben las
   extensiones de cada papel. **Jefes**: las extensiones filtradas (al menos una). **Secretarias**:
   las que reciben las llamadas del jefe (al menos una). **Subjefes**: personas del grupo cuyas
   llamadas al jefe no pasan por el filtro; es opcional. Una misma extensión no puede estar en dos
   grupos.

---

[← Anterior](04-conferencias.md) · [Inicio](../README.md) · [El PBX: funciones para el día a día](00-funciones.md) · [Siguiente →](06-grabacion-de-llamadas.md)
