<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Configuraciones avanzadas y certificado HTTPS

**Para qué sirve.** Aquí se cambian opciones que afectan la forma de entrar a la central y la
contraseña de la base de datos y de la administración web. También se pide el certificado HTTPS (el
«candado» que cifra la conexión del navegador).

**Dónde está.** Seguridad › Configuraciones Avanzadas y Seguridad › Certificado HTTPS.

> **Importante.** En la prueba de laboratorio solo se consultaron estas pantallas: no se cambiaron reglas del cortafuegos, ni Fail2Ban, ni el golpeo de puertos. Antes de cambiar algo, tenga a la mano una consola local (teclado y pantalla en el servidor) y una copia de respaldo, porque un error puede dejarlo sin acceso a la interfaz web.

## Configuraciones avanzadas

![Configuraciones avanzadas](../../manual/img/ui/seguridad/03-configuraciones-avanzadas.png)

1. **Guarda los cambios de esta página.**
2. **Habilita el acceso directo y las llamadas SIP anónimas.** Son opciones que abren la central; normalmente se dejan como están.
3. **Nueva contraseña de la base de datos y de la administración web.** Es una sola contraseña para ambas cosas.
4. **Confirmación de la contraseña.** Si no coincide con la anterior, la página avisa y no cambia nada.

> **Importante.** Cambie la contraseña solo cuando tenga la nueva anotada en un lugar seguro: sirve
> para la base de datos y para entrar como administrador.

> **Nota.** Con PJSIP (el tipo de extensión actual) la opción de llamadas SIP anónimas no aplica y
> la página lo indica.

## Certificado HTTPS

![Certificado HTTPS (Let's Encrypt)](../../manual/img/ui/seguridad/04-certificado-https.png)

1. **Aviso: se debe entrar por un nombre de dominio válido, no por la dirección IP.** Let's Encrypt (el servicio gratuito que emite el certificado) solo valida nombres de dominio.

Para pedirlo, entre a la interfaz con un nombre de dominio que apunte a la central y vuelva a esta
página. En el laboratorio se entró por la dirección IP, por eso solo se vio el aviso.

---

[← Anterior](01-auditoria-y-claves-debiles.md) · [Inicio](../README.md) · [Seguridad](00-seguridad.md) · [Siguiente →](03-reglas-del-cortafuegos.md)
