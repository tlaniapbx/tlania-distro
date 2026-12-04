<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# DID por canal DAHDI

**Para qué sirve.** Cuando la oficina tiene varias líneas de la compañía conectadas a puertos FXO,
todas las llamadas entran por la tarjeta. Esta pantalla le pone un «número de entrada» a cada canal
para que la central sepa por qué línea llegó la llamada. Así puede, por ejemplo, mandar la línea de
ventas a la recepcionista de ventas y la línea de cobranza a otra persona.

> **¿Qué es…?** El **DID** es el número que identifica por dónde entró una llamada. Con él, las
> **rutas entrantes** (las reglas que deciden a dónde va cada llamada externa) pueden tratar cada línea
> por separado.

**Dónde está.** PBX › Configuración PBX › Conectividad › DIDs de canales DAHDI.

## Paso a paso: identificar una línea analógica

1. Pida al técnico el número de canal del puerto FXO donde está conectada la línea.
2. Abra **DIDs de canales DAHDI** y llene **Canal**, **Descripción** y **DID**.
3. Pulse **Enviar**.
4. Cree una ruta entrante con ese mismo DID (capítulo de llamadas entrantes).
5. Pulse **Aplicar cambios** en la barra superior.

## Las opciones de la pantalla

![DID por canal DAHDI, parte 1](../img/pbx/dahdichandids-01.png)

1. **Canal.** El número del canal DAHDI (el puerto de la tarjeta) al que le va a asignar el DID.
2. **Descripción.** Un nombre para reconocer el canal. Ejemplo: «Línea de ventas».
3. **DID.** El número que se le asigna al canal. Las llamadas que entran por ese canal se tratan como si
   llegaran con ese DID, y se dirigen con las rutas entrantes de la forma habitual.

> **Consejo.** Use como DID el número de teléfono de esa línea. Así es fácil saber cuál es cuál en las
> rutas entrantes.

Después de guardar, recuerde pulsar **Aplicar cambios** en la barra superior.

---

[← Anterior](01-tarjetas-analogicas-dahdi.md) · [Inicio](../README.md) · [El PBX: líneas y teléfonos analógicos (tarjeta DAHDI)](00-linea-analogica.md) · [Siguiente →](03-eco-de-la-linea.md)
