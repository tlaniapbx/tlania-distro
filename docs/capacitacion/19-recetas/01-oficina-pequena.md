<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Oficina pequeña: cinco extensiones, una línea y todo suena en recepción

**Qué logra.** Una oficina con cinco personas y una línea de la compañía telefónica. Las llamadas que entran suenan en recepción (extensión 101) y cada persona puede llamar a las demás.

**Antes de empezar.** La central instalada y la línea conectada a la tarjeta. Tenga lista la [hoja de planificación](../00-antes-de-empezar/03-hoja-de-planificacion.md) con los nombres y números.

## Pasos

1. Cree las extensiones 101 a 105, una por persona. Vea [Nueva extensión PJSIP](../05-extensiones/01-nueva-extension-pjsip.md).
2. Conecte cada teléfono a su extensión. Vea [Conectar un softphone](../05-extensiones/12-conectar-un-softphone.md).
3. Cree la troncal de la línea analógica. Vea [Troncal DAHDI](../08-llamadas-salientes/02-troncal-dahdi-linea-analogica.md).
4. Cree la ruta entrante y elija como destino **Extensiones** › 101. Vea [Rutas entrantes](../07-llamadas-entrantes/02-rutas-entrantes.md).

## Cómo se ve al terminar

![Extensión de recepción creada](../img/pasos/ext-101-06-aplicado.png)

1. **Extensión 101.** La extensión de recepción en la lista. Repita para 102 a 105.

## Cómo comprobar que funciona

Llame de una extensión a otra: debe sonar y oírse en los dos sentidos. Pida a alguien que llame al número de la oficina: debe sonar la 101. En el laboratorio, la 103 llamó a la 104 y la 104 recibió el audio completo.

---

[← Anterior](00-recetas.md) · [Inicio](../README.md) · [Recetas](00-recetas.md) · [Siguiente →](02-menu-de-bienvenida.md)
