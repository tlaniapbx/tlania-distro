<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Troncal DAHDI (línea analógica)

**Para qué sirve.** Conecta la central con las líneas telefónicas normales de la compañía, que
llegan a la tarjeta de líneas instalada en el servidor. Ejemplo: la oficina tiene cuatro líneas
de la compañía local conectadas a la tarjeta; con esta troncal, la central las usa para llamar.

**Dónde está.** PBX › Configuración PBX › Conectividad › Líneas troncales › **Añadir Troncal DAHDI**.

## Paso a paso: usar las líneas de la tarjeta analógica

1. Entre en **Líneas troncales** y elija **Añadir Troncal DAHDI**.
2. En **Nombre de la línea troncal** escriba «Líneas analógicas».
3. En **CallerID Saliente** escriba el número principal de la empresa (en líneas analógicas la
   compañía suele mostrar el número de la línea, sin importar este valor).
4. En **Líneas DAHDI** elija **Grupo 0 Ascendente**, que corresponde al grupo **g0**: todas las
   líneas del grupo cero, probadas en orden.
5. Pulse **Enviar** y después **Aplicar cambios**.

## Paso a paso: crear la ruta «Celulares y nacionales»

1. Entre en **Rutas salientes** (vea la sección más adelante) y cree una ruta nueva.
2. En **Nombre de Ruta** escriba «Celulares y nacionales».
3. En **Patrones de marcación a usar en esta Ruta**, en el cuadro **patrón de coincidencia**,
   escriba `NXXXXXXXXX` (10 dígitos que no empiezan con 0 ni con 1). Deje vacíos **anteponer** y
   **prefijo**.
4. En **Secuencia de troncal para rutas coincidentes** elija la troncal «Líneas analógicas».
5. Pulse **Enviar** y después **Aplicar cambios**.

Ahora, cuando una extensión marque un número de 10 dígitos, la llamada saldrá por las líneas
analógicas.

## Las opciones de la pantalla

![Troncal DAHDI (línea analógica), parte 1](../img/pbx/trunks-dahdi-01.png)

1. **Nombre de la línea troncal.** Nombre descriptivo de la troncal, por ejemplo «Líneas
   analógicas».
2. **CallerID Saliente.** El número que verá la persona a la que usted llama. Escribiendo «hidden»
   delante se oculta, si la línea lo permite.
3. **Opciones CID.** Qué número de identificación puede salir. Igual que en la troncal PJSIP.
   Normalmente se deja en **Permitir Cualquier CID**.
4. **Canales máximos.** Cuántas llamadas salientes a la vez puede usar la troncal. Vacío
   significa sin límite. Normalmente se deja vacío.
5. **Opciones Dial de Asterisk.** Opciones técnicas de marcación; solo cambian si marca
   **Invalidar**. Normalmente se deja como está.
6. **Continuar si da Ocupado.** Si la línea da «ocupado» o «número inválido», prueba la siguiente
   troncal de la ruta. Normalmente se deja sin marcar.
7. **Deshabilitar línea troncal.** Apaga la troncal en todas las rutas, sin borrarla.
8. **Reglas de Manipulación Número Marcado.** Cambian el número antes de enviarlo por las líneas,
   con **anteponer**, **prefijo** y **patrón de coincidencia**. Por ejemplo, quitar dígitos que la
   compañía local no necesita. Todo es opcional.
9. **Asistente de reglas de marcación.** Reglas listas para usar, como «eliminar prefijos de
   números locales», útil en líneas analógicas. Algunas opciones solo sirven para Norteamérica.
   Normalmente no se usa.
10. **Prefijo de marcación externa.** Dígitos que se agregan a todas las llamadas. En líneas
    analógicas a veces se usa una «w» (una pequeña pausa) para esperar el tono de marcar y no
    perder dígitos. En la mayoría de los casos se deja en blanco.
11. **Líneas DAHDI.** Qué líneas de la tarjeta usa esta troncal: un grupo o un canal (una línea
    suelta) configurados en el módulo de tarjetas. Elija **Grupo 0 Ascendente** (g0) para usar
    todas las líneas del grupo cero. Las opciones «Round Robin» reparten las llamadas entre las
    líneas por turnos.

---

[← Anterior](01-troncal-pjsip-proveedor-por-internet.md) · [Inicio](../README.md) · [El PBX: llamadas que salen](00-llamadas-salientes.md) · [Siguiente →](03-troncal-iax2.md)
