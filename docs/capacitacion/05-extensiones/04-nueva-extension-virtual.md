<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Nueva extensión virtual

**Para qué sirve.** Crea una extensión que no tiene teléfono. Por ejemplo: un buzón de voz general
«Informes» para dejar mensajes, o un número interno que siempre desvía las llamadas al celular de un
vendedor que trabaja en la calle.

**Dónde está.** PBX › Configuración PBX › Aplicaciones › Extensiones. Elija el tipo de dispositivo
sin teléfono (virtual) y pulse **Enviar**.

## Paso a paso: crear un buzón general «Informes»

Entre a **PBX › Configuración PBX › Aplicaciones › Extensiones**.

### Paso 1. Elija el tipo virtual

![Elegir una extensión virtual](../img/pasos/ext-300-01-tipo.png)

1. **Dispositivo.** Abra la lista y elija **Ninguno (extensión virtual)**: no tendrá teléfono.
2. **Enviar.** Abre el formulario.

### Paso 2. Número y nombre

![Número y nombre de la extensión 300](../img/pasos/ext-300-02-numero-y-nombre.png)

1. **Extensión del usuario.** Escriba `300`.
2. **Nombre para mostrar.** Escriba `Informes`.

### Paso 3. Buzón de voz

![Buzón de voz de la extensión 300](../img/pasos/ext-300-03-buzon.png)

1. **Estado.** Cámbielo a **Habilitado**.
2. **Contraseña del buzón de voz.** Escriba una clave numérica. Escriba también, más abajo, la
   **Dirección de email** que recibirá los mensajes.

### Paso 4. Enviar y aplicar

Pulse **Enviar** y después **Aplicar Cambios**.

![Extensión 300 creada](../img/pasos/ext-300-05-aplicado.png)

1. **300: Informes.** La extensión virtual ya está en la lista. No lleva la etiqueta `pjsip` porque
   no tiene teléfono.

## Las opciones de la pantalla

Los campos son los mismos que en la extensión PJSIP, sin las opciones del dispositivo (no hay
teléfono que configurar).

![Nueva extensión virtual, parte 1](../img/pbx/extensions-virtual-01.png)

1. **Extensión del usuario.** El número interno de la extensión, por ejemplo 102. Debe ser único.
2. **Nombre para mostrar.** El nombre que verán los demás en su pantalla. Solo un nombre, no un número.
3. **Alias de CallerID numérico.** Otro número para mostrar en llamadas internas. Normalmente vacío.
4. **Alias SIP.** Un nombre fácil para llamar a la extensión por dirección SIP. Normalmente vacío.
5. **Detección de Estado en Cola.** Si la cola revisa si la extensión está libre. Deje **Usar Estado**.
6. **CID saliente.** El identificador que se envía al llamar hacia afuera. Vacío para usar el de la troncal.
7. **Opciones de marcado de Asterisk.** Ajustes técnicos de cómo suena la extensión. Normalmente se deja como está.
8. **Duración de timbrado.** Cuánto suena antes de ir al buzón de voz. Normalmente **Por defecto**.
9. **Duración de Timbrado Redirección de Llamada.** Cuánto suena una llamada desviada. Normalmente **Por defecto**.
10. **Límite Llamadas Salientes Simultáneas.** Máximo de llamadas hacia afuera al mismo tiempo; un número bajo protege contra abusos.
11. **Llamada en espera.** Si avisa de una segunda llamada mientras habla. Normalmente **Habilitar**.
12. **Auto Contestar Internas.** Con **Intercom**, las llamadas internas se contestan solas. Normalmente **Deshabilitar**.
13. **Filtrado de llamadas.** Pide a quien llama su nombre antes de pasar la llamada. Normalmente **Deshabilitar**.
14. **Marcado sin Pin.** Evita que esta extensión tenga que escribir el PIN de las rutas de salida. Normalmente **Deshabilitar**.
15. **Descripción del DID.** Un nombre para la línea directa, por ejemplo «Fax».

![Nueva extensión virtual, parte 2](../img/pbx/extensions-virtual-02.png)

1. **Añadir DID entrante.** El número directo (DID) que llega a esta extensión, tal como lo entrega su proveedor. Vacío si no tiene.
2. **Añadir CID saliente.** Opcional: limita la línea directa a llamadas de cierto número. Normalmente vacío.
3. **Estado.** Enciende o apaga el buzón de voz de esta extensión.
4. **Contraseña del buzón de voz.** Clave numérica para escuchar los mensajes; se cambia con *98.
5. **Dirección de email.** El correo al que se envían los mensajes de voz.
6. **Dirección Email Secundaria.** Un correo adicional que recibe un aviso corto de cada mensaje.
7. **Enviar mensajes del buzón de voz adjuntos en el email.** Con **si**, el mensaje llega como archivo de audio en el correo.
8. **Decir CID.** Con **si**, se dice el número de quien llamó antes de cada mensaje.
9. **Decir fecha y hora.** Con **si**, se dice la fecha y la hora de cada mensaje.
10. **Eliminar mensaje de voz.** Con **si**, borra el mensaje después de enviarlo por correo. Normalmente **no**.
11. **Opciones del buzón de voz.** Ajustes avanzados separados por «|». Normalmente vacío.
12. **Contexto del buzón de voz.** Ajuste interno; normalmente «default». Normalmente se deja como está.
13. **Código de idioma.** El idioma de las grabaciones de voz, por ejemplo «es». Vacío usa el idioma general.
14. **Llamadas Entrantes Externas.** Grabar las llamadas recibidas desde afuera: **Siempre**, **Indistinto** (deciden las reglas generales) o **Nunca**.

![Nueva extensión virtual, parte 3](../img/pbx/extensions-virtual-03.png)

1. **Llamadas Salientes Externas.** Grabar las llamadas hechas hacia afuera. Normalmente **Indistinto**.
2. **Llamadas Entrantes Internas.** Grabar las llamadas recibidas de otras extensiones. Normalmente **Indistinto**.
3. **Llamadas Salientes Internas.** Grabar las llamadas hechas a otras extensiones. Normalmente **Indistinto**.
4. **Grabación a Demanda.** Permite empezar a grabar una llamada con una tecla. Viene en **Deshabilitar**.
5. **Política de Prioridad de Grabación.** Quién gana si dos extensiones tienen reglas de grabación distintas. Normalmente 10.
6. **Servicio de Dictado.** Enciende o apaga el dictado (notas de voz enviadas por correo). Viene **Deshabilitado**.
7. **Formato de Dictado.** Tipo de archivo de los dictados. Normalmente se deja como está.
8. **Dirección de Email.** El correo al que se envían los dictados.
9. **Localizador VmX™.** Menú en el saludo del buzón para que quien llama marque 0, 1 o 2 y vaya a otro destino. Viene **Deshabilitado**.
10. **Usar cuando.** En qué saludo aparece ese menú: **No disponible**, **Ocupado** o ambos.
11. **Instrucciones del buzón de voz.** Si se oyen las instrucciones normales del buzón tras el saludo, o solo un tono.
12. **Al pulsar 0.** Destino al marcar 0 en el saludo; con **Ir al operador**, la operadora.
13. **Al pulsar 1.** Destino al marcar 1, por ejemplo el celular de la persona. Pruébelo.
14. **Al pulsar 2.** Destino al marcar 2. Grabe un saludo que lo explique y pruébelo.

![Nueva extensión virtual, parte 4](../img/pbx/extensions-virtual-04.png)

1. **No Atiende.** Adónde va la llamada si nadie contesta. Normalmente el buzón de voz.
2. **Prefijo CID.** Texto que se agrega al nombre de quien llama al enviarlo a **No Atiende**. Normalmente vacío.
3. **Ocupado.** Adónde va la llamada si la extensión está ocupada o la rechaza. Normalmente el buzón de voz.
4. **Prefijo CID.** Texto que se agrega al nombre al enviarlo a **Ocupado**. Normalmente vacío.
5. **Inalcanzable.** Adónde va la llamada si el dispositivo está desconectado. Normalmente el buzón de voz.
6. **Prefijo CID.** Texto que se agrega al nombre al enviarlo a **Inalcanzable**. Normalmente vacío.

---

[← Anterior](03-nueva-extension-analogica-dahdi.md) · [Inicio](../README.md) · [El PBX: extensiones y teléfonos](00-extensiones.md) · [Siguiente →](05-configuracion-de-extensiones.md)
