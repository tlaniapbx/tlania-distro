<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# No salen las llamadas a la calle

**Qué se nota.** Las llamadas entre extensiones funcionan, pero al marcar un celular o un fijo se oye
ocupado, un mensaje de error o silencio.

## Paso 1. Marque el número completo, a 10 dígitos

En México se marcan los 10 dígitos, sin `044`, `045` ni `01`. La ruta del ejemplo de esta guía
solo acepta números de 10 dígitos que no empiezan con 0 ni con 1. Si su ruta pide un prefijo (por
ejemplo `9` para salir), márquelo antes.

## Paso 2. Revise el patrón de la ruta saliente

Abra **PBX › Configuración PBX › Conectividad › Rutas salientes** y la ruta que usa.

![Patrón de la ruta](../img/pasos/ruta-sal-02-patron.png)

1. **anteponer.** Normalmente vacío.
2. **prefijo.** Si tiene un número (por ejemplo `9`), ese número se marca antes del teléfono.
3. **patrón de coincidencia.** `NXXXXXXXXX` acepta los 10 dígitos de México. Si el número que marca no encaja aquí, la ruta no lo toma.

Si la ruta pide un PIN, la central dice «Introduzca su contraseña»: marque el PIN y después `#`. Vea
[Conjuntos de PIN](../08-llamadas-salientes/06-conjuntos-de-pin.md).

## Paso 3. Revise que la línea tenga tono

Con línea analógica, cada puerto de la tarjeta debe tener su cable conectado. Un puerto sin línea
aparece con **Red Alarm** (alarma roja) y la central lo salta.

![Puertos de la tarjeta](../img/pasos/dahdi-02-hardware.png)

1. **Puertos FXO.** Uno por línea. El que tiene la línea conectada no muestra alarma.
2. **Recargar módulo Dahdi en Asterisk.** No lo use salvo que el técnico se lo pida.
3. **DAHDI Version.** Datos del controlador para el técnico.

Conecte un teléfono normal directo a la línea: si tampoco tiene tono, el problema es de la compañía
telefónica, no de la central.

## Paso 4. ¿Hizo cambios hace poco?

Si cambió una ruta o una troncal, confirme que pulsó **Aplicar Cambios**: sin ese botón los cambios
no llegan a la central.

> **Importante.** El nombre de una ruta saliente solo admite letras sin acento, números, `_` y `-`.
> Con espacios la central responde «El nombre de la ruta no es válido» y no la guarda.

## Cómo comprobar que se resolvió

Marque su propio celular desde una extensión: debe sonar. Después busque la llamada en el
[reporte de llamadas](../18-uso-diario/04-reporte-de-llamadas-cdr.md).

---

[← Anterior](04-el-telefono-no-funciona.md) · [Inicio](../README.md) · [El PBX: diagnóstico y estado](00-si-algo-falla.md) · [Siguiente →](06-llaman-y-nadie-contesta.md)
