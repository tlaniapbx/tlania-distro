# Infraestructura Docker de desarrollo y pruebas

Pila de pruebas de Tlania 0.1.0-alpha.3: **Debian 13 + PHP 8.4 + MariaDB 11.8 + Asterisk 24 LTS**,
instalada desde los mismos paquetes `.deb` que la ISO.

## Imágenes

| Imagen | Contenido |
|---|---|
| `tlania/deb-build:13` | `debian:13` + build-essential, debhelper, devscripts, lintian, piuparts, aptly, xorriso, debootstrap y php8.4-cli. Usuario no root `build` (uid 1000, `BUILD_UID`), sudo limitado a `piuparts`, `debootstrap` y `apt-get`. Construye los `.deb`. |
| `tlania/base:deb13` | `debian:13` (fijada por digest) con systemd como PID 1, apache2 (`www-data`), pool php8.4-fpm `tlania` como `asterisk` y MariaDB 11.8, solo con paquetes del archivo de Debian. Trae `policy-rc.d` propio: bloquea los servicios durante el build y los deja arrancar cuando systemd es PID 1. Base de desarrollo y de mediciones. |
| `tlania/base:deb13-clean` | La misma pila sin ningún archivo de los paquetes de Tlania y con los sitios de Apache de Debian: base de la imagen de pruebas y de las pruebas de ciclo de vida (instalar, actualizar, purgar). |
| `tlania/pbx:deb13` | Parte de `base:deb13-clean` e instala con **un único `apt-get install`** todos los paquetes del repositorio local `deb/repo` (menos el metapaquete `tlania`), igual que la ISO. |
| `tlania/sipp:v3.8.0` | Generador de llamadas SIPp sobre `debian:13`, compilado desde la etiqueta `v3.8.0` del proyecto (Debian 13 no trae paquete `sipp`). `make sipp`. |

```bash
sudo docker build -t tlania/deb-build:13 deb-build
sudo docker build -t tlania/base:deb13 base-deb13
sudo docker build --target clean -t tlania/base:deb13-clean base-deb13
```

Paquetes de `deb-build:13`, uso detallado y paquete de prueba `hello`: [deb-build/README.md](deb-build/README.md).
Medición completa y salidas observadas: [ENV-docker](../docs/debian/spikes/ENV-docker.md).

## Pila de pruebas sobre los `.deb`

Si el usuario no está en el grupo `docker`, añada `DOCKER="sudo docker"` a cada comando `make`.

1. `make debs DOCKER="sudo docker" ASTERISK_DEBS=<dir> SOUNDS_DEBS=<dir>`: construye cada
   repositorio hermano desde su `HEAD` confirmado (`git archive`) en `tlania/deb-build:13`;
   `tlania-asterisk` (una compilación larga) se toma de `ASTERISK_DEBS` y `tlania-sounds-es-mx`
   (sus tarballs orig vienen de un release privado, `sources/get-orig.sh`) de `SOUNDS_DEBS`. Con
   `DEBS_FROM=<dir>` copia un conjunto ya construido. Fuentes y logs en `~/.cache/tlania-debs`.
   `deb/repo` no se versiona: la imagen queda vieja si no se repiten `make debs` y `make deb`
   tras cambiar un repositorio hermano. `make check-image` (también parte de `make smoke`) lo
   detecta sin levantar la pila (`IMAGE` elige otra etiqueta).
2. `make deb DOCKER="sudo docker"` → `tlania/pbx:deb13`. Durante el build `policy-rc.d` no deja
   arrancar servicios, así que los `postinst` difieren el trabajo de base de datos al primer
   arranque.
3. `make sipp DOCKER="sudo docker"` → `tlania/sipp:v3.8.0`.
4. `make up DOCKER="sudo docker"`: levanta `tlania/pbx:deb13` (`PBX_IMAGE` elige otra etiqueta) con
   `compose.yaml` y `compose.security.yaml` (`COMPOSE_FILES`): el primer arranque activa el
   firewall de Tlania y nftables necesita `NET_ADMIN`.
5. `make smoke DOCKER="sudo docker"`, luego
   `tests/gui_functional_a.sh <contenedor>` y `tests/gui_functional_b.sh <contenedor>`.

Otros comandos (siempre con el mismo `PBX_IMAGE` y `COMPOSE_FILES`):

```bash
make cli          # consola de Asterisk
make shell        # shell dentro del contenedor
make logs         # journal de systemd del contenedor
make down         # detiene todo (el contenedor no guarda estado: cada "up" es un primer arranque)
```

- Puertos publicados **solo en 127.0.0.1**: web en 18080/18443, SIP en 15060/udp (5060 del
  contenedor, el `transport-udp` PJSIP) y 15066/udp (5066). Se cambian con `PBX_HTTP_PORT`,
  `PBX_HTTPS_PORT`, `PBX_SIP_PORT` y `PBX_PJSIP_PORT`. Con `DOCKER="sudo docker"` el `Makefile`
  pasa estas variables a `docker compose` con `env`, porque `sudo` descarta el entorno.
- La instalación sobre un LXC de Proxmox (lo que Docker no puede probar sin `NET_ADMIN`) la
  conduce [`../tests/deb/lxc-seam.sh`](../tests/deb/lxc-seam.sh), con las fases de
  [`../tests/deb/seam.sh`](../tests/deb/seam.sh).

### Un segundo stack al lado del primero

`compose.yaml` usa `name: tlania-dev`, la red `172.30.0.0/24`, el pbx en `172.30.0.10` y `sipptest` en `172.30.0.50`. Para levantar otro stack a la vez, cambiar el proyecto, la red, las IP y los puertos:

```bash
V=(DOCKER="sudo env COMPOSE_PROJECT_NAME=tlania-w8 docker" PBX_SUBNET=172.29.0.0/24 PBX_IP=172.29.0.10 \
   SIPPTEST_IP=172.29.0.50 PBX_HTTP_PORT=38080 PBX_HTTPS_PORT=38443 PBX_SIP_PORT=35060 PBX_PJSIP_PORT=35066)
make up "${V[@]}" PBX_IMAGE=tlania/pbx:deb13 && make smoke "${V[@]}" PBX_IMAGE=tlania/pbx:deb13 && make down "${V[@]}"
```

`make smoke` pasa las mismas variables a `tests/smoke.sh`. El contenedor recibe `PBX_SUBNET` y `asterisk.service` (`ExecStartPre` con `/usr/local/sbin/tlania-pbxnet-identify`) reescribe con ella el `match` de `[sipp-identify]` en `pjsip_custom.conf`; sin la variable (por ejemplo con `tests/runtime-compose.yaml`) el archivo queda como está. `tests/sipp/register_auth.sh` toma `COMPOSE_PROJECT_NAME`, `PBX_IP` y `SIPPTEST_IP` del entorno.

## Primer arranque en el contenedor

`tlania-firstboot.service` corre sin tty1 (drop-in `deb/firstboot-docker.conf`); su
`ExecStartPre` (`tlania-docker-answers`) escribe `/etc/tlania-firstboot.answers` desde
`/etc/tlania-docker.env`. `tlania-docker-init.service` solo comprueba que no quede nada pendiente
(contraseñas, firewall, `install_amp`), para que las pruebas puedan esperar a
`tlania*init*.service`.

`install_amp` reemplaza `/etc/asterisk/*.conf` con sus plantillas. Por eso la configuración de prueba de `asterisk/config/` entra solo por los archivos `*_custom.conf`, que tlaniaPBX incluye y no sobrescribe: `extensions_custom.conf` (extensiones 600, 601 y 602), `pjsip_custom.conf` (endpoint `sipp`), `manager_custom.conf` (usuario AMI de prueba) y `modules_custom.conf` (módulos que no se cargan).

## Interfaz web

- URL: **https://127.0.0.1:18443/** (certificado autofirmado). Entrar directo por HTTPS: la consola redirige HTTP a HTTPS conservando el puerto 18080, y esa redirección no funciona con el mapeo de puertos de Docker.
- Usuario `admin`, contraseña `TlaniaDev.2026`. Es la misma clave de root de MariaDB; se cambian con los build args `TLANIA_ADMIN_PW` y `TLANIA_MYSQL_PW` (`deb/Dockerfile`). **Son solo de desarrollo.**
- Panel de operador: `https://127.0.0.1:18443/index.php?menu=control_panel`. El estado llega por SSE (`action=pbxStatus`), que se corta a los 120 s y el navegador reconecta con `Last-Event-ID`. Todas las acciones POST piden el token CSRF de la página.

## Prueba de humo (`tests/smoke.sh`)

Espera a que systemd termine el primer arranque (hasta 30 minutos; `SMOKE_BOOT_TIMEOUT` en segundos lo cambia: el primer arranque corre `install_amp` y los instaladores de módulos, y en un equipo cargado tarda 20 minutos o más). Verifica:

- systemd en estado `running`;
- `apache2`, `php8.4-fpm`, `mariadb` y `asterisk` activos;
- versión de Asterisk (`ASTERISK_VERSION`, 24.0.0 por omisión) y que chan_sip no esté;
- transporte PJSIP UDP y plan de marcación con Gosub;
- PHP servido por Apache y ping a MariaDB;
- `tlania-docker-init` completado, bases SQLite `acl`, `menu` y `settings`, página de login y login de `admin`;
- `install_amp` completado, bases `asterisk` y `asteriskcdrdb`, usuario `admin` en `ampusers`, `retrieve_conf` sin errores, ningún `Macro(` en `extensions_additional.conf` y las páginas de administración de tlaniaPBX;
- la imagen está al día (`tests/image_current_check.sh`): cada repositorio hermano con `debian/` tiene instalado al menos un paquete de su fuente, con versión no menor que la primera entrada de su `debian/changelog` en `HEAD`, y están los drop-ins de docker de `roundcube-gc` y `roundcube-cleandb`;
- 20 llamadas SIPp a la extensión 600 y 5 llamadas con audio (RTP) en eco a la 601.

Si falla una prueba de llamadas, la salida de SIPp queda en el directorio temporal que indica el mensaje.

## Ciclo de vida de los paquetes (`lifecycle/`)

El `tests/deb_lifecycle_test.sh` de cada componente instala, actualiza, quita y purga su `.deb`
con systemd como PID 1, así que todas las CI lo saltan (`.github/ci/skip`).
`lifecycle/run-lifecycle.sh` lo corre en un contenedor desechable:

```bash
make lifecycle DOCKER="sudo docker" REPO=../../tlania-pbx          # construye el .deb desde HEAD
make lifecycle DOCKER="sudo docker" REPO=../../tlania-security DEB_DIR=<dir con los .deb>
lifecycle/run-lifecycle.sh <repo> [--deb-dir DIR] [--upgrade-from <.deb anterior>]
```

(Las rutas relativas de `make` se toman desde `docker/`.)

1. El árbol de la prueba es el `HEAD` confirmado del repositorio (`git archive`), nunca su árbol
   de trabajo. Sin `--deb-dir` construye sus `.deb` desde ese árbol en `tlania/deb-build:13`
   (`apt-get build-dep` + `dpkg-buildpackage -b`, sin pruebas).
2. Levanta un contenedor con nombre único `tlania-lc-<repo>-…` desde `tlania/base:deb13-clean` con
   los ajustes de `compose.yaml` (`--cgroupns=host`, tmpfs en `/run`, `/run/lock` y `/tmp`,
   `/sys/fs/cgroup` rw, `SIGRTMIN+3`) e instala `dpkg-dev` (`dpkg-parsechangelog`).
3. Prepara lo que la prueba necesita, con `deb/repo` (`make debs`) como fuente de los demás
   paquetes de Tlania:
   - modo `siblings` (la prueba lee `$TLANIA_DEB_DIR/siblings/<paquete>_*.deb`): copia de
     `deb/repo` los hermanos que la prueba nombra; la prueba los instala;
   - modo `preinstall` (las demás): instala antes los paquetes en prueba con sus dependencias
     desde `deb/repo`, como la CI deb13.

   Usa una copia de `deb/repo` cuyo índice `Packages` omite los paquetes en prueba (apt nunca toma
   la versión vieja del repositorio) y siempre `--no-install-recommends`: los Recommends de
   `tlaniapbx` traen módulos viejos de `deb/repo` que tapan el paquete en prueba.
4. Corre la prueba como root con `TLANIA_DEB_DIR`, imprime una línea `RESUMEN: <repo> pass=N
   fail=M rc=R …` y borra el contenedor siempre (también si falla la construcción o el arranque).
   Sale con el código de la prueba; 2 por un error de uso, 3 si falla la construcción, el
   contenedor o la preparación.

`--upgrade-from` instala primero esa versión anterior (dependencias desde `deb/repo`) y el paquete
en prueba la actualiza. Ajustes por repositorio en `lifecycle/<repo>.conf` (variables de shell):
`DOCKER_ARGS` (p. ej. `--cap-add NET_ADMIN` para nftables en `tlania-security`), `MODE`,
`SIBLINGS`, `EXTRA_DEBS` (paquetes de `deb/repo` junto al paquete en prueba) e `INSTALL`
(paquetes de `deb/repo` instalados antes). Cada corrida deja sus `.deb`, la copia del repositorio y
los logs en `~/.cache/tlania-lifecycle/<repo>-…` (`LIFECYCLE_WORK`). `tests/lifecycle_runner_test.sh`
prueba el manejo de argumentos y la limpieza con un `docker` simulado.

## Notas de prueba

- Para registrar una extensión PJSIP desde SIPp hay que restringir el `match` de `[sipp-identify]` en `pjsip_custom.conf` (`PBX_SUBNET`, 172.30.0.0/24 por omisión, identifica cualquier IP de la red Docker como el endpoint `sipp`) y registrar con `-au`/`-ap`; para que SIPp conteste las llamadas que origina el panel, usar un escenario fuera de llamada (`-oocsf`).
- Docker reutiliza las IP fijas (`--ip`) con otra MAC: el vecino ARP viejo hace fallar la llamada siguiente desde la misma IP. Antes de repetir una prueba desde la misma IP: `ip neigh flush to <ip>` en `pbx`.
- Prueba de humo de la base: `deb-build/hello/` se construye con `dpkg-buildpackage` (lintian sin errores) en `deb-build:13` y se instala en un contenedor de `base:deb13`; `curl -sk https://127.0.0.1:39443/healthz.php` debe responder `ok php=8.4… user=asterisk`. `sudo docker compose -f base-deb13/compose.yaml up -d` levanta esa base (proyecto `tl13`, contenedor `tl13-base-1`, solo 127.0.0.1:39080/39443).
- Al pasar archivos al contenedor `tl13-base-1`, no usar `docker cp` hacia `/tmp/`: `/tmp` es un montaje tmpfs y la copia queda oculta; usar `/root/`.

## Advertencias

- La configuración de `asterisk/config/` es **solo de prueba**: el endpoint `sipp` acepta llamadas sin autenticación desde la red Docker, y la contraseña AMI es fija. No usarla fuera de este entorno.
- El contenedor `pbx` monta `/sys/fs/cgroup` y usa `cgroup: host` para que systemd funcione. Es un entorno de laboratorio, no de producción.
