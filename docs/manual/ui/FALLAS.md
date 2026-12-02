<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Registro de fallas de la interfaz web

Fallas encontradas al probar la interfaz web de Tlania en la ISO con DAHDI (máquina de laboratorio 205). Cada falla lleva los pasos para reproducirla, lo observado, lo esperado, la causa sospechosa con archivo y la reparación propuesta, para corregirla en la próxima ISO. Estados: `abierta`, `reparada` (con la rama), `no reproducible`.

| id | área | página | pasos | observado | esperado | evidencia | causa sospechosa | reparación propuesta | estado |
|---|---|---|---|---|---|---|---|---|---|
| F-001 | PBX | `index.php?menu=pbxadmin` (Configuración PBX) | 1. Entrar como administrador. 2. Abrir Configuración PBX de 3 a 5 veces seguidas en unos minutos. | Cada apertura deja dos líneas `AH01797: client denied by server configuration` en `/var/log/apache2/error.log` (`/var/www/html/admin/index.cgi` e `index.pl`). Fail2Ban las cuenta en la jarra `apache-auth` y **bloquea la dirección del propio administrador durante 12 horas** (pérdida total de acceso web, SSH y ping a la central desde ese equipo). | Abrir la página no debe generar errores ni bloqueos. | Registro de Apache y de Fail2Ban del 2026-12-02, entradas de las 00:02, 00:04 y 00:06 y bloqueo a las 00:06:50. | `/var/www/html/admin/.htaccess` empieza con `Deny from all`. La petición a `/admin/` hace que `mod_dir` sondee los archivos de la lista `DirectoryIndex` de Debian (`index.html index.cgi index.pl index.php ...`); `index.cgi` e `index.pl` no existen pero caen bajo la denegación y producen el error. `tlania.conf` fija `DirectoryIndex index.php index.html` (línea 44), pero no alcanza a `/admin`. | En `tlania-framework`: poner `DirectoryIndex index.php` dentro del `.htaccess` o del bloque `<Directory "/var/www/html/admin">` de `tlania-htaccess.conf`; añadir una prueba (`tlania-framework/tests/web_dropins_test.sh` ya revisa el `DirectoryIndex`). Respaldo: `ignoreregex` en el filtro de Fail2Ban para `AH01797 .*/index\.(cgi\|pl)`. | abierta |
