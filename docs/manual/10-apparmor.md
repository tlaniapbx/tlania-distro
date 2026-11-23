# AppArmor

Tlania deja AppArmor tal como lo distribuye Debian 13: habilitado, con los perfiles de serie, y
**sin ningún perfil propio en modo enforce** en esta alfa. Ningún servicio de la central (Apache,
PHP-FPM, MariaDB, Postfix, Asterisk) queda confinado, así que AppArmor no debería bloquear nada de
Tlania. No lo desactive: no hace falta.

## Comprobar

```sh
cat /sys/module/apparmor/parameters/enabled            # Y
aa-status                                              # perfiles cargados; "0 processes have profiles defined."
ps -eZ | grep -E "apache2|php-fpm|mariadbd|master"      # todos "unconfined"
journalctl -k -b | grep -i "apparmor.*DENIED"          # (sin salida)
```

En un servidor Debian 13 recién instalado, con todo el conjunto de servicios de Tlania, se
observaron 3 perfiles en modo enforce (los de `lsb_release` y `nvidia_modprobe`), ninguno de un
servicio de la central, ningún proceso confinado y ninguna línea `DENIED`.

## Si aparece una denegación

Una línea `apparmor="DENIED"` en el journal del kernel que nombre un programa de Tlania es un
error de esta alfa. Infórmelo en el gestor de incidencias de
[tlania-distro](https://github.com/tlaniapbx/tlania-distro/issues) con:

- la línea completa del journal (`journalctl -k -b | grep -i "apparmor.*DENIED"`);
- la salida de `aa-status`;
- qué estaba haciendo (página de la interfaz web, llamada, comando);
- la versión: `cat /etc/tlania-release`.

## En contenedores

Dentro de un contenedor sin privilegios AppArmor no está disponible (`aa-status` no existe allí).
Las comprobaciones de esta página solo tienen sentido en una máquina física o virtual.
