# Cambios hechos a mano en la VM de referencia

Capturado el 2026-11-20 en <retired reference VM> (solo lectura). Datos en bruto: `handmade-raw/` (`owners.txt`, `rpmVa-*.txt`, `unowned.txt`, `diffs/` contra el archivo original extraído del paquete instalado), `selinux-cil/`, `logrotate.txt`.

Clases: (a) escrito por un scriptlet o auxiliar de un paquete (correcto; sigue funcionando tras el renombre si el scriptlet se renombra con él); (b) edición manual que debe pasar a un paquete; (c) ajuste del instalador o del primer arranque; (d) solo del laboratorio; (e) defecto.

## Archivos de configuración cambiados respecto a su paquete (`rpm -Va`, resumen criptográfico)

| Archivo | Paquete propietario | Cambio | Escrito por | Clase | Acción |
|---|---|---|---|---|---|
| `/etc/httpd/conf/httpd.conf` | httpd-core | `#User apache` / `#Group apache` | framework.spec:258 (`sed` de `%post`) | a | — (solo renombrar) |
| `/etc/httpd/conf.d/php.conf` | php-fpm (Remi) | `#php_value session.save_path` | framework.spec:262 | a | — |
| `/etc/php-fpm.d/www.conf` | php-fpm (Remi) | usuario y grupo asterisk, `listen.acl_users = asterisk,apache`, ruta de sesiones `session-asterisk` | framework.spec:359-363 | a | — (comprobar con el php-fpm 8.4 de AppStream: mismo nombre de archivo) |
| `/etc/odbc.ini` | unixODBC | DSN `asterisk`, `MySQL-asteriskcdrdb` | install_amp de issabelPBX (issabelPBX.spec:27) | a | mover install_amp a los paquetes |
| `/etc/postfix/main.cf` | postfix | inet_interfaces all, transporte virtual lmtp, restricciones, `smtp_tls_CAfile =` vacío | `postfix-main.settings` de email_admin / issabel-email-config | a | — ; `virtual_mailbox_domains = guitest.invalid` es dato de prueba (d, se elimina al limpiar la VM) |
| `/etc/postfix/master.cf` | postfix | tubería spamfilter, servicio `submission` | issabel-email-config / spamconfig de email_admin | a | — |
| `/etc/sasl2/smtpd.conf` | postfix | auxprop sasldb | issabel-email-config:179-180 | a | — |
| `/etc/imapd.conf` | cyrus-imapd | virtdomains, auxprop, altnamespace, autocreate | `imapd.settings` de email_admin | a | — ; `servername/defaultdomain: example.com` es el valor predeterminado de la interfaz (c: lo fija quien administra) |
| `/etc/cyrus.conf` | cyrus-imapd | `#issabel-disabled:` http/https | issabel-email-config de email_admin | a | renombrar la marca `#issabel-disabled:` (la migración sigue leyendo la marca anterior) |
| `/etc/fail2ban/jail.d/issabel.conf` | issabel-security | `ignoreip += <production-pbx> <lab-vm-3>` | interfaz de security (`fb_client`) | d (lista blanca del laboratorio fijada desde la interfaz) | — |
| `/etc/selinux/targeted/contexts/files/file_contexts.local` | selinux-policy-targeted (salida de libsemanage) | `/tftpboot(/.*)?` tftpdir_rw_t | endpointconfig2.spec:160 | a | — |
|  |  | `/usr/libexec/issabel-f2b-nft` issabel_f2b_exec_t | framework.spec:337 | a | — |
|  |  | `/usr/bin/php-fpm` bin_t, `/usr/bin/asterisk` bin_t | bucle de `%post` de framework.spec:327-333 (selinux.md:27-31 documenta ese `%post`) | a | — (tlania-asterisk debe conservar `/usr/bin/asterisk` en la misma ruta, o la regla debe seguirla) |
| `/etc/chrony.conf` | chrony | `server _gateway iburst` en lugar del pool | Anaconda ("These servers were defined in the installation") | c | el kickstart decide el NTP; nada que empaquetar |
| `/etc/gai.conf` | glibc | preferencia IPv4 | a mano, red del laboratorio | d | — |

Archivo que no es de configuración y cambió: `/var/log/issabel/audit.log` (un registro; es lo esperado).

## Archivos que ningún paquete posee (411; los relevantes)

| Ruta | Creado por | Clase | Acción |
|---|---|---|---|
| `/etc/asterisk/*` (219 archivos, más `backup/` con 14) | `make samples` de Asterisk + `install_amp` de issabelPBX + configuraciones generadas | b | declarar como `%config(noreplace)` en tlania-asterisk y en el paquete de issabelPBX |
| `/etc/systemd/system/asterisk.service` | **manual**, `install-el10/02-asterisk.md` | b | mover la unidad a `/usr/lib/systemd/system`, desde el RPM |
| `/etc/logrotate.d/asterisk` | `make install-logrotate` de Asterisk, con etiqueta incorrecta | b + e | empaquetar en tlania-asterisk y corregir (véase abajo) |
| `/usr/lib/systemd/system/issabel-firstboot.service`, `amportal-reload.service` | los escribe el `%post` de firstboot (issabel-firstboot.spec:65-108) en lugar de distribuirlos | b | distribuirlos en el paquete de firstboot |
| `/etc/rc.d/rc[2-5].d/S66issabel-firstboot` | `%post` de firstboot (chkconfig) | b | eliminar los enlaces SysV |
| `/etc/sudoers.d/issabel` | `%post` de framework.spec (generado, no está en `%files`) | b | distribuir como `%config` 0440 o `%ghost` |
| `/etc/cron.d/vacations` | `%post` de email_admin | b | distribuir en el paquete |
| `/etc/php.d/timezone.ini` | `%post` del framework | b | `%ghost %config(noreplace)` |
| `/etc/postfix/network_table`, `virtual.lmdb`, `main.cf.issabel-orig` | `%post` de email_admin / postmap | a (`.issabel-orig` se renombra con el mapa de renombre) | renombrar |
| `/etc/pki/tls/certs/localhost.crt`, `private/localhost.key` | `generate_self_signed.sh` de firstboot | c | — |
| `/etc/pki/tls/certs/postfix.pem`, `private/postfix.key` | configuración de email_admin (certificado para submission) | a | — |
| `/etc/pki/prosody/issabel.{key,crt}` | `%post` de prosody-auth | a | renombrar a tlania.* (la migración los mueve) |
| `/etc/sasl2/sasldb2` | email_admin (base de datos de cyrus-sasl) | a | — |
| `/etc/systemd/system/{mysql,mysqld}.service`, `default.target`, `dbus*.service`, `ctrl-alt-del.target`, `*.wants/*` | enlaces simbólicos de systemd (enable/alias) | a (sistema operativo) | — |
| claves de host de ssh, conexiones de NetworkManager, `/etc/sysconfig/{network,kernel,anaconda}`, `/etc/pki/prosody`… estado del sistema operativo | instalación del sistema operativo | c | — |

## Restos que se eliminan al limpiar la VM (sin cambios aquí)
`/var/www/db/settings.db.bak-*`, `settings_2026Nov18_210350`, `settings.db.bak-dedupe`; dato de prueba `virtual_mailbox_domains = guitest.invalid`.

## Hallazgos para la fase de endurecimiento
- Existe la cuenta `root@%` de MariaDB (root se acepta desde cualquier host).
- `/var/www/db` tiene modo 0777.

## Módulos locales de SELinux

| Módulo (prioridad 400) | Contenido | Origen | Decisión |
|---|---|---|---|
| `issabel` | 20 líneas: tipo `issabel_f2b_exec_t`, transición de fail2ban a unconfined_service_t | `additionals/usr/share/issabel/selinux/issabel.cil` del framework: idéntico al del repositorio (diff sin comentarios: vacío) | integrar: se queda en la política del paquete; se renombra a `tlania` con migración |
| `extra_binsbin` | filecon `/usr/bin/smartd` fsdaemon_exec_t | **scriptlet de `selinux-policy-targeted` de AlmaLinux** (su `%posttrans` crea y luego quita `active/modules/400/extra_*`) | no es nuestro: dejarlo al sistema operativo, nunca distribuirlo ni quitarlo |
| `extra_varrun` | filecon `/run/pasta.pid`, `/run/smartd.pid` | igual, `selinux-policy-targeted` | no es nuestro |

Las reglas `bin_t` para `/usr/bin/php-fpm` y `/usr/bin/asterisk` ya las fija el `%post` del framework (spec:327-333); no queda nada manual en SELinux.

## Causa raíz del fallo de logrotate
1. `/etc/logrotate.d/asterisk` tiene modo 0644 pero etiqueta `asterisk_etc_t` (se esperaba `etc_t`, según `matchpathcon`); la política no tiene `allow logrotate_t asterisk_etc_t:file read` (sesearch vacío) y la denegación es dontaudit, por lo que `ausearch` no muestra nada. Causa: lo instaló `make install-logrotate` de Asterisk (el archivo copiado conserva la etiqueta de su origen). → "failed to open config file asterisk: Permiso denegado".
2. `/var/log/asterisk` es 0775 asterisk:asterisk y ninguna de las dos configuraciones tiene `su`, así que se omite cada archivo ("parent directory has insecure permissions").
3. `issabelpbx.log` coincide dos veces (el glob `*.log` de `asterisk` y `issabelpbx.logrotate`) → "duplicate log entry", se omite el segundo archivo.
4. Los registros propios de Asterisk `full`, `messages`, `security` (logger_logfiles_additional.conf) no tienen el sufijo `.log` y nunca se rotan (`full` 29 MB, `messages` 16 MB después de 2 días).

Corrección: tlania-asterisk distribuye `/etc/logrotate.d/asterisk` (etiqueta tomada de la política, `restorecon` en `%post`) con `su asterisk asterisk` y `create 0640 asterisk asterisk`, que cubre `full messages security queue_log *.log` pero excluye `issabelpbx.log` (nombres explícitos, no `*.log`); `issabelpbx.logrotate` recibe `su asterisk asterisk`. Prueba: `logrotate -d` no imprime ningún `error:` y `systemctl start logrotate` sale con 0.
