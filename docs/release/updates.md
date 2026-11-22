# Actualizaciones de un sistema Tlania instalado

Política de la tarea T16.4 (decisiones D21, D26, D33 y D46 de `odd/tasks/tlania-debian13.md`). Los
archivos que la aplican los instala `tlania-release` (repositorio tlania-release); este documento explica
qué hacen y qué puede esperar el administrador.

Tlania se distribuye con paquetes de Debian 13; Tlania no es Debian ni está respaldada por el proyecto
Debian. El sistema base son paquetes de Debian sin modificar, de los espejos de Debian; Tlania solo añade
sus propios paquetes desde su repositorio (`docs/release/repository.md`).

## Resumen

| Qué | Cómo se actualiza |
|---|---|
| Actualizaciones de seguridad de Debian (`Debian-Security`) | solas, cada día, con `unattended-upgrades` |
| Resto de actualizaciones de Debian (versiones puntuales) | cuando el administrador ejecuta `apt` |
| Paquetes de Tlania (origen `Tlania`) | solo cuando el administrador actualiza: página de actualizaciones de la interfaz web (T14.2) o `apt` |
| Núcleo (`linux-image*`, `linux-headers*`) con `tlania-dahdi-dkms` instalado | nunca de forma automática; a mano, después de comprobar que DAHDI compila para el núcleo nuevo |
| Reinicio del equipo | nunca automático |
| Reinicio de Asterisk | nunca automático: queda marcado «reinicio pendiente» |

Ninguna actualización de Debian se retiene, salvo el núcleo cuando DAHDI está instalado.

## Archivos que aplican la política

| Archivo | Paquete | Contenido |
|---|---|---|
| `/etc/apt/apt.conf.d/52tlania-unattended-upgrades` | `tlania-release` | se ordena después de `50unattended-upgrades` (que no se edita): `#clear Unattended-Upgrade::Origins-Pattern;` y un único patrón `origin=Debian,codename=${distro_codename}-security,label=Debian-Security`; `Unattended-Upgrade::Automatic-Reboot "false";`; `APT::Periodic::Update-Package-Lists "1";` y `APT::Periodic::Unattended-Upgrade "1";` |
| `/etc/apt/apt.conf.d/53tlania-dahdi-kernel` | `tlania-dahdi-dkms` | `Unattended-Upgrade::Package-Blacklist { "linux-image"; "linux-headers"; };` — existe exactamente cuando DAHDI está instalado (D46) |
| `/etc/needrestart/conf.d/50-tlania.conf` | `tlania-release` | `needrestart` reinicia servicios sin preguntar, avisos de núcleo y microcódigo no interactivos, `asterisk.service` excluido de los reinicios automáticos |
| `/etc/apt/preferences.d/tlania` | `tlania-release` | origen `Tlania` con prioridad 600 (sus paquetes ganan a cualquier candidato homónimo); `forky` con -1 hasta que esté soportado |

Todos son archivos propios (drop-ins): ningún conffile de otro paquete se edita (D26), de modo que las
actualizaciones de Debian no hacen preguntas. `unattended-upgrades` y `needrestart` son dependencias del
metapaquete `tlania`, así que la política existe en toda instalación, también la de red.

Comprobar en un sistema instalado:

```bash
apt-config dump | grep 'Origins-Pattern::'        # exactamente una línea: la de Debian-Security
apt-config dump | grep -E 'Automatic-Reboot|Package-Blacklist'
sudo unattended-upgrade --dry-run -d               # el registro nombra solo el origen de seguridad
```

## Canales de Tlania

| Suite | Estado en `tlania.sources` | Contenido |
|---|---|---|
| `tlania-13-testing` | habilitada | todas las versiones publicadas; durante la alpha es el único canal con paquetes |
| `tlania-13` | `Enabled: no` | vacía durante la alpha (D21); recibirá la primera versión no alpha por promoción |
| `tlania-13-testing` (`deb-src`) | `Enabled: no` | paquetes fuente |

El cambio de canal está en `repository.md` («Cambio de canal»).

## Cómo llega un arreglo a `tlania-13-testing`

1. Commit en el repositorio del componente; el CI `deb13` construye el paquete y pasa sus pruebas.
2. Etiqueta con el nombre de la versión en los 21 repositorios de código.
3. El flujo de publicación (`.github/workflows/release.yml`), iniciado a mano: comprueba que cada etiqueta
   tiene una ejecución `deb13` correcta, verifica las sumas de los artefactos, firma la instantánea nueva
   y la prueba en un Debian 13 limpio.
4. El árbol se publica en `tlania-13-testing`. Los sistemas lo ven en el siguiente `apt update` (la
   actualización diaria de listas de `APT::Periodic` o la comprobación de la interfaz web) y el
   administrador decide cuándo actualizar.

## Qué significa «alpha» para las actualizaciones

Tlania 0.1.0 alpha es una prueba de concepto: no apta para producción.

- No se promete una ruta de actualización entre compilaciones alpha más allá de `sudo apt update && sudo
  apt full-upgrade`; una compilación alpha puede exigir reinstalar.
- `tlania-13` queda vacía mientras la versión lleve «alpha».
- Ninguna versión publicada se borra del pool: un paquete malo se sustituye por una versión mayor, y una
  publicación mala se revierte en el servidor (`publish.sh rollback`); los clientes ven el índice anterior
  en el siguiente `apt update`.

## Reiniciar Asterisk a mano

Una actualización nunca reinicia Asterisk (las llamadas en curso no se cortan): ni la del propio
`tlania-asterisk` ni la de una biblioteca que use (needrestart lo excluye). Queda la marca «reinicio
pendiente», visible en la interfaz web y en `tlania-apt`. Reiniciar en una ventana sin llamadas:

```bash
sudo asterisk -rx 'core show channels count'   # 0 llamadas activas
sudo systemctl restart asterisk
```

`needrestart -b` lista los servicios que siguen usando bibliotecas antiguas. Un núcleo nuevo solo entra en
uso al reiniciar el equipo, también a mano.

## Volver a una versión anterior de un paquete de Tlania

Todas las versiones publicadas siguen en el pool y en el índice:

```bash
apt list -a tlania-framework                 # versiones disponibles
sudo apt install tlania-framework=<versión>  # apt pide confirmar el cambio a una versión menor
sudo apt-mark hold tlania-framework          # opcional: retenerla hasta nuevo aviso
sudo apt-mark unhold tlania-framework
```
