<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Base de datos de clientes

**Para qué sirve.** Una libreta simple para anotar los clientes a los que la empresa da servicio
telefónico: sus datos de contacto y el equipo que tienen. Es solo un registro; no cambia cómo se
hacen las llamadas.

**Dónde está.** PBX › Configuración PBX › Otros › BBDD de clientes.

## Las opciones de la pantalla

![Base de datos de clientes, parte 1](../img/pbx/customerdb-01.png)

1. **Nombre.** Nombre de la empresa o la persona. Obligatorio.
2. **Dirección 1.** Primera línea de la dirección. Obligatorio.
3. **Dirección 2.** Segunda línea de la dirección, si hace falta.
4. **Ciudad.** Obligatorio.
5. **Provincia.** Obligatorio; se elige de la lista.
6. **CP.** Código postal. Obligatorio.
7. **Cuenta SIP.** La cuenta telefónica del cliente. Debe llenar esta o **Número DID**.
8. **Número DID.** El número del cliente. Debe llenar este o **Cuenta SIP**.
9. **Dispositivo.** El modelo de equipo del cliente.
10. **Número de serie.** Número de serie del equipo.
11. **Dirección IP.** La dirección de red del equipo.
12. **Cuenta.** Número de cuenta, para uso interno.
13. **e-mail.** Correo del cliente.
14. **Nombre de usuario.** Usuario de acceso al equipo.
15. **Contraseña.** Contraseña de acceso al equipo.
16. **Añadir cliente (botón).** El botón **Submit Changes** guarda el cliente.

---

[← Anterior](11-escribir-en-el-registro-de-colas.md) · [Inicio](../README.md) · [El PBX: ajustes avanzados](00-ajustes-avanzados.md) · [Siguiente →](13-inventario.md)
