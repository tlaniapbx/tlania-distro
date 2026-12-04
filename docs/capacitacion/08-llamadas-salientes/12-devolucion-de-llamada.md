<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Devolución de llamada

**Para qué sirve.** La central cuelga y devuelve la llamada a quien llamó (o a un número fijo), y
después lo lleva a un destino, por ejemplo un DISA. Ejemplo: un empleado de viaje llama, la
central le devuelve la llamada y así el costo lo paga la empresa.

**Dónde está.** PBX › Configuración PBX › Aplicaciones › Devolución de llamada.

## Las opciones de la pantalla

![Devolución de llamada, parte 1](../img/pbx/callback-01.png)

1. **Descripción de la devolución de llamada.** Un nombre para reconocerla.
2. **Número al que devolver la llamada.** Opcional. El número al que se devuelve la llamada. Si
   se deja vacío, se llama al número de quien llamó.
3. **Retardo antes de devolver la llamada.** Opcional. Segundos que espera la central antes de
   devolver la llamada.
4. **Destino después de devolver la llamada.** A dónde va la persona cuando contesta la
   devolución, por ejemplo un DISA o un menú de voz (IVR). Elija el tipo de destino y después el
   destino concreto.

---

[← Anterior](11-disa.md) · [Inicio](../README.md) · [El PBX: llamadas que salen](00-llamadas-salientes.md) · [Siguiente →](13-troncal-sip-pasarela-en-la-red.md)
