<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Sígueme

**Para qué sirve.** Sígueme hace que una llamada a una extensión también busque a la persona en
otros lugares. Por ejemplo: cuando llaman al gerente, su extensión suena unos segundos y, si no
contesta, la llamada pasa a su celular o a otras extensiones; o suenan todos a la vez. Es parecido a
un grupo de timbrado, pero de una sola persona.

**Dónde está.** PBX › Configuración PBX › Aplicaciones › Sígueme.

## Paso a paso: activar Sígueme para una extensión

En el ejemplo, las llamadas a la 104 (Soporte) suenan también en la 105 (Gerencia).

Entre a **PBX › Configuración PBX › Aplicaciones › Sígueme** y elija la extensión en la lista de la
derecha (puede usar el **Buscar** de esa lista).

### Paso 1. Ajustar la lista

![Sígueme de la extensión 104](../img/pasos/sigueme-01-lista.png)

1. **Desactivar.** Déjelo en **No**: así Sígueme está encendido. Con **Sí**, la llamada solo suena en
   la extensión.
2. **Estrategia de Timbrado.** `ringallv2` hace sonar todos los números de la lista a la vez.
3. **Tiempo de Timbrado.** Cuántos segundos suenan antes de pasar al destino de «sin respuesta» (en
   el ejemplo, 20).
4. **Lista Sígueme.** Un número por renglón: la propia extensión (104) y los demás números donde debe
   sonar (105). Para un número externo, como un celular, la ayuda de la pantalla indica escribirlo con
   un `#` al final (por ejemplo `5512345678#`); la llamada sale por las rutas salientes. Ese caso no se
   probó en la central de prueba.

### Paso 2. Enviar y aplicar

![Aplicar Cambios](../img/pasos/sigueme-02-aplicar.png)

1. **Aplicar Cambios.** Pulse **Enviar** al pie del formulario y después **Aplicar Cambios**.

![Sígueme guardado](../img/pasos/sigueme-03-aplicado.png)

1. **104.** La extensión queda con Sígueme guardado.

> **Cómo comprobar que funciona.** Pida a alguien que llame a la extensión. En la central de prueba,
> la 103 llamó a la 104: sonaron la 104 y la 105 al mismo tiempo, y la llamada quedó con la 105 al
> contestar ahí.

## Las opciones de la pantalla

![Sígueme, parte 1](../img/pbx/findmefollow-01.png)




La pantalla inicial solo pide «Elija una extensión del menú de navegación»: las opciones aparecen
después de elegir una extensión en la lista de la derecha. Los botones **Enviar**, **Restaurar** y **Volver** están abajo a la derecha.

---

[← Anterior](05-configuracion-de-extensiones.md) · [Inicio](../README.md) · [El PBX: extensiones y teléfonos](00-extensiones.md) · [Siguiente →](07-buzones-de-voz.md)
