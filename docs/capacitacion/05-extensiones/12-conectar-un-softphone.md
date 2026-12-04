<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Conectar un softphone (Linphone)

**Para qué sirve.** Usar la computadora como teléfono de una extensión. Un **softphone** es un
programa que hace lo mismo que un teléfono IP de escritorio: con audífonos y micrófono, la persona
recibe y hace llamadas con su número interno.

**Dónde está.** No es una pantalla de Tlania: se configura en el programa del softphone. Esta página
usa **Linphone**, un softphone libre (licencia GPL) para Windows, macOS, Linux, Android e iPhone.
Las pantallas son de Linphone 5 en español.

**Qué necesita antes.** Una extensión PJSIP ya creada y aplicada (vea
[Nueva extensión PJSIP](01-nueva-extension-pjsip.md)), su número y su contraseña (el campo
**secret**). La computadora debe estar en la misma red que la central, o tener acceso a ella.

## Paso a paso: conectar la extensión 101 de Recepción

### Paso 1. Use una cuenta SIP

Abra Linphone. La primera vez muestra el asistente de bienvenida.

![Linphone: bienvenida](../img/pasos/linphone-01-bienvenida.png)

1. **Usar una cuenta SIP.** Pulse este botón. Las cuentas de Linphone no hacen falta: la cuenta es la
   extensión de su central.

Linphone muestra después un aviso, en inglés, sobre funciones que solo tienen sus propias cuentas.
Pulse **I UNDERSTAND** (entiendo).

### Paso 2. Escriba los datos de la extensión

![Linphone: datos de la cuenta SIP](../img/pasos/linphone-02-cuenta.png)

1. **Usuario.** El número de la extensión, por ejemplo `101`.
2. **Nombre mostrado.** El nombre que verá quien reciba sus llamadas, por ejemplo `Recepción`.
   Es opcional.
3. **Dominio SIP.** La dirección de la central, la misma que usa para entrar a la interfaz web pero
   sin `https://`. Por ejemplo, `192.0.2.10`.
4. **Contraseña.** El **secret** de la extensión. Cópielo de la pantalla de la extensión; nunca lo
   escriba en papeles a la vista.
5. **Transporte.** Deje **UDP**, el que usa la central para los teléfonos.
6. **Use.** Guarda la cuenta y la conecta a la central.

### Paso 3. Elija la extensión como cuenta activa

Pulse su nombre, arriba a la izquierda. En la ventana que aparece:

![Linphone: elegir la cuenta activa](../img/pasos/linphone-03-cuenta-activa.png)

1. **Cuenta de la extensión.** Elija la línea con el número de la extensión. La línea de arriba es la
   cuenta local de Linphone, que no pasa por la central.
2. **OK.** Cierra la ventana.

### Paso 4. Haga una llamada de prueba

![Linphone: marcar una extensión](../img/pasos/linphone-04-marcar.png)

1. **Cuenta activa.** El nombre de la extensión con un círculo verde: la central aceptó la
   contraseña. Si el círculo no es verde, revise el usuario, la contraseña y el dominio.
2. **Número.** Escriba otra extensión, por ejemplo `103`, o `*43` para la prueba de eco.
3. **Llamar.** El botón con el auricular hace una llamada de voz. Pulsar Enter no llama.

### Paso 5. La llamada en curso

![Linphone: llamada en curso](../img/pasos/linphone-05-en-llamada.png)

1. **Tiempo y número.** Cuánto lleva la llamada y a quién llamó.
2. **Micrófono.** Silencia su micrófono; púlselo otra vez para volver a hablar.
3. **Colgar.** Termina la llamada.

> **Cómo comprobar que funciona.** En la central de prueba, Linphone se registró como la extensión
> 101 y llamó a la 103, que contestó; la central mostró la llamada como establecida y, al colgar, la
> cerró.

## Teléfonos IP de otras marcas

Un teléfono IP de escritorio pide los mismos datos que Linphone, aunque con otros nombres. Se
configuran en la página web del teléfono (escriba la dirección IP del teléfono en el navegador) o en
su menú:

| Lo que pide el teléfono | Qué escribir |
|---|---|
| Servidor SIP, Registrar, Proxy o SIP Server | La dirección de la central |
| Usuario, User ID, Register Name o Authentication ID | El número de la extensión |
| Contraseña o Password | El **secret** de la extensión |
| Nombre mostrado o Display Name | El nombre de la persona (opcional) |
| Puerto | `5060` |
| Transporte | UDP |

Si después de guardar el teléfono no muestra la extensión registrada, revise la contraseña: después
de varios intentos fallidos, la central bloquea la dirección del teléfono por un tiempo (vea
[Fail2ban](../13-seguridad/07-fail2ban.md)).

---

[← Anterior](11-reinicio-de-telefonos.md) · [Inicio](../README.md) · [El PBX: extensiones y teléfonos](00-extensiones.md) · [Siguiente →](../07-llamadas-entrantes/00-llamadas-entrantes.md)
