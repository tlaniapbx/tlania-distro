<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Configuración IAX

**Para qué sirve.** Ajusta IAX, un protocolo usado sobre todo para unir dos centrales Asterisk entre
sí (por ejemplo, la central de la oficina matriz con la de una sucursal). Si su oficina no lo usa, no
hay nada que cambiar. Solo para el técnico.

**Dónde está.** PBX › Configuración PBX › Configuración › Configuración IAX.

## Las opciones de la pantalla

![Configuración IAX, parte 1](../img/pbx/iaxsettings-01.png)

1. **Códecs.** Los códecs (formas de comprimir la voz) permitidos en IAX. Los no marcados quedan
   desactivados salvo que se habiliten en un equipo o troncal. Se arrastran para ordenarlos.
2. **Prioridad de Codec.** Cómo se elige el códec en una llamada IAX que entra: dando preferencia al
   orden de la central (**host**), al de quien llama (**caller**), sin tener en cuenta preferencias
   (**disabled**) o aceptando solo el formato pedido (**regonly**). Normalmente se deja en **host**.
3. **Ancho de Banda.** Indica si se prefieren códecs para conexiones de capacidad **baja**, **media** o
   **alta**. Normalmente se deja en **no definido**.
4. **Soporte de Video.** Activa o desactiva el video en IAX. Normalmente **Deshabilitado**.
5. **Tiempos de Registro.** Mínimo y máximo de segundos que un equipo IAX puede pedir entre registros.
   Normalmente se deja como está.

![Configuración IAX, parte 2](../img/pbx/iaxsettings-02.png)

1. **Jitter Buffer.** Una «reserva» que compensa los retrasos variables de la red en el audio que
   llega. Normalmente **Deshabilitado**; el técnico lo activa si la voz llega entrecortada.
2. **Idioma.** El idioma por omisión de los mensajes en un canal IAX.
3. **Dirección IP de Enlace.** La dirección en la que la central escucha las llamadas IAX. Se recomienda
   dejarla en blanco.
4. **Puerto de Enalce.** El puerto de las conexiones IAX. El estándar es 4569; no se cambia salvo que el
   técnico lo indique.
5. **Demorar Rechazos de Autenticación.** Si está en **Activar**, la central tarda en responder cuando
   alguien pone una contraseña errónea. Protege contra quien intenta adivinar contraseñas. Déjelo en
   **Activar**.
6. **Otras Configuraciones IAX.** Renglones **ajuste = valor** para opciones avanzadas que no están en
   el formulario. El sistema no revisa errores aquí. Los renglones vacíos se borran al guardar.
7. **Configuraciones Generales Avanzadas (Agregar Campo).** El botón **Agregar Campo** añade otro
   renglón a **Otras Configuraciones IAX**.

---

[← Anterior](03-configuracion-sip.md) · [Inicio](../README.md) · [El PBX: ajustes avanzados](00-ajustes-avanzados.md) · [Siguiente →](05-asterisk-manager.md)
