<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# CID Superfecta

**Para qué sirve.** Es un buscador de nombres más completo: consulta varias fuentes a la vez (agendas,
servicios de internet, sistemas de clientes) para mostrar quién llama, y puede marcar llamadas de spam.
Muchas fuentes son de otros países. Esta pantalla está en inglés.

**Dónde está.** PBX › Configuración PBX › Administración › CID Superfecta.

## Paso a paso: crear un esquema básico

1. Pulse **Añadir**. En **Scheme Name** escriba un nombre.
2. En **Sources** pase a «Enabled» las fuentes que quiera usar (por ejemplo, la agenda de Asterisk).
3. Pulse **Enviar** y **Aplicar cambios**.
4. En la ruta entrante, active **Habilitar Superfecta CID** y elija el esquema.

## Las opciones de la pantalla

![CID Superfecta, parte 1](../img/pbx/superfecta-01.png)

1. **Scheme Name.** El nombre del esquema (un conjunto de fuentes y reglas). No puede repetirse.
2. **Lookup Timeout.** Segundos máximos que se espera a cada fuente. Si no responde a tiempo, se pasa a
   la siguiente. Normalmente se deja como está.
3. **Superfecta Processor.** «MULTI» consulta todas las fuentes al mismo tiempo; «SINGLE» las consulta
   una por una, en orden. Normalmente se deja como está.
4. **Multifecta Timeout.** Con «MULTI», segundos durante los cuales se respeta el orden de las fuentes.
   Pasado ese tiempo, se toma la primera que responda. Normalmente se deja como está.
5. **CID Prefix URL.** Una dirección web opcional de la que se obtiene un texto para poner delante del
   nombre (máximo 10 caracteres). Normalmente se deja vacío.

![CID Superfecta, parte 2](../img/pbx/superfecta-02.png)

1. **Sources.** La lista de fuentes donde buscar el nombre. Cada una se activa con «Enabled» o se
   apaga con «Disabled», y se ordena arrastrándola. La primera, «Abandon lookup», pone un nombre fijo
   y detiene la búsqueda. «Asterisk Phonebook» y «Superfecta Cache» son agendas internas y muy
   rápidas. Las fuentes con nombre de país (AU, UK, DE, SE…) solo sirven para ese país, y varias
   requieren cuenta en un servicio externo. Las que empiezan con «Send to» no buscan: envían el aviso
   de la llamada a otro sistema. Deje apagado lo que no use.

![CID Superfecta, parte 3](../img/pbx/superfecta-03.png)

1. **DID Rules.** Para qué números entrantes se usa este esquema. Vacío significa todos. Normalmente se
   deja vacío.
2. **CID Rules.** Reglas para ajustar el número de quien llama antes de buscarlo (quitar o agregar un
   prefijo, como el código de país). Vacío significa cualquier número. Lo configura el técnico.
3. **SPAM Text.** Texto que se agrega delante del nombre cuando la llamada se detecta como spam, por
   ejemplo «SPAM».
4. **SPAM Text Substituted.** Si se activa, el texto anterior reemplaza el nombre por completo en lugar
   de ir delante.
5. **Enable SPAM Interception.** Si se activa, las llamadas de spam se pueden desviar o cortar.
6. **Phone Number.** Sección **Phone number lookup test**: escriba un número y pulse **Debug** para
   probar el esquema.
7. **Test all CID schemes.** Si se activa, la prueba usa todos los esquemas; si no, se detiene en el
   primero que encuentre un resultado.
8. **Debug Level.** Cuánto detalle muestra la prueba. Normalmente se deja «INFO».

---

[← Anterior](17-fuentes-de-identificador-de-llamante.md) · [Inicio](../README.md) · [El PBX: llamadas que entran](00-llamadas-entrantes.md) · [Siguiente →](19-establecer-identificador-de-llamante.md)
