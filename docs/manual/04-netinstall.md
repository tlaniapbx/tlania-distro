# Netinstall: instalar sobre un Debian 13 existente

El netinstall convierte un Debian 13 (trixie) amd64 recién instalado en una central Tlania
0.1.0-alpha.3. Descarga los paquetes de Tlania de su repositorio APT firmado y los de Debian de los
espejos de Debian. Instala lo mismo que la ISO (el metapaquete `tlania`). Úselo cuando el proveedor
de la máquina (nube, servidor privado virtual) solo ofrece imágenes de Debian.

> **Use un sistema limpio.** El script avisa y pide confirmación si encuentra `apache2`, `nginx`,
> `mariadb-server`, `asterisk` o algún `php*-cli` instalados, un `/var/lib/mysql` no vacío,
> `/etc/asterisk` o un origen de PHP de terceros en `/etc/apt/sources.list.d` (por ejemplo
> `packages.sury.org`). Tlania reemplaza la configuración del servidor web, la base de datos y la
> central.

## Ruta rápida

Como `root`, en Debian 13 amd64:

```sh
apt-get install -y wget        # si el sistema no lo trae
wget https://raw.githubusercontent.com/tlaniapbx/tlania-distro/v0.1.0-alpha.3/netinstall/tlania-netinstall.sh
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

1. Comprueba, antes de escribir nada, que el sistema es Debian 13 (`ID=debian` y
   `VERSION_ID=13` en `/etc/os-release`), que la arquitectura es `amd64` y que se ejecuta como
   `root`. Si algo no se cumple, dice qué encontró y termina con código 1 sin tocar el sistema.
2. Comprueba si el sistema está limpio (ver arriba) y pide confirmación, salvo con `--yes`.
3. Descarga el paquete `tlania-archive-keyring` (el anillo con la clave de Tlania) y compara su
   suma SHA-256 con el valor fijado dentro del script. Si no coincide, no instala nada y termina
   con código 1. Si coincide, lo instala. La clave primaria que contiene es
   `A6D2 4829 7AB2 E6CE E70A  5C5E 755F C777 9BC9 9E1A`.
4. Agrega el origen de Tlania (formato deb822, con `Signed-By:
   /usr/share/keyrings/tlania-archive-keyring.pgp`), ejecuta `apt-get update` e instala
   `tlania-release`, que deja `/etc/apt/sources.list.d/tlania.sources`.
5. Aplica las respuestas de paquetes de Tlania (las mismas que usa la ISO, por ejemplo Postfix como
   «Internet Site») y ejecuta `apt-get install tlania`. Los servicios quedan habilitados y en
   marcha; el firewall de Tlania lo carga el primer arranque.
6. Deja pendiente el primer arranque (contraseñas de MariaDB y de `admin`, firewall, instalación de
   los módulos de la PBX), que empieza al reiniciar.

Si `apt-get update` falla (repositorio inalcanzable o índice sin una firma válida para la clave de
Tlania), el script se detiene con código 1 y muestra la primera línea de error de `apt`.

Se puede volver a ejecutar: cada paso comprueba antes si ya está hecho. Una segunda ejecución
termina con código 0, dice `Tlania is already installed: checking every step again` y no cambia
ningún paquete ni ningún archivo de `/etc/apt`. El registro queda en
`/var/log/tlania-netinstall.log` (modo `0600`).

## Opciones

| Opción | Efecto |
|---|---|
| `--yes` | No pregunta (automatización); también continúa en un sistema que no parece limpio |
| `--reboot` | Reinicia al terminar para que empiece el primer arranque |
| `--repo URL` | Usa otro repositorio APT de Tlania (el directorio que contiene `dists/` y `pool/`, por ejemplo un espejo) en lugar del oficial. Deja `/etc/apt/sources.list.d/tlania-netinstall.sources` y desactiva (`Enabled: no`) las entradas de `tlania.sources` |
| `--keyring-url URL` | Descarga el paquete `tlania-archive-keyring` de otra URL; exige `--keyring-sha256` |
| `--keyring-sha256 SUMA` | Suma SHA-256 (64 dígitos hexadecimales) de ese paquete. No existe ninguna opción para omitir la comprobación de la firma |
| `--help` | Muestra la ayuda |

## Requisitos y tiempos

| Elemento | Detalle |
|---|---|
| Sistema | Debian 13 amd64 limpio, con systemd |
| Red | Salida HTTP/HTTPS a los espejos de Debian configurados en el sistema y al repositorio de Tlania |
| Duración | Depende sobre todo de la red y del disco: unos 5 minutos en una máquina virtual con disco rápido; más de una hora con un disco mecánico lento |

Tiempos medidos en pruebas:

| Destino | Sistema de partida | Primera ejecución | Segunda ejecución | Reinicio y primer arranque |
|---|---|---|---|---|
| Máquina virtual (4 vCPU, 6 GB, UEFI) | Debian 13 recién instalado desde la netinst 13.8 oficial, 251 paquetes | 300 s, 910 paquetes | 3 s | 22 s |
| Contenedor con systemd, disco mecánico | Imagen `debian:13`, 89 paquetes | 4549 s, 838 paquetes | 6 s | unos 80 s |

## Errores frecuentes

| Mensaje | Causa |
|---|---|
| `run as root (found uid N)` | El script no se ejecutó como `root` |
| `Debian 13 required (found …)` / `amd64 required (found …)` | Sistema o arquitectura no admitidos; no se cambió nada |
| `cannot download … nothing installed` | Sin red hacia el repositorio de Tlania, o URL equivocada |
| `keyring package sha256 is …, expected …` | El paquete del anillo de claves no es el esperado; no se instaló |
| `apt-get update failed (…)` | El repositorio no se alcanza o no está firmado con la clave de Tlania |
| `… -- run with --yes to continue without a terminal` | Sin terminal y sin `--yes` |
