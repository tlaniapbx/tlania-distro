<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Golpeo de puertos

**Para qué sirve.** El golpeo de puertos (*port knocking*) es como una puerta con llamada secreta:
un puerto permanece oculto hasta que el usuario autorizado «toca» antes una secuencia de puertos. Así
un servicio queda invisible para quien no conoce la secuencia.

**Dónde está.** Seguridad › Cortafuegos › Interfaces Golpeo de Puertos y Usuarios Golpeo de Puertos.

> **Importante.** Proteger una interfaz cierra **todo** lo que entra por ella: la interfaz web, los
> teléfonos, el correo y SSH. Solo pasan las conexiones que ya estaban abiertas y las direcciones que
> tocaron la llamada secreta. Si la central tiene una sola tarjeta de red, los teléfonos de la
> oficina también dejan de funcionar. Antes de activarla, tenga a la mano una consola local (teclado y
> pantalla en el servidor) y un respaldo.

## Paso a paso: proteger la central con el golpeo de puertos

### Paso 1. Autorizar a un usuario

Entre a **Usuarios Golpeo de Puertos** y pulse **Autorizar nuevo usuario**.

![Golpeo: autorizar un usuario](../img/pasos/pk-01-autorizar.png)

1. **Usuario.** El usuario de la interfaz web que podrá abrir los puertos. Su clave de la interfaz web
   es también su clave para tocar.
2. **HTTPS.** Marque cada puerto que este usuario podrá abrir; aquí, la interfaz web.
3. **Aplicar cambios.** Guarda la autorización.

> **Importante.** Después de autorizarlo, el usuario debe **entrar una vez a la interfaz web** (o
> cambiar su clave). Hasta entonces la central no guarda la clave de toque y sus toques se rechazan.

### Paso 2. Proteger la interfaz de red

Entre a **Interfaces Golpeo de Puertos** y pulse **[Activar protección]** en la fila de la interfaz.

![Golpeo: proteger la interfaz](../img/pasos/pk-03-proteger.png)

1. **Interfaz.** La tarjeta de red que se va a proteger.
2. **Puerto.** El número secreto que el usuario debe tocar. La pantalla propone uno al azar cada vez
   que se abre: anote el que guarde.
3. **Guardar.** Activa la protección de inmediato.

### Paso 3. Revisar la protección

![Golpeo: interfaz protegida](../img/pasos/pk-04-protegida.png)

1. **Protección.** Dice **Activa**.
2. **Puerto a tocar.** El número que guardó.
3. **[Ver autorizaciones].** Muestra quién abrió puertos con un toque válido.

![Golpeo: autorizaciones vigentes](../img/pasos/pk-04b-autorizaciones.png)

1. **Autorización vigente.** La dirección que tocó, el usuario, el puerto que se le abrió y desde
   cuándo.
2. **Revocar autorización.** Cierra de nuevo el puerto para la fila marcada.

### Paso 4. Quitar la protección

![Golpeo: desproteger la interfaz](../img/pasos/pk-05-desproteger.png)

1. **Marca la interfaz.**
2. **Desproteger interfaz.** Pide confirmación; al aceptar, la central vuelve a recibir todo como antes.

## Cómo tocar desde la computadora del usuario

El toque es un paquete cifrado con el usuario, su clave y los servicios que pide (por ejemplo
`HTTPS`). Tlania trae el código de un cliente de ejemplo en `/usr/src/portknock-client-sample/`.
Ese cliente averigua la dirección del usuario en un servicio de internet, así que solo sirve para
tocar desde internet; dentro de la red local de la oficina el toque se rechaza, porque la dirección
que viaja en el paquete no es la de la computadora.

> **Cómo comprobar que funciona.** En la central de prueba se protegió su única tarjeta de red: la
> interfaz web dejó de responder a todas las computadoras. Después de un toque válido desde una
> computadora de la red, esa computadora volvió a entrar a la interfaz web y las demás siguieron
> bloqueadas. Al quitar la protección, todo volvió a funcionar.

## Interfaces

![Interfaces del golpeo de puertos](../../manual/img/ui/seguridad/11-golpeo-interfaces.png)

1. **Quita la protección de la interfaz marcada.** Marque la fila y pulse el botón.
2. **Interfaz, protección y puerto que se debe tocar.** Las interfaces donde el golpeo está activo.

## Usuarios

![Usuarios del golpeo de puertos](../../manual/img/ui/seguridad/12-golpeo-usuarios.png)

1. **Revoca las autorizaciones marcadas.**
2. **Autoriza a un usuario nuevo.**
3. **Usuarios y puertos que tienen autorizados.**

![Autorizar un usuario](../../manual/img/ui/seguridad/13-golpeo-usuario-nuevo.png)

1. **Marca cada puerto que el usuario puede abrir.** Hay una casilla por puerto.
2. **Aplica los cambios.**

Solo aparecen los usuarios de la central que todavía no tienen autorización.

---

[← Anterior](04-puertos-y-lista-blanca.md) · [Inicio](../README.md) · [Seguridad](00-seguridad.md) · [Siguiente →](06-geoip.md)
