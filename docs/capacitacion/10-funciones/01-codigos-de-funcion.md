<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Códigos de función

**Para qué sirve.** Un código de función es un número corto, casi siempre empezando con asterisco
(`*`), que se marca desde el teléfono para activar una función de la central. Por ejemplo, la
recepcionista sale a almorzar, marca `*78` y su teléfono deja de sonar (no molestar). Al volver
marca `*79` y todo vuelve a la normalidad. En esta pantalla se ve la lista completa de códigos, se
cambia el número de alguno o se apaga el que no se quiere usar.

**Dónde está.** PBX › Configuración PBX › Administración › Códigos de función.

## Los códigos más útiles para la oficina

Estos son los valores que trae la central de fábrica (pueden haber sido cambiados en su empresa;
compruébelo en esta misma pantalla).

| Para qué | Marque |
| --- | --- |
| Escuchar los mensajes de **su** buzón de voz | `*97` |
| Entrar a cualquier buzón de voz (pide el número del buzón) | `*98` |
| Dejar un mensaje directo en el buzón de otra persona | `*` + extensión (por ejemplo `*201`) |
| Desviar todas sus llamadas a otro número | `*72` |
| Quitar el desvío de todas las llamadas | `*73` |
| Desviar cuando su línea está ocupada / quitarlo | `*90` / `*91` |
| Desviar cuando usted no contesta / quitarlo | `*52` / `*53` |
| Activar / desactivar no molestar | `*78` / `*79` |
| Cambiar no molestar (si está activo lo apaga y al revés) | `*76` |
| Capturar una llamada que suena en otro teléfono de su grupo | `*8` |
| Capturar la llamada que suena en una extensión concreta | `**` + extensión |
| Estacionar una llamada (transferirla al lote de parqueo) | `70` |
| Recoger una llamada estacionada | el número de posición que anunció la central (`71`, `72`…) |
| Saber en qué estado está una sala de conferencia | `*87` |
| Durante una llamada: transferencia avisada / transferencia directa | `*2` / `##` |
| Durante una llamada: empezar o detener la grabación | `*1` |
| Escuchar la fecha y la hora | `*60` |
| Escuchar su propio número de extensión | `*65` |
| Probar el audio de su teléfono (prueba de eco) | `*43` |
| Directorio: buscar a un compañero por su nombre | `411` |

> **Para que `*1` grabe**, la extensión debe tener **Grabación a Demanda** en **Habilitar** (vea
> [Grabación de llamadas](06-grabacion-de-llamadas.md)).

> **Probados en la central de prueba (alpha.4):** `*78` / `*79` (no molestar), `*72` / `*73`
> (desvío), `##` (transferencia directa), `**` + extensión (captura: la 104 contestó con `**105` una
> llamada que sonaba en la 105), `*98` (buzón) y `*1` (con la reparación de la falla PBA-010).

> **¿Qué es…?** **Capturar** una llamada es contestar desde su teléfono una llamada que está
> sonando en el teléfono de un compañero, sin levantarse de su lugar.

## Paso a paso: cambiar o apagar un código

1. Abra **Códigos de función**.
2. Busque la fila de la función (están agrupadas por tema: Buzón de voz, Desvío de llamada…).
3. Para usar otro número, apague el interruptor del medio (usar el código predeterminado) y escriba
   el número nuevo en la casilla.
4. Para que nadie pueda usar la función, pulse **Inactivo** en esa fila.
5. Pulse **Enviar** y después **Aplicar cambios**.

> **Consejo.** No repita un número que ya use una extensión u otro código. Si duda, deje el código
> predeterminado.

## Las opciones de la pantalla

Cada fila tiene tres controles: la casilla con el número que se marca, un interruptor que indica si
se usa el número predeterminado de fábrica (encendido) o uno propio (apagado), y los botones
**Activo** / **Inactivo** para habilitar o deshabilitar la función. Lo que sigue explica para qué
sirve cada código.

![Códigos de función, parte 1](../img/pbx/featurecodeadmin-01.png)

1. **Bloquear un número.** Agrega un número a la lista de bloqueo (lista de números que la central
   rechaza). Código predeterminado `*30`. Normalmente se deja como está.
2. **Añadir a la lista de bloqueo el último número llamado.** Bloquea de inmediato el número que lo
   acaba de llamar; útil contra llamadas molestas. Código `*32`.
3. **Eliminar un número de la lista de bloqueo.** Quita un número de esa lista. Código `*31`.
4. **Desactivar Jefe Secretaria.** Apaga el filtro de jefe y secretaria (vea «Jefe y secretaria»
   más abajo): las llamadas vuelven a sonar directo al jefe. Código `*154`.
5. **Activar Jefe Secretaria.** Enciende ese filtro: las llamadas al jefe pasan primero por la
   secretaria. Código `*153`.
6. **Alternar Jefe Secretaria.** Si el filtro está encendido lo apaga, y al revés. Código `*152`.
7. **Activar todos los desvíos de llamada.** Desvía todas las llamadas de su extensión a otro número
   (desvío «siempre»). Código `*72`, seguido del número de destino.
8. **Desactivar todos los desvíos de llamada.** Quita el desvío «siempre». Código `*73`.
9. **Activar las instrucciones de desvío de llamada siempre.** Igual que el desvío «siempre», pero
   la central le va guiando con mensajes de voz para que marque el destino. Código `*720`.
10. **Desactivar las instrucciones de desvío de llamada siempre.** Quita el desvío «siempre» con la
    ayuda de mensajes de voz. Código `*74`.

![Códigos de función, parte 2](../img/pbx/featurecodeadmin-02.png)

1. **Activar desvío de llamadas cuando está ocupado.** Desvía las llamadas a otro número solo cuando
   su línea está ocupada. Código `*90`.
2. **Desactivar desvío de llamadas cuando está ocupado.** Quita ese desvío. Código `*91`.
3. **Activar las instrucciones de desvío de llamada cuando ocupado.** Lo mismo que el punto 1, guiado
   por mensajes de voz. Código `*900`.
4. **Desactivar las instrucciones de desvío de llamada cuando ocupado.** Quita ese desvío con ayuda
   de mensajes de voz. Código `*92`.
5. **Activar desvío de llamadas cuando no disponible.** Desvía las llamadas cuando usted no contesta
   o su teléfono está apagado. Código `*52`.
6. **Desactivar desvío de llamadas cuando no disponible.** Quita ese desvío. Código `*53`.
7. **Activar las indicaciones de desvío de llamada cuando no disponible.** Lo mismo que el punto 5,
   guiado por mensajes de voz. Código `*520`.
8. **Alternar desvío de llamada.** Enciende o apaga el desvío con un solo código. Código `*740`.
9. **Activar llamada en espera.** La llamada en espera le avisa con un tono que entra otra llamada
   mientras usted habla. Este código la enciende. Código `*70` (no lo confunda con `70`, sin
   asterisco, que es el parqueo).
10. **Desactivar llamada en espera.** La apaga: si usted está hablando, la segunda llamada no le
    interrumpe. Código `*71`.

![Códigos de función, parte 3](../img/pbx/featurecodeadmin-03.png)

1. **Estado de Conferencia.** Le dice cómo está una sala de conferencia (por ejemplo, si hay gente
   dentro). Código `*87`.
2. **Captura de llamada general de Asterisk.** Contesta desde su teléfono una llamada que suena en
   otro teléfono de su mismo grupo de captura. Código `*8`.
3. **ChanSpy.** Permite escuchar en silencio llamadas ajenas (pensado para supervisión). Código
   `555`. Si su empresa no supervisa llamadas, conviene ponerlo en **Inactivo**.
4. **Captura de llamada directa.** Contesta la llamada que suena en una extensión concreta: marque
   `**` y el número de esa extensión.
5. **Transferencia Asistida Asterisk.** Durante una llamada, le permite pasarla a otra persona
   hablando antes con ella (transferencia avisada). Código `*2`.
6. **Transferencia Ciega Asterisk.** Durante una llamada, la pasa directamente a otro número sin
   avisar (transferencia directa). Código `##`.
7. **Desconectar Llamada Asterisk.** Código que corta la llamada en curso desde el teclado. Código
   `**`. Normalmente se deja como está.
8. **Alternar Grabación Asterisk.** Durante una llamada, empieza a grabarla; si ya graba, la detiene.
   Código `*1`.
9. **Simular llamada entrante.** Sirve al técnico para probar cómo entra una llamada de la calle.
   Código `7777`. Normalmente se deja como está.
10. **Egreso de Usuario.** Cierra la sesión de un usuario en un teléfono compartido (el teléfono queda
    sin dueño). Código `*12`. Normalmente se deja como está.
11. **Ingreso de Usuario.** Abre la sesión de un usuario en un teléfono compartido, para que el
    teléfono tome su número. Código `*11`. Normalmente se deja como está.
12. **Irrupción Zap.** Función técnica para escuchar líneas analógicas. Código `888`. Normalmente se
    deja como está.

![Códigos de función, parte 4](../img/pbx/featurecodeadmin-04.png)

1. **Todos: Alternar Flujo de Llamada.** Cambia de un golpe todos los interruptores de «modo día /
   modo noche» que tenga la central (por ejemplo, para mandar las llamadas al contestador fuera de
   horario). Código `*28`.
2. **Enviar dictado por correo.** Envía por correo electrónico un dictado que usted grabó. Código
   `*35`.
3. **Realizar dictado.** Graba un dictado: usted habla y la central lo guarda como audio. Código
   `*34`.
4. **Activar no molestar.** Su teléfono deja de sonar; las llamadas van a su buzón o al destino
   previsto. Código `*78`.
5. **Desactivar no molestar.** Su teléfono vuelve a sonar. Código `*79`.
6. **Cambiar no molestar.** Si está activo lo apaga, y al revés. Código `*76`.
7. **Marcar Fax del Sistema.** Número para enviar un fax a la central; el fax llega al correo
   configurado en la pantalla «Configuración de Fax». Código `666`.
8. **Alternar Sígueme.** Enciende o apaga el «sígueme» (la central lo busca en otros números, como su
   celular, si no contesta). Código `*21`.

![Códigos de función, parte 5](../img/pbx/featurecodeadmin-05.png)

1. **Despertador de hotel.** Programa una llamada despertador. Código `*68`. Útil en hoteles; en una
   oficina normalmente se deja como está.
2. **Traza de la llamada.** Le dice el número de la última persona que lo llamó. Código `*69`.
3. **Prueba de eco.** Repite lo que usted dice; sirve para comprobar que el micrófono y el audio del
   teléfono funcionan. Código `*43`.
4. **Decir número de extensión.** La central le dice el número de su extensión. Código `*65`.
5. **Decir fecha y hora.** La central le dice la fecha y la hora. Código `*60`.
6. **Prefijo Intercomunicador.** Se marca antes de una extensión para hablarle por el altavoz de su
   teléfono sin que tenga que descolgar (intercom). Código `*80`. En la imagen está **Inactivo**:
   actívelo solo si su empresa quiere usar el intercom.
7. **Permitir Intercomunicador a Usuario.** Cada usuario marca este código para aceptar que le hablen
   por intercom. Código `*54`.
8. **Denegar Intercomunicador a Usuario.** Cada usuario marca este código para rechazar el intercom.
   Código `*55`.
9. **Prefijo Captura Llamada Aparcada.** Código para recoger una llamada estacionada (vea «Parqueo de
   llamadas»). Código `*85`. Normalmente se deja como está.

![Códigos de función, parte 6](../img/pbx/featurecodeadmin-06.png)

1. **Directorio discado-por-nombre.** Abre el directorio: usted teclea las primeras letras del
   nombre de un compañero y la central lo comunica. Código `411`.
2. **Llamadas en Cola.** Le dice cuántas llamadas esperan en una cola de atención (fila de llamadas
   que esperan a un agente). Código `*47`.
3. **Alternar Pausa en Cola.** Un agente de cola hace una pausa (no le pasan llamadas) o la termina.
   Código `*46`.
4. **Alternar Cola.** Un agente entra o sale de la cola. Código `*45`.
5. **Comprobar grabación.** Escucha una grabación del sistema (por ejemplo, el saludo de la
   empresa). Código `*99`.
6. **Guardar grabación.** Graba desde el teléfono un mensaje del sistema. Código `*77`.
7. **Establecer marcación rápida de usuario.** Guarda un número de marcación rápida (un número largo
   que luego marca con pocas teclas). Código `*75`.
8. **Prefijo de marcación rápida.** Se marca antes del número corto de una marcación rápida. Código
   `*0`.

![Códigos de función, parte 7](../img/pbx/featurecodeadmin-07.png)

1. **Todas: Ignorar condiciones horarias.** Cambia de un golpe todas las condiciones horarias
   (reglas que mandan las llamadas a un sitio u otro según el horario de la oficina). Útil en un
   feriado imprevisto. Código `*27`.
2. **Llamar al buzón de voz.** Entra a un buzón de voz; la central le pregunta qué buzón y su
   contraseña. Código `*98`.
3. **Prefijo de Marcado Directo.** Se marca antes de una extensión para dejar un mensaje directamente
   en su buzón, sin que suene el teléfono. Código `*` (por ejemplo `*201`).
4. **Mi buzón de voz.** Entra a su propio buzón desde su teléfono; solo pide la contraseña. Código
   `*97`.

---

[← Anterior](00-funciones.md) · [Inicio](../README.md) · [El PBX: funciones para el día a día](00-funciones.md) · [Siguiente →](02-parqueo-de-llamadas.md)
