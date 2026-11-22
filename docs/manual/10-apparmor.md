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
observaron 3 perfiles en modo enforce (`lsb_release`, `nvidia_modprobe`), ninguno de ellos de un
servicio de la central, ningún proceso confinado y ninguna línea `DENIED`.

## Si aparece una denegación

Una línea `apparmor="DENIED"` en el journal del kernel que nombre un programa de Tlania es un
error de esta alfa. Infórmelo en el gestor de incidencias del repositorio `tlania-distro` con:

- la línea completa del journal (`journalctl -k -b | grep -i "apparmor.*DENIED"`);
- la salida de `aa-status`;
- qué estaba haciendo (página de la interfaz web, llamada, comando);
- la versión: `cat /etc/tlania-release`.

## En contenedores

Dentro de un contenedor sin privilegios AppArmor no está disponible (`aa-status` no existe allí).
Las comprobaciones de esta página solo tienen sentido en una máquina física o virtual.

## Fuentes

| Dato o comando | Fuente |
|---|---|
| AppArmor como lo distribuye Debian, sin perfil de Tlania en enforce en la alfa | `odd/tasks/tlania-debian13.md` D32 |
| Comandos y resultados (`enabled = Y`, 3 perfiles en enforce, 0 procesos confinados, servicios `unconfined`, 0 DENIED) | `docs/debian/spikes/S-APPARMOR.md:22-69,75-85` |
| AppArmor no disponible en un contenedor sin privilegios | `docs/debian/spikes/S-APPARMOR.md:15-16` |
| Asterisk sin perfil de serie (compilación propia) | `docs/debian/spikes/S-APPARMOR.md:84-85` |
| Conteo de `apparmor="DENIED"` en la validación | `tlaniaPBX/tests/real-server/10_platform.sh:6,31-63` |
| Gestor de incidencias de `tlania-distro` | `tlania-release/src/tlania.origins:3` (`Bugs:`) |
| `/etc/tlania-release` | `tlania-config_helpers/platform/platform.d/debian13.conf:102` |

## Marcadores pendientes

| Marcador | Lo completa |
|---|---|
| `ps -eZ` y la búsqueda de `DENIED` repetidas con la pila completa, incluido `tlania-asterisk` | T19.2 (etapa 10 de la batería) |
