# Auditoría de scriptlets: sustituir `issabel-*` por `tlania-*` mediante Obsoletes

Alcance: los scriptlets de los paquetes RPM que se sustituyen al migrar de los paquetes `issabel-*`
a los `tlania-*`. Entradas: los archivos spec en la etiqueta `pre-rename` (= `main` HEAD de cada
repositorio el 2026-11-21) y los scriptlets de los RPM que ejecuta la máquina virtual de referencia
(la lista de paquetes de la máquina de referencia, volcados con `rpm -qp --scripts --triggers
--filetriggers`). Cuando difieren, se indica más abajo.

Resultado: **15 de los 21 paquetes de componentes destruyen estado cuando se sustituyen** (14 con
los scriptlets de la rpmdb de la máquina virtual; firstboot ganó su `%preun` después de construir
esa máquina virtual) (los `%preun`/`%postun` antiguos se ejecutan con `$1 = 0`). Reproducido en un
contenedor: menús 84 → 13, filas de ACL 216 → 42, base de datos `meetme` de MariaDB eliminada, el
conjunto de reglas de nftables desaparecido, 4 unidades deshabilitadas, el pool de PHP-FPM devuelto
a `apache`. Este es el caso en ROJO que la versión puente (la que se instala primero para proteger
el estado, véase la sección 4) debe convertir en VERDE.

## 1. Orden de la transacción (observado, rpm 4.19.1.1 / dnf 4 en AlmaLinux 10)

Sonda (retirada junto con el puente de migración para EL; recupérela del commit 047cb3c):
`scriptlet_order_probe.sh` (paquetes que solo hacen eco: `probe-oldfw`, `probe-oldmod` que requiere
oldfw, `probe-newfw`/`probe-newmod` con `Obsoletes` + `Provides`, además de triggers y file
triggers). Orden observado de un `dnf install probe-newfw probe-newmod`:

| # | Scriptlet | `$1` | Qué ve |
|---|---|---|---|
| 1 | `%pretrans` nuevo (de cada paquete nuevo, antes que cualquier otra cosa) | 1 | solo archivos antiguos y entradas antiguas de la rpmdb; los archivos nuevos aún no existen |
| 2 | `%pre` nuevo → desempaquetado → `%post` nuevo, por cada paquete nuevo en orden de dependencias (primero el framework, luego los módulos) | 1 | archivos nuevos de los paquetes instalados hasta ese momento; todos los archivos antiguos siguen ahí |
| 3 | `%triggerin` nuevo sobre paquetes ya instalados | — | — |
| 4 | `%filetriggerun` antiguo, `%triggerun` antiguo | — | — |
| 5 | **`%preun` antiguo**, borrado de sus archivos, **`%postun` antiguo**, por cada paquete antiguo en orden inverso de dependencias (primero los módulos, el framework al final) | **0** | todos los archivos nuevos instalados; el framework (con auxiliares como `issabel-menuremove`) sigue en disco mientras se borran los módulos |
| 6 | `%posttrans` nuevo | 1 | todos los paquetes antiguos ya eliminados |
| 7 | `%transfiletriggerpostun`, `%transfiletriggerin` | — | — |

Consecuencias:
- Cada `%preun`/`%postun` antiguo se ejecuta con `$1 = 0` (el nombre del paquete desaparece), es
  decir, toma su rama de *desinstalación*, y se ejecuta **después** del `%post` nuevo: todo lo que el
  paquete nuevo escribió bajo un nombre compartido (id de menú, nombre de unidad, línea de
  configuración) lo deshace el antiguo.
- El `%pretrans` del paquete nuevo es el único punto que ve el estado antiguo intacto (se copia,
  nunca se mueve); el `%posttrans` es el primer punto en el que ya no puede ejecutarse ningún
  scriptlet antiguo (donde corresponde ejecutar la finalización de la migración, `--finish`).
- Los scriptlets antiguos viven en la rpmdb del sistema instalado: solo una compilación más
  reciente de `issabel-*` (la versión puente, instalada antes mediante una actualización normal)
  puede reemplazarlos.

## 2. Por paquete (spec:línea en `pre-rename`; VM = el scriptlet del RPM de la máquina virtual)

Leyenda: **S** seguro al sustituir · **D** destructivo al sustituir · **U** actúa también en actualizaciones (`$1=1/2`).

### issabel-framework (`tlania-framework/issabel-framework.spec`)
| Scriptlet | Acción | `$1` | Clase |
|---|---|---|---|
| `%pre` :205-226 | `preversion_framework.info` en `/usr/share/issabel/module_installer`; `groupadd`/`useradd asterisk` si faltan | cualquiera | S |
| `%post` :235-408 | habilita mariadb/httpd; comenta `User/Group apache` en httpd.conf :258-259 y `php_value session.save_path` en php.conf :262; llave de pbxapi :271; `issabel-dbprocess install/update` :273-298; `chown -R asterisk /var/www/html` :300; `amportal restart` :303-307; `issabel_version_release` en settings.db :311-316; `rm templates_c` :319; ruta de `issabel.ini` :322; SELinux `semodule -i issabel.cil` + fcontexts `bin_t` e `issabel_f2b_exec_t` :330-340; `timezone.ini` :345-354; www.conf `user/group asterisk` + ruta de sesión :359-366; reinicio de httpd :367-397; `issabel-menumerge` :400; chmod de logrotate :403-404; `--ensure-jwt-secret` :406-408 | 1/2 | S (para el paquete antiguo nunca vuelve a ejecutarse) |
| `%preun` :411-420 | `semanage fcontext -d` de php-fpm/asterisk/issabel-f2b-nft, **`semodule -r issabel`**, restorecon | 0 | **D** (SELinux: la interfaz gráfica y Asterisk vuelven a quedar confinados; no es observable en el contenedor, véase la sección 3) |
| `%preun` :422 | revierte `#php_value session.save_path` de php.conf | **cualquiera** | **D** y **U**: se ejecuta también en cada actualización, después de que el `%post` nuevo lo volvió a modificar |
| `%preun` :423-427 | www.conf de vuelta a `user/group = apache`, ruta de sesión `/var/lib/php/session` | 0 | **D** (observado) |
| `%preun` :430-431 | revierte `User/Group apache` de httpd.conf | **cualquiera** | **D** y **U** (observado; inofensivo solo mientras conf.d/issabel.conf siga fijando `User asterisk` más adelante) |
| `%preun` :433-436 | `issabel-dbprocess delete` (acl, menu, samples, settings: no hay SQL en `delete/`) | 0 | S (no hace nada) |
| `%transfiletriggerin -- /var/www/html` :441-442 | `try-reload-or-restart php-fpm` | — | S |

### issabel-framework-themes-extra: sin scriptlets (S).

### issabel-firstboot (`tlania-firstboot/issabel-firstboot.spec`)
| `%post` :73-130 | habilita `issabel-firstboot`/`amportal-reload` (`$1=1`), enlaces SysV (`$1=2`), marcador `pending` si no hay `mysqlrootpwd` :84-86, cola SQL de compatibilidad :91-93, `/etc/issabel.conf` + `cyrususerpwd` :97-130 | 1/2 | S |
|---|---|---|---|
| `%preun` :132-135 | `systemctl disable issabel-firstboot amportal-reload` | 0 | **D** (`amportal-reload.service` está habilitado en la máquina virtual) — **no está en el RPM de la VM** (5.0.0-6 no tiene `%preun`/`%postun`), se agregó después; la compilación puente lo incluirá, por lo que debe protegerse |
| `%postun` :137-138 | daemon-reload | cualquiera | S |
| `%posttrans` :140-145 | `--drop-implicit-remote-root` | — | S (solo el nuevo) |

### issabel-config_helpers: `%post` :36 vacío (S).

### issabelPBX (`tlaniaPBX/issabelPBX.spec`)
| `%pretrans -p <lua>` :83-101 | elimina el `/etc/cron.hourly/issabelPBX` de el8 que escribía retrieve_conf | — | S |
|---|---|---|---|
| `%post` :103-104 | chmod de logrotate | 1/2 | S |
| `%posttrans` :106-147 | `install_amp` o marcador `/installamp` | — | S, pero **U**: en el paquete renombrado no debe volver a ejecutar `install_amp --installdb` sobre la base de datos migrada antes de que corra la migración de tablas (orden por corregir en la finalización de la migración) |
Sin `%preun`/`%postun`: S. Su borrado elimina `/usr/src/issabelPBX` y los archivos web cuyas rutas se renombran (contenido del paquete).

### issabel-pbx (`tlania-pbx/issabel-pbx.spec`)
| `%pre` :114-119, `%post` :121-156 | preversion; menumerge; dbprocess; installer.php; recarga del plan de marcado; vsftpd; `menuremove endpoints_batch`; daemon-reload | 1/2 | S |
|---|---|---|---|
| `%preun` :160 | `disable --now festival.service` (mismo nombre de unidad tras el renombrado) | 0 | **D** |
| `%preun` :164 | `issabel-menuremove pbxconfig` | 0 | **D** |
| `%preun` :167 | `issabel-dbprocess delete` → `setup/db/delete/meetme/1_meetme.sql` = **`DROP DATABASE meetme`** | 0 | **D** (observado); si MariaDB está caído, el SQL queda en cola en `/var/spool/issabel-mysqldbscripts/meetme_delete.sql` y se ejecuta en el siguiente primer arranque (destrucción diferida) |
| `%postun` :170-171 | daemon-reload | cualquiera | S |

### issabel-system (`tlania-system/issabel-system.spec`)
| `%pre` :126-131, `%post` :133-162 | preversion; menumerge; dbprocess; dahdi genconf; reescritura del cron de automatic_backup :159-162 | 1/2 | S |
|---|---|---|---|
| `%preun` :171 | `issabel-menuremove system` | 0 | **D** |
| `%preun` :174 | dbprocess delete (sin SQL) | 0 | S |

### issabel-security (`tlania-security/issabel-security.spec`)
| `%pre` :133-138, `%post` :140-210 | menumerge; dbprocess; installer.php; propiedad/cuarentena de jail.d :166-183; anonymoussip; certificado de asterisk; habilita `issabel-firewall`, `issabel-portknock`, fail2ban :195-198; `$1=2`: `fwconfig --load`, `fb_client migrate`, reinicio de fail2ban :200-210 | 1/2 | S (**U**: la auditoría de jail.d pone en cuarentena toda entrada de jail.d que no sea de root en cada ejecución) |
|---|---|---|---|
| `%preun` :214 | `disable --now issabel-portknock.service` | 0 | **D** (observado) |
| `%preun` :215 | `disable issabel-firewall.service` | 0 | **D** (observado) |
| `%preun` :217 | **`nft delete table inet issabel`** (reglas y bloqueos) | 0 | **D** (observado: equipo sin firewall; `issabel-firewall.service` sigue reportando `active`) |
| `%preun` :221, :224 | `menuremove security`; dbprocess delete (sin SQL) | 0 | **D** / S |
| `%postun` :227-228 | daemon-reload | cualquiera | S |

### issabel-email_admin (`tlania-email_admin/issabel-email_admin.spec`)
| `%pre` :129-134, `%post` :136-175 | sysusers; menumerge; dbprocess; installer.php; `issabel-email-config install/upgrade` (ediciones en sitio de main.cf/imapd/cyrus); habilita cyrus/postfix/rsyslog; configuración de webmail | 1/2 | S |
|---|---|---|---|
| `%triggerin -- roundcubemail` :177-179 | configuración de webmail | — | S |
| `%preun` :185, :188 | `menuremove email_admin`; dbprocess delete (sin SQL) | 0 | **D** / S |
| `%preun` :192 | `rm -f /etc/cron.d/vacations /etc/cron.d/checkSpamFolder.cron` (crones que la interfaz gráfica escribe en tiempo de ejecución) | 0 | **D** (no observado: no hay vacaciones ni antispam configurados en el contenedor) |

### issabel-reports :57-81 S · `%preun` :87 `menuremove reports` **D**, :90 dbprocess delete S.
### issabel-agenda :62-82 S · `%preun` :91 `menuremove agenda` **D**, :94 dbprocess delete S.
### issabel-control-panel :47-60 S (instalador solo con `$1=1`) · `%preun` :68 `menuremove control_panel` **D**.
### issabel-extras :42-46 S · `%preun` :54 `menuremove extras` **D**.
### issabel-my_extension :49-63 S (`menuremove myextension` de un id antiguo) · `%preun` :71 `menuremove my_extension` **D**.

### issabel-endpointconfig2 (`tlania-endpointconfig2/issabel-endpointconfig2.spec`)
| `%pre` :123-128, `%post` :130-175 | menumerge; se elimina el id antiguo; dbprocess; pjsip_notify.conf; fcontext de SELinux `/tftpboot` `tftpdir_rw_t` :159-163; habilita tftp.socket, recarga httpd | 1/2 | S |
|---|---|---|---|
| `%preun` :184, :187 | `menuremove endpoint_configurator`; dbprocess delete (sin SQL) | 0 | **D** / S |
| `%postun` :191-200 | `semanage fcontext -d '/tftpboot(/.*)?'`; try-restart de tftp, recarga httpd | 0 | **D** (elimina la regla que el `%post` nuevo acaba de agregar; no es observable sin SELinux) |

### issabel-storage (`tlania-storage/issabel-storage.spec`)
| `%post` :63-73 | menumerge; `%systemd_post storage.path storage.service`; inicia storage.path | 1/2 | S |
|---|---|---|---|
| `%preun` :78 | `menuremove storage` | 0 | **D** |
| `%preun` :80 | `%systemd_preun storage.path storage.service` = `systemctl --no-reload disable --now` (`remove-system-units` de systemd-update-helper) — **los nombres de unidad no contienen "issabel": el paquete renombrado incluye las mismas unidades** | 0 | **D** (observado) |
| `%postun` :82-83 | `%systemd_postun` | cualquiera | S |

### issabel-geoip (`tlania-geoip/issabel-geoip.spec`)
| `%post` :81-91 | `%systemd_post` + inicia el timer | 1/2 | S |
|---|---|---|---|
| `%preun` :93-94 | `%systemd_preun issabel-geoip-update.timer/.service` → disable --now | 0 | **D** (observado; el estado habilitado no pasa a la unidad renombrada) |
| `%postun` :96-98 | marca el reinicio en la actualización | ≥1 | S |

### issabel-packetbl (`tlania-packetbl/issabel-packetbl.spec`)
| `%post` :53-82 | `%systemd_post packetbl.service`; bloque de jail.local; RBL desactivado; sysconfig; recarga de fail2ban | 1/2 | S |
|---|---|---|---|
| `%preun` :84-85 | `%systemd_preun packetbl.service` → disable --now; mismo nombre de unidad tras el renombrado | 0 | **D** (packetbl no está habilitado en la máquina virtual, de modo que allí no hay pérdida observable) |
| `%postun` :87-91 | reinicio en la actualización; recarga de fail2ban al borrar | cualquiera | S |

### issabel-prosody-auth `%post` :50-92 S (certificado, roster, habilita prosody con `$1=1`) · `%postun` :94-95 try-restart de prosody S.
### issabel-portknock: sin scriptlets (S); su unidad `issabel-portknock.service` la habilita o deshabilita issabel-security.
### tlania-asterisk (`tlania-asterisk/tlania-asterisk.spec`): no se renombra y nunca se sustituye. `%pre` :208-212 sysusers, `%post` :214-224, `%triggerin -- httpd-filesystem` :226-227 S; `%preun` :229-230 `%systemd_preun asterisk.service` (solo en un borrado real), `%postun` :232-233 reinicio en la actualización (**U**: Asterisk se reinicia en cada actualización de tlania-asterisk).

`issabel-dbprocess delete` (`tlania-framework/additionals/usr/bin/issabel-dbprocess:186-200`) solo ejecuta `setup/db/delete/<db>/*.sql`; el único que hay en `pre-rename` es el de `meetme` de pbx. `issabel-menuremove` (`additionals/usr/bin/issabel-menuremove`) elimina el subárbol del menú y sus recursos y permisos de ACL (`deleteMenu` de `paloSantoMenu.class.php`); particularidad observada: sube al padre mientras el nodo sea hijo único, por lo que **no se puede eliminar el último menú de nivel superior que queda** (por eso sobrevivió el árbol de PBX, que se borra al final).

## 3. Reproducción del caso ROJO (observada el 2026-11-21)

`obsoletion_red.sh RPM_DIR OUT_DIR` (retirado junto con el puente de migración para EL; commit 047cb3c) en `tlania-sysd:el10` (AlmaLinux 10 +
systemd, privilegiado), EPEL + CRB + Remi `php:remi-8.5`, los 20 RPM de componentes con los NEVRA
exactos de la VM (issabelPBX 2.12.0-22 y system 5.0.0-25 reconstruidos desde el HEAD del espacio de
trabajo congelado de PBX, el resto desde `<home>/rpms-issabel-final`) + tlania-asterisk 24.0.0-2,
instalados como estaba la VM (install-el10/04 → 05 install_amp en `%posttrans` → 06 `--cli init` →
07 módulos → 10 firewall activo). Stubs (`make_stub_specs.py`): `tlania-<x>` V-(R+1),
`Obsoletes: <old> < V-(R+1)`, `Provides: <old> = V-(R+1)`, sin scriptlets, cada ruta antigua como
`%ghost` (los archivos antiguos permanecen, de modo que solo se vean los efectos de los
scriptlets). Un solo `dnf install` de los 20 stubs: rc 0, 33-39 s.

| Categoría | Antes | Después | Causa (spec:línea) |
|---|---|---|---|
| filas `menu` de menu.db | 84 | 13 (71 perdidas) | `menuremove` de 11 módulos |
| filas de acl.db (todas las tablas de permisos) | 216 | 42 | igual; `acl_resource` 76 → 12, `acl_group_permission` 106 → 18, `acl_module_privileges` 16 → 6, `acl_module_group_permissions` 18 → 6 |
| bases de datos de MariaDB | 9 | 8 (`meetme` eliminada, 5 tablas) | pbx :167 |
| unidades habilitadas | 41 | 37: `issabel-firewall`, `issabel-portknock`, `issabel-geoip-update.timer`, `storage.path` | security :214-215, geoip :94, storage :80 |
| unidades activas | — | `issabel-portknock`, `storage.path`, `issabel-geoip-update.timer` detenidas | igual |
| nftables | `table inet issabel`, 78 líneas de reglas | sin tabla, 0 líneas | security :217 |
| líneas de configuración | httpd.conf `#User/#Group apache`, php.conf `#php_value session.save_path`, www.conf `user/group = asterisk`, session-asterisk | todas revertidas a apache | framework :422-431 |
| archivos (md5, 8279 rutas) | — | 4 modificados: php.conf, www.conf, acl.db, menu.db | igual |
| archivos SQLite, cron.d, cola del primer arranque, .rpmsave | — | sin cambios | — |
| SELinux | — | no observable (host sin SELinux, `selinuxenabled` falso) | framework :411-420, endpointconfig2 :193 — verificar en la VM o en un ensayo con QEMU |

Control negativo (`CONTROL=1`, dos instantáneas sin transacción): 15/15 categorías PASS, de modo
que las aserciones solo fallan ante un daño real. `samples.db` se excluye (lo escribe el muestreador
del panel).

## 4. Qué debe proteger la versión puente

Una función compartida, con el mismo texto en cada spec, como primera línea del cuerpo de cada
scriptlet protegido: `[ -e /var/lib/tlania/migrating ] && exit 0` (la salida solo omite la rama de
desinstalación antigua; rpm sigue eliminando los archivos). Proteja estos scriptlets en las
compilaciones puente de `issabel-*`:

| Paquete | Protección | Líneas en `pre-rename` |
|---|---|---|
| framework | todo el `%preun` (también las reversiones independientes de `$1`) | :410-436 |
| firstboot | `%preun` | :132-135 |
| pbx | `%preun` | :158-168 |
| system, reports, agenda | `%preun` | system :167-175, reports :83-91, agenda :87-95 |
| security | `%preun` | :212-225 |
| email_admin | `%preun` | :181-193 |
| endpointconfig2 | `%preun` y `%postun` | :180-188, :190-200 |
| control-panel, extras, my_extension | `%preun` | :65-69, :51-55, :68-72 |
| storage | `%preun` (menuremove + `%systemd_preun`) | :75-80 |
| geoip, packetbl | `%preun` (`%systemd_preun`) | geoip :93-94, packetbl :84-85 |
| no se necesita | themes-extra, config_helpers, issabelPBX, portknock, prosody-auth; todos los `%postun` de daemon-reload/try-restart | — |

A tener en cuenta para el renombrado y para la propia versión puente:
- La versión puente se instala mediante una **actualización** normal: el `%preun` del framework
  antiguo se ejecuta con `$1=1` después del `%post` de la versión puente, y sus reversiones
  independientes de `$1` (:422, :430-431) deshacen otra vez php.conf y httpd.conf (comportamiento
  actual en cada actualización del framework). La versión puente no puede cambiar el scriptlet al
  que reemplaza; debe mover esas reversiones bajo `$1 -eq 0` para que la siguiente transacción (la
  sustitución) no lo repita, y su prueba debe verificar los dos archivos después de la actualización
  a la versión puente.
- Los paquetes renombrados tampoco deben reutilizar sin protección el texto del `%preun` antiguo:
  un simple `dnf remove tlania-x` debe conservar la limpieza actual (la fija la prueba «sin
  marcador» de la versión puente).
- Las unidades sin "issabel" en el nombre (`storage.path/.service`, `packetbl.service`,
  `festival.service`, `amportal-reload.service`) las comparten el paquete antiguo y el nuevo: sin la
  protección, el `%systemd_preun` antiguo deshabilita la unidad del paquete nuevo.
- `install_amp` en el `%posttrans` del paquete renombrado se ejecuta mientras existe el marcador:
  debe esperar a la migración de tablas o ejecutarse después de `--finish`.
- Si MariaDB está caído durante la transacción, `meetme_delete.sql` queda en cola para el siguiente
  primer arranque: `--prepare` debe revisar la cola y `--finish` debe eliminar cualquier
  `*_delete.sql` que haya quedado allí.

## Reproducción
Las sondas (`tests/upgrade/scriptlet_order_probe.sh`, `obsoletion_red.sh`, `obsoletion_red_inside.sh`,
`make_stub_specs.py`) pertenecían al puente de migración para EL y se eliminaron; están en el
commit 047cb3c de tlania-distro.
