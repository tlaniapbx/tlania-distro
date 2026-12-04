<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Parqueo de llamadas

**Para qué sirve.** Estacionar (o «parquear») una llamada es dejarla en espera en un lugar común para
que cualquier compañero la recoja desde otro teléfono. Ejemplo: la recepcionista contesta una llamada
para el jefe de bodega, que está lejos de su escritorio. Ella estaciona la llamada, la central le
dice «posición 71», y avisa: «Don Luis, tiene una llamada en la 71». Él marca `71` desde el teléfono
más cercano y habla.

> **¿Qué es…?** Un **lote de parqueo** es el grupo de posiciones donde quedan las llamadas
> estacionadas. La central trae uno ya creado: se estaciona marcando `70` y las llamadas quedan en
> las posiciones `71` a `78`.

**Dónde está.** PBX › Configuración PBX › Aplicaciones › Parqueo.

## Paso a paso: estacionar una llamada y recogerla

1. Durante la llamada, transfiérala al número `70`: use el botón de transferencia de su teléfono o
   marque `##` y después `70`.
2. Escuche el número de posición que le dice la central (por ejemplo, `71`) y cuelgue.
3. Avise a la persona que debe atender: «Tiene una llamada en la 71».
4. Esa persona marca `71` desde cualquier teléfono y habla con quien llamó.
5. Si nadie la recoge en el tiempo máximo (45 segundos en la imagen), la llamada vuelve a sonar en
   el teléfono de quien la estacionó.

> **Cómo comprobar que funciona.** En la central de prueba, la 103 llamó a la 104; la 104 marcó `##70`
> y la central dejó la llamada en la posición `71`. Después la 105 marcó `71` y quedó hablando con la
> 103.

> **Consejo.** Si su teléfono tiene teclas con luz (BLF), el técnico puede programar una tecla por
> posición: la luz se enciende cuando hay una llamada estacionada y, al pulsarla, la recoge.

## Las opciones de la pantalla

Si cambia algo del lote, pulse **Enviar** y después **Aplicar cambios**.

![Parqueo de llamadas, parte 1](../img/pbx/parking-01.png)

1. **Extensión del Lote de Parqueo.** El número al que se transfiere una llamada para estacionarla.
   En el lote de fábrica es `70`.
2. **Nombre del Lote de Parqueo.** Un nombre para reconocer el lote, por ejemplo «Recepción».
3. **Posición Inicial del Lote.** El primer número de posición donde quedan las llamadas. En el lote
   de fábrica es `71`.
4. **Número de Posiciones.** Cuántas llamadas pueden quedar estacionadas a la vez. Por ejemplo, con
   extensión `70` y 8 posiciones, quedan de la `71` a la `78`.
5. **Tiempo Máximo de Parqueo (segundos).** Cuánto espera una llamada estacionada antes de volver a
   quien la estacionó. 45 segundos suele estar bien; súbalo si su oficina es grande.
6. **Clase de Música en Espera.** La música que escucha quien está estacionado. Normalmente se deja
   como está («por defecto»).
7. **Capacidad BLF.** Permite que los teléfonos con teclas de luz (BLF) muestren si una posición está
   ocupada. Conviene dejarlo en **Activar**.
8. **Encontrar Posición.** Qué posición se usa para la siguiente llamada: **Primera** (la primera
   libre) o **Siguiente** (la que sigue a la última usada). **Primera** es lo más fácil de recordar.
9. **Tono de Cortesía al Captura.** A quién se le hace sonar un tono corto cuando la llamada se
   recoge: a quien llama, a quien la estacionó o a ambos. Normalmente se deja como está.
10. **Capacidad de Transferencia.** Quién puede volver a transferir la llamada con el teclado después
    de recogerla. Normalmente se deja como está.
11. **Capacidad para Re-Aparca.** Quién puede volver a estacionar la llamada con el teclado después
    de recogerla. Normalmente se deja como está.
12. **Alert-Info en Parque.** Indicación técnica para que el teléfono suene distinto cuando la
    llamada vuelve. Normalmente se deja vacío.
13. **Anteponer CallerID.** Texto que se pone delante del nombre de quien llama cuando la llamada
    vuelve sin que nadie la recogiera, por ejemplo «PARQUEO:». Así sabe que es una llamada que
    regresa.
14. **Anteponer CallerID Automático.** Agrega además, de forma automática, uno de estos datos:
    **Nada**, la **Posición** donde estuvo, la **Extensión** que la estacionó o el **Nombre** de
    quien la estacionó. Normalmente se deja en **Nada**.
15. **Anuncio.** Mensaje grabado opcional que se reproduce antes de devolver la llamada. Normalmente
    **Nada**.
16. **Retornar al Origen.** Si está en **Activar**, la llamada que nadie recoge vuelve a quien la
    estacionó; si esa persona está ocupada, va al destino de abajo. Si está en **Desactivar**, va
    directamente al destino de abajo. Conviene **Activar**.

![Parqueo de llamadas, parte 2](../img/pbx/parking-02.png)

1. **Destino.** A dónde va la llamada estacionada que nadie recogió (y cuyo origen está ocupado), por
   ejemplo la recepción o un buzón de voz. Elija un lugar donde siempre haya alguien.

---

[← Anterior](01-codigos-de-funcion.md) · [Inicio](../README.md) · [El PBX: funciones para el día a día](00-funciones.md) · [Siguiente →](03-intercom-y-voceo.md)
