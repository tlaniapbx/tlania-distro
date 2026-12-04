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

1. Entre a Correo de Voz Masivo.
2. En **Número** deje o escriba `500`; en **Descripción**, `Todo el personal`.
3. Escriba una **Clave opcional** para que solo la gerencia pueda usarlo.
4. En **Lista de buzones de voz** elija los buzones de todo el personal.
5. Pulse **Enviar** y luego **Aplicar cambios**.
6. Marque 500 desde un teléfono, escriba la clave y grabe un mensaje de prueba.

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
