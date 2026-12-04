<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Lista de bloqueo

**Para qué sirve.** Impide que ciertos números lleguen a la empresa, por ejemplo un número que llama
para molestar o para vender. También puede bloquear las llamadas que llegan con el número oculto.

**Dónde está.** PBX › Configuración PBX › Administración › Lista de bloqueo.

## Paso a paso: bloquear un número molesto

### Paso 1. Escribir el número

![Agregar un número a la lista de bloqueo](../img/pasos/lista-negra-01-numero.png)

1. **Número/CallerID.** Escriba el número tal como aparece en la pantalla del teléfono. En el
   ejemplo, `5551234`.
2. **Descripción.** Escriba el motivo, por ejemplo «Llamadas de prueba molestas».
3. **Enviar.** Púlselo.

### Paso 2. Revisar la lista

![Número bloqueado en la lista](../img/pasos/lista-negra-02-guardado.png)

1. **El número bloqueado.** Aparece en la lista de la derecha con su descripción. Para quitarlo,
   púlselo y use **Eliminar**.

El bloqueo vale desde que pulsa **Enviar**; en la prueba no hizo falta **Aplicar cambios**.

> **Cómo comprobar que funciona.** Cuando llama un número bloqueado, la central contesta, pone un
> mensaje de «número fuera de servicio» y cuelga; la llamada no llega a ninguna extensión. En la
> central de prueba, una llamada del `5551234` recibió ese mensaje y una del `5559999` siguió su
> camino normal (el aviso de fuera de horario).

> **Ojo.** La lista solo revisa las llamadas que **entran** por las líneas. No impide que una
> extensión marque ese número.

## Las opciones de la pantalla

![Lista de bloqueo, parte 1](../img/pbx/blacklist-01.png)

1. **Bloquear Caller ID Desconocidos.** Si se marca, también se bloquean las llamadas con número oculto
   o desconocido. Cuidado: algunos clientes legítimos llaman con número oculto.
2. **Número/CallerID.** El número que se quiere bloquear.
3. **Descripción.** Una nota para recordar por qué se bloqueó.

---

[← Anterior](15-idiomas.md) · [Inicio](../README.md) · [El PBX: llamadas que entran](00-llamadas-entrantes.md) · [Siguiente →](17-fuentes-de-identificador-de-llamante.md)
