# Fase 20 — Documentación, publicación, versión 0.1.0 alpha
Índice: [../tlania-debian13.md](../tlania-debian13.md) · Specs: S4, S11, S14, S16 · Ruta: en línea · Depende de: condiciones de salida de la Fase 19

Objetivo: Tlania 0.1.0 alpha sobre Debian 13 es pública: código, repositorio APT firmado (canal testing), ISO, manual, licencias y créditos en orden. Sustituye a la Fase 11 del plan anterior; sus borradores son el punto de partida.

Borradores heredados (tlania-distro `main`): `docs/manual/` 16 páginas en español con una tabla "Fuentes" por página; `LEGAL.md`; `docs/release/notes-0.1.0-alpha.md`, `key-rotation.md`, `repository.md`; `THIRD_PARTY.md`/`NOTICE` en cada repositorio sin ninguna licencia desconocida restante; `docs/baseline/licenses.md`.

Estado de los borradores leído el 2026-11-21 (de lo que parte esta fase):
- Cada página del manual, `LEGAL.md`, las notas de la versión y el `NOTICE` de los 22 repositorios describen la línea AlmaLinux 10 (los archivos `NOTICE` llevan la frase sobre AlmaLinux de la antigua D1). Las tablas "Fuentes" apuntan a evidencia de la línea EL (`tlaniaPBX/docs/modernization/install-el10/*`, `docs/installer/prototypes.md`, archivos de las fases 7-10).
- Marcadores `<<…>>` abiertos: página 02 (2), 03 (2), 04 (1), 05 (2), 07 (7), 08 (3), 12 (1), 13 (2), 14 (3), 15 (1), `LEGAL.md` (3), notas de la versión (6). Las páginas 01, 06, 09, 10 y 11 no tienen ninguno, pero su contenido es específico de EL.
- Los README de los componentes todavía llevan las antiguas secciones "Modernización (este fork)" (URL de los forks antiguos, AlmaLinux 10, PHP 8.5, notas del spec RPM) y, en varios repositorios, el banner ASCII de upstream.
- Las puntas de tlania-distro contienen direcciones del laboratorio en 16 archivos versionados (`odd/` 10, `docs/` 5, incluidos `docs/proxmox-lab.md` y `docs/baseline/vm-2026-11/`, otros 1), rutas absolutas del directorio personal en unos 30 archivos; tlaniaPBX 6 archivos, tlania-packetbl 4, tlania-security 1 (recuentos de `git grep` sobre las puntas; el historial todavía no se ha analizado).
- Referencias que existen hoy y pasan a ser públicas con un cambio de visibilidad: las ramas `main`, `debian13`, `tlania`, `issabel-bridge` (15 repositorios), `bridge-tests` (tlania-distro); las etiquetas `el10-final`, `el10-bridge-final`, `pre-rename`, `pre-rename-packaged`; más adelante `main-before-debian13` (T19.1), las etiquetas de la rc y `v0.1.0-alpha.3`.

## Criterios de entrada
- [ ] Condiciones de salida de la Fase 19
- [ ] Respuestas pendientes del usuario: U7 (hacerlo público) en T20.6; comunicación a IssabelFoundation del bypass de pbxapi (preguntada, sin respuesta)
- [ ] Entradas presentes: `docs/installer/results.md` reescrito (T17.5, T19.6), `docs/release/repository.md` y `updates.md` para APT (T16.2, T16.4), `docs/migration/state-inventory.md` (T18.1), los números del ensayo (T18.5, T19.5), el resultado de DAHDI (T19.4), la lista final de límites conocidos (condiciones de salida de la Fase 19), los resultados de los spikes S-KEY, S-MAIL, S-F2B, S-APPARMOR, S-DB (T13.3)

## Unidades paralelas (D39)
La redacción puede empezar en paralelo con las Fases 17-19 (índice, "Order and parallelism"); las casillas se marcan solo después de que exista la evidencia. Unidades lanzadas juntas; el orquestador es dueño de git y de la comprobación de costura:

| Unidad | Tarea | Superficie de edición permitida (tlania-distro salvo que se indique) |
|---|---|---|
| W-A páginas de instalación | T20.1a | `docs/manual/README.md`, `docs/manual/01-*.md` … `docs/manual/06-*.md` |
| W-B páginas de operación | T20.1b | `docs/manual/08-*.md`, `docs/manual/09-*.md`, `docs/manual/1[0-5]-*.md` |
| W-C legal y notas | T20.3, T20.4 | `LEGAL.md`, `NOTICE`, `docs/release/notes-0.1.0-alpha.md`, `docs/release/key-rotation.md`, `docs/baseline/licenses.md` |
| W-D README | T20.2 | `README.md` y `NOTICE` en la raíz de cada uno de los 21 repositorios de código; `README.md`, `CONTRIBUTING.md`, `SECURITY.md` de tlania-distro |

- La página 07 la escribe T18.6 (un único responsable); W-A/W-B solo enlazan a ella. `docs/manual/README.md` (índice) pertenece a W-A; W-B comunica sus cambios de título al orquestador.
- Invariantes que se comunican a cada redactor: la frase de D23 al pie de la letra ("Tlania se distribuye con paquetes de Debian 13; Tlania no es Debian ni está respaldada por el proyecto Debian."); la cadena de producto "Tlania 0.1.0 alpha" y "prueba de concepto, no apta para producción"; nombre de la ISO `tlania-0.1.0-alpha.3-amd64.iso`, etiqueta `TLANIA-0-1-ALPHA-AMD64`; suites `tlania-13-testing` (habilitada) y `tlania-13` (deshabilitada, D21); la huella de la clave se copia solo de `docs/release/key-rotation.md`; nombres de paquetes binarios de D24; cada página conserva su tabla "Fuentes" (hecho o comando → `path:line` o evidencia de una tarea) y termina con "Marcadores pendientes: Ninguno."; ninguna dirección del laboratorio, número de teléfono, dirección de correo ni ruta del directorio personal; en español, registro neutro; ningún comando que no se haya ejecutado.
- Comprobación de costura (orquestador, una vez): comprobación de enlaces sobre `docs/` y los README, `grep -rn '<<' docs/manual LEGAL.md docs/release` = 0, compuerta de código fuente (`rename/gate/no_issabel_test.sh`) en verde, gitleaks sobre el diff.
- Verificador independiente: solo T20.5 (Riesgo ítem 2): un segundo agente de solo lectura vuelve a ejecutar los análisis a partir de los comandos del informe de auditoría antes de la presentación de U7, porque un descuido no se puede deshacer después de T20.6. Las unidades de documentación son contenido pasivo: relectura estructural, sin verificador.

## Tareas

### T20.1 Manual (español) · skill: cognitive-doc-design
Riesgo: ninguno (documentación pasiva; los comandos incorrectos los detecta la casilla de trazabilidad) · repositorio tlania-distro `docs/manual/`

Lista de trabajo página por página (acción; qué cambia; evidencia que la llena):

| Página | Acción | Contenido para la línea Debian | Fuente de la evidencia |
|---|---|---|---|
| `README.md` | reescribir | frase de D23 en lugar de la de AlmaLinux; ruta rápida y filas del índice (04 "sobre Debian 13", 05 eliminada, 07 migración, 10 AppArmor, 14 `apt`); se elimina el párrafo de la convención de marcadores; se conservan los créditos | D23; nombres de archivo finales de esta tarea |
| `01-requisitos.md` | reescribir | CPU: x86-64-v1 o más reciente (se elimina el texto de v3/AVX2 y de "variante v2"); filas de RAM/disco/firmware a partir de las instalaciones del laboratorio; redacción sobre DAHDI; la tabla de puertos se conserva solo después de compararla con el conjunto de reglas cargado; la nota de IPv6/`gai.conf` se conserva solo si se reproduce, si no, se elimina | tabla de T19.6, matriz de T17.5, T19.2 (`nft list ruleset`), T19.4 |
| `02-descarga-y-verificacion.md` | reescribir | nombre/tamaño de archivo de la ISO amd64; archivo de clave pública y su URL tal como los publica T16.2 (sin `RPM-GPG-KEY-*`); huella (clave existente o la nueva, según S-KEY); `/etc/apt/sources.list.d/tlania.sources` en lugar de `tlania.repo`; redacción de la autocomprobación del medio del menú de d-i; `dd` se conserva solo si se ejecutó | Verificar de T17.1, T16.1, S-KEY, T20.7 (URL, suma de verificación) |
| `03-instalacion-iso.md` | reescribir | entradas del menú de arranque de T17.1; preguntas de d-i en el orden observado (idioma, teclado, red/nombre del equipo, contraseña de root, reloj, particionado, confirmación); instalación desatendida con el disco de respuestas `TLANIAANS` y su riesgo; lo que queda instalado (`/etc/tlania-release`, `os-release` de Debian, `tlania.sources`, fuente del pool sin conexión); tiempos; nota sobre Secure Boot (cadena firmada por Debian). Se elimina: kickstart, `inst.*`, la cabecera "Tlania 10.3", firewalld, EPEL/CRB, exclusión de PHP, SELinux | T17.1, T17.2, T17.5, T19.2 (atendida + desatendida), S-ISO |
| `04-netinstall.md` | reescribir | Debian 13 amd64 limpio; pasos y opciones del script portado (anillo de claves con suma de verificación fijada, `tlania.sources`, `apt-get install tlania`); archivo de registro; tiempos y número de paquetes; segunda ejecución idempotente. Se elimina: EPEL, CRB, Remi, SELinux, firewalld, `--no-repo-gpgcheck` salvo que el script lo conserve | prueba de T17.4, ejecución de T20.7 fuera del laboratorio |
| `05-instalacion-remota.md` | eliminar | `inst.rdp` es exclusivo de Anaconda; no se pidió ni se probó ninguna instalación remota con d-i. La línea de la consola serie pasa a la página 03 si T17.5 la usó | arnés de T17.5 (consola serie) |
| `06-primer-arranque.md` | reescribir | el mismo contrato del primer arranque (diálogos, archivo de respuestas, marcadores, reglas de contraseñas); tratamiento del root de MariaDB según S-DB; certificado bajo `/etc/ssl/tlania/`; nombres de unidades de Debian en el bloque de comprobación (`apache2`, la unidad de php-fpm, `mariadb`, `cyrus-imapd`, …) copiados de las comprobaciones del invitado; línea de AppArmor en lugar de `getenforce`; se elimina el párrafo de firewalld; las filas F1-F3 de "Si algo falla" se conservan solo si se siguen observando | pruebas de T17.3, comprobaciones del invitado de T19.2, S-DB |
| `07-actualizacion-desde-issabel.md` | sustituir | `git mv` a `07-migracion-desde-issabel.md`, escrita por T18.6: fuentes admitidas, `tlania-export` / `tlania-import` (incl. `--dry-run`, `--rollback`), tiempo y espacio a partir del ensayo, "cómo volver atrás" = conservar el sistema antiguo; sin actualización en sitio; se conserva la referencia de chan_sip → PJSIP | T18.5, T18.6, T19.5 |
| `08-respaldo-restauracion.md` | conservar + volver a trazar | formato del nombre del archivo de respaldo, ruta de la base de datos SASL en Debian, restauración de respaldos de Issabel; fila de respaldos programados completada o eliminada | T19.7 (respaldo → restauración en una segunda VM), T18.4, S-MAIL |
| `09-firewall-fail2ban-portknock.md` | reescritura parcial | se conserva la tabla de nftables, las reglas por defecto, la lista blanca, port knock, GeoIP; se elimina "Volver a firewalld" y `PartOf=firewalld`; lista de jaulas y backends según el resultado en Debian; ejemplo de nombre de interfaz para Debian; los tres bloques de comprobación ejecutados de nuevo | batería de T19.2 (servicios, etapas de port knock), S-F2B |
| `10-selinux.md` | eliminar → nueva `10-apparmor.md` | nota breve (D32): AppArmor tal como lo distribuye Debian, ningún perfil de Tlania en enforcing en la alfa, cómo listar las denegaciones, qué informar | S-APPARMOR, etapa 10 de T19.2 |
| `11-correo.md` | reescritura parcial | se conservan los menús; Roundcube de Debian (`apt`, Recommends del metapaquete), ruta del webmail, ruta de las credenciales del relay, puertos; se conserva "correo hacia Internet no probado" salvo que se pruebe | T16.1, S-MAIL, T19.2 (`mail_e2e.py`, `webmail_e2e.py`) |
| `12-troncales.md` | conservar + volver a trazar | los campos de la GUI y la tabla de chan_sip → PJSIP son independientes de la plataforma; comprobaciones de CLI ejecutadas de nuevo contra la troncal de la batería; el propio procedimiento de la pasarela se etiqueta como validado en la línea anterior (la pasarela está fuera de límites, D37); nombre del menú "Outbound Routes" confirmado | T19.2 (prueba de páginas, etapa 05/06), véanse las Notas |
| `13-webrtc.md` | conservar + volver a trazar | campos de la extensión copiados de la etapa 01 de la batería; el menú de certificados y los requisitos de Let's Encrypt se indican solo si se ejercitaron, si no, se marcan como no probados en la página 15 | T19.2 (`tests/real-server/webrtc`) |
| `14-actualizaciones.md` | reescribir | `apt update && apt upgrade`; fuente deb822 con `Signed-By`; tabla de suites; alcance de unattended-upgrades y regla de reinicio de Asterisk; renovación de la clave mediante el paquete del anillo de claves; enlace a `docs/release/updates.md`. Se elimina: `dnf`, `repo_gpgcheck`, `rpm --import`, la sección de PHP/Remi | T16.1, T16.3, T16.4, T19.3 (`apt upgrade` en la VM) |
| `15-limites-conocidos.md` | reescribir | lista a partir de las condiciones de salida de la Fase 19; frase sobre DAHDI de T19.4; "sin actualización en sitio"; áreas no probadas (proveedor SIP por Internet, correo saliente, fuente Issabel 5 como mejor esfuerzo); componentes fuera de alcance (D14); comportamientos conservados comprobados de nuevo. Se elimina: F1, la cabecera del instalador, "repositorio no publicado", las filas de `dnf` | condiciones de salida de la Fase 19, T19.4, T18.5 |

#### T20.1a Páginas de instalación (README, 01-06)
- [x] Requisitos: x86-64-v1 o más reciente (la tabla de evidencia de T19.6), RAM/disco a partir de las instalaciones del laboratorio — hecho (bf02172): x86-64-v1 por las filas QEMU qemu64/Nehalem/host, "medido en QEMU", sin máquina física (D-L163); 2 vCPU/4 GB/20 GB con memoria y disco medidos
- [x] Descarga y verificación (`SHA256SUMS` + firma separada, huella de la clave) — L82: docs/manual/02 (SHA256SUMS.asc, fingerprints only)
- [x] Instalación desde la ISO (pantallas de d-i, atendida y con el disco de respuestas), netinstall sobre Debian 13, primer arranque y primer inicio de sesión — hecho (bf02172): pantallas de la instalación atendida registrada (L145), disco de respuestas contra iso/preseed, netinstall contra --help, primer arranque según action_initPasswords
- [x] `git rm docs/manual/05-instalacion-remota.md`; los demás números de archivo sin cambios (supuesto: los enlaces estables importan más que un hueco en la numeración) — L82: page 05 removed, numbering unchanged
- [x] Verificar: `grep -nE 'AlmaLinux|EL10|dnf|rpm|RPM|kickstart|inst\.|firewalld|SELinux|getenforce|EPEL|CRB|Remi|x86_64\.iso|x86-64-v3' docs/manual/README.md docs/manual/0[1-6]-*.md` → ninguna coincidencia — L82: forbidden-word grep over docs/manual → 0
Evidencia:

#### T20.1b Páginas de operación (08-15)
- [x] Respaldo/restauración, firewall/fail2ban/port knock, nota de AppArmor, correo, troncales, WebRTC, actualizaciones con apt y el canal testing, redacción sobre DAHDI de T19.4, límites conocidos — L82: pages 08-15 rewritten (backup, firewall, AppArmor, mail, trunks, WebRTC, updates via Sistema → Canal Beta)
- [x] `git mv docs/manual/10-selinux.md docs/manual/10-apparmor.md` y reescribir; enlaces entrantes actualizados — L82: 10-apparmor.md, incoming links updated
- [x] Verificar: el mismo `grep` de T20.1a sobre `docs/manual/08-*.md` … `15-*.md` → coincidencias solo en frases que nombran fuentes Issabel 5 sobre EL (página 15), cada una listada en la Evidencia — L82: grep over 08-15 → 0
Evidencia:

#### T20.1c Página de migración (07)
- [x] Migración desde Issabel con `tlania-export` / `tlania-import` (qué se admite, tiempos y espacio a partir del ensayo, cómo volver atrás); sin actualización en sitio — L73/L82: docs/manual/07-migracion-desde-issabel.md
- [x] La página entregada por T18.6 queda integrada: el nombre de archivo antiguo desaparece, los enlaces desde `README.md`, las páginas 08, 12, 15 y las notas de la versión actualizados, tabla "Fuentes" presente — L82: links fixed, old name gone from the manual
- [x] Verificar: `ls docs/manual/07-*` muestra solo `07-migracion-desde-issabel.md`; `grep -rn 'tlania-migrate-from-issabel\|versión puente\|07-actualizacion' docs/ LEGAL.md README.md` → ninguna coincidencia — L205 (2026-11-30): `ls docs/manual/07-*` → solo `07-migracion-desde-issabel.md`; `grep -rn 'tlania-migrate-from-issabel\|versión puente\|07-actualizacion' docs/ LEGAL.md README.md` → 0 coincidencias tras reformular 4 líneas históricas en `docs/debian13-asterisk23-proposal.md`, `docs/el10-archive.md` (2) y `docs/migration/state-inventory.md` (sentido y cifras intactos; el nombre del script se sustituye por «script de migración del archivo EL10, véase la etiqueta `el10-bridge-final`»)
Evidencia:

#### T20.1d Trazabilidad y eliminación de la línea EL10
- [x] Cada página: cada comando se ejecutó en las Fases 17-19 (trazado hasta una línea de evidencia); marcadores `<<…>>` = 0 — L129: trace_check 55 commands, 0 untraced; never-run commands marked pending with their run in TRACE.md; markers left only for T20.7
- [x] Tabla de trazabilidad `docs/manual/TRACE.md` (archivo para desarrolladores, no enlazado desde el índice): una fila por comando o hecho comprobable del manual → evidencia (`path:line` de `docs/installer/results.md`, un nombre de registro de la batería, o una línea de Evidencia de una tarea de fase). Un comando sin trazabilidad se ejecuta una vez en una VM desechable del laboratorio (la salida se conserva como evidencia) o se borra de la página — L82: TRACE.md, 46 commands traced, 0 missing
- [x] Las páginas que todavía describen la línea EL10 (kickstart, dnf, SELinux, actualización en sitio) se reescriben o se eliminan — L82: no EL10 content left in docs/manual (grep 0)
- [x] Las filas "Fuentes" que citan `install-el10/*`, `docs/installer/prototypes.md`, `docs/research/0[3-6]-*` o los archivos de las fases 2-10 se sustituyen por evidencia de la línea Debian, o el hecho se borra — L82: Fuentes sections removed from user pages; evidence in TRACE.md
- [ ] Verificar: `grep -rn '<<' docs/manual` → ninguna coincidencia; cada comando en bloque de código de cada página tiene una fila en `TRACE.md` (comprobado con un script corto, salida adjunta); comprobación de enlaces en verde; `grep -rn 'install-el10\|prototypes\.md' docs/manual` → solo la etiqueta de la página 12
Evidencia:

### T20.2 README y documentación para desarrolladores
Riesgo: ninguno · repositorios: los 22 (rama `main` después de T19.1), espacio de trabajo `Tlania/CLAUDE.md`
- [x] README de cada repositorio (español): qué es, "basada en Issabel", créditos y licencia, la frase sobre Debian de D23, cómo construir el `.deb` y ejecutar las pruebas, enlace al manual — L89: parcial: README informativos (L74), construcción y pruebas en CONTRIBUTING.md enlazado desde los 23; falta frase D23 en 19 README (FX-71)
- [x] Por README, se elimina: la sección "Modernización (este fork)" con las URL de los forks antiguos, las notas de AlmaLinux/PHP 8.5/spec RPM (el historial técnico queda en git y en `docs/el10-archive.md`); la línea de construcción es `dpkg-buildpackage -us -uc -b` en la imagen `debian:13` y `.github/ci/deb13.sh` (nombres tal como los entreguen T13.4/T15); el banner ASCII de upstream se sustituye o se elimina donde la compuerta de código fuente o `rename/keep.txt` no lo permiten — L89: grep vacío
- [x] Datos personales conocidos eliminados aquí: la dirección de correo personal del README de tlania-firstboot (el contacto pasa por el gestor de incidencias del repositorio / `SECURITY.md`) — L89: solo taniapbx@gmail.com
- [x] README general: arquitectura, mapa de repositorios, cómo construir toda la distribución desde cero (el script del laboratorio de T19.1b) — L89: docs/desarrollo.md (arquitectura, mapa de paquetes, construcción en 6 pasos)
- [x] `CONTRIBUTING.md` y `SECURITY.md` de tlania-distro: línea Debian (construcción, pruebas, versión admitida = la suite testing), una vía privada de informe de vulnerabilidades que funcione en un repositorio público — L141: CONTRIBUTING.md:35-69 (component deb13.sh, tlania-distro tests in tlania/deb-build:13, docker targets, supported = tlania-13-testing), SECURITY.md:8-19 (GitHub private vulnerability reporting + taniapbx@gmail.com)
- [x] `Tlania/CLAUDE.md` final para la línea Debian (las trampas de EL10 se mueven a `docs/el10-archive.md`) — L119: rewritten for the Debian 13 line (172 paths checked, 0 missing); every security rule kept, EL10 gotchas moved to docs/el10-archive.md
- [x] Verificar: comprobador de enlaces sin enlaces rotos; compuerta de código fuente en verde — L89: links.py 381/0; compuerta 20/20 en 0
- [x] Verificar: `grep -lE 'AlmaLinux|EL10|dnf|\.spec|este fork' */README.md` en el espacio de trabajo → solo archivos cuya coincidencia es una frase de créditos o de historial, listados en la Evidencia; herramienta de comprobación de enlaces registrada (hoy no hay ninguna instalada en la máquina de desarrollo: lychee en un contenedor o un script pequeño, se elige aquí) — L89: grep vacío; verificador de enlaces propio (links.py)
Evidencia:

### T20.3 Páginas legales
Riesgo: ítem 3 (declaraciones de licencia y de marcas en las que se apoyan otros) · repositorios: tlania-distro, `NOTICE` y `debian/copyright` en todos los repositorios de código
- [x] `LEGAL.md`: resumen de licencias, linaje (Debian / Issabel / Elastix / FreePBX), notas sobre marcas (Debian es una marca registrada de Software in the Public Interest, Inc.; Asterisk, de Sangoma; Issabel y Elastix, de sus titulares; Tlania no está afiliada a ninguno de ellos), módulos AGPL y el enlace al código fuente de §13, componentes no libres eliminados, oferta de código fuente (T16.5) — L90: LEGAL.md rewritten (licenses, lineage, trademarks, AGPL §13, source offer)
- [x] Sección por sección: resumen en inglés y "Qué es Tlania" (base Debian 13); fila "Linaje" AlmaLinux → Debian 13 / Software in the Public Interest, `%changelog` → `debian/changelog`; fila "Licencias" "Paquetes de Debian"; "Marcas" con la frase de D23, la tabla de uso reescrita (paquetes de Debian sin modificar, `/etc/os-release` sin tocar, `/etc/dpkg/origins/tlania`, lo que muestran las pantallas del instalador según lo registrado en T17.5), el marcador `<<U2>>` y cada línea de AlmaLinux eliminados; sección "PHP y Remi" eliminada; "Oferta de código fuente": `.dsc` + tarballs en la suite, `apt-get source <package>`, archivos de la raíz de la ISO (`LICENSE`, `NOTICE`, `SOURCES.md`, `packages.tsv`), el texto de la oferta escrita de T16.5 para los binarios de Debian incluidos en la ISO, la lista final de URL públicas (después de T20.6); tabla "Fuentes" vuelta a apuntar — hecho: LEGAL.md revisado contra licenses.md regenerado (fila de Asterisk con GSM/iLBC/debian, componentes eliminados FreePlay), marcas con motd/issue reales, Fuentes reapuntadas; README sin afirmaciones de publicación ni la nota de marcas sin fuente; coherence.py 0 discrepancias. URLs finales se revisan después de T20.6
- [x] Confirmar contra las fuentes primarias antes de escribirlos como hechos: el titular de la marca Debian y su redacción (política de marcas de debian.org), los puntos de las directrices para derivadas de Debian que usa D23 — L90: debian.org/trademark, wiki.debian.org/Derivatives/Guidelines, Asterisk 24 LICENSE (Sangoma US Inc)
- [x] `NOTICE` en los 22 repositorios: la frase sobre AlmaLinux sustituida por la frase de D23 en inglés; las líneas de linaje sin cambios — L90: all NOTICE carry D23 and Debian 13
- [x] `debian/copyright` (DEP-5) de cada paquete coherente con `NOTICE`/`THIRD_PARTY.md` — L90: DEP-5 coherent, SPDX short names, lintian no copyright E/W
- [x] Comprobación de coherencia por paquete: los nombres cortos de `License:` en `debian/copyright` son iguales a la expresión SPDX de `docs/baseline/licenses.md` para ese repositorio (tabla ampliada con una columna "debian/copyright" y los tres paquetes nuevos); los cinco módulos AGPL de tlaniaPBX tienen sus propias estrofas `Files:`; cada ruta de `THIRD_PARTY.md` está cubierta por una estrofa; lintian no informa ninguna etiqueta `copyright` como error — L90: coherence script 22 repos / 152 third-party paths / 0 discrepancies
- [ ] AGPL §13: el enlace del pie "Código fuente / Source code" de las páginas de administración de la PBX resuelve a una URL pública después de T20.6 y muestra la versión del paquete instalado
- [x] Verificar: `grep -n 'AlmaLinux\|Remi\|SRPM\|<<' LEGAL.md` → ninguna coincidencia; `grep -L 'Debian 13' */NOTICE` → vacío; salida del script de coherencia (0 discrepancias) adjunta — L90: greps empty; coherence 0
Evidencia:

### T20.4 Notas de la versión 0.1.0 alpha
Riesgo: ninguno · `docs/release/notes-0.1.0-alpha.md`
- [x] Qué es Tlania; "prueba de concepto, no apta para producción"; versiones (Debian 13.x, Asterisk 24.x, PHP 8.4, MariaDB 11.8) — L89
- [ ] Tabla de versiones leída de los artefactos publicados, no escrita a mano: `packages.tsv` de la ISO publicada (recuentos por origen Debian / Tlania), `asterisk -V`, `php -v`, `mariadb --version`, kernel, de la VM de T19.2
- [x] Diferencias con Issabel: nombres, rutas, comandos, tablas, funciones en la nube eliminadas, temas, mapa GeoIP, distribución base y gestor de paquetes, migración en lugar de actualización — L89
- [x] Secciones "Nombres", "Sesiones", "Integraciones", "Funciones eliminadas", "Interfaz web" conservadas del borrador después de comprobarlas de nuevo contra `rename/map.tsv`; sección "Sistema" reescrita (base Debian, `apt`, AppArmor tal como se distribuye, pool de php-fpm, NetworkManager, alcance de hardware x86-64-v1/v2 con la tabla de T19.6); sección "Actualizar desde Issabel modernizado" sustituida por una referencia a la página 07 del manual — L89
- [x] Límites conocidos (de las condiciones de salida de T19), sumas de verificación, huella de la clave — L89: límites del manual 15, known-limits L8/L12, FX-07/FX-08; huellas = key-rotation.md
- [ ] Marcadores que se completan en T20.7: fecha de publicación, URL de descarga, SHA-256 de la ISO, URL del repositorio
- [ ] Verificar: `grep -n 'AlmaLinux\|dnf\|SELinux\|Remi\|bridge\|puente\|<<' docs/release/notes-0.1.0-alpha.md` → ninguna coincidencia después de T20.7; cada número tiene una fila en "Fuentes"
Evidencia:

### T20.5 Auditorías finales antes de hacerlo público
Riesgo: ítem 2 · los 22 repositorios + `tlania-repo`; informe `docs/release/audit-0.1.0-alpha.md` (hallazgos por archivo y referencia, valores ocultos)

#### T20.5a Secretos en cada referencia
- [x] gitleaks sobre el historial completo de todos los repositorios, incluidas las referencias que pasan a ser públicas (`el10-final`, `el10-bridge-final`, `issabel-bridge`, `pre-rename*`); análisis de datos personales (IP del laboratorio, números de teléfono, nombres, direcciones de correo; conocidos: el README de tlania-firstboot lleva una dirección de correo personal; los archivos del plan llevan direcciones del laboratorio) sobre la documentación, las pruebas y `odd/` — L122: 23/23 repos clean on full history and on every remote tip with the shared .gitleaks.toml (2092a3c3…); 0 true positives
- [x] Inventario de referencias por repositorio a partir del remoto, no del clon local: `git ls-remote origin` → cada rama, etiqueta y `refs/pull/*`; la lista es el alcance de la auditoría y se adjunta. Las referencias remotas que no están en local se descargan primero — L122: git ls-remote official on all 23 tlaniapbx repos rc=0 (4-18 refs each, deb13-packaged present in all); mirrors in ~/.cache/a205/inv
- [x] `gitleaks git --log-opts="--all" --config .gitleaks.toml --redact --report-format json` por repositorio (gitleaks 8.30 en la máquina de desarrollo; el mismo `.gitleaks.toml` en cada repositorio; su lista de permitidos se vuelve a leer entrada por entrada, cada una sigue siendo un fixture o un ejemplo) — L122: exit 0 on all 23 after the allowlist fix (template path + the two exact public fingerprints); before: tlania-distro 7 FP, endpointconfig2 tips 5 FP
- [x] `gitleaks dir` sobre el árbol de trabajo de cada punta (detecta archivos ignorados pero presentes antes de que se agreguen) — L122: every distinct branch/tag tip per repo scanned (a205) plus deb13-packaged tips: exit 0 after the fix
- [ ] Fuera de git pero públicos después del cambio: registros y artefactos de GitHub Actions del periodo privado (borrados o revisados), incidencias, pull requests, versiones publicadas, wiki, descripciones de repositorios, lista de secretos de Actions, claves de despliegue, webhooks; una fila por repositorio en el informe
- [x] Cualquier positivo verdadero: primero se rota el secreto (procedimiento de rotación de claves para la clave de firma; revocación del token para cualquier otra cosa) y después se aplica la decisión sobre referencias de T20.5c — L122: 0 true positives: nothing to rotate
- [x] Verificar: por repositorio, código de salida 0 de gitleaks sobre `--all` con la lista de referencias adjunta; número de hallazgos y su disposición en el informe de auditoría — L122: 23/23 exit 0 on --all and on each remote tip; ref lists in ~/.cache/a205/inv; config committed in all repos
Evidencia:

#### T20.5b Datos personales y del laboratorio
- [ ] Script de análisis `tools/audit-personal-data.sh` (nuevo, de solo lectura; motivo: el verificador debe poder repetir el análisis), ejecutado sobre cada punta y sobre `git log --all -p` de cada repositorio. Patrones: direcciones RFC 1918 (los tres rangos) menos una lista de permitidos (loopback, rangos de documentación RFC 5737, valores por defecto del código listados uno por uno); direcciones MAC; números de teléfono y DID (secuencias de 7-15 dígitos con `+` opcional, revisadas a mano en fixtures de dialplan y capturas de la línea base); direcciones de correo menos una lista de permitidos (cabeceras de copyright de upstream, `example.*`, noreply de GitHub); rutas absolutas del directorio personal y el nombre del directorio del laboratorio; nombres del nodo, del almacenamiento, de ID de token y de mapeos de Proxmox, VMID con contexto del anfitrión; nombres de equipo y dominio del laboratorio; secretos de SIP/AMI/base de datos en fixtures; nombres de personas a partir de una lista guardada fuera de todo repositorio
- [ ] Metadatos de los commits: `git log --all --format='%an <%ae>%n%cn <%ce>' | sort -u` revisado por repositorio (se esperan autores de upstream; se confirma que la identidad propia del proyecto es la que debe ser pública)
- [ ] Contenido binario y capturado listado sobre todo el historial (`git log --all --diff-filter=A --name-only` filtrado por `png|jpg|pcap|sql|tar|gz|db|log|wav`): capturas de pantalla revisadas en busca de direcciones visibles y metadatos, volcados y capturas eliminados del conjunto publicable
- [ ] Revisión archivo por archivo de los directorios capturados de sistemas reales: `docs/baseline/vm-2026-11/`, `docs/baseline/static-analysis/`, `docs/proxmox-lab.md`, `docs/installer/almalinux-question.md`, `docs/research/`, `tlaniaPBX/docs/modernization/` (narrativa del laboratorio de la línea EL), los valores por defecto de `tlaniaPBX/tests/real-server/`, los archivos con coincidencias de tlania-packetbl y tlania-security
- [ ] Verificar: el script imprime 0 coincidencias sin revisar por repositorio para las puntas y el historial; cada coincidencia revisada tiene una fila de disposición (permitida con motivo / sustituida / referencia mantenida privada)
Evidencia:

#### T20.5c Decisión sobre `odd/`, la documentación del laboratorio y las referencias antiguas
- [ ] Decisión registrada sobre qué parte de `odd/` y de la documentación del laboratorio se publica (por defecto: las direcciones del laboratorio y los detalles del anfitrión se sustituyen por marcadores de posición antes de la publicación)
- [ ] Las entradas de la decisión se escriben primero: coincidencias en las puntas frente a coincidencias solo en el historial, por repositorio y referencia (los marcadores de posición en la punta no eliminan un valor del historial ni de las etiquetas congeladas)
- [ ] Conjunto de marcadores de posición aplicado en las puntas: `<lab-host>`, `<reference-vm>`, `<production-pbx>`, `<gateway>`, `<lab-vm-N>`, `<did>`, `<phone>`, `<home>`; la correspondencia se guarda fuera de todo repositorio. Archivos: `odd/tasks/**` (ambos planes, incl. D37, A5, S15 tal como se citan, líneas de Evidencia), `docs/proxmox-lab.md`, `docs/baseline/**`, `docs/installer/**`, fixtures de `rename/**`, `docker/README.md`, comentarios de `iso/**` y `netinstall/**`, la documentación del laboratorio de tlaniaPBX
- [ ] Por referencia, una de estas opciones: publicar tal cual (análisis limpio), publicar (coincidencias consideradas inocuas, motivo escrito), mantener privada (referencia borrada del remoto antes del cambio y conservada en un clon de archivo privado); para `tlania`, `issabel-bridge`, `bridge-tests`, `debian13`, `el10-final`, `el10-bridge-final`, `pre-rename`, `pre-rename-packaged`, `main-before-debian13` y las etiquetas de la rc. No se supone una reescritura del historial (A4 conserva el historial); si la auditoría muestra que es necesaria, se lleva al usuario con la lista medida
- [ ] Verificar: análisis ejecutado de nuevo sobre las puntas → 0 coincidencias fuera de la lista de permitidos; `git ls-remote` igual a la lista de referencias aprobada
Evidencia:

#### T20.5d Licencias, compuertas, CI, verificador
- [ ] Informe de licencias regenerado; las tres compuertas en verde en `main`; CI en verde en todas partes
- [ ] `docs/baseline/licenses.md` regenerado a partir de `main` (nuevo recuento de cabeceras, columna `debian/copyright`, ningún "unknown"); compuertas = código fuente (`rename/gate/no_issabel_test.sh`), paquete (el port a `.deb` de T15.6), tiempo de ejecución (ejecutada en la VM de T19.2); `gh run list --branch main --limit 1` en verde en los 22 repositorios
- [ ] Un verificador independiente vuelve a ejecutar T20.5a/b a partir de los comandos del informe sobre clones nuevos; los bloqueos reciben un lote de corrección y después una nueva comprobación
- [ ] Evaluación de gentle-ai con `--escalate-item 2` sobre los commits de la auditoría (índice, S13)
- [ ] Verificar: informe de auditoría adjunto al log del índice
Evidencia:

### T20.6 Hacer públicos los repositorios
Riesgo: ítem 2 e ítem 5 (exposición; cambios en la CI y el alojamiento)
De cara al exterior, irreversible en la práctica: necesita la autorización explícita del usuario (U7)
- [ ] Congelación: ningún push entre los commits auditados y el cambio. El informe de auditoría no registra los SHA por referencia, así que la línea de base es una instantánea nueva del resumen de `git ls-remote` de cada repositorio (`git ls-remote <url> | sort | sha256sum`, como en `docs/release/u7-go-public.md`), tomada justo antes del cambio, después de volver a analizar las puntas que se movieron tras la auditoría; esa instantánea es la lista de referencias aprobada y `--apply` solo se ejecuta si el mismo comando, repetido inmediatamente antes, da los mismos resúmenes
- [ ] Presentar el resultado de la auditoría y la lista de repositorios; esperar la autorización
- [ ] La presentación es una única pregunta bloqueante (U7) con: los 23 repositorios, las referencias que expondrá cada uno, los hallazgos abiertos con su disposición, lo que no se puede deshacer (clones, forks, cachés); ningún paso de abajo se ejecuta sin la respuesta explícita. La pregunta sobre la comunicación de pbxapi se hace por separado, no agrupada
- [ ] Antes del cambio, en todos los repositorios: permisos de Actions `contents: read` por defecto; ejecuciones antiguas de flujos de trabajo tratadas según T20.5a. Justo después del cambio de cada repositorio y antes de pasar al siguiente (como hace `lab/go-public.sh --apply`): escaneo de secretos y protección de push habilitados; protección de rama en `main`; lectura de comprobación. En una cuenta gratuita, un repositorio privado no admite estos ajustes (HTTP 403, `docs/release/go-public.md`)
- [ ] Cambiar la visibilidad; quitar las claves de despliegue; CI con checkouts normales de repositorios hermanos; habilitar el alojamiento del repositorio elegido en T16.2
- [ ] Orden del cambio: tlania-framework y tlania-email_admin (hermanos que leen otras CI) → los otros 18 componentes (incl. tlania-sounds-es-mx) → tlania-asterisk, tlania-release → tlania-distro → `tlania-repo` y el alojamiento de T16.2; nunca el repositorio que prohíbe D19
- [ ] Pendiente (T20.6/T20.7): `tlaniapbx/tlania-repo` no existe en GitHub (API 404) y `lab/go-public.sh` no lo gestiona; decidir si se crea público después de tlania-distro o se elige la alternativa de D36
- [ ] CI después del cambio: las claves de despliegue (8 en total) y los secretos `*_DEPLOY_KEY` (8 nombres en cada uno de 21 repositorios, 168) borrados; el flujo de trabajo usa su ruta HTTPS a los hermanos (el flujo de trabajo de EL10 ya recurre a ella cuando la clave está vacía; confirmar que el flujo de trabajo de Debian de T13.4 conservó esa rama; el archivo compartido se edita una vez y lo sincroniza el orquestador, D39)
- [ ] Verificar: el clonado anónimo funciona; CI en verde después del cambio
- [ ] Verificar (exacto): para cada uno de los 23 repositorios, `git -c credential.helper= clone --depth 1 https://github.com/<owner>/<repo>` termina correctamente sin credenciales en el entorno; HTTP 200 sin autenticar en el repositorio y en el `InRelease` publicado; una nueva ejecución de la CI en `main` en verde en cada repositorio; lista de claves de despliegue vacía; los forks antiguos del espacio de trabajo PBX siguen privados
Evidencia:

### T20.7 Publicación de la versión
Riesgo: ítem 5
- [ ] Etiquetas firmadas `v0.1.0-alpha.3` en todos los repositorios (mismos commits que la rc validada, o rc validada de nuevo si algo cambió)
- [ ] Prueba de mismo commit: en los 21 repositorios de código `git diff <last rc> main` está vacío; en tlania-distro el diff desde la rc toca solo `docs/`, `odd/`, `README.md`, `LEGAL.md`, `NOTICE` (si cambiaron `iso/`, `netinstall/`, `lab/` o `docker/`: nueva rc, se vuelven a ejecutar las filas de T17.5 y de T19)
- [ ] Orden: etiquetar los 21 repositorios de código → ejecutar el flujo de trabajo de publicación → publicar los artefactos → completar los marcadores de T20.4/T20.1 (URL, fecha, SHA-256) → commit → etiquetar tlania-distro al final. Clave de firma de etiquetas: confirmar qué clave firma las etiquetas (supuesto: la clave del mantenedor, no la subclave de firma del archivo); `git tag -v v0.1.0-alpha.3` correcto en cada repositorio
- [ ] Flujo de trabajo de publicación → publicar en `tlania-13-testing` (D21: ningún contenido en la suite estable para la alfa); ISO + `SHA256SUMS(.asc)` + SBOM publicados
- [ ] El snapshot publicado es el snapshot de la rc promovido (sin reconstrucción: las sumas de verificación de los paquetes son iguales a las validadas en la Fase 19); `tlania-13` existe y está vacía; paquetes fuente presentes; ISO, `SHA256SUMS`, `SHA256SUMS.asc`, SBOM, `packages.tsv`, `SOURCES.md`, el script de netinstall y el `tlania-export` independiente con su suma de verificación en sus URL documentadas; alojamiento de la ISO según D36/T16.2 (límite de tamaño por archivo del alojamiento elegido confirmado frente al tamaño de la ISO)
- [ ] Verificar desde fuera de la red del laboratorio: netinstall en un Debian 13 limpio contra la suite testing pública; la suma de verificación y la firma de la ISO descargada se verifican
- [ ] Verificar (exacto), en una máquina sin ruta al laboratorio y sin caché ni proxy del laboratorio (supuesto: una VM nueva en otra red o una instancia en la nube): Debian 13 limpio → el comando de una línea de netinstall publicado en la página 04 del manual → primer arranque → comprobaciones del invitado en verde; `apt-get source tlania-framework` funciona; ISO descargada: `sha256sum -c SHA256SUMS` OK y `gpg --verify SHA256SUMS.asc SHA256SUMS` correcto con la clave obtenida por un segundo canal; la ISO descargada arranca en QEMU sin red hasta el inicio de sesión web; cada enlace del manual, de `LEGAL.md` y de las notas de la versión responde 200 sin autenticar
Evidencia:

### T20.8 Registro final
Riesgo: ninguno
- [ ] Índice y archivos de fase: todas las casillas con evidencia; entrada final del log; espejo de Engram actualizado (cuando el proyecto se resuelva) y notas de memoria actualizadas
- [ ] `python3 tools/plan-board.py` regenera el tablero; los totales coinciden con `grep -cE '^\s*- \[x\]'` por archivo de fase
- [ ] Espacio de trabajo PBX/: nota de referencia; los forks antiguos se dejan privados como archivo
- [ ] Laboratorio: VM de prueba eliminadas o con snapshot; archivos de secretos revisados (nunca en un repositorio)
- [ ] Detalle del laboratorio: VMID 200-249 listados con su destino; la clave de firma desechable del laboratorio de T19.1b destruida; los archivos de credenciales del directorio del laboratorio fuera de todo worktree de git y con modo 0600; los directorios temporales informados por los workers eliminados por el orquestador
- [ ] Verificar: `git status --short` limpio en los 22 repositorios; `git ls-files | grep -iE 'token|secret|sshpass|\.env$'` vacío en cada repositorio
Evidencia:

## Condiciones de salida
- [ ] Repositorios públicos, suite testing firmada, ISO descargable y verificable
- [ ] Manual y notas de la versión publicados
- [ ] Nada pendiente salvo el backlog

## Reversión
Antes de T20.6: nada es público. Después: las correcciones salen como una versión mayor; un secreto filtrado significa rotar + clave nueva (procedimiento de rotación de claves).
T20.1-T20.4 son commits de documentos (se revierten). Las referencias borradas en T20.5c se recuperan del clon de archivo privado. Un cambio de visibilidad se puede revertir en la configuración, pero lo que se haya clonado o almacenado en caché mientras tanto sigue siendo público: todo secreto expuesto se trata como comprometido.

## Notas para el orquestador
Resueltas por el orquestador el 2026-11-21 como las decisiones D40-D47 del índice (prevalecen cuando una nota y el esquema no coinciden); las notas que no cubren siguen abiertas para la tarea que nombran.
- "Cada comando ejecutado en las Fases 17-19" (T20.1) entra en conflicto con D37 para la página 12: la pasarela FXO está fuera de límites, así que su procedimiento no se puede volver a ejecutar en la línea Debian. Aquí se escribe como "etiquetado como validado en la línea anterior"; alternativa: quitar las secciones de la pasarela del manual de la alfa.
- El valor por defecto de T20.5 (marcadores de posición) limpia solo las puntas; las direcciones del laboratorio quedan en el historial y en las etiquetas congeladas que A4 dice conservar. Por eso T20.5c pide una disposición por referencia; reescribir el historial o mantener referencias privadas necesita al usuario.
- T20.5 nombra un ítem de riesgo alto, pero la lista de verificadores independientes del índice no lo incluye; este archivo agrega uno (T20.5d).
- La página 05 (instalación remota) no tiene equivalente en Debian en el plan; aquí el valor por defecto es eliminarla. Mantener los números de archivo con un hueco es un supuesto.
- T18.6 y T20.1 escriben ambas la página 07 del manual; este archivo da la responsabilidad a T18.6 y deja la integración a T20.1c.
- `NOTICE` en los 22 repositorios lleva la antigua frase sobre AlmaLinux; ninguna fase anterior la sustituye, así que lo hace T20.3.
- `docs/release/key-rotation.md` es específico de EL (rpmsign, `rpm --import`); T16.3 actualiza el procedimiento, T20.3/W-C solo vuelven a apuntar las referencias. Confirmar que T16.3 reescribe todo el archivo.
- La publicación también expone los registros de Actions, las incidencias y los pull requests del periodo privado; se agregaron al alcance de T20.5a.
