<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Red, nombre y dominio

## Paso 5. La red se configura sola

![Configuración automática de la red](../img/instalacion/05-red-automatica.png)

1. **Ventana «Configurando la red con DHCP».** Si el equipo está conectado a la red con un cable, el
   instalador pide una dirección de red al módem o al servidor de la oficina (DHCP: el servicio que
   reparte direcciones de red automáticamente).
2. **Barra de avance.** Al llegar a 100 % dice «La configuración automática de la red tuvo éxito». No
   hay que pulsar nada.

> **¿Qué es…?** **Dirección de red (IP).** El «número de casa» del equipo en la red, por ejemplo
> 192.168.1.50. Con él se entra a la central desde el navegador.

Si el equipo no tiene red, el instalador avisa y sigue sin ella; en ese caso no pregunta el dominio
(paso 7). Puede conectar la red después.

## Paso 6. Nombre del equipo

![Nombre de la máquina](../img/instalacion/06-nombre-equipo.png)

1. **Ventana «Configurar la red».** Pide el nombre con el que el equipo se identifica en la red.
2. **Campo «Nombre de la máquina».** Viene escrito **debian**. Si lo deja así y pulsa **Intro**, Tlania
   cambia el nombre a **tlania** al terminar la instalación. Si prefiere otro, bórrelo y escriba uno
   en minúsculas, sin espacios ni acentos, por ejemplo `central`.

## Paso 7. Dominio

![Nombre de dominio](../img/instalacion/07-dominio.png)

1. **Ventana del dominio.** El dominio es la parte final de las direcciones de la empresa en Internet
   (por ejemplo `oficina-ejemplo.com.mx`). Se usa sobre todo para enviar correo.
2. **Campo «Nombre de dominio».** Si la empresa tiene dominio, escríbalo. Si no lo sabe, déjelo vacío
   y pulse **Intro**: se puede cambiar después.

---

[← Anterior](02-idioma-ubicacion-teclado.md) · [Inicio](../README.md) · [Instalación](00-instalacion.md) · [Siguiente →](04-contrasenas-y-usuario.md)
