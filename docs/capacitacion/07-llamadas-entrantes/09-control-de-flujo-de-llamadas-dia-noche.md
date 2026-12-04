<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Control de flujo de llamadas (día/noche)

**Para qué sirve.** Es un interruptor manual para cambiar el destino de las llamadas, sin esperar al
reloj. Por ejemplo: la oficina cierra antes por una reunión; la recepcionista marca un código en su
teléfono y las llamadas pasan al aviso de cerrado. Cuando vuelve, marca el código otra vez y todo
vuelve a la normalidad.

**Dónde está.** PBX › Configuración PBX › Aplicaciones › Control de flujo de llamadas.

## Paso a paso: interruptor de «cerrado por imprevisto»

1. Pulse **Añadir**. Deje el **Indice de Control de Flujo de Llamada** que propone.
2. En **Descripción** escriba «Cierre manual».
3. En **Flujo Normal (Verde/BLF apagado)** elija la condición horaria de siempre.
4. En **Flujo Anulado (Rojo/BLF encendido)** elija el aviso de cerrado.
5. Pulse **Enviar** y **Aplicar cambios**.
6. En la ruta entrante, ponga este control como destino (en lugar de la condición horaria).

## Las opciones de la pantalla

![Control de flujo de llamadas (día/noche), parte 1](../img/pbx/daynight-01.png)

1. **Indice de Control de Flujo de Llamada.** Hay 10 interruptores posibles, del 0 al 9. Cada uno se
   enciende o apaga con su propio código de función (un código que se marca desde un teléfono).
   Normalmente se deja el número que propone.
2. **Descripción.** Un nombre para el interruptor, por ejemplo «Cierre manual».
3. **Modo actual.** El estado del interruptor ahora: «Normal (Verde/BLF apagado)» o anulado. Al crear
   uno nuevo, es el estado inicial; lo habitual es «Normal».
4. **Grabación para modo normal.** Mensaje que se escucha al pasar a modo normal (luz verde o tecla
   apagada). Normalmente se deja «Por defecto».
5. **Grabación para modo de anulación.** Mensaje que se escucha al pasar a modo anulado (luz roja o
   tecla encendida). Normalmente se deja «Por defecto».
6. **Contraseña opcional.** Si escribe una, se pedirá antes de cambiar el interruptor. Si la deja en
   blanco, cualquiera que conozca el código puede cambiarlo. Recomendado poner una.
7. **Flujo Normal (Verde/BLF apagado).** A dónde van las llamadas cuando el interruptor está en modo
   normal. Lo habitual es la condición horaria o el menú de siempre.
8. **Flujo Anulado (Rojo/BLF encendido).** A dónde van las llamadas cuando el interruptor está
   activado. Lo habitual es el aviso de cerrado o un buzón.

> **¿Qué es BLF?** Es la luz de una tecla del teléfono que se enciende o se apaga según un estado. Si
> su teléfono tiene una tecla programada para este interruptor, verá en ella si está activado.

---

[← Anterior](08-condiciones-horarias.md) · [Inicio](../README.md) · [El PBX: llamadas que entran](00-llamadas-entrantes.md) · [Siguiente →](10-grupos-de-timbrado.md)
