# Actualizaciones de un sistema Tlania instalado

Política de actualizaciones del sistema instalado. Los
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
| Paquetes de Tlania (origen `Tlania`) | solo cuando el administrador actualiza: página de actualizaciones de la interfaz web o `apt` |
| Núcleo (`linux-image*`, `linux-headers*`) con `tlania-dahdi` instalado | nunca de forma automática; a mano, después de comprobar que DAHDI compila para el núcleo nuevo |
| Reinicio del equipo | nunca automático |
| Reinicio de Asterisk | nunca automático: `needrestart -b` lo informa como servicio pendiente de reinicio |

Ninguna actualización de Debian se retiene, salvo el núcleo cuando DAHDI está instalado.

## Archivos que aplican la política

| Archivo | Paquete | Contenido |
|---|---|---|
| `/etc/apt/apt.conf.d/52tlania-unattended-upgrades` | `tlania-release` | se ordena después de `50unattended-upgrades` (que no se edita): `#clear Unattended-Upgrade::Origins-Pattern;` y un único patrón `origin=Debian,codename=${distro_codename}-security,label=Debian-Security`; `Unattended-Upgrade::Automatic-Reboot "false";`; `APT::Periodic::Update-Package-Lists "1";` y `APT::Periodic::Unattended-Upgrade "1";` |
| `/etc/apt/apt.conf.d/53tlania-dahdi-kernel` | `tlania-dahdi` (desde `0.1.0~alpha3+1`) | `Unattended-Upgrade::Package-Blacklist { "linux-image"; "linux-headers"; };` — llega con `tlania-dahdi`; como todo archivo de configuración de un paquete, `apt remove` lo deja y solo `apt purge tlania-dahdi` lo borra |
| `/etc/needrestart/conf.d/50-tlania.conf` | `tlania-release` | `needrestart` reinicia servicios sin preguntar, avisos de núcleo y microcódigo no interactivos, `asterisk.service` excluido de los reinicios automáticos |
| `/etc/apt/preferences.d/tlania` | `tlania-release` | origen `Tlania` con prioridad 600 (sus paquetes ganan a cualquier candidato homónimo); `forky` con -1 hasta que esté soportado |

Todos son archivos propios (drop-ins): ningún conffile de otro paquete se edita, de modo que las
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
| `tlania-13-testing` | habilitada | todas las versiones publicadas; durante las versiones preliminares es el único canal con paquetes |
| `tlania-13` | `Enabled: no` | vacía durante las versiones preliminares (alpha, beta y rc); recibirá la primera versión final por promoción |
| `tlania-13-testing` (`deb-src`) | `Enabled: no` | paquetes fuente |

El cambio de canal está en `repository.md` («Cambio de canal»).

### Antes de la publicación

Hasta que se publique el repositorio, ninguna suite existe en
`https://tlaniapbx.github.io/tlania-repo/debian` (404), así que en un sistema instalado antes de la
publicación (la prueba de instalación conjunta de los paquetes, los ensayos de validación en el laboratorio) `apt-get update` sale con 100 por
la estrofa `tlania-13-testing`.

Decisión: el valor por defecto que distribuye `tlania-release` **no cambia**: `tlania-13-testing`
habilitada, `tlania-13` y `deb-src` desactivadas. Motivos, con su fuente:

- La primera suite que crea la publicación es `tlania-13-testing` (`repo/publish.sh testing`) y la
  versión preliminar se publica solo ahí (la publicación consiste en publicar en `tlania-13-testing` y dejar `tlania-13` creada y
  vacía). Con `tlania-13` habilitada un sistema publicado no recibiría ninguna actualización.
- La publicación usa el snapshot de la candidata **sin reconstruir**: el `tlania-release` de la versión es el mismo
  que se valida antes de publicar. Un valor por defecto desactivado «hasta publicar» quedaría desactivado en
  la versión publicada y dejaría cada versión preliminar instalada sin canal de actualizaciones.
- La ISO, el netinstall y el repositorio se publican en el mismo paso de la publicación (y el netinstall necesita
  el repositorio publicado): ningún sistema de un usuario existe antes de la publicación.
- apt no tiene ninguna opción de deb822 para ignorar una suite inexistente (un `Release` ausente es
  siempre un error), y `tlania-release` no consulta la red al instalarse (el producto no contacta servicios en línea por su cuenta).

Por eso el ajuste es del entorno previo a la publicación, no del paquete: un sistema de prueba
instalado antes de la publicación desactiva la estrofa con una línea (ucf conserva el cambio en las
actualizaciones de `tlania-release`):

```bash
sudo sed -i '/^Suites: tlania-13-testing$/,/^Enabled:/ s/^Enabled: yes/Enabled: no/' /etc/apt/sources.list.d/tlania.sources
```

y la vuelve a habilitar después de la publicación con la línea inversa (`Enabled: no` → `Enabled: yes`)
o desde el módulo de canal de la interfaz web. Pruebas: `tests/deb_test.sh` de tlania-release fija el
valor distribuido; la fase `aptupdate` de `tests/deb/seam.sh` comprueba ese valor en el sistema
instalado y que `apt-get update` sale con 0 (tal cual una vez publicado el repositorio; antes, después de
esta línea).

## Cómo llega un arreglo a `tlania-13-testing`

1. Commit en el repositorio del componente; el CI `deb13` construye el paquete y pasa sus pruebas.
2. Etiqueta con el nombre de la versión en los 22 repositorios de código (`v0.1.0-beta.2`, `tlania-0.1.0-beta.2-rc1`).
3. El flujo de publicación (`.github/workflows/release.yml`), iniciado a mano: comprueba que cada etiqueta
   tiene una ejecución `deb13` correcta, verifica las sumas de los artefactos, firma la instantánea nueva
   y la prueba en un Debian 13 limpio.
4. El árbol se publica en `tlania-13-testing`. Los sistemas lo ven en el siguiente `apt update` (la
   actualización diaria de listas de `APT::Periodic` o la comprobación de la interfaz web) y el
   administrador decide cuándo actualizar.

## Qué significa «beta» para las actualizaciones

Tlania 0.1.0 beta es una versión preliminar: las funciones de la versión 0.1.0 están definidas, pero sigue en
pruebas y no es apta para producción.

- No se promete una ruta de actualización entre compilaciones beta más allá de `sudo apt update && sudo
  apt full-upgrade`; una compilación beta puede exigir reinstalar.
- `tlania-13` queda vacía mientras la versión lleve «alpha», «beta» o «rc».
- Ninguna versión publicada se borra del pool: un paquete malo se sustituye por una versión mayor, y una
  publicación mala se revierte en el servidor (`publish.sh rollback`); los clientes ven el índice anterior
  en el siguiente `apt update`.

## Reiniciar Asterisk a mano

Una actualización nunca reinicia Asterisk (las llamadas en curso no se cortan): ni la del propio
`tlania-asterisk` ni la de una biblioteca que use (needrestart lo excluye). Para saber si Asterisk usa una
biblioteca ya reemplazada, `sudo needrestart -b` lo lista como `NEEDRESTART-SVC: asterisk.service`
(en esta versión no hay un aviso en la interfaz web). Reiniciar en una ventana sin llamadas:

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
