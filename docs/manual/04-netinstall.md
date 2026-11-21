# Netinstall: instalar sobre un AlmaLinux 10 existente

El netinstall convierte un AlmaLinux 10 x86_64 recién instalado (instalación mínima) en una
central Tlania, descargando los paquetes de los repositorios en lugar de la ISO. El resultado es
el mismo que con la ISO. Úselo cuando el proveedor de la máquina (nube, VPS) solo ofrece imágenes
de AlmaLinux.

> Use un sistema limpio: el script avisa si encuentra servicios o datos que Tlania reemplazaría.
> Conserva el estado de SELinux del sistema (se recomienda `enforcing`).

## Ruta rápida

```sh
curl -fsSLO <<T9.7: URL de tlania-netinstall.sh>>
less tlania-netinstall.sh            # revise el script antes de ejecutarlo
bash tlania-netinstall.sh            # interactivo; --yes para automatizar
```

Al terminar, reinicie y siga el [primer arranque](06-primer-arranque.md).

## Qué hace

1. Comprueba las condiciones: AlmaLinux 10.x x86_64, ejecutado como `root`, sistema limpio.
2. Descarga la clave de Tlania y la importa **solo si su huella es**
   `A6D2 4829 7AB2 E6CE E70A  5C5E 755F C777 9BC9 9E1A`; si no coincide, se detiene.
3. Instala `tlania-release` (repositorios y clave de Tlania; trae `epel-release`) y habilita CRB.
4. Instala la central: `dnf install @tlania`. PHP 8.4 viene de AppStream (`php8.4-*`), sin Remi
   `<<T9.7: confirmar PHP del netinstall, ver nota>>`.
5. Deja pendiente el primer arranque (contraseñas y firewall).

Se puede volver a ejecutar: si un paso ya está hecho, lo salta.

## Opciones

| Opción | Efecto |
|---|---|
| `--yes` | No pregunta (automatización) |
| `<<T9.7: otras opciones>>` | |

## Requisitos de red

Salida HTTPS a los repositorios de AlmaLinux, EPEL y Tlania
(`https://tlaniapbx.github.io/tlania-repo/`). Tlania no replica AlmaLinux ni EPEL: vienen de
sus propios espejos.

## Fuentes

| Dato o comando | Fuente |
|---|---|
| Condiciones, huella fijada, `tlania-release`, `@tlania`, idempotencia, `--yes` | `odd/tasks/tlania-distro/phase-09-installer.md` T9.7 |
| Huella | `tlania-distro/docs/release/key-rotation.md:73` |
| `tlania-release` trae `epel-release` | `tlania-release/README.md:13`; `tlania-distro/docs/release/repository.md:41` |
| PHP 8.4 de AppStream en instalaciones nuevas | decisión D9 (revisada); `repository.md:45` |
| AlmaLinux/EPEL no replicados | `tlania-release/src/tlania.repo:3`; decisión D10 |
| `curl`, `less`, `bash` del bloque de ruta rápida | **no ejecutados todavía**: el script se escribe en T9.7 (`<<T9.7>>`) |

## Marcadores pendientes

| Marcador | Lo completa |
|---|---|
| `<<T9.7: URL de tlania-netinstall.sh>>` | T9.7 / T11.7 (URL pública del script) |
| `<<T9.7: otras opciones>>` | T9.7 |
| `<<T9.7: confirmar PHP del netinstall, ver nota>>` | T9.7. Nota: el texto de T9.7 dice "enables EPEL, CRB, Remi stream", que contradice D9 revisado (instalaciones nuevas con AppStream 8.4). Este manual sigue D9; corregir el que no coincida |
| `<<T9.7>>` (traza de la ruta rápida) | T9.7 / T10.7 |
