<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Si algo falla en el primer arranque

Si la ventana «Installing TlaniaPBX» se queda mucho tiempo, espere: en la central de laboratorio de
esta guía, del encendido a la pantalla final pasaron unos 10 minutos.

![Instalación de TlaniaPBX en curso](../img/primer-arranque/01-instalando-la-central.png)

1. **Ventana «Status».** Mientras esta ventana esté en pantalla, el equipo trabaja. No lo apague.

| Lo que pasa | Qué revisar o hacer |
|---|---|
| Aparece «…may only contain alphanumeric characters…» | La contraseña tiene un carácter no permitido (ñ, acento, `#`, `$`…). Escriba otra con letras, números, espacios y `. @ = _ ! -`. |
| Aparece «Password and confirmation do not match!» | Las dos contraseñas no coinciden. Escríbalas otra vez con calma. |
| Aparece «…password must be nonempty» | Dejó el campo vacío. Escriba una contraseña. |
| Se cortó la luz durante este paso | Encienda el equipo: el primer arranque continúa donde se quedó. |
| La pantalla final no muestra «Interfaz web: https://…» | El equipo no obtuvo dirección de red. Revise el cable de red y reinicie el equipo. |
| El navegador no abre la dirección | Revise que la computadora esté en la misma red. Vea [Entrar a Tlania](../03-interfaz-web/01-entrar-a-tlania.md). |

---

[← Anterior](03-idioma.md) · [Inicio](../README.md) · [Primer arranque](00-primer-arranque.md)
