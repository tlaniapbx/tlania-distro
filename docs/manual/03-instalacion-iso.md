# Instalación desde la ISO

La ISO instala Tlania completa sin conexión a Internet: el sistema operativo (paquetes de
AlmaLinux OS 10.3), Asterisk 24, PHP 8.4 de AppStream, MariaDB 11.8 y todos los módulos de Tlania.
El instalador arranca en **modo texto** por defecto; la instalación tarda unos 16 minutos en una
máquina virtual de 2 vCPU.

> **Atención:** la instalación borra el disco que elija.

## Ruta rápida

1. Arranque el equipo desde la ISO (UEFI o BIOS).
2. En el menú de arranque elija `<<T9.4: título de la entrada de instalación>>` (entrada
   predeterminada, modo texto).
3. Responda las preguntas del instalador: disco, red y nombre del equipo, contraseña de `root`,
   zona horaria (detalles abajo).
4. Confirme y espere al final; el equipo se reinicia.
5. Continúe con el [primer arranque](06-primer-arranque.md).

## Menú de arranque

| Entrada | Uso |
|---|---|
| `<<T9.4: entrada de instalación (texto)>>` | Predeterminada. Instalador en modo texto (`inst.text`), sin logotipos |
| `<<T9.5: entrada gráfica, si T9.2/U2 la permite>>` | Instalador gráfico |
| `<<T9.4: entrada de verificación del medio>>` | Comprueba la ISO antes de instalar |
| `<<T9.5: entrada de rescate>>` | Rescate de un sistema instalado |

Para añadir opciones de arranque (por ejemplo la [instalación remota](05-instalacion-remota.md)),
pulse `e` sobre la entrada en el menú UEFI (GRUB), edite la línea `linux` y arranque con `Ctrl+X`.

## Preguntas del instalador

En modo texto cada punto del resumen tiene un número; escriba el número para abrirlo y `b` para
comenzar cuando todos estén completos.

| Punto | Qué responder |
|---|---|
| Idioma | `<<T9.5: idioma predeterminado (es_MX con inglés disponible)>>` |
| Teclado | `<<T9.5: latam / us>>` |
| Destino de la instalación | El disco donde se instala Tlania. Particionado automático recomendado (LVM) |
| Red y nombre del equipo | Active la interfaz; dirección fija recomendada para una central |
| Zona horaria | La de su sitio; las CDR y la agenda usan esta zona |
| Contraseña de `root` | Una contraseña fuerte. Es la cuenta del sistema operativo, distinta de la del usuario web `admin` |

Los paquetes no se eligen: la ISO instala siempre el entorno mínimo de AlmaLinux más el grupo
`tlania`. SELinux queda en `enforcing`.

## Qué deja instalado

- `/etc/tlania-release` con `Tlania 1.0`; `/etc/os-release` sigue diciendo AlmaLinux 10.3 (el
  sistema operativo no se modifica).
- Los repositorios de Tlania, AlmaLinux y EPEL configurados (`tlania.repo`, `epel.repo`); ninguna
  referencia al medio de instalación.
- PHP 8.4 de AppStream (`php8.4-*`), sin Remi, y una exclusión en `/etc/dnf/dnf.conf`
  (`excludepkgs=php*-8.3.*`) para que `dnf` no cambie a PHP 8.3 al instalar extensiones.
- En instalaciones UEFI, la entrada de arranque `<<T9.4: nombre de la entrada UEFI>>`.

Al reiniciar, la consola muestra el aviso de Tlania con la dirección de la interfaz web y el
[primer arranque](06-primer-arranque.md) pide las contraseñas de administración.

## Si algo falla

| Síntoma | Qué hacer |
|---|---|
| "missing packages" durante la instalación | La ISO está incompleta o dañada: verifíquela ([descarga](02-descarga-y-verificacion.md)) o use la entrada de verificación del medio |
| El equipo no arranca desde la ISO | Revise el orden de arranque en el firmware; con Secure Boot activo la ISO arranca (cadena shim/GRUB/kernel de AlmaLinux sin cambios) `<<T9.4: verificado con Secure Boot>>` |
| Necesita ver la consola del instalador | `Ctrl+Alt+F2` abre una terminal del instalador |

## Fuentes

| Dato o comando | Fuente |
|---|---|
| Instalación sin red, ~16 min, 2 vCPU | `tlania-distro/docs/installer/prototypes.md:59,70-71` |
| Modo texto por defecto, entrada gráfica opcional | decisión D2; `odd/tasks/tlania-distro/phase-09-installer.md` T9.5; `docs/installer/prototypes.md:111-121` |
| `inst.text` en la línea de arranque | `tlania-distro/docs/installer/prototypes.md:29` |
| Preguntas: disco, red, nombre, contraseña de root, zona; idioma y teclado | `phase-09-installer.md` T9.5 ("Interactive") |
| `@^minimal-environment @tlania`, `selinux --enforcing` | `phase-09-installer.md` T9.5; `prototypes.md:59` |
| Sin repositorio del medio tras instalar; `tlania.repo`, `epel.repo` | `tlania-distro/docs/installer/prototypes.md:73` |
| PHP 8.4.27, sin Remi; `excludepkgs=php*-8.3.*` | `tlania-distro/docs/installer/prototypes.md:128-161` |
| `/etc/tlania-release`, `/etc/os-release` sin cambios | `tlania-release/README.md:13,17-20`; `prototypes.md:109` |
| Aviso de consola con la URL web | `tlania-distro/docs/installer/prototypes.md:72` |
| "missing packages" | `tlania-distro/docs/installer/prototypes.md:60-61` |
| Secure Boot, shim/GRUB sin cambios | decisión D1; `phase-09-installer.md` T9.4 ("Verify") |
| `Ctrl+Alt+F2` | `phase-09-installer.md` T9.1 |
| `e` / `Ctrl+X` en GRUB, números y `b` en el modo texto de Anaconda | comportamiento estándar de GRUB y Anaconda; **no trazado a evidencia del laboratorio** (`<<T9.5>>`) |

## Marcadores pendientes

| Marcador | Lo completa |
|---|---|
| `<<T9.4: título de la entrada de instalación>>`, `<<T9.4: entrada de instalación (texto)>>`, `<<T9.4: entrada de verificación del medio>>` | T9.4 (títulos leídos del `grub.cfg` final) |
| `<<T9.5: entrada gráfica, si T9.2/U2 la permite>>`, `<<T9.5: entrada de rescate>>` | T9.5 |
| `<<T9.5: idioma predeterminado ...>>`, `<<T9.5: latam / us>>` | T9.5 (kickstart) |
| `<<T9.4: nombre de la entrada UEFI>>` | T9.4 (con imagen de actualización: "Tlania"; sin ella: "AlmaLinux", `prototypes.md:102-103`) |
| `<<T9.4: verificado con Secure Boot>>` | T9.4 ("Secure Boot on ... boots") |
| `<<T9.5>>` (teclas de GRUB y Anaconda) | T9.5 (instalación atendida) |
