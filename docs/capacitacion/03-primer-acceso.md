<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Primer acceso a la interfaz web

Toda la administración diaria de Tlania se hace desde un navegador (Firefox, Chrome o Edge) en
cualquier computadora de la misma red que la central. No hace falta instalar nada.

## Entrar a Tlania

**Dónde está.** Escriba en el navegador `https://` seguido de la dirección del equipo, por ejemplo
`https://<dirección del equipo>/`.

> **¿Qué es…?** **El aviso de «conexión no segura».** La primera vez, el navegador avisa que el
> certificado no es de confianza. Es normal: Tlania usa un certificado propio. Pulse **Avanzado** y
> **Continuar**. Su técnico puede instalar después un certificado reconocido.

![Pantalla de inicio de sesión](img/web/01-inicio-sesion.png)

1. **Usuario.** Escriba `admin` (o el usuario que le hayan creado).
2. **Contraseña.** La contraseña del usuario admin que se eligió en el primer arranque.
3. **Entrar.** Abre la interfaz. Si la contraseña es incorrecta, la pantalla vuelve a pedirla.

> **Importante.** Después de varios intentos fallidos seguidos, la central bloquea por un tiempo la
> computadora desde la que se intentó (protección contra ataques). Si le pasa, espere o pida al
> técnico que la desbloquee en **Seguridad**.

## El escritorio

Al entrar aparece el escritorio (Dashboard): un resumen del estado de la central.

![Escritorio de Tlania](img/web/02-escritorio.png)

1. **Logotipo: vuelve al inicio.** Desde cualquier pantalla, pulsar el logotipo regresa al
   escritorio.
2. **Menú principal.** Los grandes apartados de Tlania: Sistema, Agenda, Correo Electrónico, **PBX**,
   Reportes, Extras, Mi extensión y Seguridad. Al pulsar uno se despliegan sus opciones.
3. **Buscar módulo.** Escriba parte del nombre de una pantalla (por ejemplo «colas») para ir
   directo a ella. También se abre con las teclas **Ctrl + K**.
4. **Tema claro u oscuro.** Cambia los colores de la interfaz. Las imágenes de esta guía usan el
   tema oscuro.
5. **Menú del usuario.** Muestra quién entró; desde aquí se cambia la contraseña y se **cierra la
   sesión**.
6. **Paneles del escritorio.** Uso del procesador, la memoria y el disco; si los servicios
   (teléfono, correo, base de datos, web) están **ACTIVOS**; y un gráfico del rendimiento.

> **Consejo.** Si en **Estado de Procesos** algún servicio no dice ACTIVO, la central puede no estar
> atendiendo llamadas. Avise al técnico.

## El menú PBX

Casi todo lo de esta guía está dentro del menú **PBX**.

![Menú PBX desplegado](img/web/03-menu-pbx.png)

1. **Menú PBX.** Púlselo para abrir sus opciones.
2. **PBX.** Lleva a la portada de la PBX.
3. **Opciones del menú PBX.** Las más usadas:
   - **Configuración PBX**: extensiones, troncales, rutas, IVR, colas… Es el corazón de la central y
     ocupa los capítulos 4 a 11 de esta guía.
   - **Panel del Operador**: ver qué extensiones están conectadas (capítulo 12).
   - **Correo de Voz** y **Grabaciones**: escuchar mensajes y llamadas grabadas (capítulo 12).
   - **Conferencia**: salas de conferencia.
   - **Configurador de Endpoint** y **Configuración por Lotes**: dar de alta muchos teléfonos o
     extensiones a la vez (para el técnico).
   - **Herramientas**: consola de Asterisk, editor de archivos y voces (para el técnico).

## Salir

Use siempre **Menú del usuario › Cerrar sesión** al terminar, sobre todo en computadoras compartidas.

## Resumen

- Se entra con `https://` y la dirección de la central, usuario **admin**.
- El escritorio muestra si la central está sana.
- La configuración telefónica está en **PBX › Configuración PBX**.
