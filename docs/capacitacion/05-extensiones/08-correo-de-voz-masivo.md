<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Correo de voz masivo

**Para qué sirve.** Permite dejar un solo mensaje de voz que llega a los buzones de varias personas a
la vez. Por ejemplo: la gerencia marca el 500 y graba «Mañana la oficina abre a las diez»; el
mensaje aparece en el buzón de todo el personal.

**Dónde está.** PBX › Configuración PBX › Aplicaciones › Correo de Voz Masivo.

## Paso a paso: crear el grupo «Todo el personal»

Entre a **PBX › Configuración PBX › Aplicaciones › Correo de Voz Masivo**.

![Datos del grupo de correo de voz masivo](../img/pasos/masivo-01-datos.png)

1. **Número.** Deje o escriba `500`.
2. **Descripción.** Escriba «Todo el personal».
3. **Lista de buzones de voz.** Pulse en el cuadro y elija los buzones de todo el personal. Si quiere
   que solo la gerencia pueda usarlo, escriba también una **Clave opcional**.
4. **Enviar.** Pulse **Enviar** y después **Aplicar Cambios**.

![Grupo masivo creado](../img/pasos/masivo-02-aplicado.png)

1. **500: Todo el personal.** El grupo ya está en la lista. Para probarlo, marque `500` desde un
   teléfono, escriba la clave si puso una, grabe un mensaje corto y cuelgue: llega a todos los
   buzones de la lista.

## Las opciones de la pantalla

![Correo de voz masivo, parte 1](../img/pbx/vmblast-01.png)

1. **Número.** El número que se marca para dejar un mensaje a todo el grupo, por ejemplo 500.
2. **Descripción.** Un nombre para reconocer el grupo, por ejemplo «Todo el personal».
3. **Etiqueta de Audio.** Lo que se le dice a quien llama para confirmar a qué grupo está dejando el mensaje. **Leer número de grupo** dice el número del grupo.
4. **Clave opcional.** Una clave numérica que se pide antes de dejar el mensaje, para que no cualquiera pueda enviar mensajes a todos. Recomendable si el grupo es grande.
5. **Lista de buzones de voz.** Los buzones de voz que recibirán el mensaje. Haga clic y elija uno o varios.
6. **Grupo predeterminado.** Solo puede haber un grupo predeterminado. Si lo activa, al crear o editar una extensión se puede agregar o quitar de este grupo directamente desde la página de la extensión.

---

[← Anterior](07-buzones-de-voz.md) · [Inicio](../README.md) · [El PBX: extensiones y teléfonos](00-extensiones.md) · [Siguiente →](09-imprimir-extensiones.md)
