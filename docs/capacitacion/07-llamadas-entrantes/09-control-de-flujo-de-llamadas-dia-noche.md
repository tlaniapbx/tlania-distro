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

En el ejemplo, el flujo normal es la condición horaria «Abierto o cerrado» y el anulado es el anuncio
«Aviso cerrado» (los dos se crearon en las páginas anteriores).

**Paso 1.** Pulse **Añadir** y escriba el nombre.

![Índice y descripción](../img/pasos/diaynoche-01-nombre.png)

1. **Índice.** Deje el número que propone (aquí `0`). Define el código que se marca: el índice 0 usa `*280`, el 1 usa `*281`, y así.
2. **Descripción.** Escriba «Cierre manual».
3. **Modo actual.** Deje **Normal (Verde/BLF apagado)**.

**Paso 2.** Baje y elija los dos destinos.

![Destinos del interruptor](../img/pasos/diaynoche-02-destinos.png)

1. **Flujo Normal.** Elija **Condiciones horarias**.
2. Después elija la condición de siempre, «Abierto o cerrado».
3. **Flujo Anulado.** Elija **Anuncios**.
4. Después elija «Aviso cerrado».
5. **Enviar.** Guarda el interruptor.

**Paso 3.** Pulse **Aplicar Cambios** en la barra superior.

![Interruptor creado](../img/pasos/diaynoche-03-creado.png)

1. **\*280: Cierre manual.** El interruptor aparece en la lista de la derecha con su código.

**Paso 4.** En la ruta entrante, ponga este control como destino (**Control de flujo de llamadas** ›
«Cierre manual») en lugar de la condición horaria, y pulse **Enviar** y **Aplicar Cambios**.

## Cómo se usa

Desde cualquier extensión marque **\*280**. Una voz confirma el cambio y cuelga. Marque de nuevo
**\*280** para regresar al modo normal.

![Modo anulado](../img/pasos/diaynoche-04-anulado.png)

1. **Código.** La pantalla recuerda qué código cambia el interruptor.
2. **Modo actual.** Después de marcar `*280` dice **Anulado (Rojo/BLF encendido)**: las llamadas van al aviso de cerrado.

> **Nota.** En la versión 0.1.0-alpha.4 la opción dice «encencido», con una errata (falla PBA-014,
> corregida pero todavía no incluida en la ISO).

## Cómo comprobar que funciona

Marque `*280` y abra la pantalla: **Modo actual** debe decir «Anulado». Llame desde fuera: debe oír el
aviso de cerrado aunque sea horario de oficina. Marque `*280` otra vez y repita: la llamada vuelve a
seguir el horario. En el laboratorio, con el modo normal la llamada pasó por la condición horaria, y
con el modo anulado fue directo al aviso.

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
