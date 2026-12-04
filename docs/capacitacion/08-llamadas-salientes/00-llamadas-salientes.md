<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# El PBX: llamadas que salen

Este capítulo explica cómo salen las llamadas de la oficina hacia la calle: a un celular, a un
número fijo o a otra ciudad.

Cuando una persona marca un número desde su teléfono, la llamada recorre este camino:

1. **La extensión marca.** La extensión es el teléfono interno de cada persona.
2. **La ruta saliente decide.** La ruta saliente es una regla que mira el número marcado y decide
   por dónde debe salir. Para reconocer el número usa un **patrón de marcación** (una «plantilla»
   de dígitos, por ejemplo «cualquier número de 10 dígitos»).
3. **La troncal lleva la llamada.** La troncal es la conexión de la central con la compañía
   telefónica. Una central puede tener varias.
4. **La compañía telefónica entrega la llamada** al número de destino.

Hay dos tipos de troncal que verá casi siempre:

- **Troncal DAHDI (línea analógica).** Las líneas telefónicas normales de la compañía se conectan a
  una tarjeta instalada dentro del servidor. La central agrupa esas líneas en un **grupo**; el
  primero se llama **g0** (grupo cero). Una troncal DAHDI usa ese grupo.
- **Troncal PJSIP (proveedor por Internet).** Un **proveedor SIP** es una empresa que vende líneas
  telefónicas que funcionan por Internet. La central se conecta a ese proveedor con un usuario y
  una contraseña que el proveedor le entrega.

> **¿Qué es el CallerID saliente?** Es el número que ve la persona a la que usted llama en la
> pantalla de su teléfono. Normalmente es el número principal de la empresa.

### Cómo se escriben los patrones de marcación

Los patrones de marcación aparecen en las rutas salientes y en las troncales. Usan estos símbolos,
tal como los describe la ayuda del propio sistema:

| Símbolo | Qué significa | Ejemplo |
|---|---|---|
| **X** | Cualquier dígito del 0 al 9 | `XXXX` = cualquier número de 4 dígitos |
| **Z** | Cualquier dígito del 1 al 9 | `Z` = cualquier dígito menos el 0 |
| **N** | Cualquier dígito del 2 al 9 | `NXXXXXXXXX` = 10 dígitos que no empiezan con 0 ni con 1 |
| **[1-5]** | Cualquiera de los dígitos entre corchetes; el guion marca un rango | `[1237-9]` = 1, 2, 3, 7, 8 o 9 |
| **.** (punto) | Comodín: uno o más dígitos cualesquiera | `00.` = todo lo que empiece con 00 |
| **\|** (raya) | En pantalla separa el **prefijo** del **patrón de coincidencia** | el prefijo se quita antes de enviar |
| **+** | En pantalla une el cuadro **anteponer** con el resto: esos dígitos se agregan delante | anteponer un código antes de enviar |

En cada línea de patrón hay hasta cuatro cuadros:

- **anteponer**: dígitos que se agregan delante del número antes de enviarlo.
- **prefijo**: dígitos que el usuario marca y que se quitan antes de enviar. Por ejemplo, el 9 que
  algunas oficinas marcan «para sacar línea».
- **patrón de coincidencia**: la plantilla del número.
- **Identificador de llamada** (solo en rutas): si se llena, la regla solo vale para las
  extensiones cuyo número coincida.

## En esta parte

1. [Troncal PJSIP (proveedor por Internet)](01-troncal-pjsip-proveedor-por-internet.md)
2. [Troncal DAHDI (línea analógica)](02-troncal-dahdi-linea-analogica.md)
3. [Troncal IAX2](03-troncal-iax2.md)
4. [Troncal personalizada](04-troncal-personalizada.md)
5. [Rutas salientes](05-rutas-salientes.md)
6. [Conjuntos de PIN](06-conjuntos-de-pin.md)
7. [Mensajes de ruta congestionada](07-mensajes-de-ruta-congestionada.md)
8. [Balanceo de troncales](08-balanceo-de-troncales.md)
9. [Clases de servicio](09-clases-de-servicio.md)
10. [Administrar clases de servicio](10-administrar-clases-de-servicio.md)
11. [DISA](11-disa.md)
12. [Devolución de llamada](12-devolucion-de-llamada.md)
13. [Troncal SIP hacia una pasarela en la red (Grandstream GXW4104)](13-troncal-sip-pasarela-en-la-red.md)

## Resumen

- Una llamada sale así: extensión → ruta saliente (patrón de marcación) → troncal → compañía
  telefónica.
- La **troncal DAHDI** usa las líneas analógicas de la tarjeta (grupo **g0**); la **troncal
  PJSIP** usa un proveedor por Internet con usuario, contraseña y registro.
- Las **rutas salientes** se revisan en orden; el patrón `NXXXXXXXXX` acepta números de 10
  dígitos.
- Para limitar llamadas use **Conjuntos de PIN**, **Clases de servicio** o **Balanceo de
  troncales**.
- **DISA** y **Devolución de llamada** permiten llamar desde fuera usando las líneas de la
  oficina; protéjalos siempre con PIN.
- Después de cada cambio pulse **Enviar** y luego **Aplicar cambios** en la barra superior.

---

[Inicio](../README.md) · [El PBX: llamadas que salen](00-llamadas-salientes.md) · [Siguiente →](01-troncal-pjsip-proveedor-por-internet.md)
