# Procedimiento manual de instalación → responsable futuro

Fuente: `tlaniaPBX/docs/modernization/install-el10/00..12` y `selinux.md` (2026-11-20). Una fila por bloque de comandos; los bloques que solo muestran la salida de un programa o un mensaje de error figuran como "salida" (sin comando, sin responsable). Responsables: **pkg** (scriptlet de un paquete, con nombre), **release** (`tlania-release`), **ks** (`%post` del kickstart / netinstall), **firstboot** (primer arranque), **docs** (red del laboratorio o solo verificación; se queda en el manual), **eliminado** (no hace falta por diseño).

| # | Bloque (archivo:línea) | Qué hace | Responsable |
|---|---|---|---|
| 1 | 00-servidor.md:18 | comprobar el sistema operativo, SELinux, firewalld, los repositorios, y alcanzar Remi/asterisk.org | docs (comprobación previa a la instalación); la ISO funciona sin red, así que las líneas de alcance solo aplican a netinstall |
| 2 | 00-servidor.md:31 | `mkdir /root/issabel-install` | eliminado (ya no hay directorio de trabajo con RPM) |
| 3 | 01-repositorios.md:3 | epel-release, crb, remi-release, `module enable php:remi-8.5` | release (archivos de repositorio EPEL + CRB, Requires `epel-release`) + ks (`dnf config-manager --set-enabled crb`); PHP: los paquetes `php8.4-*` de AppStream los instala ks/netinstall (decisión revisada), Remi no se configura |
| 4 | 01-repositorios.md:15 | verificar repolist/módulo | docs |
| 5 | 01-repositorios.md:28 | salida del fallo de descarga de pjproject | salida |
| 6 | 01-repositorios.md:46,55 | diagnosticar IPv6 sin Internet | docs (red del laboratorio) |
| 7 | 01-repositorios.md:63 | precedencia IPv4 de `gai.conf`, quitar el tarball vacío | docs (red del laboratorio; clase d en handmade.md) |
| 8 | 02-asterisk.md:7 | dependencias de construcción, descarga + sha256 de Asterisk 24.0.0, descarga previa de pjproject, configure/menuselect, `make install` | pkg `tlania-asterisk` (`%build` con el mismo configure/menuselect; tarballs en el SRPM) |
| 9 | 02-asterisk.md:38 | `make samples`, `make install-logrotate`, usuario `asterisk`, `chown`, `/etc/systemd/system/asterisk.service` | pkg `tlania-asterisk`: muestras como `%config(noreplace)`, archivo de logrotate corregido, sysusers.d `asterisk` uid/gid 990 (hoy también en el framework), propiedad con `%attr`, unidad en `/usr/lib/systemd/system` |
| 10 | 02-asterisk.md:79 | salida: ASTdb falla sin etiquetas | salida |
| 11 | 02-asterisk.md:89 | `restorecon -R` de los directorios de Asterisk | pkg `tlania-asterisk` `%post` (`restorecon` de sus rutas; rpm fija las etiquetas de los archivos empaquetados) |
| 12 | 02-asterisk.md:97 | `systemctl enable --now asterisk`, verificación de versión y módulos | pkg `%systemd_post` + preset (`tlania-release` distribuye `90-tlania.preset`); la verificación pasa a la comparación de módulos |
| 13 | 03-rpms.md:11,27 | `git archive` + `rpmbuild` de los 19 componentes | eliminado en el servidor (los construye la integración continua) |
| 14 | 03-rpms.md:49,59 | salida: advertencias de construcción / lista de resultados | salida |
| 15 | 04-base.md:10 | instalar `mariadb11.8-server`, `enable --now mariadb` | pkg framework `Requires(pre): mariadb-server-any` (ya existe, framework.spec:27) + `systemctl enable mariadb` (spec:242); la lista de paquetes del kickstart fija `mariadb11.8-server` |
| 16 | 04-base.md:21 | `dnf install` de framework, firstboot, config_helpers | grupo de paquetes del ks / metapaquete `tlania` |
| 17 | 04-base.md:43 | `systemctl enable --now php-fpm httpd` | pkg framework (`systemctl enable`) + preset |
| 18 | 04-base.md:51,58 | salida: Smarty 500 y AVC | salida |
| 19 | 04-base.md:69 | `semanage permissive -a httpd_t/asterisk_t` (solo depuración) | eliminado (selinux.md: ningún dominio permisivo en el estado final) |
| 20 | 05-tlaniapbx.md:6 | comprobar que asterisk y mariadb están activos, `dnf install issabelPBX` | ks / metapaquete; el propio `install_amp` es el paso de `%posttrans`/firstboot |
| 21 | 05-tlaniapbx.md:14 | salida de install_amp | salida |
| 22 | 05-tlaniapbx.md:31 | verificar la marca `/installamp`, los módulos habilitados y el plan de marcado | prueba de la verificación de la instalación |
| 23 | 06-contrasenas.md:15 | generar las contraseñas de MariaDB y de admin, `issabel-admin-passwords --cli init` | firstboot (interactivo o con archivo de respuestas) |
| 24 | 06-contrasenas.md:26 | salida | salida |
| 25 | 06-contrasenas.md:39 | verificar el inicio de sesión web y el resumen criptográfico de la contraseña | prueba (prueba de instalación y validación final) |
| 26 | 07-modulos.md:15,24 | salida + comprobar que no hay archivos del repositorio Issabel de EL8 | eliminado (tlania-release distribuye solo el repositorio de Tlania; se elimina el código del repositorio Issabel) |
| 27 | 07-modulos.md:33 | `dnf install` de los 15 RPM de módulos en orden | metapaquete `tlania` (Requires de cada componente) + ks; el orden lo resuelven Requires(pre)/(post) |
| 28 | 07-modulos.md:57 | salida: páginas 83/83 | prueba |
| 29 | 08-reinicio.md:6 | reiniciar, comprobar que cada servicio está activo | prueba (instalación y validación final); servicios habilitados por los paquetes + preset |
| 30 | 08-reinicio.md:21,31 | salida: SIGHUP de firstboot corregido | salida |
| 31 | 10-firewall.md:7,15 | salida: sin web desde fuera mientras firewalld corre | salida |
| 32 | 10-firewall.md:28 | leer las reglas predeterminadas del firewall | docs |
| 33 | 10-firewall.md:42 | activar el firewall de Issabel desde la interfaz (desactiva firewalld) | firstboot (activar el firewall del producto en el mismo paso que las contraseñas, para que el equipo nunca quede abierto) o ks (`firewall --disabled` + habilitar `issabel-firewall`); se decide en firstboot |
| 34 | 10-firewall.md:51 | verificar que firewalld esté inactivo, `table inet issabel` | prueba |
| 35 | 11-troncal-gxw410x.md (todo) | troncal del laboratorio hacia el GXW4104 | docs (laboratorio; la troncal `gw160` y `trunk2` son clase d) |
| 36 | 12-pruebas-modulos.md (todo) | baterías funcionales | prueba (validación final) |
| 37 | selinux.md:27 | `semodule -i issabel.cil`, `bin_t` de php-fpm/asterisk, restorecon | pkg framework `%post` (ya existe, spec:327-339) |
| 38 | selinux.md:71,83 | verificar enforcing, sin permisivo, etiquetas, llamada de prueba | prueba |
| 39 | selinux.md:95 | comandos de depuración | docs |

Filas sin responsable: 0. Filas cuyo responsable es un scriptlet de paquete: 8, 9, 11, 12 (tlania-asterisk); 15, 17, 20, 22 (framework e issabelPBX); 23, 33 (firstboot); 37 ya está empaquetada.

Vacíos encontrados al hacer el mapa (se agregaron a la fase de empaquetado):
- Fila 3: la habilitación de la secuencia PHP 8.4 de AppStream corresponde al kickstart y a las instrucciones de netinstall, no a un paquete.
- Fila 33: hoy activar el firewall de Issabel es un paso manual en la interfaz; en una instalación nueva desde la ISO el equipo no debe quedarse sin firewall. Responsable: firstboot.
