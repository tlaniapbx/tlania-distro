# Guía de empaquetado Debian de los componentes de Tlania

Contrato de quien empaqueta un componente: con esta guía y la especificación de empaquetado de
ese componente (versión, `Depends`, `module.conf`, archivos y casos de los scripts) se empaqueta
sin consultar nada más. Las reglas R1-R10 que se citan en todo el documento están definidas en la
sección 2.

Fuentes medidas (2026-11-22): paquete piloto nativo `tlania-framework` (rama `debian13`, `debian/`,
`docs/packaging.md` de `tlania-framework` y `tests/deb_*` del árbol de trabajo, aún sin commit), paquete piloto con quilt
`tlania-asterisk` (a2254fa, ejecución 44989408061 en verde), paquetes nativos pequeños
`tlania-config_helpers` (5.0.0.10) y `tlania-release` (28c886c), el esqueleto de CI
`tlania-config_helpers/.github/ci/deb13.sh` + `.github/workflows/deb13.yml` y las lecciones
registradas durante los pilotos. Lo que se midió para esta guía lleva la marca **[medido]** con el
método.

Visión general (arquitectura, mapa de repositorios, construcción de toda la distribución):
[guía para desarrolladores](../desarrollo.md).

## Índice

1. [Propósito, uso y definición de terminado](#1-propósito-uso-y-definición-de-terminado)
2. [Reglas R1-R10 y cómo se cumplen](#2-reglas-r1-r10-y-cómo-se-cumplen)
3. [Nombres, versiones y campos fijos](#3-nombres-versiones-y-campos-fijos)
4. [Tabla R1: nombres Debian 13 confirmados](#4-tabla-r1-nombres-debian-13-confirmados)
5. [Plantillas copiables](#5-plantillas-copiables)
6. [El mecanismo de activadores de los módulos](#6-el-mecanismo-de-activadores-de-los-módulos)
7. [CI y contrato de las pruebas](#7-ci-y-contrato-de-las-pruebas)
8. [Política de lintian y piuparts](#8-política-de-lintian-y-piuparts)
9. [Errores encontrados por los pilotos](#9-errores-encontrados-por-los-pilotos)
10. [Scripts del mantenedor: qué va en cada caso](#10-scripts-del-mantenedor-qué-va-en-cada-caso)
11. [Pendientes de integración (no son de quien empaqueta)](#11-pendientes-de-integración-no-son-de-quien-empaqueta)
- [Apéndice A. Ensayo: tlania-extras con esta guía](#apéndice-a-ensayo-tlania-extras-con-esta-guía)

---

## 1. Propósito, uso y definición de terminado

### 1.1 Cómo se usa

Quien empaqueta un componente trabaja con: esta guía, la especificación de empaquetado de ese
componente, las superficies de edición permitidas para el repositorio y los invariantes de la
distribución (por ejemplo, que un componente nunca edite un archivo de otro paquete). La
especificación manda sobre la guía en lo que nombra (versión, `Depends`, `module.conf`, archivos,
casos de los scripts); la guía manda en la forma (plantillas, reglas, pruebas, CI). Si la
especificación marca un nombre con `?`, el nombre válido es el de la tabla R1 de la sección 4.

La lista de relaciones de la especificación (`Depends`, `Recommends`, `Suggests`) **no es
exhaustiva**: nombra lo que la especificación decide, no todo lo que el paquete lleva. Regla para
las relaciones que tenía la versión anterior del paquete y que la especificación no nombra:

- se conservan con la misma fuerza (una dependencia sigue en `Depends`, una recomendación sigue
  en `Recommends`), con el nombre Debian de la tabla R1 de la sección 4 (`php-pdo` →
  `php8.4-sqlite3`, `php-mbstring` → `php8.4-mbstring`);
- se quitan solo si la especificación las pone en su lista de relaciones eliminadas, si la tabla R1
  dice que el nombre no existe en Debian 13, o si las cubre otra regla (R3: nombres anteriores del
  producto; §3.3: extensiones que trae `php8.4-common`); cada una quitada así va en el informe;
- las restricciones de versión se vuelven a expresar según R1 (sección 2).

Ejemplo real: la especificación de tlania-extras nombra solo `tlania-framework` y
`Recommends: postfix`; el paquete conserva la dependencia anterior de PDO SQLite como
`php8.4-sqlite3` en `Depends` y la recomendación de mbstring como `php8.4-mbstring` en
`Recommends` (`tlania-extras/debian/control:14-19`).

Orden de trabajo de cada repositorio:

1. Leer la especificación de empaquetado y las pruebas del repositorio (son la lista de
   comprobación: archivos instalados, scripts del mantenedor, dependencias).
2. RED: reescribir la prueba de empaquetado para que lea `$TLANIA_DEB_DIR` (sección 7.3) y verla
   fallar porque `debian/` no existe.
3. Escribir `debian/` desde las plantillas (sección 5) y, si es un módulo, `module.conf`.
4. Construir y probar en `debian:13` como lo hace la CI (sección 7.5); lintian sin errores.
5. Prueba como root del estado instalado y del ciclo de vida (sección 7.4).
6. `README.md` con los comandos de construcción e instalación de Debian; `debian/copyright` (R10).
7. Informar a quien integra. Esa persona hace los commits, sincroniza el esqueleto, empuja y
   revisa la CI; cuando el job `deb13` está verde, quien empaqueta borra los archivos de
   empaquetado anteriores a `debian/` (sección 7.6).

### 1.2 Definición de terminado de un paquete de componente

Un componente está terminado cuando se cumplen todas estas condiciones:

- [ ] `debian/` con `source/format` = `3.0 (native)`, `changelog` (sección 3), `control`,
      `rules`, `copyright` DEP-5, un `<paquete>.install` por binario y solo los archivos de
      mantenedor que la especificación pide.
- [ ] `dpkg-buildpackage -us -uc` (fuente + binarios, como el CI) en `debian:13` sin red más
      allá de `apt-get build-dep`.
- [ ] `lintian --fail-on error` sin errores; cada override con su motivo (sección 8).
- [ ] Los scripts del mantenedor cumplen R4: ShellCheck limpio (`shellcheck -s sh`), todos los
      casos de `$1`, nada destructivo fuera de `remove`/`purge`.
- [ ] La prueba de empaquetado (`dpkg-deb -f/-c/-I/-e`) pasa como usuario normal y falla si
      `TLANIA_DEB_DIR` no está definido.
- [ ] La prueba como root (en `.github/ci/asroot`) comprueba dueños, modos, unidades y, si es un
      módulo, las filas de menú tras la pasada y el ciclo remove → purge → reinstalación.
- [ ] Las pruebas que siguen en el repositorio y no tocan el empaquetado pasan igual que antes.
- [ ] `.github/ci/deps`, `skip`, `asroot`, `siblings` y `noinstall` declaran lo necesario
      (sección 7.1); `deb13.sh` y `deb13.yml` no se tocan.
- [ ] `README.md` actualizado; job `deb13` verde en el commit de cabeza; después, los archivos
      de empaquetado y de CI anteriores a `debian/` borrados en su propio commit.
- [ ] Informe a quien integra: rutas temporales usadas, desviaciones de la especificación con su
      motivo, huecos fuera de la superficie permitida.

---

## 2. Reglas R1-R10 y cómo se cumplen

Estas son las diez reglas de empaquetado de los componentes. Cada una se enuncia y, debajo, se
describe el patrón concreto de los pilotos.

**R1** Los nombres en `Depends` marcados con `?` más adelante no están verificados contra trixie
(el inventario de supuestos de EL/RPM dice "verificar"; la investigación de Debian solo verificó
los que no llevan marca): confirme cada uno con `apt-cache policy <nombre>` en `debian:13` y
registre el resultado en la tabla de esta guía antes de usarlo. Las restricciones entre paquetes se
vuelven a expresar contra la primera versión `.deb` de la dependencia.

*Cómo se cumple:* el nombre se toma de la tabla de la sección 4 (confirmada con
`apt-cache policy` en `debian:13` el 2026-11-22). Un nombre que no está en la tabla se confirma
igual (`sudo docker run --rm debian:13 sh -c 'apt-get -qq update; apt-cache policy <nombre>'`) y
se informa a quien integra para añadirlo. Las restricciones entre paquetes de Tlania usan la
primera versión `.deb` de la dependencia que trae lo que el paquete necesita, nunca la forma con
guion de la versión anterior del proyecto (`5.0.0-7`): `tlania-config-helpers (>= 5.0.0.10)`,
`tlaniapbx (>= 2.12.0.27)`, etc. (sección 3.1). Para `tlania-framework` la regla es **la versión
del framework que trae las funciones de `tlania-module-sync` que el módulo necesita**; hoy, para
todo módulo, `tlania-framework (>= 5.0.0.31)` (sección 3.2, donde se dice qué trae esa versión).
Un paquete que necesita una función añadida después usa la versión que la trae (ejemplo:
`tlania-system` → `tlania-framework (>= 5.0.0.34)`, la corrección de `paloMenu::deleteMenu` en un
menú de primer nivel, `tlania-framework/debian/changelog` 5.0.0.34).

**R2** La primera versión de `debian/changelog` es la versión del componente con el número de
publicación siguiente al último de la versión anterior del proyecto (framework `5.0.0-29` →
`5.0.0.30`, tlaniaPBX `2.12.0-26` → `2.12.0.27`, storage `4.0.0-7` → `4.0.0.8`, geoip `1.6.12-8` →
`1.6.12.9`, prosody-auth y packetbl `1.0-8` → `1.0.9`); distribución `tlania-13-testing`.

*Cómo se cumple:* versión = `<versión del componente>.<último número de publicación de la versión
anterior + 1>` (sección 3.1). La distribución es **`trixie`**, no `tlania-13-testing`: lintian da
el error `bad-distribution-in-changes-file` sobre el `.changes`, ningún override lo alcanza, y la
suite de aptly se elige al publicar, no por este campo. Así lo hacen los cuatro pilotos
(`tlania-asterisk`, `tlania-framework`, `tlania-config-helpers`, `tlania-release`); la prueba de
empaquetado lo comprueba (`dpkg-parsechangelog -S Distribution` = `trixie`).

**R3** Ningún `Provides`/`Replaces`/`Breaks`/`Conflicts` nombra paquetes `issabel-*`, `elastix-*` ni
de módulos del kernel (esas líneas del empaquetado anterior se eliminan, no se traducen).

*Cómo se cumple:* las líneas `Obsoletes:`/`Provides: issabel-*` del empaquetado anterior no pasan a
`debian/control`. Un componente no lleva ninguna de esas cuatro relaciones (la única excepción es
`tlania-asterisk`: `Provides/Conflicts/Replaces: asterisk`, que reemplaza al Asterisk de Debian). La
prueba lo afirma sobre `dpkg-deb -f` (patrón de `tlania-framework/tests/deb_package_test.sh`:
ninguna relación nombra `issabel`, `elastix` ni `kernel-module`). Tampoco se nombran en
`debian/changelog` ni en ningún otro archivo del repositorio: la puerta de marca
`tests/no_issabel_test.sh` cuenta la palabra en todo archivo versionado, y la regla `changelog` de
`tests/no_issabel/keep.txt` solo exime el historial de un `.spec`, no `debian/changelog`
(`tlania-distro/rename/tlania-rename:508`, `is_spec`). Las relaciones quitadas se describen sin la
marca, como en `tlania-extras/debian/changelog` 5.0.0.7: "The Obsoletes/Provides of the old
package name are dropped (R3)." (sección 5.2).

**R4** Scripts del mantenedor: `set -e`, POSIX sh, `#DEBHELPER#` conservado, todos los casos de
`$1` atendidos (`postinst configure|triggered|abort-*`,
`prerm remove|upgrade|deconfigure|failed-upgrade`, `postrm remove|purge|upgrade|abort-*|disappear`);
las acciones destructivas solo bajo `remove`/`purge`, nunca bajo `upgrade` (el tipo de riesgo que
destruía estado al sustituir paquetes); `postrm purge` supone que ninguna dependencia sigue
instalada (protecciones con `command -v`).

*Cómo se cumple:* esqueletos de la sección 5.9-5.11: `#!/bin/sh`, `set -e`, un `case "$1"` con
todos los casos y `*) echo "<script> called with unknown argument '$1'" >&2; exit 1`,
`#DEBHELPER#` antes del `exit 0`. `postrm` también acepta `failed-upgrade` (lo hacen los dos
pilotos). En `postinst` se usa la capa de plataforma (`. /usr/share/tlania/platform.sh`); en
`postrm` no: rutas y unidades literales, y cada herramienta externa con `command -v` o
`[ -e helper ]`. ShellCheck limpio con `shellcheck -s sh` (la prueba de empaquetado lo ejecuta).

**R5** Los módulos nunca llaman a `tlania-menumerge`, `tlania-menuremove`, `tlania-dbprocess` ni a
`installer.php` desde sus propios scripts: entregan el directorio del instalador y el activador
del framework hace el trabajo.

*Cómo se cumple:* el módulo instala `/usr/share/tlania/module_installer/<paquete binario>/`
(sin versión) con `menu.xml`, `module.conf` y, si los tiene, `setup/db` e `setup/installer.php`.
Su único script relacionado es el `postrm purge` que deja la petición de borrado y llama a
`dpkg-trigger` (sección 6). La prueba de empaquetado comprueba que ningún script del `.deb`
nombra esas herramientas.

**R6** Ningún paquete escribe en un archivo que pertenece a otro paquete; cada `sed` sobre un
archivo ajeno que hacía el `%post` del empaquetado anterior se convierte en un drop-in, o se
elimina cuando solo reparaba instalaciones anteriores a Tlania (cada eliminación se lista abajo y
la fija una prueba "postinst deja `<archivo>` idéntico byte a byte").

*Cómo se cumple:* solo drop-ins propios (`/etc/apache2/conf-available/*.conf` + `apache2_invoke
enconf`, `/etc/php/8.4/mods-available/*.ini` + `php_invoke enmod`, `pool.d`, `jail.d`,
`sudoers.d`, `conf.d`, `*.service.d/`). Para lo que no admite drop-in, ver la sección 5.13 (ucf)
y la 9 (archivos que son conffiles de otro paquete: `/etc/vsftpd.conf`, `imapd.conf`,
`cyrus.conf`, `/etc/default/tftpd-hpa`). Cada `sed` eliminado queda fijado por una prueba
como root: `cmp` del archivo antes y después de `apt-get install`.

**R7** Los dueños distintos de `root:root` no pueden registrarse en el archivo `.deb` con
`Rules-Requires-Root: no` (supuesto basado en el comportamiento de `dpkg-deb`, confirmado en los
pilotos): se fijan con una entrada de `tmpfiles.d` o en `postinst`, y la prueba de empaquetado
afirma dueño y modo después de instalar.

*Cómo se cumple (confirmado en los pilotos: todo el `dpkg-deb -c` es `root/root`):*
- rutas que el paquete trae (directorios o archivos del `.deb`): `dpkg-statoverride --update
  --add` en `postinst configure`, solo si no hay ya un override (el del administrador se
  respeta); dpkg lo vuelve a aplicar en cada desempaquetado posterior, así que una actualización
  no lo pierde. `postrm purge` quita solo los overrides con nuestro dueño (sección 5.12);
- directorios que no trae el paquete y existen en tiempo de ejecución (`/run/...`, spools
  creados vacíos): `debian/<paquete>.tmpfiles` (`dh_installtmpfiles`);
- archivos generados (logs iniciales, claves): `install -o <user> -g <group> -m <mode> /dev/null
  <ruta>` en `postinst` cuando no existen.
El usuario se crea antes del `chown` (sección 5.12). La prueba como root afirma dueño y modo
(`stat -c '%U:%G %a'`) y que el override existe (`dpkg-statoverride --list`).

**R8** Las unidades pasan por `dh_installsystemd` (enable/start/stop/try-restart generados); no se
escribe a mano `systemctl enable`; no se usan presets. Un script nunca inicia un servicio dentro de
un chroot ni durante la construcción de una imagen (`policy-rc.d` se respeta mediante
`deb-systemd-invoke`).

*Cómo se cumple:* las unidades van a `usr/lib/systemd/system/` (con `<paquete>.install` o como
`debian/<paquete>.<unidad>.service`) y `dh_installsystemd` genera los fragmentos. Variantes en
`override_dh_installsystemd` (sección 5.6): `--no-start` (primer arranque),
`--no-stop-on-upgrade` (Asterisk: una actualización nunca detiene ni reinicia el servicio),
`--name=<unidad>`. Una recarga o reinicio de un servicio de otro paquete se hace con
`deb-systemd-invoke try-reload-or-restart <unidad> || true` (el envoltorio pasa a `systemctl` toda
acción distinta de start/restart/stop; respeta `policy-rc.d`). Los archivos `*.preset` de los
specs se borran.

**R9** Nada bajo `/usr/local`, `/tftpboot` ni `/etc/init.d`; las rutas `/usr/libexec/<paquete>` se
conservan (funcionan tal cual).

*Cómo se cumple:* el destino del archivo cambia en `<paquete>.install` o en
`execute_after_dh_install`, y los llamadores se actualizan en el código (si están en la
superficie) o en `debian/rules` (piloto: `sampler.php` → `/usr/share/tlania/`, `motd.sh` →
`/usr/lib/tlania-framework/`). `/tftpboot` → la clave `dir.tftp_root` de la capa (`/srv/tftp`).
La prueba afirma `dpkg-deb -c | grep -E '/usr/local/|/tftpboot|/etc/init.d/'` vacío.

**R10** `debian/copyright` en DEP-5, generado a partir de `LICENSE`, `NOTICE` y `THIRD_PARTY.md` del
repositorio (se conservan los identificadores de licencia del campo de licencia de la versión
anterior); `README.md` actualizado con los comandos de construcción e instalación de Debian.

*Cómo se cumple:* plantilla de la sección 5.15. Un párrafo `Files: *` con los titulares del
`NOTICE` y la licencia que declaraba la versión anterior del proyecto (identificador SPDX); un
párrafo por componente de `THIRD_PARTY.md` con su ruta, titular y licencia leídos del propio
archivo; `Comment:` con la frase de `NOTICE` que aclara que Tlania no es Debian ni cuenta con el respaldo del proyecto Debian. Licencias comunes:
texto corto que apunta a `/usr/share/common-licenses/`; Expat/BSD: texto completo.

---

## 3. Nombres, versiones y campos fijos

### 3.1 Paquetes de los componentes

Versión = `<versión del componente>.<último número de publicación de la versión anterior + 1>`; las
siguientes suben solo el último número (`5.0.0.31`, …). `tlania-module-sync` traduce la versión Debian a la forma `V-R` de
`tlania-dbprocess` cambiando el último punto por un guion (`5.0.0.30` → `5.0.0-30`, `1.0.9` →
`1.0-9`), así que esta regla no admite otra forma.

| Repositorio | Fuente = binario principal | Versión anterior del proyecto | Primera versión `.deb` | Arquitectura |
|---|---|---|---|---|
| tlania-asterisk | `tlania-asterisk` (+7 binarios desde 24.0.0-6: `-sounds-extra-es`, voz de Tania) | 24.0.0-3 | 24.0.0-4 (quilt) | amd64 |
| tlania-framework | `tlania-framework`, `tlania-framework-themes-extra` | 5.0.0-29 | 5.0.0.30 | all |
| tlania-config_helpers | `tlania-config-helpers` | 5.0.0-4 | ya en 5.0.0.10 | all |
| tlaniaPBX | `tlaniapbx` | 2.12.0-26 | 2.12.0.27 | all |
| tlania-firstboot | `tlania-firstboot` | 5.0.0-9 | 5.0.0.10 | all |
| tlania-pbx | `tlania-pbx` | 5.0.0-19 | 5.0.0.20 | all |
| tlania-my_extension | `tlania-my-extension` | 5.0.0-6 | 5.0.0.7 | all |
| tlania-extras | `tlania-extras` | 5.0.0-6 | 5.0.0.7 | all |
| tlania-control-panel | `tlania-control-panel` | 5.0.0-7 | 5.0.0.8 | all |
| tlania-system | `tlania-system` | 5.0.0-28 | 5.0.0.29 | all |
| tlania-storage | `tlania-storage` | 4.0.0-7 | 4.0.0.8 | all |
| tlania-reports | `tlania-reports` | 5.0.0-13 | 5.0.0.14 | all |
| tlania-agenda | `tlania-agenda` | 5.0.0-13 | 5.0.0.14 | all |
| tlania-security | `tlania-security` | 5.0.0-20 | 5.0.0.21 | all |
| tlania-portknock | `tlania-portknock` | 5.0.0-5 | 5.0.0.6 | amd64 |
| tlania-packetbl | `tlania-packetbl` | 1.0-8 | 1.0.9 | amd64 |
| tlania-geoip | `tlania-geoip` | 1.6.12-8 | 1.6.12.9 | amd64 |
| tlania-email_admin | `tlania-email-admin` | 5.0.0-17 | 5.0.0.18 | all |
| tlania-prosody-auth | `tlania-prosody-auth` | 1.0-8 | 1.0.9 | all |
| tlania-endpointconfig2 | `tlania-endpointconfig2` | 5.0.0-19 | 5.0.0.20 | all |
| tlania-release | `tlania-release` (+3 binarios) | 0.1.0-0.1.alpha1 | 0.1.0~alpha1 | all |

El nombre de la fuente es el del binario principal (sin guion bajo: Debian no lo admite tampoco
en fuentes). Las versiones anteriores (`versión-publicación`) se leyeron de cada repositorio el
2026-11-22.

### 3.2 Campos fijos de `debian/control`

| Campo | Valor |
|---|---|
| `Maintainer` | `Evert Daniel Romero Garrido <tlaniapbx@gmail.com>` (identidad oficial del proyecto; la misma en el remate de cada entrada nueva de `debian/changelog` y en `Upstream-Contact` de `debian/copyright`: con `DEBFULLNAME`/`DEBEMAIL` distintos, lintian marca la subida como NMU. Las entradas antiguas con `tlaniapbx@gmail.com` se conservan) |
| `Build-Depends` | `debhelper-compat (= 13)` + `dh-sequence-installsysusers` si hay `.sysusers` (en compat 13 `dh_installsysusers` no está en la secuencia por defecto) + lo que la construcción ejecute (`sudo` para `visudo -cf`, compiladores y `-dev` de la tabla R1) |
| `Standards-Version` | `4.7.2` |
| `Rules-Requires-Root` | `no` |
| `Homepage`, `Vcs-Browser` | `https://github.com/tlaniapbx/<repositorio>` |
| `Vcs-Git` | `https://github.com/tlaniapbx/<repositorio>.git -b debian13` |
| `Section` | `web` para el framework y los módulos de la interfaz (extras, my-extension, control-panel, reports, agenda); `admin` para ayudantes y módulos del sistema (config-helpers, firstboot, system, storage, security, packetbl, portknock, geoip); `comm` para tlaniapbx, tlania-pbx y endpointconfig2; `mail` para email-admin; `net` para prosody-auth |
| `Priority` | `optional` |
| `Architecture` | `all`; `amd64` para los compilados (Tlania solo publica amd64, como tlania-asterisk) |
| `Depends` | `${misc:Depends}` siempre; `${shlibs:Depends}` en los compilados; `tlania-config-helpers (>= 5.0.0.10)` en todos (capa de plataforma; 5.0.0.10 trae las correcciones de portabilidad a Debian surgidas de la revisión de esa capa); en todo módulo con directorio `module_installer`, `tlania-framework (>= <versión que trae las funciones de tlania-module-sync que el módulo necesita>)`, hoy `tlania-framework (>= 5.0.0.31)`: es la primera versión con el bloqueo de la pasada en el directorio de estado (`/var/lib/tlania/modules/.lock`), el borrado de los datos de un módulo purgado en la misma ejecución que el framework, las actualizaciones SQL pendientes mientras MariaDB está parada y el enlace simbólico contado como base existente (`tlania-framework/debian/changelog` 5.0.0.31). `5.0.0.30` ya no vale para un módulo nuevo. Una función posterior sube el mínimo a la versión que la trae (R1) |
| Otras relaciones | las de la especificación más las de la versión anterior que la especificación no nombra (sección 1.1) |
| `Description` | resumen sin artículo inicial ni el nombre del paquete; cuerpo con sangría de un espacio y ` .` entre párrafos |

### 3.3 La decisión `php8.4-*` frente a `php-*`

Se usan los nombres **versionados** `php8.4-<ext>` (medido en el piloto: los drop-ins viven en
`/etc/php/8.4/` y el pool en `/etc/php/8.4/fpm/pool.d/`, así que el paquete está atado a 8.4)
**más** `php-cli` sin versión en todo paquete que lleve scripts PHP ejecutables: lintian da el
error `php-script-but-no-php-cli-dep` si no aparece ese nombre literal, aunque `php8.4-cli`
tenga `Provides: php-cli` (medido con `apt-cache show php8.4-cli`). Las extensiones del
núcleo (`pdo`, `posix`, `sockets`, `sysvsem`, `ctype`, `fileinfo`, `iconv`, `tokenizer`) vienen
en `php8.4-common` y no se nombran; `pcntl` está compilada en `php8.4-cli`/`php8.4-fpm`.

---

## 4. Tabla R1: nombres Debian 13 confirmados

**[medido]** `apt-cache policy <nombre>` en un contenedor `debian:13` desechable (imagen
13.7, componentes `main contrib non-free non-free-firmware`, 2026-11-22). "Versión" es el
candidato de ese día, para orientar; nunca se fija en `Depends`. Entradas = las de la tabla de
dependencias del inventario de supuestos EL/RPM, §6 (nombre pedido por la versión anterior, una fila por nombre), más los nombres marcados `?` en las
especificaciones de empaquetado.

### 4.1 Dependencias de ejecución (inventario §6)

| # | Nombre pedido | Nombre Debian 13 confirmado | Versión (área) | Nota |
|---|---|---|---|---|
| 1 | httpd, mod_ssl | `apache2` | 2.4.71-1~deb13u1 (main) | mod_ssl va dentro de apache2 |
| 2 | php | `php8.4-cli` | 8.4.28-1~deb13u1 (trixie-security) | sección 3.3 |
| 3 | php-fpm | `php8.4-fpm` | 8.4.28-1~deb13u1 | `php-fpm` 2:8.4+96 existe; no se usa |
| 4 | php-cli | `php8.4-cli` + `php-cli` | 2:8.4+96 (main) | `php-cli` por lintian (sección 3.3) |
| 5 | php-pdo (SQLite) | `php8.4-sqlite3` | 8.4.28-1~deb13u1 | provee `php8.4-pdo-sqlite` |
| 6 | php-mysqlnd, php-pdo (MySQL) | `php8.4-mysql` | 8.4.28-1~deb13u1 | provee mysqli, mysqlnd, pdo-mysql |
| 7 | php-xml | `php8.4-xml` | 8.4.28-1~deb13u1 | simplexml, dom |
| 8 | php-gd | `php8.4-gd` | 8.4.28-1~deb13u1 | |
| 9 | php-mbstring | `php8.4-mbstring` | 8.4.28-1~deb13u1 | |
| 10 | php-soap | `php8.4-soap` | 8.4.28-1~deb13u1 | |
| 11 | php-curl* | `php8.4-curl` | 8.4.28-1~deb13u1 | |
| 12 | php-process | ninguno | — | `php8.4-process` no existe; posix/sysv* en `php8.4-common`, pcntl en cli/fpm |
| 13 | php-pear | `php-pear` | 1:1.10.16+submodules+notgz-3 | sin variante versionada |
| 14 | php-pecl-imap* | **ninguno** | — | `php8.4-imap` no existe; los llamadores ya no usan `imap_*` |
| 15 | php-pecl-geoip* | **ninguno** | — | ni `php8.4-geoip` ni `php-geoip` |
| 16 | php-simplepie* | **`libphp-simplepie`** | (main) | `php-simplepie` **no existe** en trixie (el inventario lo daba por igual); `apt-cache search -n simplepie` |
| 17 | mariadb-server(-any) | `mariadb-server` | 1:11.8.9+ds-0+deb13u1 | |
| 18 | mariadb-any, `/usr/bin/mysql` | `mariadb-client` | 1:11.8.9+ds-0+deb13u1 | config-helpers usa `default-mysql-client` 1.1.1 (ya publicado); ambos válidos |
| 19 | mariadb-connector-odbc | `odbc-mariadb` | 3.1.15-5 | |
| 20 | unixODBC | `unixodbc` | 2.3.12-2+deb13u1 | |
| 21 | cronie | `cron` | 3.0pl1-197 | |
| 22 | chrony | `chrony` | 4.6.1-3+deb13u2 | |
| 23 | at | `at` | 3.2.5-2.2 | |
| 24 | kea | `kea-dhcp4-server` | 2.6.3-1+deb13u1 | |
| 25 | NetworkManager | `network-manager` | 1.52.1-1 | la red usa NetworkManager |
| 26 | nftables | `nftables` | 1.1.3-1 | |
| 27 | fail2ban-server, fail2ban-sendmail | `fail2ban` | 1.1.0-8 | |
| 28 | cyrus-imapd | `cyrus-imapd` | 3.10.2-1+deb13u2 | trae `cyrus-common` (dueño de `imapd.conf`/`cyrus.conf`) |
| 29 | cyrus-imapd-utils | `cyrus-admin` | 3.10.2-1+deb13u2 | |
| 30 | cyrus-sasl, `/usr/sbin/saslpasswd2` | `sasl2-bin` | 2.1.28+dfsg1-9 | |
| 31 | cyrus-sasl-plain | `libsasl2-modules` | 2.1.28+dfsg1-9 | |
| 32 | postfix | `postfix` | 3.10.13-0+deb13u1 | |
| 33 | postfix-lmdb | `postfix-lmdb` | 3.10.13-0+deb13u1 | |
| 34 | rsyslog | `rsyslog` | 8.2504.0-1+deb13u2 | solo mientras las estadísticas lean `mail.log` |
| 35 | roundcubemail* | `roundcube` | 1.6.21+dfsg-0+deb13u1 (trixie-security) | archivos en `roundcube-core` |
| 36 | spamassassin* | `spamassassin` | 4.0.1-5 | la unidad del demonio está en `spamd` |
| 37 | prosody | `prosody` | 13.0.1-1+deb131u | |
| 38 | lua-dbi | `lua-dbi-mysql` / `lua-dbi-sqlite3` | 0.7.4-1 / 0.7.4-1 | existen los dos; se elige según el código (`acl.db` → sqlite3) |
| 39 | vsftpd | `vsftpd` | 3.0.5-0.2 | `/etc/vsftpd.conf` es conffile suyo |
| 40 | tftp-server | `tftpd-hpa` | 5.2+20240610-3 | `/etc/default/tftpd-hpa` lo reescribe su postinst |
| 41 | sox | `sox` | 14.4.2+git20190427-5+b3 | |
| 42 | mpg123 | `mpg123` | 1.32.10-1+deb13u1 | |
| 43 | flite* | `flite` | 2.2-7 | |
| 44 | festival* | `festival` | 1:2.5.0-11 | sin unidad ni `festival_server` |
| 45 | picotts* | `libttspico-utils` | 1.0+git20130326-14.1 (**non-free**) | solo `Suggests` (área no `main`) |
| 46 | ghostscript* | `ghostscript` | 10.05.1~dfsg-1+deb13u3 | |
| 47 | libtiff-tools* | `libtiff-tools` | 4.7.0-3+deb13u3 | |
| 48 | certbot* | `certbot` | 4.0.0-2+deb13u1 | |
| 49 | python3-certbot-apache* | `python3-certbot-apache` | 4.0.0-2 | |
| 50 | python3-daemon | `python3-daemon` | 3.1.2-2 | |
| 51 | python3-mysqlclient | `python3-mysqldb` | 1.4.6-2+b5 | |
| 52 | python3-paramiko | `python3-paramiko` | 3.5.1-3 | |
| 53 | python3-tempita | `python3-tempita` | 0.6.0-1 | |
| 54 | perl-libwww-perl | `libwww-perl` | 6.78-1+deb13u1 | |
| 55 | perl-LWP-Protocol-https | `liblwp-protocol-https-perl` | 6.14-1 | |
| 56 | perl-URI | `liburi-perl` | 5.30-1 | |
| 57 | perl-Digest-MD5 | `perl` | 5.40.1-6+deb13u1 | `libdigest-md5-perl` es virtual (lo provee `perl`); no nombrarlo |
| 58 | perl(…)* | `lib<módulo>-perl` | — | confirmar cada uno con `apt-cache policy` (p. ej. el perl de tlania-pbx) |
| 59 | sudo | `sudo` | 1.9.16p2-3+deb13u5 | |
| 60 | dialog | `dialog` | 1.3-20250116-1 | |
| 61 | sqlite | `sqlite3` | 3.46.1-7+deb13u2 | |
| 62 | cracklib | `cracklib-runtime` | 2.9.6-5.2+b1 | |
| 63 | kbd | `kbd` | 2.7.1-2 | |
| 64 | hdparm | `hdparm` | 9.65+ds-1.1 | |
| 65 | lshw | `lshw` | 02.19.git.2021.06.19.996aaad9c7-2.1 | |
| 66 | parted | `parted` | 3.6-5+deb13u1 | |
| 67 | dosfstools | `dosfstools` | 4.2-1.2 | |
| 68 | e2fsprogs | `e2fsprogs` | 1.47.2-3+b12 | |
| 69 | rsync | `rsync` | 3.5.0+ds1-0+deb13u2 | |
| 70 | nmap | `nmap` | 7.95+dfsg-3 | |
| 71 | GeoIP* | `geoip-bin` | 1.6.12-11.2~deb13u1 | datos en `geoip-database` 20250401+really20191224-0+deb13u1 (dueño de `/usr/share/GeoIP`; debe comprobarse al empaquetar tlania-geoip) |
| 72 | procps-ng | `procps` | 2:4.0.4-9 | |
| 73 | iproute | `iproute2` | 6.15.0-1 | |
| 74 | iputils | `iputils-ping` | 3:20240905-3 | |
| 75 | shadow-utils | `passwd` | 1:4.17.4-2 | `Priority: required`, no `Essential`: nombrarlo si se usa (`chpasswd`, `usermod`) |
| 76 | util-linux | `util-linux` | 2.41.5-0+deb13u1 | esencial: no nombrar |
| 77 | coreutils | `coreutils` | 9.7-3 | esencial: no nombrar |
| 78 | device-mapper | `dmsetup` | 2:1.02.205-2 | |
| 79 | systemd-udev | `udev` | 257.13-1~deb13u1 | `systemd-udev` no existe |
| 80 | liberation-sans-fonts | `fonts-liberation` | 1:2.1.5-3 | el framework la quitó (nada la usa) |
| 81 | policycoreutils(-python-utils) | eliminar | — | |
| 82 | chkconfig, initscripts-service y las herramientas de paquetes ajenas a Debian | eliminar | — | `init-system-helpers` 1.69~deb13u1 (lo trae debhelper vía `${misc:Depends}` cuando hace falta) |

### 4.2 Nombres `?` de las especificaciones que no están en el inventario

| # | Pedido | Nombre Debian 13 | Versión (área) | Nota |
|---|---|---|---|---|
| 83 | psmisc? | `psmisc` | 23.7-2 | |
| 84 | gettext-base? | `gettext-base` | 0.23.1-2 | |
| 85 | diffutils? | `diffutils` | 1:3.10-4 | esencial: no nombrar |
| 86 | tar | `tar` | 1.35+dfsg-3.1 | esencial: no nombrar |
| 87 | hostname? | `hostname` | 3.25 | esencial: no nombrar |
| 88 | gawk? | `gawk` | 1:5.2.1-2+b1 | |
| 89 | curl? | `curl` | 8.14.1-2+deb13u7 | |
| 90 | unzip? | `unzip` | 6.0-29+deb13u1 | |
| 91 | openssl? | `openssl` | 3.5.9-1~deb13u1 | |
| 92 | kmod? | `kmod` | 34.2-2 | |
| 93 | logrotate | `logrotate` | 3.22.0-1 | |
| 94 | cron? | `cron` | 3.0pl1-197 | |
| 95 | ssl-cert | `ssl-cert` | 1.1.3 | grupo `ssl-cert` de las claves TLS |
| 96 | ucf | `ucf` | 3.0052 | lo añade `dh_ucf` a `${misc:Depends}` |
| 97 | adduser? | `adduser` | 3.152 | no se usa: usuarios por sysusers |
| 98 | python3 | `python3` | 3.13.5-1 | |
| 99 | python3-gdbm (importación de datos) | `python3-gdbm` | 3.13.5-1 | |
| 100 | default-mysql-client | `default-mysql-client` | 1.1.1 | |
| 101 | tlaniaPBX ODBC de CDR/CEL | `tlania-asterisk-odbc` | paquete propio del proyecto | |

### 4.3 Dependencias de construcción y de las pruebas

| # | Pedido | Nombre Debian 13 | Versión (área) |
|---|---|---|---|
| 102 | libdotconf-dev? | `libdotconf-dev` | 1.4.1-1 |
| 103 | libnetfilter-queue-dev? | `libnetfilter-queue-dev` | 1.0.5-4+b1 |
| 104 | libnfnetlink-dev? | `libnfnetlink-dev` | 1.0.2-3 |
| 105 | libldns-dev? | `libldns-dev` | 1.8.4-2+b1 |
| 106 | pkgconf? | `pkgconf` | 1.8.1-4 |
| 107 | libpcap-dev? | `libpcap-dev` | 1.10.5-2 |
| 108 | libgeoip-dev (si existe) | `libgeoip-dev` | 1.6.12-11.2~deb13u1 (**existe**: quien empaqueta tlania-geoip decide si deja el libGeoIP incluido) |
| 109 | make, gcc (portknock) | `make`, `gcc` | 4.4.1-2, 4:14.2.0-1 (los trae `build-essential`) |
| 110 | macros de systemd del empaquetado anterior | `debhelper` (`dh-sequence-installsysusers` es virtual de debhelper) | — |
| 111 | shellcheck (pruebas) | `shellcheck` | 0.10.0-1 |
| 112 | lintian, piuparts | `lintian`, `piuparts` | 2.122.0+deb13u1, 1.6.0 |
| 113 | libspandsp-dev, liburiparser-dev, libsrtp2-dev, libncurses-dev, libspeexdsp-dev, libcurl4-openssl-dev, libxslt1-dev, libedit-dev, libjansson-dev, uuid-dev, libsqlite3-dev, libxml2-dev, libssl-dev, libpri-dev, libtonezone-dev, unixodbc-dev, dahdi-source | los mismos | todos con candidato en trixie/main (los usa tlania-asterisk) |

Total: 113 filas, 0 nombres sin confirmar. Nombres sin paquete en trixie (se quitan de
`Depends`): `php8.4-imap`, `php8.4-geoip`/`php-geoip`, `php8.4-process`, `systemd-udev`,
`php-simplepie` (sustituido por `libphp-simplepie`). Área distinta de `main`: solo
`libttspico-utils` (non-free).

---

## 5. Plantillas copiables

Las plantillas usan `tlania-example` / repositorio `tlania-example`; se sustituye por el nombre
real. Los textos que acaban dentro del paquete (descripciones de `debian/control`, entradas de
`debian/changelog`) van en inglés, como el resto de los metadatos de Debian; los comentarios de las
plantillas, en español.

### 5.1 `debian/source/format`

```
3.0 (native)
```

(`3.0 (quilt)` solo en `tlania-asterisk` y en `tlania-sounds-es-mx`. Desde tlania-asterisk
24.0.0-7 la voz de Tania en español vive en su propio paquete fuente, `tlania-sounds-es-mx`
(versión `24.0.0+1.0.0-N`): sus tarballs `orig` son uno por set y formato (`core-<F>`,
`extra-<F>`, `<F>` = gsm, ulaw, alaw, g722; de 2,6 a 18,4 MB, 92 MB en total) y salen del
release v1.0.0 del repositorio privado `tlaniapbx/tlania-sounds-es-mx`, así que
`sources/get-orig.sh` necesita `TLANIA_SOUNDS_TOKEN` (token de lectura) o los tarballs en
`TLANIA_SOUNDS_DIR`; la suma SHA-256 los comprueba siempre.)

### 5.2 `debian/changelog` (primera entrada)

```
tlania-example (5.0.0.8) trixie; urgency=medium

  * First Debian package. Version 5.0.0.8 continues the
    project's version numbering (previous version: 5.0.0-7).
  * Menus, databases and installer through the tlania-framework dpkg
    trigger (module.conf); data deleted only on purge.
  * <one line per behaviour that changed against the previous version: moved paths (R9),
    dropped scriptlet actions (R6), renamed cron/logrotate files>
  * The Obsoletes/Provides of the old package name are dropped (R3).

 -- Evert Daniel Romero Garrido <tlaniapbx@gmail.com>  Sun, 22 Nov 2026 12:00:00 +0000
```

Fecha en formato RFC 5322 (`date -R`). Entradas posteriores con `dch -v 5.0.0.9 -D trixie`.

`debian/changelog` es un archivo versionado más: la puerta de marca (`tests/no_issabel_test.sh`)
lo escanea y no tiene exención para él (sección 2, R3). Un nombre anterior del producto o de un
paquete se describe sin la palabra: "the old package name", "the previous project name", nunca el
nombre literal. La entrada no cuenta la historia del empaquetado anterior más allá de la versión
de la que sigue la numeración.

### 5.3 `debian/control`: módulo nativo, un binario

```
Source: tlania-example
Section: web
Priority: optional
Maintainer: Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
Build-Depends: debhelper-compat (= 13)
Standards-Version: 4.7.2
Rules-Requires-Root: no
Homepage: https://github.com/tlaniapbx/tlania-example
Vcs-Browser: https://github.com/tlaniapbx/tlania-example
Vcs-Git: https://github.com/tlaniapbx/tlania-example.git -b debian13

Package: tlania-example
Architecture: all
Depends: ${misc:Depends},
         php8.4-sqlite3,
         tlania-config-helpers (>= 5.0.0.10),
         tlania-framework (>= 5.0.0.31)
Recommends: postfix
Description: example module of the Tlania web interface
 One paragraph on what the module adds to the Tlania web interface: the
 menu it creates and what an administrator does with it.
 .
 A second paragraph for external services, data it keeps, etc.
```

Notas: `php-cli` solo si el paquete trae scripts PHP ejecutables (lintian lo pide; sección 3.3);
`Recommends` y `Suggests` siguen a la especificación más las relaciones anteriores que esta no nombra
(sección 1.1); el mínimo de `tlania-framework` sigue la regla de la sección 3.2.

### 5.4 `debian/control`: varios binarios (piloto `tlania-framework`)

```
Source: tlania-example
Section: web
Priority: optional
Maintainer: Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
Build-Depends: debhelper-compat (= 13),
               dh-sequence-installsysusers
Standards-Version: 4.7.2
Rules-Requires-Root: no
Homepage: https://github.com/tlaniapbx/tlania-example

Package: tlania-example
Architecture: all
Depends: ${misc:Depends},
         php-cli,
         php8.4-cli,
         tlania-config-helpers (>= 5.0.0.10),
         tlania-framework (>= 5.0.0.31)
Description: example module of the Tlania web interface
 Long description.

Package: tlania-example-extra
Architecture: all
Depends: ${misc:Depends}, tlania-example (= ${binary:Version})
Description: additional pieces for the Tlania example module
 Long description.
```

Con varios binarios cada uno tiene su `debian/<binario>.install`; nada se instala desde
`debian/tmp` sin `.install` (con un solo binario, dh_install también vale sin él, pero se
escribe igual).

### 5.5 `debian/control`: componente compilado

```
Source: tlania-example
Section: admin
Priority: optional
Maintainer: Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
Build-Depends: debhelper-compat (= 13),
               libpcap-dev,
               pkgconf
Standards-Version: 4.7.2
Rules-Requires-Root: no
Homepage: https://github.com/tlaniapbx/tlania-example

Package: tlania-example
Architecture: amd64
Depends: ${misc:Depends}, ${shlibs:Depends}
Description: example daemon of the Tlania PBX distribution
 Long description.
```

`-dbgsym` se genera solo (no se declara).

### 5.6 `debian/rules`

Paquete sin compilación (piloto `tlania-framework` / `tlania-config-helpers`):

```make
#!/usr/bin/make -f
# tlania-example: archivos PHP, shell y de configuración; nada que compilar. Las pruebas del
# repositorio corren en la CI (.github/ci/deb13.sh), nunca durante la construcción del paquete.

PKG := debian/tlania-example

%:
	dh $@

override_dh_auto_build override_dh_auto_test:
	:

# Renombrados que una línea de .install no puede hacer (compat 13 sin dh-exec): nombres de
# cron.d sin puntos, archivos de logrotate sin el sufijo .logrotate, movimientos fuera de
# /usr/local (R9).
execute_after_dh_install:
	install -D -m 0644 setup/etc/cron.d/example.cron $(PKG)/etc/cron.d/tlania-example
	install -D -m 0644 setup/etc/logrotate.d/example.logrotate $(PKG)/etc/logrotate.d/tlania-example

# dh_fixperms deja sin permiso de ejecución los archivos bajo /usr/share y conserva bits x
# sueltos en otros lugares: se restauran los ayudantes que deben ejecutarse y se quita el bit
# de los archivos de datos
execute_after_dh_fixperms:
	chmod 0755 $(PKG)/usr/share/tlania/privileged/*
	find $(PKG)/var/www/html/modules -type f -exec chmod 0644 {} +
```

Componente compilado (piloto `tlania-asterisk`, líneas 8-12 de su `debian/rules`):

```make
#!/usr/bin/make -f
export DEB_BUILD_MAINT_OPTIONS = hardening=+all
# Base amd64 de Debian (x86-64-v1): sin código específico de CPU
export DEB_CFLAGS_MAINT_STRIP = -march=native -mtune=native

%:
	dh $@

# las pruebas del repositorio corren al construir; se omiten con DEB_BUILD_OPTIONS=nocheck
override_dh_auto_test:
ifeq (,$(filter nocheck,$(DEB_BUILD_OPTIONS)))
	tests/run-tests.sh
endif
```

`dh_auto_build`/`dh_auto_install` manejan el `Makefile` o autotools existente y exportan las
banderas de `dpkg-buildflags`; si el `Makefile` ignora `CFLAGS`/`LDFLAGS`, se pasan en
`override_dh_auto_build: dh_auto_build -- CFLAGS="$(CFLAGS)" LDFLAGS="$(LDFLAGS)"`. La prueba
comprueba que el binario no lleva `-march=native` (como `tlania-asterisk/tests/deb_metadata_test.sh`).

Variantes de `dh_installsystemd` (R8):

```make
# unidades de primer arranque: se habilitan al instalar y el paquete nunca las inicia
override_dh_installsystemd:
	dh_installsystemd --no-start tlania-example.service

# una actualización nunca detiene ni reinicia el servicio (solo lo usa tlania-asterisk)
override_dh_installsystemd:
	dh_installsystemd --name=asterisk --no-stop-on-upgrade
```

Sin override, `dh_installsystemd` habilita e inicia cada unidad del paquete en la instalación, la
reinicia en la actualización y la detiene y deshabilita al quitar. Un archivo de unidad cuyo
nombre no es el del paquete se escribe como `debian/<paquete>.<unidad>.service` (o se instala
en `usr/lib/systemd/system/` con `.install`) y se nombra en `--name=`.

### 5.7 `<paquete>.install`, `<paquete>.dirs`, `<paquete>.triggers`

`debian/tlania-example.install` (origen relativo a la raíz del repositorio → directorio destino
sin `/` inicial):

```
modules/* var/www/html/modules
menu.xml usr/share/tlania/module_installer/tlania-example
module.conf usr/share/tlania/module_installer/tlania-example
setup/db usr/share/tlania/module_installer/tlania-example/setup
setup/installer.php usr/share/tlania/module_installer/tlania-example/setup
setup/usr/share/tlania/privileged/* usr/share/tlania/privileged
setup/etc/apache2/conf-available/tlania-example.conf etc/apache2/conf-available
setup/usr/lib/systemd/system/tlania-example.service usr/lib/systemd/system
```

El directorio de instalación es `/usr/share/tlania/module_installer/<paquete binario>/` **sin
versión** (la versión anterior usaba `<nombre>-<versión>-<publicación>`). El destino de `module.conf` en el
repositorio es junto a `menu.xml` (dentro de la superficie permitida).

`debian/tlania-example.dirs` (solo directorios vacíos que el paquete posee; los que se llenan los
crea `.install`):

```
var/lib/tlania-example
var/log/tlania-example
```

`debian/<paquete>.triggers`: **un módulo no lleva**. Solo `tlania-framework`
(`interest-noawait /usr/share/tlania/module_installer` y `interest-noawait /var/www/html`) y
`tlaniapbx` (sección 6.6).

### 5.8 `module.conf` (referencia)

Lo lee `tlania-module-sync` (`tlania-framework`, `debian/tlania-module-sync`). Formato
`clave=valor`, `#` comenta, líneas vacías permitidas. Una clave desconocida, una línea sin `=`,
una clave repetida, un `installer` inválido, un id con caracteres fuera de `[A-Za-z0-9_]` o un
`db` fuera del directorio hacen fallar ese módulo (mensaje y registro intacto); los demás siguen.

```
# Manifiesto del módulo tlania-example, lo lee tlania-module-sync de tlania-framework.
# menu_remove   ids de menú que se eliminan al quitar el paquete (los datos quedan hasta purge)
# menu_obsolete ids de menú que se eliminan cada vez que se aplica el módulo (ids heredados)
# installer     always | install | none: setup/installer.php como asterisk en cada aplicación,
#               solo en la primera instalación, o nunca
# db            carpeta con db.info dentro de este directorio, o vacía
menu_remove=example
menu_obsolete=
installer=none
db=setup/db
```

Ids separados por espacios o comas. Valores de cada módulo: los dicta su especificación de empaquetado
(`module.conf: …`).

### 5.9 `postinst` (esqueleto)

```sh
#!/bin/sh
# postinst de tlania-example (R4, R6, R7, R8). Nada aquí edita un archivo de otro paquete.
# Menús, bases de datos e installer.php: los hace el activador de tlania-framework (R5).
set -e

case "$1" in
    configure)
        # $2 está vacío en una primera instalación y contiene la versión anterior en una
        # actualización.
        # shellcheck source=/dev/null
        . /usr/share/tlania/platform.sh
        php_user=$(platform_get user.php)

        # R7: dueños que el archivo no puede registrar; se respeta el override del administrador
        for path in /var/lib/tlania-example; do
            if ! dpkg-statoverride --list "$path" >/dev/null 2>&1; then
                dpkg-statoverride --update --add "$php_user" "$php_user" 0755 "$path"
            fi
        done

        # drop-ins de este paquete; los ayudantes respetan lo que el administrador deshabilitó
        if [ -e /usr/share/apache2/apache2-maintscript-helper ]; then
            # shellcheck source=/dev/null
            . /usr/share/apache2/apache2-maintscript-helper
            apache2_invoke enconf tlania-example
        fi

        if [ -z "$2" ]; then
            : # solo en la primera instalación
        fi
        ;;

    abort-upgrade|abort-remove|abort-deconfigure)
        ;;

    *)
        echo "postinst called with unknown argument '$1'" >&2
        exit 1
        ;;
esac

#DEBHELPER#

exit 0
```

Un paquete sin interés en activadores no recibe nunca `triggered`; aun así R4 lo nombra: se
añade `triggered` a la línea de `abort-*` (lo hace `tlania-asterisk`). Si la especificación no pide
ninguna acción de `postinst`, el paquete **no** lleva `postinst` (debhelper genera el suyo).

### 5.10 `prerm` (esqueleto)

```sh
#!/bin/sh
# prerm de tlania-example (R4): remove deshabilita los drop-ins (siguen en disco como
# conffiles hasta purge); una actualización no cambia nada.
set -e

case "$1" in
    remove|deconfigure)
        if [ -e /usr/share/apache2/apache2-maintscript-helper ]; then
            # shellcheck source=/dev/null
            . /usr/share/apache2/apache2-maintscript-helper
            apache2_invoke disconf tlania-example || true
        fi
        ;;
    upgrade|failed-upgrade)
        ;;
    *)
        echo "prerm called with unknown argument '$1'" >&2
        exit 1
        ;;
esac

#DEBHELPER#

exit 0
```

### 5.11 `postrm` (esqueleto de módulo)

```sh
#!/bin/sh
# postrm de tlania-example (R4, R5). remove y upgrade conservan toda base de datos y archivo
# (la pasada del framework quita los menús en remove). purge pide a la pasada del framework
# que borre las bases de datos del módulo (db.info) y su registro, y borra lo que este
# paquete creó fuera de db.info. Aquí no se supone instalado nada más (R4): solo rutas literales.
set -e

case "$1" in
    purge)
        # datos que el código de este paquete creó y que ningún db.info declara (lístelos en el
        # encabezado)
        rm -f /var/www/db/example.db
        # R7: solo los overrides que este paquete agregó (mismo dueño)
        for path in /var/lib/tlania-example; do
            if dpkg-statoverride --list "$path" 2>/dev/null | grep -q '^asterisk '; then
                dpkg-statoverride --remove "$path"
            fi
        done
        rm -rf /var/lib/tlania-example
        if [ -e /usr/share/apache2/apache2-maintscript-helper ]; then
            # shellcheck source=/dev/null
            . /usr/share/apache2/apache2-maintscript-helper
            apache2_invoke disconf tlania-example || true
        fi
        # petición de purga para la pasada de tlania-framework (los datos se borran solo en purge)
        if [ -d /var/lib/tlania/modules ]; then
            : > /var/lib/tlania/modules/tlania-example.purge
            if command -v dpkg-trigger >/dev/null; then
                dpkg-trigger --no-await /usr/share/tlania/module_installer || true
            fi
        fi
        ;;
    remove|upgrade|failed-upgrade|abort-install|abort-upgrade|disappear)
        ;;
    *)
        echo "postrm called with unknown argument '$1'" >&2
        exit 1
        ;;
esac

#DEBHELPER#

exit 0
```

Qué borra `purge` (R4: solo lo que el paquete creó): las bases de su `db.info`
(las borra la pasada), los archivos de datos que su código crea fuera de `db.info` (literal en el
`postrm`), sus overrides, sus archivos generados y sus logs. Nunca: datos de usuario (copias de
seguridad, grabaciones, buzones, imágenes subidas) — un directorio así se quita solo con `rmdir`
si está vacío, y el `postrm` dice dónde quedan los datos.

Precedencia: el borrado literal de los datos que el código del módulo crea
fuera de `db.info` va en el `postrm purge` aunque la especificación diga "solo la petición de
purga"; la petición y el `dpkg-trigger` se mantienen igual. Así lo hace tlania-extras con
`/var/www/db/meet.db` (sección 6.5). `rm -f` borra el nombre: si alguien dejó un enlace simbólico
con ese nombre, root no sigue el enlace (lo prueba `tlania-extras/tests/deb_lifecycle_test.sh`,
"purge with a planted meet.db link").

#### Qué queda después de purgar todo el conjunto

`apt-get purge` de todos los paquetes de Tlania (prueba de integración del conjunto) termina con 0
y no deja registros de módulos, peticiones de purga, módulos de Apache ni estado de PHP de
tlania-framework. Como solo se borra lo que el paquete creó, quedan, a propósito, los datos y
secretos que crearon el primer arranque, `install_amp` o Asterisk y que ningún paquete posee
como archivo propio:

| Qué queda | Lo creó |
|---|---|
| Bases MariaDB `asterisk`, `asteriskcdrdb`, `endpointconfig`, `roundcube`, `roundcubedb`, `meetme` | `install_amp`, primer arranque, roundcube (dbconfig-common), módulos |
| Usuarios MariaDB `asteriskuser@localhost`, `roundcube@localhost` | primer arranque, roundcube |
| `/etc/tlania.conf`, `/etc/amportal.conf`, `/etc/tlaniapbx.conf` (contraseñas) | primer arranque, `install_amp` |
| `/etc/ssl/tlania/*` (certificado y clave del sitio HTTPS) | primer arranque |
| `/etc/sasldb2` (cuentas SASL del correo) | módulo de correo |
| `/etc/asterisk`, `/var/lib/asterisk`, `/var/spool/asterisk` (grabaciones, buzones), `/var/log/asterisk` | `install_amp`, Asterisk |
| Buzones de Cyrus (`/var/spool/cyrus`, `/var/lib/cyrus`) | cyrus-imapd |
| `/root/.spamassassin` (vacío) | spamassassin, al ejecutarse como root |
| Directorios vacíos `/srv/tftp`, `/usr/share/tlania`, `/var/www/db`, `/var/www/html` | tftpd-hpa (`/srv/tftp`); los otros quedan vacíos cuando dpkg ya no pudo borrarlos (aún tenían archivos de otro paquete al purgar su dueño) |

Además, la purga con `--autoremove` quita dos rutas del sistema base que ningún paquete de Tlania
posee: `/etc/apparmor.d/disable` (de `apparmor`; el fragmento de `dh_apparmor` del `postrm purge`
de kea-dhcp4-server ejecuta `rmdir /etc/apparmor.d/disable`) y `/usr/lib/firmware/regulatory.db{,.p7s}`
(el instalador los deja sin dueño; wireless-regdb, que entra como `Recommends` de network-manager,
del que depende tlania-system, los sustituye por su alternativa y al purgarse la quita). Ambos son
comportamiento de los paquetes de Debian: `sudo apt-get install --reinstall apparmor` vuelve a crear
el directorio, y `regulatory.db` solo hace falta con Wi-Fi (`sudo apt-get install wireless-regdb`).

Que los secretos sobrevivan a la purga es intencionado: son datos del administrador,
no archivos del paquete, y una reinstalación los reutiliza. Para borrarlo todo a mano,
después del `apt-get purge` y solo si no se quiere conservar nada (destructivo):

```bash
sudo mariadb -e "DROP DATABASE IF EXISTS asterisk; DROP DATABASE IF EXISTS asteriskcdrdb;
  DROP DATABASE IF EXISTS endpointconfig; DROP DATABASE IF EXISTS roundcube;
  DROP DATABASE IF EXISTS roundcubedb; DROP DATABASE IF EXISTS meetme;
  DROP USER IF EXISTS 'asteriskuser'@'localhost'; DROP USER IF EXISTS 'roundcube'@'localhost';"
sudo rm -f /etc/tlania.conf /etc/amportal.conf /etc/tlaniapbx.conf /etc/sasldb2
sudo rm -rf /etc/ssl/tlania /etc/asterisk /var/lib/asterisk /var/spool/asterisk /var/log/asterisk \
  /var/spool/cyrus /var/lib/cyrus
```

El `postrm purge` de tlania-framework también sirve las peticiones de purga de los módulos que
apt purga después de él en la misma ejecución (apt quita todo, marca todo `purge` y luego purga en
su propio orden): el módulo quitado con selección `purge` recibe su petición y se borra con las
demás. Si MariaDB ya no responde (parada, o quitada antes en la misma ejecución), la
base MariaDB del módulo no se puede borrar: el `postrm` lo dice ("database meetme NOT deleted") y
quita igualmente la petición y el registro, porque ninguna pasada podrá servirla una vez purgado el
framework. Así no queda nada en `/var/lib/tlania/modules` en ningún orden, y los módulos
que se purgan después no dejan peticiones nuevas; la base queda con las demás de la tabla. Además,
apaga solo los módulos de Apache que su `postinst` encendió (lista en
`/var/lib/tlania-framework/apache-modules`), nunca uno que otro paquete instalado activa en su
`postinst` o del que depende un módulo activo.

### 5.12 Usuario, `tmpfiles.d` y `dpkg-statoverride`

`debian/<paquete>.sysusers` (necesita `dh-sequence-installsysusers` en `Build-Depends`; id
dinámico, política 9.2.2; la misma entrada que `tlania-asterisk`):

```
# Usuario y grupo de Asterisk; systemd-sysusers asigna el id de forma dinámica.
u asterisk - "Asterisk PBX" /var/lib/asterisk /bin/bash
m asterisk www-data
```

Si el `postinst` hace `chown`/`statoverride` al usuario, lo crea primero (debhelper pone su
llamada después de `#DEBHELPER#`, es decir, tarde):

```sh
systemd-sysusers ${DPKG_ROOT:+--root="$DPKG_ROOT"} tlania-example.conf
```

Solo `tlania-asterisk`, `tlania-framework` y `tlania-email-admin` (usuario `spamfilter`) llevan
`.sysusers`; el resto usa el usuario `asterisk` que ya trae su dependencia.

`debian/<paquete>.tmpfiles` (`dh_installtmpfiles` lo instala en
`/usr/lib/tmpfiles.d/<paquete>.conf` y ejecuta `systemd-tmpfiles --create` en `postinst`):

```
# directorio de ejecución del demonio de ejemplo
d /run/tlania-example 0755 asterisk asterisk -
d /var/log/tlania-example 0750 asterisk adm -
```

Regla de elección: ruta incluida en el `.deb` → `dpkg-statoverride` (persiste en cada
desempaquetado); ruta solo de ejecución → `tmpfiles.d`; archivo generado → `install -o -g -m`.
En el contenedor de la CI sin systemd, `systemd-tmpfiles` existe solo si algún paquete instalado
depende de systemd; la prueba que afirma un directorio de `tmpfiles.d` va en `asroot` y, si
falla solo por eso, en la prueba de ciclo de vida con systemd (sección 7.4).

### 5.13 ucf para un archivo que edita un ayudante

Un conffile de dpkg editado por un ayudante de Tlania (no por el administrador a mano) hace
fallar la siguiente actualización no interactiva: **"end of file on stdin at conffile prompt"**
(medido en tlania-release). Esos archivos no se instalan como conffile: el paquete trae la
plantilla en `/usr/share/<paquete>/` y `dh_ucf` la coloca.

`debian/rules`:

```make
execute_after_dh_install:
	install -D -m 0644 src/tlania-example.conf \
		debian/tlania-example/usr/share/tlania-example/tlania-example.conf
```

`debian/tlania-example.ucf` (plantilla → destino; `dh_ucf` genera `ucf`/`ucfr` en `postinst` y
el borrado en `postrm purge`, y añade `ucf` a `${misc:Depends}`):

```
/usr/share/tlania-example/tlania-example.conf /etc/tlania-example/tlania-example.conf
```

Casos conocidos: `tlania.sources` (tlania-release, hecho); `tlania-ssl.conf` del framework
(los ayudantes insertan `ServerName`: hoy conffile, pendiente de integración, sección 11); los
archivos de Cyrus `imapd.conf`/`cyrus.conf` son conffiles de **cyrus-common**: ni se editan
ni se toman con ucf desde otro paquete; el empaquetado de email-admin usa otro mecanismo
(configuración generada propia o `dpkg-divert`, decisión que se registra con una prueba).

### 5.14 `debian/<paquete>.lintian-overrides`

Formato obligatorio: un comentario `#` con el motivo (qué es, por qué es correcto aquí, qué
regla del proyecto lo respalda) inmediatamente antes de cada etiqueta; la etiqueta con su contexto entre
corchetes, tan estrecho como se pueda.

```
# Tlania es una aplicación web cuya raíz de documentos es /var/www/html por diseño:
# cada módulo vive en /var/www/html/modules, desde donde lo carga el framework.
dir-or-file-in-var-www [var/www/*]
# Configuraciones de Apache con el nombre del producto, no del paquete: la capa de
# plataforma y los ayudantes de certificados usan estos nombres (tlania.conf,
# tlania-htaccess.conf).
non-standard-apache2-configuration-name tlania*.conf != tlania-framework.conf [etc/apache2/conf-available/*]
```

Clases admitidas y prohibidas: sección 8.

### 5.15 `debian/copyright` (DEP-5)

```
Format: https://www.debian.org/doc/packaging-manuals/copyright-format/1.0/
Upstream-Name: tlania-example
Upstream-Contact: Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
Source: https://github.com/tlaniapbx/tlania-example
Comment: Generated from LICENSE, NOTICE and THIRD_PARTY.md of the repository (R10).
 License of the component (as declared by the previous version): GPL-2.0-only.
 Nothing was relicensed: every file keeps its original license and copyright header.
 Tlania is distributed with packages of Debian 13. Tlania is not Debian and is not
 endorsed by the Debian project.

Files: *
Copyright: 2026 Evert Daniel Romero Garrido
           Issabel Foundation and contributors
           PaloSanto Solutions S.A.
License: GPL-2.0-only
 On Debian systems, the complete text of the GNU General Public License
 version 2 can be found in /usr/share/common-licenses/GPL-2.

Files: modules/example/js/vendor.min.js
Copyright: <year> <holder, as written in the file header>
License: Expat
 <full license text>
```

Un párrafo `Files:` por fila de `THIRD_PARTY.md`, con la ruta del repositorio (no la instalada).
Licencias en `/usr/share/common-licenses/` (GPL-2, GPL-3, LGPL-2.1, LGPL-3, Apache-2.0, …):
apuntar allí; el resto (Expat, BSD-*), texto completo.

---

## 6. El mecanismo de activadores de los módulos

### 6.1 Qué trae un módulo

1. `/usr/share/tlania/module_installer/<paquete binario>/` con `menu.xml`, `module.conf` y, si
   los tiene, `setup/db/` (con `db.info`) y `setup/installer.php`.
2. `Depends: tlania-framework (>= 5.0.0.31)` (para que el activador exista con las funciones de la pasada que el módulo usa; regla y motivo en la sección 3.2).
3. El `postrm purge` de la sección 5.11. Nada más: ningún módulo declara `.triggers`, ni llama a
   `tlania-menumerge`, `tlania-menuremove`, `tlania-dbprocess` o `installer.php` (R5).

### 6.2 Qué hace tlania-framework

- `debian/tlania-framework.triggers`: `interest-noawait /usr/share/tlania/module_installer` e
  `interest-noawait /var/www/html`.
- `postinst configure` y `postinst triggered` (nombre `/usr/share/tlania/module_installer`)
  ejecutan `/usr/sbin/tlania-module-sync`; el nombre `/var/www/html` recarga el php-fpm de la capa
  una vez por ejecución de dpkg (así la caché de opcache ve el PHP nuevo). Un módulo que
  instala PHP bajo `/var/www/html` no recarga php-fpm por su cuenta.
- La pasada: `flock` en `/var/lib/tlania/modules/.lock`, dentro del directorio de estado de root,
  nunca en `/run/lock` (desde 5.0.0.31; espera hasta 600 s, `TLANIA_SYNC_LOCK_WAIT`; sale con 75
  si no lo obtiene), registro en `/var/lib/tlania/modules/` (0755 root:root), bitácora
  `/var/log/tlania/module-sync.log` (una línea por módulo y acción, formato abajo). Orden: el
  directorio de tlania-framework primero, después los módulos por nombre.

Formato de la bitácora (`tlania-framework/additionals/usr/sbin/tlania-module-sync:94-95`):

```sh
log() { # pkg action result
    printf '%s %s %s %s\n' "$(date -u +%Y-%m-%dT%H:%M:%SZ)" "$1" "$2" "$3" >> "$LOG" 2>/dev/null || :
}
```

Cuatro campos separados por un espacio: hora UTC, paquete binario, acción y resultado. Ejemplo:

```
2026-11-23T04:13:19Z tlania-extras install ok
2026-11-23T04:13:41Z tlania-extras removed ok
2026-11-23T04:13:52Z tlania-extras update ok
2026-11-23T04:14:03Z tlania-extras purged ok
```

Acciones: `install`, `update`, `removed`, `purged`, `attention`, `wait`, `error`; al reintentar
SQL en cola, la acción guardada (`install`, `update`, `delete`). Resultado `ok` o un estado con su motivo entre paréntesis (`failed(dbprocess)`,
`pending(MariaDB not running)`, `deferred(package not configured yet)`, `needs-attention`, …).
Una prueba lee la última línea del paquete y busca la acción con `ok` (patrón de
`tlania-extras/tests/deb_lifecycle_test.sh`):

```bash
LOG=/var/log/tlania/module-sync.log
lastlog() { grep " $P " "$LOG" | tail -1; }
check "reinstall after remove: update, never install" 'lastlog | grep -q "$P update ok"'
```

Tabla de decisión por módulo:

| Estado | Acción |
|---|---|
| sin registro, ninguna base de `db.info` existe | `tlania-dbprocess install` |
| sin registro, una base existe | nada: "needs attention" (install la renombraría); `--check` sale con 1 |
| registro menor que `dpkg-query -W -f='${Version}'` | `tlania-dbprocess update <registro como V-R>` |
| registro igual | nada (ninguna herramienta se ejecuta) |
| estado `removed` y el paquete vuelve | `update` + menús de nuevo |
| registro presente, directorio ausente | `tlania-menuremove` de `menu_remove`, estado `removed`, datos intactos |
| petición `<pkg>.purge` | además `tlania-dbprocess delete` sobre la copia guardada, borra los `.db` sqlite con `deletable = yes` y el registro |

Después de la base en cada aplicación: `menu_obsolete` (fallo = aviso), `tlania-menumerge
menu.xml`, `installer.php` como asterisk (`setsid -w runuser -u asterisk -- /usr/bin/php …`;
`always` en cada aplicación, `install` solo la primera; su fallo es un aviso y el registro se
escribe igual).

Archivos de estado: `<pkg>.version` (versión Debian aplicada; escrita al final, temporal + `mv`),
`<pkg>.d/` (copia de `module.conf` y de la carpeta `db`: la retirada corre cuando los archivos
del paquete ya no están), `<pkg>.removed`, `<pkg>.purge`, `<pkg>.dbinstalled` (la base se
instaló pero la pasada se cortó antes del registro: la siguiente hace `update`, nunca `install`).

### 6.3 Hechos medidos (contenedor systemd, dpkg 1.22, 2026-11-22)

| Situación | Observado |
|---|---|
| Otro paquete instala archivos en `/var/www/html` | `Processing triggers for tlania-framework`: un `postinst triggered` |
| Módulo desempaquetado (install o upgrade) | una pasada por ejecución de dpkg (`install ok`, `update ok`) |
| `dpkg -r` del módulo | el activador de archivo se dispara: una pasada, `removed ok` |
| `dpkg --purge` de un módulo ya quitado (sin archivos) | el activador de archivo **no** se dispara; el `dpkg-trigger --no-await` del `postrm purge` sí: una pasada, `purged ok` |
| `dpkg --purge` de un módulo instalado | una sola pasada hace `removed` y `purged` |
| tlania-framework se desempaqueta a sí mismo | queda `unpacked`, no `triggers-pending`; su `configure` absorbe el activador y su pasada es la única |
| Módulo y tlania-framework purgados en la misma ejecución | dpkg sale con 0, no hay pasada, el `postrm` del módulo no falla; el `postrm purge` del framework borra los datos del módulo con la copia guardada, también cuando apt purga el framework antes que el módulo; lo que queda después lo lista la sección 5.11 |
| Reinstalación con la misma versión | ninguna herramienta se ejecuta |

Consecuencias para quien empaqueta: el `postrm purge` del módulo es obligatorio (sin él la base
queda); comprueba `/var/lib/tlania/modules` antes de escribir la petición (si el framework ya se
purgó, el directorio no existe y no hay nada que pedir); `dpkg-trigger … || true`.

### 6.4 Política de fallos

- Un módulo que falla queda con su registro anterior, se reintenta en la siguiente pasada y no
  detiene a los demás; `postinst` de tlania-framework siempre termina con 0.
- `tlania-module-sync --check` sale con 1 mientras algún módulo esté pendiente (instalación,
  actualización, retirada, purga o "needs attention"): es la aserción de las pruebas.
- Tablas de perfiles de tlania-system: hasta `tlania-framework` 5.0.0.34, `tlania-menuremove`
  fallaba en un sistema con solo el framework (borraba de `acl_user_profile`, que crea
  tlania-system) y el módulo no quedaba `removed`; desde 5.0.0.35 funciona sin esas tablas
  (`tlania-framework/debian/changelog` 5.0.0.35; lo fija
  `tlania-framework/tests/deb_trigger_lifecycle_test.sh`). La prueba de ciclo de vida de un
  módulo, que corre sin tlania-system (no está entre los hermanos que clona `deb13.yml`), crea
  las tablas si faltan, para no depender de la versión del framework instalada. SQL exacto,
  copiado de `tlania-extras/tests/deb_lifecycle_test.sh:30-36` (mismas columnas y claves que
  `tlania-system/setup/db/install/acl/1_userlist-profile.sql`, sin las claves foráneas):

  ```bash
  # tlania-menuremove necesita las tablas de perfiles de tlania-system (aquí no está instalado; sección 6.4)
  if [ -z "$(sqlite3 /var/www/db/acl.db "select name from sqlite_master where name='acl_user_profile'")" ]; then
      runuser -u asterisk -- sqlite3 /var/www/db/acl.db "CREATE TABLE IF NOT EXISTS acl_profile_properties (id_profile INTEGER NOT NULL,
          property VARCHAR(32) NOT NULL, value VARCHAR(256), PRIMARY KEY (id_profile, property));
          CREATE TABLE IF NOT EXISTS acl_user_profile (id_profile INTEGER NOT NULL, id_user INTEGER NOT NULL,
          id_resource INTEGER NOT NULL, profile VARCHAR(32) NOT NULL, PRIMARY KEY (id_profile));"
  fi
  ```

  Se crean como `asterisk` porque `acl.db` es suya (0640 desde 5.0.0.32); el `if` deja intactas
  las tablas reales cuando tlania-system está instalado.
- `tlania-dbprocess install` aplica todos los scripts de actualización que trae el paquete: un
  módulo no trae scripts de versiones posteriores a la suya.

### 6.5 Remove y purge de un módulo

`remove`: se quitan los ids de `menu_remove` (y sus permisos); bases, archivos y registro se
quedan (estado `removed`); una reinstalación hace `update`. `purge`: además se borran las bases
de `db.info` (vía la pasada) y lo que el `postrm purge` del módulo borra por sí mismo.
`upgrade`: ningún borrado (así no puede repetirse el error del empaquetado anterior, que destruía datos al actualizar).

Regla para los datos que el código del módulo crea fuera de `db.info`: el `postrm purge` del propio módulo los borra con una ruta literal **y además** deja la
petición de purga y activa el disparador; las dos cosas van juntas aunque la especificación diga
que el módulo no lleva más script que la petición de purga. En esto la regla manda sobre la
especificación (excepción a la sección 1.1), porque sin ella la base quedaría tras el `purge`. Caso real,
tlania-extras: `meet.db` la crea el módulo Meet en tiempo de ejecución y ningún `db.info` la
declara, así que `postrm purge` hace `rm -f /var/www/db/meet.db` y después escribe
`/var/lib/tlania/modules/tlania-extras.purge` y llama a `dpkg-trigger --no-await`
(`tlania-extras/debian/tlania-extras.postrm:9-17`; plantilla en la sección 5.11). La prueba de
ciclo de vida lo afirma: `remove` conserva `meet.db` con su dato sembrado, `purge` la borra.

### 6.6 tlaniapbx: `install_amp` después de todos los módulos

La guía adopta, con medición, un **autoactivador explícito** de `tlaniapbx`.

`debian/tlaniapbx.triggers`:

```
interest-noawait tlaniapbx-install-amp
```

`postinst`: `configure` hace sus tareas propias y solo activa
(`dpkg-trigger --no-await tlaniapbx-install-amp`); `triggered` ejecuta
`/usr/libexec/tlaniapbx/run-install-amp` una vez.

**[medido]** Paquetes de juguete en `debian:13` (dpkg 1.22, apt 3.0): A con
`interest-noawait zz-late` (y, para comparar, `interest-noawait` sobre un directorio de hooks) y
`dpkg-trigger --no-await zz-late` en su `configure`; B (`Depends: A`) con un archivo en ese
directorio; C (`Depends: B`).

| Operación | Orden observado |
|---|---|
| `apt-get install ./A ./B ./C` | `configure` de A, B, C; después **una** `Processing triggers for A` (`triggered [zz-late]`), con B ya `installed` y su hook presente |
| `dpkg -i A` (reinstalación sola) | `configure` de A y su `triggered` al final de la misma ejecución |
| `dpkg -i B` (actualización sola de B) | `configure` de B y un `triggered` de A por el archivo del hook |
| `dpkg --purge B C` | un `triggered` de A por el hook desaparecido |

El autoactivador garantiza, dentro de una ejecución de dpkg, que el hook
`50-pbx-sso` de tlania-pbx esté presente y tlania-pbx configurado cuando corra `install_amp`. El
interés de archivo sobre `/usr/share/tlania/post-install-amp.d` **no** se usa: las dos últimas filas
muestran que volvería a ejecutar `install_amp` en cada actualización o purga de tlania-pbx, cosa
que no debe pasar. Límites: si apt reparte una transacción grande en varias ejecuciones de dpkg,
cada una procesa sus activadores al final (la prueba de ciclo de vida de tlaniapbx lo comprueba con el
conjunto real); `dpkg-trigger` fuera de una ejecución de dpkg falla sin `--by-package`
[no medido]: las pruebas que ejecutan el `postinst` directamente siguen usando
`TLANIA_SCRIPTLET_TEST=1`.

---

## 7. CI y contrato de las pruebas

### 7.1 Archivos de CI por repositorio

| Archivo | Dueño | Qué es | Cuándo |
|---|---|---|---|
| `.github/workflows/deb13.yml` | quien integra | job `deb13` en `debian:13` (`--privileged`) + `gitleaks`; clona `tlania-framework`, `tlania-email_admin` y `tlania-config_helpers` junto al repositorio (misma rama, si no `main`) | siempre; copia idéntica en todos |
| `.github/ci/deb13.sh` | quien integra | construye, lintian, instala, ejecuta las pruebas | siempre; copia idéntica en todos |
| `.github/ci/deps` | quien empaqueta | paquetes que necesitan **las pruebas**, uno por línea con `# motivo` | cuando una prueba usa algo que no trae el paquete (php, sqlite3, shellcheck, mariadb-server…) |
| `.github/ci/skip` | quien empaqueta | `<ruta o dir/>  # motivo`: pruebas que aquí no pueden correr (PBX real, VM de laboratorio, red, systemd como PID 1) | cada prueba saltada con motivo; nunca para ocultar un fallo |
| `.github/ci/asroot` | quien empaqueta | `<ruta>  # motivo`: pruebas que corren como root | estado instalado, ciclo de vida con dpkg, `sudo` real |
| `.github/ci/siblings` | quien empaqueta | repositorios hermanos cuyos paquetes se construyen e instalan antes (orden de construcción), sin lintian | cuando `Depends` nombra un paquete de otro repositorio de Tlania |
| `.github/ci/noinstall` | quien empaqueta | binarios construidos y probados pero no instalados | metapaquetes o binarios cuyas dependencias no están en la CI |
| `.github/ci/prebuild` | quien empaqueta | ejecutable que prepara un árbol aparte (quilt) | solo `tlania-asterisk` |
| `.github/ci/timeouts` | quien empaqueta | `<ruta> <segundos>  # motivo`: límite de tiempo propio de una prueba (sin línea: 600 s); la prueba que lo supera se mata y cuenta como fallo | pruebas lentas en un host con HDD (`tlania-framework`: exportación, importación, ciclo de vida con disparadores) |

`siblings` y `noinstall` no figuran en la lista de superficies de edición que traen las
especificaciones (solo `{deps,skip,asroot}`): quien integra los añade a la superficie de cada
repositorio (sección 11). Un
hermano solo funciona si `deb13.yml` lo clona: hoy `tlania-framework`, `tlania-email_admin`,
`tlania-config_helpers`. Para un módulo: `siblings` = `tlania-config_helpers` y después
`tlania-framework`. Un `Depends` sobre un paquete de un repositorio que el flujo no clona
(`tlaniapbx`, `tlania-pbx`, `tlania-system`, `tlania-asterisk`…) deja la instalación sin
resolver: quien empaqueta lo informa como hueco (no edita `deb13.yml`) y, mientras tanto, pone el
binario en `noinstall` y marca en `skip` las pruebas de estado instalado con el motivo
"needs <paquete> in CI (integration gap)".

Formato (piloto `tlania-framework/.github/ci/`):

```
# .github/ci/deps
shellcheck      # tests/deb_package_test.sh (maintainer scripts)
php8.4-cli      # php -l and the PHP tests
php8.4-xml      # simplexml in the menu.xml check
sqlite3         # tests/deb_installed_test.sh (menu rows)
```

```
# .github/ci/asroot
tests/deb_installed_test.sh   # owners, statoverrides and the module pass of the installed package
tests/deb_lifecycle_test.sh   # removes, purges and reinstalls the built package with dpkg
```

```
# .github/ci/siblings
tlania-config_helpers  # Depends: tlania-config-helpers (platform layer)
tlania-framework       # Depends: tlania-framework (module trigger)
```

### 7.2 Qué hace `deb13.sh` (para escribir pruebas que encajen)

1. `apt-get install` de `build-essential devscripts lintian fakeroot sudo procps bash findutils
   diffutils file util-linux tar gzip git python3`, después `deps`, después
   `apt-get build-dep ./`.
2. Hermanos: `dpkg-buildpackage -us -uc -b` en `../<hermano>` → `ci-out/siblings/`.
3. `prebuild` si existe; construcción completa (fuente + binarios) con
   `dpkg-buildpackage -us -uc -sa -I -Ici-out`; copia a `ci-out/` todo lo que nombra el
   `.changes` (`.deb`, `.dsc` y sus tarballs, `.buildinfo`) y el `.changes`, y escribe
   `ci-out/SHA256SUMS` sobre los `.deb`, el `.dsc` y los tarballs. El artefacto
   `debs-<repo>-<sha>` lleva exactamente esos archivos: es la entrada de `repo/collect.sh` del
   release.
4. `lintian --fail-on error --info ci-out/*.changes` (los errores fallan; avisos al registro).
5. `apt-get install` de hermanos + paquetes propios (menos `noinstall`); falla si alguno no queda
   instalado.
6. Pruebas: `find` de `*_test.php`, `*_test.sh`, `check-*.sh`, `check_*.sh`, `test_*.py`,
   `*_test.lua` en todo el repositorio, ordenadas; como usuario `ci` (`sudo -u ci -H env
   HOME=/home/ci TLANIA_DEB_DIR=…`), o como root si están en `asroot`; 600 s por prueba, o lo
   que diga `.github/ci/timeouts` para esa prueba. Una prueba matada por el límite sale
   como `FAIL <prueba> (killed after the N s limit, .github/ci/timeouts)`; un valor que no es un
   entero positivo detiene la CI antes de las pruebas.
   `TLANIA_DEB_DIR` = `ci-out/` (los `.deb` propios; los de hermanos en `ci-out/siblings/`).
7. Sin systemd como PID 1: `deb-systemd-invoke` no hace nada y no falla.
8. No ejecuta piuparts (sección 8.2).

### 7.3 Contrato de las pruebas de empaquetado

- Leen el paquete construido, nunca los archivos de empaquetado: `dpkg-deb -f <deb> <Campo>`, `dpkg-deb -c`
  (lista, dueño, modo), `dpkg-deb -I`, `dpkg-deb -e` (scripts del mantenedor, `conffiles`,
  `triggers`), `dpkg-deb -x` (contenido). La versión sale de
  `dpkg-parsechangelog -l debian/changelog -S Version`.
- Fallan, nunca se saltan, si `TLANIA_DEB_DIR` no está definido o no tiene el `.deb`.
- Corren como usuario normal; lo que necesita root va en otra prueba listada en `asroot`.
- Las pruebas que fijaban el número de publicación anterior pasan a comprobar la versión del changelog
  (`dpkg --compare-versions "$ver" ge 5.0.0.7`).
- Solo herramientas que existen en `debian:13` con `deps` (nada exclusivo de la máquina de
  desarrollo).
- Nombre: el que da la especificación (`tests/packaging_test.sh`, `tests/r1_packaging_test.sh`, …), o
  `tests/deb_package_test.sh` en un repositorio nuevo.

Plantilla `tests/packaging_test.sh` (patrón de `tlania-framework/tests/deb_package_test.sh`):

```bash
#!/bin/bash
# shellcheck disable=SC2016  # check() evalúa el texto de la condición después, con eval
# .deb construido de tlania-example (R2-R5, R9): campos de control, contenido, modos y scripts
# del mantenedor, leídos con dpkg-deb del propio paquete (sin interpretar archivos de empaquetado).
# Paquetes: $TLANIA_DEB_DIR (lo exporta .github/ci/deb13.sh). Falla, nunca se salta, si no está definido.
set -u
top=$(cd "$(dirname "$0")/.." && pwd)
pass=0; fail=0
ok()  { pass=$((pass + 1)); echo "PASS: $*"; }
bad() { fail=$((fail + 1)); echo "FAIL: $*"; }
check() { if eval "$2"; then ok "$1"; else bad "$1"; fi; }
finish() { echo "tests: pass=$pass fail=$fail"; [ "$fail" -eq 0 ]; exit $?; }

P=tlania-example
[ -n "${TLANIA_DEB_DIR:-}" ] || { bad "TLANIA_DEB_DIR names the directory of the built packages"; finish; }
ver=$(dpkg-parsechangelog -l "$top/debian/changelog" -S Version 2>/dev/null)
deb=$TLANIA_DEB_DIR/${P}_${ver}_all.deb
[ -f "$deb" ] || { bad "built package $(basename "$deb") in $TLANIA_DEB_DIR"; finish; }
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
dpkg-deb -c "$deb" | awk '{ print $1, $2, $6 }' | sed 's| \./| /|' > "$T/list"
dpkg-deb -e "$deb" "$T/ctl"
has()   { awk '{ print $3 }' "$T/list" | grep -qx "$1"; }
field() { dpkg-deb -f "$deb" "$1"; }
inst=/usr/share/tlania/module_installer/$P

# campos de control (R2, R3)
check "version continues the previous version line (5.0.0-7 -> 5.0.0.8 or later)" 'dpkg --compare-versions "$ver" ge 5.0.0.8'
check "changelog distribution trixie" '[ "$(dpkg-parsechangelog -l "$top/debian/changelog" -S Distribution)" = trixie ]'
check "source format 3.0 (native)" '[ "$(cat "$top/debian/source/format")" = "3.0 (native)" ]'
check "Architecture: all" '[ "$(field Architecture)" = all ]'
dep=$(field Depends)
for p in tlania-framework tlania-config-helpers php8.4-sqlite3; do
    check "Depends names $p" 'tr "," "\n" <<< "$dep" | grep -qE "^ *$p( |\$)"'
done
check "R3: no Provides/Replaces/Breaks/Conflicts" '[ -z "$(for f in Provides Replaces Breaks Conflicts; do field $f; done)" ]'
check "R3: no relation names issabel or elastix" '! { field Depends; field Recommends; field Suggests; } | grep -qiE "issabel|elastix"'

# contenido (R9)
check "installer directory without version" 'has "$inst/menu.xml" && has "$inst/module.conf"'
check "module.conf names the menus removed with the package" 'dpkg-deb --fsys-tarfile "$deb" | tar -xO ".$inst/module.conf" | grep -qx "menu_remove=example"'
check "R9: nothing under /usr/local, /tftpboot or /etc/init.d" '! awk "{print \$3}" "$T/list" | grep -qE "^/(usr/local|tftpboot|etc/init\.d)(/|$)"'
check "every file root:root in the archive (R7)" '! awk "\$2 != \"root/root\"" "$T/list" | grep -q .'
check "no world-writable file" '! awk "\$1 ~ /^-.......w/" "$T/list" | grep -q .'

# scripts del mantenedor (R4, R5)
for s in postinst prerm postrm; do
    [ -f "$T/ctl/$s" ] || continue
    check "$s: shellcheck -s sh clean" 'shellcheck -s sh "$T/ctl/$s" >/dev/null'
    check "$s: never runs the menu/DB tools (R5)" '! grep -qE "tlania-(menumerge|menuremove|dbprocess)|installer\.php" "$T/ctl/$s"'
done
check "postrm purge files the purge request and activates the trigger" \
    'grep -q "$P.purge" "$T/ctl/postrm" && grep -q "dpkg-trigger --no-await /usr/share/tlania/module_installer" "$T/ctl/postrm"'
finish
```

### 7.4 Prueba como root: estado instalado y ciclo de vida

La prueba de ciclo de vida es **por repositorio**: `tests/deb_lifecycle_test.sh`, listada en
`asroot`; no existe una prueba común para todos los repositorios. La instalación conjunta de todos
los paquetes es otra prueba, la de integración de tlania-distro (`tests/deb/seam.sh`). La prueba del repositorio corre sobre el paquete que
`deb13.sh` acaba de instalar y lo deja instalado al terminar (las pruebas siguientes lo esperan
así). Ejemplo completo de un módulo: `tlania-extras/tests/deb_lifecycle_test.sh`.

1. Estado instalado: `dpkg-query -W -f='${db:Status-Status}' <paquete>` = `installed`; dueños y
   modos (`stat -c '%U:%G %a'`) y `dpkg-statoverride --list`; drop-ins habilitados
   (`/etc/apache2/conf-enabled/…`); filas del módulo en `/var/www/db/menu.db`
   (`sqlite3 /var/www/db/menu.db "select count(*) from menu where id='<id>'"`); registro
   `/var/lib/tlania/modules/<paquete>.version` = versión instalada; `tlania-module-sync --check`
   sale con 0; cada archivo de otro paquete fijado por R6 es idéntico byte a byte (`cmp` con una
   copia tomada antes, o con el original del paquete dueño en `/usr/share/…`).
2. Ciclo (como `tlania-framework/tests/deb_trigger_lifecycle_test.sh`, con el `.deb` real de
   `$TLANIA_DEB_DIR`): sembrar un dato de usuario → `dpkg -r` (menús fuera, datos intactos,
   registro `removed`) → `dpkg -i` (acción `update` en la bitácora, nunca `install`; datos intactos)
   → `dpkg --purge` (bases y datos propios fuera, registro fuera, `dpkg` sale con 0) → `dpkg -i`
   final para dejarlo instalado. Si el sistema no tiene tlania-system, crear antes
   `acl_user_profile`/`acl_profile_properties` con el SQL de la sección 6.4.
   "`update`, nunca `install`" se afirma sobre la última línea del paquete en
   `/var/log/tlania/module-sync.log` (formato `<hora UTC> <paquete> <acción> <resultado>`,
   sección 6.2):

   ```bash
   LOG=/var/log/tlania/module-sync.log
   lastlog() { grep " $P " "$LOG" | tail -1; }
   check "remove: the pass logged removed" 'lastlog | grep -q "$P removed ok"'
   check "reinstall after remove: update, never install" 'lastlog | grep -q "$P update ok"'
   ```
3. Lo que necesita systemd como PID 1 (arranque de unidades, `tmpfiles` reales, reinicios) va en
   una prueba aparte listada en `skip` con el motivo "needs systemd as PID 1; run in a
   tlania/base:deb13 container", y quien empaqueta la ejecuta a mano en `tlania/base:deb13`
   (patrón `tlania-asterisk/tests/deb_lifecycle_test.sh`) e informa el resultado.

### 7.5 Reproducir la CI en la máquina de desarrollo

Desde el directorio que contiene los repositorios (`~/github/Tlania`), con copia de trabajo
limpia y fuera del árbol cuando haga falta escribir:

```sh
S=$(mktemp -d)
cp -a tlania-config_helpers tlania-framework tlania-example "$S/"
sudo docker run --rm --privileged -v "$S":/w -w /w/tlania-example debian:13 \
    bash .github/ci/deb13.sh
```

Si `deb13.sh` aún no está en el repositorio (lo sincroniza quien integra antes de que se
empiece a empaquetar), se usa la copia de `tlania-config_helpers/.github/ci/deb13.sh` desde el directorio
temporal, sin copiarla al repositorio. El directorio temporal se informa a quien integra para borrarlo.

### 7.6 Retirada del empaquetado anterior

Cuando el job `deb13` del commit de cabeza está verde (lo confirma quien integra), en un commit
propio: `git rm` de los archivos de empaquetado y de CI anteriores a `debian/`. Las pruebas que
solo los leían se reescriben (sección 7.3) o se borran si su contenido ya lo cubre otra prueba
(listar cuáles en el informe). Los árboles `build/2.5`, `build/4.0`, `build/5.0` no están en la
superficie: no se tocan (sección 11).

---

## 8. Política de lintian y piuparts

### 8.1 lintian

- **0 errores** (`--fail-on error` en la CI). Avisos: se intenta 0; los que quedan se corrigen o
  se anulan con motivo. Antes de entregar, `lintian --info --pedantic` sobre el `.changes`
  (el piloto de tlania-asterisk quedó con 0 E / 0 W).
- Cada override lleva un comentario con el motivo (sección 5.14). Nunca se anula una etiqueta de
  scripts del mantenedor (`maintainer-script-*`, `postrm-*`, `command-with-path-in-maintainer-script`,
  `systemd-service-file-*`, `recursive-privilege-change [postinst:*]`…): se corrige el script.
  Sin excepciones: la que había (`apache2-reverse-dependency-calls-wrapper-script a2dissite
  [postinst:*]` del framework) ya no existe, el `postinst` solo llama a `apache2_invoke
  enmod/enconf` y lintian no la emite.
- `bad-distribution-in-changes-file` no se puede anular: por eso la distribución es `trixie`.

Clases de override confirmadas (2026-11-22): `lintian --pedantic --info --show-overrides`
(lintian 2.122.0+deb13u1, `tlania/ci-deb13:local`) sobre los 34 `.deb` del conjunto de la prueba de integración
y sobre los `.dsc` de los 20 paquetes fuente nativos construidos desde `HEAD` de `debian13`
(tlania-asterisk es `3.0 (quilt)` y no se midió como fuente). Cada fila es una etiqueta que lintian
emitió de verdad; "Overrides hoy" son las líneas de `debian/*.lintian-overrides` de los 21
repositorios, todas con comentario de motivo (ninguna sin motivo, ninguna de scripts del
mantenedor).

| Etiqueta (nivel) | Motivo admitido | Dónde se admite | Overrides hoy |
|---|---|---|---|
| `dir-or-file-in-var-www [var/www/*]` (E) | raíz web de Tlania por diseño | framework, themes-extra, todo módulo web | 13 paquetes |
| `non-standard-apache2-configuration-name … [etc/apache2/conf-available/<archivo>]` (W) | nombre de producto o de función que la capa y las pruebas nombran | quien trae confs de Apache | framework, email-admin, endpointconfig2, pbx |
| `web-application-works-only-with-apache * [etc/apache2/conf-available/*]` (W) | Apache es el único servidor web admitido | idem | framework |
| `package-installs-apt-preferences [etc/apt/preferences.d/tlania]` (E) | pin de Tlania | solo tlania-release | tlania-release |
| `package-name-doesnt-match-sonames`, `shared-library-lacks-prerequisites`, `library-not-linked-against-libc` (W, W, E) | bibliotecas privadas y módulos de Asterisk | solo tlania-asterisk | tlania-asterisk |
| `shell-script-fails-syntax-check [<ruta>]` (E) | ayudante de upstream que `bash -n` rechaza y que sí corre | solo compilados, ruta exacta | tlania-asterisk (2) |
| `no-manual-page [<ruta>]` (W) | programa interno o heredado sin página de manual; uso en `--help`/README | cualquier paquete, ruta exacta y motivo por programa | asterisk, packetbl, endpointconfig2, security, system |
| `national-encoding [<ruta>]` (W) | archivo de upstream en ISO-8859-1 que se sirve como bytes | cualquier paquete, ruta exacta | asterisk (ejemplo), reports (`es.lang`) |
| `missing-systemd-timer-for-cron-script [etc/cron.*/<archivo>]` (W) | trabajo cron heredado, conffile editable; `cron` es dependencia | cualquier paquete, ruta exacta | security (3), tlaniapbx |
| `script-with-language-extension [<ruta>]` (W) | nombre documentado de un programa heredado (`*_migration*.sh`) | ruta exacta | system |
| `repeated-path-segment <seg> [<ruta>]` (P) | ruta que el código importa así (paquete Python `tlania`) | ruta exacta | endpointconfig2 |
| `embedded-javascript-library please use libjs-* [<ruta>]` (W) | biblioteca JS incluida en la versión exacta que cargan las páginas, listada en `THIRD_PARTY.md` y `debian/copyright` | ruta exacta o glob estrecho | tlaniapbx (4) |
| `embedded-php-library please use <paquete> [<ruta>]` (W): Smarty (`smarty3?`), `php-markdown`, `php-php-gettext`, `phpsysinfo` | biblioteca PHP incluida (Smarty 5 vendido detrás de `TlaniaSmarty`), listada en `THIRD_PARTY.md` | ruta exacta | tlaniapbx (2) |
| `privacy-breach-generic * [<ruta .min.js>]` (W) | función opcional de una biblioteca incluida que las páginas no llaman; la prueba de endpoints lo vigila | ruta exacta | tlaniapbx (SweetAlert2) |
| `windows-devel-file-in-package [<ruta>/*.sln]` (W) | falso positivo: audio de Asterisk en lineal firmado | glob de `sounds/` | tlaniapbx |
| `uses-dpkg-database-directly [<ruta de prueba>]` (W) | falso positivo: la prueba solo excluye `/var/lib/dpkg` de su inventario | ruta exacta | tlaniapbx |
| `source-contains-prebuilt-javascript-object [<ruta>]` (P, fuente) | JS minificado sin fuente (jQuery, Bootstrap, Chart.js, DataTables, Ember…), listado en `THIRD_PARTY.md` | no se anula: es pedante y queda visible; si quien empaqueta lo anula, va en `debian/source/lintian-overrides` con motivo | ninguno (79 apariciones en 10 fuentes) |

Clases previstas por la investigación de Debian que lintian **no** emite, medido: PEAR (incluido en tlaniaPBX),
TCPDF (framework, pbx) y la libGeoIP incluida en tlania-geoip no producen ninguna etiqueta (binario
ni fuente), así que no llevan override; Chart.js solo aparece como
`source-contains-prebuilt-javascript-object` (fuente, P). Un override de estas clases sin etiqueta
real es un override sin uso y lintian lo informa (`unused-override`, I).

Avisos sin override en el conjunto medido (se corrigen o se anulan con su motivo; lista en el
informe de revisión de lintian): framework (`embedded-javascript-library` bootstrap/jquery, `embedded-php-library`
smarty/markdown, `duplicate-font-file`, `truetype-font-prohibits-installable-embedding`,
`national-encoding` de jscalendar, `no-manual-page` ×4, `missing-systemd-timer-for-cron-script`,
`script-not-executable`, `script-with-language-extension`, y `recursive-privilege-change
[postinst]`, que es de script del mantenedor y se corrige en el script), framework-themes-extra,
config-helpers (`no-manual-page` ×2), pbx (`missing-systemd-timer-for-cron-script`,
`national-encoding`), my-extension (`extended-description-line-too-long`), tlaniapbx
(`debian-changelog-line-too-long`); en fuente, `debian/copyright` del framework, packetbl y
tlaniapbx (`dep5-*`, `incomplete-creative-commons-license`, `missing-license-*`).

Una etiqueta fuera de esta tabla se corrige; si quien empaqueta cree que debe anularse, lo informa a
quien integra con la salida de lintian.

### 8.2 piuparts

No corre en `deb13.sh` (sección 11). Quien empaqueta lo ejecuta a mano una vez por paquete, en
`debian:13`, con los `.deb` propios y los de los hermanos:

```sh
# versiones anteriores indexadas en /repo/old (dpkg-scanpackages . > Packages)
SUDO_FORCE_REMOVE=yes piuparts -d trixie \
    --extra-repo='deb [trusted=yes] file:///repo/old ./' --bindmount=/repo/old \
    --ignore=/etc/mysql/ --ignore=/etc/mysql/debian.cnf \
    --ignore-regex='^/var/lib/mysql(/.*)?$' \
    ci-out/siblings/*.deb ci-out/*.deb
```

Medido en el piloto: `sudo` se niega a desinstalarse cuando root no tiene contraseña y piuparts
quita las dependencias al final → `SUDO_FORCE_REMOVE=yes`; `mariadb-server` conserva sus bases al
purgarse → los `--ignore` de `/etc/mysql` y `/var/lib/mysql`. Con las versiones anteriores
servidas como `--extra-repo` (montado con `--bindmount`), piuparts también prueba la
actualización desde ellas. Resultado esperado: `PASS: Installation and purging test`,
`PASS: Installation, upgrade and purging tests` y `PASS: All tests` (verificado con tlania-framework
5.0.0.40 → 5.0.0.42 y tlaniapbx 2.12.0.31 → 2.12.0.33). El chroot no arranca servicios, así que
los datos de ejecución (bases, `/etc/asterisk`) los cubren la prueba de ciclo de vida y la prueba de
integración del conjunto. En un host lento conviene el chroot en tmpfs (`--tmpdir` sobre un tmpfs con `exec`).

---

## 9. Errores encontrados por los pilotos

| # | Error | Qué hacer | Fuente |
|---|---|---|---|
| 1 | `apache2_invoke dissite/disconf/dismod` no hace nada en `postinst` | en `postinst` `a2dissite -m -q` + override con motivo; deshacer en `prerm remove` con `apache2_invoke en*` | framework `postinst:98-106`, `docs/packaging.md`, sección 8 |
| 2 | dpkg no dispara el activador de archivo en un purge sin archivos | `postrm purge` con `dpkg-trigger --no-await` | sección 6.3 |
| 3 | Un conffile editado por un ayudante rompe la actualización ("end of file on stdin at conffile prompt") | ucf (sección 5.13) | tlania-release |
| 4 | lintian no deja anular `bad-distribution-in-changes-file` | distribución `trixie` | los cuatro pilotos |
| 5 | `php-script-but-no-php-cli-dep` (error) aunque `php8.4-cli` provea `php-cli` | nombrar `php-cli` | documentación de empaquetado del framework (`docs/packaging.md`, sección 1) |
| 6 | `dh_fixperms` quita el bit de ejecución bajo `/usr/share` y deja bits extraños en datos | `execute_after_dh_fixperms` con `chmod` explícito: devolver `0755` a los ayudantes que deben ejecutarse (`chmod 0755 $(PKG)/usr/share/tlania/privileged/*`) y dejar en `0644` los datos de un módulo (`find $(PKG)/var/www/html/modules $(PKG)/usr/share/tlania/module_installer -type f -exec chmod 0644 {} +`: `menu.xml` y plantillas `.tpl` llegan del repositorio con bit de ejecución) | `tlania-framework/debian/rules:31-35`; `tlania-extras/debian/rules:13-15`; plantilla en la sección 5.6 |
| 7 | En compat 13 `dh_installsysusers` no está en la secuencia | `Build-Depends: dh-sequence-installsysusers` | framework, asterisk |
| 8 | El usuario de sysusers llega tarde para el `chown` del `postinst` | `systemd-sysusers <paquete>.conf` antes de los `chown`/overrides | framework/asterisk `postinst` |
| 9 | `dpkg-statoverride --list` muestra el modo sin el cero inicial (`755`) | comparar con `0?755` | documentación de empaquetado del framework (`docs/packaging.md`, sección 8) |
| 10 | Tras `purge` el pool php-fpm seguía como asterisk | `postrm purge` recarga `php8.4-fpm.service` (nombre literal) | framework `postrm:50-54` |
| 11 | `tlania-dbprocess` escribe `1_sqlFile.sql` en la carpeta que recibe | la pasada usa una copia; un módulo nunca le pasa su directorio | documentación de empaquetado del framework (sección 8) |
| 12 | `tlania-dbprocess install` renombra un `settings.db` vacío que él mismo abrió | limpieza en el `postinst` del framework; corrección en el código pendiente | documentación de empaquetado del framework (sección 8) |
| 13 | `tlania-menuremove` fallaba sin las tablas de tlania-system (corregido en `tlania-framework` 5.0.0.35) | la prueba de ciclo de vida crea las tablas si faltan, con el SQL de la sección 6.4 | `tlania-framework/debian/changelog` 5.0.0.35; sección 6.4 |
| 14 | `cron` ignora en `/etc/cron.d` los nombres con punto | `tlania.cron` → `tlania`; `tlania-portknock.cron` → `tlania-portknock` | framework `rules` |
| 15 | **[medido]** `run-parts --test` acepta `tlaniaPBX`; `run-parts --lsbsysinit` no (solo minúsculas) | `/etc/cron.hourly` usa `run-parts` sin `--lsbsysinit` (`/etc/crontab`): el nombre mixto vale; los nombres nuevos, en minúsculas | contenedor `debian:13` |
| 16 | Un archivo de prueba que asume root (`logrotate -d` con `su asterisk`) falla como `ci` | comprobar `id -u` dentro de la prueba o listarla en `asroot` | prueba de logrotate de tlania-asterisk |
| 17 | `/run/lock` puede no existir en un chroot (y es de escritura para todos); sin systemd `deb-systemd-invoke` no hace nada | un bloqueo de root va en un directorio propio de root (la pasada usa `/var/lib/tlania/modules/.lock` desde 5.0.0.31); no esperar servicios en la CI | documentación de empaquetado del framework (sección 8); `tlania-framework/debian/changelog` 5.0.0.31 |
| 18 | `sudo` no se desinstala en piuparts; mariadb deja sus bases | banderas de la sección 8.2 | documentación de empaquetado del framework (sección 8) |
| 19 | `/etc/vsftpd.conf` es conffile de vsftpd; `/etc/default/tftpd-hpa` lo reescribe el `postinst` de tftpd-hpa | no editarlos: preseed/debconf o drop-in de unidad; prueba byte a byte | |
| 20 | `main.cf`/`master.cf` no son conffiles en trixie (solo `.proto`); `imapd.conf`/`cyrus.conf` sí (cyrus-common) | `postconf` sobre `main.cf`/`master.cf`; Cyrus con configuración generada propia (sección 5.13) | |
| 21 | festival de Debian no trae unidad ni `festival_server` y es dueño de `festival.scm` | unidad propia de Tlania `festival.service` (`festival --server /etc/tlania/festival/tlania.scm` como asterisk) | |
| 22 | `default-ssl.conf` es conffile de apache2 | sitio propio `sites-available/tlania-ssl.conf` (`file.apache_ssl_vhost`) | |
| 23 | Asterisk no se reinicia en una actualización | `--no-stop-on-upgrade` + bandera `/run/asterisk/restart-pending` | tlania-asterisk |
| 24 | La red del espejo es lenta (pila web: 18 min) | reutilizar el contenedor entre iteraciones | documentación de empaquetado del framework (sección 8) |
| 25 | Los `.deb` de hermanos que el flujo no clona no se instalan en la CI | `noinstall` + `skip` con motivo, hueco que se informa a quien integra | sección 7.1 |

---

## 10. Scripts del mantenedor: qué va en cada caso

| Necesidad | Dónde va en Debian |
|---|---|
| Distinguir instalación nueva de actualización | `postinst configure "$2"`: `[ -z "$2" ]` (nueva) / `[ -n "$2" ]` (versión anterior); siempre idempotente |
| Detener o deshabilitar al quitar el paquete | `prerm remove` (detener, deshabilitar drop-ins); los datos nunca |
| Limpiar al quitar o purgar | `postrm remove` (nada destructivo) / `postrm purge` (solo los datos propios) |
| Orden entre paquetes, trabajo al final de la ejecución de dpkg | activador de archivo de tlania-framework; autoactivador explícito en tlaniapbx (sección 6.6) |
| Reaccionar a los archivos de otro paquete | activador de archivo sobre una ruta del otro paquete (`interest-noawait <ruta>`) |
| Reaccionar a cualquier módulo bajo `/var/www/html` | el `interest-noawait /var/www/html` del framework (nada en los módulos) |
| Unidades systemd | `dh_installsystemd` |
| Usuarios y grupos del sistema | `debian/<paquete>.sysusers` + `dh-sequence-installsysusers` |
| Directorios de ejecución | `debian/<paquete>.tmpfiles` |
| Dueño o modo distinto de root | `dpkg-statoverride` en `postinst` (R7) |
| Configuración que el administrador puede editar | conffile automático de todo lo que va bajo `/etc` |
| Configuración que edita un ayudante | ucf (sección 5.13) |
| Menús, bases de datos e `installer.php` de un módulo | `module.conf` + la pasada (R5) |
| Políticas de control de acceso obligatorio | ninguna propia (AppArmor tal cual) |
| Habilitar servicios a mano | nunca (R8) |
| Relaciones con paquetes `issabel-*` | ninguna (R3) |

---

## 11. Pendientes de integración (no son de quien empaqueta)

Quien empaqueta no los resuelve ni los rodea; si le afectan, los nombra en su informe.

1. No hay una prueba de ciclo de vida común: cada repositorio lleva `tests/deb_lifecycle_test.sh`
   en `asroot` (sección 7.4) y la instalación conjunta la prueba `tests/deb/seam.sh` de
   tlania-distro.
2. `deb13.sh` no ejecuta piuparts ni tiene perfil de lintian; `deb13.yml` solo clona tres
   hermanos, así que `siblings` no sirve para `tlaniapbx`, `tlania-pbx`, `tlania-system`,
   `tlania-reports`, `tlania-agenda` ni `tlania-asterisk`.
3. `siblings` y `noinstall` faltan en la lista de superficies de edición de las especificaciones.
4. `deb13.yml` y `deb13.sh` aún no están en los repositorios de los componentes.
5. Los árboles heredados `build/**` quedan fuera de la superficie permitida.
6. Framework: `Depends: tlania-config-helpers (>= 5.0.0.9)` frente al `>= 5.0.0.10` de esta guía;
   `tlania-module-sync` y `module.conf` en `debian/` en vez de `additionals/` y junto a
   `menu.xml`; `tlania-ssl.conf` es conffile y los ayudantes le insertan `ServerName`.
7. R2 de la versión original del plan pedía la distribución `tlania-13-testing`; los pilotos y
   esta guía usan `trixie` por lintian (sección 2, R2).
8. El borrado de `meet.db` en el `postrm purge` de tlania-extras es regla vigente (secciones 5.11
   y 6.5).
9. La especificación de tlania-config-helpers da la versión 5.0.0.5; el paquete ya va por 5.0.0.10.
10. El inventario de supuestos EL/RPM da `php-simplepie`; en trixie el paquete es
    `libphp-simplepie`.

---

## Apéndice A. Ensayo: tlania-extras con esta guía

Comprobación de que un encargo armado solo con esta guía y la especificación de empaquetado de un
módulo basta para empaquetar `tlania-extras` en una corrida de prueba. El encargo se armó con esta
guía, la especificación de tlania-extras y la lista de superficies de edición permitidas. El
repositorio real se recorrió en solo lectura (`tlania-extras`, rama `debian13`, 7b495bc); el
`debian/` del ensayo se escribió y construyó en una copia temporal.

### A.1 Lo que tiene el repositorio

La receta de empaquetado anterior (5.0.0-6) copia `modules/meet` a `/var/www/html/modules/` y
`menu.xml` a `module_installer/<nombre>-<versión>-<release>/`; tras instalar, ejecuta
`tlania-menumerge`; antes de quitar, `tlania-menuremove extras`; depende de
`tlania-framework >= 5.0.0-7` y `php-pdo`; recomienda `php-mbstring` y `postfix`; y declara
`Obsoletes/Provides` de un nombre anterior del producto. `meet.db` la crea el propio módulo
(`modules/meet/configs/default.conf.php:23`, `CREATE TABLE IF NOT EXISTS` en `index.php:159,256`);
no hay `setup/`. `menu.xml` (ids `extras` y `meet`) y `modules/meet/themes/default/new.tpl` tienen
bit de ejecución. `THIRD_PARTY.md`: jQuery TE 1.4.0 (JS GPL-2.0-or-later, CSS MIT). CI: sin
`deb13.*`. Pruebas: `packaging_test.sh` (lee el archivo de empaquetado anterior), `meet_test.php`,
`jquery3_compat_test.php` y las dos puertas de calidad de quien integra.

### A.2 Decisiones que encontró quien empaqueta y dónde las responde la guía

| # | Decisión | Respuesta | Dónde |
|---|---|---|---|
| 1 | Nombre de fuente y binario | `tlania-extras` | §3.1 |
| 2 | Versión y distribución | `5.0.0.7`, `trixie` | §3.1, R2 |
| 3 | Formato | `3.0 (native)` | §5.1 |
| 4 | Sección, arquitectura | `web`, `all` | §3.2 |
| 5 | `php-pdo` | `php8.4-sqlite3` (PDO SQLite) | §4 fila 5 |
| 6 | `php-mbstring` (Recommends) | `php8.4-mbstring` | §4 fila 9 |
| 7 | ¿`php-cli`? | no: el paquete no trae scripts PHP ejecutables (lintian no lo pidió) | §3.3 |
| 8 | Restricción sobre el framework | `tlania-framework (>= 5.0.0.31)` (versión que trae las funciones de la pasada que usa el módulo), no `5.0.0-7` | R1, §3.2 |
| 9 | ¿`tlania-config-helpers`? | sí, `(>= 5.0.0.10)` | §3.2 |
| 10 | `Obsoletes/Provides` del nombre anterior | se eliminan; la prueba afirma su ausencia | R3 |
| 11 | Directorio de instalación | `/usr/share/tlania/module_installer/tlania-extras/` sin versión | §5.7 |
| 12 | Dónde va `module.conf` en el repositorio | raíz, junto a `menu.xml` | §5.7 |
| 13 | Valores de `module.conf` | `menu_remove=extras`, `installer=none`, `db=` vacío | especificación, §5.8 |
| 14 | menumerge al instalar / menuremove al quitar | eliminados: los hace la pasada (R5) | §6 |
| 15 | ¿`postinst`/`prerm`? | ninguno (debhelper genera lo suyo) | §5.9 |
| 16 | `postrm` | `purge`: petición + `dpkg-trigger`; resto de casos vacío | §5.11 |
| 17 | `meet.db` en el purge (no la declara ningún `db.info`) | `rm -f /var/www/db/meet.db` en `postrm purge` | §5.11 (datos que el código del paquete creó) |
| 18 | ¿Dueños especiales? | no: `meet.db` la crea PHP como asterisk en `/var/www/db` (del framework) | R7 |
| 19 | Bits de ejecución en `menu.xml` y `new.tpl` | `execute_after_dh_fixperms` a 0644 | §5.6, §9 fila 6 |
| 20 | ¿Recargar php-fpm al instalar? | no: el activador `/var/www/html` del framework lo hace | §6.2 |
| 21 | lintian | 1 override `dir-or-file-in-var-www` con motivo | §8.1 |
| 22 | `debian/copyright` | `Files: *` GPL-2.0-only + jquery-te JS GPL-2.0-or-later + CSS Expat | §5.15, R10 |
| 23 | Prueba de empaquetado | reescribir `tests/packaging_test.sh` sobre `$TLANIA_DEB_DIR`; las comprobaciones de fuentes del módulo (`php -l`, sin PHPMailer, CSRF…) se quedan | §7.3 |
| 24 | Fijación del `Release 6` | → `dpkg --compare-versions "$ver" ge 5.0.0.7` | §7.3 |
| 25 | Prueba como root | `tests/deb_lifecycle_test.sh` (asroot): filas `extras`/`meet` presentes, remove → filas fuera y `meet.db` intacta, reinstalación `update`, purge → `meet.db` fuera; tablas de tlania-system creadas antes | §7.4, §6.4 |
| 26 | `.github/ci/deps` | `shellcheck`, `php8.4-cli`, `php8.4-xml`, `php8.4-sqlite3`, `sqlite3` | §7.1 |
| 27 | `.github/ci/siblings` | `tlania-config_helpers`, `tlania-framework` (los dos los clona `deb13.yml`) | §7.1 |
| 28 | `deb13.yml`/`deb13.sh` ausentes | no los crea: los sincroniza quien integra; para probar en local, copia de config_helpers en un directorio temporal | §7.5, §11 |
| 29 | Borrar el empaquetado anterior | después del job verde, commit propio | §7.6 |
| 30 | `build/2.5`, `build/4.0` (specs heredados) | no se tocan | §7.6, §11 |
| 31 | `README.md` | sección de construcción e instalación Debian (en español) | R10 |
| 32 | `no_external_endpoints_test.sh` (dominio externo del producto anterior) | puerta de quien integra; no se toca | superficies de edición |
| 33 | `Recommends: postfix` | se mantiene (la especificación lo pide) | especificación |

Ninguna decisión quedó sin respuesta. Durante el ensayo la guía se amplió con: la regla de datos
creados en tiempo de ejecución fuera de `db.info` (#17), los bits de ejecución (#19), el uso de
`siblings`/`noinstall` y su hueco de superficie (#27), el caso de la CI sin `deb13.*` (#28),
los árboles `build/` (#30) y la creación de las tablas de tlania-system en la prueba (#25).

### A.3 Construcción del ensayo

**[medido]** Copia temporal de `tlania-extras` (`git archive HEAD`) con el `debian/` de las
plantillas de la sección 5 (control 5.3, rules 5.6, install 5.7, `module.conf` 5.8, postrm 5.11,
override 5.14, copyright 5.15, changelog 5.2), construida en `debian:13` con
`dpkg-buildpackage -us -uc -b` y revisada con `lintian --info --pedantic`:

- construcción correcta: `tlania-extras_5.0.0.7_all.deb`, `Depends: php8.4-sqlite3,
  tlania-config-helpers (>= 5.0.0.10), tlania-framework (>= 5.0.0.30)` (el mínimo de aquel día; la
  regla actual da `5.0.0.31`, sección 3.2), `Recommends: php8.4-mbstring, postfix`,
  `Section: web`, `Architecture: all`;
- `lintian --info --pedantic` sobre el `.changes`: código 0, ninguna línea E/W (el override
  `dir-or-file-in-var-www` cubre `var/www/html/modules/meet`; no hizo falta `php-cli`);
- `dpkg-deb -c`: todo `root/root`, ningún archivo con bit de ejecución (el
  `execute_after_dh_fixperms` quitó el de `menu.xml` y `new.tpl`); directorio
  `/usr/share/tlania/module_installer/tlania-extras/` sin versión;
- `shellcheck -s sh debian/tlania-extras.postrm`: limpio.

No se instaló ni se recorrió el ciclo de vida (necesita los `.deb` de tlania-framework y
tlania-config-helpers; lo hace quien empaqueta el módulo con la sección 7.4). El `debian/` del
ensayo no se copió al repositorio.
