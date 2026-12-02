# ENV-docker: entornos Docker de Debian 13

## Estado
**HECHO (2026-11-21).** Pasos 1-7 ejecutados en la máquina de desarrollo; todas las salidas observadas están abajo. Los pendientes para el port de la plataforma y el empaquetado quedan al final.

| Elemento | Estado |
|---|---|
| Imagen `tlania/deb-build:13` | construida (ya existía, verificada: `b8f98b3b2404`, 1.2 GB) |
| El `.deb` hello se construye sin avisos de lintian | **probado** (`dpkg-buildpackage` + `lintian --info`: 0 errores, 0 avisos, ninguna salida) |
| `tlania/base:deb13` construida y arrancada | **probado** (`compose up`, contenedor `tl13-base-1`) |
| systemd `running`, sin unidades fallidas | **probado** (primer arranque, no hizo falta enmascarar nada más allá de la lista del Dockerfile) |
| El `.deb` hello se instala en el contenedor base y se ejecuta | **probado** (`tlania-hello ok on Debian 13.7`) |
| healthz | **probado** (`ok php=8.4.28 user=asterisk`) |

Comandos (ejecutados desde `tlania-distro/docker`; `OUT=$(mktemp -d); chmod 777 $OUT`):
1. `sudo docker images | grep tlania/deb-build`: presente
2. `sudo docker run --rm -v "$PWD/deb-build/hello:/src/tlania-hello:ro" -v "$OUT:/out" tlania/deb-build:13 sh -c 'cp -a /src/tlania-hello /tmp/b && cd /tmp/b && dpkg-buildpackage -us -uc -b && lintian --info ../*.changes && cp ../*.deb /out/'`: sin avisos
3. `sudo docker build -t tlania/base:deb13 base-deb13`: éxito
4. `sudo docker compose -f base-deb13/compose.yaml up -d`: `tl13-base-1` en marcha, puertos solo en 127.0.0.1:39080/39443
5. `sudo docker exec tl13-base-1 systemctl is-system-running --wait`: `running`
6. `sudo docker cp $OUT/tlania-hello_5.0.0.1_all.deb tl13-base-1:/tmp/ && ... apt-get install`: **ver el detalle de abajo; usar `/root/`, no `/tmp/`**
7. `curl -s http://127.0.0.1:39080/healthz.php`: `ok php=8.4.28 user=asterisk` (antes de la prueba de la pila web, `S-WEB.md`; después, el `tlania.conf` del framework redirige todo http → https en el **mismo** puerto, así que desde el host hay que usar `curl -sk https://127.0.0.1:39443/healthz.php`, con el mismo cuerpo)

**Detalle (docker cp frente a tmpfs):** `docker cp <file> container:/tmp/` informa de éxito, pero el archivo no se ve: `docker cp` escribe en la capa de la imagen y `/tmp` es un montaje tmpfs en este contenedor (compose `tmpfs: [/run, /run/lock, /tmp]`), así que la copia queda oculta. Copiar a `/root/` (o a cualquier ruta que no sea tmpfs) y `apt-get install -y /root/tlania-hello_5.0.0.1_all.deb`.

## Pregunta
¿Se pueden construir la cadena de herramientas `.deb` de Tlania y una base de pruebas con systemd usando solo paquetes de Debian 13 sin modificar (Tlania no reconstruye ni parcha paquetes de Debian) y solo drop-ins (la regla de configurar sin editar conffiles de otros paquetes)?

## Método
Los pasos 1-7 listados en Estado, ejecutados en ese orden en la máquina de desarrollo, más las comprobaciones de diseño medidas abajo (policy-rc.d y la fusión del pool repetido de FPM).

## Salida observada

### Disponibilidad de paquetes (probada antes)
```
$ sudo docker pull -q debian:13 && sudo docker image inspect debian:13 --format '{{index .RepoDigests 0}}'
debian@sha256:9c6e381421d0f48d1b8133e573f33c185ee16cbf505eda9c4a8a4791b25ea8a6
dh-php: 5.10            piuparts: 1.6.0          aptly: 1.6.1+ds1-3
xorriso: 1.5.6-1.2+b1   shellcheck: 0.10.0-1     debhelper: 13.24.2
lintian: 2.122.0+deb13u1
php8.4-cli / php8.4-fpm: 8.4.28-1~deb13u1
apache2: 2.4.71-1~deb13u1
mariadb-server: 1:11.8.9+ds-0+deb13u1
odbc-mariadb: 3.1.15-5  libapache2-mod-fcgid: 1:2.3.9-4
/etc/debian_version: 13.7
Server Version: 29.9.3 / Storage Driver: overlayfs / Cgroup Driver: systemd / Cgroup Version: 2
```

### Paquete hello (paso 2, recortado)
```
dpkg-buildpackage: info: source package tlania-hello / version 5.0.0.1
dpkg-deb: building package 'tlania-hello' in '../tlania-hello_5.0.0.1_all.deb'.
dpkg-buildpackage: info: binary-only upload (no source included)
(lintian --info: no output, exit 0 → 0 errors, 0 warnings)
-rw-r--r-- 2016 tlania-hello_5.0.0.1_all.deb
```

### Imagen base + arranque (pasos 3-5)
```
Successfully built f1d90f10506d / Successfully tagged tlania/base:deb13
tl13-base-1  Up  127.0.0.1:39080->80/tcp, 127.0.0.1:39443->443/tcp
$ sudo docker exec tl13-base-1 systemctl is-system-running --wait
running            (rc=0; systemctl --failed: empty)
```
La lista de unidades enmascaradas del Dockerfile (temporizadores de apt/dpkg, getty, console-getty, logind) bastó: ninguna unidad falló y no hubo que enmascarar nada más.

### policy-rc.d (diseño verificado en ambos sentidos)
Durante `docker build`, ningún postinst intentó arrancar un servicio (la construcción terminó; mariadb no corre dentro de una capa). En el contenedor en marcha, `systemctl is-active mariadb apache2 php8.4-fpm cron` → todos `active`, y el `.deb` hello se instaló sin problemas (los servicios ya se pueden arrancar). Nota sobre `ls -l /sbin/pidof`: ver la hipótesis 7 de la prueba de MariaDB (`S-DB.md`).

### Instalación de hello + healthz (pasos 6-7)
```
Setting up tlania-hello (5.0.0.1) ...
tlania-hello ok on Debian 13.7
$ curl -s http://127.0.0.1:39080/healthz.php
ok php=8.4.28 user=asterisk
$ ps -o user,args -C php-fpm8.4 -C apache2
root     php-fpm: master process (/etc/php/8.4/fpm/php-fpm.conf)
root     /usr/sbin/apache2 -k start
www-data /usr/sbin/apache2 -k start
www-data /usr/sbin/apache2 -k start
asterisk php-fpm: pool tlania
asterisk php-fpm: pool tlania
```

### Fusión del pool repetido de FPM (pregunta de diseño, medida)
`pool.d/zz-tlania-www-off.conf`, que vuelve a abrir `[www]`, **se fusiona con el pool de serie** (FPM mantiene un único `[www]` y gana el último valor):
```
$ php-fpm8.4 -tt 2>&1 | grep -A6 'NOTICE: \[www\]'
NOTICE: [www]
NOTICE:  user = www-data
NOTICE:  listen = /run/php/php8.4-fpm-www-disabled.sock
NOTICE:  listen.owner = root
NOTICE:  listen.mode = 0600
NOTICE:  pm = ondemand
NOTICE:  pm.max_children = 1
```
`ps` muestra cero workers `pool www`; solo `pool tlania` (asterisk). La alternativa 1 (configuración global propia de FPM) **no** hace falta.

## Diseño (verificado, con una enmienda)
- **deb-build**, **policy-rc.d**, **systemd como PID 1**, **usuario asterisk**, **pool de php-fpm**, **sesiones**, **Apache**: todo como estaba escrito; el comportamiento queda confirmado por las salidas anteriores.
- **Desactivar el pool `www` de serie**: confirmado que funciona mediante la fusión de la sección repetida `zz-` (ver la medición anterior). No hace falta alternativa.
- Enmienda: `docker cp` dentro de `/tmp` queda oculto por el montaje tmpfs (detalle anterior); usar `/root/` para pasar archivos a este contenedor.

## Resultado
**Establecido.** `tlania/deb-build:13` construye un `.deb` sin avisos de lintian; `tlania/base:deb13` arranca systemd en `running` (0 unidades fallidas) con Apache (www-data) + pool de php-fpm `tlania` (asterisk) + MariaDB 11.8; el `.deb` hello se instala y se ejecuta dentro del contenedor base en marcha; healthz responde `ok php=8.4.28 user=asterisk`. Todo procede del archivo propio de Debian, solo con drop-ins.

## Decisión
**Confirmada la regla de solo drop-ins** (solo drop-ins bastó para toda la imagen base: pool.d, mods-available, conf-available; no se tocó ningún conffile de otro paquete). **Confirmada en parte aquí la pila web** (Apache www-data + pool asterisk sirven PHP; la prueba completa a nivel de aplicación es `S-WEB.md`). Ninguna decisión cambió.

## Pendientes para el port de la plataforma y el empaquetado
- Integrar `docker/deb-build/README.md` en `docker/README.md`; añadir los objetivos `deb-build` / `base-deb13` a `docker/Makefile` (pendiente: esos archivos no se editaron en esta prueba).
- `packages@tlania.invalid` en el changelog de hello es una dirección de mantenedor provisional; sustituirla por la real del proyecto cuando los paquetes reales la incluyan.
- Directorios temporales de esta ejecución (fuera del repositorio): `/tmp/gp187EQ9/gasq0ocW/tmp.kHhL1LhIPa` (`.deb` hello), `/tmp/gp187EQ9/gasq0ocW/tmp.qCarwTn1Mq` (copias por rsync), `/tmp/sweb-*` (artefactos de curl).
