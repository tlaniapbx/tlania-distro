<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Fallas transversales

Fallas que afectan a varias secciones a la vez. Las ramas de reparación están en los repositorios dueños del código y no se han subido a `main`.

| id | área | página | pasos | observado | esperado | evidencia | causa sospechosa | reparación propuesta | estado |
|---|---|---|---|---|---|---|---|---|---|
| F-001 | Transversal | `index.php?menu=pbxadmin` (Configuración PBX) | 1. Entrar como administrador. 2. Abrir Configuración PBX de 3 a 5 veces seguidas en unos minutos. | Cada apertura dejaba dos líneas `AH01797: client denied by server configuration` en el registro de errores de Apache (`/admin/index.cgi` e `index.pl`). Fail2Ban las contaba en la jaula `apache-auth` y **bloqueaba la dirección del propio administrador durante 12 horas** (pérdida total de acceso web, SSH y ping a la central desde ese equipo). | Abrir la página no debe generar errores ni bloqueos. | Registro de Apache y de Fail2Ban del 2026-12-02 (entradas a las 00:02, 00:04 y 00:06 y bloqueo a las 00:06:50). Tras la reparación: 6 aperturas en un minuto sin ninguna línea nueva de `AH01797` y sin bloqueo. | Apache **suma** las directivas `DirectoryIndex` de un mismo contexto en lugar de sustituirlas. La lista de Debian (`index.html index.cgi index.pl index.php ...`) quedaba delante de la nuestra, y `admin/.htaccess` empieza con `Deny from all`: `index.cgi` e `index.pl` no existen, pero caen bajo la denegación y producen el error. `tlania.conf` sí alcanza a `/admin`; la sospecha inicial de que no llegaba era falsa. | `DirectoryIndex disabled` antes de la lista propia, en `additionals/etc/apache2/conf-available/tlania.conf` de `tlania-framework`. Se deja la jaula `apache-auth` como está: protege de escáneres y la causa ya no se produce. | Reparada en la rama `fix/ui-admin-directoryindex` de `tlania-framework` (commit `c964644`), con la comprobación nueva de `tests/web_dropins_test.sh`, que falla sobre `main` y pasa en la rama. Verificada en la central de laboratorio. |
