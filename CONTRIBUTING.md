# Cómo contribuir a Tlania

Gracias por su interés. Este documento aplica a `tlania-distro` y a todos los repositorios de
componentes (`tlania-framework`, `tlaniaPBX`, `tlania-pbx` y los demás), que apuntan aquí.

## Ruta rápida

1. Cree una rama desde `main` con un nombre corto que diga qué cambia (`fix/backup-restore`).
2. Escriba primero la prueba que falla y luego el cambio que la hace pasar.
3. Ejecute las pruebas del repositorio (ver [Pruebas](#pruebas)).
4. Haga commits con [Conventional Commits](https://www.conventionalcommits.org/).
5. Abra un pull request hacia `main` y espere a que la CI quede en verde.

Las vulnerabilidades no se reportan con issues ni pull requests públicos: siga
[SECURITY.md](SECURITY.md).

## Ramas y commits

| Tema | Regla |
|---|---|
| Rama principal | `main`. Después de la versión 1.0 está protegida: solo recibe pull requests con la CI en verde, sin force-push |
| Ramas de trabajo | Una rama por cambio, desde `main` |
| Mensajes de commit | Conventional Commits: `tipo(alcance): resumen`, por ejemplo `fix(backup): restore the voicemail folder` |
| Tipos usuales | `feat`, `fix`, `docs`, `test`, `refactor`, `ci`, `build`, `chore` |
| Cambios que rompen la compatibilidad | `!` después del tipo y una línea `BREAKING CHANGE:` en el cuerpo |
| Tamaño | Pull requests pequeños y enfocados (alrededor de 400 líneas); un cambio grande se divide en varios |

## Pruebas

Todo cambio de comportamiento llega con su prueba. Primero se comprueba que la prueba falla y
después se escribe la corrección.

- Las pruebas de cada repositorio están en `tests/` (`*_test.php`, `*_test.sh`, `check*.sh`,
  `test_*.py`, `*_test.lua`).
- La CI ejecuta `.github/ci/deb13.sh` en un contenedor `debian:13`: construye el paquete con
  `dpkg-buildpackage`, lo revisa con lintian, lo instala y ejecuta todas las pruebas como usuario
  sin privilegios. Puede ejecutarla igual en su equipo, desde el directorio que contiene el
  repositorio y sus repositorios hermanos:
  `docker run --rm --privileged -v "$PWD:/w" -w /w/<repositorio> debian:13 bash .github/ci/deb13.sh`.
- Las pruebas no deben depender de herramientas que solo existan en su equipo ni de acceso a la
  red, salvo las que lo declaran en `.github/ci/skip`.
- El código PHP debe funcionar con PHP 8.4, la versión de Debian 13.

### Pruebas de `tlania-distro`

`tlania-distro` no construye ningún paquete ni tiene `.github/ci/deb13.sh`: contiene los scripts
que construyen el repositorio APT y la ISO, el laboratorio y la documentación. Sus pruebas son los
`*_test.sh` de `tests/`, `iso/tests/`, `lab/tests/`, `netinstall/tests/` y `repo/tests/`, y
necesitan herramientas de Debian (`dpkg-deb`, `apt`). Ejecútelas en la imagen de construcción,
desde la raíz del repositorio:

```sh
docker build -t tlania/deb-build:13 docker/deb-build
docker run --rm -v "$PWD:/w:ro" -w /w tlania/deb-build:13 bash iso/tests/closure_test.sh
```

La CI propia (`.github/workflows/distro.yml`) ejecuta todas las que no necesitan red, QEMU,
Docker ni una ISO, además de ShellCheck. Localmente:
`docker run --rm -v "$PWD:/w:ro" -w /w debian:13 bash .github/ci/distro-tests.sh --install`
(las que omite, con su motivo, están en `.github/ci/distro-skip`).

Algunas piden argumentos, red o Docker (por ejemplo `iso/tests/iso_layout_test.sh ISO NETINST`);
el README de cada directorio lo indica. Los cambios del entorno Docker de pruebas se verifican
levantando la pila (`make -C docker debs`, `make -C docker deb`, `make -C docker up`) y ejecutando
`make -C docker smoke` ([docker/README.md](docker/README.md)).

Cómo está hecha Tlania, cómo se construye toda la distribución (paquetes, repositorio, ISO) y qué
prueba se ejecuta dónde: [docs/desarrollo.md](docs/desarrollo.md). Para modificar `debian/`:
[guía de empaquetado](docs/debian/packaging-guide.md).

## Versión con soporte

La versión admitida es Tlania 0.1.0 alfa sobre Debian 13, publicada en la suite de pruebas
`tlania-13-testing` (la suite estable `tlania-13` aún no está habilitada). Mientras Tlania sea
alfa solo existe ese canal: los cambios se hacen sobre `main` y llegan en la siguiente versión de
ese canal. No hay ramas de mantenimiento de versiones anteriores.

## Idioma

Regla general: los identificadores del código van en inglés; los comentarios del código y toda la
documentación van en español (es-MX, trato de «usted»); los mensajes de commit y los títulos de
pull request van en inglés.

Esto incluye los comentarios de scripts, archivos de configuración, empaquetado Debian y
Makefiles. En los comentarios se traduce la descripción, no las directivas de herramientas
(`# shellcheck disable=`, `# noqa`, `// phpcs:ignore`) ni las etiquetas de docblock (`@param`,
`@return`): esas se conservan tal cual.

| Qué | Idioma |
|---|---|
| Identificadores del código (nombres de variables, funciones, clases, archivos, claves de configuración) | Inglés |
| Comentarios del código, README, manual y documentación | Español (es-MX, tono profesional neutro, trato de «usted») |
| Mensajes de commit y títulos de pull request (Conventional Commits) | Inglés |
| Nombres de las pruebas | Inglés (son identificadores) |
| Todo lo que ve el usuario (mensajes de la interfaz, avisos, notificaciones y mensajes de voz) | Español (es-MX): Tlania es una distribución mexicana |

No se traducen las cabeceras SPDX, los textos oficiales de licencias, los comandos, las rutas, los
nombres de archivo ni el código de terceros incluido. Los términos técnicos que en español se
usan en inglés (por ejemplo *preseed*, *trunk*, *commit*) pueden quedarse en inglés.

## Licencia de las contribuciones

Cada repositorio conserva su licencia (ver su `LICENSE` y su `NOTICE`). Al contribuir acepta que
su aporte se distribuya bajo la licencia del archivo que modifica; el código nuevo de Tlania es
GPL-3.0-or-later. No cambie ni borre las cabeceras de copyright ni de licencia existentes.
