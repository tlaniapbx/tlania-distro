<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# La PBX: primeros pasos

Antes de crear extensiones o rutas conviene conocer cómo está organizada la pantalla de
**Configuración PBX** y, sobre todo, la regla de oro: **guardar no es aplicar**.

## La regla de oro: Enviar y después Aplicar cambios

En la PBX, cada cambio se hace en dos pasos:

1. **Enviar.** Guarda lo que escribió en el formulario. La central **todavía no lo usa**.
2. **Aplicar cambios.** El botón rojo de la barra superior. Pone en marcha **todo** lo guardado
   desde la última vez. Solo aparece cuando hay algo pendiente.

Así puede preparar varios cambios con calma (por ejemplo, tres extensiones y una ruta) y ponerlos en
marcha todos juntos al final.

> **Importante.** Mientras no pulse **Aplicar cambios**, los teléfonos siguen funcionando con la
> configuración anterior. Si un cambio «no funciona», lo primero es revisar si se aplicó.

## La pantalla de Configuración PBX

**Dónde está.** PBX › Configuración PBX.

![Configuración PBX con una extensión abierta](img/web/04-configuracion-pbx.png)

1. **Aplicar cambios.** Aparece en rojo cuando hay cambios guardados sin aplicar. Púlselo y espere
   el aviso de que terminó.
2. **Menú interno de la PBX.** Seis grupos que reúnen todos los módulos:
   - **Administración**: módulos, códigos de función, listas de bloqueo y otras herramientas de
     administración.
   - **Aplicaciones**: extensiones, IVR, colas, grupos, condiciones horarias, conferencias, parqueo…
   - **Conectividad**: troncales, rutas entrantes y salientes, tarjetas DAHDI.
   - **Informes**: estado de Asterisk, registros e informes.
   - **Configuración**: ajustes generales (SIP, PJSIP, IAX, música en espera, fax, avanzados…).
   - **Otros**: módulos adicionales.

   A la derecha hay un cuadro **Buscar** para encontrar un módulo por su nombre.
3. **Elemento abierto.** El título dice qué está viendo: «Añadir …» si es un formulario nuevo, o
   «Modificar …» si abrió algo que ya existe (aquí, la extensión 101).
4. **Lista de elementos creados.** Todo lo que ya existe en el módulo (aquí, la extensión
   «101: Recepción»). Púlselo para abrirlo. El botón **Añadir** de arriba abre un formulario vacío, y
   el cuadro **Buscar** filtra la lista.

Abajo a la derecha de cada formulario hay una barra con tres botones:

| Botón | Qué hace |
|---|---|
| **Enviar** | Guarda el formulario (recuerde después **Aplicar cambios**). |
| **Eliminar** o **Restaurar** | Elimina el elemento abierto (pide confirmación), o deshace lo escrito y deja los valores con que se abrió la pantalla. |
| **Volver** | Regresa sin guardar. |

> **Consejo.** Junto a cada campo hay un signo **?**. Al pasar el ratón por encima aparece una ayuda
> breve. Esta guía explica todos esos campos con palabras sencillas.

## El estado de la PBX

**Para qué sirve.** Es la portada de Configuración PBX: muestra de un vistazo si la central funciona.
Si alguien dice «no hay línea» o «mi teléfono no suena», este es un buen primer lugar para mirar.

**Dónde está.** PBX › Configuración PBX (es lo primero que se ve al entrar).

![Estado del sistema de la PBX](img/pbx/index-01.png)

1. **Notificaciones de TlaniaPBX.** Avisos del sistema, con fecha (por ejemplo, módulos por
   actualizar o problemas detectados). **Mostrar todas las notificaciones** abre la lista completa.
2. **Estadísticas de TlaniaPBX.** Cuántas llamadas hay en este momento (internas y externas), cuántos
   canales están en uso y, en **Conexiones**, cuántas troncales por Internet están conectadas. Si
   espera tener una troncal y aquí dice 0, la central no puede llamar hacia fuera por ella.
3. **Tiempo encendido.** Desde cuándo funciona el equipo, desde cuándo Asterisk (el motor telefónico)
   y cuándo se aplicaron cambios por última vez (**Última recarga**).
4. **Estadísticas del sistema.** Uso del procesador, de la memoria, de los discos y de la red.
5. **Estado del servidor.** Si **Asterisk** y el **Servidor web** están **OK**. Si Asterisk no dice
   OK, no hay llamadas: avise al técnico.

## Cómo seguir

El orden recomendado para configurar una central nueva es el de los capítulos siguientes:

1. **Extensiones** (capítulo 5): un número para cada teléfono.
2. **Troncales y rutas salientes** (capítulo 7): para poder llamar hacia fuera.
3. **Rutas entrantes**, horarios e IVR (capítulo 6): para recibir llamadas.
4. **Funciones** (capítulo 8): parqueo, conferencias, voceo, grabación.

## Resumen

- **Enviar** guarda; **Aplicar cambios** pone en marcha.
- Todo está en **PBX › Configuración PBX**, ordenado en seis menús internos.
- La lista de la derecha muestra lo creado; **Añadir** crea algo nuevo.
