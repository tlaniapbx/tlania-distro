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

## Paso a paso: grabar una llamada en curso con `*1`

Con la **grabación a demanda** el usuario decide cuándo grabar: durante la llamada marca `*1` y
empieza la grabación. Viene apagada en cada extensión; hay que encenderla primero.

### Paso 1. Encender la grabación a demanda en la extensión

Entre a **PBX › Configuración PBX › Aplicaciones › Extensiones**, elija la extensión (en el ejemplo,
la 103) y baje hasta **Opciones de grabación**.

![Grabación a Demanda en la extensión](../img/pasos/grabar-01-bajo-demanda.png)

1. **Grabación a Demanda.** Pulse **Habilitar**.

### Paso 2. Enviar y aplicar

![Aplicar Cambios después de Enviar](../img/pasos/grabar-02-aplicar.png)

1. **Aplicar Cambios.** Pulse **Enviar** al pie del formulario y después **Aplicar Cambios**.

![Extensión 103 guardada](../img/pasos/grabar-03-aplicado.png)

1. **103: Ventas.** La extensión queda guardada con la grabación a demanda encendida.

### Paso 3. Grabar durante una llamada

Durante una llamada desde la 103, marque `*1` en el teclado del teléfono. Oirá un pitido: la
grabación empezó. Para detenerla, vuelva a marcar `*1`; oirá dos pitidos.

> **Cómo comprobar que funciona.** Al colgar, entre a **PBX › Grabaciones**. La llamada aparece en la
> lista con los enlaces para escucharla y descargarla.

![Grabaciones](../img/pasos/grabar-04-escuchar.png)

1. **La llamada grabada.** Fecha, hora, origen (103), destino (104) y duración.
2. **Escuchar.** Reproduce la grabación en el navegador.
3. **Descargar.** Guarda el archivo `.wav` en su computadora.

> **Si `*1` no hace nada.** Revise que la extensión tenga **Grabación a Demanda** en **Habilitar**.
> En la alpha.4 el código `*1` no grababa en ninguna extensión (falla PBA-010); la reparación está
> en la rama `fix/pbx-one-touch-record` de tlaniaPBX y llega con la siguiente versión.

---

[← Anterior](05-jefe-y-secretaria.md) · [Inicio](../README.md) · [El PBX: funciones para el día a día](00-funciones.md) · [Siguiente →](07-fax.md)
