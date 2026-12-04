<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Colas

**Para qué sirve.** Una cola es una fila de espera. Cuando todas las personas que atienden están
ocupadas, el cliente espera escuchando música («Su llamada es importante para nosotros») y la central
le pasa la llamada al primero que se libere. Se usa en soporte, centros de atención o ventas con mucho
movimiento.

> **¿Qué es un agente?** Es la persona (o la extensión) que atiende las llamadas de una cola. Un agente
> fijo siempre recibe llamadas; un agente dinámico entra y sale de la cola cuando empieza o termina su
> turno.

**Dónde está.** PBX › Configuración PBX › Aplicaciones › Colas.

## Paso a paso: cola «Soporte»

Entre a **PBX › Configuración PBX › Aplicaciones › Colas**.

### Paso 1. Número y nombre

![Número y nombre de la cola](../img/pasos/cola-01-numero-y-nombre.png)

1. **Número de cola.** Escriba un número libre, por ejemplo `400`.
2. **Nombre de la cola.** Escriba «Soporte».

### Paso 2. Quién atiende

![Agentes fijos de la cola](../img/pasos/cola-02-agentes.png)

1. **Agentes fijos.** Escriba una extensión por renglón, con una coma y un cero al final: `104,0`.
   El cero es la prioridad; si todos llevan cero, todos tienen la misma.

### Paso 3. Cuánto puede esperar el cliente

![Tiempo máximo de espera](../img/pasos/cola-03-musica-y-espera.png)

1. **Tiempo máximo de espera.** Elija **5 minutos**. Más arriba, en **Clase de música en espera**,
   puede elegir la música que oye el cliente mientras espera.

### Paso 4. Si se acaba el tiempo

![Destino en caso de fallo](../img/pasos/cola-04-destino.png)

1. **Tipo de destino.** Elija **Buzón de voz**.
2. **Buzón.** Elija **<104> Soporte (no disponible)**.
3. **Enviar.** Pulse **Enviar** y después **Aplicar Cambios**.

![Cola creada](../img/pasos/cola-06-aplicado.png)

1. **400: Soporte.** La cola ya está en la lista.

## Las opciones de la pantalla

![Colas, parte 1](../img/pbx/queues-01.png)

1. **Número de cola.** El número que se marca para entrar a la cola o para transferir una llamada a
   ella. Los agentes marcan este número seguido de `*` para entrar a la cola y de `**` para salir.
2. **Nombre de la cola.** Un nombre corto para reconocerla, por ejemplo «Soporte».
3. **Contraseña de la cola.** Opcional: una clave que deben marcar los agentes para entrar a la cola
   con el método antiguo (número de cola y `*`). Normalmente se deja vacía.
4. **Generar Hints de Dispositivo.** Crea indicadores para teléfonos con teclas de luz (BLF), de modo
   que un botón permita entrar o salir de la cola. Actívelo solo si sus teléfonos lo usan.
5. **Confirmar Llamada.** Si se activa, los agentes que reciben la llamada en un número externo o con
   desvío deben aceptarla antes de conectarse. Normalmente se deja apagado.
6. **Anuncio de Confirmación de Llamada.** Mensaje que escucha el agente cuando debe confirmar la
   llamada. Normalmente se deja por omisión.
7. **Prefijo del nombre del CID.** Texto delante del nombre de quien llama en el teléfono del agente.
   Con «Ventas», se verá «Ventas: Juan Pérez».
8. **Prefijo de tiempo de espera.** Agrega al nombre de quien llama los minutos que esperó en la cola,
   para que el agente lo sepa al contestar.
9. **Información de alerta.** Timbre distinto en algunos teléfonos SIP. Normalmente se deja vacío.
10. **Restringir Agentes Dinámicos.** Si se activa, solo pueden entrar a la cola las extensiones que
    están en la lista de miembros dinámicos; el resto es rechazado.
11. **Restricciones de Agente.** Cómo llama la cola a la extensión del agente. «Llamar como se ha
    marcado» respeta el «sígueme» y los desvíos de la extensión. Normalmente se deja como está.
12. **Estrategia de Timbrado.** Cómo elige la cola a qué agente llamar. «Sonar todos» (el habitual)
    llama a todos los libres. Otras: al que hace más tiempo no contesta, al que menos llamadas atendió,
    al azar, por turnos recordando el último, o en el orden de la lista.
13. **Autorelleno.** Si hay varios agentes libres, envía una llamada a cada uno a la vez, en lugar de
    atender a los clientes de uno en uno. Recomendado activado.
14. **Saltear Agentes Ocupados.** Con «Sí», un agente que ya está hablando no recibe otra llamada de la
    cola. Las opciones con «ringinuse = no» limitan al agente a una sola llamada de cola; tienen efectos
    secundarios en las transferencias, así que consulte al técnico antes de usarlas.
15. **Peso de Cola.** Prioridad de esta cola frente a otras que comparten agentes: la de más peso
    reparte sus llamadas primero. Normalmente se deja en 0.
16. **Clase de música en espera.** Lo que escucha el cliente mientras espera. «Timbrado de Agente»
    detiene la música mientras suena el teléfono de un agente; «Sólo Timbrado» hace escuchar solo
    timbre, sin música ni anuncios.
17. **Anuncio de entrada.** Mensaje que escucha el cliente antes de entrar a la cola, por ejemplo «Todos
    nuestros asesores están ocupados». No se reproduce si hay un agente libre.
18. **Grabación de llamadas.** Si se graban las llamadas que reciben los agentes.
19. **Modo de Grabación.** Si la grabación empieza al entrar a la cola («Incluir tiempo de espera») o
    al contestar el agente («Después de contestar»). Lo habitual es «Después de contestar».
20. **Ajuste de Volúmen Llamante.** Sube o baja el volumen de quien llama. Normalmente se deja como
    está.

![Colas, parte 2](../img/pbx/queues-02.png)

1. **Ajuste de Volúmen Agente.** Sube o baja el volumen del agente. Normalmente se deja como está.
2. **Marcar llamada como atendida en otro sitio.** Si se activa, cuando otro agente contesta, la llamada
   no aparece como perdida en los teléfonos de los demás. Recomendado si los agentes se quejan de
   muchas llamadas perdidas en pantalla.
3. **Agentes fijos.** Las extensiones que siempre reciben llamadas de la cola, una por línea. No
   necesitan entrar ni salir. Opcionalmente, después de la extensión se puede poner una coma y una
   penalidad (un número que les da menos preferencia).
4. **Captura rápida de extensión.** Una lista para añadir extensiones al final de los agentes fijos.
5. **Miembros Dinámicos.** Extensiones que pueden entrar y salir de la cola cuando quieran. Estar en
   esta lista no las hace entrar solas: cada agente debe entrar marcando el código.
6. **Captura rápida de extensión.** Una lista para añadir extensiones al final de los miembros
   dinámicos.
7. **Tiempo máximo de espera.** Cuánto puede esperar un cliente en la cola antes de salir al destino en
   caso de fallo. 0 significa sin límite.
8. **Modo de Tiempo máximo.** «Estricto» saca al cliente justo al cumplirse el tiempo. «Tolerante»
   espera a que termine de sonar el teléfono del agente, si estaba sonando. Normalmente se deja como
   está.
9. **Tiempo de espera de agente.** Segundos que suena el teléfono de un agente antes de probar con otro.
   Lo habitual es 15 a 20.
10. **Reinicio de Tiempo de Espera de Agente.** Si está en «Si», el tiempo anterior vuelve a empezar
    cuando un agente rechaza la llamada. Normalmente se deja como está.
11. **Reintentar.** Segundos de pausa antes de volver a llamar a los agentes. «No reintentar» envía al
    cliente al destino en caso de fallo en cuanto un agente no contesta. Lo habitual es 5.
12. **Tiempo Wrap-up.** Segundos de descanso que tiene el agente después de cada llamada antes de
    recibir otra, para terminar sus notas. 0 es sin descanso.
13. **Demora Miembro.** Segundos de espera antes de conectar al cliente con el agente. Normalmente se
    deja en 0.
14. **Anuncio de agente.** Mensaje que escucha el agente antes de hablar con el cliente, por ejemplo
    «llamada de la cola de soporte». Útil si un agente atiende varias colas.
15. **Reportar Tiempo de Espera.** Con «Si», se le dice al agente cuánto esperó el cliente antes de
    conectarse.
16. **Pausa Automática.** Si un agente no contesta una llamada, se le pone en pausa (deja de recibir
    llamadas) en esta cola o en todas. Evita que las llamadas suenen en un puesto vacío.
17. **Pausa Automática cuando Ocupado.** Si está en «Sí», que el teléfono del agente dé ocupado
    también cuenta como llamada perdida y lo pone en pausa.

![Colas, parte 3](../img/pbx/queues-03.png)

1. **Pausa Automática cuando No disponible.** Si está en «Sí», que el teléfono del agente no esté
   disponible (congestión) también lo pone en pausa.
2. **Demora Pausa Automática.** Segundos desde la última llamada atendida durante los cuales no se
   aplica la pausa automática. Por ejemplo, con 120, un agente que acaba de atender no se pausa si no
   contesta enseguida otra llamada.
3. **Llamantes máximos.** Cuántos clientes pueden esperar en la cola a la vez. 0 es sin límite.
4. **Entrar si la cola está vacía.** Si se acepta a un cliente en la cola cuando no hay agentes que
   puedan atender. «Sí» siempre lo acepta; «No» lo envía al destino en caso de fallo si todos los
   agentes están en pausa o no disponibles; «Estricto», «Ultra Estricto» y «Tolerante» son variantes
   más o menos exigentes. Normalmente se deja como está.
5. **Salir si la cola está vacía.** Si se saca de la cola a los clientes que ya esperan cuando no queda
   nadie para atender. «No» nunca los saca antes del tiempo máximo. Normalmente se deja como está.
6. **Límite de Penalidad de Miembros.** Si la cola tiene pocos agentes (este número o menos), se
   ignoran las penalidades y todos reciben llamadas por igual. Normalmente se deja como está.
7. **Frecuencia.** Cada cuántos segundos se le dice al cliente su posición en la cola y el tiempo
   estimado. 0 lo desactiva.
8. **Anunciar posición.** Si se le dice al cliente qué lugar ocupa en la fila («Usted es el número
   3»).
9. **Anunciar tiempo de espera estimado.** Si se le dice cuánto falta, aproximadamente: «Sí», «No» o
   «Sólo una vez». No se anuncia si es menos de un minuto.
10. **Menú de salida IVR.** Un IVR que se ofrece mientras el cliente espera, por ejemplo «Si prefiere
    dejar un mensaje, marque 1». Debe tener solo opciones de una tecla.
11. **Frecuencia de repetición.** Cada cuántos segundos se reproduce ese menú. 0 lo desactiva.
12. **Eventos al Llamar.** Genera avisos internos para programas de monitoreo o informes de la cola.
    Normalmente se deja como está.
13. **Eventos de Miembro de Cola.** Genera avisos internos sobre el estado de los agentes, para
    programas de monitoreo. Normalmente se deja como está.
14. **Nivel de Servicio.** Segundos que se usan para las estadísticas: cuántas llamadas se atendieron
    dentro de ese tiempo. Por ejemplo, 60.

![Colas, parte 4](../img/pbx/queues-04.png)

1. **Filtro Regex de Agente.** Una regla técnica que limita qué números pueden ser agentes. La propia
   ayuda advierte que, si no sabe usarla, la deje en blanco. Normalmente se deja vacío.
2. **Destino en caso de fallo.** A dónde va el cliente si supera el tiempo máximo de espera o no puede
   entrar a la cola. Lo habitual es un buzón de voz.
3. **Destino de continuación de Cola.** Sección del mismo nombre: a dónde va la llamada cuando termina
   la conversación con el agente y este cuelga primero (por ejemplo, a una encuesta). Normalmente se
   deja sin elegir.
4. **Ejecución.** Sección **Resetear Estadísticas de Cola**: cada cuánto se ponen en cero las
   estadísticas de la cola: nunca, cada hora, diariamente (medianoche), semanalmente, mensualmente,
   anualmente, en cada reinicio o en un horario personalizado. «Nunca» es el valor por omisión.

---

[← Anterior](10-grupos-de-timbrado.md) · [Inicio](../README.md) · [El PBX: llamadas que entran](00-llamadas-entrantes.md) · [Siguiente →](12-prioridades-de-cola.md)
