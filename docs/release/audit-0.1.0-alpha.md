# Auditoría previa a la publicación 0.1.0-alpha (secretos, datos personales y del laboratorio)

Auditoría de secretos y de datos personales y del laboratorio previa a la publicación. Fecha: 2026-11-23. Alcance: los 23 repositorios
de la organización `tlaniapbx` (los 22 de la distribución más `tlania-sounds-es-mx`). Este informe solo
analiza: no aplica marcadores de posición, no borra referencias y no reescribe el historial; esas
acciones se hacen después de la decisión sobre cada referencia.

Ningún valor aparece en claro. Los secretos se muestran como `REDACTED` (gitleaks `--redact`) o por su
forma (`<HEX40>`); los datos personales y del laboratorio, como el marcador de posición propuesto o con
una máscara que conserva los dos primeros y los dos últimos caracteres.

Las rutas `odd/**` que aparecen como ubicación de hallazgos son los documentos de seguimiento del
proyecto dentro de tlania-distro; se citan por ser el lugar donde está el valor encontrado.

## Método (repetible)

1. Inventario de referencias desde el remoto, no desde el clon: `git ls-remote official` por
   repositorio (credencial mediante un asistente de credenciales que lee el token de un archivo; el token
   no aparece en la línea de comandos ni en URL).
2. Clon espejo nuevo por repositorio (`git clone --mirror`); la auditoría se hace sobre los espejos, no
   sobre los clones de trabajo. Todas las referencias del remoto quedan en el espejo.
3. gitleaks 8.30.1 (el de la máquina de desarrollo), con el `.gitleaks.toml` de la rama por defecto de
   cada repositorio:
   - `gitleaks git --log-opts="--all" --config <.gitleaks.toml> --redact --report-format json <espejo>`
   - `gitleaks dir --config <.gitleaks.toml> --redact --report-format json <punta>` sobre
     `git archive HEAD` (HEAD = rama por defecto: `debian13` en 22 repositorios, `main` en
     tlania-distro).
4. `tools/audit-personal-data.sh` (nuevo, solo lectura; sale con 0 cuando el análisis corrió y con 2 ante un uso incorrecto o un archivo de términos o de excepciones que no se puede leer):
   - `--rev <espejo> <commit>` sobre la punta de cada referencia (una pasada por commit distinto);
   - `--history <espejo>` sobre las líneas añadidas de `git log --all -p`;
   - patrones genéricos dentro del script (RFC 1918, MAC, teléfonos de 7-15 dígitos, correos, rutas
     `/home/<usuario>`, identificadores de Proxmox, credenciales literales en líneas de configuración);
   - patrones del laboratorio y nombres de personas en un archivo de términos **fuera de todo
     repositorio** (`--terms` o la variable `AUDIT_TERMS_FILE`), con el marcador de posición
     de cada valor; los valores genéricos revisados (ejemplos de upstream, redes de docker y QEMU) en un
     archivo de permitidos (`--allow`), uno por valor.
5. Origen de cada hallazgo: un valor cuya primera aparición en el historial viene de un commit de
   upstream (autor y confirmador ajenos al proyecto) se clasifica como «upstream», ya público en
   IssabelFoundation; el resto es «propio». Las tablas de datos personales cuentan solo valores propios.
6. Metadatos de los commits: `git log --all --format='%an <%ae>%n%cn <%ce>' | sort -u`.
7. Binarios y capturas añadidos en el historial:
   `git log --all --diff-filter=A --name-only` filtrado por
   `png|jpg|gif|webp|pcap|sql|tar|gz|zip|db|log|wav|mp3|svg`.

## Inventario de referencias (alcance)

No hay `refs/pull/*` en ningún repositorio (sin pull requests) ni la etiqueta `main-before-debian13`
que cita la decisión sobre referencias. Existe además la etiqueta `main-before-rename`, que esa decisión no nombra.

| Repositorio | Ramas | Etiquetas | Rama por defecto |
|---|---|---|---|
| tlania-agenda, tlania-control-panel, tlania-email_admin, tlania-endpointconfig2, tlania-extras, tlania-firstboot, tlania-framework, tlania-geoip, tlania-my_extension, tlania-packetbl, tlania-pbx, tlania-reports, tlania-security, tlania-storage, tlania-system | `debian13`, `issabel-bridge`, `main`, `tlania` | `deb13-ported`, `el10-bridge-final`, `el10-final`, `main-before-rename`, `pre-rename`, `pre-rename-packaged` | `debian13` |
| tlania-config_helpers, tlania-portknock, tlania-prosody-auth, tlaniaPBX | `debian13`, `main`, `tlania` | `deb13-ported`, `el10-final`, `main-before-rename`, `pre-rename`, `pre-rename-packaged` | `debian13` |
| tlania-asterisk | `debian13`, `main` | `el10-final`, `pre-rename`, `pre-rename-packaged` | `debian13` |
| tlania-release | `debian13`, `main` | `el10-final`, `pre-rename`, `pre-rename-packaged` | `debian13` |
| tlania-distro | `bridge-tests`, `main` | `el10-bridge-final`, `el10-final` | `main` |
| tlania-sounds-es-mx | `debian13` | `v1.0.0` | `debian13` |

Total: 339 líneas de `ls-remote` (incluidas `HEAD` y las `^{}` de las etiquetas anotadas). Las listas
por repositorio con su commit están en el directorio de trabajo de la auditoría (fuera de todo
repositorio) y se pueden regenerar con el paso 1.

## Secretos

### Resultado de gitleaks por repositorio

| Repositorio | Commits analizados (`--all`) | `git` hallazgos | `dir` hallazgos | Salida |
|---|---|---|---|---|
| tlania-agenda | 95 | 0 | 0 | 0 / 0 |
| tlania-asterisk | 23 | 0 | 0 | 0 / 0 |
| tlania-config_helpers | 62 | 0 | 0 | 0 / 0 |
| tlania-control-panel | 61 | 0 | 0 | 0 / 0 |
| tlania-distro | 229 | 8 | 8 | **1 / 1** |
| tlania-email_admin | 109 | 0 | 0 | 0 / 0 |
| tlania-endpointconfig2 | 141 | 0 | 5 | 0 / **1** |
| tlania-extras | 72 | 0 | 0 | 0 / 0 |
| tlania-firstboot | 182 | 0 | 0 | 0 / 0 |
| tlania-framework | 482 | 0 | 0 | 0 / 0 |
| tlania-geoip | 67 | 0 | 0 | 0 / 0 |
| tlania-my_extension | 75 | 0 | 0 | 0 / 0 |
| tlania-packetbl | 62 | 0 | 0 | 0 / 0 |
| tlania-pbx | 303 | 0 | 0 | 0 / 0 |
| tlaniaPBX | 1971 | 0 | 0 | 0 / 0 |
| tlania-portknock | 52 | 0 | 0 | 0 / 0 |
| tlania-prosody-auth | 56 | 0 | 0 | 0 / 0 |
| tlania-release | 25 | 0 | 0 | 0 / 0 |
| tlania-reports | 136 | 0 | 0 | 0 / 0 |
| tlania-security | 215 | 0 | 0 | 0 / 0 |
| tlania-sounds-es-mx | 11 | 0 | 0 | 0 / 0 |
| tlania-storage | 47 | 0 | 0 | 0 / 0 |
| tlania-system | 315 | 0 | 0 | 0 / 0 |

gitleaks no cuenta los commits de fusión (sin diff propio con `git log -p`); por eso el número es menor
que `git rev-list --all` en algunos repositorios.

### Disposición de cada hallazgo

| Repositorio | Regla | Archivo:línea | Forma del valor | Disposición |
|---|---|---|---|---|
| tlania-distro | generic-api-key | `docs/release/key-rotation.md:67` | `TLANIA_SIGNING_KEY_FPR=<HEX40>` | Falso positivo: huella OpenPGP de la clave pública de firma (pública por diseño) |
| tlania-distro | generic-api-key | `iso/lib/iso-build.sh:14` | `TLANIA_KEY_FPR=<HEX40>` | Falso positivo: huella pública |
| tlania-distro | generic-api-key | `.github/workflows/release.yml:54` (historial) / `:79` (punta) | `SIGNING_SUBKEY: <HEX40>` | Falso positivo: huella de la subclave pública; el material privado está en un secreto de Actions |
| tlania-distro | generic-api-key | `lab/build-preseed-iso.sh:19` | `CD_KEY_FPR=<HEX40>` | Falso positivo: huella pública de la clave de firma de los CD de Debian |
| tlania-distro | generic-api-key | `iso/deb13/build-remaster-iso.sh:48` | `CD_KEY_FPR=<HEX40>` | Falso positivo: huella pública (Debian CD) |
| tlania-distro | generic-api-key | `repo/tests/publish_test.sh:50`, `:173` (historial) / `:141` (punta) | `TLANIA_SIGNING_KEY_FPR=<HEX40>` | Fixture de prueba: huella de una clave de prueba |
| tlania-distro | generic-api-key | `iso/build-iso.sh:40` (historial) / `:58` (punta) | `TLANIA_SUBKEY=<HEX40>` | Falso positivo: huella pública |
| tlania-endpointconfig2 | generic-api-key | `setup/usr/share/tlania/endpoint-classes/tpl/Damall_local_cfg.tpl:18`, `RCA_template.xml:1`, `Escene_template.xml:1`, `Polycom_global_sip_2.tpl:704`, `:739` | `Password=""`, `sec.srtp.key.lifetime=""`, `softkey.1.enable=""` | Falso positivo: plantillas de aprovisionamiento con contraseñas vacías. La lista de permitidos ya las cubre con la ruta antigua `setup/usr/share/elastix/endpoint-classes/tpl/`; el cambio de nombre a `tlania` dejó la entrada sin efecto. `gitleaks git` no las ve porque llegan a esa ruta por renombrado (sin líneas añadidas) |

**Positivos verdaderos de secretos: 0.** Ninguna rotación es necesaria.

Comprobaciones adicionales (solo recuentos, sin imprimir valores):

- Los valores reales del token de la API de Proxmox, de la contraseña SSH del anfitrión del laboratorio,
  del token de la organización y de los tokens de GitHub del entorno se buscaron literalmente en
  `git log --all -p` de los 23 espejos: 0 apariciones.
- Marcadores `BEGIN ... PRIVATE KEY` en el historial: tlania-distro (6, texto de los documentos de seguimiento que menciona la
  comprobación) y tlania-security (2, `tests/helpers_privileged_test.php`, cuerpos ficticios
  `DEFAULTKEY`/`LEKEY`). Ninguna clave real.

### Lista de permitidos del `.gitleaks.toml`

Releída entrada por entrada: todas siguen siendo fixtures, ejemplos o código de terceros minificado.
Cambios necesarios para que la comprobación de secretos dé salida 0 en todos los repositorios (los aplica quien mantenga el
archivo, igual en los 23 repositorios):

1. Añadir la ruta renombrada `setup/usr/share/tlania/endpoint-classes/tpl/` junto a la antigua.
2. Permitir las huellas OpenPGP: una expresión de lista de permitidos para
   `(_FPR|_SUBKEY|SIGNING_SUBKEY)\s*[=:]\s*[0-9A-F]{40}` (o las rutas de tlania-distro citadas).

### Fuera de git (públicos al cambiar la visibilidad)

| Repositorio | Privado | Wiki | Incidencias | PR | Versiones | Ejecuciones de Actions | Artefactos | Secretos de Actions | Claves de despliegue | Webhooks |
|---|---|---|---|---|---|---|---|---|---|---|
| tlania-agenda | sí | no | 0 | 0 | 0 | 7 | 6 | 8 | 1 | 0 |
| tlania-asterisk | sí | no | 0 | 0 | 0 | 9 | 6 | 8 | 0 | 0 |
| tlania-config_helpers | sí | no | 0 | 0 | 0 | 9 | 9 | 8 | 1 | 0 |
| tlania-control-panel | sí | no | 0 | 0 | 0 | 8 | 7 | 8 | 0 | 0 |
| tlania-distro | sí | no | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| tlania-email_admin | sí | no | 0 | 0 | 0 | 13 | 9 | 8 | 1 | 0 |
| tlania-endpointconfig2 | sí | no | 0 | 0 | 0 | 7 | 7 | 8 | 0 | 0 |
| tlania-extras | sí | no | 0 | 0 | 0 | 7 | 6 | 8 | 0 | 0 |
| tlania-firstboot | sí | no | 0 | 0 | 0 | 9 | 8 | 8 | 0 | 0 |
| tlania-framework | sí | no | 0 | 0 | 0 | 14 | 8 | 8 | 1 | 0 |
| tlania-geoip | sí | no | 0 | 0 | 0 | 7 | 7 | 8 | 0 | 0 |
| tlania-my_extension | sí | no | 0 | 0 | 0 | 7 | 6 | 8 | 0 | 0 |
| tlania-packetbl | sí | no | 0 | 0 | 0 | 7 | 7 | 8 | 0 | 0 |
| tlania-pbx | sí | no | 0 | 0 | 0 | 8 | 7 | 8 | 1 | 0 |
| tlaniaPBX | sí | no | 0 | 0 | 0 | 14 | 13 | 8 | 1 | 0 |
| tlania-portknock | sí | no | 0 | 0 | 0 | 7 | 7 | 8 | 0 | 0 |
| tlania-prosody-auth | sí | no | 0 | 0 | 0 | 7 | 6 | 8 | 0 | 0 |
| tlania-release | sí | no | 0 | 0 | 0 | 5 | 5 | 8 | 0 | 0 |
| tlania-reports | sí | no | 0 | 0 | 0 | 7 | 6 | 8 | 1 | 0 |
| tlania-security | sí | no | 0 | 0 | 0 | 8 | 8 | 8 | 0 | 0 |
| tlania-sounds-es-mx | sí | no | 0 | 0 | 1 (`v1.0.0`, 9 recursos) | 9 | 9 | 0 | 0 | 0 |
| tlania-storage | sí | no | 0 | 0 | 0 | 7 | 6 | 8 | 0 | 0 |
| tlania-system | sí | no | 0 | 0 | 0 | 13 | 10 | 8 | 1 | 0 |

- Los 8 secretos de Actions son las claves privadas de despliegue de solo lectura entre hermanos
  (`TLANIA_<REPO>_DEPLOY_KEY`); sus nombres no son secretos y sus valores no se publican al cambiar la
  visibilidad. Las 8 claves de despliegue son de solo lectura (`ci-sibling-readonly`). Al hacer públicos
  los repositorios hermanos, esas claves dejan de ser necesarias: propuesta, borrarlas junto con los
  secretos después del cambio.
- Los registros y artefactos de Actions del periodo privado pasan a ser visibles. No se revisaron en
  esta pasada (no son parte de los espejos): propuesta, borrarlos antes del cambio o revisarlos con el
  mismo script sobre los registros descargados.
- Las descripciones (`Tlania PBX distribution (Debian 13): <repo>` y la de tlania-sounds-es-mx) se leyeron con la API: sin datos personales.

## Datos personales y del laboratorio

### Metadatos de los commits

| Identidad | Uso | Disposición propuesta |
|---|---|---|
| `<persona> <taniapbx@gmail.com>` | identidad del proyecto; 14-180 campos por repositorio | Pública: es la identidad prevista |
| `<persona> <ev***@<dominio-institucional>>` y `Ev***rt <ev***@<dominio-institucional>>` | correo institucional personal en autor/confirmador de 22 repositorios (todos menos tlania-sounds-es-mx): 24-648 campos por repositorio | **Decisión del usuario**: no se puede quitar sin reescribir el historial (la decisión de conservar los 22 repositorios existentes con su historial lo mantiene). Opciones: aceptarlo como público, o mantener privadas las referencias con esos commits (todas salvo `tlania-sounds-es-mx`) |
| `GitHub <noreply@github.com>` | fusiones de la interfaz web | Permitida |
| Autores de upstream (IssabelFoundation y colaboradores, 40 identidades, entre ellas `root@<host>` de máquinas de upstream) | historial heredado | Permitida: ya publicada por upstream |

Campos con el correo institucional por repositorio: agenda 84, asterisk 24, config_helpers 92,
control-panel 80, distro 278, email_admin 120, endpointconfig2 112, extras 68, firstboot 110,
framework 228, geoip 82, my_extension 74, packetbl 82, pbx 116, tlaniaPBX 648, portknock 74,
prosody-auth 70, release 36, reports 94, security 134, sounds-es-mx 0, storage 70, system 158.

### Hallazgos propios por repositorio (valores distintos)

`T` = en la punta de la rama por defecto; `H` = solo en el historial (en ninguna punta de la rama por
defecto). Upstream = hallazgos cuyo valor llegó en commits de upstream (permitidos, ya públicos).

| Repositorio | Persona | Lab (IP/anfitrión/dir.) | Rutas `/home` | Teléfono | Correo | MAC | Credencial | Upstream |
|---|---|---|---|---|---|---|---|---|
| tlania-agenda | T2 H1 | 0 | 0 | 0 | 0 | 0 | 0 | 16 |
| tlania-asterisk | T3 H1 | 0 | 0 | 0 | T1 | 0 | 0 | 0 |
| tlania-config_helpers | T2 H1 | 0 | 0 | T2 | 0 | 0 | 0 | 0 |
| tlania-control-panel | T2 H1 | 0 | 0 | 0 | 0 | 0 | 0 | 7 |
| tlania-distro | T4 H1 | IP T7 H1; anfitrión T4 H1; dir. T1; Proxmox T1 | T1 | T51 H2 | T5 H3 | T2 | T2 H1 | 0 |
| tlania-email_admin | T2 H1 | 0 | 0 | T1 | T4 | 0 | 0 | 128 |
| tlania-endpointconfig2 | T2 H1 | 0 | 0 | 0 | T1 | T4 | T6 H1 | 32 |
| tlania-extras | T2 H1 | 0 | 0 | 0 | 0 | 0 | 0 | 15 |
| tlania-firstboot | T2 H1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| tlania-framework | T2 H1 | 0 | 0 | T16 | T12 | T1 | T1 | 14257 |
| tlania-geoip | T2 H1 | 0 | 0 | T9 | 0 | 0 | 0 | 56 |
| tlania-my_extension | T2 H1 | 0 | 0 | 0 | 0 | 0 | 0 | 4 |
| tlania-packetbl | T2 H1 | 0 | 0 | 0 | 0 | 0 | 0 | 11 |
| tlania-pbx | T2 H1 | 0 | 0 | 0 | 0 | 0 | 0 | 150 |
| tlaniaPBX | T3 | IP T4 H1 | T2 | T33 | T7 | T2 | T2 H1 | 1644 |
| tlania-portknock | T2 H1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| tlania-prosody-auth | T2 H1 | 0 | 0 | T2 | 0 | 0 | 0 | 0 |
| tlania-release | T3 | 0 | 0 | T2 | 0 | 0 | 0 | 0 |
| tlania-reports | T2 H1 | 0 | 0 | T8 | 0 | 0 | 0 | 116 |
| tlania-security | T2 H1 | IP H1 | 0 | T10 | T3 | 0 | 0 | 90 |
| tlania-sounds-es-mx | T2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| tlania-storage | T2 H1 | 0 | 0 | 0 | 0 | 0 | 0 | 2 |
| tlania-system | T3 | 0 | 0 | T9 | T5 | T7 | 0 | 198 |

Los 14257 hallazgos de upstream de tlania-framework son casi todos números de
`framework/setup/db/install/samples/1_schema.sql` (datos de muestra de gráficas de 2017, de upstream).

### Revisión y disposición propuesta

| # | Hallazgo | Dónde (punta / historial) | Disposición propuesta |
|---|---|---|---|
| P1 | Dos números de teléfono reales (celulares, lada de México), citados en la evidencia del `git filter-repo --replace-text` que los quitó de tlaniaPBX | tlania-distro `odd/tasks/tlania-distro/phase-01-governance-repos.md:51`: puntas de `main`, `bridge-tests`, `el10-final`, `el10-bridge-final` (3 líneas en el historial). En tlaniaPBX ya no aparecen en ninguna referencia ni en el historial | **Positivo verdadero.** Sustituir por `<phone>` en la punta; como las etiquetas congeladas y el historial lo conservan, decidir en la disposición por referencia: mantener privadas `el10-final` y `el10-bridge-final` de tlania-distro, o aceptar la reescritura (llevar al usuario) |
| P2 | Nombre completo y correo institucional personal en `debian/changelog` (firma de entradas antiguas), `*.spec` (`%changelog`), `README.md`, `NOTICE`, `LEGAL.md`, `debian/copyright` | puntas de todas las ramas de 22 repositorios (en `debian13` solo `debian/changelog`; en `main` y etiquetas también `README.md` y `.spec`) | El nombre como titular del copyright y mantenedor: permitido (identidad del proyecto). El correo institucional: sustituir por `taniapbx@gmail.com` en las puntas; en `debian/changelog` reescribir las firmas antiguas es aceptable antes de la primera publicación. Historial y etiquetas: mismo caso que los metadatos |
| P3 | Login personal de GitHub en `git@github.com:<login>/...` (`.github/workflows/el10.yml`), en la UID de la clave de firma (`docs/release/key-rotation.md`, URL del repositorio personal) y en la evidencia de los planes | ramas `issabel-bridge`, `main`, etiquetas EL; tlania-distro `main` | Workflows EL: permitido en referencias congeladas (historia), sustituir en puntas activas. UID de la clave: la clave pública lleva una URL del login personal; para cambiarla hace falta añadir una UID nueva y revocar la antigua (procedimiento de `key-rotation.md`); decisión del usuario |
| L1 | Direcciones del laboratorio: PBX de producción, pasarela GXW4104, teléfono Grandstream, VM de referencia retirada, VM de laboratorio y dirección NAT de la VPN | tlania-distro puntas (`docs/proxmox-lab.md`, `docs/baseline/**`, `odd/tasks/**`, `lab/README.md`, `docs/debian13-asterisk23-proposal.md`); tlaniaPBX puntas (`docs/modernization/install-el10/**`, `docs/modernization/*.md`, y la dirección de la pasarela como valor de prueba en `framework/tests/pjsip_trunk_port_test.php`); tlania-security en `main`, `issabel-bridge` y las etiquetas EL (`tests/fw_nft_test.php`: la dirección de la VM de referencia usada como valor de prueba; en `debian13` ya no está) | Sustituir en las puntas por `<production-pbx>`, `<gateway>`, `<phone>`, `<reference-vm>`, `<lab-vm-N>`. Historial: son direcciones privadas RFC 1918, no enrutables; propuesta: publicar el historial y las etiquetas con motivo escrito («direcciones privadas de un laboratorio, sin servicio expuesto») salvo que el usuario prefiera mantener privadas las etiquetas EL |
| L2 | Anfitrión Proxmox: dirección, nombre del nodo, nombres de almacenamiento, alias SSH, ID del token de la API (`usuario@realm!token`), nombre del equipo de desarrollo | tlania-distro puntas `main`, `el10-final` (`docs/proxmox-lab.md`, `docs/debian/spikes/S-DAHDI.md`, `odd/tasks/tlania-distro/START-HERE.md`, `odd/tasks/tlania-distro.md`, `odd/tasks/tlania-debian13.md`) | Sustituir por `<lab-host>` en la punta. El ID del token no es el secreto (el secreto no aparece en ningún historial), pero junto con la dirección del anfitrión describe el acceso: propuesta, rotar el token del laboratorio después de publicar si `el10-final` se publica tal cual |
| L3 | Directorio del laboratorio (`~/<dir-lab>`) y rutas `/home/<usuario>` del equipo de desarrollo | tlania-distro (119 apariciones del directorio, 80 de la ruta; `docs/**`, `iso/*.sh`, `lab/*.sh`, `netinstall/tests/*`, `odd/**`); tlaniaPBX `docs/modernization/README.md`, `TEST_RESULTS.md` | Sustituir por `<home>` en las puntas; en scripts (`iso/fetch-*.sh`, `lab/qemu-deb13.sh`) usar `$HOME` o una variable. Historial: permitido con motivo (ruta local sin valor de acceso) |
| L4 | Captura de la VM de referencia: identificador de entidad de Asterisk (MAC) en `docs/baseline/vm-2026-11/asterisk.txt`, MAC del teléfono Grandstream en `tlaniaPBX docs/modernization/install-el10/12-pruebas-modulos.md` | puntas de tlania-distro y tlaniaPBX | Sustituir por un marcador (`<lab-vm-N>` / `<phone>`) |
| F1 | Teléfonos en fixtures y pruebas (prefijos 555, 123456…, códigos de país con secuencias ficticias, DID `00…` de las baterías SIPp) | tlania-framework, tlania-reports, tlaniaPBX, tlania-system, tlania-security, tlania-geoip, tlania-config_helpers, tlania-prosody-auth, tlania-release, tlania-email_admin | Permitidos (fixture): revisados a mano, ninguno es un número real |
| F2 | Números largos que no son teléfonos (ID de ejecuciones de GitHub, tamaños en bytes, PID, iteraciones, datos de GeoLite, campos SDP `o=`, hashes cortos) | sobre todo tlania-distro `odd/**`, `docs/**` y tlania-framework | Falsos positivos del patrón de teléfono |
| F3 | Credenciales literales en fixtures: secreto AMI del stack docker de pruebas (puertos solo en 127.0.0.1), contraseñas de las baterías SIPp y de las pruebas web, valores por defecto de upstream en `ami.py` y `Cisco.py` de endpointconfig2, ejemplo en un comentario de `tlaniaPBX.spec` | tlania-distro `docker/**`, tlaniaPBX `tests/**`, endpointconfig2, tlania-framework `tests/deb_root_safety_test.sh` | Permitidos (fixture o valor por defecto documentado de upstream); ninguno da acceso a un sistema real |
| F4 | Correos propios no personales: autores de bibliotecas incluidas (Smarty, TCPDF, PEAR, parches de dahdi, `debian/copyright`), direcciones de prueba en tests, el destinatario de una consulta a AlmaLinux en `docs/installer/almalinux-question.md` (archivo eliminado de `main`; se recupera de la etiqueta `el10-final`), la dirección de un `composer.lock` | varios | Permitidos: datos públicos de terceros o direcciones de prueba |
| F5 | Rutas `/home/ci`, `/home/runner`, rutas de compilación de terceros dentro de parches | `.github/ci/deb13.sh`, parches de dahdi | Permitidas (usuario de CI, terceros); ya excluidas por el script |

### Binarios y contenido capturado

- Ningún `pcap`, `log`, `tar` ni volcado de una máquina real en ningún historial.
- Añadidos por la identidad del proyecto: iconos, imágenes de marca y temas (`docs/images/**`,
  `tlania-release/src/branding/**`, temas de tlania-framework), migraciones SQL del proyecto y fixtures
  de prueba (`tlania-framework/tests/fixtures/**`: 3 SQL y 4 WAV de prueba; `tlania-system/tests/fixtures/issabel5/*.sql`).
  Los SQL de texto pasaron por el script (sin hallazgos de laboratorio). Ninguna captura de pantalla:
  no hubo revisión visual que hacer.
- El resto (unos 2 000 de los 2 966 archivos listados) son recursos de upstream ya públicos.

### Revisión archivo por archivo de los directorios capturados

| Directorio | Resultado |
|---|---|
| tlania-distro `docs/baseline/vm-2026-11/` | Direcciones del laboratorio (L1), identificador de entidad (L4), listas de paquetes y unidades sin datos personales |
| tlania-distro `docs/baseline/static-analysis/` | Rutas `/home/<usuario>` en `scripts/*.py`/`*.sh` (L3) |
| tlania-distro `docs/proxmox-lab.md` | L2 y L3 en casi cada línea de la tabla del anfitrión: sustituir el documento entero por marcadores |
| tlania-distro `docs/installer/almalinux-question.md` (eliminado de `main`; se recupera de la etiqueta `el10-final`) | Correo público de un tercero (F4) y rutas locales (L3) |
| tlania-distro `docs/research/` | Sin hallazgos propios fuera de F2 |
| tlaniaPBX `docs/modernization/` | L1 (11-troncal-gxw410x.md, 12-pruebas-modulos.md), L3 (README.md, TEST_RESULTS.md), L4 |
| tlaniaPBX `tests/real-server/` | Valores por defecto con marcadores (`[local_ip]`); números SDP y de lista negra ficticios (F1/F2) |
| tlania-packetbl, tlania-security | packetbl: sin hallazgos propios. security: la dirección de laboratorio de `tests/fw_nft_test.php` solo en el historial y en las referencias EL (L1); el resto, fixtures |

## Entradas de la decisión por referencia (valores distintos propios por referencia)

`punta` = valores en la punta de la referencia; `solo hist.` = valores alcanzables desde la referencia
que ya no están en su punta. Solo se listan las categorías que no son F1-F5 (las que piden marcador o
decisión). Persona incluye el correo institucional en los archivos (P2); el correo de los metadatos de
commit (tabla de identidades) afecta a todas las referencias de 22 repositorios.

| Repositorio | Referencia | Punta | Solo hist. | Propuesta |
|---|---|---|---|---|
| tlania-distro | `main` | P1, P3, L1 (7), L2 (4 + ID del token), L3, L4 | L1 1, L2 1 | Marcadores en la punta |
| tlania-distro | `bridge-tests`, `el10-bridge-final` | P1, L1 (7), L3, L4 | — | Mantener privada o publicar con P1 decidido: contienen los dos teléfonos reales |
| tlania-distro | `el10-final` | P1, L1 (8), L2 (4 + ID del token), L3, L4 | — | Igual; además L2 completo |
| tlaniaPBX | `debian13` | P2, L1 (4), L3, L4 | L1 1 | Marcadores en la punta |
| tlaniaPBX | `main`, `tlania`, `el10-final`, `deb13-ported`, `main-before-rename`, `pre-rename`, `pre-rename-packaged` | P2, P3, L1 (4-5), L3, L4 | L1 ≤1 | Publicar con motivo (L1 son direcciones privadas) o mantener privadas las etiquetas |
| tlania-security | `debian13`, `deb13-ported` | P2 | L1 1 | Publicar |
| tlania-security | `main`, `tlania`, `issabel-bridge`, `el10-final`, `el10-bridge-final`, `main-before-rename`, `pre-rename`, `pre-rename-packaged` | P2, L1 1 (valor de prueba) | — | Publicar con motivo o cambiar el valor en las ramas activas |
| 20 repositorios restantes | todas | P2 (y P3 en `issabel-bridge`/`main` con workflows EL) | P2 (firma antigua) | Sustituir el correo en las puntas activas; las etiquetas congeladas quedan como están si el usuario acepta P2 |

## Pendiente para la decisión por referencia y para el cierre de la auditoría

1. Decisión del usuario sobre P1 (teléfonos reales en tlania-distro, 4 referencias) y sobre el correo
   institucional en los metadatos de 22 repositorios (P2, sin reescritura no se puede quitar).
2. Ajustes del `.gitleaks.toml` (ruta de plantillas renombrada, huellas OpenPGP) para que gitleaks dé
   salida 0 en tlania-distro y tlania-endpointconfig2.
3. Registros y artefactos de Actions: borrarlos o revisarlos antes del cambio de visibilidad.
4. Copiar el archivo de términos y el de permitidos al directorio del laboratorio (fuera de todo repositorio) para
   que el verificador repita el análisis con `tools/audit-personal-data.sh` (hecho: `<home>/audit/`, modo 0600). Sin el archivo de términos el análisis no ve las categorías del laboratorio ni de personas; si la ruta indicada no se puede leer, el script sale con 2.
