<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Fax

**Para qué sirve.** La central puede recibir faxes y enviarlos como archivo al correo electrónico,
sin una máquina de fax. Ejemplo: un proveedor envía una orden de compra por fax y llega como archivo
al correo de compras.

> **¿Qué es…?** El **fax** envía una hoja escrita por la línea telefónica. Hoy casi siempre se recibe
> como un archivo PDF en el correo.

**Dónde está.** PBX › Configuración PBX › Configuración › Configuración de Fax.

## Paso a paso: preparar el fax de la empresa

1. Abra **Configuración de Fax**.
2. En **Encabezado de fax predeterminado** escriba el nombre de la empresa.
3. En **Identificador de estación local predeterminado** escriba el número de fax de la empresa.
4. En **Dirección de correo electrónico** (Opciones de código de función de fax) escriba el correo
   que recibirá los faxes, por ejemplo el de compras.
5. Pulse **Enviar** y después **Aplicar cambios**.

## Las opciones de la pantalla

![Fax, parte 1](../img/pbx/fax-01.png)

1. **Encabezado de fax predeterminado.** El texto que aparece arriba de cada página del fax enviado;
   normalmente el nombre de la empresa.
2. **Identificador de estación local predeterminado.** La identificación de su «máquina de fax»;
   normalmente su número de fax.
3. **Dirección de correo electrónico saliente.** El correo que aparece como remitente de los faxes
   que la central envía por correo.
4. **Dirección de correo electrónico.** El correo al que llegan los faxes enviados al código «Marcar
   Fax del Sistema» (`666`). Cambie el ejemplo que trae por el correo real de su empresa.
5. **Modo de corrección de errores.** Ayuda a que el fax llegue sin errores. Conviene dejarlo en
   **Sí**.
6. **Tasa de transferencia máxima.** La velocidad más alta que se intenta al enviar o recibir.
   Normalmente se deja como está.
7. **Tasa de transferencia mínima.** La velocidad más baja aceptada. Normalmente se deja como está.
8. **Permitir siempre el modo heredado.** Mantiene una forma antigua de recibir faxes por correo.
   Normalmente se deja en **No**.

---

[← Anterior](06-grabacion-de-llamadas.md) · [Inicio](../README.md) · [El PBX: funciones para el día a día](00-funciones.md) · [Siguiente →](08-texto-a-voz.md)
