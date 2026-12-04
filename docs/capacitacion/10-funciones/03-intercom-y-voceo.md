<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Intercom y voceo

**Para qué sirve.** El voceo (en inglés *paging*) es hablar a la vez por el altavoz de varios
teléfonos, como un altoparlante: «Don Luis, lo buscan en recepción». El intercom es lo mismo, pero
con un solo teléfono. Los teléfonos que reciben el voceo lo reproducen solos, sin que nadie
descuelgue. Ejemplo: la bodega es grande y ruidosa; la recepcionista marca un número y su voz sale
por todos los teléfonos de la bodega.

**Dónde está.** PBX › Configuración PBX › Aplicaciones › Intercom y Voceo.

## Paso a paso: crear un grupo de voceo para la bodega

**Paso 1.** Abra **Intercom y Voceo**: aparece el formulario de un grupo nuevo. Si el panel de la
derecha tapa los campos, pliéguelo con el botón **»**.

![Número, nombre y teléfonos](../img/pasos/voceo-01-grupo.png)

1. **Extensión de Voceo.** Un número libre, por ejemplo `450`. Es el que se marcará para vocear.
2. **Descripción del Grupo.** Escriba «Bodega».
3. **Seleccionados.** Arrastre con el mouse los teléfonos de la bodega desde **No Seleccionados** hasta esta caja. En el ejemplo, 103 y 104.

**Paso 2.** Baje hasta el final del formulario.

![Extensiones ocupadas y dúplex](../img/pasos/voceo-02-opciones.png)

1. **Extensiones Ocupadas.** Deje **Saltear**: no se vocea a quien está en una llamada.
2. **Duplex.** Deje **No**: usted habla y los demás solo escuchan.
3. **Enviar.** Guarda el grupo. Después pulse **Aplicar Cambios** en la barra superior.

**Paso 3.** La pantalla muestra el grupo guardado.

![Grupo creado](../img/pasos/voceo-03-creado.png)

1. **Modificar Grupo de Voceo: Bodega.** El grupo ya existe; desde aquí se cambia o se elimina.
2. **Seleccionados.** Los teléfonos que van a sonar.

**Paso 4.** Pruebe: marque `450` desde su teléfono y hable. Escuchará un aviso corto y su voz saldrá
por los teléfonos de la bodega. Cuelgue para terminar.

> **Importante.** El voceo depende de que los teléfonos acepten contestar solos (auto-respuesta). Si
> un teléfono no reproduce el voceo, pida al técnico que revise ese modelo.

## Cómo comprobar que funciona

Pida a alguien que se quede junto a un teléfono del grupo. Marque el número del grupo y hable: el
teléfono debe contestar solo y su voz debe oírse por el altavoz. En el laboratorio la extensión 105
voceó al grupo 450 y la 103 contestó sola y recibió el audio completo de la 105 durante toda la
llamada.

## Las opciones de la pantalla

![Intercom y voceo, parte 1](../img/pbx/paging-01.png)

1. **Extensión de Voceo.** El número que se marca para hablar a este grupo.
2. **Descripción del Grupo.** Un nombre para reconocer el grupo, por ejemplo «Bodega».
3. **Extensiones Ocupadas.** Qué hacer con los teléfonos que están en una llamada: **Saltear** no
   los vocea (los demás sí); **Forzar** los vocea igual y puede interrumpir su conversación (útil
   para avisos de emergencia); **Susurro** intenta que solo lo escuche el usuario y no la persona con
   quien habla. Lo habitual es **Saltear**.
4. **Duplex.** Normalmente el voceo es de una sola vía: usted habla y los demás escuchan. Con **Sí**,
   todos los teléfonos del grupo pueden hablar y escucharse, como una conferencia instantánea. Lo
   habitual es **No**.
5. **Grupo de Voceo por defecto.** Marca este grupo como el grupo principal de la central (solo puede
   haber uno). Al crear o editar una extensión se puede incluir o quitar del grupo principal desde la
   pantalla de esa extensión. Normalmente se deja en **No**.

---

[← Anterior](02-parqueo-de-llamadas.md) · [Inicio](../README.md) · [El PBX: funciones para el día a día](00-funciones.md) · [Siguiente →](04-conferencias.md)
