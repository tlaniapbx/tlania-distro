# Hacer públicos los repositorios (T20.6)

Herramienta: `lab/go-public.sh` (pruebas: `tests/release/go_public_test.sh`). Tarea T20.6 de
`odd/tasks/tlania-debian13/phase-20-publication.md`; borrado de los registros y artefactos de Actions
según L161 (FX-82). Nada de esto se ejecuta sin la autorización U7.

## Orden de uso

1. `lab/go-public.sh --check --token-file <archivo>`: tabla por repositorio (visibilidad, rama por
   defecto, rama `main`, protección de `main`, escaneo de secretos y protección de push, permisos de
   Actions por defecto, claves de despliegue, nombres de los secretos de Actions, ejecuciones y
   artefactos). Termina con código 1 si hay un bloqueo. Solo hace llamadas GET.
2. `lab/go-public.sh --plan --token-file <archivo>`: las llamadas exactas, en orden, sin ejecutarlas.
3. `lab/go-public.sh --purge-actions --token-file <archivo> --i-understand`: vuelve a listar las
   ejecuciones y los artefactos, descarga al archivo (`~/tlania-actions-archive`, modo 0700) lo que
   falte, comprueba que cada id esté en `MANIFEST.tsv` con su sha256 y solo entonces los borra. Pide
   escribir "delete R runs and A artifacts in N repositories".
4. `lab/go-public.sh --apply --token-file <archivo> --i-understand`: pide escribir
   "make N repositories public" (24: los 23 y `tlania-repo`).

El token solo llega a la variable `GH_TOKEN` de cada orden `gh`; nunca aparece en la línea de órdenes
ni en la salida, y el inicio de sesión guardado de `gh` no se usa nunca.

## Token que necesita

Un token de la cuenta `tlaniapbx` (`--check` comprueba que `gh api user` responde `tlaniapbx` y que el
token es administrador de cada repositorio), en un archivo de modo 0600. Cualquiera de los dos tipos:

- **Clásico**: ámbito `repo` (repositorios privados, visibilidad, protección de ramas, claves de
  despliegue, secretos de Actions, ejecuciones y artefactos, Pages y la creación de `tlania-repo`).
  No hace falta `workflow` (no se escribe ningún archivo de flujo), `delete_repo` ni `admin:org`.
- ***Fine-grained***: propietario del recurso `tlaniapbx` y acceso a **todos los repositorios** («All
  repositories»): con «Only select repositories» no puede crear `tlania-repo` (`POST user/repos`), que
  aún no existe y no se puede seleccionar. Permisos de repositorio: `Administration` lectura y
  escritura (visibilidad, escaneo de secretos, protección de `main`, permisos de Actions, claves de
  despliegue, creación), `Secrets` lectura y escritura (nombres y borrado de los secretos de Actions),
  `Actions` lectura y escritura (ejecuciones, registros y artefactos), `Pages` lectura y escritura,
  `Contents` lectura (ramas y contenido de `main` de `tlania-repo`) y `Metadata` lectura.

Es un token de un solo uso para U7: se revoca al terminar. No es `TLANIA_ARTIFACTS_TOKEN` ni la clave de
`deploy`.

## Orden del cambio

tlania-framework, tlania-email_admin (los hermanos que leen las CI de los demás) → los otros
componentes en el orden de `repo/components.list` → tlania-asterisk, tlania-release → tlania-distro
→ `tlania-repo` (paso propio, ver abajo). El script solo escribe en `tlaniapbx/<repositorio de la
lista>` y en `tlaniapbx/tlania-repo`; nunca en otro propietario (D19).

## `tlania-repo` (C4, después de tlania-distro)

El árbol APT se publica con GitHub Pages de `tlaniapbx/tlania-repo` (`docs/release/repository.md`):
el `deploy` de `.github/workflows/release.yml` empuja el árbol de `repo/publish.sh` a su rama `main`,
y Pages lo sirve desde `main`, carpeta `/` (`https://tlaniapbx.github.io/tlania-repo/debian`).

- `--check` y `--plan` lo muestran aparte. Si no existe: «missing → will be created» (no es un
  bloqueo). Si existe: visibilidad, rama `main`, origen de Pages, protección y los dos estados de
  escaneo. Bloqueos: no pertenece a `tlaniapbx` (propietario/nombre que responde la API), es un fork,
  el token no es administrador, una rama distinta de `main`, Pages desde otra rama o carpeta o
  construido por un flujo (`build_type` distinto de `legacy`), no se puede leer (cualquier error HTTP
  que no sea 404: se muestra como bloqueo, nunca como «missing»), o contenido en `main` fuera del
  árbol APT (`.nojekyll`, `debian`, `index.html`, `manifests`,
  `release-manifest.txt[.asc]`, `tlania-archive-keyring.{asc,pgp,pgp.sha256}`; `debian` y
  `release-manifest.txt` obligatorios).
- Mientras falten `main`, Pages o la protección de `main`, `--check` añade «PENDING
  (Pages/protection)» a su línea y a la línea final `check:` (no es un bloqueo), y la última línea de
  `--apply` dice «tlania-repo PENDING (Pages/protection): re-run --apply after the first release
  deploy» en lugar de «tlania-repo complete».
- `--apply`, paso 2b, detrás de la misma compuerta U7 (`--i-understand` y el texto "make 24
  repositories public"): si falta, lo crea público y vacío (`gh api -X POST user/repos -f
  name=tlania-repo -F private=false -F auto_init=false`; sin commit inicial porque el primer `deploy`
  con `first_release: true` exige el repositorio vacío) y lo lee de vuelta (propietario, no fork,
  público); si existe privado, lo hace público. Enseguida, escaneo de secretos y protección de push.
  Pages (`{"build_type":"legacy","source":{"branch":"main","path":"/"}}`: construido desde la rama,
  no por un flujo de Actions) y la protección de `main` necesitan que `main`
  exista: hasta el primer `deploy` esperan, y una nueva ejecución de `--apply` después de ese
  `deploy` los aplica y los lee de vuelta. Sin cambios pendientes no escribe nada.
- Su clave de despliegue (la credencial de escritura del `deploy`, `TLANIA_REPO_DEPLOY_KEY`) no se
  borra: el paso 3 solo recorre los 23 repositorios y solo borra los 8 secretos hermanos por nombre.
- El secreto `TLANIA_REPO_DEPLOY_KEY` debe ser un **secreto del entorno `release`** de `tlania-distro`,
  nunca un secreto del repositorio (lo usa solo el trabajo `deploy`, que corre en ese entorno; cómo
  crear la clave y el secreto: `docs/release/repository.md`, «Credencial de escritura de `deploy`»).
  Si `--check` lo encuentra como secreto del repositorio en `tlania-distro`, es un bloqueo: «BLOCKER:
  TLANIA_REPO_DEPLOY_KEY is a repository secret; it must be an environment secret of environment
  release only». Se crea como secreto del entorno, se borra a mano el del repositorio y se vuelve a
  ejecutar. Los secretos de entorno no aparecen en la lista que lee el script
  (`repos/…/actions/secrets`).
- Paso 4: también clon anónimo y HTTP 200 de `tlania-repo` (un clon vacío es válido).

## Protecciones: justo después de cada cambio (T20.6, corregido en L179)

En una cuenta gratuita, un repositorio privado no admite protección de rama ni escaneo de secretos:
la API responde HTTP 403 ("Upgrade to GitHub Pro or make this repository public") y
`security_and_analysis` es `null` (comprobado el 2026-11-23 en los 23 repositorios). Por eso
`--apply` hace antes del cambio solo lo posible en privado (permisos de Actions `contents: read`, sin
aprobación de pull requests por Actions; los 23 ya los tienen) y, para cada repositorio, justo después
de hacerlo público y antes de pasar al siguiente: escaneo de secretos y protección de push
habilitados, protección de `main` (sin push forzado, sin borrado, también para administradores), y
lectura de comprobación. Mientras dura el congelamiento no hay pushes, así que la ventana sin
protección de push no recibe contenido nuevo.

## Después del cambio

Cuando todos son públicos se borran las claves de despliegue y los 8 secretos hermanos, por nombre
exacto: `TLANIA_FRAMEWORK_DEPLOY_KEY`, `TLANIA_EMAIL_ADMIN_DEPLOY_KEY`,
`TLANIA_CONFIG_HELPERS_DEPLOY_KEY`, `TLANIA_SYSTEM_DEPLOY_KEY`, `TLANIA_TLANIAPBX_DEPLOY_KEY`,
`TLANIA_PBX_DEPLOY_KEY`, `TLANIA_REPORTS_DEPLOY_KEY` y `TLANIA_AGENDA_DEPLOY_KEY` (ocho claves en
total; los mismos ocho nombres de secreto en 21 repositorios, 168 secretos). Ningún otro secreto
acabado en `_DEPLOY_KEY` se borra, y nunca `TLANIA_REPO_DEPLOY_KEY`; la CI
vuelve sola al clonado HTTPS de los hermanos cuando la clave está vacía (`.github/workflows/deb13.yml`,
función `sibling`). Al final, por repositorio: `git -c credential.helper= clone --depth 1` sin credenciales ni configuración global, y
HTTP 200 sin autenticar. Una nueva ejecución de la CI en `main` y el `InRelease` publicado se
comprueban aparte (T20.6, última casilla).

## Bloqueos que muestra `--check` hoy (2026-11-23)

Salida de `lab/go-public.sh --plan` (solo GET), leída el 2026-11-23 (después de L178):

- Los 23 repositorios son privados, con rama por defecto `main`, rama `main` presente y permisos de
  Actions `read` (el cambio de `main` de T19.1, L174, ya está hecho).
- Único bloqueo, en los 23: ejecuciones y artefactos de Actions sin borrar (422 ejecuciones y 340
  artefactos en total; la CI sigue añadiendo ejecuciones). Se resuelve con `--purge-actions`.
- Pendiente después del cambio, no es bloqueo: 8 claves de despliegue y 168 secretos `*_DEPLOY_KEY`
  (8 nombres en 21 repositorios; tlania-sounds-es-mx y tlania-distro no tienen ninguno).
