# SELinux

Tlania funciona con SELinux en modo `enforcing`, sin dominios permisivos. Déjelo así: el paquete
`tlania-framework` instala su propia política (módulo `tlania`) y las pruebas funcionales se
validaron con SELinux activo y sin rechazos nuevos.

## Diseño

| Proceso | Dominio | Por qué |
|---|---|---|
| Apache (`httpd`) | `httpd_t` (confinado) | Es la cara pública; solo sirve archivos y pasa PHP a PHP-FPM |
| PHP-FPM | `unconfined_service_t` | Ejecuta ayudantes como root con `sudo` (red, firewall, servicios, respaldos), escribe bases SQLite y la configuración de Asterisk |
| Asterisk | `unconfined_service_t` | Ejecuta AGI en PHP, sox, sendmail, ODBC y escribe en directorios de la web |
| fail2ban | `fail2ban_t` (confinado) | Su ayudante de baneo corre como servicio no confinado (tipo `tlania_f2b_exec_t`) |
| prosody (XMPP) | `prosody_t` (confinado) | Solo puede leer `/var/www/db/acl.db` para autenticar con las contraseñas web |
| MariaDB, sshd, postfix, cyrus... | los de la distribución | sin cambios |

## Comprobar

```sh
getenforce                                   # Enforcing
semanage permissive -l | grep -E 'httpd_t|asterisk_t' || echo "sin dominios permisivos"
semodule -l | grep -x tlania                 # tlania
ps -eo label,comm | grep -E 'php-fpm|asterisk$' | sort -u
# system_u:system_r:unconfined_service_t:s0 asterisk
# system_u:system_r:unconfined_service_t:s0 php-fpm
ps -eo label,comm | grep -w httpd | sort -u  # system_u:system_r:httpd_t:s0 httpd
```

## Diagnosticar un rechazo

Si algo falla solo con SELinux activo, busque los rechazos (AVC) recientes:

```sh
grep denied /var/log/audit/audit.log | grep -o 'scontext=[^ ]* tcontext=[^ ]* tclass=[a-z_]*' \
    | sort | uniq -c | sort -rn | head
```

Para depurar de forma temporal, en un equipo de pruebas:

```sh
semanage permissive -a httpd_t       # quitar con: semanage permissive -d httpd_t
semodule -DB                         # registrar también los dontaudit; volver: semodule -B
```

No deje ninguno de los dos activo en producción. Si encuentra un rechazo durante el uso normal,
repórtelo con la salida del primer comando.

## Archivos movidos a mano

Un archivo copiado con `mv` conserva su etiqueta anterior y puede quedar inaccesible. Después de
mover archivos a directorios de Tlania o de Asterisk, restaure las etiquetas:

```sh
restorecon -Rv <directorio>
```

## Fuentes

| Dato o comando | Fuente |
|---|---|
| Enforcing sin dominios permisivos; tabla de diseño | `tlaniaPBX/docs/modernization/install-el10/selinux.md:3-21` |
| Módulo instalado por el framework | `install-el10/selinux.md:23-32` |
| Ayudante de fail2ban `*_f2b_exec_t` | `install-el10/selinux.md:15,51-53`; nombre `tlania_f2b_exec_t`: `tlania-distro/rename/map.tsv:75` |
| Comprobaciones | `install-el10/selinux.md:71-79` |
| Diagnóstico y depuración | `install-el10/selinux.md:93-102` |
| `restorecon` tras mover | `odd/tasks/tlania-distro/phase-07-upgrade-migration.md` T7.4 (`restorecon` after move); `install-el10/02-asterisk.md:72` ("restaurar las etiquetas") |
| Módulo `tlania` | `tlania-distro/rename/map.tsv:74` |

## Marcadores pendientes

Ninguno.
