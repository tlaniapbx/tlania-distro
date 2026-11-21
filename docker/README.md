# Infraestructura Docker de desarrollo y pruebas

Base del nuevo Issabel: **AlmaLinux 10 + PHP 8.5 + MariaDB 11.8 + Asterisk 24** (decisión en `../docs/03-target-decision.md`).

## Imágenes

Las imágenes se construyen en capas: cada una parte de la anterior.

| Imagen | Contenido |
|---|---|
| `issabel/base:alma10` | `almalinux/10-init:10.2` (systemd, x86_64, fijada por digest) + EPEL + CRB + Apache, PHP-FPM, MariaDB, SQLite y bibliotecas de ejecución. Apache y PHP-FPM corren como usuario `asterisk` (uid 5000), igual que en Issabel 5. |
| `issabel/pbx:alma10-ast24.0.0` | Parte de la base y agrega Asterisk compilado desde el código fuente (pjproject incluido, `BUILD_NATIVE` desactivado, sin chan_sip), una unidad systemd y una configuración mínima de prueba. |
| `issabel/framework:alma10` | Parte de `pbx` y agrega `issabel-config_helpers`, `issabel-firstboot` e `issabel-framework`, **compilados con `rpmbuild` desde los spec de `../config_helpers`, `../firstboot` y `../framework` e instalados con `dnf`** (dependencias resueltas, sin `--nodeps`), más la inicialización de contraseñas sin interacción. Se construye desde la rama que esté activa en cada repo (`modernization`). |
| `issabel/issabelpbx:alma10` | Parte de `framework` y agrega issabelPBX, **compilado con `rpmbuild` desde `../issabelPBX/issabelPBX.spec` e instalado con `dnf`** (sin `--nodeps`). `install_amp` necesita Asterisk y MariaDB en marcha, por eso no corre al construir: lo ejecuta `issabel-docker-init` en el primer arranque. |
| `issabel/sipp:v3.8.0` | Generador de llamadas SIPp (no está en EPEL 10; se compila desde el código fuente). |

Las siguientes capas (módulos) se construyen una sobre otra a medida que se porten: `pbxmodule`, `systemmodule`, `myextension`, `reportsmodule`, `securitymodule`, `agendamodule`, `emailmodule`, `endpointconfig`, `smallmodules` y `controlpanel` (`make <capa>`).

## Uso

Si tu usuario no está en el grupo `docker`, agregá `DOCKER="sudo docker"` a cada comando `make`.

```bash
make build        # construye base -> pbx -> framework, sipp e issabelpbx (sin buildx)
make framework    # reconstruye solo la capa framework tras editar ../framework o ../firstboot
make issabelpbx   # reconstruye solo la capa issabelPBX tras editar ../issabelPBX
make up           # levanta el contenedor pbx (systemd como PID 1)
make smoke        # prueba de humo completa
make cli          # consola de Asterisk
make shell        # shell dentro del contenedor
make down         # detiene todo (el contenedor no guarda estado: cada "up" es un primer arranque)
```

Para cambiar versiones o la capa que se ejecuta:

```bash
make build ASTERISK_VERSION=22.12.0                 # otra versión de Asterisk
PHP_STREAM=appstream make build                     # PHP 8.3 de AlmaLinux en lugar de 8.5 (Remi); también remi-8.4
MARIADB_PKG=mariadb make build                      # MariaDB 10.11 en lugar de 11.8
PBX_IMAGE=issabel/pbx:alma10-ast24.0.0 make up      # solo Asterisk, sin framework
PBX_IMAGE=issabel/issabelpbx:alma10 make up         # framework + issabelPBX
```

- Los repositorios del workspace se montan en `/workspace` (solo lectura) dentro de `pbx`.
- Puertos publicados **solo en 127.0.0.1**: web en 18080/18443, SIP en 15060/udp (5060 del contenedor: el `transport-udp` PJSIP, tanto en la imagen `pbx` como con issabelPBX sin `chan_sip`) y 15066/udp (5066, el puerto PJSIP de issabelPBX cuando `chan_sip` está cargado). Se cambian con `PBX_HTTP_PORT`, `PBX_HTTPS_PORT`, `PBX_SIP_PORT` y `PBX_PJSIP_PORT`. Con `DOCKER="sudo docker"` el `Makefile` pasa estas variables a `docker compose` con `env`, porque `sudo` descarta el entorno.

## Interfaz web

- URL: **https://127.0.0.1:18443/** (certificado autofirmado). Entrar directo por HTTPS: el framework redirige HTTP a HTTPS conservando el puerto 18080, y esa redirección no funciona con el mapeo de puertos de Docker.
- Usuario `admin`, contraseña `IssabelDev.2026`. Es la misma clave de root de MariaDB; se cambian con los build args `ISSABEL_ADMIN_PW` e `ISSABEL_MYSQL_PW` (`docker/framework/Dockerfile`). **Son solo de desarrollo.**

## Prueba de humo (`tests/smoke.sh`)

Verifica:

- systemd en estado `running`;
- `httpd`, `php-fpm`, `mariadb` y `asterisk` activos;
- versión de Asterisk y que chan_sip no esté;
- transporte PJSIP UDP (las llamadas SIPp usan el puerto que reporta: 5060 sin `chan_sip`) y plan de marcación con Gosub;
- PHP servido por Apache y ping a MariaDB;
- con la capa framework: `issabel-docker-init` completado, bases SQLite `acl`, `menu` y `settings`, página de login y login de `admin`;
- con la capa issabelPBX: `install_amp` completado, bases `asterisk` y `asteriskcdrdb`, usuario `admin` en `ampusers`, `retrieve_conf` sin errores, ningún `Macro(` en `extensions_additional.conf`, la página de login `/admin/config.php` y una página de administración después del login propio de issabelPBX (`AUTHTYPE=database`; sin el módulo `issabel-pbx` no hay inicio de sesión único con Issabel);
- 20 llamadas SIPp a la extensión 600 y 5 llamadas con audio (RTP) en eco a la 601.

Si falla una prueba de llamadas, la salida de SIPp queda en el directorio temporal que indica el mensaje.

## Estado del framework (rama `modernization`) en EL10 / PHP 8.5

Detalle y evidencia en `../odd/tasks/framework-php85.md`.

**Funciona con `error_reporting=E_ALL` y 0 mensajes de PHP:**

- login y logout;
- todos los menús del framework;
- los formularios de usuarios y grupos.

`php -l` con PHP 8.5 sobre los 333 archivos del framework da 0 hallazgos.

**Librerías actualizadas a su última versión:**

- Smarty 5.8.5, incluido en el repo detrás de `IssabelSmarty`, que es compatible con los módulos;
- Fat-Free 3.9.3;
- php-jwt 7.2.1;
- Parsedown 1.8.0.

**Pendiente:**

| Tema | Estado |
|---|---|
| API REST (`pbxapi`) | El código funciona, pero en este stack responde 500 `Unknown database 'asterisk'`: esa base la crea issabelPBX (la próxima capa) |
| `issabel-admin-passwords` sin issabelPBX | Actualiza `asterisk.ampusers` antes que `acl.db` y se detiene en el primer error, y termina con éxito aunque imprima `FATAL`. `issabel-docker-init` fija la clave web en `acl.db` mientras no exista issabelPBX |
| Firstboot interactivo (`dialog` en tty2) | Desactivado en Docker; se usa `--cli init` |
| `php-jpgraph`, `php-tcpdf` | Sin paquete para EL10. Quedan como `Recommends`; hay que empaquetarlos cuando se porten los módulos con gráficos y PDF (system dashboard, reports, email_stats, callcenter) |
| API: `GET /pbxapi/conferences` (ya existía) | No devuelve las opciones reales de la sala (`options` no está en `list_fields`); en PHP 8 ya no da 500 |
| Seguridad (ya existía) | `pbxapi/models/rest.php` devuelve la clave de AMI en el campo `verbose` cuando falla la conexión; `JWT::$leeway = 720000` (200 h); la depuración de Fat-Free muestra trazas de error al cliente |

## Primer arranque de la capa issabelPBX

`issabel-docker-init` (unidad `issabel-docker-init.service`, después de `mariadb` y `asterisk`) detecta issabelPBX por `/usr/src/issabelPBX/framework/install_amp` y:

1. espera a que Asterisk termine de arrancar;
2. ejecuta `install_amp --dbuser=root --installdb --scripted` con root de MariaDB por `unix_socket` (todavía sin contraseña);
3. ejecuta `issabel-admin-passwords --cli init`, que fija la clave de root de MariaDB y la de `admin`.

La salida queda en el journal (`journalctl -u issabel-docker-init`). Cada paso se salta si ya se hizo (`/var/lib/issabel-docker/issabelpbx-installed` y `mysqlrootpwd` en `/etc/issabel.conf`), así que reiniciar el contenedor no repite la instalación. En la imagen `framework` sola el paso 2 no existe.

`install_amp` reemplaza `/etc/asterisk/*.conf` con sus plantillas. Por eso la configuración de prueba de `asterisk/config/` vive en los archivos `*_custom.conf` que issabelPBX incluye y no sobrescribe: `extensions_custom.conf` (extensiones 600, 601 y 602), `pjsip_custom.conf` (endpoint `sipp`), `manager_custom.conf` (usuario AMI de prueba) y `modules_custom.conf` (módulos que no se cargan). Los `extensions.conf`, `pjsip.conf`, `manager.conf` y `modules.conf` de la imagen `pbx` solo incluyen esos archivos.

## Capa de correo y packetbl (`issabel/emailmodule:alma10`)

`make emailmodule` construye, sobre `issabel/agendamodule:alma10`, los RPM de `../email_admin` (noarch) y `../packetbl` (x86_64, con `dotconf-devel`, `libnetfilter_queue-devel` y `ldns-devel` de CRB/EPEL) y los instala con `dnf` (repositorios el8 desactivados; el build falla si queda algún paquete el8). `issabel-firstboot` viene de las capas anteriores (si cambió, reconstruirlas antes). `issabel-system` se recompila desde `../system` y, si es más nuevo que el de la capa `systemmodule`, se actualiza sin scriptlets (`issabel-systemmodule-init` corre el `%post` nuevo en el primer arranque): así no hace falta reconstruir toda la cadena, que puede fallar cuando los metadatos de dnf de la imagen base quedan viejos tras una versión menor de AlmaLinux (paquetes `el10_2` con 404 en los espejos 10.3). Los `dnf` de esta capa usan `--refresh` por lo mismo. Se ejecuta con el override de seguridad:

```bash
make emailmodule DOCKER="sudo docker"
sudo env PBX_IMAGE=issabel/emailmodule:alma10 docker compose -f compose.yaml -f compose.security.yaml up -d pbx
```

- `issabel-emailmodule-init` corre el `%pre`/`%post` de `issabel-email_admin` en el primer arranque (necesita las bases del framework). Igual que el RPM, solo **habilita** `cyrus-imapd`, `postfix` y `rsyslog`; lo mismo pasa con `issabel-firewall` y `fail2ban` de la capa de seguridad. En el primer arranque quedan inactivos: arrancarlos a mano (`systemctl start cyrus-imapd postfix issabel-firewall fail2ban`) o reiniciar el contenedor.
- `postfix.service.d/docker-nnp.conf` (solo prueba): sin `CAP_SYS_ADMIN`, systemd impone `NoNewPrivileges` a las unidades con `PrivateDevices=`, y el `postdrop` setgid que usa el filtro antispam no puede escribir en `maildrop`. En un host real no pasa.
- Con `fail2ban` activo, la acción `issabelrbl` de packetbl informa las IP públicas baneadas a `https://rbl.issabel.guru` (Internet); desde packetbl 1.0-5 omite las privadas, de loopback, link-local y CGNAT (la red Docker). Para probar sin enviar datos, bloquear la salida (p. ej. una tabla `nft` con `tcp dport { 80, 443 } drop` en `output`). Las listas DNS de `/etc/packetbl/packetbl.conf` también necesitan Internet; para pruebas usar una copia con `blacklist <ip>/32` y sin `whitelist 172.16.0.0/12` (la red Docker es 172.30.0.0/24).
- Docker reutiliza las IP fijas (`--ip`) con otra MAC: el vecino ARP viejo hace fallar la llamada siguiente desde la misma IP. Antes de repetir una prueba desde la misma IP: `ip neigh flush to <ip>` en `pbx`.

## Capa del configurador de teléfonos (`issabel/endpointconfig:alma10`)

`make endpointconfig` construye, sobre `issabel/emailmodule:alma10`, el RPM de `../endpointconfig2` (Endpoint Configurator: aprovisionamiento por TFTP, escaneo de red con `nmap`, motor en Python 3) y lo instala con `dnf` (repositorios el8 desactivados; el build falla si queda algún paquete el8 o `python3-eventlet`, `py-Asterisk` o `xinetd`). Sus dependencias (`nmap`, `tftp-server`, `python3-daemon`, `python3-mysqlclient`, `python3-paramiko`, `python3-tempita` de AppStream/EPEL) se instalan con sus scriptlets. `issabel-agenda` (phonesrv usa sus librerías y el RPM pide `issabel-agenda >= 5.0.0-5`) se recompila desde `../agenda` y, si es más nuevo que el de la capa `agendamodule`, se actualiza sin scriptlets (`issabel-agendamodule-init` corre el `%post` instalado en el primer arranque). Se ejecuta con el override de seguridad:

```bash
make endpointconfig DOCKER="sudo docker"
sudo env PBX_IMAGE=issabel/endpointconfig:alma10 docker compose -f compose.yaml -f compose.security.yaml up -d pbx
```

- `issabel-endpointconfig-init` corre el `%pre`/`%post` de `issabel-endpointconfig2` en el primer arranque (después de `issabel-emailmodule-init`): agrega el menú, crea la base `endpointconfig` en MariaDB con `GRANT` a `asteriskuser` y habilita y arranca `tftp.socket` (el drop-in del paquete hace que `tftp.service` sirva `/tftpboot`).
- `/tftpboot` es `0775 root:asterisk`. Para probar TFTP desde otro contenedor, la imagen `sipp` no trae cliente TFTP ni `curl` con TFTP: usar un pedido RRQ de pocas líneas en `python3`, o `curl tftp://127.0.0.1/<archivo>` dentro de `pbx`.
- El reinicio de teléfonos usa la acción AMI `PJSIPNotify`, que necesita `res_pjsip_notify`. Ese módulo no carga sin `/etc/asterisk/pjsip_notify.conf`, y la imagen `pbx` no instala los ejemplos de Asterisk: para probarlo, crear el archivo vacío (`install -o asterisk -g asterisk -m 0640 /dev/null /etc/asterisk/pjsip_notify.conf`) y `module load res_pjsip_notify.so`.
- Para registrar una extensión PJSIP desde SIPp hay que angostar el `match` de `[sipp-identify]` en `pjsip_custom.conf` (`172.30.0.0/24` identifica cualquier IP de la red Docker como el endpoint `sipp`).

## Capa de módulos pequeños (`issabel/smallmodules:alma10`)

`make smallmodules` construye, sobre `issabel/endpointconfig:alma10`, los RPM de `../geoip` (x86_64: compila `geoip-csv-to-dat` con `gcc-c++` y `GeoIP-devel` de remi-safe, que solo se instalan en la etapa de build), `../prosody-auth`, `../storage` y `../extras` (noarch), desde el árbol de trabajo de cada repo (rama `modernization`), y los instala con `dnf` (repositorios el8 desactivados; el build falla si queda algún paquete el8). Solo se instalan las dependencias que faltan (`prosody`, `lua-dbi`, `parted`, etc.), con sus scriptlets. Se ejecuta con el override de seguridad:

```bash
make smallmodules DOCKER="sudo docker"
sudo env PBX_IMAGE=issabel/smallmodules:alma10 docker compose -f compose.yaml -f compose.security.yaml up -d pbx
```

- `issabel-smallmodules-init` corre el `%pre`/`%post` de los cuatro paquetes en el primer arranque, después de `issabel-endpointconfig-init` (que a su vez arranca unos minutos después del contenedor). geoip habilita y arranca `issabel-geoip-update.timer` (primera descarga 10 minutos después; a mano: `systemctl start issabel-geoip-update.service`, necesita Internet); prosody-auth escribe el roster compartido desde `acl.db` y crea el certificado autofirmado, pero **no habilita** `prosody.service` (arrancarlo a mano: `systemctl enable --now prosody`); storage arranca `storage.path`.
- Sin discos USB/SD en Docker, storage solo permite probar el listado y los rechazos del helper (disco del sistema, nombres inválidos) y del pedido por `storage.path`.
- Las invitaciones de Issabel Meet salen por `sendmail`: `postfix` queda habilitado por la capa de correo pero inactivo en el primer arranque (`systemctl start postfix`).

## Capa del panel de operador (`issabel/controlpanel:alma10`)

`make controlpanel` construye, sobre `issabel/smallmodules:alma10`, el RPM `issabel-control-panel` (noarch) desde el árbol de trabajo de `../panel-issabel5` (rama `modernization`) y lo instala con `dnf` (repositorios el8 desactivados; el build falla si queda algún paquete el8). Sus dependencias (`issabel-pbx`, `issabel-reports`, `issabelPBX`) ya vienen de las capas anteriores; solo se instalan las que falten. El panel pide `issabel-framework >= 5.0.0-8` (el bloque `flushpackets=auto` de `issabel.conf`, sin el cual `mod_proxy_fcgi` retiene los eventos SSE hasta que termina el script): `issabel-framework` se recompila desde `../framework` y, si es más nuevo que el de las capas anteriores, se actualiza sin scriptlets, igual que `issabel-system` en la capa de correo; el build falla si el `issabel.conf` instalado no trae el bloque nuevo. Se ejecuta con el override de seguridad:

```bash
make controlpanel DOCKER="sudo docker"
sudo env PBX_IMAGE=issabel/controlpanel:alma10 docker compose -f compose.yaml -f compose.security.yaml up -d pbx
```

- `issabel-controlpanel-init` corre el `%pre`/`%post` del paquete en el primer arranque, después de `issabel-smallmodules-init`: agrega el menú **PBX → Operator Panel** (`control_panel`) y, como usuario `asterisk`, da al grupo `Operator` el módulo y los privilegios `callcontrol` y `editlayout` (solo en la primera instalación: un permiso revocado no vuelve al actualizar). Las áreas `Area4`..`Area9` de `control_panel_design.db` se crean al abrir la página por primera vez.
- Página: `https://127.0.0.1:18443/index.php?menu=control_panel`. El estado llega por SSE (`action=pbxStatus`), que se corta a los 120 s y el navegador reconecta con `Last-Event-ID`. Todas las acciones POST piden el token CSRF de la página (`control_panel_csrf` o la cabecera `X-CSRF-Token`).
- Para ver extensiones registradas desde SIPp hay que angostar el `match` de `[sipp-identify]` en `pjsip_custom.conf` (ver la capa del configurador de teléfonos) y registrar con `-au`/`-ap`; para que SIPp conteste las llamadas que origina el panel, usar un escenario fuera de llamada (`-oocsf`). Las acciones AMI que manda el panel se ven en `/var/log/asterisk/full` con `asterisk -rx 'manager set debug on'`.

## Advertencias

- La configuración de `asterisk/config/` es **solo de prueba**: el endpoint `sipp` acepta llamadas sin autenticación desde la red Docker, y la contraseña AMI es fija. No usarla fuera de este entorno.
- El contenedor `pbx` monta `/sys/fs/cgroup` y usa `cgroup: host` para que systemd funcione. Es un entorno de laboratorio, no de producción.
- Los builds de `framework` e `issabelpbx` usan como contexto la raíz del workspace; `../.dockerignore` limita lo que se envía a `config_helpers/`, `framework/`, `firstboot/`, `issabelPBX/` y `docker/framework/` (sin `.git`).
