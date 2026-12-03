# MariaDB 11.8 en trixie: valores por defecto frente al bootstrap de Tlania; DSN de odbc-mariadb

## Estado
**HECHO (2026-11-21).** Todas las hipótesis se midieron en `tl13-base-1` después de los pasos 1-5 de ENV-docker. Salida observada abajo; los objetos temporales se eliminaron después y root volvió a la autenticación por socket antes de que la prueba de la pila web (`S-WEB.md`) reutilizara el contenedor.

Ejecutado (en `tl13-base-1`):
```
mariadb -e "SELECT VERSION(); SHOW CREATE USER root@localhost; SELECT @@sql_mode, @@character_set_server, @@collation_server, @@innodb_strict_mode, @@default_storage_engine, @@socket"
dpkg -L odbc-mariadb | grep -E '\.so|odbcinst'; cat /etc/odbcinst.ini; command -v mysql mysqldump mariadb pidof; ls -l /sbin/pidof
```

## Pregunta
¿Cuáles son los valores por defecto de trixie (plugin de autenticación de root, `sql_mode`, charset/collation, InnoDB strict) y qué sentencias del bootstrap del framework y de tlaniaPBX fallan o se comportan distinto? ¿Dónde está el driver `odbc-mariadb` y funciona un DSN con `isql`?

## Qué hace el bootstrap [read]
- **Autenticación de root**: `tlania-firstboot/tlania-admin-passwords:544`: `new PDO('mysql:host=localhost', 'root', <old password or NULL>)`, ejecutado como root del sistema operativo; `:198-222` ejecuta scripts con `mariadb -u root` y `MYSQL_PWD`. `tlaniaPBX/framework/install_amp:1665` se conecta mediante PEAR DB/mysqli como `--dbuser=root` con contraseña vacía (docker-init: "relies on root over unix_socket").
- **Contraseña de root**: `tlania-admin-passwords:514`: `GRANT USAGE ON *.* TO root@localhost IDENTIFIED BY '<pw>'`; `:490-496` lee `mysql.user.authentication_string` / `Password`.
- **Usuario de la aplicación**: `install_amp:881,894`: `GRANT ... ON asterisk.* / asteriskcdrdb.* TO 'asteriskuser'@'localhost' IDENTIFIED BY '<pw>'` (crea el usuario de forma implícita); `tlania-admin-passwords:725-733` usa la misma forma.
- **Esquema**: `install_amp:1678-1679` `CREATE DATABASE asterisk` / `asteriskcdrdb` (sin cláusula de charset); `:1820-1823` carga `SQL/newinstall.sql`, `cdr_mysql_table.sql`, `cel_table.sql` sentencia por sentencia (todas las tablas declaran `CHARSET=utf8mb4`; `cdr_mysql_table.sql` tiene un valor por defecto `0000-00-00 00:00:00`).
- **Esquemas de módulos**: `tlania-framework/additionals/usr/bin/tlania-dbprocess:361` ejecuta `mysql -uroot [-p<pw>] <db> < file`, `:261` `mysqldump`, `:549` `/sbin/pidof mariadbd mysqld`.
- **ODBC**: `tlaniaPBX/framework/libtlaniapbx.install.php:1475-1489`: driver = el primero que exista de `/usr/lib64/libmaodbc.so`, `/usr/lib/libmaodbc.so`, `/usr/lib64/mariadb/libmaodbc.so`, si no el nombre `MariaDB`; socket = el primero que exista de `/var/lib/mysql/mysql.sock`, `/run/mysqld/mysqld.sock`.

## Salida observada (hipótesis 1-7)

### Valores por defecto del servidor
```
VERSION(): 11.8.9-MariaDB-0+deb13u1 from Debian
CREATE USER for root@localhost: CREATE USER `root`@`localhost`
    IDENTIFIED VIA mysql_native_password USING 'invalid' OR unix_socket
@@sql_mode: STRICT_TRANS_TABLES,ERROR_FOR_DIVISION_BY_ZERO,NO_AUTO_CREATE_USER,NO_ENGINE_SUBSTITUTION
@@character_set_server: utf8mb4    @@collation_server: utf8mb4_uca1400_ai_ci
@@innodb_strict_mode: 1    @@default_storage_engine: InnoDB
@@socket: /run/mysqld/mysqld.sock
```

### H1 — sentencia de contraseña de root (rompe la autenticación por socket; la corrección candidata funciona)
```
$ mariadb -e "GRANT USAGE ON *.* TO root@localhost IDENTIFIED BY 'sp1keRoot';"   # tlania-admin-passwords:514 form
rc=0
$ mariadb -e "SHOW CREATE USER root@localhost\G"     # as root, no password
ERROR 1045 (28000): Access denied for user 'root'@'localhost' (using password: NO)
$ MYSQL_PWD=sp1keRoot mariadb -e "SHOW CREATE USER root@localhost\G"
CREATE USER `root`@`localhost` IDENTIFIED BY PASSWORD '*A7D2650A...'   # unix_socket GONE
```
La sentencia tiene éxito y **elimina `unix_socket` de root@localhost**, lo que deja fuera a todos los consumidores de root autenticados por socket (debian-start, logrotate, actualizaciones de paquetes y la propia conexión con NULL del bootstrap). Corrección candidata medida:
```
$ MYSQL_PWD=sp1keRoot mariadb -e "ALTER USER root@localhost IDENTIFIED VIA unix_socket OR mysql_native_password USING PASSWORD('sp1keRoot');"
rc=0
$ mariadb -e 'SELECT "socket auth works";'                     # as root, no password
socket auth works
$ MYSQL_PWD=sp1keRoot mariadb -e 'SELECT "password auth works";'
password auth works
```
Confirmado en la práctica: el `tlania-admin-passwords --cli init` real de la prueba de la pila web ejecutó la forma antigua `GRANT USAGE` y dejó a root solo con contraseña (conexión por socket denegada): el mismo modo de fallo.

### H2 — creación implícita de usuario con `GRANT ... IDENTIFIED BY` (funciona)
```
$ mariadb -e "GRANT ALL ON spike_h2.* TO 'spikeuser'@'localhost' IDENTIFIED BY 'sp1kePw';"
rc=0
$ mariadb -e "SHOW CREATE USER spikeuser@localhost\G"
CREATE USER `spikeuser`@`localhost` IDENTIFIED BY PASSWORD '*95CEF616...'
$ MYSQL_PWD=sp1kePw mariadb -u spikeuser -e 'SELECT current_user();'
spikeuser@localhost
```
`NO_AUTO_CREATE_USER` está activo en `sql_mode` pero no aplica: solo rechaza un `GRANT` que crearía un usuario *sin* datos de autenticación, y todas las sentencias del producto llevan `IDENTIFIED BY` (un `GRANT` sin más a un usuario nuevo fallaría); `install_amp:881,894` y `tlania-admin-passwords:725-733` funcionan sin cambios.

### H3 — valor por defecto `0000-00-00 00:00:00` (aceptado)
```
$ mariadb -e "CREATE DATABASE spike_h3; CREATE TABLE spike_h3.cdr (calldate DATETIME NOT NULL DEFAULT '0000-00-00 00:00:00', src VARCHAR(80)) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;"
rc=0
SHOW CREATE TABLE → `calldate` datetime NOT NULL DEFAULT '0000-00-00 00:00:00'
```
`NO_ZERO_DATE` no está en el `sql_mode` por defecto, así que `cdr_mysql_table.sql` carga sin cambios.

### H4 — `CREATE DATABASE` sin charset (sin discrepancia)
```
CREATE DATABASE spike_h4 → default_character_set_name=utf8mb4, default_collation_name=utf8mb4_uca1400_ai_ci
CREATE TABLE spike_h4.t (...) DEFAULT CHARSET=utf8mb4 → table_collation=utf8mb4_uca1400_ai_ci
join-mismatch-check: same_collation=1
```
En 11.8 la collation por defecto de utf8mb4 **es** `uca1400_ai_ci`, así que las bases de datos con los valores por defecto del servidor y el `CHARSET=utf8mb4` explícito de las tablas coinciden; no hay discrepancia de collation en los joins entre tablas de `asterisk`/`asteriskcdrdb`. (Las tablas antiguas importadas que lleven `utf8mb4_general_ci` de forma explícita son problema de la migración de datos, no del bootstrap.)

### H5 — modo estricto idéntico al de la línea alma10
```
$ docker run --rm --name sdb-alma10-cmp tlania/base:alma10   # fresh throwaway, never an existing container
VERSION(): 11.8.8-MariaDB            (EL10, mariadb11.8 stream)
@@sql_mode: STRICT_TRANS_TABLES,ERROR_FOR_DIVISION_BY_ZERO,NO_AUTO_CREATE_USER,NO_ENGINE_SUBSTITUTION
@@character_set_server: utf8mb4  @@collation_server: utf8mb4_uca1400_ai_ci
@@default_storage_engine: InnoDB  @@innodb_strict_mode: 1
```
Idéntico a trixie en todas las variables medidas → ninguna diferencia de comportamiento entre las líneas para los inserts de la PBX. (Un contenedor desechable con `--read-only` no pudo arrancar: systemd necesita un rootfs escribible incluso con montajes tmpfs y salió de inmediato con 255; así que la comparación se hizo en un contenedor efímero normal con `--rm`: nuevo, nombre único, capa descartada, sin tocar ningún contenedor ni imagen alma10 existente.)

### H6 — nombres de los binarios cliente (todos presentes en mariadb-client)
```
mysql /usr/bin/mysql            mysqldump /usr/bin/mysqldump
mariadb /usr/bin/mariadb        mariadb-dump /usr/bin/mariadb-dump
dpkg -S /usr/bin/mysqldump → mariadb-client
```
No hace falta un paquete de compatibilidad aparte; las llamadas a `mysql`/`mysqldump` de `tlania-dbprocess` funcionan con el conjunto `--no-install-recommends` de la imagen base.

### H7 — `/sbin/pidof` (la ruta absoluta falla; `pidof` a secas funciona)
```
/sbin → usr/sbin (merged /usr)
ls: cannot access '/sbin/pidof': No such file or directory
/usr/bin/pidof -> ../sbin/killall5
$ /sbin/pidof mariadbd → 127 not found
$ pidof mariadbd → 42 (rc=0)
```
`tlania-dbprocess:549` debe usar `pidof` (o `/usr/bin/pidof`), no `/sbin/pidof`: punto de plataforma.

### ODBC — ruta del driver y DSN
```
$ dpkg -L odbc-mariadb | grep '\.so'
/usr/lib/x86_64-linux-gnu/odbc/libmaodbc.so            # none of the three probed paths
$ odbcinst -q -d
[MariaDB Unicode]                                      # the only registered driver name
$ isql -v badname spike <pw>    # DSN with "Driver = MariaDB" (install_odbc_ini's fallback name)
[IM002][unixODBC][Driver Manager]Data source name not found and no default driver specified
$ printf '[tl13test]\nDriver = MariaDB Unicode\nServer = localhost\nSocket = /run/mysqld/mysqld.sock\nDatabase = mysql\n' > /etc/odbc.ini
$ echo 'select version(), current_user();' | isql -v tl13test spike sp1kePw2
| Connected! | ... | 11.8.9-MariaDB-0+deb13u1 from Debian | spike@localhost |
```
Ninguna de las rutas que prueba `install_odbc_ini()` existe en trixie y su **nombre** alternativo `MariaDB` no existe (`MariaDB Unicode` sí) → el `res_odbc.conf`/`odbc.ini` generado fallaría. Corrección: probar `/usr/lib/x86_64-linux-gnu/odbc/libmaodbc.so` y usar como alternativa el nombre de driver `MariaDB Unicode`.

## Resultado
**Establecido.** Valores por defecto: root = `mysql_native_password USING 'invalid' OR unix_socket`, `sql_mode` con strict + `NO_AUTO_CREATE_USER` (inofensivo aquí: todo `GRANT` del producto que crea un usuario lleva `IDENTIFIED BY`), utf8mb4/`uca1400_ai_ci`, InnoDB strict activado, socket `/run/mysqld/mysqld.sock`. Comportamiento del bootstrap: H2, H3, H4 y H6 pasan sin cambios; se encontraron dos defectos reales, H1 (la sentencia de root anula la autenticación por socket) y H7 (ruta `/sbin/pidof`), más la alternativa de nombre del driver ODBC. El modo estricto y el charset son idénticos a los de la línea alma10, que ya funciona (H5).

## Decisión
Esta prueba no cambia ninguna decisión de diseño; no afecta a la elección de Debian 13, al uso de paquetes de Debian sin modificar ni a la pila de correo. **Dos puntos de plataforma para el port a Debian** (fallos confirmados con corrección): (1) `tlania-admin-passwords:514` debe usar `ALTER USER root@localhost IDENTIFIED VIA unix_socket OR mysql_native_password USING PASSWORD('<pw>')` en lugar de `GRANT USAGE ... IDENTIFIED BY` (ambos caminos de autenticación probados); (2) `tlania-dbprocess:549` debe usar `pidof` en lugar de `/sbin/pidof`. Tercer punto: `install_odbc_ini()` debe probar `/usr/lib/x86_64-linux-gnu/odbc/libmaodbc.so` y usar el nombre de driver `MariaDB Unicode` (un DSN funcional sobre `/run/mysqld/mysqld.sock` está probado con `isql`). No hace falta ninguna sustitución en `mariadb.conf.d` (H3/H4 pasan con los valores por defecto de serie).

## Pendientes
- Port a Debian: las tres correcciones anteriores (sentencia de root, ruta de pidof, ruta/nombre del driver ODBC); además, el orden de sockets de `install_odbc_ini()` es correcto (que falte `/var/lib/mysql/mysql.sock` en trixie es inofensivo porque `/run/mysqld/mysqld.sock` es la segunda opción probada).
- Empaquetado: ningún valor por defecto medido exige un `mariadb.conf.d/90-tlania.cnf`; revisarlo solo si la batería del laboratorio encuentra un insert de la PBX que el modo estricto rechace (la hipótesis 5 indica que fallaría igual en AlmaLinux 10, y no falla).
