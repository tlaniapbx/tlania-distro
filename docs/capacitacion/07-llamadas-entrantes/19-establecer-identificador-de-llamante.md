<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Establecer identificador de llamante

**Para qué sirve.** Cambia el nombre o el número de quien llama en mitad del camino de la llamada.
Por ejemplo, todas las llamadas que vienen del menú de ventas pueden mostrar «VENTAS» delante del
nombre, para que el vendedor sepa de dónde vienen.

**Dónde está.** PBX › Configuración PBX › Aplicaciones › Establecer CallerID.

## Paso a paso: marcar las llamadas de ventas

1. Pulse **Añadir**. En **Descripción** escriba «Marca ventas».
2. En **Nombre de Identificador** escriba `VENTAS ${CALLERID(name)}` (el texto `${CALLERID(name)}`
   conserva el nombre original).
3. Deje **Número de Identificador** como está.
4. En **Destino** elija el grupo de ventas.
5. Pulse **Enviar** y **Aplicar cambios**. En el IVR, la opción 1 debe ir a **Establecer identificador
   de llamante** › «Marca ventas».

## Las opciones de la pantalla

![Establecer identificador de llamante, parte 1](../img/pbx/setcid-01.png)

1. **Descripción.** Un nombre para este cambio, por ejemplo «Marca ventas».
2. **Nombre de Identificador.** El nombre que se mostrará. Para conservar el nombre original y agregar
   texto, incluya `${CALLERID(name)}`. Si lo deja en blanco, el nombre queda vacío.
3. **Número de Identificador.** El número que se mostrará. Para conservar el original, incluya
   `${CALLERID(num)}`, como viene por omisión. Si lo deja en blanco, queda vacío.
4. **Otras Variables.** Para el técnico: permite guardar otros datos en la llamada, con la forma
   nombre = valor. Las filas vacías se borran al guardar. Normalmente se deja vacío.
5. **Añadir Variable.** Sección **Opciones generales**: botón que agrega otra fila de **Otras
   Variables**.
6. **Destino.** A dónde va la llamada después del cambio.

---

[← Anterior](18-cid-superfecta.md) · [Inicio](../README.md) · [El PBX: llamadas que entran](00-llamadas-entrantes.md)
