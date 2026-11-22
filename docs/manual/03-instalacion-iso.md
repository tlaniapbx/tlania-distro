# Instalación desde la ISO

> **Pendiente de verificación: T17.5, T19.2** — faltan las entradas del menú de arranque y el orden de las preguntas del instalador de Debian registrados por el arnés de T17.5, los tiempos de instalación, la instalación desatendida con el disco de respuestas probada en el laboratorio (T19.2) y la nota sobre Secure Boot. El texto de abajo describe todavía la línea anterior (AlmaLinux 10); su enlace a la instalación remota ya no existe (página 5 eliminada).

La ISO instala Tlania 0.1.0 alpha completa sin conexión a Internet: el sistema operativo (paquetes
de AlmaLinux OS 10.3), Asterisk 24, PHP 8.4 de AppStream, MariaDB 11.8 y todos los módulos de
Tlania. El instalador arranca en **modo texto** por defecto. En una máquina virtual de 2 vCPU y
4 GB, la instalación tarda entre 19 y 25 minutos, y el primer acceso web llega unos 33 minutos
después de encender el equipo.

> **Atención:** la instalación borra el disco que elija. Tlania 0.1.0 alpha es una prueba de
> concepto, no apta para producción.

## Ruta rápida

1. Arranque el equipo desde la ISO (UEFI o BIOS; con o sin Secure Boot).
2. En el menú de arranque pulse `Enter` sobre **Install Tlania 0.1.0 alpha** (entrada
   predeterminada, modo texto).
3. En el resumen del instalador complete el destino de la instalación y la contraseña de `root`;
   revise red, nombre del equipo, idioma y zona horaria (detalles abajo). Pulse `b` para comenzar.
4. Espere al final y reinicie el equipo cuando el instalador lo pida.
5. Continúe con el [primer arranque](06-primer-arranque.md).

## Menú de arranque

El mismo menú aparece con BIOS y con UEFI.

| Entrada | Uso |
|---|---|
| **Install Tlania 0.1.0 alpha** | Predeterminada. Instalador en modo texto (`inst.text`), sin logotipos |
| **Install Tlania 0.1.0 alpha (graphical)** | Instalador gráfico (`inst.graphical`) |
| **Test this media & install Tlania 0.1.0 alpha** | Comprueba la suma interna de la ISO (`rd.live.check`) y luego instala en modo texto |
| Troubleshooting → **Install Tlania 0.1.0 alpha in basic graphics mode** | Instalador gráfico sin controlador de video (`nomodeset`) |
| Troubleshooting → **Rescue a Tlania system** | Rescate de un sistema instalado (`inst.rescue`, modo texto) |

Todas las entradas cargan el kickstart de Tlania desde la propia ISO (etiqueta de volumen
`TLANIA-0-1-ALPHA-X86_64`).

Para añadir opciones de arranque (por ejemplo la [instalación remota](05-instalacion-remota.md)),
pulse `e` sobre la entrada en el menú (GRUB), edite la línea `linux` y arranque con `Ctrl+X`.

## Preguntas del instalador

En modo texto cada punto del resumen tiene un número; escriba el número para abrirlo y `b` para
comenzar cuando todos estén completos. El encabezado del instalador dice "Tlania 10.3": es la
versión de AlmaLinux sobre la que se instala, no la de Tlania.

| Punto | Qué responder |
|---|---|
| Idioma | Preseleccionado: español de México (`es_MX.UTF-8`), con inglés (`en_US`) instalado también. Se puede cambiar |
| Teclado | Preseleccionado: latinoamericano (`latam`), con `us` como segunda distribución |
| Zona horaria | Preseleccionada: `America/Mexico_City`. Cámbiela por la de su sitio; las CDR y la agenda usan esta zona |
| Origen de la instalación | Ya definido: el repositorio de la propia ISO. No necesita red |
| Software | Ya definido: entorno mínimo de AlmaLinux más el grupo `tlania` |
| Destino de la instalación | El disco donde se instala Tlania. Particionado automático recomendado (LVM) |
| Red y nombre del equipo | Active la interfaz; dirección fija recomendada para una central |
| Contraseña de `root` | Una contraseña fuerte (el instalador rechaza las débiles). Es la cuenta del sistema operativo, distinta de la del usuario web `admin` |

Los paquetes no se eligen. SELinux queda en `enforcing`.

## Qué deja instalado

- `/etc/tlania-release` con `Tlania 0.1.0 alpha`; `/etc/os-release` sigue diciendo AlmaLinux 10.3
  (el sistema operativo no se modifica).
- Los repositorios de Tlania, AlmaLinux y EPEL configurados (`tlania.repo`, `epel.repo`) y CRB
  habilitado; ninguna referencia al medio de instalación. En esta alfa el repositorio en línea de
  Tlania se activa con la publicación (`<<T11.7>>`); hasta entonces `dnf` informa que no puede
  descargar sus metadatos.
- PHP 8.4 de AppStream (`php8.4-*`), sin Remi, y una exclusión en `/etc/dnf/dnf.conf`
  (`excludepkgs=php*-8.3.*`) para que `dnf` no cambie a PHP 8.3 al instalar extensiones.
- firewalld activo con SSH, HTTP/HTTPS, SIP/SIPS, IAX2 (4569/udp) y RTP (10000-20000/udp) hasta
  que el primer arranque carga el firewall de Tlania.
- En instalaciones UEFI, la entrada de arranque **Tlania** del firmware.
- El registro de la etapa final del instalador en `/root/tlania-install.log` (sin contraseñas).

Al reiniciar, la consola muestra el aviso de Tlania con la dirección de la interfaz web y el
[primer arranque](06-primer-arranque.md) pide las contraseñas de administración.

## Instalación desatendida

Para instalar sin responder preguntas, conecte además un disco o una memoria USB con la etiqueta
de sistema de archivos `TLANIAKS` que contenga un fragmento de kickstart `tlania-extra.ks` (disco,
contraseñas, reinicio, etc.). El kickstart de Tlania lo incluye si lo encuentra; sin ese medio la
instalación es la interactiva de siempre. Como cualquier medio de arranque, requiere acceso físico
al equipo.

## Si algo falla

| Síntoma | Qué hacer |
|---|---|
| "missing packages" durante la instalación | La ISO está incompleta o dañada: verifíquela ([descarga](02-descarga-y-verificacion.md)) o use la entrada "Test this media & install Tlania 0.1.0 alpha" |
| El equipo no arranca desde la ISO | Revise el orden de arranque en el firmware. Con Secure Boot activo la ISO arranca y el sistema instalado también (cadena shim/GRUB/kernel de AlmaLinux sin cambios) |
| Necesita ver la consola del instalador | `Ctrl+Alt+F2` abre una terminal del instalador |

## Fuentes

| Dato o comando | Fuente |
|---|---|
| Tiempos: instalación 1132-1484 s (pruebas automáticas, 2 vCPU, 4 GB, 20 GB), 1235 s en la atendida; acceso web 1955 s tras encender | `docs/installer/results.md:44-46,63-72`; `iso/test-install.sh:150,174` |
| Títulos y opciones del menú (BIOS y UEFI), entrada predeterminada en modo texto | `iso/build-iso.sh:236-252,261-262`; `docs/installer/results.md:25-27`; `docs/installer/README.md:66-76` |
| Etiqueta de volumen `TLANIA-0-1-ALPHA-X86_64` | `iso/build-iso.sh:41` |
| Secure Boot (OVMF con claves de Microsoft): instalador y sistema arrancan, `SecureBoot enabled` | `docs/installer/results.md:32-36` |
| Teclas `Enter`, números del resumen y `b` en la instalación atendida; contraseña débil rechazada | `docs/installer/results.md:40-44` |
| Idioma, teclado, zona horaria, origen, `selinux --enforcing`, firewall, servicios | `iso/tlania.ks:17-25` |
| `@^minimal-environment`, `@tlania`, `php8.4-*` | `iso/tlania.ks:41-61` |
| `excludepkgs=php*-8.3.*`, CRB, `/root/tlania-install.log` | `iso/tlania.ks:63-77` |
| Fragmento desatendido `TLANIAKS` / `tlania-extra.ks` | `iso/tlania.ks:11-15,27-39`; `docs/installer/README.md:90-93` |
| Encabezado "Tlania 10.3" | `docs/installer/results.md:123-124`; `iso/installer/updates/.buildstamp:2-3` |
| `/etc/tlania-release`, `/etc/os-release` sin cambios | `tlania-release/README.md:13,17-20`; decisión D20 |
| `tlania.repo`, `epel.repo`, sin repositorio del medio tras instalar | `docs/installer/prototypes.md:73`; `iso/tlania.ks:78-79` |
| Repositorio de Tlania aún no publicado | `docs/installer/results.md:98-100` |
| Entrada UEFI "Tlania" (`Product=Tlania`) | `docs/installer/prototypes.md:102-103`; `iso/installer/updates/.buildstamp:2` |
| Aviso de consola con la URL web | `docs/installer/results.md:51-54` |
| "missing packages" | `docs/installer/prototypes.md:60-61`; `docs/installer/results.md:11` |
| `Ctrl+Alt+F2` | `odd/tasks/tlania-distro/phase-09-installer.md` T9.1 |
| `e` / `Ctrl+X` en GRUB | comportamiento estándar de GRUB; **no trazado a evidencia del laboratorio** (`<<T10.7>>`) |

## Marcadores pendientes

| Marcador | Lo completa |
|---|---|
| `<<T11.7>>` (repositorio en línea activo) | T11.7 (publicación del repositorio) |
| `<<T10.7>>` (teclas de edición de GRUB) | T10.7 (instalación nueva en hardware o VM) |
