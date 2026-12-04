<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Puertos y lista blanca

**Para qué sirve.** Un puerto es como el número de ventanilla por donde entra cada servicio (la
web, las llamadas, el correo). **Definir Puertos** les pone nombre para usarlos en las reglas. La
**lista blanca** reúne las direcciones IP (el «domicilio» de un equipo en la red) que el
cortafuegos nunca bloquea.

**Dónde está.** Seguridad › Cortafuegos › Definir Puertos y Seguridad › Cortafuegos › Lista Blanca.

> **Importante.** En la prueba de laboratorio solo se consultaron estas pantallas: no se cambiaron reglas del cortafuegos, ni Fail2Ban, ni el golpeo de puertos. Antes de cambiar algo, tenga a la mano una consola local (teclado y pantalla en el servidor) y una copia de respaldo, porque un error puede dejarlo sin acceso a la interfaz web.

## Definir puertos

![Definir puertos](../../manual/img/ui/seguridad/07-definir-puertos.png)

1. **Define un puerto o un rango con nombre.**
2. **Elimina los puertos marcados.** No elimine un puerto que una regla esté usando.
3. **Filtra la lista de puertos.**
4. **Página de la lista (hay más de una).**
5. **Muestra el detalle de este puerto.**

![Definir un puerto](../../manual/img/ui/seguridad/08-puerto-nuevo.png)

1. **Nombre del puerto.**
2. **Puerto o inicio del rango.**
3. **Fin del rango (opcional).** Solo si es un rango de puertos.
4. **Comentario.** Para recordar para qué sirve.
5. **Guarda el puerto.** Aparece en la última página de la lista.
6. **Vuelve sin guardar.**

## Lista blanca

![Lista blanca](../../manual/img/ui/seguridad/09-lista-blanca.png)

1. **Agrega una dirección IP que el cortafuegos nunca bloquea.**
2. **Quita las direcciones marcadas.**
3. **Direcciones de la lista blanca y su nota.**

![Agregar una dirección a la lista blanca](../../manual/img/ui/seguridad/10-ip-nueva.png)

1. **Dirección IP que se debe permitir siempre.** Si escribe algo que no es una dirección, la página avisa y no guarda.
2. **Nota para recordar el motivo.**
3. **Guarda la dirección.**
4. **Vuelve sin guardar.**

> **Consejo.** Agregue aquí la dirección desde la que administra la central, para que el
> cortafuegos no lo bloquee a usted.

> **Nota.** Falla SEG-004: la confirmación al eliminar un puerto sale en inglés. No afecta el
> funcionamiento.

---

[← Anterior](03-reglas-del-cortafuegos.md) · [Inicio](../README.md) · [Seguridad](00-seguridad.md) · [Siguiente →](05-golpeo-de-puertos.md)
