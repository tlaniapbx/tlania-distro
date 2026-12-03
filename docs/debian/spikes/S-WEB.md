# Pila web: Apache como www-data + pool de php-fpm `tlania` como asterisk

## Estado
**HECHO (2026-11-21).** Método ejecutado en `tl13-base-1` (después de los pasos 1-5 de ENV-docker) con copias por rsync de `tlania-framework`/`tlania-firstboot` (rama `debian13`); los repositorios no se tocaron. `s-web-install.sh` terminó sin errores en el primer intento (`tlania-admin-passwords` rc=1 por falta de `saslpasswd2`: esperado sin la pila de correo y tolerado por el script). Se midieron todas las comprobaciones 1-10; queda confirmada la decisión de ejecutar el framework en un pool php-fpm propio como `asterisk`. Se registra abajo un hallazgo de instalación (el `/var/www/html/index.html` de Debian).

## Pregunta
Con Apache como `www-data` y PHP en el pool `tlania` como `asterisk` (solo drop-ins): ¿se muestra el login del framework, puede entrar admin, carga una página de módulo, funcionan las sesiones, la subida de un archivo y la llamada a un helper por `sudo`? ¿Qué necesita leer Apache que pertenezca a asterisk? ¿Es viable como alternativa `User asterisk` en un archivo de conf-enabled?

## Método (ejecutado, comprobaciones exactas)
1. Página de login: `curl -sk -c jar https://127.0.0.1:39443/ | grep -c input_user`
2. Login: `curl -sk -b jar -c jar -d 'input_user=admin&input_pass=<admin-pw>&submit_login=Submit' https://127.0.0.1:39443/index.php -o /dev/null -w '%{http_code}\n'` (nombres de campo confirmados en `themes/tania3/_common/login.tpl`: `input_user`, `input_pass`, `submit_login`)
3. Página de módulo: `curl -sk -b jar 'https://127.0.0.1:39443/index.php?menu=userlist' | grep -ci 'userlist\|admin'`
4. Sesiones: `sudo docker exec tl13-base-1 ls -l /var/lib/php/session-asterisk`
5. Subida: un `/var/www/html/_spike_upload.php` desechable que hace `move_uploaded_file` a `/var/www/backup`, `curl -sk -F f=@/tmp/sweb-upload.txt ...`
6. Helper por sudo: `sudo docker exec -u asterisk tl13-base-1 /usr/bin/tlania-helper applychanges` y lo mismo desde PHP a través del pool (`exec()` en un script desechable); `sudo -l -U asterisk`
7. Legibilidad para Apache: `sudo docker exec -u www-data tl13-base-1 find /var/www/html \( -type f ! -readable -o -type d ! -executable \) | head`
8. Dueños de los procesos: `ps -eo user,args | grep -E 'apache2|php-fpm'`
9. Alternativa: `printf 'User asterisk\nGroup asterisk\n' > conf-available/zz-user.conf; a2enconf zz-user; apache2ctl -t; systemctl restart apache2` → observar y luego revertir.
10. SSE: drop-in presente (`ProxySet flushpackets=auto`), más una sonda de streaming (`text/event-stream`, un evento por segundo, marcas de tiempo de llegada).

## Salida observada (comprobaciones 1-10)
Instalación: `s-web-install.sh 'tl13spikeMysql!' 'tl13spikeAdmin!'` (contraseñas desechables) → `visudo: parsed OK`, confs habilitadas, `Syntax OK`, `s-web-install: done` (rc=0). Efecto secundario medido: el `tlania-admin-passwords --cli init` real del script ejecutó la sentencia `GRANT USAGE` de root y dejó a root solo con contraseña (la hipótesis 1 de la prueba de MariaDB, `S-DB.md`, reproducida en la práctica).

**Hallazgo (hubo que corregirlo antes de la comprobación 1):** `/` servía la *Apache2 Debian Default Page*. El apache2 de Debian trae `/var/www/html/index.html`, y el `DirectoryIndex index.html ...` de `dir.conf` gana sobre el `index.php index.html` que añade nuestra conf. `GET /index.php` funcionaba (200). Corrección aplicada en el contenedor: `rm /var/www/html/index.html` (un archivo normal, no un conffile). El empaquetado debe dar la misma garantía (por ejemplo, que el paquete elimine o sustituya el `index.html` de serie); se registra en Pendientes.

1. Página de login: `grep -c input_user` → **2** (se muestra).
2. POST de login: **302** → `loc=https://127.0.0.1:39443/index.php`; al seguirlo con el jar se muestra el panel (36 coincidencias de menú/panel); la cookie de sesión persiste.
3. Página de módulo (`menu=userlist`): **11** coincidencias de `userlist|admin` (se muestra como el admin autenticado).
4. Sesiones: `drwxrwx--- root asterisk /var/lib/php/session-asterisk`; archivos `asterisk asterisk -rw------- sess_*` (escritos por el pool).
5. Subida: `upload_tmp_dir=(empty) ulsize=1024M` → `stored sweb-upload.txt`; `/var/www/backup/sweb-upload.txt` con dueño **asterisk:asterisk**. Nota: con `upload_tmp_dir` vacío PHP usa `/tmp`, un tmpfs (50 % de la RAM) en este contenedor, frente a `upload_max_filesize = 1024M`; el empaquetado debería fijar un `upload_tmp_dir` respaldado en disco.
6. Helper por sudo:
   - `sudo -l -U asterisk` → `NOPASSWD: /sbin/shutdown`, la regla con expresión regular `/sbin/service ^generic-cloexec ...$` (sudo 1.9.16 la interpreta y la aplica), `/sbin/service tlaniadialer ...`, `NOPASSWD: /usr/sbin/tlania-helper`.
   - Desde la CLI como asterisk: `/usr/bin/tlania-helper applychanges` → `/usr/bin/tlania-helper: 2: [: unexpected operator` y luego **rc=0**: el bashismo salta bajo dash (hallazgo abajo), pero el wrapper igual ejecuta `close-on-exec.pl sudo -u root /usr/sbin/tlania-helper`; el rc=0 silencioso demuestra la elevación (el despachador imprime `Helper script must be invoked as root!` y falla si sudo no elevó; `applychanges` no hace nada sin amportal).
   - Desde PHP a través del pool: `php_user=asterisk rc=0` + la misma línea del bashismo: también funciona desde la web.
7. Legibilidad para Apache: `find` como www-data → **vacío** (ningún archivo ilegible ni directorio sin permiso de ejecución en `/var/www/html`).
8. Dueños de los procesos: `root apache2 (master)`, `www-data apache2` ×2, `root php-fpm (master)`, `asterisk php-fpm: pool tlania` ×2; ningún worker `pool www` (fusión de ENV-docker).
9. Alternativa `User asterisk`: `apache2ctl -t` → `Syntax OK` (gana el último `User`), apache reinicia `active`, los workers pasan a `asterisk`, **pero todo `.php` devuelve 503**: Apache como asterisk no puede conectarse a `/run/php/tlania-fpm.sock` (`listen.owner www-data`, modo 0660; asterisk no está en el grupo www-data). Revertido (`a2disconf zz-user`, reinicio): workers otra vez `www-data`, healthz `ok php=8.4.28 user=asterisk`, página de login 200. La alternativa exigiría además cambiar las ACL del socket y volver a verificar cada supuesto sobre www-data: rechazada.
10. SSE: `conf-enabled/tlania-php-fpm.conf` → `SetHandler "proxy:unix:/run/php/tlania-fpm.sock|fcgi://localhost"`, `<Proxy> ProxySet flushpackets=auto`; `apache2ctl -M` muestra `proxy_fcgi`, `setenvif`, `rewrite`, **`access_compat`** (se respetan los `.htaccess` con `order deny,allow`). Sonda de streaming (`header('Content-Type: text/event-stream')`, `while (ob_get_level()>0) ob_end_clean();`, `echo "data: tick$i\n\n"; flush(); sleep(1);`): marcas de tiempo de llegada **13.111 / 14.112 / 15.112**, un evento por segundo, entrega progresiva a través del proxy. (Nota sobre la sonda: sin vaciar antes los búferes de salida de PHP, `flush()` por sí solo entrega todo al final del script; los endpoints SSE ya usan el idioma correcto. Además, una sonda que repite `ob_flush()` sin vaciar los búferes puede dejar un worker de FPM girando para siempre, porque en este pool `request_terminate_timeout = 0`.)

## Hallazgos de la lectura del código [read], ahora medidos
- Árbol `/var/www/html` legible por todos: **confirmado** (comprobación 7 vacía); `/etc/tlania.conf` `asterisk:asterisk 0600` observado tras la instalación; `/var/www/db` fuera del docroot e ilegible para Apache.
- `.htaccess` necesita `mod_access_compat` + `mod_rewrite`: **confirmado que están cargados**, reglas activas (`tlania-htaccess.conf` habilitado).
- Conflictos de la alternativa `User asterisk`: **medido**; no es solo un conflicto de estilo, deja en 503 toda la pila PHP (comprobación 9).
- Bashismo `==` de `/usr/bin/tlania-helper` bajo dash: **confirmado** (CLI y pool); se pierde el ajuste de TERM pero el exec ocurre igual. Corregir `==` → `=` en el port a Debian.
- Regla de sudoers con `/sbin/service` + expresión regular: **funciona** en trixie (sudo 1.9.16; `sudo -l` lista todas las reglas intactas).
- `posix`/`pcntl` en php8.4-cli: **presentes** (`php -m`).
- Nombres de cliente de `tlania-dbprocess` y `/sbin/pidof`: ver la prueba de MariaDB, `S-DB.md` (la hipótesis 6 está bien, la 7 necesita corrección).
- Nuevo (fuera de la lista de lectura): Debian trae `/var/www/html/index.html`, que oculta `index.php` en `/` (hallazgo anterior); `tlania-admin-passwords --cli init` rompe la autenticación por socket de root en trixie (hipótesis 1 de `S-DB.md`).

## Resultado
**Establecido.** Solo con drop-ins (pool.d, mods-available, conf-available; no se editó ningún conffile de otro paquete) el framework funciona sobre la pila web decidida: el login se muestra y admin se autentica, carga una página de módulo, las sesiones quedan en `/var/lib/php/session-asterisk` con dueño asterisk, el pool escribe las subidas como asterisk, la cadena del helper por sudo eleva desde la CLI y desde PHP, Apache lee todos los archivos estáticos como www-data y SSE transmite de forma progresiva (`flushpackets=auto`). La alternativa `User asterisk` se rechaza por medición (503 por el socket 0660 de www-data). Se encontraron dos defectos para seguimiento (el `index.html` de serie y el bashismo `==` del helper), más los puntos de S-DB; ninguno bloquea esa decisión.

## Decisión
**Pila web confirmada**: Apache `www-data` + pool de php-fpm `tlania` como `asterisk` detrás de `proxy_fcgi`, con el pool `www` de serie neutralizado por el drop-in `zz-`, exactamente como estaba escrita, sin necesidad de alternativa. Queda confirmada también la regla de configurar solo con drop-ins para esta superficie (bastaron).

## Pendientes
- Port a Debian: `/usr/bin/tlania-helper` `==` → `=`; `/sbin/pidof` → `pidof`; las correcciones de `S-DB.md` sobre la sentencia de root y ODBC.
- Empaquetado (paquete tlania-framework): garantizar que `/` sirva la aplicación y no el `index.html` de serie de Debian (el paquete debe eliminar o sustituir `/var/www/html/index.html`); considerar un `upload_tmp_dir` respaldado en disco en el drop-in de ini; los drop-ins de pool/ini/Apache de `docker/base-deb13/files/` son el punto de partida probado.
- El SSE del panel de control de extremo a extremo con el código real del panel queda pendiente (esta prueba no lo cubrió); solo se probó el transporte.
