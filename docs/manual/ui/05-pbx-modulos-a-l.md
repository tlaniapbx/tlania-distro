<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Módulos de la PBX, de la A a la L

Esta parte del manual describe los módulos de **Configuración PBX** cuyo identificador empieza con una letra de la A a la L. Cada módulo se abre dentro del marco de Configuración PBX, desde su menú interno (Administración, Aplicaciones, Conectividad, Informes, Configuración y Otros) o desde el buscador del marco. Las figuras tienen recuadros rojos numerados; el número de cada recuadro corresponde al elemento del mismo número en la lista que sigue a la figura.

**Convenciones de las pantallas.** El panel lateral derecho lista los elementos ya creados, con un botón **Añadir** y un buscador. Los botones **Enviar**, **Restaurar**, **Eliminar** y **Volver** están en la barra de acciones inferior. Tras guardar, aparece **Aplicar cambios** en la barra superior del marco: hasta pulsarlo, la configuración nueva no llega a Asterisk.

## Extensiones

Alta, edición y baja de extensiones (usuario y dispositivo) con su contraseña, buzón y opciones de llamada.

![Extensiones: elementos marcados](../img/ui/pbx-a-l/01-extensions.png)

1. **Título de la página.** Muestra la acción en curso: «Añadir …» cuando el formulario está vacío o «Modificar …» al editar un elemento existente.
2. **Panel lateral de elementos.** Lista los elementos ya creados. Escribir en el cuadro de búsqueda filtra la lista; pulsar un elemento lo abre para modificarlo.
3. **Botón Añadir.** Abre un formulario vacío para crear un elemento nuevo.
4. **Tipo de dispositivo.** En el primer paso se elige el tipo de dispositivo (por ejemplo PJSIP genérico) y se pulsa Enviar para ver el formulario completo.
5. **Botón Enviar.** Guarda el elemento. La configuración no se aplica a Asterisk hasta pulsar «Aplicar configuración» en la barra superior.
6. **Botón Restaurar.** Devuelve los campos del formulario a los valores con que se abrió la página.
7. **Botón Volver.** Regresa a la página anterior sin guardar.

**Cómo se usa.** Para crear un elemento, pulse **Añadir**, llene el formulario y pulse **Enviar**; el elemento aparece en el panel lateral. Para cambiarlo, ábralo desde el panel, modifique los campos y pulse **Enviar**. Para quitarlo, ábralo y pulse **Eliminar**. Los cambios se guardan en la base de datos, pero no se aplican a Asterisk hasta pulsar **Aplicar cambios** en la barra superior del marco.

**Alta de una extensión (dos pasos).** En el primer paso se elige el tipo de dispositivo (PJSIP genérico, WebRTC PJSIP, IAX2, DAHDI, personalizado o ninguno) y se pulsa **Enviar**; en el segundo paso se escribe el número de extensión y el nombre para mostrar, y el sistema propone una contraseña aleatoria. El resto de opciones tiene valores razonables por defecto. Al guardar, la extensión aparece en el panel lateral con su tipo (por ejemplo «pjsip»).

![Modificar una extensión: elementos marcados](../img/ui/pbx-a-l/37-extensions-edit.png)

1. **Título de la página.** Muestra «Modificar extensión» seguido del número de la extensión. El número no se puede cambiar: para otro número hay que crear una extensión nueva.
2. **Nombre para mostrar.** Nombre que aparece como identificador de llamante en las llamadas internas.
3. **Alias de CallerID numérico.** Número que se presenta en lugar del número real de la extensión.
4. **Alias SIP.** Nombre alternativo con el que se puede llamar a la extensión por SIP.
5. **CID saliente.** Número que se presenta en las llamadas que salen por una troncal.
6. **Botón Enviar.** Guarda los cambios de la extensión.
7. **Botón Eliminar.** Elimina la extensión y su buzón, tras pedir confirmación.

## IVR

Menús interactivos de voz con opciones por tecla, anuncio inicial y destinos por opción.

![IVR: elementos marcados](../img/ui/pbx-a-l/02-ivr.png)

1. **Título de la página.** Muestra la acción en curso: «Añadir …» cuando el formulario está vacío o «Modificar …» al editar un elemento existente.
2. **Panel lateral de elementos.** Lista los elementos ya creados. Escribir en el cuadro de búsqueda filtra la lista; pulsar un elemento lo abre para modificarlo.
3. **Botón Añadir.** Abre un formulario vacío para crear un elemento nuevo.
4. **Nombre.** Nombre del IVR.
5. **Descripción.** Texto descriptivo.
6. **Tiempo de espera.** Segundos que se espera una tecla antes de considerar tiempo agotado.
7. **Botón Enviar.** Guarda el elemento. La configuración no se aplica a Asterisk hasta pulsar «Aplicar configuración» en la barra superior.
8. **Botón Restaurar.** Devuelve los campos del formulario a los valores con que se abrió la página.
9. **Botón Volver.** Regresa a la página anterior sin guardar.

**Cómo se usa.** Para crear un elemento, pulse **Añadir**, llene el formulario y pulse **Enviar**; el elemento aparece en el panel lateral. Para cambiarlo, ábralo desde el panel, modifique los campos y pulse **Enviar**. Para quitarlo, ábralo y pulse **Eliminar**. Los cambios se guardan en la base de datos, pero no se aplican a Asterisk hasta pulsar **Aplicar cambios** en la barra superior del marco.

## Rutas entrantes

Decide qué hace la central con cada llamada que entra, según el número marcado (DID) o el identificador de llamante.

![Rutas entrantes: elementos marcados](../img/ui/pbx-a-l/03-did.png)

1. **Título de la página.** Muestra la acción en curso: «Añadir …» cuando el formulario está vacío o «Modificar …» al editar un elemento existente.
2. **Panel lateral de elementos.** Lista los elementos ya creados. Escribir en el cuadro de búsqueda filtra la lista; pulsar un elemento lo abre para modificarlo.
3. **Botón Añadir.** Abre un formulario vacío para crear un elemento nuevo.
4. **Descripción.** Nombre de la ruta.
5. **Número DID.** Número de entrada que activa esta ruta. Vacío significa cualquier número.
6. **Número de identificador de llamante.** Restringe la ruta a un llamante concreto.
7. **Botón Enviar.** Guarda el elemento. La configuración no se aplica a Asterisk hasta pulsar «Aplicar configuración» en la barra superior.
8. **Botón Restaurar.** Devuelve los campos del formulario a los valores con que se abrió la página.
9. **Botón Volver.** Regresa a la página anterior sin guardar.

**Cómo se usa.** Para crear un elemento, pulse **Añadir**, llene el formulario y pulse **Enviar**; el elemento aparece en el panel lateral. Para cambiarlo, ábralo desde el panel, modifique los campos y pulse **Enviar**. Para quitarlo, ábralo y pulse **Eliminar**. Los cambios se guardan en la base de datos, pero no se aplican a Asterisk hasta pulsar **Aplicar cambios** en la barra superior del marco.

## Configuración de hardware DAHDI

Muestra las tarjetas DAHDI detectadas (digitales y analógicas), sus puertos FXO/FXS, y permite recargar el módulo en Asterisk. Antes de escribir configuración pide confirmación en una ventana.

![Configuración de hardware DAHDI: elementos marcados](../img/ui/pbx-a-l/04-dahdi.png)

1. **Pregunta de habilitar escrituras.** Ventana que aparece al abrir el módulo: pregunta si el módulo puede escribir los archivos de configuración de DAHDI.

**Cómo se usa.** Para crear un elemento, pulse **Añadir**, llene el formulario y pulse **Enviar**; el elemento aparece en el panel lateral. Para cambiarlo, ábralo desde el panel, modifique los campos y pulse **Enviar**. Para quitarlo, ábralo y pulse **Eliminar**. Los cambios se guardan en la base de datos, pero no se aplican a Asterisk hasta pulsar **Aplicar cambios** en la barra superior del marco.

> **Nota para instalaciones Tlania.** En Tlania los archivos `chan_dahdi.conf` y `system.conf` los gestiona el servicio `tlania-dahdi`. Si se pulsa **Habilitar** en la ventana de la figura anterior, este módulo los sobrescribirá. Se recomienda pulsar **Deshabilitar** (valor por defecto).

![Hardware DAHDI: elementos marcados](../img/ui/pbx-a-l/04-dahdi-hardware.png)

1. **Hardware detectado.** Tablas de hardware digital y analógico: tarjetas, puertos FXO/FXS y su estado. Con la TDM410 aparece un hardware analógico con sus cuatro puertos.
2. **Recargar módulo.** Recarga el módulo DAHDI en Asterisk para tomar los cambios de hardware.

## DIDs de canales DAHDI

Asigna un número de entrada (DID) a cada canal de las tarjetas DAHDI, para tratarlos como rutas entrantes.

![DIDs de canales DAHDI: elementos marcados](../img/ui/pbx-a-l/05-dahdichandids.png)

1. **Título de la página.** Muestra la acción en curso: «Añadir …» cuando el formulario está vacío o «Modificar …» al editar un elemento existente.
2. **Panel lateral de elementos.** Lista los elementos ya creados. Escribir en el cuadro de búsqueda filtra la lista; pulsar un elemento lo abre para modificarlo.
3. **Botón Añadir.** Abre un formulario vacío para crear un elemento nuevo.
4. **Canal.** Número del canal DAHDI.
5. **Descripción.** Nombre del canal.
6. **DID.** Número de entrada con el que se identifica el canal en las rutas entrantes.
7. **Botón Enviar.** Guarda el elemento. La configuración no se aplica a Asterisk hasta pulsar «Aplicar configuración» en la barra superior.
8. **Botón Restaurar.** Devuelve los campos del formulario a los valores con que se abrió la página.
9. **Botón Volver.** Regresa a la página anterior sin guardar.

**Cómo se usa.** Para crear un elemento, pulse **Añadir**, llene el formulario y pulse **Enviar**; el elemento aparece en el panel lateral. Para cambiarlo, ábralo desde el panel, modifique los campos y pulse **Enviar**. Para quitarlo, ábralo y pulse **Eliminar**. Los cambios se guardan en la base de datos, pero no se aplican a Asterisk hasta pulsar **Aplicar cambios** en la barra superior del marco.

## Anuncios

Reproduce una grabación a quien llama y después continúa hacia otro destino. Sirve para avisos como horarios, promociones o mensajes de bienvenida.

![Anuncios: elementos marcados](../img/ui/pbx-a-l/06-announcement.png)

1. **Título de la página.** Muestra la acción en curso: «Añadir …» cuando el formulario está vacío o «Modificar …» al editar un elemento existente.
2. **Panel lateral de elementos.** Lista los elementos ya creados. Escribir en el cuadro de búsqueda filtra la lista; pulsar un elemento lo abre para modificarlo.
3. **Botón Añadir.** Abre un formulario vacío para crear un elemento nuevo.
4. **Descripción.** Nombre con el que se reconoce el anuncio en las listas de destinos.
5. **Permitir saltar.** Si se elige «Sí», quien llama puede pulsar una tecla para omitir el anuncio.
6. **Regresar al IVR.** Si el anuncio se llamó desde un IVR, regresa a ese menú al terminar en lugar de seguir al destino.
7. **No contestar la llamada.** Reproduce el anuncio sin contestar la llamada, de modo que no se tarifique.
8. **Botón Enviar.** Guarda el elemento. La configuración no se aplica a Asterisk hasta pulsar «Aplicar configuración» en la barra superior.
9. **Botón Restaurar.** Devuelve los campos del formulario a los valores con que se abrió la página.
10. **Botón Volver.** Regresa a la página anterior sin guardar.

**Cómo se usa.** Para crear un elemento, pulse **Añadir**, llene el formulario y pulse **Enviar**; el elemento aparece en el panel lateral. Para cambiarlo, ábralo desde el panel, modifique los campos y pulse **Enviar**. Para quitarlo, ábralo y pulse **Eliminar**. Los cambios se guardan en la base de datos, pero no se aplican a Asterisk hasta pulsar **Aplicar cambios** en la barra superior del marco.

## Lista de bloqueo

Rechaza las llamadas de los números que se agregan a la lista y, de forma opcional, las de llamantes desconocidos.

![Lista de bloqueo: elementos marcados](../img/ui/pbx-a-l/07-blacklist.png)

1. **Título de la página.** Muestra la acción en curso: «Añadir …» cuando el formulario está vacío o «Modificar …» al editar un elemento existente.
2. **Panel lateral de elementos.** Lista los elementos ya creados. Escribir en el cuadro de búsqueda filtra la lista; pulsar un elemento lo abre para modificarlo.
3. **Botón Añadir.** Abre un formulario vacío para crear un elemento nuevo.
4. **Bloquear CallerID desconocidos.** Con «Sí» se rechazan todas las llamadas que llegan sin identificador de llamante.
5. **Número/CallerID.** Número que se desea bloquear. Se compara con el identificador de la llamada entrante.
6. **Descripción.** Nota para recordar por qué se bloqueó el número.
7. **Botón Enviar.** Guarda el elemento. La configuración no se aplica a Asterisk hasta pulsar «Aplicar configuración» en la barra superior.
8. **Botón Restaurar.** Devuelve los campos del formulario a los valores con que se abrió la página.
9. **Botón Volver.** Regresa a la página anterior sin guardar.

**Cómo se usa.** Para crear un elemento, pulse **Añadir**, llene el formulario y pulse **Enviar**; el elemento aparece en el panel lateral. Para cambiarlo, ábralo desde el panel, modifique los campos y pulse **Enviar**. Para quitarlo, ábralo y pulse **Eliminar**. Los cambios se guardan en la base de datos, pero no se aplican a Asterisk hasta pulsar **Aplicar cambios** en la barra superior del marco.

## Jefe Secretaria

Crea grupos en los que las llamadas al jefe pasan primero por una o varias secretarias, con filtrado.

![Jefe Secretaria: elementos marcados](../img/ui/pbx-a-l/08-bosssecretary.png)

1. **Título de la página.** Muestra la acción en curso: «Añadir …» cuando el formulario está vacío o «Modificar …» al editar un elemento existente.
2. **Panel lateral de elementos.** Lista los elementos ya creados. Escribir en el cuadro de búsqueda filtra la lista; pulsar un elemento lo abre para modificarlo.
3. **Botón Añadir.** Abre un formulario vacío para crear un elemento nuevo.
4. **Etiqueta del grupo.** Nombre que identifica al grupo jefe-secretaria.
5. **Jefes.** Extensiones que actúan como jefes del grupo.
6. **Secretarias.** Extensiones que reciben primero las llamadas dirigidas al jefe.
7. **Jefes superiores.** Extensiones que pueden saltarse el filtro de la secretaria.
8. **Botón Enviar.** Guarda el elemento. La configuración no se aplica a Asterisk hasta pulsar «Aplicar configuración» en la barra superior.
9. **Botón Restaurar.** Devuelve los campos del formulario a los valores con que se abrió la página.
10. **Botón Volver.** Regresa a la página anterior sin guardar.

## Devolución de llamada

La central llama al número indicado y conecta a esa persona con el destino elegido.

![Devolución de llamada: elementos marcados](../img/ui/pbx-a-l/09-callback.png)

1. **Título de la página.** Muestra la acción en curso: «Añadir …» cuando el formulario está vacío o «Modificar …» al editar un elemento existente.
2. **Panel lateral de elementos.** Lista los elementos ya creados. Escribir en el cuadro de búsqueda filtra la lista; pulsar un elemento lo abre para modificarlo.
3. **Botón Añadir.** Abre un formulario vacío para crear un elemento nuevo.
4. **Descripción.** Nombre de la devolución de llamada.
5. **Número al que devolver la llamada.** Número al que la central marca. Si se deja vacío se usa el identificador de quien llamó.
6. **Retardo.** Segundos que espera la central antes de devolver la llamada.
7. **Botón Enviar.** Guarda el elemento. La configuración no se aplica a Asterisk hasta pulsar «Aplicar configuración» en la barra superior.
8. **Botón Restaurar.** Devuelve los campos del formulario a los valores con que se abrió la página.
9. **Botón Volver.** Regresa a la página anterior sin guardar.

**Cómo se usa.** Para crear un elemento, pulse **Añadir**, llene el formulario y pulse **Enviar**; el elemento aparece en el panel lateral. Para cambiarlo, ábralo desde el panel, modifique los campos y pulse **Enviar**. Para quitarlo, ábralo y pulse **Eliminar**. Los cambios se guardan en la base de datos, pero no se aplican a Asterisk hasta pulsar **Aplicar cambios** en la barra superior del marco.

## Grabación de llamadas

Define reglas de grabación de llamadas por extensión, cola o ruta.

![Grabación de llamadas: elementos marcados](../img/ui/pbx-a-l/10-callrecording.png)

1. **Título de la página.** Muestra la acción en curso: «Añadir …» cuando el formulario está vacío o «Modificar …» al editar un elemento existente.
2. **Panel lateral de elementos.** Lista los elementos ya creados. Escribir en el cuadro de búsqueda filtra la lista; pulsar un elemento lo abre para modificarlo.
3. **Botón Añadir.** Abre un formulario vacío para crear un elemento nuevo.
4. **Descripción.** Nombre de la regla de grabación.
5. **Botón Enviar.** Guarda el elemento. La configuración no se aplica a Asterisk hasta pulsar «Aplicar configuración» en la barra superior.
6. **Botón Restaurar.** Devuelve los campos del formulario a los valores con que se abrió la página.
7. **Botón Volver.** Regresa a la página anterior sin guardar.

**Cómo se usa.** Para crear un elemento, pulse **Añadir**, llene el formulario y pulse **Enviar**; el elemento aparece en el panel lateral. Para cambiarlo, ábralo desde el panel, modifique los campos y pulse **Enviar**. Para quitarlo, ábralo y pulse **Eliminar**. Los cambios se guardan en la base de datos, pero no se aplican a Asterisk hasta pulsar **Aplicar cambios** en la barra superior del marco.

## Fuentes de CallerID

Consulta el nombre de quien llama a partir de su número, en bases propias o servicios externos.

![Fuentes de CallerID: elementos marcados](../img/ui/pbx-a-l/11-cidlookup.png)

1. **Título de la página.** Muestra la acción en curso: «Añadir …» cuando el formulario está vacío o «Modificar …» al editar un elemento existente.
2. **Panel lateral de elementos.** Lista los elementos ya creados. Escribir en el cuadro de búsqueda filtra la lista; pulsar un elemento lo abre para modificarlo.
3. **Botón Añadir.** Abre un formulario vacío para crear un elemento nuevo.
4. **Descripción de la fuente.** Nombre de la fuente de consulta.
5. **Guardar en caché.** Con «Sí», los nombres encontrados se guardan para no repetir la consulta.
6. **Botón Enviar.** Guarda el elemento. La configuración no se aplica a Asterisk hasta pulsar «Aplicar configuración» en la barra superior.
7. **Botón Restaurar.** Devuelve los campos del formulario a los valores con que se abrió la página.
8. **Botón Volver.** Regresa a la página anterior sin guardar.

**Cómo se usa.** Para crear un elemento, pulse **Añadir**, llene el formulario y pulse **Enviar**; el elemento aparece en el panel lateral. Para cambiarlo, ábralo desde el panel, modifique los campos y pulse **Enviar**. Para quitarlo, ábralo y pulse **Eliminar**. Los cambios se guardan en la base de datos, pero no se aplican a Asterisk hasta pulsar **Aplicar cambios** en la barra superior del marco.

## Conferencias

Crea salas de conferencia con PIN de usuario y de administrador y opciones de moderación.

![Conferencias: elementos marcados](../img/ui/pbx-a-l/12-conferences.png)

1. **Título de la página.** Muestra la acción en curso: «Añadir …» cuando el formulario está vacío o «Modificar …» al editar un elemento existente.
2. **Panel lateral de elementos.** Lista los elementos ya creados. Escribir en el cuadro de búsqueda filtra la lista; pulsar un elemento lo abre para modificarlo.
3. **Botón Añadir.** Abre un formulario vacío para crear un elemento nuevo.
4. **Número de conferencia.** Extensión que se marca para entrar a la sala.
5. **Nombre de la conferencia.** Nombre de la sala.
6. **PIN de usuario.** Clave que piden los participantes para entrar. Vacío significa sin clave.
7. **PIN de administración.** Clave del moderador.
8. **Botón Enviar.** Guarda el elemento. La configuración no se aplica a Asterisk hasta pulsar «Aplicar configuración» en la barra superior.
9. **Botón Restaurar.** Devuelve los campos del formulario a los valores con que se abrió la página.
10. **Botón Volver.** Regresa a la página anterior sin guardar.

**Cómo se usa.** Para crear un elemento, pulse **Añadir**, llene el formulario y pulse **Enviar**; el elemento aparece en el panel lateral. Para cambiarlo, ábralo desde el panel, modifique los campos y pulse **Enviar**. Para quitarlo, ábralo y pulse **Eliminar**. Los cambios se guardan en la base de datos, pero no se aplican a Asterisk hasta pulsar **Aplicar cambios** en la barra superior del marco.

## Clases de servicio (contextos)

Restringe qué rutas y destinos puede usar cada grupo de extensiones.

![Clases de servicio (contextos): elementos marcados](../img/ui/pbx-a-l/13-customcontexts.png)

1. **Título de la página.** Muestra la acción en curso: «Añadir …» cuando el formulario está vacío o «Modificar …» al editar un elemento existente.
2. **Panel lateral de elementos.** Lista los elementos ya creados. Escribir en el cuadro de búsqueda filtra la lista; pulsar un elemento lo abre para modificarlo.
3. **Botón Añadir.** Abre un formulario vacío para crear un elemento nuevo.
4. **Clase.** Identificador de la clase de servicio.
5. **Descripción.** Texto que explica para qué sirve la clase.
6. **Botón Enviar.** Guarda el elemento. La configuración no se aplica a Asterisk hasta pulsar «Aplicar configuración» en la barra superior.
7. **Botón Restaurar.** Devuelve los campos del formulario a los valores con que se abrió la página.
8. **Botón Volver.** Regresa a la página anterior sin guardar.

## Administrar clases de servicio

Crea y edita las clases de servicio que después se asignan a las extensiones.

![Administrar clases de servicio: elementos marcados](../img/ui/pbx-a-l/14-customcontextsadmin.png)

1. **Título de la página.** Muestra la acción en curso: «Añadir …» cuando el formulario está vacío o «Modificar …» al editar un elemento existente.
2. **Panel lateral de elementos.** Lista los elementos ya creados. Escribir en el cuadro de búsqueda filtra la lista; pulsar un elemento lo abre para modificarlo.
3. **Botón Añadir.** Abre un formulario vacío para crear un elemento nuevo.
4. **Clase.** Identificador de la clase de servicio.
5. **Descripción.** Texto que explica para qué sirve la clase.
6. **Botón Enviar.** Guarda el elemento. La configuración no se aplica a Asterisk hasta pulsar «Aplicar configuración» en la barra superior.
7. **Botón Restaurar.** Devuelve los campos del formulario a los valores con que se abrió la página.
8. **Botón Volver.** Regresa a la página anterior sin guardar.

**Cómo se usa.** Para crear un elemento, pulse **Añadir**, llene el formulario y pulse **Enviar**; el elemento aparece en el panel lateral. Para cambiarlo, ábralo desde el panel, modifique los campos y pulse **Enviar**. Para quitarlo, ábralo y pulse **Eliminar**. Los cambios se guardan en la base de datos, pero no se aplican a Asterisk hasta pulsar **Aplicar cambios** en la barra superior del marco.

## Destinos personalizados

Registra un destino del plan de marcado escrito a mano para poder elegirlo en cualquier módulo.

![Destinos personalizados: elementos marcados](../img/ui/pbx-a-l/15-customdests.png)

1. **Título de la página.** Muestra la acción en curso: «Añadir …» cuando el formulario está vacío o «Modificar …» al editar un elemento existente.
2. **Panel lateral de elementos.** Lista los elementos ya creados. Escribir en el cuadro de búsqueda filtra la lista; pulsar un elemento lo abre para modificarlo.
3. **Botón Añadir.** Abre un formulario vacío para crear un elemento nuevo.
4. **Destino personalizado.** Contexto y extensión del plan de marcado en formato contexto,extensión,prioridad.
5. **Descripción.** Nombre con el que aparece el destino en las listas.
6. **Notas.** Notas libres.
7. **Botón Enviar.** Guarda el elemento. La configuración no se aplica a Asterisk hasta pulsar «Aplicar configuración» en la barra superior.
8. **Botón Restaurar.** Devuelve los campos del formulario a los valores con que se abrió la página.
9. **Botón Volver.** Regresa a la página anterior sin guardar.

**Cómo se usa.** Para crear un elemento, pulse **Añadir**, llene el formulario y pulse **Enviar**; el elemento aparece en el panel lateral. Para cambiarlo, ábralo desde el panel, modifique los campos y pulse **Enviar**. Para quitarlo, ábralo y pulse **Eliminar**. Los cambios se guardan en la base de datos, pero no se aplican a Asterisk hasta pulsar **Aplicar cambios** en la barra superior del marco.

## Extensiones personalizadas

Registra extensiones del plan de marcado que apuntan a un dispositivo o a un destino especial.

![Extensiones personalizadas: elementos marcados](../img/ui/pbx-a-l/16-customextens.png)

1. **Título de la página.** Muestra la acción en curso: «Añadir …» cuando el formulario está vacío o «Modificar …» al editar un elemento existente.
2. **Panel lateral de elementos.** Lista los elementos ya creados. Escribir en el cuadro de búsqueda filtra la lista; pulsar un elemento lo abre para modificarlo.
3. **Botón Añadir.** Abre un formulario vacío para crear un elemento nuevo.
4. **Extensión personalizada.** Número que se marcará para llegar al destino.
5. **Descripción.** Nombre con el que aparece en las listas.
6. **Notas.** Notas libres.
7. **Botón Enviar.** Guarda el elemento. La configuración no se aplica a Asterisk hasta pulsar «Aplicar configuración» en la barra superior.
8. **Botón Restaurar.** Devuelve los campos del formulario a los valores con que se abrió la página.
9. **Botón Volver.** Regresa a la página anterior sin guardar.

**Cómo se usa.** Para crear un elemento, pulse **Añadir**, llene el formulario y pulse **Enviar**; el elemento aparece en el panel lateral. Para cambiarlo, ábralo desde el panel, modifique los campos y pulse **Enviar**. Para quitarlo, ábralo y pulse **Eliminar**. Los cambios se guardan en la base de datos, pero no se aplican a Asterisk hasta pulsar **Aplicar cambios** en la barra superior del marco.

## Base de datos de clientes

Almacena datos de clientes (nombre, dirección, cuentas SIP y números DID) asociados a la central.

![Base de datos de clientes: elementos marcados](../img/ui/pbx-a-l/17-customerdb.png)

1. **Título de la página.** Muestra la acción en curso: «Añadir …» cuando el formulario está vacío o «Modificar …» al editar un elemento existente.
2. **Nombre.** Nombre del cliente.
3. **Dirección.** Dirección del cliente.
4. **Ciudad.** Ciudad del cliente.
5. **Número DID.** Número de entrada asignado al cliente.

## Control de flujo de llamadas

Interruptor manual día/noche que se activa con un código de función desde un teléfono.

![Control de flujo de llamadas: elementos marcados](../img/ui/pbx-a-l/18-daynight.png)

1. **Título de la página.** Muestra la acción en curso: «Añadir …» cuando el formulario está vacío o «Modificar …» al editar un elemento existente.
2. **Panel lateral de elementos.** Lista los elementos ya creados. Escribir en el cuadro de búsqueda filtra la lista; pulsar un elemento lo abre para modificarlo.
3. **Botón Añadir.** Abre un formulario vacío para crear un elemento nuevo.
4. **Descripción.** Nombre del interruptor.
5. **Contraseña opcional.** Clave que se pide para cambiar el modo desde el teléfono.
6. **Botón Enviar.** Guarda el elemento. La configuración no se aplica a Asterisk hasta pulsar «Aplicar configuración» en la barra superior.
7. **Botón Restaurar.** Devuelve los campos del formulario a los valores con que se abrió la página.
8. **Botón Volver.** Regresa a la página anterior sin guardar.

**Cómo se usa.** Para crear un elemento, pulse **Añadir**, llene el formulario y pulse **Enviar**; el elemento aparece en el panel lateral. Para cambiarlo, ábralo desde el panel, modifique los campos y pulse **Enviar**. Para quitarlo, ábralo y pulse **Eliminar**. Los cambios se guardan en la base de datos, pero no se aplican a Asterisk hasta pulsar **Aplicar cambios** en la barra superior del marco.

## Inyección de dialplan

Ejecuta código de plan de marcado propio como destino. Úsese con cuidado: lo escrito se ejecuta tal cual.

![Inyección de dialplan: elementos marcados](../img/ui/pbx-a-l/19-dialplaninjection.png)

1. **Título de la página.** Muestra la acción en curso: «Añadir …» cuando el formulario está vacío o «Modificar …» al editar un elemento existente.
2. **Panel lateral de elementos.** Lista los elementos ya creados. Escribir en el cuadro de búsqueda filtra la lista; pulsar un elemento lo abre para modificarlo.
3. **Botón Añadir.** Abre un formulario vacío para crear un elemento nuevo.
4. **Descripción.** Nombre de la inyección.
5. **Extensión.** Extensión que activa el código.
6. **Botón Enviar.** Guarda el elemento. La configuración no se aplica a Asterisk hasta pulsar «Aplicar configuración» en la barra superior.
7. **Botón Restaurar.** Devuelve los campos del formulario a los valores con que se abrió la página.
8. **Botón Volver.** Regresa a la página anterior sin guardar.

**Cómo se usa.** Para crear un elemento, pulse **Añadir**, llene el formulario y pulse **Enviar**; el elemento aparece en el panel lateral. Para cambiarlo, ábralo desde el panel, modifique los campos y pulse **Enviar**. Para quitarlo, ábralo y pulse **Eliminar**. Los cambios se guardan en la base de datos, pero no se aplican a Asterisk hasta pulsar **Aplicar cambios** en la barra superior del marco.

## Directorio

Directorio telefónico por nombre: quien llama deletrea un nombre y la central le da la extensión.

![Directorio: elementos marcados](../img/ui/pbx-a-l/20-directory.png)

1. **Título de la página.** Muestra la acción en curso: «Añadir …» cuando el formulario está vacío o «Modificar …» al editar un elemento existente.
2. **Panel lateral de elementos.** Lista los elementos ya creados. Escribir en el cuadro de búsqueda filtra la lista; pulsar un elemento lo abre para modificarlo.
3. **Botón Añadir.** Abre un formulario vacío para crear un elemento nuevo.
4. **Nombre.** Nombre del directorio.
5. **Descripción.** Texto descriptivo.
6. **Prefijo de CallerID.** Texto que se antepone al identificador de llamante.
7. **Botón Enviar.** Guarda el elemento. La configuración no se aplica a Asterisk hasta pulsar «Aplicar configuración» en la barra superior.
8. **Botón Restaurar.** Devuelve los campos del formulario a los valores con que se abrió la página.
9. **Botón Volver.** Regresa a la página anterior sin guardar.

**Cómo se usa.** Para crear un elemento, pulse **Añadir**, llene el formulario y pulse **Enviar**; el elemento aparece en el panel lateral. Para cambiarlo, ábralo desde el panel, modifique los campos y pulse **Enviar**. Para quitarlo, ábralo y pulse **Eliminar**. Los cambios se guardan en la base de datos, pero no se aplican a Asterisk hasta pulsar **Aplicar cambios** en la barra superior del marco.

## DISA

Acceso directo al sistema: permite marcar una llamada saliente desde fuera tras escribir una clave.

![DISA: elementos marcados](../img/ui/pbx-a-l/21-disa.png)

1. **Título de la página.** Muestra la acción en curso: «Añadir …» cuando el formulario está vacío o «Modificar …» al editar un elemento existente.
2. **Panel lateral de elementos.** Lista los elementos ya creados. Escribir en el cuadro de búsqueda filtra la lista; pulsar un elemento lo abre para modificarlo.
3. **Botón Añadir.** Abre un formulario vacío para crear un elemento nuevo.
4. **Nombre de DISA.** Nombre del acceso.
5. **PIN.** Clave que se pide a quien llama.
6. **Tiempo de espera para la respuesta.** Segundos que se espera la primera marcación.
7. **Tiempo de espera entre dígitos.** Segundos que se espera entre un dígito y el siguiente.
8. **Botón Enviar.** Guarda el elemento. La configuración no se aplica a Asterisk hasta pulsar «Aplicar configuración» en la barra superior.
9. **Botón Restaurar.** Devuelve los campos del formulario a los valores con que se abrió la página.
10. **Botón Volver.** Regresa a la página anterior sin guardar.

**Cómo se usa.** Para crear un elemento, pulse **Añadir**, llene el formulario y pulse **Enviar**; el elemento aparece en el panel lateral. Para cambiarlo, ábralo desde el panel, modifique los campos y pulse **Enviar**. Para quitarlo, ábralo y pulse **Eliminar**. Los cambios se guardan en la base de datos, pero no se aplican a Asterisk hasta pulsar **Aplicar cambios** en la barra superior del marco.

## Búsqueda DUNDi

Consulta un número en la red de directorios distribuidos DUNDi.

![Búsqueda DUNDi: elementos marcados](../img/ui/pbx-a-l/22-dundicheck.png)

1. **Título de la página.** Búsqueda DUNDi.
2. **Número a buscar.** Número que se desea consultar.
3. **Botón Buscar.** Lanza la consulta.

**Cómo se usa.** Para crear un elemento, pulse **Añadir**, llene el formulario y pulse **Enviar**; el elemento aparece en el panel lateral. Para cambiarlo, ábralo desde el panel, modifique los campos y pulse **Enviar**. Para quitarlo, ábralo y pulse **Eliminar**. Los cambios se guardan en la base de datos, pero no se aplican a Asterisk hasta pulsar **Aplicar cambios** en la barra superior del marco.

## Funcionalidades dinámicas

Activa o desactiva funciones que se disparan con una secuencia de teclas durante la llamada.

![Funcionalidades dinámicas: elementos marcados](../img/ui/pbx-a-l/23-dynamicfeatures.png)

1. **Título de la página.** Muestra la acción en curso: «Añadir …» cuando el formulario está vacío o «Modificar …» al editar un elemento existente.
2. **Panel lateral de elementos.** Lista los elementos ya creados. Escribir en el cuadro de búsqueda filtra la lista; pulsar un elemento lo abre para modificarlo.
3. **Botón Añadir.** Abre un formulario vacío para crear un elemento nuevo.
4. **Nombre.** Nombre de la función.
5. **DTMF.** Secuencia de teclas que activa la función.
6. **Aplicación.** Aplicación de Asterisk que se ejecuta.
7. **Argumentos.** Argumentos de la aplicación.
8. **Botón Enviar.** Guarda el elemento. La configuración no se aplica a Asterisk hasta pulsar «Aplicar configuración» en la barra superior.
9. **Botón Restaurar.** Devuelve los campos del formulario a los valores con que se abrió la página.
10. **Botón Volver.** Regresa a la página anterior sin guardar.

**Cómo se usa.** Para crear un elemento, pulse **Añadir**, llene el formulario y pulse **Enviar**; el elemento aparece en el panel lateral. Para cambiarlo, ábralo desde el panel, modifique los campos y pulse **Enviar**. Para quitarlo, ábralo y pulse **Eliminar**. Los cambios se guardan en la base de datos, pero no se aplican a Asterisk hasta pulsar **Aplicar cambios** en la barra superior del marco.

## Rutas dinámicas

Decide el destino según una consulta o una entrada de quien llama.

![Rutas dinámicas: elementos marcados](../img/ui/pbx-a-l/24-dynroute.png)

1. **Título de la página.** Muestra la acción en curso: «Añadir …» cuando el formulario está vacío o «Modificar …» al editar un elemento existente.
2. **Panel lateral de elementos.** Lista los elementos ya creados. Escribir en el cuadro de búsqueda filtra la lista; pulsar un elemento lo abre para modificarlo.
3. **Botón Añadir.** Abre un formulario vacío para crear un elemento nuevo.
4. **Nombre.** Nombre de la ruta dinámica.
5. **Tiempo a esperar.** Segundos que se espera la entrada.
6. **Variable de entrada.** Variable del canal con el valor que se evalúa.
7. **Botón Enviar.** Guarda el elemento. La configuración no se aplica a Asterisk hasta pulsar «Aplicar configuración» en la barra superior.
8. **Botón Restaurar.** Devuelve los campos del formulario a los valores con que se abrió la página.
9. **Botón Volver.** Regresa a la página anterior sin guardar.

## Opciones de fax

Opciones globales de detección y recepción de fax.

![Opciones de fax: elementos marcados](../img/ui/pbx-a-l/25-fax.png)

1. **Título de la página.** Opciones de fax.
2. **Encabezado de fax.** Texto del encabezado de los faxes enviados.
3. **Identificador de estación.** Identificador local que se anuncia al otro extremo.
4. **Modo de corrección de errores.** Activa el modo de corrección de errores (ECM).
5. **Botón Enviar.** Guarda las opciones.

## Códigos de función

Lista los códigos de marcación con asterisco (por ejemplo *30 para bloquear un número) agrupados por módulo, y permite cambiar el código o desactivarlo.

![Códigos de función: elementos marcados](../img/ui/pbx-a-l/26-featurecodeadmin.png)

1. **Título de la página.** Códigos de función de todos los módulos instalados.
2. **Código de función.** Combinación de teclas que se marca en el teléfono. Se puede cambiar a otro valor libre.
3. **Usar por defecto.** Con el interruptor activo se usa el código original del módulo y se ignora el campo de texto.
4. **Botón Enviar.** Guarda los cambios de todos los códigos.
5. **Botón Volver.** Regresa a la página anterior sin guardar.

**Cómo se usa.** Para crear un elemento, pulse **Añadir**, llene el formulario y pulse **Enviar**; el elemento aparece en el panel lateral. Para cambiarlo, ábralo desde el panel, modifique los campos y pulse **Enviar**. Para quitarlo, ábralo y pulse **Eliminar**. Los cambios se guardan en la base de datos, pero no se aplican a Asterisk hasta pulsar **Aplicar cambios** en la barra superior del marco.

## Sígueme

Redirige las llamadas de una extensión a una lista de números. Se configura dentro de cada extensión; esta página sin extensión elegida no muestra formulario.

![Sígueme: elementos marcados](../img/ui/pbx-a-l/27-findmefollow.png)

1. **Título de la página.** Sígueme. Se edita desde la extensión correspondiente.

## Configuración IAX

Opciones globales del canal IAX2: códecs, jitter buffer, puertos y campos personalizados.

![Configuración IAX: elementos marcados](../img/ui/pbx-a-l/28-iaxsettings.png)

1. **Título de la página.** Configuración IAX.
2. **Botón Enviar.** Guarda la configuración.

## Estado del sistema de TlaniaPBX

Panel de inicio de la PBX: notificaciones, estadísticas de llamadas y de recursos del sistema.

![Estado del sistema de TlaniaPBX: elementos marcados](../img/ui/pbx-a-l/29-index.png)

1. **Título de la página.** Estado del sistema de TlaniaPBX.
2. **Notificaciones.** Avisos de la central (conflictos, correo de actualizaciones, errores). Se pueden descartar con los iconos de la derecha.
3. **Estadísticas de la PBX.** Llamadas activas, internas y externas, canales activos y troncales en línea.
4. **Estadísticas del sistema.** Carga del procesador, memoria y uso de los discos.

**Cómo se usa.** Para crear un elemento, pulse **Añadir**, llene el formulario y pulse **Enviar**; el elemento aparece en el panel lateral. Para cambiarlo, ábralo desde el panel, modifique los campos y pulse **Enviar**. Para quitarlo, ábralo y pulse **Eliminar**. Los cambios se guardan en la base de datos, pero no se aplican a Asterisk hasta pulsar **Aplicar cambios** en la barra superior del marco.

## Inventario

Inventario de equipos asociados a la central: personas, ubicación, extensión, dirección MAC y número de serie.

![Inventario: elementos marcados](../img/ui/pbx-a-l/30-inventorydb.png)

1. **Título de la página.** Muestra la acción en curso: «Añadir …» cuando el formulario está vacío o «Modificar …» al editar un elemento existente.
2. **N.º de empleado.** Número de empleado.
3. **Nombre del empleado.** Nombre del empleado.
4. **N.º de extensión.** Extensión asignada.

## Idiomas

Cambia el idioma de los mensajes del sistema en un punto de la ruta de la llamada.

![Idiomas: elementos marcados](../img/ui/pbx-a-l/31-languages.png)

1. **Título de la página.** Muestra la acción en curso: «Añadir …» cuando el formulario está vacío o «Modificar …» al editar un elemento existente.
2. **Panel lateral de elementos.** Lista los elementos ya creados. Escribir en el cuadro de búsqueda filtra la lista; pulsar un elemento lo abre para modificarlo.
3. **Botón Añadir.** Abre un formulario vacío para crear un elemento nuevo.
4. **Descripción.** Nombre del cambio de idioma.
5. **Código de idioma.** Código del idioma, por ejemplo es o en.
6. **Botón Enviar.** Guarda el elemento. La configuración no se aplica a Asterisk hasta pulsar «Aplicar configuración» en la barra superior.
7. **Botón Restaurar.** Devuelve los campos del formulario a los valores con que se abrió la página.
8. **Botón Volver.** Regresa a la página anterior sin guardar.

**Cómo se usa.** Para crear un elemento, pulse **Añadir**, llene el formulario y pulse **Enviar**; el elemento aparece en el panel lateral. Para cambiarlo, ábralo desde el panel, modifique los campos y pulse **Enviar**. Para quitarlo, ábralo y pulse **Eliminar**. Los cambios se guardan en la base de datos, pero no se aplican a Asterisk hasta pulsar **Aplicar cambios** en la barra superior del marco.

## Archivos de registro de Asterisk

Muestra las últimas líneas de un registro de Asterisk elegido.

![Archivos de registro de Asterisk: elementos marcados](../img/ui/pbx-a-l/32-logfiles.png)

1. **Título de la página.** Archivos de registro de Asterisk.
2. **Archivo de registro.** Registro que se desea ver (por ejemplo full o messages).
3. **Número de líneas.** Cantidad de líneas finales que se muestran.
4. **Botón Mostrar.** Muestra debajo las últimas líneas del archivo elegido.

**Cómo se usa.** Para crear un elemento, pulse **Añadir**, llene el formulario y pulse **Enviar**; el elemento aparece en el panel lateral. Para cambiarlo, ábralo desde el panel, modifique los campos y pulse **Enviar**. Para quitarlo, ábralo y pulse **Eliminar**. Los cambios se guardan en la base de datos, pero no se aplican a Asterisk hasta pulsar **Aplicar cambios** en la barra superior del marco.

## Configuración de archivos de registro

Define los archivos de registro de Asterisk: formato de fecha, rotación y qué niveles se escriben en cada uno.

![Configuración de archivos de registro: elementos marcados](../img/ui/pbx-a-l/33-logfiles-settings.png)

1. **Título de la página.** Configuración de registro de Asterisk.
2. **Formato de fecha.** Formato de fecha de cada línea del registro.
3. **Botón Enviar.** Guarda la configuración.

## Configuración de extensiones

Resumen por extensión del estado de Sígueme, no molestar, llamada en espera y desvíos. Con la central recién instalada no hay extensiones y la página solo muestra el título.

![Configuración de extensiones: elementos marcados](../img/ui/pbx-a-l/34-extensionsettings.png)

1. **Título de la página.** Configuración de extensiones de TlaniaPBX. La tabla aparece al crear extensiones.

> Con la central recién instalada, sin extensiones, esta página solo muestra el título (ver PBA-002). La figura siguiente muestra la tabla con una extensión creada.

![Configuración de extensiones con datos: elementos marcados](../img/ui/pbx-a-l/38-extensionsettings-con-extensiones.png)

1. **Título de la página.** Configuración de extensiones de TlaniaPBX.
2. **Tabla por extensión.** Una fila por extensión con el estado de buzón (VmX), Sígueme y estados de llamada (espera, no molestar y desvíos).

## Información sobre Asterisk

Muestra la versión de Asterisk, el resumen de canales y los módulos cargados.

![Información sobre Asterisk: elementos marcados](../img/ui/pbx-a-l/35-asteriskinfo.png)

1. **Título de la página.** Versión de Asterisk y resumen.
2. **Botón Actualizar.** Vuelve a consultar a Asterisk.

**Cómo se usa.** Para crear un elemento, pulse **Añadir**, llene el formulario y pulse **Enviar**; el elemento aparece en el panel lateral. Para cambiarlo, ábralo desde el panel, modifique los campos y pulse **Enviar**. Para quitarlo, ábralo y pulse **Eliminar**. Los cambios se guardan en la base de datos, pero no se aplican a Asterisk hasta pulsar **Aplicar cambios** en la barra superior del marco.

## Configuración avanzada

Opciones globales de la PBX con buscador. Cada opción lleva una explicación y un botón que guarda el valor al cambiarlo.

![Configuración avanzada: elementos marcados](../img/ui/pbx-a-l/36-advancedsettings.png)

1. **Título de la página.** Configuración avanzada de TlaniaPBX.
2. **Buscador.** Filtra la lista de opciones escribiendo parte del nombre.
3. **Una opción.** Cada fila es una opción: nombre, ayuda (?) y control (Verdadero/Falso o campo de texto). Un cambio exige pulsar el icono que aparece a la derecha del valor.
4. **Opciones de sólo lectura.** Las opciones de sólo lectura son las más delicadas; solo se pueden modificar activando «Anular configuraciones de sólo lectura».

**Cómo se usa.** Para crear un elemento, pulse **Añadir**, llene el formulario y pulse **Enviar**; el elemento aparece en el panel lateral. Para cambiarlo, ábralo desde el panel, modifique los campos y pulse **Enviar**. Para quitarlo, ábralo y pulse **Eliminar**. Los cambios se guardan en la base de datos, pero no se aplican a Asterisk hasta pulsar **Aplicar cambios** en la barra superior del marco.

