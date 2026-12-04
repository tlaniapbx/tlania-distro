<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Idiomas

**Para qué sirve.** Cambia el idioma de los mensajes del sistema para una llamada. Por ejemplo, en un
hotel, la opción «For English press 2» envía la llamada a un paso de idioma inglés y luego al menú en
inglés.

**Dónde está.** PBX › Configuración PBX › Aplicaciones › Idiomas.

## Paso a paso: menú en inglés

1. Pulse **Añadir**. En **Descripción** escriba «Inglés».
2. En **Código de idioma** escriba `en`.
3. En **Destino** elija el IVR en inglés.
4. Pulse **Enviar** y **Aplicar cambios**. En el IVR principal, ponga una opción con destino
   **Idiomas** › «Inglés».

## Las opciones de la pantalla

![Idiomas, parte 1](../img/pbx/languages-01.png)

1. **Descripción.** Un nombre para este cambio de idioma, por ejemplo «IVR principal en francés».
2. **Código de idioma.** El código corto del idioma, por ejemplo `fr` para francés o `de` para alemán.
   Los mensajes de ese idioma deben estar instalados en la central.
3. **Destino.** A dónde va la llamada después de cambiar el idioma.

---

[← Anterior](14-rutas-dinamicas.md) · [Inicio](../README.md) · [El PBX: llamadas que entran](00-llamadas-entrantes.md) · [Siguiente →](16-lista-de-bloqueo.md)
