# Auditoría previa a la publicación de 0.1.0-alpha.3 sobre el historial reescrito

Pasada de solo lectura sobre el historial reescrito el 2026-11-23 (verificado de forma independiente
a partir de un espejo remoto nuevo). Fecha: 2026-11-23. Alcance: los 23 repositorios de la cuenta
`tlaniapbx` (los 22 clones de componentes y tlania-distro), todas las ramas y etiquetas. Sustituye a
las tablas de repetición de `audit-0.1.0-alpha.md`, que describen el historial anterior a la
reescritura; el resultado de gitleaks de ese informe sigue siendo válido.

Este informe solo cuenta y clasifica. No aplica marcadores de posición, no borra ninguna referencia,
no reescribe nada y no cambia ningún ajuste de GitHub. Ningún valor aparece en claro: los hallazgos
se cuentan por categoría y por el identificador de valor que imprime `tools/audit-personal-data.sh`
(los primeros 10 dígitos hexadecimales del SHA-256 del valor); los valores del laboratorio se
nombran por su marcador de posición.

Las clases de hallazgo de este informe (P1-P3, D1, L1-L5, F1-F6) y las decisiones abiertas O1-O5 son
las claves propias del documento; `docs/release/u7-go-public.md` las usa.

## Resumen

- **P1 / P2 / P3 (teléfonos, correo institucional, usuario personal): 0** en todas las puntas, en
  `git log --all -p`, en los mensajes de commit y de etiqueta y en los metadatos de autor, committer
  y autor de etiqueta de los 23 repositorios. Los términos `<person-org>` y `<person-login>` no
  coinciden con nada en ninguna parte.
- **Identidad del proyecto:** una sola identidad, `<person> <taniapbx@gmail.com>`, se usa en cada
  commit y etiqueta que hizo el proyecto (1 de 42 identidades distintas; 41 son del origen). Su
  nombre es el nombre personal del propietario (término `<person>`). El mismo nombre está en
  `debian/changelog`, `debian/copyright`, `NOTICE`, `README.md`, `LEGAL.md` y `*.spec` de cada
  repositorio, y en 19 líneas de mensajes de commit. Es la identidad pública planeada (el UID de la
  clave y la regla de reescritura «el propietario solo como identidad del proyecto»), pero nadie la ha
  confirmado por escrito: decisión **O1**.
- **Datos del laboratorio que siguen ahí:** tlania-distro (las 5 referencias), tlaniaPBX (las 10) y
  tlania-security (solo las referencias EL) tienen en las puntas direcciones del laboratorio, nombres
  de host, el directorio del laboratorio, rutas personales y VMID. Están en el historial de toda
  referencia que los contiene, más una dirección del laboratorio en un mensaje de commit de
  tlania-distro. Son la entrada de la decisión sobre marcadores de posición (**O2/O3**). No se aplicó
  nada.
- **Binarios capturados:** ningún pcap, registro, tar ni volcado de una máquina real. Las imágenes que
  agregó el proyecto no llevan fragmentos de metadatos ni coincidencias de términos. Los 4 WAV del
  proyecto son datos de prueba sintéticos (512-4096 bytes). Todo lo demás son recursos del origen que
  ya son públicos.
- **Lado de GitHub:** siguen almacenadas 378 ejecuciones de Actions y 335 artefactos, la mayoría
  anteriores a la reescritura. Los artefactos incluyen `.deb` cuyo changelog lleva la antigua
  dirección del mantenedor. Hay 8 claves de despliegue y 168 secretos de claves de despliegue (8
  nombres × 21 repositorios). Issues, pull requests, wikis, Pages, webhooks, entornos y bifurcaciones:
  0. Una publicación (tlania-sounds-es-mx `v1.0.0`, 9 activos, descripción limpia). Otro repositorio
  privado de la cuenta queda fuera del alcance: debe seguir privado (**O5**).
- **Sin revisar tras esta pasada: 0 clases.** Todo hallazgo cae en una de las filas de disposición de
  abajo. Elemento por elemento el script todavía los imprime, porque en una pasada de solo lectura no
  se agregó ninguna entrada a la lista de excepciones. Para que la casilla de verificación de la
  auditoría de datos personales imprima 0, primero hay que escribir las filas de la lista de
  excepciones de las disposiciones (**O4**).

## Método (repetible)

Se ejecuta desde la raíz del espacio de trabajo con los dos archivos de auditoría guardados fuera de
todo repositorio (`$AUDIT_DIR/audit-terms.txt`, 12 términos en las categorías LAB-DIR, LAB-HOST,
LAB-IP y PERSON, cada uno con su marcador de posición; `$AUDIT_DIR/audit-allow.txt`, 88 entradas de
excepción IP_PRIVATE).

1. Referencias: `git for-each-ref refs/heads refs/tags refs/remotes/official` por clon. Los clones se
   rehicieron a partir de los remotos reescritos; las cabezas locales son iguales a `official/*`. Las
   puntas se deduplicaron por árbol: de 3 a 7 árboles distintos por repositorio, 129 en total.
2. Puntas: `tools/audit-personal-data.sh --rev <repo>/.git <tree> --terms … --allow … --label <repo>`
   para cada árbol distinto.
3. Historial: `tools/audit-personal-data.sh --history <repo>/.git --terms … --allow … --label <repo>`
   (cada línea agregada de `git log --all -p`).
4. Mensajes de commit y de etiqueta: `git log --all --format='COMMIT %h%n%B'` y
   `git for-each-ref refs/tags --format='%(contents)'` escritos en un directorio temporal y
   escaneados con `--tree`. El modo de historial del script no lee mensajes, así que este paso agrega
   esa cobertura.
5. Sin la lista de excepciones: lo mismo que los pasos 2 y 3 para tlania-distro, tlaniaPBX,
   tlania-packetbl y tlania-security. Cuenta toda dirección RFC 1918 en los directorios revisados,
   también las de la lista de excepciones.
6. Origen: cada hallazgo del historial se atribuye al autor del commit que lo agregó (`taniapbx@` =
   proyecto, cualquier otro = origen). Un valor cuenta como «propio» cuando ningún commit del origen
   lo agregó.
7. Metadatos: `git log --all --format='%an <%ae>%n%cn <%ce>' | sort -u` y el autor de cada etiqueta
   anotada, comparados con los términos. Solo se conservan los conteos.
8. Binarios: `git log --all --diff-filter=A --name-only` filtrado por
   `png|jpg|jpeg|pcap|sql|tar|gz|tgz|db|sqlite|log|wav`, atribuido por autor. Cada blob de imagen de
   `git rev-list --all --objects` se revisa en busca de fragmentos de metadatos
   (`tEXt|iTXt|zTXt|eXIf|XMP`), rutas `/home/` y coincidencias de términos.
9. GitHub: `gh api` de solo lectura por repositorio: `repos/{r}` (visibilidad, wiki, pages,
   descripción), `actions/runs`, `actions/artifacts`, `issues?state=all`, `pulls?state=all`,
   `releases`, `keys`, `actions/secrets` (solo nombres), `hooks`, `environments`. Las descripciones y
   el cuerpo de la publicación se escanearon con `--tree`.

## Resultado por repositorio (valores distintos)

«Propios» = valor agregado solo por commits del proyecto; «del origen» = valor agregado por un commit
del origen, que el origen ya publicó. «Solo en historial» = está en el historial pero en ninguna
punta del repositorio.

| Repositorio | Referencias / árboles | Punta `main` | Todas las puntas | Propios | Del origen | Líneas de historial / distintos | Solo en historial (propios / del origen) |
|---|---|---|---|---|---|---|---|
| tlania-agenda | 12 / 6 | 9 | 10 | 1 | 9 | 35 / 11 | 1 (0 / 1) |
| tlania-asterisk | 7 / 3 | 2 | 3 | 3 | 0 | 18 / 3 | 0 |
| tlania-config_helpers | 10 / 5 | 3 | 3 | 3 | 0 | 20 / 3 | 0 |
| tlania-control-panel | 12 / 6 | 4 | 4 | 1 | 3 | 23 / 6 | 2 (0 / 2) |
| tlania-distro | 5 / 4 | 78 | 87 | 87 | 0 | 621 / 91 | 4 (4 / 0) |
| tlania-email_admin | 12 / 6 | 33 | 35 | 6 | 29 | 175 / 42 | 7 (0 / 7) |
| tlania-endpointconfig2 | 12 / 6 | 20 | 21 | 13 | 8 | 78 / 22 | 1 (0 / 1) |
| tlania-extras | 12 / 6 | 5 | 5 | 1 | 4 | 29 / 5 | 0 |
| tlania-firstboot | 12 / 6 | 1 | 1 | 1 | 0 | 19 / 1 | 0 |
| tlania-framework | 12 / 7 | 2519 | 2522 | 31 | 2491 | 14385 / 2526 | 4 (0 / 4) |
| tlania-geoip | 12 / 6 | 12 | 29 | 10 | 19 | 89 / 30 | 1 (0 / 1) |
| tlania-my_extension | 12 / 6 | 4 | 4 | 1 | 3 | 18 / 4 | 0 |
| tlania-packetbl | 12 / 6 | 10 | 10 | 1 | 9 | 25 / 10 | 0 |
| tlania-pbx | 12 / 6 | 43 | 43 | 1 | 42 | 175 / 53 | 10 (0 / 10) |
| tlaniaPBX | 10 / 5 | 186 | 192 | 54 | 138 | 1843 / 257 | 65 (0 / 65) |
| tlania-portknock | 10 / 5 | 1 | 1 | 1 | 0 | 13 / 1 | 0 |
| tlania-prosody-auth | 10 / 5 | 3 | 3 | 3 | 0 | 20 / 3 | 0 |
| tlania-release | 7 / 4 | 3 | 3 | 3 | 0 | 17 / 3 | 0 |
| tlania-reports | 12 / 6 | 47 | 47 | 9 | 38 | 144 / 56 | 9 (0 / 9) |
| tlania-security | 12 / 6 | 24 | 26 | 15 | 11 | 157 / 34 | 8 (0 / 8) |
| tlania-sounds-es-mx | 4 / 3 | 1 | 1 | 1 | 0 | 9 / 1 | 0 |
| tlania-storage | 12 / 6 | 3 | 3 | 1 | 2 | 17 / 3 | 0 |
| tlania-system | 12 / 6 | 42 | 43 | 22 | 21 | 286 / 50 | 7 (0 / 7) |

Los valores «propios» son el nombre `<person>` (de 1 a 3 grafías por repositorio, D1) en 13
repositorios, más:

| Repositorio | Valores propios distintos del nombre (todas las puntas) |
|---|---|
| tlania-distro | LAB-IP 8, LAB-HOST 6, PVE 3, LAB-DIR 1, HOME 1, PHONE 54, EMAIL 6, CRED 3, MAC 2 |
| tlaniaPBX | LAB-IP 5, HOME 2, PHONE 33, EMAIL 8, CRED 3, MAC 2 |
| tlania-security | LAB-IP 1 (solo referencias EL), PHONE 10, EMAIL 3 |
| tlania-framework | PHONE 16, EMAIL 12, CRED 1, MAC 1 |
| tlania-endpointconfig2 | CRED 7, MAC 4, EMAIL 1 |
| tlania-system | PHONE 9, MAC 7, EMAIL 5 |
| tlania-geoip | PHONE 9 |
| tlania-reports | PHONE 8 |
| tlania-email_admin | EMAIL 4, PHONE 1 |
| tlania-asterisk | EMAIL 1 |
| tlania-config_helpers, tlania-prosody-auth, tlania-release | PHONE 2 cada uno |

Los 4 valores propios solo en el historial están todos en tlania-distro: una URL de CI con una
variable de token (`.github/workflows/release.yml`), dos direcciones de prueba de formularios
(`docker/tests/gui_functional_a.sh`) y un conteo de pruebas en `docs/manual/14-actualizaciones.md`.
Clases F2 y F4: permitidos.

Mensajes de commit y de etiqueta (todos los repositorios): PERSON 19 líneas (D1), LAB-IP 1 (O3),
EMAIL 2 (una dirección de prueba al estilo del origen en un mensaje de tlaniaPBX, F4), PHONE 6 fuera
de los encabezados de hash corto (números de error, conteos de pruebas, DID de datos de prueba:
F1/F2).

## Valores con forma de teléfono: revisión a mano

Cada valor PHONE propio se buscó en su blob y se clasificó sin imprimirlo:

| Repositorio | Patrón / dato de prueba | Contexto que no es teléfono | Leídos a mano |
|---|---|---|---|
| tlania-distro | 2 | 8 | 44: ID de ejecuciones de GitHub, SHA cortos de commits, tamaños en bytes y PID en líneas de evidencia de los documentos de seguimiento (`odd/**`) y en `docs/baseline/vm-2026-11/logrotate.txt`, un número de error de Launchpad, un umbral de tamaño de disco. Ninguno es un teléfono. |
| tlaniaPBX | 12 | 15 | 6: un dato de prueba de identificador de llamada con formato argentino construido con los pares de dígitos 11-22-33-44, el DID `00…` de la batería SIPp, un dato de prueba de lista negra, números de documentación de PEAR, un ID noreply de GitHub, SHA de commits en `CHANGELOG.md`. Ninguno es real. |
| tlania-framework | 12 | 2 | 2: entradas de tablas de fuentes de TCPDF |
| tlania-security | 2 | 1 | 7: ID de GeoNames en el dato de prueba CSV de GeoIP, límites de tamaño en ayudantes con privilegios |
| tlania-system | 4 | 0 | 5: límites de tamaño y de tiempo, límites de 2^32 en pruebas |
| tlania-geoip | 0 | 1 | 8: ID de GeoNames y números de red en `tests/update_test.sh` |
| tlania-email_admin | 0 | 0 | 1: el límite de cuota de 32 bits |
| tlania-reports, config_helpers, prosody-auth, release | 13 | 0 | 1: un cálculo de tamaño de PNG |

Resultado: 0 números de teléfono reales y 0 DID de una línea real. Con esto se cierra P1 por lectura.

## Disposiciones

| # | Clase | Dónde | Disposición |
|---|---|---|---|
| D1 | `<person>` (el nombre del propietario) como mantenedor, titular de copyright e identidad de commit y de etiqueta | todos los repositorios: puntas, historial, metadatos, 19 líneas de mensajes | **O1**: público si el propietario lo confirma como identidad del proyecto; si no, otra reescritura (el nombre no se puede eliminar con marcadores de posición) |
| L1 | Direcciones del laboratorio: `<production-pbx>`, `<gateway>`, `<phone>`, `<reference-vm>`, `<lab-vm-N>`, `<lab-host>` | tlania-distro (8 distintas), tlaniaPBX (5), tlania-security (1, referencias EL) | **O2**: marcadores de posición en las puntas activas (el valor por defecto); las referencias congeladas los conservan salvo que sigan privadas |
| L2 | Anfitrión del laboratorio: nombres, la forma del ID de token de la API, rutas de nodos y VMID (PVE) | tlania-distro `docs/proxmox-lab.md`, `lab/**`, `lab/tests/**`, los documentos de seguimiento `odd/**`, `docs/debian/spikes/**`, `tests/deb/lxc-seam.sh` | **O2**: `<lab-host>` en las puntas activas. Los VMID 200-249 son inofensivos por sí solos |
| L3 | Nombre del directorio del laboratorio y rutas `/home/<user>` (1 valor distinto cada uno) | scripts y documentos de tlania-distro en todos los grupos; tlaniaPBX `docs/modernization/README.md`, `TEST_RESULTS.md` | **O2**: `<home>` en los documentos; `$HOME` o una variable en los scripts |
| L4 | MAC de capturas: el ID de entidad de Asterisk de la VM de referencia, la MAC del teléfono del laboratorio | tlania-distro `docs/baseline/vm-2026-11/`; tlaniaPBX `docs/modernization/install-el10/12-pruebas-modulos.md` | **O2**: marcador de posición |
| L5 | Dirección del laboratorio en un mensaje de commit (`<lab-host>`, commit «docs: integrate the Proxmox test lab into the plan») | historial de tlania-distro, alcanzable desde `main`, `deb13-packaged`, `el10-final` | **O3**: no se puede cambiar sin otra reescritura; aceptarla como dirección privada, o reescribir |
| F1 | Teléfonos, DID, MAC y direcciones de prueba de datos de prueba (555, 00…, MAC administradas localmente o `00:…`, `192.168.1.x`/`10.x` en pruebas) | framework, tlaniaPBX, system, security, reports, geoip, endpointconfig2, config_helpers, prosody-auth, release | Permitido (dato de prueba) |
| F2 | Números que no son teléfonos: ID de ejecuciones, SHA, tamaños, PID, iteraciones, ID de GeoNames, campos `o=` de SDP, tablas de fuentes | sobre todo los documentos de seguimiento `odd/**` y `docs/**` de tlania-distro; tlania-framework | Permitido (falso positivo del patrón) |
| F3 | Credenciales literales en datos de prueba: el secreto AMI de la pila de pruebas docker (ligado a 127.0.0.1), contraseñas de las baterías SIPp/web, valores por defecto del origen en `ami.py`/`Cisco.py` de endpointconfig2, un secreto de prueba en `deb_root_safety_test.sh`, un comentario en `tlaniaPBX.spec` | tlania-distro `docker/**`, tlaniaPBX `tests/**`, endpointconfig2, framework | Permitido (solo pruebas; gitleaks limpio) |
| F4 | Direcciones de correo de terceros: autores de bibliotecas (Smarty, TCPDF, PEAR, pjproject, liteuploader, autores de parches de dahdi), direcciones de prueba | framework, tlaniaPBX, endpointconfig2, asterisk, email_admin, system, security, distro | Permitido (ya públicas / ficticias) |
| F5 | Valores del origen (ya publicados por IssabelFoundation y otros): 2 491 en tlania-framework, sobre todo los datos de ejemplo de gráficas de 2017 en `framework/setup/db/install/samples/1_schema.sql` | 18 repositorios | Permitido |
| F6 | Direcciones RFC 1918 de la lista de excepciones (valores por defecto del código, rangos de documentación, subredes de docker) | sin la lista de excepciones: tlania-distro `docker/` 10-11, `rename/` 9, `netinstall/` 1, `odd/` 1, `lab/` 1, `docs/installer/` 1 (referencias EL); tlaniaPBX 27; security 14-15; packetbl 8 | Permitido (revisadas en la lista de excepciones) |

## Metadatos de commits

| Clase de identidad | Identidades distintas | Disposición |
|---|---|---|
| Identidad del proyecto `<person> <taniapbx@gmail.com>` | 1 (en los 23 repositorios: autor, committer y autor de etiqueta de las 162 etiquetas anotadas; 2 020 commits del proyecto de 5 276) | D1 / **O1** |
| Autores del origen (IssabelFoundation y colaboradores, incluidas identidades de fusión web de GitHub, 272 campos noreply) | 41 | Permitido: publicado en el origen |
| Dirección institucional del propietario, usuario personal del propietario | 0 | P2/P3 cerrados |

Identidades distintas por repositorio (proyecto + origen): agenda 1+2, asterisk 1+0, config_helpers
1+3, control-panel 1+2, distro 1+0, email_admin 1+5, endpointconfig2 1+7, extras 1+2, firstboot 1+6,
framework 1+16, geoip 1+4, my_extension 1+4, packetbl 1+4, pbx 1+13, tlaniaPBX 1+16, portknock 1+2,
prosody-auth 1+1, release 1+0, reports 1+11, security 1+9, sounds-es-mx 1+0, storage 1+1, system 1+18.

## Binarios y contenido capturado

| Clase | Archivos agregados en todo el historial | Agregados por el proyecto | Disposición |
|---|---|---|---|
| png / jpg | 2 295 rutas | `docs/images/icons/` de tlania-distro y tlaniaPBX (12 cada uno), `src/branding/` de tlania-release (13), temas `tania*` de tlania-framework (unas 650 copias renombradas de imágenes del origen) | Permitido: arte propio sin fragmentos de metadatos; muchas imágenes del origen llevan fragmentos de metadatos (tEXt, iTXt, XMP), con 0 coincidencias de términos y 0 de `/home` en cualquier blob de imagen |
| sql | 143 | migraciones de framework (7) y datos de prueba (4), `tests/fixtures/issabel5/` de system (2), actualizaciones de esquema (endpointconfig2 2, security 2) | Permitido: texto, escaneado por el script sin hallazgos propios del laboratorio |
| wav | 42 | `tests/fixtures/export/**` de framework (4, 512-4096 bytes, sintéticos) | Permitido |
| db | 3 (del origen: `virtual.db`, `Thumbs.db`, `upgradefromfpbx.db`) | 0 | Permitido (del origen) |
| gz / tar | 1 (archivo PDO del origen en tlaniaPBX) | 0 | Permitido (del origen) |
| pcap / log / sqlite | 0 | 0 | ninguno |

Capturas de pantalla: el proyecto no agregó ninguna, así que no hubo nada que revisar visualmente.

## Revisión archivo por archivo de los directorios capturados (entrada de la decisión sobre marcadores de posición)

Valores distintos por referencia. `IP` = RFC 1918 sin la lista de excepciones (F6, todos permitidos);
`LAB-IP` = términos de direcciones del laboratorio; `HOST` = nombres de host del laboratorio; `PVE` =
ID de token, rutas de nodo y VMID; `HOME`/`LAB-DIR` = ruta personal y directorio del laboratorio;
`PHONE` = valores con forma de teléfono tras las reglas de excepción integradas (todos F1/F2 según la
revisión a mano); `MAC` = MAC tras las reglas de excepción integradas.

### tlania-distro

| Grupo | Referencia | IP | LAB-IP | HOST | PVE | HOME | LAB-DIR | PHONE | MAC |
|---|---|---|---|---|---|---|---|---|---|
| `docs/baseline/vm-2026-11/` | `main`, `deb13-packaged` | 0 | 2 | 0 | 0 | 1 | 1 | 5 | 1 |
| | `el10-final`, `bridge-tests`, `el10-bridge-final` | 0 | 3 | 0 | 0 | 1 | 1 | 5 | 1 |
| `docs/baseline/static-analysis/` | las 5 referencias | 0 | 0 | 0 | 0 | 1 | 1 | 1 | 0 |
| `docs/proxmox-lab.md` | `main`, `deb13-packaged` | 0 | 3 | 4 | 1 | 1 | 1 | 0 | 0 |
| | `el10-final` | 0 | 4 | 4 | 1 | 1 | 1 | 0 | 0 |
| `docs/installer/` (`almalinux-question.md`, eliminado de `main`, solo aparece en las referencias EL) | `main` | 0 | 0 | 0 | 0 | 0 | 1 | 0 | 0 |
| | `deb13-packaged`, referencias EL | 1 | 0 | 0 | 0 | 1 | 1 | 3 | 0 |
| `docs/research/` | las 5 referencias | 0 | 0 | 0 | 0 | 0 | 0 | 1 | 0 |
| `docs/debian/` (spikes) | `main`, `deb13-packaged` | 0 | 1 | 1 | 0 | 1 | 1 | 0 | 0 |
| `docs/lab/` | `main` | 0 | 0 | 0 | 0 | 0 | 1 | 0 | 0 |
| `lab/` | `main` | 1 | 3 | 3 | 3 | 1 | 1 | 0 | 0 |
| | `deb13-packaged` | 0 | 3 | 2 | 0 | 1 | 1 | 1 | 0 |
| `odd/` | `main` | 1 | 6 | 1 | 1 | 1 | 1 | 38 | 0 |
| | `deb13-packaged` | 1 | 6 | 1 | 1 | 1 | 1 | 37 | 0 |
| | `el10-final` | 1 | 7 | 1 | 1 | 1 | 1 | 9 | 0 |
| | `bridge-tests`, `el10-bridge-final` | 1 | 6 | 0 | 0 | 1 | 1 | 9 | 0 |
| `docker/` | `main` | 10 | 0 | 0 | 0 | 0 | 0 | 1 | 1 |
| `iso/` | `main` | 0 | 0 | 0 | 0 | 0 | 1 | 0 | 0 |
| | otras referencias | 0 | 0 | 0 | 0 | 1 | 1 | 1-2 | 0 |
| `netinstall/` | las 5 referencias | 1 | 0 | 0 | 0 | 0-1 | 1 | 0 | 0 |
| `rename/` | `main`, `deb13-packaged` | 9 | 2 | 0 | 0 | 1 | 1 | 1 | 0 |
| | referencias EL | 9 | 3 | 0 | 0 | 1 | 1 | 1 | 0 |
| `tests/` | `main` | 0 | 0 | 2 | 0 | 0 | 1 | 2 | 0 |
| otros (`docs/debian13-asterisk23-proposal.md`, `LEGAL.md`, …) | `main` | 0 | 1 | 1 | 0 | 1 | 1 | 1 | 0 |

Solo en historial en estos grupos: 0 valores del laboratorio (solo el conteo F2 de `docs/manual/`).
Por referencia, todos los archivos: `main` LAB-IP 7, LAB-HOST 5, PVE 3, LAB-DIR 1, HOME 1;
`deb13-packaged` 7/4/1/1/1; `el10-final` 8/4/1/1/1; `bridge-tests` y `el10-bridge-final` 7/0/0/1/1.

### tlaniaPBX

| Grupo | Referencia | IP | LAB-IP | HOME | PHONE | MAC |
|---|---|---|---|---|---|---|
| `docs/modernization/` | `main`, `debian13`, `deb13-packaged`, `deb13-ported` | 5 | 4 | 1 | 10 | 1 |
| | `tlania`, `el10-final`, `main-before-debian13`, `main-before-rename`, `pre-rename`, `pre-rename-packaged` | 5 | 5 | 1 | 10 | 1 |
| `tests/real-server/` | referencias Debian | 0 | 0 | 0 | 7 | 1 |
| | referencias EL | 0 | 1 (`<reference-vm>` en `webrtc/run.sh`, `test.js`) | 0 | 7 | 1 |
| `tests/sipp/` | las 10 referencias | 7 | 0 | 0 | 7 | 0 |
| otros (`framework/tests/pjsip_trunk_auth_none_test.php` tiene `<gateway>`; parches de dahdi) | las 10 referencias | 15 | 1 | 1 | 48 | 0 |

Solo en historial: 0 valores del laboratorio. Los 5 valores IP, 1 HOME y 19 PHONE son del origen
(`fw_fop`, el ejemplo oauth de `superfecta`, `install_amp`, un `tts.po`).

### tlania-packetbl y tlania-security

| Repositorio | Referencia | IP | LAB-IP | PHONE |
|---|---|---|---|---|
| tlania-packetbl | las 12 referencias | 8 (lista de excepciones) | 0 | 0 |
| tlania-security | `main`, `debian13`, `deb13-packaged`, `deb13-ported` | 15 (lista de excepciones) | 0 | 11 |
| tlania-security | `tlania`, `el10-final`, `main-before-debian13`, `issabel-bridge`, `el10-bridge-final`, `main-before-rename`, `pre-rename`, `pre-rename-packaged` | 14 | 1 (`<reference-vm>`, `tests/fw_nft_test.php`) | 10-11 |

Solo en historial: 7 valores IP de un commit del origen (`modules/sec_fb_banned/index.php`).

### Disposición propuesta por referencia (para la decisión del usuario; no aplicada)

| Repositorio | Referencia | Punta | Propuesta |
|---|---|---|---|
| tlania-distro | `main` | D1, L1 7, L2 5 + 3 PVE, L3, L4; L5 en el historial | marcadores de posición en la punta; L5 según O3 |
| tlania-distro | `deb13-packaged` | D1, L1 7, L2 4 + 1 PVE, L3, L4 | etiqueta congelada: publicar con un motivo escrito, o mantener privada |
| tlania-distro | `el10-final`, `bridge-tests`, `el10-bridge-final` | D1, L1 7-8, L2 0-4, L3, L4 | línea EL congelada: mantener privada, o publicar con un motivo |
| tlaniaPBX | `main`, `debian13` | D1, L1 4, L3, L4 | marcadores de posición en ambas puntas |
| tlaniaPBX | `deb13-packaged`, `deb13-ported` y las referencias EL | D1, L1 4-5, L3, L4 | publicar con un motivo (solo direcciones privadas RFC 1918) o mantener privadas las etiquetas |
| tlania-security | referencias EL (8) | D1, L1 1 (valor de prueba) | publicar con un motivo; las referencias Debian ya están limpias |
| los otros 20 repositorios | todas las referencias | solo D1 y clases F | publicar tal cual, una vez respondida O1 |

## Lado de GitHub (fuera de git)

Los 23 repositorios son privados. Ninguno tiene página de inicio, wiki, sitio Pages, webhook, entorno
ni bifurcación. Cada uno tiene la pestaña de issues habilitada con 0 issues y 0 pull requests (abiertos
o cerrados). Las 23 descripciones (de 46 a 72 caracteres) se escanearon limpias.

| Repositorio | Ejecuciones | Artefactos | Publicaciones | Claves de despliegue | Secretos de Actions |
|---|---|---|---|---|---|
| tlania-agenda | 14 | 13 | 0 | 1 | 8 |
| tlania-asterisk | 14 | 11 | 0 | 0 | 8 |
| tlania-config_helpers | 16 | 16 | 0 | 1 | 8 |
| tlania-control-panel | 15 | 14 | 0 | 0 | 8 |
| tlania-distro | 15 | 0 | 0 | 0 | 0 |
| tlania-email_admin | 24 | 20 | 0 | 1 | 8 |
| tlania-endpointconfig2 | 15 | 15 | 0 | 0 | 8 |
| tlania-extras | 14 | 13 | 0 | 0 | 8 |
| tlania-firstboot | 16 | 15 | 0 | 0 | 8 |
| tlania-framework | 29 | 22 | 0 | 1 | 8 |
| tlania-geoip | 14 | 14 | 0 | 0 | 8 |
| tlania-my_extension | 14 | 13 | 0 | 0 | 8 |
| tlania-packetbl | 14 | 14 | 0 | 0 | 8 |
| tlania-pbx | 16 | 15 | 0 | 1 | 8 |
| tlaniaPBX | 27 | 26 | 0 | 1 | 8 |
| tlania-portknock | 14 | 14 | 0 | 0 | 8 |
| tlania-prosody-auth | 14 | 13 | 0 | 0 | 8 |
| tlania-release | 11 | 11 | 0 | 0 | 8 |
| tlania-reports | 14 | 13 | 0 | 1 | 8 |
| tlania-security | 16 | 16 | 0 | 0 | 8 |
| tlania-sounds-es-mx | 14 | 13 | 1 (`v1.0.0`, 9 activos) | 0 | 0 |
| tlania-storage | 14 | 13 | 0 | 0 | 8 |
| tlania-system | 24 | 21 | 0 | 1 | 8 |
| **Total** | **378** | **335** | **1** | **8** | **168** |

Los nombres de los secretos son los mismos 8 en todas partes:
`TLANIA_{AGENDA,CONFIG_HELPERS,EMAIL_ADMIN,FRAMEWORK,PBX,REPORTS,SYSTEM,TLANIAPBX}_DEPLOY_KEY`. No hay
secretos de firma ni de token a nivel de repositorio.

### Actualización del 2026-11-29 (contadores de solo lectura por la API, mismos campos)

Solo contadores; no se abrió ningún registro, artefacto ni cuerpo de publicación. Los 23 repositorios
siguen privados, con la wiki y Pages deshabilitados, sin página de inicio, sin bifurcaciones y sin
webhooks. La pestaña de issues sigue con 0 issues y 0 pull requests.

| Repositorio | Ejecuciones | Artefactos | Publicaciones | Claves de despliegue | Secretos de Actions | Issues y PR | Webhooks |
|---|---|---|---|---|---|---|---|
| tlania-agenda | 18 | 3 | 0 | 1 | 8 | 0 | 0 |
| tlania-asterisk | 16 | 2 | 0 | 0 | 8 | 0 | 0 |
| tlania-config_helpers | 18 | 3 | 0 | 1 | 8 | 0 | 0 |
| tlania-control-panel | 19 | 3 | 0 | 0 | 8 | 0 | 0 |
| tlania-distro | 158 | 0 | 0 | 0 | 0 | 0 | 0 |
| tlania-email_admin | 40 | 3 | 0 | 1 | 8 | 0 | 0 |
| tlania-endpointconfig2 | 21 | 3 | 0 | 0 | 8 | 0 | 0 |
| tlania-extras | 18 | 3 | 0 | 0 | 8 | 0 | 0 |
| tlania-firstboot | 28 | 3 | 0 | 0 | 8 | 0 | 0 |
| tlania-framework | 47 | 2 | 0 | 1 | 8 | 0 | 0 |
| tlania-geoip | 16 | 3 | 0 | 0 | 8 | 0 | 0 |
| tlania-my_extension | 18 | 3 | 0 | 0 | 8 | 0 | 0 |
| tlania-packetbl | 16 | 3 | 0 | 0 | 8 | 0 | 0 |
| tlania-pbx | 24 | 3 | 0 | 1 | 8 | 0 | 0 |
| tlania-portknock | 16 | 3 | 0 | 0 | 8 | 0 | 0 |
| tlania-prosody-auth | 18 | 3 | 0 | 0 | 8 | 0 | 0 |
| tlania-release | 17 | 2 | 0 | 0 | 8 | 0 | 0 |
| tlania-reports | 18 | 3 | 0 | 1 | 8 | 0 | 0 |
| tlania-security | 24 | 3 | 0 | 0 | 8 | 0 | 0 |
| tlania-sounds-es-mx | 16 | 2 | 1 | 0 | 0 | 0 | 0 |
| tlania-storage | 18 | 3 | 0 | 0 | 8 | 0 | 0 |
| tlania-system | 41 | 3 | 0 | 1 | 8 | 0 | 0 |
| tlaniaPBX | 70 | 3 | 0 | 1 | 8 | 0 | 0 |
| **Total** | **695** | **62** | **1** | **8** | **168** | **0** | **0** |

Diferencias con la tabla del 2026-11-23 de arriba:

- **Ejecuciones 378 → 695.** Ejecuciones nuevas después del trabajo de las candidatas rc1 y rc2.
  Muchas no arrancaron: GitHub rechaza los trabajos porque la cuenta no tiene minutos de Actions
  (anotación: «recent account payments have failed or your spending limit needs to be increased»).
  Cuentan como ejecuciones de todos modos y deben purgarse con el resto antes de hacer públicos los
  repositorios.
- **Artefactos 335 → 62.** Esta pasada no lo explica. Es coherente con una purga parcial anterior o
  con la retención de artefactos, pero no se comprobó ninguna de las dos. No debe suponerse que los 62
  restantes estén limpios: no se abrieron.
- **Publicaciones, claves de despliegue y secretos no cambian:** 1 publicación (`tlania-sounds-es-mx`
  `v1.0.0`), 8 claves de despliegue y 168 secretos de Actions. Su disposición de abajo sigue vigente.

| Elemento | Disposición |
|---|---|
| Ejecuciones y artefactos de Actions | Borrarlos antes de hacer públicos los repositorios con `lab/go-public.sh purge-actions`. La mayoría son anteriores a la reescritura: sus registros y los artefactos `.deb` construidos llevan el historial anterior y la antigua dirección del mantenedor (P2). Se archivaron 280 ejecuciones y 250 artefactos; 98 ejecuciones y 85 artefactos llegaron después de ese archivo y deben archivarse o volver a listarse justo antes de la purga. |
| Claves de despliegue (8) y secretos `*_DEPLOY_KEY` (168) | Quitarlos al hacer públicos los repositorios (según el plan de `lab/go-public.sh`); solo se leyeron los nombres |
| Publicación tlania-sounds-es-mx `v1.0.0` | Descripción limpia. Los nombres de los activos no se abrieron en esta pasada: compruébelos antes del cambio |
| Pestaña de issues habilitada, 0 elementos | Nada que limpiar. Deshabilitarla o mantenerla es una decisión pública |
| Un repositorio privado más en la cuenta | Fuera del alcance. Debe seguir privado y no está en la lista de `lab/go-public.sh` (O5) |

## Decisiones abiertas

1. **O1** ¿Es `<person>` (el nombre personal del propietario) la identidad pública? Se usa en los
   metadatos de commit, de committer y de autor de etiqueta de los 23 repositorios, en
   `debian/changelog`, `debian/copyright`, `NOTICE`, `README.md`, `LEGAL.md`, `*.spec` y en 19
   mensajes de commit. Los marcadores de posición no pueden eliminarlo; solo otra reescritura.
2. **O2** Marcadores de posición en las puntas activas (`main` de tlania-distro; `main`/`debian13` de
   tlaniaPBX) para L1-L4, con el mapeo guardado fuera de todo repositorio. Para cada referencia
   congelada: publicar con un motivo o mantener privada (tabla de arriba).
3. **O3** La dirección `<lab-host>` en el cuerpo del commit 5ab2920 de tlania-distro (alcanzable desde
   `main`, `deb13-packaged`, `el10-final`): aceptarla (una dirección RFC 1918 del anfitrión del
   laboratorio) o reescribir otra vez.
4. **O4** Escribir las filas de la lista de excepciones para F1-F6 en `$AUDIT_DIR/audit-allow.txt`
   (fuera de todo repositorio), para que la casilla de verificación de la auditoría («0 coincidencias
   sin revisar por repositorio») se cumpla al repetir el escaneo. Esta pasada no cambió el archivo.
5. **O5** Mantener privado el repositorio privado fuera del alcance, y comprobar los nombres de los
   activos de la publicación de tlania-sounds-es-mx, antes de hacer públicos los repositorios.
