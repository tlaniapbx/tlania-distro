<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Entrar a Tlania

**Dónde está.** Escriba en el navegador `https://` seguido de la dirección del equipo, por ejemplo
`https://<dirección del equipo>/`.

## Paso 1. El aviso de «conexión no privada»

La primera vez, el navegador muestra un aviso antes de abrir Tlania. Es normal: Tlania usa un
certificado propio, que el navegador no conoce. La conexión sí va cifrada.

![Aviso de certificado del navegador](../img/web/00-aviso-certificado.png)

1. **«La conexión no es privada».** El aviso del navegador (en la imagen, Google Chrome; en otros
   navegadores dice «Advertencia: riesgo potencial de seguridad» o algo parecido).
2. **Configuración avanzada.** Púlselo para ver más opciones (después de pulsarlo, su texto cambia
   a «Ocultar configuración avanzada», como en la imagen).
3. **«Acceder a … (sitio no seguro)».** Púlselo para abrir Tlania. El navegador lo recuerda y no
   vuelve a preguntar en esa computadora.

> **Importante.** Continúe solo si la dirección es la de **su** central (la que anotó en el
> [primer arranque](../02-primer-arranque/03-idioma.md)). Su técnico puede instalar después un
> certificado reconocido para que el aviso no aparezca.

## Paso 2. Inicio de sesión

![Pantalla de inicio de sesión](../img/web/01-inicio-sesion.png)

1. **Nombre de Usuario.** Escriba `admin` (o el usuario que le hayan creado).
2. **Contraseña.** La contraseña del usuario admin que eligió en el primer arranque. El ojo de la
   derecha muestra lo que escribió, para revisarlo.
3. **Ingresar.** Abre la interfaz. Si la contraseña es incorrecta, la pantalla vuelve a pedirla.

> **Importante.** Después de varios intentos fallidos seguidos, la central bloquea por un tiempo la
> computadora desde la que se intentó (protección contra ataques). Si le pasa, espere o pida al
> técnico que la desbloquee en **Seguridad**.

---

[← Anterior](00-interfaz-web.md) · [Inicio](../README.md) · [Primer acceso a la interfaz web](00-interfaz-web.md) · [Siguiente →](02-el-escritorio.md)
