# Infraestructura Docker de desarrollo y pruebas

Stack de pruebas de Tlania 0.1.0 alpha (basada en Issabel): **AlmaLinux 10 + PHP 8.5 + MariaDB 11.8 + Asterisk 24** (decisión en `../docs/03-target-decision.md`).

## Imágenes

Las imágenes se construyen en capas: cada una parte de la anterior.

| Imagen | Contenido |
|---|---|
| `tlania/base:alma10` | `almalinux/10-init:10.2` (systemd, x86_64, fijada por digest) + EPEL + CRB + Apache, PHP-FPM, MariaDB, SQLite y bibliotecas de ejecución. Apache y PHP-FPM corren como usuario `asterisk` (uid 5000), igual que en Issabel 5. |
| `tlania/pbx:alma10-ast24.0.0` | Parte de la base y agrega Asterisk compilado desde el código fuente (pjproject incluido, `BUILD_NATIVE` desactivado, sin chan_sip), una unidad systemd y una configuración mínima de prueba. |
| `tlania/framework:alma10` | Parte de `pbx` y agrega `tlania-config_helpers`, `tlania-firstboot` y `tlania-framework`, **compilados con `rpmbuild` desde los spec de `../../tlania-config_helpers`, `../../tlania-firstboot` y `../../tlania-framework` e instalados con `dnf`** (dependencias resueltas, sin `--nodeps`), más la inicialización de contraseñas sin interacción. Se construye desde la rama que esté activa en cada repo (`tlania` durante el renombre; `main` después). |
| `tlania/tlaniapbx:alma10` | Parte de `framework` y agrega tlaniaPBX, **compilado con `rpmbuild` desde `../../tlaniaPBX/tlaniaPBX.spec` e instalado con `dnf`** (sin `--nodeps`). `install_amp` necesita Asterisk y MariaDB en marcha, por eso no corre al construir: lo ejecuta `tlania-docker-init` en el primer arranque. |
| `tlania/sipp:v3.8.0` | Generador de llamadas SIPp (no está en EPEL 10; se compila desde el código fuente). |

Las siguientes capas (módulos) se construyen una sobre otra a medida que se porten: `pbxmodule`, `systemmodule`, `myextension`, `reportsmodule`, `securitymodule`, `agendamodule`, `emailmodule`, `endpointconfig`, `smallmodules` y `controlpanel` (`make <capa>`).

## Uso

Si el usuario no está en el grupo `docker`, añada `DOCKER="sudo docker"` a cada comando `make`.

```bash
make build        # construye base -> pbx -> framework, sipp y tlaniapbx (sin buildx)
make framework    # reconstruye solo la capa framework tras editar ../../tlania-framework o ../../tlania-firstboot
make tlaniapbx     # reconstruye solo la capa tlaniaPBX tras editar ../../tlaniaPBX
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
PBX_IMAGE=tlania/pbx:alma10-ast24.0.0 make up      # solo Asterisk, sin framework
PBX_IMAGE=tlania/tlaniapbx:alma10 make up         # framework + tlaniaPBX
```

- Los repositorios del workspace se montan en `/workspace` (solo lectura) dentro de `pbx`.
- Puertos publicados **solo en 127.0.0.1**: web en 18080/18443, SIP en 15060/udp (5060 del contenedor: el `transport-udp` PJSIP, tanto en la imagen `pbx` como con tlaniaPBX sin `chan_sip`) y 15066/udp (5066, el puerto PJSIP de tlaniaPBX cuando `chan_sip` está cargado). Se cambian con `PBX_HTTP_PORT`, `PBX_HTTPS_PORT`, `PBX_SIP_PORT` y `PBX_PJSIP_PORT`. Con `DOCKER="sudo docker"` el `Makefile` pasa estas variables a `docker compose` con `env`, porque `sudo` descarta el entorno.

### Nombres de carpetas dentro de los builds

Los repos del workspace se llaman `tlania-<x>` (y `tlaniaPBX`). Cada Dockerfile ve el repo bajo su **nombre corto**, sin el prefijo `tlania-`: `/src/<x>` (`/src/pbx`, `/src/framework`, `/src/control-panel`; `tlaniaPBX` queda `/src/tlaniaPBX`) y su spec es `/src/<x>/tlania-<x>.spec`. Los `make <capa>` hacen el cambio con `tar --transform 's,^tlania-<x>,<x>,'` (y `tlania-distro/docker` → `docker`); las capas `framework` y `tlaniapbx` lo hacen con `COPY tlania-<x> /src/<x>`. Un repo nuevo sigue la misma regla.

### Un segundo stack al lado del primero

`compose.yaml` usa `name: tlania-dev`, la red `172.30.0.0/24`, el pbx en `172.30.0.10` y `sipptest` en `172.30.0.50`. Para levantar otro stack a la vez (por ejemplo junto al viejo `issabel-dev`, que usa la misma red), cambiar el proyecto, la red, las IP y los puertos:

```bash
V=(DOCKER="sudo env COMPOSE_PROJECT_NAME=tlania-w8 docker" PBX_SUBNET=172.29.0.0/24 PBX_IP=172.29.0.10 \
   SIPPTEST_IP=172.29.0.50 PBX_HTTP_PORT=38080 PBX_HTTPS_PORT=38443 PBX_SIP_PORT=35060 PBX_PJSIP_PORT=35066)
make up "${V[@]}" PBX_IMAGE=tlania/tlaniapbx:alma10 && make smoke "${V[@]}" && make down "${V[@]}"
```

`make smoke` pasa las mismas variables a `tests/smoke.sh`. El contenedor recibe `PBX_SUBNET` y `asterisk.service` (`ExecStartPre` con `/usr/local/sbin/tlania-pbxnet-identify`) reescribe con ella el `match` de `[sipp-identify]` en `pjsip_custom.conf`; sin la variable (por ejemplo con `tests/runtime-compose.yaml`) el archivo queda como está. `tests/sipp/register_auth.sh` toma `COMPOSE_PROJECT_NAME`, `PBX_IP` y `SIPPTEST_IP` del entorno.

## Interfaz web

- URL: **https://127.0.0.1:18443/** (certificado autofirmado). Entrar directo por HTTPS: el framework redirige HTTP a HTTPS conservando el puerto 18080, y esa redirección no funciona con el mapeo de puertos de Docker.
- Usuario `admin`, contraseña `TlaniaDev.2026`. Es la misma clave de root de MariaDB; se cambian con los build args `TLANIA_ADMIN_PW` y `TLANIA_MYSQL_PW` (`docker/framework/Dockerfile`). **Son solo de desarrollo.**

## Prueba de humo (`tests/smoke.sh`)

Espera a que systemd termine el primer arranque (hasta 30 minutos; `SMOKE_BOOT_TIMEOUT` en segundos lo cambia: el primer arranque corre `install_amp` y los instaladores de módulos, y en un equipo cargado tarda 20 minutos o más). Verifica:

- systemd en estado `running`;
- `httpd`, `php-fpm`, `mariadb` y `asterisk` activos;
- versión de Asterisk y que chan_sip no esté;
- transporte PJSIP UDP (las llamadas SIPp usan el puerto que reporta: 5060 sin `chan_sip`) y plan de marcación con Gosub;
- PHP servido por Apache y ping a MariaDB;
- con la capa framework: `tlania-docker-init` completado, bases SQLite `acl`, `menu` y `settings`, página de login y login de `admin`;
- con la capa tlaniaPBX: `install_amp` completado, bases `asterisk` y `asteriskcdrdb`, usuario `admin` en `ampusers`, `retrieve_conf` sin errores, ningún `Macro(` en `extensions_additional.conf`, la página de login `/admin/config.php` y una página de administración después del login propio de tlaniaPBX (`AUTHTYPE=database`; sin el módulo `tlania-pbx` no hay inicio de sesión único con Tlania);
- 20 llamadas SIPp a la extensión 600 y 5 llamadas con audio (RTP) en eco a la 601.

Si falla una prueba de llamadas, la salida de SIPp queda en el directorio temporal que indica el mensaje.

## Estado del framework (rama activa) en EL10 / PHP 8.5

Detalle y evidencia en `../odd/tasks/framework-php85.md`.

**Funciona con `error_reporting=E_ALL` y 0 mensajes de PHP:**

- login y logout;
- todos los menús del framework;
- los formularios de usuarios y grupos.

`php -l` con PHP 8.5 sobre los 333 archivos del framework da 0 hallazgos.

**Librerías actualizadas a su última versión:**

- Smarty 5.8.5, incluido en el repo detrás de `TlaniaSmarty`, que es compatible con los módulos;
- Fat-Free 3.9.3;
- php-jwt 7.2.1;
- Parsedown 1.8.0.

**Pendiente:**

| Tema | Estado |
|---|---|
| API REST (`pbxapi`) | El código funciona, pero en este stack responde 500 `Unknown database 'asterisk'`: esa base la crea tlaniaPBX (la próxima capa) |
| `tlania-admin-passwords` sin tlaniaPBX | Actualiza `asterisk.ampusers` antes que `acl.db` y se detiene en el primer error, y termina con éxito aunque imprima `FATAL`. `tlania-docker-init` fija la clave web en `acl.db` mientras no exista tlaniaPBX |
| Firstboot interactivo (`dialog` en tty2) | Desactivado en Docker; se usa `--cli init` |
| `php-jpgraph`, `php-tcpdf` | Sin paquete para EL10. Quedan como `Recommends`; hay que empaquetarlos cuando se porten los módulos con gráficos y PDF (system dashboard, reports, email_stats, callcenter) |
| API: `GET /pbxapi/conferences` (ya existía) | No devuelve las opciones reales de la sala (`options` no está en `list_fields`); en PHP 8 ya no da 500 |
| Seguridad (ya existía) | `pbxapi/models/rest.php` devuelve la clave de AMI en el campo `verbose` cuando falla la conexión; `JWT::$leeway = 720000` (200 h); la depuración de Fat-Free muestra trazas de error al cliente |

## Primer arranque de la capa tlaniaPBX

`tlania-docker-init` (unidad `tlania-docker-init.service`, después de `mariadb` y `asterisk`) detecta tlaniaPBX por `/usr/src/tlaniaPBX/framework/install_amp` y:

1. espera a que Asterisk termine de arrancar;
2. ejecuta `install_amp --dbuser=root --installdb --scripted` con root de MariaDB por `unix_socket` (todavía sin contraseña);
3. ejecuta `tlania-admin-passwords --cli init`, que fija la clave de root de MariaDB y la de `admin`.

La salida queda en el journal (`journalctl -u tlania-docker-init`). Cada paso se salta si ya se hizo (`/var/lib/tlania-docker/tlaniapbx-installed` y `mysqlrootpwd` en `/etc/tlania.conf`), así que reiniciar el contenedor no repite la instalación. En la imagen `framework` sola el paso 2 no existe.

`install_amp` reemplaza `/etc/asterisk/*.conf` con sus plantillas. Por eso la configuración de prueba de `asterisk/config/` vive en los archivos `*_custom.conf` que tlaniaPBX incluye y no sobrescribe: `extensions_custom.conf` (extensiones 600, 601 y 602), `pjsip_custom.conf` (endpoint `sipp`), `manager_custom.conf` (usuario AMI de prueba) y `modules_custom.conf` (módulos que no se cargan). Los `extensions.conf`, `pjsip.conf`, `manager.conf` y `modules.conf` de la imagen `pbx` solo incluyen esos archivos.

## Capa de correo y packetbl (`tlania/emailmodule:alma10`)

`make emailmodule` construye, sobre `tlania/agendamodule:alma10`, los RPM de `../../tlania-email_admin` (noarch) y `../../tlania-packetbl` (x86_64, con `dotconf-devel`, `libnetfilter_queue-devel` y `ldns-devel` de CRB/EPEL) y los instala con `dnf` (repositorios el8 desactivados; el build falla si queda algún paquete el8). `tlania-firstboot` viene de las capas anteriores (si cambió, reconstruirlas antes). `tlania-system` se recompila desde `../../tlania-system` y, si es más nuevo que el de la capa `systemmodule`, se actualiza sin scriptlets (`tlania-systemmodule-init` corre el `%post` nuevo en el primer arranque): así no hace falta reconstruir toda la cadena, que puede fallar cuando los metadatos de dnf de la imagen base quedan viejos tras una versión menor de AlmaLinux (paquetes `el10_2` con 404 en los espejos 10.3). Los `dnf` de esta capa usan `--refresh` por lo mismo. Se ejecuta con el override de seguridad:

```bash
make emailmodule DOCKER="sudo docker"
sudo env PBX_IMAGE=tlania/emailmodule:alma10 docker compose -f compose.yaml -f compose.security.yaml up -d pbx
```

- `tlania-emailmodule-init` corre el `%pre`/`%post` de `tlania-email_admin` en el primer arranque (necesita las bases del framework). Igual que el RPM, solo **habilita** `cyrus-imapd`, `postfix` y `rsyslog`; lo mismo pasa con `tlania-firewall` y `fail2ban` de la capa de seguridad. En el primer arranque quedan inactivos: arrancarlos a mano (`systemctl start cyrus-imapd postfix tlania-firewall fail2ban`) o reiniciar el contenedor.
- `postfix.service.d/docker-nnp.conf` (solo prueba): sin `CAP_SYS_ADMIN`, systemd impone `NoNewPrivileges` a las unidades con `PrivateDevices=`, y el `postdrop` setgid que usa el filtro antispam no puede escribir en `maildrop`. En un host real no pasa.
- Con `fail2ban` activo, la acción `tlaniarbl` de packetbl informa las IP públicas baneadas a `https://rbl.issabel.guru` (Internet); desde packetbl 1.0-5 omite las privadas, de loopback, link-local y CGNAT (la red Docker). Para probar sin enviar datos, bloquear la salida (p. ej. una tabla `nft` con `tcp dport { 80, 443 } drop` en `output`). Las listas DNS de `/etc/packetbl/packetbl.conf` también necesitan Internet; para pruebas usar una copia con `blacklist <ip>/32` y sin `whitelist 172.16.0.0/12` (la red Docker es `PBX_SUBNET`, 172.30.0.0/24 por omisión).
- Docker reutiliza las IP fijas (`--ip`) con otra MAC: el vecino ARP viejo hace fallar la llamada siguiente desde la misma IP. Antes de repetir una prueba desde la misma IP: `ip neigh flush to <ip>` en `pbx`.

## Capa del configurador de teléfonos (`tlania/endpointconfig:alma10`)

`make endpointconfig` construye, sobre `tlania/emailmodule:alma10`, el RPM de `../../tlania-endpointconfig2` (Endpoint Configurator: aprovisionamiento por TFTP, escaneo de red con `nmap`, motor en Python 3) y lo instala con `dnf` (repositorios el8 desactivados; el build falla si queda algún paquete el8 o `python3-eventlet`, `py-Asterisk` o `xinetd`). Sus dependencias (`nmap`, `tftp-server`, `python3-daemon`, `python3-mysqlclient`, `python3-paramiko`, `python3-tempita` de AppStream/EPEL) se instalan con sus scriptlets. `tlania-agenda` (phonesrv usa sus librerías y el RPM pide `tlania-agenda >= 5.0.0-5`) se recompila desde `../../tlania-agenda` y, si es más nuevo que el de la capa `agendamodule`, se actualiza sin scriptlets (`tlania-agendamodule-init` corre el `%post` instalado en el primer arranque). Se ejecuta con el override de seguridad:

```bash
make endpointconfig DOCKER="sudo docker"
sudo env PBX_IMAGE=tlania/endpointconfig:alma10 docker compose -f compose.yaml -f compose.security.yaml up -d pbx
```

- `tlania-endpointconfig-init` corre el `%pre`/`%post` de `tlania-endpointconfig2` en el primer arranque (después de `tlania-emailmodule-init`): agrega el menú, crea la base `endpointconfig` en MariaDB con `GRANT` a `asteriskuser` y habilita y arranca `tftp.socket` (el drop-in del paquete hace que `tftp.service` sirva `/tftpboot`).
- `/tftpboot` es `0775 root:asterisk`. Para probar TFTP desde otro contenedor, la imagen `sipp` no trae cliente TFTP ni `curl` con TFTP: usar una petición RRQ de pocas líneas en `python3`, o `curl tftp://127.0.0.1/<archivo>` dentro de `pbx`.
- El reinicio de teléfonos usa la acción AMI `PJSIPNotify`, que necesita `res_pjsip_notify`. Ese módulo no carga sin `/etc/asterisk/pjsip_notify.conf`, y la imagen `pbx` no instala los ejemplos de Asterisk: para probarlo, crear el archivo vacío (`install -o asterisk -g asterisk -m 0640 /dev/null /etc/asterisk/pjsip_notify.conf`) y `module load res_pjsip_notify.so`.
- Para registrar una extensión PJSIP desde SIPp hay que restringir el `match` de `[sipp-identify]` en `pjsip_custom.conf` (`PBX_SUBNET`, 172.30.0.0/24 por omisión, identifica cualquier IP de la red Docker como el endpoint `sipp`).

## Capa de módulos pequeños (`tlania/smallmodules:alma10`)

`make smallmodules` construye, sobre `tlania/endpointconfig:alma10`, los RPM de `../../tlania-geoip` (x86_64: compila `geoip-csv-to-dat` con `gcc-c++` y `GeoIP-devel` de remi-safe, que solo se instalan en la etapa de build), `../../tlania-prosody-auth`, `../../tlania-storage` y `../../tlania-extras` (noarch), desde el árbol de trabajo de cada repo (rama activa), y los instala con `dnf` (repositorios el8 desactivados; el build falla si queda algún paquete el8). Solo se instalan las dependencias que faltan (`prosody`, `lua-dbi`, `parted`, etc.), con sus scriptlets. Se ejecuta con el override de seguridad:

```bash
make smallmodules DOCKER="sudo docker"
sudo env PBX_IMAGE=tlania/smallmodules:alma10 docker compose -f compose.yaml -f compose.security.yaml up -d pbx
```

- `tlania-smallmodules-init` corre el `%pre`/`%post` de los cuatro paquetes en el primer arranque, después de `tlania-endpointconfig-init` (que a su vez arranca unos minutos después del contenedor). geoip habilita y arranca `tlania-geoip-update.timer` (primera descarga 10 minutos después; a mano: `systemctl start tlania-geoip-update.service`, necesita Internet); prosody-auth escribe el roster compartido desde `acl.db` y crea el certificado autofirmado, pero **no habilita** `prosody.service` (arrancarlo a mano: `systemctl enable --now prosody`); storage arranca `storage.path`.
- Sin discos USB/SD en Docker, storage solo permite probar el listado y los rechazos del helper (disco del sistema, nombres inválidos) y de la petición por `storage.path`.
- Las invitaciones de Tlania Meet salen por `sendmail`: `postfix` queda habilitado por la capa de correo pero inactivo en el primer arranque (`systemctl start postfix`).

## Capa del panel de operador (`tlania/controlpanel:alma10`)

`make controlpanel` construye, sobre `tlania/smallmodules:alma10`, el RPM `tlania-control-panel` (noarch) desde el árbol de trabajo de `../../tlania-control-panel` (rama activa) y lo instala con `dnf` (repositorios el8 desactivados; el build falla si queda algún paquete el8). Sus dependencias (`tlania-pbx`, `tlania-reports`, `tlaniaPBX`) ya vienen de las capas anteriores; solo se instalan las que falten. El panel pide `tlania-framework >= 5.0.0-8` (el bloque `flushpackets=auto` de `tlania.conf`, sin el cual `mod_proxy_fcgi` retiene los eventos SSE hasta que termina el script): `tlania-framework` se recompila desde `../../tlania-framework` y, si es más nuevo que el de las capas anteriores, se actualiza sin scriptlets, igual que `tlania-system` en la capa de correo; el build falla si el `tlania.conf` instalado no trae el bloque nuevo. Se ejecuta con el override de seguridad:

```bash
make controlpanel DOCKER="sudo docker"
sudo env PBX_IMAGE=tlania/controlpanel:alma10 docker compose -f compose.yaml -f compose.security.yaml up -d pbx
```

- `tlania-controlpanel-init` corre el `%pre`/`%post` del paquete en el primer arranque, después de `tlania-smallmodules-init`: agrega el menú **PBX → Operator Panel** (`control_panel`) y, como usuario `asterisk`, da al grupo `Operator` el módulo y los privilegios `callcontrol` y `editlayout` (solo en la primera instalación: un permiso revocado no vuelve al actualizar). Las áreas `Area4`..`Area9` de `control_panel_design.db` se crean al abrir la página por primera vez.
- Página: `https://127.0.0.1:18443/index.php?menu=control_panel`. El estado llega por SSE (`action=pbxStatus`), que se corta a los 120 s y el navegador reconecta con `Last-Event-ID`. Todas las acciones POST piden el token CSRF de la página (`control_panel_csrf` o la cabecera `X-CSRF-Token`).
- Para ver extensiones registradas desde SIPp hay que restringir el `match` de `[sipp-identify]` en `pjsip_custom.conf` (ver la capa del configurador de teléfonos) y registrar con `-au`/`-ap`; para que SIPp conteste las llamadas que origina el panel, usar un escenario fuera de llamada (`-oocsf`). Las acciones AMI que manda el panel se ven en `/var/log/asterisk/full` con `asterisk -rx 'manager set debug on'`.

## Advertencias

- La configuración de `asterisk/config/` es **solo de prueba**: el endpoint `sipp` acepta llamadas sin autenticación desde la red Docker, y la contraseña AMI es fija. No usarla fuera de este entorno.
- El contenedor `pbx` monta `/sys/fs/cgroup` y usa `cgroup: host` para que systemd funcione. Es un entorno de laboratorio, no de producción.
- Los builds de `framework` y `tlaniapbx` usan como contexto la raíz del workspace `Tlania/`; el `Dockerfile.dockerignore` de cada uno limita lo que se envía a `tlania-config_helpers/`, `tlania-framework/`, `tlania-firstboot/`, `tlaniaPBX/` y `tlania-distro/docker/framework/` (sin `.git`).

## Imágenes Debian 13 (línea `debian13`, T13.2)

- `tlania/deb-build:13` — debian:13 + build-essential, debhelper, devscripts, lintian,
  piuparts, aptly, xorriso, debootstrap y php8.4-cli. Usuario no root `build` (uid 1000,
  `BUILD_UID`), sudo limitado a `piuparts`, `debootstrap` y `apt-get`.
  `sudo docker build -t tlania/deb-build:13 deb-build`
- `tlania/base:deb13` — debian:13 con systemd como PID 1, apache2 (`www-data`),
  pool php8.4-fpm `tlania` como `asterisk`, mariadb 11.8. Trae `policy-rc.d` propio:
  bloquea los servicios durante el build y los deja arrancar cuando systemd es PID 1.
  `sudo docker build -t tlania/base:deb13 base-deb13`
  `sudo docker compose -f base-deb13/compose.yaml up -d` (proyecto `tl13`, contenedor
  `tl13-base-1`, solo 127.0.0.1:39080/39443)
- Prueba de humo Debian: `docker/deb-build/hello/` se construye con `dpkg-buildpackage`
  (lintian sin errores) en `deb-build:13` y se instala en el contenedor base corriendo;
  `curl -sk https://127.0.0.1:39443/healthz.php` debe responder `ok php=8.4… user=asterisk`.
- Paquetes de `deb-build:13`, uso detallado y paquete de prueba `hello`: `docker/deb-build/README.md`.
- Al pasar archivos al contenedor `tl13-base-1`, no usar `docker cp` hacia `/tmp/`: `/tmp` es un
  montaje tmpfs y la copia queda oculta; usar `/root/` (detalle medido en ENV-docker).
- Medición completa y salidas observadas: `docs/debian/spikes/ENV-docker.md`.

## Pila de pruebas sobre los `.deb` (T15.5, `tlania/pbx:deb13`)

Sustituye las capas RPM (asterisk → framework → tlaniapbx → módulos) por **una sola capa**:
`deb/Dockerfile` parte de `tlania/base:deb13-clean` e instala con **un único `apt-get install`**
todos los paquetes del repositorio local `deb/repo` (menos el metapaquete `tlania`), igual que
la ISO. Durante el build `policy-rc.d` no deja arrancar servicios, así que los postinst difieren
el trabajo de base de datos al primer arranque (module-sync `deferred`, `/installamp`).

1. `make debs DOCKER="sudo docker" ASTERISK_DEBS=<dir>`: construye cada repositorio hermano
   desde su `HEAD` confirmado (`git archive`) en `tlania/deb-build:13`; `tlania-asterisk` (una
   compilación larga) se toma de `ASTERISK_DEBS`. Con `DEBS_FROM=<dir>` copia un conjunto ya
   construido (por ejemplo el repositorio del seam). Fuentes y logs en `~/.cache/tlania-debs`.
2. `make deb DOCKER="sudo docker"` → `tlania/pbx:deb13`.
3. `make up DOCKER="sudo docker" PBX_IMAGE=tlania/pbx:deb13 COMPOSE_FILES="-f compose.yaml -f compose.security.yaml"`:
   el primer arranque activa el firewall de Tlania (nftables necesita `NET_ADMIN`).
4. `make smoke DOCKER="sudo docker" PBX_IMAGE=tlania/pbx:deb13`, luego
   `tests/gui_functional_a.sh <contenedor>` y `tests/gui_functional_b.sh <contenedor>`.

Primer arranque en el contenedor: `tlania-firstboot.service` corre sin tty1 (drop-in
`deb/firstboot-docker.conf`); su `ExecStartPre` (`tlania-docker-answers`) escribe
`/etc/tlania-firstboot.answers` desde `/etc/tlania-docker.env`. `tlania-docker-init.service` solo
comprueba que no quede nada pendiente (contraseñas, firewall, `install_amp`), para que las pruebas
puedan esperar a `tlania*init*.service`. La configuración de prueba de Asterisk entra solo por los
`*_custom.conf` (que `install_amp` conserva).

La instalación sobre un LXC de Proxmox (lo que Docker no puede probar sin `NET_ADMIN`) la conduce
`../tests/deb/lxc-seam.sh`, con las fases de `../tests/deb/seam.sh`.
