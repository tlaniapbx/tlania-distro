<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Prioridades de cola

**Para qué sirve.** Da preferencia a ciertas llamadas dentro de una cola. Por ejemplo, las llamadas
que entran por la línea de clientes preferentes se atienden antes que las demás, aunque hayan llegado
después.

**Dónde está.** PBX › Configuración PBX › Aplicaciones › Prioridades de Cola.

## Paso a paso: clientes preferentes primero

1. Pulse **Añadir**. En **Descripción** escriba «Preferentes».
2. En **Prioridad** elija un número mayor que 0, por ejemplo 5.
3. En **Destino** elija la cola de soporte.
4. Pulse **Enviar** y **Aplicar cambios**. En la ruta entrante de la línea preferente, elija como
   destino **Prioridades de Cola** › «Preferentes».

## Las opciones de la pantalla

![Prioridades de cola, parte 1](../img/pbx/queueprio-01.png)

1. **Descripción.** Un nombre para esta prioridad, por ejemplo «Preferentes».
2. **Prioridad.** El nivel de preferencia que tendrá la llamada al entrar a la cola. Cuanto más alto,
   antes se atiende.
3. **Destino.** La cola (u otro destino) al que se envía la llamada con esa prioridad.

---

[← Anterior](11-colas.md) · [Inicio](../README.md) · [El PBX: llamadas que entran](00-llamadas-entrantes.md) · [Siguiente →](13-directorio.md)
