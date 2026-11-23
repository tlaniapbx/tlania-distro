# Netinstall: instalar sobre un Debian 13 existente

> **Pendiente de verificación: T17.4, T20.7** — probado contra un repositorio de prueba firmado
> en un contenedor systemd de Debian 13 y en una máquina virtual QEMU instalada con la netinst de
> Debian 13 (ver «Tiempos medidos»). Faltan la prueba en el laboratorio Proxmox (LXC y VM; el
> anfitrión del laboratorio no estaba disponible), una ejecución contra el repositorio publicado
> y la URL pública del script, que existen a partir de la publicación (T20.7).

El netinstall convierte un Debian 13 (trixie) amd64 recién instalado en una central Tlania
0.1.0 alpha, descargando los paquetes de Tlania de su repositorio APT y los de Debian de los
espejos de Debian. El conjunto de paquetes es el mismo que instala la ISO (el metapaquete
`tlania`). Úselo cuando el proveedor de la máquina (nube, VPS) solo ofrece imágenes de Debian.

> Use un sistema limpio: el script avisa si encuentra `apache2`, `nginx`, `mariadb-server`,
> `asterisk` o algún `php*-cli` instalados, un `/var/lib/mysql` no vacío, `/etc/asterisk` o un
> origen de PHP de terceros en `/etc/apt/sources.list.d` (por ejemplo `packages.sury.org`), y pide
> confirmación.

> En esta alfa el repositorio de Tlania se activa con la publicación (`<<T20.7>>`). Antes de esa
> fecha el script solo funciona contra un repositorio de prueba (`--repo` con `--keyring-url` y
> `--keyring-sha256`).

## Ruta rápida

Como `root`, en Debian 13 amd64:

```sh
apt-get install -y wget        # si el sistema no lo trae
wget <<T20.7: URL pública de tlania-netinstall.sh>>
bash tlania-netinstall.sh      # pregunta antes de cambiar nada
```

Revise el script antes de ejecutarlo. Para automatizar, sin preguntas y con reinicio al final:

```sh
bash tlania-netinstall.sh --yes --reboot
```

Al terminar, reinicie (si no usó `--reboot`) y siga el [primer arranque](06-primer-arranque.md).
Para un primer arranque sin consola, coloque antes del reinicio el archivo de respuestas
`/etc/tlania-firstboot.answers` descrito en esa página.

## Qué hace

1. Comprueba, antes de escribir nada, que el sistema es Debian 13 (`ID=debian`,
   `VERSION_ID=13` en `/etc/os-release`), que la arquitectura es `amd64`
   (`dpkg --print-architecture`) y que se ejecuta como `root`. Si algo no se cumple, dice qué
   encontró y termina con código 1 sin tocar el sistema.
2. Comprueba si el sistema está limpio (ver arriba) y pide confirmación, salvo con `--yes`.
3. Descarga el paquete `tlania-archive-keyring` (anillo de claves de Tlania) y compara su sha256
   con el valor fijado dentro del script. Si no coincide, no instala nada y termina con código 1.
   Si coincide, lo instala con `dpkg -i`. La clave primaria que contiene es
   `A6D2 4829 7AB2 E6CE E70A  5C5E 755F C777 9BC9 9E1A`.
4. Agrega el origen de Tlania en formato deb822 con `Signed-By:
   /usr/share/keyrings/tlania-archive-keyring.pgp` (nunca `trusted=yes` ni `trusted.gpg.d`),
   ejecuta `apt-get update` e instala `tlania-release`, que deja
   `/etc/apt/sources.list.d/tlania.sources`. Con el repositorio oficial, el origen provisional
   se borra; con `--repo`, se queda `/etc/apt/sources.list.d/tlania-netinstall.sources` y las
   entradas de `tlania.sources` se desactivan (`Enabled: no`).
5. Aplica las respuestas de paquetes del producto (las mismas de la ISO,
   `iso/preseed/debconf-product.cfg`: Postfix como «Internet Site») y ejecuta
   `apt-get install tlania`. Debian habilita y arranca los servicios desde los paquetes; el
   firewall de Tlania lo carga el primer arranque.
6. Deja pendiente el primer arranque (contraseñas de MariaDB y de `admin`, firewall, instalación
   diferida de TlaniaPBX), que empieza al reiniciar.

Si `apt-get update` falla (repositorio inalcanzable, `InRelease` sin firma válida para el anillo
de claves), el script se detiene con código 1 y muestra la primera línea de error de apt.

Se puede volver a ejecutar: cada paso comprueba antes si ya está hecho. Una segunda ejecución
termina con código 0, dice «Tlania is already installed: checking every step again» y no cambia
ningún paquete ni ningún archivo de `/etc/apt`. El registro queda en
`/var/log/tlania-netinstall.log` (modo `0600`).

## Opciones

| Opción | Efecto |
|---|---|
| `--yes` | No pregunta (automatización); también continúa en un sistema que no parece limpio |
| `--reboot` | Reinicia al terminar para que empiece el primer arranque |
| `--repo URL` | Usa otro repositorio APT de Tlania (el directorio que contiene `dists/` y `pool/`; espejo o prueba) en lugar de `https://tlaniapbx.github.io/tlania-repo/debian` |
| `--keyring-url URL` | Descarga el paquete `tlania-archive-keyring` de otra URL; exige `--keyring-sha256` |
| `--keyring-sha256 SUMA` | sha256 (64 hexadecimales) de ese paquete. Los repositorios de prueba también están firmados: se indica su paquete de anillo de claves y su suma; no existe una opción para omitir la firma |
| `--help` | Muestra la ayuda |

## Requisitos y tiempos

| Elemento | Detalle |
|---|---|
| Sistema | Debian 13 amd64 limpio, con systemd |
| Red | Salida HTTP/HTTPS a los espejos de Debian configurados en el sistema y al repositorio de Tlania. Tlania no replica Debian |
| Duración | Depende del disco y de la red: de unos 5 minutos (máquina virtual) a más de una hora (disco duro mecánico lento); ver «Tiempos medidos» |
| Resultado probado | Contenedor: Debian 13 limpio (89 paquetes) → 838 paquetes, `tlania` 0.1.0~alpha1; segunda ejecución sin cambios en `dpkg-query -W` ni en `/etc/apt`; primer arranque completo (sin marcadores pendientes, tabla `inet tlania` cargada); acceso de `admin`, las 84 páginas del menú responden 200 y `/admin/config.php` sin segundo inicio de sesión; los tres casos de fallo (sin red, suma equivocada, anillo de otra clave) terminan con código 1 sin instalar Tlania. QEMU: Debian 13 instalado con la netinst 13.8.0 (246 paquetes) → 910 paquetes; mismas comprobaciones, más las comprobaciones del sistema instalado (`iso/lib/guest-checks.sh`: servicios, versiones, AppArmor, firewall, HTTPS, acceso web) con 43 PASS y 0 FAIL |

### Tiempos medidos

`netinstall/tests/test-netinstall.sh --target …` deja los tiempos en `out/timings.txt`.

| Destino | Sistema de partida | Ejecución 1 | Ejecución 2 | Reinicio + primer arranque |
|---|---|---|---|---|
| Contenedor systemd (`--target docker`), disco duro mecánico | imagen `debian:13`, 89 paquetes | 4549 s, 838 paquetes | 6 s | unos 80 s |
| QEMU/KVM (`--target qemu`), 4 vCPU, 6 GB, UEFI | netinst 13.8.0 desatendida, 246 paquetes | 322 s, 910 paquetes | 3 s | 27 s |
| LXC del laboratorio Proxmox (`--target lxc`) | pendiente | pendiente | pendiente | pendiente |
| VM del laboratorio Proxmox (`--target ssh`) | pendiente | pendiente | pendiente | pendiente |

La primera ejecución descarga los paquetes de Debian de `deb.debian.org`; su duración depende
sobre todo de la red y de la velocidad de escritura del disco.

## Errores frecuentes

| Mensaje | Causa |
|---|---|
| `run as root (found uid N)` | El script no se ejecutó como `root` |
| `Debian 13 required (found …)` / `amd64 required (found …)` | Sistema o arquitectura no admitidos; no se cambió nada |
| `cannot download … nothing installed` | Sin red hacia el repositorio de Tlania, o URL equivocada |
| `keyring package sha256 is …, expected …` | El paquete del anillo de claves no es el esperado; no se instaló |
| `apt-get update failed (E: … is not signed.)` | El repositorio no está firmado con la clave del anillo instalado (o no se alcanza) |
| `… -- run with --yes to continue without a terminal` | Sin terminal y sin `--yes` |

## Fuentes

| Dato o comando | Fuente |
|---|---|
| Opciones, pasos, registro, valores fijados | `netinstall/tlania-netinstall.sh` (cabecera y constantes `KEYRING_VERSION`, `KEYRING_SHA256`, `OFFICIAL_REPO`) |
| Condiciones y rechazos sin tocar el sistema | `netinstall/tests/preconditions_test.sh` |
| Ejecuciones 1 y 2, casos de fallo, primer arranque, GUI, tiempos | `netinstall/tests/test-netinstall.sh`; `odd/tasks/tlania-debian13/phase-17-installer.md` T17.4 Evidencia |
| Anillo de claves, huella, suites, URL base | `docs/release/repository.md` («Cadenas fijadas») |
| Respuestas de paquetes del producto | `iso/preseed/debconf-product.cfg` |
| Archivo de respuestas del primer arranque | [06-primer-arranque.md](06-primer-arranque.md) |

## Marcadores pendientes

| Marcador | Lo completa |
|---|---|
| `<<T20.7>>` (repositorio publicado y URL pública del script; `KEYRING_SHA256` igual al paquete publicado) | T20.7 |
