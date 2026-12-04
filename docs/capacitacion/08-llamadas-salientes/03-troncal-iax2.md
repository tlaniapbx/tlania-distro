<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Troncal IAX2

**Para qué sirve.** IAX2 es otra forma de conectar la central por Internet, usada sobre todo
para unir dos centrales Asterisk entre sí. Ejemplo: la oficina central y una sucursal, cada una
con su propia central, se llaman entre extensiones sin pagar llamadas.

**Dónde está.** PBX › Configuración PBX › Conectividad › Líneas troncales › **Añadir Troncal IAX2**.

## Las opciones de la pantalla

![Troncal IAX2, parte 1](../img/pbx/trunks-iax2-01.png)

1. **Nombre de la línea troncal.** Nombre descriptivo de la troncal.
2. **CallerID Saliente.** El número que verá la persona a la que usted llama.
3. **Opciones CID.** Qué número de identificación puede salir. Normalmente se deja en
   **Permitir Cualquier CID**.
4. **Canales máximos.** Cuántas llamadas salientes a la vez. Vacío significa sin límite.
5. **Opciones Dial de Asterisk.** Opciones técnicas de marcación. Normalmente se deja como está.
6. **Continuar si da Ocupado.** Si da «ocupado», prueba la siguiente troncal. Normalmente se deja
   sin marcar.
7. **Deshabilitar línea troncal.** Apaga la troncal en todas las rutas, sin borrarla.
8. **Reglas de Manipulación Número Marcado.** Cambian el número antes de enviarlo, con
   **anteponer**, **prefijo** y **patrón de coincidencia**. Todo es opcional.
9. **Asistente de reglas de marcación.** Reglas listas para usar. Normalmente no se usa.
10. **Prefijo de marcación externa.** Dígitos que se agregan a todas las llamadas. Normalmente se
    deja en blanco.
11. **Nombre de la línea troncal** (Opciones salientes). Nombre técnico único, sin espacios.
12. **Detalles del par.** Los datos de conexión con el otro lado: dirección del servidor, usuario,
    contraseña y tipo. Vienen como plantilla con asteriscos; reemplácelos con los datos que le
    entregue el técnico o el proveedor.

![Troncal IAX2, parte 2](../img/pbx/trunks-iax2-02.png)

1. **Contexto del usuario.** Casi siempre es el nombre o número de cuenta que le dio el proveedor.
   Con él se definen los detalles del usuario de abajo.
2. **Detalles del usuario.** Los datos para recibir llamadas desde el otro lado: contraseña, tipo
   y contexto. Vienen como plantilla; los completa el técnico.

---

[← Anterior](02-troncal-dahdi-linea-analogica.md) · [Inicio](../README.md) · [El PBX: llamadas que salen](00-llamadas-salientes.md) · [Siguiente →](04-troncal-personalizada.md)
