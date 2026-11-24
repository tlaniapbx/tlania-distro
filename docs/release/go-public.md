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
   "make N repositories public".

El token solo llega a la variable `GH_TOKEN` de cada orden `gh`; nunca aparece en la línea de órdenes
ni en la salida, y el inicio de sesión guardado de `gh` no se usa nunca.

## Orden del cambio

tlania-framework, tlania-email_admin (los hermanos que leen las CI de los demás) → los otros
componentes en el orden de `repo/components.list` → tlania-asterisk, tlania-release → tlania-distro.
El script solo escribe en `tlaniapbx/<repositorio de la lista>`; nunca en otro propietario (D19).
`tlania-repo` y el alojamiento de T16.2 no forman parte de esta herramienta; `tlaniapbx/tlania-repo`
todavía no existe en GitHub y queda como punto abierto de T20.6/T20.7 (L179).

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

Cuando todos son públicos se borran las claves de despliegue y los secretos `*_DEPLOY_KEY`
(ocho claves en total; los mismos ocho nombres de secreto en 21 repositorios, 168 secretos); la CI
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
