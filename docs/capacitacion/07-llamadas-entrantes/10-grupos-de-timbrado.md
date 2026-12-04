<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Grupos de timbrado

**Para qué sirve.** Un grupo de timbrado hace sonar varios teléfonos a la vez (o uno tras otro) con un
solo número. Por ejemplo, el grupo «Recepción» hace sonar los dos teléfonos de la entrada; atiende el
primero que conteste. En la pantalla se llama **grupo de extensiones**.

**Dónde está.** PBX › Configuración PBX › Aplicaciones › Grupos de extensiones.

## Paso a paso: grupo de timbrado de recepción

1. Pulse **Añadir**.
2. En **Número del grupo de extensiones** acepte el número que propone o escriba uno libre.
3. En **Descripción del grupo de extensiones** escriba «Recepción».
4. En **Estrategia de Timbrado** deje «Sonar todos».
5. Con el **Selector rápido de extensiones** añada los teléfonos de recepción.
6. En **Destino si no hay respuesta** elija un buzón de voz.
7. Pulse **Enviar** y después **Aplicar cambios**.

## Las opciones de la pantalla

![Grupos de timbrado, parte 1](../img/pbx/ringgroups-01.png)

1. **Número del grupo de extensiones.** El número que se marca para llamar al grupo, también desde
   dentro de la oficina.
2. **Descripción del grupo de extensiones.** Un nombre para reconocer el grupo, por ejemplo
   «Recepción».
3. **Estrategia de Timbrado.** Cómo suenan los teléfonos. «Sonar todos» (el habitual) hace sonar a
   todos hasta que uno conteste. «hunt» los hace sonar de uno en uno. «memoryhunt» suena el primero,
   luego el primero y el segundo, y así sumando. Las variantes terminadas en «-prim» funcionan igual,
   pero dependen del primer teléfono de la lista: si está ocupado o en «No molestar», no suenan los
   demás. «Primero disponible» hace sonar solo el primero libre. «Primero que no esté al teléfono» hace
   sonar el primero que no esté hablando.
4. **Tiempo Timbre (máximo 300 segundos).** Segundos que suenan los teléfonos antes de pasar al
   siguiente paso. Lo habitual es entre 20 y 30.
5. **Lista de extensiones.** Los teléfonos del grupo, uno por línea. También puede añadir un número
   externo con `#` al final (por ejemplo un celular), siempre que haya una ruta saliente para él.
6. **Selector rápido de extensiones.** Una lista para añadir extensiones al final de la lista anterior
   sin escribirlas.
7. **Anuncio.** Mensaje que escucha quien llama antes de que suenen los teléfonos. Normalmente se deja
   en «Ninguno».
8. **¿Reproducir música en espera.** Si lo elige, quien llama escucha música en lugar del tono de
   llamada mientras espera. Normalmente se deja «Timbrar».
9. **Prefijo de Identificador de Nombre.** Texto que se agrega delante del nombre de quien llama en los
   teléfonos del grupo. Con «Ventas:», se verá «Ventas:Juan Pérez».
10. **Información de alerta.** Timbre distinto en algunos teléfonos SIP. Normalmente se deja vacío.
11. **Ignorar Desvíos.** Si se marca, no se siguen los desvíos de llamada que tengan activados los
    miembros del grupo. Normalmente se deja apagado.
12. **Ignorar agentes ocupados.** Si se marca, un teléfono que ya está en una llamada se trata como
    ocupado y no recibe la nueva llamada. Útil para que no suene una segunda llamada a quien está
    hablando.
13. **Habilitar Captura de Llamada.** Si se marca, se puede contestar desde otro teléfono una llamada
    que suena en el grupo, usando el número del grupo. Normalmente se deja como está.
14. **Confirmar llamadas.** Para números externos (como un celular): la persona debe pulsar 1 antes de
    recibir la llamada, para que no la tome su buzón de voz. Solo funciona con «Sonar todos».
15. **Anuncio remoto.** Mensaje que escucha quien recibe la llamada cuando **Confirmar llamadas** está
    activo. Normalmente se deja «Por defecto».
16. **Anuncio Demasiado Tarde.** Mensaje que escucha quien pulsa 1 cuando otro ya contestó.
    Normalmente se deja «Por defecto».
17. **Modo.** Sección **Cambio de Identificador Externo**: qué número de origen se muestra cuando el
    grupo llama a un número externo. «Por defecto» envía el número de quien llama (si la troncal lo
    permite); las otras opciones envían un número fijo o el número que se marcó. Normalmente se deja
    «Por defecto».
18. **Valor de Identificador Fijo.** El número fijo que se usa con los modos de número fijo del punto
    17. Solo dígitos, con «+» opcional al inicio.

![Grupos de timbrado, parte 2](../img/pbx/ringgroups-02.png)

1. **Grabar llamadas.** Si las llamadas de este grupo se graban siempre, nunca, o si la persona que
   contesta puede grabar a pedido. Si se deniega, tampoco se puede grabar con una tecla.
2. **Destino si no hay respuesta.** A dónde va la llamada si nadie contesta. Lo habitual es un buzón
   de voz o otro grupo.

---

[← Anterior](09-control-de-flujo-de-llamadas-dia-noche.md) · [Inicio](../README.md) · [El PBX: llamadas que entran](00-llamadas-entrantes.md) · [Siguiente →](11-colas.md)
