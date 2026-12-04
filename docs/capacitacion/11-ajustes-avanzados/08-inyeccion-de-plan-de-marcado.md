<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Inyección de plan de marcado

**Para qué sirve.** Permite al técnico agregar instrucciones propias al recorrido de las llamadas (el
**plan de marcado**: las reglas que siguen las llamadas dentro de la central) y luego enviar la llamada
a un destino. Solo para el técnico.

**Dónde está.** PBX › Configuración PBX › Otros › Inyección de dialplan.

## Las opciones de la pantalla

![Inyección de plan de marcado, parte 1](../img/pbx/dialplaninjection-01.png)

1. **Descripción.** Nombre de esta inyección.
2. **Extensión.** Si se llena, se puede marcar ese número para llegar directo a esta inyección. Puede
   quedar en blanco o usar un patrón.
3. **Destino.** A dónde va la llamada al terminar: una extensión, una cola, un IVR, colgar, etc. Se
   elige primero el tipo y luego el elemento.

---

[← Anterior](07-configuracion-phpagi.md) · [Inicio](../README.md) · [El PBX: ajustes avanzados](00-ajustes-avanzados.md) · [Siguiente →](09-busqueda-dundi.md)
