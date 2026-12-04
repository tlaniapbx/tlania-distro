<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Troncal SIP hacia una pasarela en la red (Grandstream GXW4104)

**Para qué sirve.** Usa las líneas telefónicas normales de la oficina cuando no están conectadas a
una tarjeta dentro del servidor, sino a una **pasarela** (un aparato que convierte las líneas
analógicas en llamadas por la red de la oficina). Ejemplo: las líneas de la compañía llegan a una
Grandstream GXW4104 que está en el mismo cuarto que el módem; la central le manda las llamadas por
la red y la pasarela las saca por su línea.

La central y la pasarela se hablan con **SIP** (el idioma que usan los teléfonos y centrales por
red). La pasarela tiene cuatro **puertos FXO** (las entradas donde se conectan las líneas de la
compañía); cada puerto usa una **cuenta** (Account) de la pasarela.

> **Importante.** Una cuenta de la pasarela solo puede trabajar con una central a la vez. En el
> laboratorio, la **Account 1** (puerto 1) la usa otro sistema; por eso esta página usa solo la
> **Account 2** y el **canal 2**. No cambie una cuenta que ya usa otra central: le cortaría las
> llamadas.

**Dónde está.** En la pasarela: su página web, menú **Accounts**. En Tlania: PBX › Configuración
PBX › Conectividad › Líneas troncales › **Añadir Troncal PJSIP**.

**Antes de empezar.** Tenga a mano estos datos:

| Dato | En el laboratorio |
|---|---|
| Dirección IP de la pasarela | `172.16.20.160` |
| Usuario y contraseña de la página de la pasarela | usuario `admin`; la contraseña se la da el técnico |
| Cuenta y canal de la pasarela que va a usar | Account 2, canal 2 |
| Usuario y contraseña SIP de la troncal | usuario `trunk2`; una contraseña larga que usted elige |
| Dirección IP de su central | la dirección IP de su central, por ejemplo `192.168.1.10` |

## Parte A: en la pasarela Grandstream

La página de la pasarela está en inglés. Los nombres de los menús y campos se escriben aquí tal
como aparecen en pantalla, con su explicación.

### Paso 1. Entre a la pasarela

En el navegador escriba `http://172.16.20.160`. Esta pasarela solo pide la contraseña, no un
usuario.

![Entrada a la pasarela](../img/pasos/gxw-01-acceso.png)

1. **Password.** La contraseña de la página de la pasarela.
2. **Login.** Púlselo para entrar.

### Paso 2. Apunte la cuenta 2 a su central

Entre a **Accounts** y, en el menú de la izquierda, abra **Account 2 › General Settings**.

![Cuenta 2 de la pasarela](../img/pasos/gxw-02-cuenta2.png)

1. **Account Active.** Si la cuenta está encendida. Elija **Yes** (sí).
2. **Account Name.** Un nombre para reconocer la cuenta. Puede dejar el que tiene.
3. **SIP Server.** A qué central se conecta la cuenta. Escriba la dirección IP de su central, por
   ejemplo `192.168.1.10`.
4. **Outbound Proxy.** Por dónde salen los mensajes de la cuenta. Escriba la misma dirección IP de
   su central. La pasarela solo acepta llamadas que llegan de este equipo.
5. **Save.** Guarda los cambios de la cuenta. La pasarela avisa «They will take effect on next
   reboot»: los cambios valen hasta que la reinicie (paso 4).

### Paso 3. Asigne el usuario SIP al canal 2

Entre a **Accounts › User Account** (la página se titula **SIP User Accounts**). Hay una fila por
canal (un canal es un puerto de la pasarela). Llene la fila del **canal 2**.

![Usuarios SIP de la pasarela](../img/pasos/gxw-03-usuarios-sip.png)

1. **SIP User ID.** El nombre con que el canal se presenta ante la central. Escriba `trunk2`.
2. **Authenticate ID.** El usuario con que el canal se identifica. Escriba también `trunk2`.
3. **Authen Password.** La contraseña. Escriba la misma que pondrá en la troncal de Tlania. La
   pasarela nunca la vuelve a mostrar: el campo aparece vacío aunque tenga una.
4. **SIP Account.** Qué cuenta usa este canal. Elija **Account 2**.
5. **Save.** Guarda la fila.

> **Cuidado.** No toque las filas de los otros canales: el canal 1 es de la otra central.

### Paso 4. Reinicie la pasarela

Pulse **Reboot** (arriba a la derecha) y espere un minuto a que la página vuelva a abrir. Antes,
revise en **Status** que ninguna línea esté en uso: el reinicio corta las llamadas de los cuatro
puertos, también las de la otra central.

## Parte B: en Tlania

### Paso 1. Nombre de la troncal

Entre a **PBX › Configuración PBX › Conectividad › Líneas troncales** y pulse **Añadir Troncal
PJSIP**.

![Nombre de la troncal hacia la pasarela](../img/pasos/troncal-sip-01-nombre.png)

1. **Nombre de la línea troncal.** Escriba `Pasarela Grandstream`. Es el nombre que verá en las
   listas.
2. **CallerID Saliente.** Puede dejarlo vacío. Con una línea analógica, la compañía telefónica
   muestra el número de la línea, sin importar este valor. Al guardar, la central le pregunta si
   desea continuar sin él: conteste que sí.
3. **Canales máximos.** Déjelo vacío. La pasarela solo tiene una línea en este canal, así que
   nunca habrá dos llamadas a la vez.

### Paso 2. Datos de la conexión con la pasarela

Baje hasta **Configuración PJSIP**.

![Configuración PJSIP de la troncal](../img/pasos/troncal-sip-02-pjsip.png)

1. **Nombre de la línea troncal.** Escriba `trunk2`, exactamente el **SIP User ID** de la
   pasarela. Con la autenticación **Entrante**, la central usa este nombre como usuario: si no
   coincide, la pasarela no se puede registrar.
2. **Usuario.** Aparece en gris y no se llena: el usuario es el nombre del punto 1.
3. **Contraseña.** La misma que escribió en **Authen Password** de la pasarela.
4. **Autenticación.** Elija **Entrante**: la central pide usuario y contraseña a la pasarela.
5. **Registro.** Elija **Recibir**: la pasarela es la que avisa a la central «aquí estoy».
6. **Servidor SIP.** Aparece en gris y queda vacío. Con **Recibir**, la central llama a la
   dirección desde la que la pasarela se registró, así que no hace falta escribirla.
7. **Puerto Servidor SIP.** También en gris y vacío, por la misma razón.
8. **Enviar.** Guarda la troncal.

> **¿Qué es el registro?** Es el «aviso» que un equipo envía a otro para decirle «aquí estoy,
> mándame las llamadas». Aquí lo envía la pasarela a la central.

### Paso 3. Aplique los cambios

Pulse **Aplicar Cambios** en la barra superior. La troncal aparece en la lista de la derecha.

![La troncal en la lista](../img/pasos/troncal-sip-03-aplicado.png)

1. **Pasarela Grandstream.** La troncal nueva. La lista corta los nombres largos: se ve como
   «Pasarela Grands (pjsip)».

### Paso 4. La ruta que usa la pasarela

Entre a **Conectividad › Rutas salientes** y cree una ruta igual a
«Celulares_y_nacionales» de la [troncal DAHDI](02-troncal-dahdi-linea-analogica.md): nombre
`Por_pasarela` (sin espacios ni acentos), **patrón de coincidencia** `NXXXXXXXXX` (diez dígitos que
no empiezan con 0 ni con 1, como los celulares y fijos de México) y **anteponer** y **prefijo**
vacíos.

> **Consejo.** Las rutas se revisan en orden y gana la primera que coincide. Si ya tiene
> «Celulares_y_nacionales» con el mismo patrón, en lugar de otra ruta agregue la pasarela en su
> **Secuencia de troncal**, o suba `Por_pasarela` en la lista.

![Patrón y troncal de la ruta por la pasarela](../img/pasos/ruta-sip-01-troncal.png)

1. **Patrón de coincidencia.** Escriba `NXXXXXXXXX`.
2. **Secuencia de troncal para rutas coincidentes.** Elija `Pasarela Grandstream`.
3. **Enviar.** Guarda la ruta.

### Paso 5. Aplique los cambios de la ruta

Pulse **Aplicar Cambios**. La ruta aparece en la lista de rutas salientes.

![La ruta en la lista](../img/pasos/ruta-sip-02-aplicado.png)

1. **Por_pasarela.** La ruta nueva.

## Cómo comprobar que funciona

**En la pasarela.** Entre a **Status › Account Status**.

![Estado de la cuenta 2 en la pasarela](../img/pasos/gxw-04-estado.png)

1. **Account 2.** La columna **SIP Registration** debe decir **Yes** (registrada). Si dice **No**,
   vea «Si algo falla».

**En Tlania.** Abra **PBX › Configuración PBX › Informes › Información sobre Asterisk** (vea
[Información de Asterisk](../20-si-algo-falla/01-informacion-de-asterisk.md)). En **Endpoints
PJSip** la troncal cuenta como **Disponible**.

**Una llamada de prueba.** Desde una extensión marque el número de prueba del curso,
`##########`. Debe sonar. En **Reportes › Reporte CDR** aparece la llamada con canal
`PJSIP/trunk2-…`.

## Si algo falla

| Lo que pasa | Qué revisar |
|---|---|
| La cuenta 2 dice **No** en **SIP Registration** | **SIP Server** y **Outbound Proxy** deben tener la dirección IP de su central; **Authenticate ID** y **Authen Password**, los mismos que **Usuario** y **Contraseña** de la troncal. Después de cambiarlos, reinicie la pasarela (**Reboot**): sin reinicio no se aplican. |
| La llamada no sale y se oye ocupado o un mensaje | El número no encaja en el patrón `NXXXXXXXXX` de la ruta, o la ruta no tiene la troncal `Pasarela Grandstream`. Vea [No salen las llamadas](../20-si-algo-falla/05-no-salen-llamadas.md). |
| La llamada sale, pero solo se oye de un lado | La pasarela intenta «saltar» un router que no existe. En **Account 2** ponga **NAT Traversal** en **No** y quite cualquier servidor **STUN**. |
| La pasarela no se registra aunque la contraseña es correcta | El **Nombre de la línea troncal** de la Configuración PJSIP no es igual al **SIP User ID** de la pasarela (`trunk2`). |
| Las llamadas salen por la línea del otro sistema | El canal 2 tiene otra cuenta en **SIP Account**: debe ser **Account 2**. |
| La otra persona cuelga, pero la llamada sigue abierta | La pasarela no reconoce el tono de ocupado de la compañía. En **FXO Lines** los tonos vienen de Norteamérica (ocupado de 480 y 620 Hz); en México el tono de ocupado es de 425 Hz. Ese ajuste vale para los cuatro puertos: cámbielo de acuerdo con quien administra la otra central. |
| Olvidó aplicar | Sin **Aplicar Cambios** la troncal y la ruta no llegan a la central. |

---

[← Anterior](12-devolucion-de-llamada.md) · [Inicio](../README.md) · [El PBX: llamadas que salen](00-llamadas-salientes.md)
