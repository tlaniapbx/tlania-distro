# S-DB — MariaDB 11.8 trixie defaults vs the Tlania bootstrap; odbc-mariadb DSN

## Status
**DONE (2026-11-21).** Every hypothesis measured in `tl13-base-1` after ENV-docker steps 1-5. Observed output below; scratch objects dropped afterwards and root restored to socket auth before S-WEB reused the container.

Executed (in `tl13-base-1`):
```
mariadb -e "SELECT VERSION(); SHOW CREATE USER root@localhost; SELECT @@sql_mode, @@character_set_server, @@collation_server, @@innodb_strict_mode, @@default_storage_engine, @@socket"
dpkg -L odbc-mariadb | grep -E '\.so|odbcinst'; cat /etc/odbcinst.ini; command -v mysql mysqldump mariadb pidof; ls -l /sbin/pidof
```

## Question
What are the trixie defaults (root auth plugin, `sql_mode`, charset/collation, InnoDB strict) and which statements of the framework and tlaniaPBX bootstrap fail or behave differently? Where is the `odbc-mariadb` driver and does a DSN work with `isql`?

## What the bootstrap does [read]
- **Root authentication** — `tlania-firstboot/tlania-admin-passwords:544`: `new PDO('mysql:host=localhost', 'root', <old password or NULL>)`, run as OS root; `:198-222` runs scripts with `mariadb -u root` and `MYSQL_PWD`. `tlaniaPBX/framework/install_amp:1665` connects through PEAR DB/mysqli as `--dbuser=root` with an empty password (docker-init: "relies on root over unix_socket").
- **Root password** — `tlania-admin-passwords:514`: `GRANT USAGE ON *.* TO root@localhost IDENTIFIED BY '<pw>'`; `:490-496` reads `mysql.user.authentication_string` / `Password`.
- **Application user** — `install_amp:881,894`: `GRANT ... ON asterisk.* / asteriskcdrdb.* TO 'asteriskuser'@'localhost' IDENTIFIED BY '<pw>'` (creates the user implicitly); `tlania-admin-passwords:725-733` the same form.
- **Schema** — `install_amp:1678-1679` `CREATE DATABASE asterisk` / `asteriskcdrdb` (no charset clause); `:1820-1823` loads `SQL/newinstall.sql`, `cdr_mysql_table.sql`, `cel_table.sql` statement by statement (all tables declare `CHARSET=utf8mb4`; `cdr_mysql_table.sql` has one `0000-00-00 00:00:00` default).
- **Module schemas** — `tlania-framework/additionals/usr/bin/tlania-dbprocess:361` runs `mysql -uroot [-p<pw>] <db> < file`, `:261` `mysqldump`, `:549` `/sbin/pidof mariadbd mysqld`.
- **ODBC** — `tlaniaPBX/framework/libtlaniapbx.install.php:1475-1489`: driver = first existing of `/usr/lib64/libmaodbc.so`, `/usr/lib/libmaodbc.so`, `/usr/lib64/mariadb/libmaodbc.so`, else the name `MariaDB`; socket = first existing of `/var/lib/mysql/mysql.sock`, `/run/mysqld/mysqld.sock`.

## Observed output (hypotheses 1-7)

### Server defaults
```
VERSION(): 11.8.9-MariaDB-0+deb13u1 from Debian
CREATE USER for root@localhost: CREATE USER `root`@`localhost`
    IDENTIFIED VIA mysql_native_password USING 'invalid' OR unix_socket
@@sql_mode: STRICT_TRANS_TABLES,ERROR_FOR_DIVISION_BY_ZERO,NO_AUTO_CREATE_USER,NO_ENGINE_SUBSTITUTION
@@character_set_server: utf8mb4    @@collation_server: utf8mb4_uca1400_ai_ci
@@innodb_strict_mode: 1    @@default_storage_engine: InnoDB
@@socket: /run/mysqld/mysqld.sock
```

### H1 — root password statement (breaks socket auth; candidate fix works)
```
$ mariadb -e "GRANT USAGE ON *.* TO root@localhost IDENTIFIED BY 'sp1keRoot';"   # tlania-admin-passwords:514 form
rc=0
$ mariadb -e "SHOW CREATE USER root@localhost\G"     # as root, no password
ERROR 1045 (28000): Access denied for user 'root'@'localhost' (using password: NO)
$ MYSQL_PWD=sp1keRoot mariadb -e "SHOW CREATE USER root@localhost\G"
CREATE USER `root`@`localhost` IDENTIFIED BY PASSWORD '*A7D2650A...'   # unix_socket GONE
```
The statement succeeds and **drops `unix_socket` from root@localhost**, locking out every socket-authenticated root consumer (debian-start, logrotate, package upgrades, and the bootstrap's own NULL connect). Candidate fix measured:
```
$ MYSQL_PWD=sp1keRoot mariadb -e "ALTER USER root@localhost IDENTIFIED VIA unix_socket OR mysql_native_password USING PASSWORD('sp1keRoot');"
rc=0
$ mariadb -e 'SELECT "socket auth works";'                     # as root, no password
socket auth works
$ MYSQL_PWD=sp1keRoot mariadb -e 'SELECT "password auth works";'
password auth works
```
Confirmed in practice: S-WEB's real `tlania-admin-passwords --cli init` ran the old `GRANT USAGE` form and left root password-only (socket connect denied) — same failure mode.

### H2 — implicit user creation via `GRANT ... IDENTIFIED BY` (works)
```
$ mariadb -e "GRANT ALL ON spike_h2.* TO 'spikeuser'@'localhost' IDENTIFIED BY 'sp1kePw';"
rc=0
$ mariadb -e "SHOW CREATE USER spikeuser@localhost\G"
CREATE USER `spikeuser`@`localhost` IDENTIFIED BY PASSWORD '*95CEF616...'
$ MYSQL_PWD=sp1kePw mariadb -u spikeuser -e 'SELECT current_user();'
spikeuser@localhost
```
`NO_AUTO_CREATE_USER` is active in `sql_mode` but does not apply: it only refuses a `GRANT` that would create a user *without* authentication data, and every product statement carries `IDENTIFIED BY` (a bare `GRANT` to a new user would fail); `install_amp:881,894` and `tlania-admin-passwords:725-733` work unchanged.

### H3 — `0000-00-00 00:00:00` default (accepted)
```
$ mariadb -e "CREATE DATABASE spike_h3; CREATE TABLE spike_h3.cdr (calldate DATETIME NOT NULL DEFAULT '0000-00-00 00:00:00', src VARCHAR(80)) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;"
rc=0
SHOW CREATE TABLE → `calldate` datetime NOT NULL DEFAULT '0000-00-00 00:00:00'
```
`NO_ZERO_DATE` is not in the default `sql_mode`, so `cdr_mysql_table.sql` loads unchanged.

### H4 — `CREATE DATABASE` without charset (no mismatch)
```
CREATE DATABASE spike_h4 → default_character_set_name=utf8mb4, default_collation_name=utf8mb4_uca1400_ai_ci
CREATE TABLE spike_h4.t (...) DEFAULT CHARSET=utf8mb4 → table_collation=utf8mb4_uca1400_ai_ci
join-mismatch-check: same_collation=1
```
In 11.8 the default collation of utf8mb4 **is** `uca1400_ai_ci`, so server-default databases and the tables' explicit `CHARSET=utf8mb4` agree; no collation mismatch in joins between `asterisk`/`asteriskcdrdb` tables. (Old imported tables carrying `utf8mb4_general_ci` explicitly are Phase 18's problem, not the bootstrap's.)

### H5 — strict mode identical to the alma10 line
```
$ docker run --rm --name sdb-alma10-cmp tlania/base:alma10   # fresh throwaway, never an existing container
VERSION(): 11.8.8-MariaDB            (EL10, mariadb11.8 stream)
@@sql_mode: STRICT_TRANS_TABLES,ERROR_FOR_DIVISION_BY_ZERO,NO_AUTO_CREATE_USER,NO_ENGINE_SUBSTITUTION
@@character_set_server: utf8mb4  @@collation_server: utf8mb4_uca1400_ai_ci
@@default_storage_engine: InnoDB  @@innodb_strict_mode: 1
```
Identical to trixie on every measured variable → no behavioral difference between the lines for the PBX inserts. (A `--read-only` throwaway could not boot — systemd needs a writable rootfs even with tmpfs mounts, it exited 255 immediately — so the comparison ran in a normal ephemeral `--rm` container: fresh, unique name, layer discarded, no existing alma10 container or image touched.)

### H6 — client binary names (all present in mariadb-client)
```
mysql /usr/bin/mysql            mysqldump /usr/bin/mysqldump
mariadb /usr/bin/mariadb        mariadb-dump /usr/bin/mariadb-dump
dpkg -S /usr/bin/mysqldump → mariadb-client
```
No separate compat package needed; `tlania-dbprocess`'s `mysql`/`mysqldump` calls work with the base image's `--no-install-recommends` set.

### H7 — `/sbin/pidof` (absolute path fails; plain `pidof` works)
```
/sbin → usr/sbin (merged /usr)
ls: cannot access '/sbin/pidof': No such file or directory
/usr/bin/pidof -> ../sbin/killall5
$ /sbin/pidof mariadbd → 127 not found
$ pidof mariadbd → 42 (rc=0)
```
`tlania-dbprocess:549` must use `pidof` (or `/usr/bin/pidof`), not `/sbin/pidof` — platform item.

### ODBC — driver path and DSN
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
`install_odbc_ini()`'s path probes all miss on trixie and its fallback **name** `MariaDB` does not exist (`MariaDB Unicode` does) → the generated `res_odbc.conf`/`odbc.ini` would fail. Fix: probe `/usr/lib/x86_64-linux-gnu/odbc/libmaodbc.so` and fall back to the driver name `MariaDB Unicode`.

## Result
**Established.** Defaults: root = `mysql_native_password USING 'invalid' OR unix_socket`, `sql_mode` with strict + `NO_AUTO_CREATE_USER` (harmless here: every product `GRANT` that creates a user carries `IDENTIFIED BY`), utf8mb4/`uca1400_ai_ci`, InnoDB strict on, socket `/run/mysqld/mysqld.sock`. Bootstrap behaviour: H2, H3, H4, H6 all pass unchanged; two real defects found — H1 (root statement kills socket auth) and H7 (`/sbin/pidof` path) — plus the ODBC driver name fallback. Strict mode/charset are identical to the already-working alma10 line (H5).

## Decision
No D-number of this spike's own changes; D22/D23/D30 unaffected. **Two platform items for T14.1** (confirmed failures with fixes): (1) `tlania-admin-passwords:514` must use `ALTER USER root@localhost IDENTIFIED VIA unix_socket OR mysql_native_password USING PASSWORD('<pw>')` instead of `GRANT USAGE ... IDENTIFIED BY` (both auth paths proven working); (2) `tlania-dbprocess:549` must use `pidof` instead of `/sbin/pidof`. Third item: `install_odbc_ini()` must probe `/usr/lib/x86_64-linux-gnu/odbc/libmaodbc.so` and use the driver name `MariaDB Unicode` (a working DSN over `/run/mysqld/mysqld.sock` is proven with `isql`). No `mariadb.conf.d` override is needed (H3/H4 pass with stock defaults).

## Follow-ups for Phases 14-15
- T14.1: the three fixes above (root statement, pidof path, ODBC driver path/name); also note the socket order in `install_odbc_ini()` is fine (`/var/lib/mysql/mysql.sock` missing on trixie is harmless because `/run/mysqld/mysqld.sock` is the second probe).
- Phase 15: no `mariadb.conf.d/90-tlania.cnf` required by any measured default; revisit only if the lab battery finds an insert the PBX makes that strict mode rejects (H5 says that would fail identically on alma10, which it does not).
