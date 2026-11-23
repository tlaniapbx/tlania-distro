# Instalación desde la ISO

La ISO instala Tlania 0.1.0-alpha.2 completa **sin conexión a Internet**: el sistema base de
Debian 13, Asterisk 24, PHP 8.4, MariaDB 11.8 y todos los módulos de Tlania viajan en el propio disco.
El instalador es el de Debian (debian-installer), con los valores de Tlania ya propuestos.

> **Atención:** la instalación borra el disco que elija. Tlania 0.1.0-alpha.2 es una prueba de
> concepto, no apta para producción.

## Ruta rápida

1. Arranque el equipo desde la ISO (UEFI o BIOS, con o sin Secure Boot).
2. En el menú de arranque pulse `Enter` sobre **Install Tlania 0.1.0 alpha** (la entrada
   predeterminada; arranca sola a los 10 segundos).
3. Responda las preguntas del instalador (abajo): idioma, teclado, nombre del equipo, contraseñas,
   zona horaria y disco.
4. Espere al final: el instalador copia los paquetes del disco y reinicia el equipo. Retire la ISO.
5. Continúe con el [primer arranque](06-primer-arranque.md).

## Menú de arranque

El mismo menú aparece con BIOS y con UEFI.

| Entrada | Uso |
|---|---|
| **Install Tlania 0.1.0 alpha** | Predeterminada. Instalador en modo texto |
| **Install Tlania 0.1.0 alpha (graphical)** | El mismo instalador en modo gráfico |
| **Rescue** | Modo de rescate del instalador de Debian, para reparar un sistema ya instalado |

**Secure Boot:** la cadena de arranque (shim, GRUB y núcleo) es la de Debian, firmada por Debian y
sin modificar, así que la ISO y el sistema instalado arrancan con Secure Boot activo.

## Preguntas del instalador

El instalador propone los valores de Tlania; cada uno se puede cambiar.

| Paso | Qué responder |
|---|---|
| Idioma, país | Propuestos: español y México (`es_MX.UTF-8`; el inglés `en_US.UTF-8` se instala también) |
| Teclado | Propuesto: latinoamericano (`latam`) |
| Red | Con un cable conectado y DHCP se configura sola. Sin red, el instalador lo avisa y se puede continuar sin configurarla: la instalación no la necesita |
| Nombre del equipo y dominio | El nombre de la central (aparece en el certificado HTTPS) y su dominio, si tiene |
| Contraseña de `root` | Una contraseña fuerte, escrita dos veces. Es la cuenta del sistema operativo, distinta del usuario web `admin` |
| Usuario | Nombre y contraseña de una cuenta personal de administración; queda en el grupo `sudo` |
| Zona horaria | Propuesta: `America/Mexico_City`. Elija la de su sitio: el registro de llamadas y la agenda usan esta zona |
| Disco | Propuesto: «Guiado - utilizar todo el disco y configurar LVM», todo en una partición. Elija el disco y confirme el borrado y la escritura de los cambios |
| Cargador de arranque | Si el instalador pregunta dónde instalar GRUB, elija el disco donde instaló Tlania |

Los paquetes no se eligen: el instalador instala el sistema estándar de Debian, el servidor SSH y
el metapaquete `tlania` desde el propio disco. No se pregunta por un espejo de red. Antes de
instalarlos aplica las actualizaciones de seguridad de Debian que trae el disco (`safe-upgrade`),
así que el sistema queda al nivel de los paquetes de la ISO aunque no tenga red.

Los paquetes de Debian del disco corresponden a una fecha fija del archivo de Debian
(snapshot.debian.org); la fecha figura en la línea `# debian:` de `packages.tsv`, en la raíz de la
ISO. Las actualizaciones posteriores llegan con `apt` cuando el equipo tiene red
([Actualizaciones](14-actualizaciones.md)).

En las máquinas virtuales de prueba (2 vCPU, 4 GB, disco de 20 GB, sin red) la instalación tardó
entre 7 y 8 minutos y el primer arranque unos 2 minutos más; el tiempo depende sobre todo de la
velocidad del disco.

## Qué deja instalado

- `/etc/tlania-release` con la versión de Tlania. `/etc/os-release` sigue siendo el de Debian 13:
  el sistema base no se modifica.
- `/etc/apt/sources.list.d/tlania.sources`: el repositorio de Tlania, firmado con su clave
  ([Actualizaciones](14-actualizaciones.md)).
- `/etc/apt/sources.list.d/debian.sources`: los espejos de Debian (`trixie`, `trixie-updates` y
  `trixie-security`), que se usan cuando el equipo tiene red.
- Una copia de los paquetes del disco en `/var/lib/tlania/pool`, como fuente local en
  `/etc/apt/sources.list`: permite instalar desde ella sin red. La entrada del CD queda comentada.
- El servidor SSH y la cuenta personal en el grupo `sudo`.
- El primer arranque pendiente (servicio `tlania-firstboot`).
- El registro de la etapa final del instalador en `/root/tlania-install.log` (sin contraseñas).

Al reiniciar, el [primer arranque](06-primer-arranque.md) pide en la consola las contraseñas de
administración.

## Instalación desatendida

Para instalar sin responder preguntas, conecte además un segundo disco (una ISO o una memoria
USB con sistema de archivos FAT) con la etiqueta de volumen **`TLANIAANS`** que contenga:

| Archivo | Uso |
|---|---|
| `tlania-answers.cfg` | Obligatorio. Respuestas del instalador en formato preseed de Debian (disco, contraseñas, nombre del equipo, confirmaciones) |
| `firstboot.answers` | Opcional. Las contraseñas del [primer arranque](06-primer-arranque.md#sin-consola-archivo-de-respuestas); se copia a `/etc/tlania-firstboot.answers` (dueño `root`, modo `0600`) |
| `late.sh` | Opcional. Script que se ejecuta dentro del sistema instalado al final de la instalación |

Si el volumen no tiene `tlania-answers.cfg`, no cambia nada y la instalación sigue siendo la
atendida.

> **Riesgo:** cualquier equipo que arranque la ISO con un volumen `TLANIAANS` conectado se borra
> y se instala sin preguntar. Úselo solo con el equipo destino aislado y retire el volumen al
> terminar.

Ejemplo de `tlania-answers.cfg` para un equipo sin red con el disco `/dev/vda` (cambie el disco,
el nombre y las contraseñas):

```text
d-i netcfg/enable boolean false
d-i netcfg/get_hostname string tlania
d-i netcfg/get_domain string localdomain
d-i passwd/root-login boolean true
d-i passwd/root-password-crypted password <hash-de-la-contraseña-de-root>
d-i passwd/make-user boolean true
d-i passwd/user-fullname string Usuario
d-i passwd/username string usuario
d-i passwd/user-password-crypted password <hash-de-la-contraseña-del-usuario>
d-i time/zone string America/Mexico_City
d-i partman-auto/disk string /dev/vda
d-i partman-lvm/device_remove_lvm boolean true
d-i partman-md/device_remove_md boolean true
d-i partman-lvm/confirm boolean true
d-i partman-lvm/confirm_nooverwrite boolean true
d-i partman-partitioning/confirm_write_new_label boolean true
d-i partman/choose_partition select finish
d-i partman/confirm boolean true
d-i partman/confirm_nooverwrite boolean true
d-i grub-installer/bootdev string default
d-i finish-install/reboot_in_progress note
```

- Cada hash se genera con `openssl passwd -6` (pide la contraseña sin mostrarla).
- Para crear el volumen como imagen ISO, con los archivos en el directorio `respuestas/`
  (paquete `xorriso`):

```sh
xorriso -as mkisofs -V TLANIAANS -J -r -o respuestas.iso respuestas/
```

## Si algo falla

| Síntoma | Qué hacer |
|---|---|
| El equipo no arranca desde la ISO | Revise el orden de arranque en el firmware y que la memoria USB se grabó byte a byte ([Descarga](02-descarga-y-verificacion.md#grabar-la-iso)) |
| Error al ejecutar una orden preconfigurada (*Failed to run preseeded command*) al final | La comprobación final de la instalación falló. El detalle está en la consola de registro del instalador (`Alt+F4`; `Alt+F1` vuelve); verifique la ISO y repita la instalación |
| Errores al leer paquetes del disco | La ISO está dañada o mal grabada: verifíquela ([Descarga y verificación](02-descarga-y-verificacion.md)) |
