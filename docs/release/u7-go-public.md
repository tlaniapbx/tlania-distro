# Paquete de decisión: hacer públicos los repositorios de Tlania

Este documento reúne todo lo necesario para responder una única pregunta bloqueante (el archivo se
llama `u7-go-public.md` por esa pregunta): ¿se pueden hacer públicos los 23 repositorios de Tlania?
Reúne los 23 repositorios, las referencias que expondría cada uno, los hallazgos abiertos de la
auditoría con una disposición propuesta, lo que no se puede deshacer, el orden del cambio y las
llamadas exactas que haría `lab/go-public.sh`.

Estado: 2026-11-23, con las decisiones tomadas el 2026-11-30 (sección «Decisiones tomadas»). Fuentes:
`docs/release/audit-0.1.0-alpha.3.md` (la auditoría, hallazgos «O1»-«O5»), `docs/release/go-public.md`,
`lab/go-public.sh --plan` (solo lectura, ejecutado para esta página), `git ls-remote` de cada
repositorio de `tlaniapbx` (solo lectura, ejecutado para esta página). No se cambió nada en GitHub para
escribirla. El nombre personal del propietario y sus direcciones nunca se escriben aquí; el texto dice
«el nombre personal del propietario».

## La pregunta

> ¿Pueden hacerse públicos los 23 repositorios listados abajo, en el orden de «Orden del cambio», con
> el conjunto de referencias y las disposiciones elegidas en «Decisiones»?

Con la corrección C4 ya hecha en la herramienta, `lab/go-public.sh --apply` también crea
`tlaniapbx/tlania-repo` (público, vacío, el repositorio 24) justo después de tlania-distro; esa
creación espera a esta misma respuesta.

Responder esta pregunta autoriza solo el cambio de visibilidad de los repositorios. No autoriza la
publicación de la versión (etiquetas firmadas, publicación de la suite y de la ISO), ni la comunicación
a IssabelFoundation sobre `pbxapi` (se pregunta por separado), ni ninguna reescritura del historial.
Respuesta recomendada: **sí, con los valores por defecto de cada decisión de abajo, ejecutada solo
después de cumplirse las condiciones previas**.

## Condiciones previas (no cumplidas hoy)

Vienen de la validación de la versión y deben cumplirse antes de la primera escritura de `--apply`. La
pregunta puede responderse ahora; la ejecución espera a que se cumplan.

| # | Condición previa | Origen | Estado 2026-11-23 |
|---|---|---|---|
| P1 | Casillas de verificación de la auditoría de datos personales: el escaneo repetido sobre las puntas tras los marcadores de posición da 0 coincidencias fuera de la lista de excepciones | auditoría de datos personales | abierta: los marcadores de posición se empujaron después de la auditoría, el nuevo escaneo no está registrado; las filas de la lista de excepciones de O4 no están escritas |
| P2 | Un verificador independiente de solo lectura repite los escaneos de la auditoría con los comandos del informe **antes** de presentar la pregunta | decisión de incorporar verificadores independientes a las tareas de alto riesgo | no ejecutado |
| P3 | Congelación: ningún empuje entre los commits auditados y el cambio; `git ls-remote` igual a la lista de referencias aprobada | primera casilla de la publicación de repositorios | ver «Contradicciones» C5: la auditoría no registra los SHA por referencia y dos `main` se movieron después. Base propuesta: la instantánea de «Repositorios y referencias» |
| P4 | Ejecuciones y artefactos de Actions archivados y purgados (`--purge-actions`) | decisión de archivar y borrar (ver O6), auditoría | archivo en curso; nada borrado. Es el único bloqueo que informa hoy `--check` |
| P5 | Corte de rc1, si debe formar parte del conjunto de referencias congelado | estado al 2026-11-23 | no cortada (ninguna etiqueta `rc` en ningún remoto) |
| P6 | Nombres de los activos de la publicación `v1.0.0` de tlania-sounds-es-mx comprobados (O5) | auditoría | hecho para esta página: ver O5 abajo |

## Repositorios y referencias

Instantánea de `git ls-remote https://github.com/tlaniapbx/<repo>` (autenticada, solo lectura),
tomada el 2026-11-23 para esta página. `HEAD` apunta a `main` en todas partes; no hay `refs/pull/*`.
«Digest» son los primeros 12 dígitos hexadecimales de `git ls-remote <url> | sort | sha256sum`: la
comprobación de congelación (P3) compara el mismo comando justo antes del cambio. Las salidas completas
se guardan fuera de todo repositorio.

Conjuntos de referencias:

- **Conjunto A (12 referencias)**: ramas `main`, `debian13`, `tlania`, `issabel-bridge`; etiquetas
  `deb13-packaged`, `deb13-ported`, `el10-final`, `el10-bridge-final`, `main-before-debian13`,
  `main-before-rename`, `pre-rename`, `pre-rename-packaged`.
- **Conjunto B (10 referencias)**: el conjunto A sin `issabel-bridge` ni `el10-bridge-final`.
- **Conjunto C (7 referencias)**: `main`, `debian13`; etiquetas `deb13-packaged`, `el10-final`,
  `main-before-debian13`, `pre-rename`, `pre-rename-packaged`.
- **sounds (4 referencias)**: `main`, `debian13`; etiquetas `deb13-packaged`, `v1.0.0` (más una
  publicación de GitHub).
- **distro (5 referencias)**: ramas `main`, `bridge-tests`; etiquetas `deb13-packaged`, `el10-final`,
  `el10-bridge-final`.

| # | Repositorio | Conjunto | Referencias | `main` | Digest | Hallazgos de la auditoría en sus referencias |
|---|---|---|---|---|---|---|
| 1 | tlania-framework | A | 12 | 2472656f22 | 64c60c15da91 | D1, clases F |
| 2 | tlania-email_admin | A | 12 | 3c105f7fdb | 4ad64c251b0b | D1, clases F |
| 3 | tlania-firstboot | A | 12 | 9911469865 | 550c9d50400d | D1 |
| 4 | tlania-config_helpers | B | 10 | ee6623be5f | 92c838aa21ab | D1, clases F |
| 5 | tlaniaPBX | B | 10 | e541469fe8 | 0ffedb33e703 | D1, clases F; L1/L3/L4 en las 8 referencias no activas y en el historial (O2) |
| 6 | tlania-pbx | A | 12 | b9b034d9d3 | d2dd9c759d0d | D1, F5 |
| 7 | tlania-system | A | 12 | 7bd68832b5 | d34732344986 | D1, clases F |
| 8 | tlania-security | A | 12 | ea836d7a17 | 14a710c852cf | D1, clases F; L1 (1 valor de prueba) en las 8 referencias EL y en el historial (O2) |
| 9 | tlania-reports | A | 12 | b9a5acfe8c | 0c1a7f73e8e0 | D1, clases F |
| 10 | tlania-agenda | A | 12 | e435f87516 | d28746bc3fdc | D1, F5 |
| 11 | tlania-endpointconfig2 | A | 12 | cd8a102aef | 429a9a8f9c8a | D1, clases F |
| 12 | tlania-my_extension | A | 12 | c44f5eab0e | 5b85b5ff07e2 | D1, F5 |
| 13 | tlania-extras | A | 12 | ea5f4bb35f | 8b08bcf05d93 | D1, F5 |
| 14 | tlania-storage | A | 12 | 06d6f8e101 | 196c8659ef8e | D1, F5 |
| 15 | tlania-geoip | A | 12 | bef7bb73dc | 9bf858ee78ba | D1, clases F |
| 16 | tlania-packetbl | A | 12 | 5d884624dc | 38f090e92c3a | D1, F6 |
| 17 | tlania-portknock | B | 10 | 61c5055b38 | 11fce48ddb89 | D1 |
| 18 | tlania-prosody-auth | B | 10 | d84c8bcfb7 | 6f391993a4df | D1, clases F |
| 19 | tlania-control-panel | A | 12 | 51aec18eb2 | 94fceac1eb2b | D1, F5 |
| 20 | tlania-sounds-es-mx | sounds | 4 | 9313b98200 | 55b1ddd7fb54 | D1; activos de la publicación (O5) |
| 21 | tlania-asterisk | C | 7 | 6b63cef465 | b0a319997259 | D1, F4 |
| 22 | tlania-release | C | 7 | f4513bac5f | c5176bdaef9b | D1, clases F |
| 23 | tlania-distro | distro | 5 | e753ce5b68 | 7169a954dd79 | D1, clases F; L1-L4 en las 4 referencias distintas de `main` y en el historial (O2); L5 (O3) |
| | **Total** | | **243** | | | |

Las clases de hallazgo de la última columna (D1, F1-F6, L1-L5) son las que define la auditoría
(`docs/release/audit-0.1.0-alpha.3.md`). La numeración de las filas es el orden del cambio de
`lab/go-public.sh` (ver «Orden del cambio»).

### Lo que expone el historial independientemente de las referencias

Comprobado para esta página en los clones locales (sus referencias son iguales a la instantánea del
remoto): en tlania-distro, tlaniaPBX y tlania-security cada etiqueta y rama congelada es **antecesora de
`main`**, salvo `bridge-tests` / `el10-bridge-final` (tlania-distro) e `issabel-bridge` /
`el10-bridge-final` (tlania-security), cada una a 1 commit de `main`. Un escaneo de esos tres commits
exclusivos de las ramas puente (diferencia y mensaje) con `tools/audit-personal-data.sh` y los términos
que viven fuera del repositorio encuentra solo `PERSON` (D1) y ningún valor del laboratorio.

Consecuencia: todo valor del laboratorio de las referencias congeladas (L1-L4) está también en el
historial de `main`, que se hace público de todos modos. Los marcadores de posición sobre las puntas
(hechos el 2026-11-23) cambian solo lo que ve un lector en el árbol actual; borrar una referencia
congelada **no** oculta ningún valor del laboratorio. Solo una reescritura del historial de `main` los
eliminaría.

## Decisiones

Cada decisión tiene opciones, un valor por defecto recomendado y la consecuencia de cada una. Los
valores por defecto en conjunto son la respuesta recomendada.

### O1: el nombre personal del propietario como identidad pública del proyecto

El nombre personal del propietario es el autor, el committer y el autor de etiqueta de cada commit del
proyecto y de las 162 etiquetas anotadas de los 23 repositorios, y aparece en `debian/changelog`,
`debian/copyright`, `NOTICE`, `README.md`, `LEGAL.md`, `*.spec` y 19 mensajes de commit. Los
marcadores de posición no pueden eliminarlo.

| Opción | Consecuencia |
|---|---|
| **a. Confirmarlo como identidad pública (por defecto)** | No hay nada que cambiar. El nombre se hace público, de forma permanente, en los metadatos de git, los changelogs, los metadatos de paquete de cada `.deb` y los índices de búsqueda. Coincide con la regla de la reescritura del historial «el propietario solo como identidad del proyecto» |
| b. Sustituirlo por una identidad de proyecto (por ejemplo «Tlania Project») | Una reescritura más de los 23 repositorios (repetir la reescritura anterior: ensayo sobre espejos, verificación, empuje forzado con arrendamiento, nueva clonación), SHA nuevos en todas partes, entradas nuevas en el changelog de los paquetes, ISO de la candidata reconstruida; debe hacerse **antes** del cambio, es imposible después |

Recomendado: **a**, a menos que el propietario no quiera el nombre público; en ese caso **b** ahora,
nunca después.

### O2: datos del laboratorio en las puntas, en las referencias congeladas y en el historial

O2a, marcadores de posición en las puntas activas: **hecho** (tlania-distro `main`, tlaniaPBX
`main`/`debian13`; el mapeo se guarda fuera de todo repositorio). Abierto: el nuevo escaneo de P1.

O2b, las referencias congeladas que todavía llevan en sus puntas direcciones privadas RFC 1918 del
laboratorio, nombres de host, el nombre del directorio del laboratorio, rutas personales, VMID o una
MAC capturada:

- tlania-distro: `deb13-packaged`, `el10-final`, `el10-bridge-final`, `bridge-tests`;
- tlaniaPBX: `tlania`, `deb13-packaged`, `deb13-ported`, `el10-final`, `main-before-debian13`,
  `main-before-rename`, `pre-rename`, `pre-rename-packaged`;
- tlania-security: las 8 referencias EL `tlania`, `el10-final`, `main-before-debian13`,
  `issabel-bridge`, `el10-bridge-final`, `main-before-rename`, `pre-rename`, `pre-rename-packaged`
  (1 valor de prueba).

Ninguna lleva una credencial ni datos personales aparte de D1 (el escaneo de secretos con gitleaks
quedó limpio; la auditoría da 0 de P1/P2/P3). El laboratorio está retirado y las direcciones son de
rangos privados no enrutables desde el exterior.

| Opción | Consecuencia |
|---|---|
| **a. Publicarlas con un motivo escrito (por defecto)** | Motivo registrado: direcciones privadas RFC 1918 y nombres de un laboratorio retirado y no enrutable; sin credenciales; los mismos valores están en el historial de `main` de todos modos. El historial EL y el anterior al renombre sigue siendo citable (la documentación cita estas etiquetas) |
| b. Mantenerlas privadas: conservar un espejo local y borrar esas referencias del remoto antes del cambio | No oculta ningún valor del laboratorio (todos son alcanzables desde `main`, ver arriba), rompe toda referencia de la documentación a estas etiquetas y cambia la lista de referencias aprobada (hay que volver a tomar la base de congelación). Los commits que quedan inalcanzables pueden seguir siendo legibles por SHA en GitHub hasta su recolección de basura |
| c. Reescribir el historial de `main` en los tres repositorios para poner marcadores de posición | Elimina los valores; cuesta otra reescritura (como O1b, limitada a tres repositorios), SHA nuevos, nuevo etiquetado y reconstrucción de la candidata |

Recomendado: **a**. La opción b no da ningún beneficio de privacidad; c solo si las direcciones del
laboratorio no deben ser públicas.

### O3: una dirección del laboratorio en un mensaje de commit de tlania-distro

La dirección `<lab-host>` está en el cuerpo del commit «docs: integrate the Proxmox test lab into the
plan», alcanzable desde `main`, `deb13-packaged` y `el10-final`.

| Opción | Consecuencia |
|---|---|
| **a. Aceptarla (por defecto)** | Es una dirección privada del anfitrión de laboratorio retirado, de la misma clase que O2a; sin cambios |
| b. Reescribir tlania-distro una vez más | SHA nuevos solo para tlania-distro (los repositorios de código no se tocan), nueva verificación como la de la reescritura anterior |

Recomendado: **a** (coherente con O2a).

### O3b: valores del laboratorio que existen solo en el historial

La auditoría renovada del 2026-11-27 encontró cuatro clases más de valores que ya no existen en
ninguna punta (O2a los eliminó) pero siguen en el historial anterior a los marcadores de posición de
tlania-distro y tlaniaPBX, y por tanto alcanzables desde `main`. Los valores no se escriben aquí; la
auditoría los lista por repositorio y commit.

| Clase | Marcador de posición | Qué es | Riesgo |
|---|---|---|---|
| Ruta personal del laboratorio | `<home>` | una ruta bajo un directorio personal | revela un nombre de usuario local y la estructura de directorios |
| ID de token de la API del laboratorio | `<lab-token-id>` | el identificador de un token de la API del laboratorio, no su secreto | un identificador solo no concede nada; el secreto se guarda únicamente fuera de todo repositorio |
| MAC de la VM de referencia | `<reference-vm-mac>` | la MAC de la entidad de la VM de referencia retirada | identifica un invitado retirado |
| MAC de un teléfono del laboratorio | `<phone-mac>` | la MAC de un teléfono del laboratorio | identifica un dispositivo |

| Opción | Consecuencia |
|---|---|
| **a. Aceptarlos, con un motivo escrito (por defecto, igual que O2b y O3)** | El laboratorio está retirado, los valores son de rango privado o solo identificadores, no se expone ninguna credencial (gitleaks limpio). Se agregan a las filas de disposición de O2/O3. |
| b. Reescribir el historial de tlania-distro y tlaniaPBX | Los elimina; SHA nuevos, nuevo etiquetado y reconstrucción de la candidata, como O1b limitada a dos repositorios |

Recomendado: **a**, y revocar el token de la API del laboratorio cuyo ID aparece (se retira junto con
el laboratorio) para que el identificador no pueda usarse para nada. La revocación es una acción del
usuario en el anfitrión de laboratorio; no se hace aquí.

### O4: filas de la lista de excepciones para las clases F1-F6

Escribir las filas F1-F6 revisadas en la lista de excepciones que vive fuera del repositorio para que
la casilla de verificación de la auditoría («0 coincidencias sin revisar por repositorio») se cumpla
al repetir el escaneo. No hay una opción que valga la pena elegir en contra: **hacerlo** (forma parte
de P1). Sin ello la casilla no puede comprobarse.

### O5: otro contenido de GitHub

| Elemento | Propuesta | Consecuencia |
|---|---|---|
| El repositorio privado adicional de la cuenta (no es uno de los 23) | **Sigue privado** (por defecto; sin opción). `lab/go-public.sh` solo escribe en su lista incorporada (el repositorio paraguas es `tlania-distro`; nunca se empuja a `tlaniapbx/tlania`) | ninguna |
| Publicación `v1.0.0` de tlania-sounds-es-mx (8 tarballs + `SHA256SUMS`) | Nombres comprobados para esta página: limpios. Se abrieron los dos tarballs GSM: sus entradas de tar llevan el nombre de la cuenta local de la máquina de desarrollo como propietario y grupo (el valor que la auditoría sustituye por `<home>` en las rutas), no el nombre personal del propietario. **Por defecto: aceptar** (un nombre de cuenta local genérico) | Reempaquetar con `--owner=0 --group=0` cambia las sumas de verificación de `sources/tlania-sounds-es-mx.sha256`, así que implica una revisión nueva del paquete y reconstruir la candidata. Los otros 6 tarballs no se abrieron (misma construcción, presumiblemente el mismo campo de propietario) |
| Pestaña Issues (habilitada, 0 elementos) | **Mantener habilitada** (por defecto): las pautas de derivados de Debian en las que se basa la redacción de `NOTICE` esperan un seguimiento de errores propio | Deshabilitarla oculta el único canal público de errores |
| Remotos de bifurcaciones personales antiguas del espacio de trabajo de la PBX (contienen el historial anterior a la reescritura) | **Siguen privados** (por defecto; última casilla de verificación de la publicación) | Hacerlos públicos publicaría los datos que la reescritura eliminó |

### O6: ejecuciones y artefactos de GitHub Actions del período privado

Decidido: archivar todo de forma privada y después borrarlo de GitHub justo antes del cambio. Estado
actual: `--check` lista 420 ejecuciones y 340 artefactos en los 23 repositorios (solo tlania-distro 55
ejecuciones; la CI sigue agregando); el `MANIFEST.tsv` del archivo privado contiene 385 registros de
ejecución y 303 artefactos, y un proceso de archivado sigue completándolo. La mayoría son anteriores a
la reescritura: los registros y los artefactos `.deb` llevan el historial anterior y la antigua
dirección del mantenedor. No hay opción que elegir: `--purge-actions` vuelve a listar, archiva lo que
falte, se niega si queda cualquier id sin archivar y entonces borra.

### O7: protecciones que una cuenta gratuita solo permite una vez público

En una cuenta gratuita la API rechaza la protección de ramas y el escaneo de secretos en
repositorios privados (HTTP 403, `security_and_analysis: null`, medido el 2026-11-23). Los permisos por
defecto de Actions ya son `contents: read` en los 23.

| Opción | Consecuencia |
|---|---|
| **a. Por repositorio: cambiar la visibilidad, activar de inmediato el escaneo de secretos, la protección de push y la protección de `main`, leer de vuelta y pasar al siguiente repositorio (por defecto; lo que hace `--apply`)** | Cada repositorio es público sin protección de push durante los segundos que separan dos llamadas a la API; la congelación significa que nadie empuja en esa ventana |
| b. Pagar GitHub Pro para que el cambio las active mientras son privados | Coincide literalmente con el texto de la casilla; cuesta una suscripción para una sola operación |

Recomendado: **a**. El cuerpo de la protección es: sin empuje forzado, sin borrado, administradores
incluidos, sin comprobaciones ni revisiones obligatorias; solo se protege `main` (`debian13` no).

### O8: claves de despliegue y secretos `*_DEPLOY_KEY`

8 claves de despliegue (título `ci-sibling-readonly`, en framework, email_admin, config_helpers,
tlaniaPBX, pbx, system, reports, agenda) y 168 secretos (los mismos 8 nombres `TLANIA_*_DEPLOY_KEY`
en 21 repositorios; ninguno en tlania-sounds-es-mx ni en tlania-distro). **Por defecto: borrarlos
todos después de que el último repositorio sea público** (paso 3 de `--apply`). Entonces la CI clona
los repositorios hermanos por HTTPS (función `sibling` de `.github/workflows/deb13.yml`, su alternativa
cuando la clave está vacía). Borrarlos antes rompe la CI mientras algunos hermanos sigan privados.

## Decisiones tomadas (2026-11-30)

Las tomó quien coordina el trabajo bajo la instrucción del usuario «arregla los problemas y toma
decisiones hasta acabar», siempre con el valor por defecto recomendado y siempre reversibles hasta el
cambio. Tomar una decisión no es ejecutar el cambio: nada de esta tabla hace público un repositorio,
borra una ejecución, una clave o un secreto, ni toca una referencia remota. `lab/go-public.sh --apply`
sigue necesitando la autorización explícita del usuario en ese momento.

| Decisión | Elegida | Por qué | Hecho ahora |
|---|---|---|---|
| O1 identidad pública | **a**, conservar el nombre del propietario | el requisito de acreditar la modernización lo pide textualmente («Pon que la hizo ... Garrido»); el nombre es el crédito de la modernización | nada que cambiar |
| O2a marcadores de posición en las puntas | hecho | | nuevo escaneo abajo |
| O2b referencias congeladas | **a**, publicar con el motivo escrito de O2b | direcciones privadas RFC 1918 y nombres de un laboratorio retirado y no enrutable; sin credenciales; los mismos valores están en el historial de `main` | registrado aquí |
| O3 una dirección en un mensaje de commit | **a**, aceptar | misma clase que O2a | registrado |
| O3b valores solo en el historial | **a**, aceptar; el propietario revoca el token retirado de la API del laboratorio | un identificador solo no concede nada | la revocación es una acción del usuario en el anfitrión de laboratorio |
| O4 lista de excepciones | **aplicada** | las filas F1-F6 revisadas | archivo externo `audit-allow.txt` de 89 a 3410 filas (copia de respaldo conservada), incluidos dos comandos falsos de `lab/tests/pve_egress_test.sh` (`PVE`) |
| `LAB-DIR` (25 líneas en tlania-distro) | **acotar el término, no renombrar** | el nombre del directorio de datos del laboratorio no lleva nombre de usuario (una ruta de usuario es la clase `HOME`, aparte); renombrarlo cambiaría nombres de artefactos y de hosts solo de laboratorio que usan los scripts del laboratorio y el preseed. El escáner nunca aplica filas de la lista de excepciones a coincidencias del archivo de términos (solo a sus patrones genéricos), así que una fila no puede aceptarlas: el término ahora coincide solo con una ruta personal al directorio (`/home/<user>/<dir>`) | archivo externo `audit-terms.txt` editado (copia de respaldo conservada); las puntas de tlania-distro muestran `LAB-DIR` 0 |
| `EMAIL` y `PERSON` en las puntas | **aceptar como atribución, no permitir por clase** | son titulares de copyright, autores y traductores de archivos originales cuya licencia exige conservarlos, ya públicos en el origen, más la identidad del proyecto (O1); una fila de excepción por clase completa ocultaría una dirección privada nueva | documentado, los conteos siguen visibles en cada ejecución de la auditoría |
| O5 otro contenido de GitHub | valores por defecto: el repositorio privado adicional sigue privado, la publicación de sounds está limpia, pestaña Issues habilitada, las bifurcaciones personales antiguas siguen privadas | | se aplica al hacer públicos los repositorios |
| O6 ejecuciones y artefactos de Actions | la decisión se mantiene: archivar de forma privada y purgar justo antes del cambio | | se aplica al hacer públicos los repositorios (`--purge-actions`, destructivo) |
| O7 protecciones | **a** por repositorio: cambiar, después escaneo de secretos, protección de push y protección de `main`, leer de vuelta | | se aplica al hacer públicos los repositorios |
| O8 claves de despliegue y secretos | **por defecto**: borrar todo después de que el último repositorio sea público | | se aplica al hacer públicos los repositorios (destructivo) |

Nuevo escaneo de las puntas activas con la puerta de la auditoría (`tools/active-tip-gate.sh`, clases
`LAB-IP LAB-HOST PVE HOME`) sobre las 23 referencias `official/main` y la lista de excepciones vigente:
`LAB-IP=0 LAB-HOST=0 PVE=0` en todas partes; `HOME=1` solo en tlania-distro, en una línea del registro
de decisiones corregida en esta rama, después de lo cual la puerta pasa (`GATE PASS`). Las clases que no son
clases de la puerta quedan como informativas: `PERSON` y `EMAIL` (atribución, ver arriba), `PHONE`,
`CRED` y `MAC` (conteos por repositorio en la auditoría del 2026-11-30: PHONE 0 en todas las puntas
salvo tlania-distro con 4 y tlania-system con 1, CRED 1 en tlania-system) se revisaron a mano el
2026-11-30 y son falsos positivos: números largos en el registro de decisiones y en un CSV, un modo de
archivo octal en `backupengine` y la ruta de un archivo de secreto falso en una prueba.

## Lo que no se puede deshacer

- **Copias hechas mientras es público.** Cualquiera puede clonar, bifurcar o replicar durante el
  período público. Volver a hacer privado un repositorio no alcanza esas copias; GitHub mantiene
  públicas las bifurcaciones públicas en una red aparte cuando el repositorio padre pasa a privado.
- **Indexación y archivos.** Los buscadores, la búsqueda de código de GitHub, el flujo público de
  eventos y los archivadores (por ejemplo Software Heritage) pueden registrar contenidos y metadatos,
  incluida la identidad de O1, en cuestión de horas.
- **Metadatos de paquete.** Una vez que se publique la suite y la ISO, cada changelog de `.deb` lleva la
  identidad de O1; eso queda fuera de este cambio de visibilidad pero se deriva de él.
- **Decisiones sobre el historial.** Después del cambio, O1b, O2c y O3b dejan de ser útiles: una
  reescritura solo cambia los repositorios canónicos, no las copias.
- Reversible: la propia visibilidad, las protecciones, los ajustes de Actions. La purga de Actions es
  irreversible en GitHub pero queda en el archivo privado.

## Orden del cambio

La casilla de verificación original dice: tlania-framework y tlania-email_admin (hermanos que leen otras
ejecuciones de CI) → los demás componentes → tlania-asterisk, tlania-release → tlania-distro →
`tlania-repo` y el alojamiento del repositorio de paquetes; nunca el repositorio `tlaniapbx/tlania`
(el repositorio paraguas es tlania-distro). `lab/go-public.sh` lo sigue con los demás componentes en
el orden de `repo/components.list` (filas 3-20 de la tabla de arriba, 18 repositorios incluido
tlania-sounds-es-mx). Después `tlania-repo` como paso propio (C4, corregido en la herramienta): se crea
público y vacío si falta, con el escaneo de secretos y la protección de push de inmediato, GitHub Pages
desde `main` `/` (la rama a la que empuja el despliegue de release.yml) y la protección de `main`
una vez que el primer despliegue de la publicación creó `main` (se vuelve a ejecutar `--apply` después de ese despliegue).

## Comandos

De solo lectura, ejecutados para esta página (el token solo en `GH_TOKEN` de cada llamada `gh`; nunca
en argv ni en la salida):

```sh
lab/go-public.sh --plan --token-file <token-file>
```

Resultado: `check: BLOCKED`, un bloqueo por repositorio, todos iguales: «Actions not purged». Todo lo
demás está listo: los 23 privados, rama por defecto `main`, `main` presente, permisos de flujos de
trabajo `read`; protección de ramas, escaneo de secretos y protección de push `n/a` (repositorio
privado de una cuenta gratuita).

La secuencia posterior a la respuesta y a las condiciones previas (no ejecutada; cada paso tiene su
propia puerta tipada):

```sh
lab/go-public.sh --check --token-file <token-file>                       # nueva lectura, solo GET
lab/go-public.sh --purge-actions --token-file <token-file> --i-understand # pide escribir "delete R runs and A artifacts in N repositories"
lab/go-public.sh --apply --token-file <token-file> --i-understand         # pide escribir "make 24 repositories public"
```

Lo que llamaría `--apply`, según la salida de `--plan` (repositorio `r` en el orden del cambio; ids
omitidos):

```text
# 1. mientras son privados: los permisos de los flujos de trabajo ya son read en los 23 (sin llamada)
# 2. por repositorio, en orden, cada uno leído de vuelta antes del siguiente (23 veces):
gh api -X PATCH repos/tlaniapbx/<r> -f visibility=public
gh api -X PATCH repos/tlaniapbx/<r> --input security.json      # escaneo de secretos + protección de push
gh api -X PUT repos/tlaniapbx/<r>/branches/main/protection --input protection.json
gh api repos/tlaniapbx/<r>
gh api repos/tlaniapbx/<r>/branches/main/protection
# 2b. tlania-repo, después de tlania-distro (si falta se creará; nada antes de la respuesta):
gh api -X POST user/repos -f name=tlania-repo -F private=false -F auto_init=false
gh api repos/tlaniapbx/tlania-repo                              # propietario tlaniapbx, no es bifurcación, público
gh api -X PATCH repos/tlaniapbx/tlania-repo --input security.json
#    cuando exista main (primer despliegue de la publicación, first_release: true), al volver a ejecutar --apply:
gh api -X POST repos/tlaniapbx/tlania-repo/pages --input pages.json   # {"source":{"branch":"main","path":"/"}}
gh api -X PUT repos/tlaniapbx/tlania-repo/branches/main/protection --input protection.json
# 3. cuando todos son públicos: 8 veces
gh api -X DELETE repos/tlaniapbx/<r>/keys/<id>                 # ci-sibling-readonly
#    y 168 veces
gh api -X DELETE repos/tlaniapbx/<r>/actions/secrets/TLANIA_<NAME>_DEPLOY_KEY
# 4. por repositorio, de forma anónima:
git -c credential.helper= clone -q --depth 1 https://github.com/tlaniapbx/<r> <tmp>/<r>
curl -q -s -o /dev/null -w '%{http_code}' https://github.com/tlaniapbx/<r>   # 200
```

Cuerpos de las solicitudes: `workflow.json`
`{"default_workflow_permissions":"read","can_approve_pull_request_reviews":false}`; `security.json`
activa `secret_scanning` y `secret_scanning_push_protection`; `protection.json`
`{"required_status_checks":null,"enforce_admins":true,"required_pull_request_reviews":null,"restrictions":null,"allow_force_pushes":false,"allow_deletions":false}`.

No cubierto por la herramienta, se hace por separado al hacer públicos los repositorios: una ejecución
nueva de CI en `main` en verde en cada repositorio, HTTP 200 en el `InRelease` publicado (`tlania-repo`
se crea y recibe Pages mediante la herramienta, C4), y la comprobación de que los remotos de las
bifurcaciones personales antiguas siguen privados.

## Contradicciones entre la planificación original y la herramienta

| # | Texto original | Realidad | Corrección propuesta |
|---|---|---|---|
| C1 | «Antes del cambio, por repositorio: escaneo de secretos y protección de push habilitados; protección de rama en `main`» | Imposible en una cuenta gratuita mientras es privado (HTTP 403); `--apply` los activa justo después de cada cambio (`go-public.md`) | Enmendar la casilla al orden de O7a, o elegir O7b |
| C2 | «los dos secretos de claves de despliegue» | 8 nombres de secreto en 21 repositorios (168), más 8 claves de despliegue | Enmendar la casilla: 8 nombres |
| C3 | «→ los otros 17 componentes →» | 18 (tlania-sounds-es-mx es el 18; 2 + 18 + 2 + 1 = 23) | Enmendar la casilla: 18 |
| C4 | «→ `tlania-repo` y el alojamiento del repositorio de paquetes» | `tlaniapbx/tlania-repo` no existe en GitHub (la API da 404) y `lab/go-public.sh` no lo manejaba | Agregar un paso aparte: crearlo público (o elegir la alternativa de alojamiento en SourceForge) después de tlania-distro. **Corregido en la herramienta (2026-11-27)**: paso 2b de `lab/go-public.sh` (ver `go-public.md`); la creación en sí sigue esperando la respuesta |
| C5 | «`git ls-remote` de cada repositorio igual a los SHA del informe de auditoría» | El informe de auditoría no lista SHA por referencia, y `main` de tlania-distro y de tlaniaPBX se movió después (marcadores de posición e informe de licencias) | Volver a escanear las puntas movidas (P1), tomar la instantánea de esta página como lista aprobada y comparar los digests justo antes de `--apply` |
| C6 | El verificador de la auditoría corre «antes de la presentación» de la pregunta | No ejecutado; casillas de la auditoría abiertas | Ejecutarlo (P2) antes de actuar sobre la respuesta |
| C7 | `go-public.md` «Bloqueos que muestra `--check` hoy»: rama por defecto `debian13`, sounds sin `main` | Obsoleto: los 23 tienen ahora rama por defecto `main`; el único bloqueo es la purga de Actions | Actualizar esa sección |
| C8 | La decisión sobre referencias cubre «las etiquetas de la rc» | Todavía no existe etiqueta rc (P5); cortar rc1 después de la instantánea de congelación rompe P3 | Cortar rc1 primero y luego tomar la instantánea de congelación |

Estado (2026-11-23): C1, C2, C3 y C5 enmendadas en las casillas de publicación de repositorios del
documento de seguimiento; C7 actualizada en `go-public.md` a partir de un `--plan` nuevo de solo
lectura (único bloqueo: la purga de Actions, 422 ejecuciones y 340 artefactos); C4 registrada como
casilla abierta (nada creado). 2026-11-27: C4 corregida en la herramienta: `lab/go-public.sh` maneja
`tlania-repo` como paso propio después de tlania-distro (`--check`/`--plan` muestran «missing → will
be created»; `--apply` lo crea solo tras la puerta de la pregunta y la frase tipada «make 24
repositories public»); probado solo contra el `gh` falso, nada creado en GitHub. La creación sigue
esperando la respuesta. C6 y C8 siguen abiertas.
