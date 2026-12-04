<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Seguridad

Este capítulo explica el menú **Seguridad** de la interfaz web: quién entró a la central, qué
contraseñas son débiles, cómo se protege la central de accesos no deseados (cortafuegos y Fail2Ban)
y cómo se guardan los certificados.

> **Importante.** Esta parte es de consulta: en la prueba de laboratorio no se cambiaron reglas del
> cortafuegos, Fail2Ban ni el golpeo de puertos. Una regla equivocada puede dejarlo sin acceso a la
> interfaz web. Antes de cambiar algo, tenga a la mano una consola local y un respaldo.

## En esta parte

1. [Auditoría y claves débiles](01-auditoria-y-claves-debiles.md)
2. [Configuraciones avanzadas y certificado HTTPS](02-configuraciones-avanzadas-y-certificado.md)
3. [Reglas del cortafuegos](03-reglas-del-cortafuegos.md)
4. [Puertos y lista blanca](04-puertos-y-lista-blanca.md)
5. [Golpeo de puertos](05-golpeo-de-puertos.md)
6. [GeoIP](06-geoip.md)
7. [Fail2Ban](07-fail2ban.md)

## Resumen

- **Auditoría** y **Claves Débiles**: revisar accesos y contraseñas fáciles de adivinar.
- **Cortafuegos**: decide qué tráfico entra y sale de la central.
- **Fail2Ban**: bloquea por un tiempo a quien falla muchas veces al entrar.

---

[← Anterior](../12-sistema/00-sistema.md) · [Inicio](../README.md) · [Seguridad](00-seguridad.md) · [Siguiente →](01-auditoria-y-claves-debiles.md)
