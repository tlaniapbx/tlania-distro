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

1. Abra **Intercom y Voceo** y elija agregar un grupo nuevo.
2. En **Extensión de Voceo** escriba un número libre, por ejemplo `450`.
3. En **Descripción del Grupo** escriba «Bodega».
4. En **Lista de Dispositivos**, pase los teléfonos de la bodega de **No Seleccionados** a
   **Seleccionados**.
5. Deje **Extensiones Ocupadas** en **Saltear** y **Duplex** en **No**.
6. Pulse **Enviar** y después **Aplicar cambios**.
7. Pruebe: marque `450` desde su teléfono y hable. Su voz debe salir por los teléfonos de la bodega.

> **Importante.** El voceo depende de que los teléfonos acepten contestar solos (auto-respuesta). Si
> un teléfono no reproduce el voceo, pida al técnico que revise ese modelo.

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
