# Netinstall: instalar sobre un AlmaLinux 10 existente

> **Pendiente de verificación: T17.4, T20.7** — falta la prueba del netinstall portado a Debian 13 (pasos y opciones del script, anillo de claves con suma fijada, `tlania.sources`, archivo de registro, tiempos, segunda ejecución) y una ejecución fuera del laboratorio. El texto de abajo describe todavía la línea anterior (AlmaLinux 10) y no vale para Debian 13.

El netinstall convierte un AlmaLinux OS 10 x86_64 recién instalado (instalación mínima) en una
central Tlania 0.1.0 alpha, descargando los paquetes de los repositorios en lugar de la ISO. El
resultado es el mismo que con la ISO: mismos paquetes de Tlania, PHP y MariaDB. Úselo cuando el
proveedor de la máquina (nube, VPS) solo ofrece imágenes de AlmaLinux.

> Use un sistema limpio: el script avisa si encuentra un servidor web, una base de datos, una PBX
> o repositorios de Remi, y pide confirmación. Conserva el estado de SELinux del sistema (Tlania se
> prueba en `enforcing`).

> En esta alfa el netinstall descarga los paquetes de Tlania del repositorio en línea, que se
> activa con la publicación (`<<T11.7>>`). Antes de esa fecha solo funciona contra un repositorio
> de prueba (`--repo`).

## Ruta rápida

Como `root`:

```sh
curl -O https://tlaniapbx.github.io/tlania-repo/tlania-netinstall.sh
bash tlania-netinstall.sh            # pregunta antes de cambiar nada
```

Revise el script antes de ejecutarlo. Para automatizar, sin preguntas y con reinicio al final:

```sh
bash tlania-netinstall.sh --yes --reboot
```

Al terminar, reinicie (si no usó `--reboot`) y siga el [primer arranque](06-primer-arranque.md).

## Qué hace

1. Comprueba las condiciones: AlmaLinux OS 10 x86_64, ejecutado como `root`, sistema limpio. En
   otro sistema se detiene; SELinux se informa y no se cambia.
2. Descarga la clave de Tlania y la importa **solo si su huella es**
   `A6D2 4829 7AB2 E6CE E70A  5C5E 755F C777 9BC9 9E1A`; si no coincide, se detiene.
3. Instala `epel-release`, habilita CRB y fija PHP 8.4 (`excludepkgs=php*-8.3.*` en
   `/etc/dnf/dnf.conf`).
4. Instala `tlania-release` (repositorios y clave de Tlania) y luego el grupo `@tlania` con los
   paquetes `php8.4-*` de AppStream. Nunca configura Remi.
5. Habilita los mismos servicios que la ISO y, si firewalld está activo, abre SSH, HTTP/HTTPS,
   SIP/SIPS, 4569/udp y 10000-20000/udp hasta que el primer arranque cargue el firewall de Tlania.
6. Deja pendiente el primer arranque (contraseñas y firewall), que empieza al reiniciar.

Se puede volver a ejecutar: cada paso comprueba antes si ya está hecho. Una segunda ejecución
termina en segundos y no cambia la lista de paquetes. El registro queda en
`/var/log/tlania-netinstall.log`.

## Opciones

| Opción | Efecto |
|---|---|
| `--yes` | No pregunta (automatización); también continúa en un sistema que no parece limpio |
| `--reboot` | Reinicia al terminar para que empiece el primer arranque |
| `--repo URL` | Usa otro repositorio de paquetes de Tlania (espejo o prueba) en lugar del oficial |
| `--key-url URL` | Descarga la clave de otra URL; solo se importa si la huella es la fijada |
| `--no-repo-gpgcheck` | No exige `repomd.xml` firmado (espejos de prueba); los paquetes se siguen verificando con la clave de Tlania |
| `--help` | Muestra la ayuda |

## Requisitos y tiempos

| Elemento | Detalle |
|---|---|
| Sistema | AlmaLinux OS 10 x86_64, instalación mínima (probado en 10.3) |
| Red | Salida HTTPS a los espejos de AlmaLinux y EPEL y al repositorio de Tlania (`https://tlaniapbx.github.io/tlania-repo/`). Tlania no replica AlmaLinux ni EPEL |
| Duración | Unos 5 a 13 minutos según la red (796 s y 315 s en las pruebas); una segunda ejecución, unos 10 s |
| Resultado probado | 997 paquetes, PHP 8.4.27, MariaDB 11.8; tras reiniciar, primer arranque completo y comprobaciones del sistema correctas |

## Fuentes

| Dato o comando | Fuente |
|---|---|
| `curl -O …/tlania-netinstall.sh`, `bash tlania-netinstall.sh`, `--yes --reboot` | `docs/installer/README.md:134-138` |
| Condiciones, sistema limpio, SELinux sin cambios | `netinstall/tlania-netinstall.sh:76-106` |
| Huella fijada | `netinstall/tlania-netinstall.sh:28,108-120`; `docs/release/key-rotation.md:73` |
| EPEL, CRB, exclusión de PHP 8.3 | `netinstall/tlania-netinstall.sh:136-146` |
| `tlania-release`, `@tlania`, `php8.4-*`, sin Remi | `netinstall/tlania-netinstall.sh:18-22,148-166` |
| Servicios y puertos de firewalld | `netinstall/tlania-netinstall.sh:52,168-177` |
| Opciones y registro | `netinstall/tlania-netinstall.sh:5-17,32,54-66` |
| Tiempos, idempotencia, 997 paquetes, PHP 8.4.27, MariaDB 11.8, primer arranque | `docs/installer/results.md:128-135,152` |
| Mismo resultado que la ISO (paquetes de Tlania, PHP y MariaDB idénticos) | `docs/installer/results.md:133-135`; `docs/baseline/iso-vs-vm.md:15` |
| AlmaLinux/EPEL no replicados | `tlania-release/src/tlania.repo:3`; decisión D10 |
| Repositorio de Tlania aún no publicado | `docs/installer/results.md:98-100` |

## Marcadores pendientes

| Marcador | Lo completa |
|---|---|
| `<<T11.7>>` (repositorio en línea activo y script publicado en su URL) | T11.7 |
