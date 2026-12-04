<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Contraseñas

## 2. Contraseña de la base de datos

La central guarda su configuración en una base de datos llamada **MariaDB**. Su contraseña la usa el
propio sistema; usted casi nunca la necesitará, pero guárdela.

![Contraseña de MariaDB](../img/primer-arranque/02-clave-mariadb.png)

1. **Ventana «Tlania password configuration (Screen 1 of 4)».** Escriba una contraseña segura para
   la base de datos y pulse **Intro**. Lo que escribe no se ve.

![Confirmación de la contraseña de MariaDB](../img/primer-arranque/03-clave-mariadb-repetir.png)

1. **Ventana «Screen 2 of 4».** Escriba la misma contraseña otra vez y pulse **Intro**.


## 3. Contraseña del administrador web

Esta es la contraseña más importante para el día a día: con ella entra a la **interfaz web** de
Tlania como usuario **admin**, y también a la configuración de la PBX.

![Contraseña del usuario admin](../img/primer-arranque/04-clave-admin.png)

1. **Ventana «Screen 3 of 4».** Explica que la contraseña del usuario **admin** sirve para la
   interfaz web de Tlania y para TlaniaPBX. Escríbala en el campo y pulse **Intro** (se marca el botón
   **Aceptar**).

![Confirmación de la contraseña de admin](../img/primer-arranque/05-clave-admin-repetir.png)

1. **Ventana «Screen 4 of 4».** Escriba la misma contraseña otra vez y pulse **Intro**.

> **Consejo.** Use una contraseña distinta de la de root. Si varias personas administran la central,
> después podrá crear un usuario para cada una desde **Sistema › Usuarios**, en lugar de compartir
> la de admin.

---

[← Anterior](01-instalacion-de-la-central.md) · [Inicio](../README.md) · [Primer arranque](00-primer-arranque.md) · [Siguiente →](03-idioma.md)
