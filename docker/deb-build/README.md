# Imagen de construcción de paquetes `.deb` (`tlania/deb-build:13`)

Sección para integrar en `docker/README.md` (plan Debian 13, T13.2).

Imagen `debian:13` (fijada por digest) con las herramientas de empaquetado de Debian, todas del archivo oficial (D23):

| Para qué | Paquetes |
|---|---|
| Construir | `build-essential`, `debhelper` 13.24.2 (compat 13), `devscripts`, `dpkg-dev`, `fakeroot`, `equivs`, `dh-php` 5.10 |
| Revisar | `lintian` 2.122, `piuparts` 1.6.0, `shellcheck` |
| Repositorio e ISO | `aptly` 1.6.1, `xorriso` 1.5.6, `gnupg`, `debootstrap` (chroot trixie limpio para resolver el cierre de paquetes de la ISO, Fase 17) |
| Pruebas de los repos | `php8.4-cli`, `sqlite3`, `git` |

`dh-php` existe en trixie; solo sirve para paquetes de extensiones PECL y ningún componente de Tlania lo usa hoy.

Los builds corren como el usuario `build` (uid 1000, sin privilegios; `Rules-Requires-Root: no`, D24). `sudo` sin contraseña solo para `piuparts`, `debootstrap` y `apt-get` (instalar los `Build-Depends` de un repo). Si el uid del equipo no es 1000: `--build-arg BUILD_UID=$(id -u)`.

## Uso

```sh
cd tlania-distro/docker
sudo docker build -t tlania/deb-build:13 deb-build

# Construir un paquete: el árbol fuente va en /src/<paquete>, los .deb salen en /src
sudo docker run --rm -v "$PWD/deb-build/hello:/src/tlania-hello:ro" -v "$OUT:/out" tlania/deb-build:13 \
  sh -c 'cp -a /src/tlania-hello /tmp/b && cd /tmp/b && dpkg-buildpackage -us -uc -b && lintian ../*.changes && cp ../*.deb /out/'
```

`dpkg-buildpackage` escribe los `.deb` en el directorio padre del árbol fuente: por eso el ejemplo copia el árbol a `/tmp/b` (el montaje es de solo lectura y el repo queda limpio). `$OUT` debe ser escribible por el uid 1000.

`piuparts` y `debootstrap` necesitan `chroot` y montajes: ejecutar el contenedor con `--privileged` solo para esos pasos.

## Paquete de prueba (`hello/`)

`deb-build/hello/` es un paquete `Architecture: all` mínimo (`tlania-hello`, compat 13, formato `3.0 (native)`) que comprueba la cadena completa: se construye en esta imagen, pasa lintian sin etiquetas y se instala en `tlania/base:deb13`. Nunca se publica en el repositorio de Tlania.

Resultados medidos: `docs/debian/spikes/ENV-docker.md`.
