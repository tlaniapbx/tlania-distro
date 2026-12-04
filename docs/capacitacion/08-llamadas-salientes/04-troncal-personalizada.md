<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Troncal personalizada

**Para qué sirve.** Para equipos o servicios especiales que no son PJSIP, DAHDI ni IAX2. La usa
casi siempre un técnico.

**Dónde está.** PBX › Configuración PBX › Conectividad › Líneas troncales › **Añadir Troncal CUSTOM**.

## Las opciones de la pantalla

![Troncal personalizada, parte 1](../img/pbx/trunks-custom-01.png)

1. **Nombre de la línea troncal.** Nombre descriptivo de la troncal.
2. **CallerID Saliente.** El número que verá la persona a la que usted llama.
3. **Opciones CID.** Qué número de identificación puede salir. Normalmente se deja en
   **Permitir Cualquier CID**.
4. **Canales máximos.** Cuántas llamadas salientes a la vez. Vacío significa sin límite.
5. **Opciones Dial de Asterisk.** Opciones técnicas de marcación. Normalmente se deja como está.
6. **Continuar si da Ocupado.** Si da «ocupado», prueba la siguiente troncal. Normalmente se deja
   sin marcar.
7. **Deshabilitar línea troncal.** Apaga la troncal en todas las rutas, sin borrarla.
8. **Reglas de Manipulación Número Marcado.** Cambian el número antes de enviarlo. Todo es
   opcional.
9. **Asistente de reglas de marcación.** Reglas listas para usar. Normalmente no se usa.
10. **Prefijo de marcación externa.** Dígitos que se agregan a todas las llamadas. Normalmente se
    deja en blanco.
11. **Cadena de marcación personalizada.** La instrucción técnica para marcar por este equipo. Debe
    incluir la palabra `$OUTNUM$` donde va el número marcado. La escribe el técnico.

---

[← Anterior](03-troncal-iax2.md) · [Inicio](../README.md) · [El PBX: llamadas que salen](00-llamadas-salientes.md) · [Siguiente →](05-rutas-salientes.md)
