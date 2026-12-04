<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Grabación de llamadas

**Para qué sirve.** Esta pantalla crea un paso de «grabación» que se coloca en el camino de una
llamada para decidir si se graba o no. Ejemplo: su empresa quiere grabar todas las llamadas que
entran a la línea de reclamos, pero nunca las de la línea de recursos humanos.

**Dónde está.** PBX › Configuración PBX › Aplicaciones › Grabación de LLamadas.

## Paso a paso: grabar las llamadas de una línea

1. Abra **Grabación de LLamadas** y agregue una nueva.
2. En **Descripción** escriba, por ejemplo, «Grabar reclamos».
3. En **Modo de Grabación** elija **Grabar al atender**.
4. En **Destino** elija a dónde sigue la llamada (por ejemplo, la cola de reclamos).
5. Pulse **Enviar** y después **Aplicar cambios**.
6. Pida al técnico que dirija la línea de reclamos a este paso de grabación.

> **Importante.** En muchos países es obligatorio avisar a quien llama que la conversación se graba.
> Coloque un anuncio antes de este paso.

## Las opciones de la pantalla

![Grabación de llamadas, parte 1](../img/pbx/callrecording-01.png)

1. **Descripción.** Un nombre para reconocer este paso de grabación.
2. **Modo de Grabación.** Qué hacer con las llamadas que pasan por aquí: **Permitir** respeta lo que
   digan los pasos siguientes; **Grabar al atender** graba desde que alguien contesta; **Grabar
   inmediatamente** graba desde ya, incluidos el timbre, la música y los anuncios; **Nunca** impide
   la grabación aunque otros pasos la pidan.
3. **Destino.** A dónde sigue la llamada después de este paso: una extensión, una cola, un menú,
   etc.

---

[← Anterior](05-jefe-y-secretaria.md) · [Inicio](../README.md) · [El PBX: funciones para el día a día](00-funciones.md) · [Siguiente →](07-fax.md)
