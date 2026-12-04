<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Configuración PJSIP

**Para qué sirve.** Define cómo la central se comunica por internet o por la red con los teléfonos IP y
con las troncales (las conexiones con la compañía telefónica). Se usa, por ejemplo, cuando la central
está detrás del router de la oficina y las llamadas se oyen de un solo lado. Solo para el técnico.

> **¿Qué es…?** **PJSIP** es la forma en que la central habla con los teléfonos IP y con los
> proveedores de telefonía por internet. **NAT** es el mecanismo del router que hace que muchos
> equipos de la oficina salgan a internet con una sola dirección.

**Dónde está.** PBX › Configuración PBX › Configuración › Configuración PJSIP.

## Las opciones de la pantalla

![Configuración PJSIP, parte 1](../img/pbx/pjsipsettings-01.png)

1. **NAT.** Indica a la central si debe suponer que los equipos están detrás de un router con NAT
   (**Sí**) o seguir la regla estándar (**No**). Normalmente se deja como está.
2. **Configuración IP.** Dice si la central tiene una dirección pública propia (**IP Pública**) o está
   detrás de un router con dirección fija (**IP Estática**) o cambiante (**IP Dinámica**). El técnico
   elige según la conexión a internet de la oficina.
3. **IP Externa.** La dirección fija con la que la oficina se ve desde internet (del lado exterior del
   router), o un nombre de dominio. Solo se llena con **IP Estática** o **IP Dinámica**.
4. **Redes Locales.** Las redes internas de la oficina, en forma de dirección y máscara. Sirve para que
   la central distinga los equipos de adentro de los de afuera. Los renglones en blanco se borran al
   guardar.
5. **Configuración NAT (botones).** **Configuración Automática** intenta averiguar la dirección externa
   sola; solo funciona si el técnico definió un servidor de detección en Configuración avanzada (lo
   dice la nota de abajo). **Agregar Red Local** añade otro renglón de red local.
6. **Dirección IP de Enlace** (Transporte TCP/UDP). La dirección de la central en la que escucha las
   conexiones de teléfonos y proveedores. Se recomienda dejarla en blanco o como está (escucha en
   todas).
7. **Puerto de Enalce** (Transporte TCP/UDP). El «número de puerta» por el que escucha. El estándar es
   5060; en la mayoría de los casos no se cambia.
8. **Dirección IP de Enlace** (Transporte TLS). Igual que el número 6, pero para las conexiones
   cifradas (TLS). Se recomienda dejarla como está.
9. **Puerto de Enalce** (Transporte TLS). El puerto de las conexiones cifradas. Debe ser distinto del
   número 7; el habitual es 5061.
10. **Certificado.** El archivo de certificado que se usa para cifrar las conexiones TLS. Normalmente se
    deja como está.
11. **Método.** La versión del cifrado de las conexiones TLS. Normalmente se deja como está.

![Configuración PJSIP, parte 2](../img/pbx/pjsipsettings-02.png)

1. **Códecs.** Los códecs (formas de comprimir la voz) que la central acepta. Los marcados quedan
   activos; los demás se desactivan, salvo que se habiliten en un teléfono o troncal en particular.
   Se arrastran para cambiar el orden de preferencia. Normalmente se deja como está.

![Configuración PJSIP, parte 3](../img/pbx/pjsipsettings-03.png)

1. **Permitir Invitados SIP.** Si está activado, la central acepta conexiones de equipos que no conoce.
   Si se desactiva, rechaza las llamadas anónimas. Puede ayudar al técnico a detectar una troncal mal
   configurada. Normalmente se deja como está.
2. **Permitir llamadas entrantes SIP anónimas.** Permite que llamadas de direcciones desconocidas entren
   a la central como llamadas externas. Aumenta el riesgo de seguridad; solo se activa si el técnico lo
   necesita (por ejemplo, para recibir llamadas marcando una dirección SIP).
3. **Idioma.** El idioma por omisión de los mensajes grabados en las llamadas.

> **Importante.** Un cambio equivocado en esta pantalla puede hacer que ningún teléfono se conecte.

---

[← Anterior](01-configuracion-avanzada.md) · [Inicio](../README.md) · [El PBX: ajustes avanzados](00-ajustes-avanzados.md) · [Siguiente →](03-configuracion-sip.md)
