<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Fuentes de identificador de llamante

**Para qué sirve.** Permite que el teléfono muestre el nombre de quien llama, buscándolo por su
número en una agenda o en un servicio. Por ejemplo, si un cliente frecuente está en la agenda interna,
la recepcionista ve su nombre antes de contestar.

**Dónde está.** PBX › Configuración PBX › Administración › Fuentes de CallerID.

## Paso a paso: usar la agenda interna

1. Pulse **Añadir**. En **Descripción de la fuente** escriba «Agenda interna».
2. En **Tipo de fuente** elija «Internal».
3. Pulse **Enviar**.
4. En la ruta entrante, en **Fuente**, elija «Agenda interna». Pulse **Enviar** y **Aplicar cambios**.

## Las opciones de la pantalla

![Fuentes de identificador de llamante, parte 1](../img/pbx/cidlookup-01.png)

1. **Descripción de la fuente.** Un nombre para esta fuente.
2. **Tipo de fuente.** Dónde se busca el nombre: «Internal» (la agenda interna de Tlania), OpenCNAM
   (un servicio en internet), ENUM, HTTP (una dirección web de su sistema), o una base de datos MySQL.
   Lo más simple es «Internal»; las demás las configura el técnico.
3. **Variable a definir.** Dónde se guarda el resultado: en el nombre de quien llama (lo habitual) o en
   un campo del registro de llamadas.
4. **Cachear resultados.** Si se guarda el nombre encontrado para no buscarlo cada vez. Sobrescribe lo
   guardado antes. No afecta a la fuente interna. Normalmente se deja como está.

---

[← Anterior](16-lista-de-bloqueo.md) · [Inicio](../README.md) · [El PBX: llamadas que entran](00-llamadas-entrantes.md) · [Siguiente →](18-cid-superfecta.md)
