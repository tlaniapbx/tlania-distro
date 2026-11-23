# Cómo contribuir a Tlania

Gracias por su interés. Este documento aplica a `tlania-distro` y a todos los repositorios de
componentes (`tlania-framework`, `tlaniaPBX`, `tlania-pbx` y los demás), que apuntan aquí.

## Ruta rápida

1. Cree una rama desde `main` con un nombre corto que diga qué cambia (`fix/backup-restore`).
2. Escriba primero la prueba que falla, luego el cambio que la hace pasar.
3. Corra las pruebas del repositorio (ver [Pruebas](#pruebas)).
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
| Cambios que rompen compatibilidad | `!` después del tipo y una línea `BREAKING CHANGE:` en el cuerpo |
| Tamaño | Pull requests pequeños y enfocados (alrededor de 400 líneas); un cambio grande se parte en varios |

## Pruebas

Todo cambio de comportamiento llega con su prueba. Primero se ve fallar la prueba y después se
escribe la corrección.

- Las pruebas de cada repositorio están en `tests/` (`*_test.php`, `*_test.sh`, `check*.sh`,
  `test_*.py`, `*_test.lua`).
- La CI corre `.github/ci/deb13.sh` en un contenedor `debian:13`: construye el paquete con
  `dpkg-buildpackage`, lo revisa con lintian, lo instala y corre todas las pruebas como usuario
  sin privilegios. Puede correrla igual en su equipo, desde el directorio que contiene el
  repositorio y sus repositorios hermanos:
  `docker run --rm --privileged -v "$PWD:/w" -w /w/<repositorio> debian:13 bash .github/ci/deb13.sh`.
- Las pruebas no deben depender de herramientas que solo existan en su equipo ni de acceso a la
  red, salvo las que lo declaran en `.github/ci/skip`.
- El código PHP debe funcionar con PHP 8.4, la versión de Debian 13.
- Los cambios del entorno Docker de `tlania-distro` se verifican con `make -C docker smoke`.

Cómo está hecha Tlania, cómo se construye toda la distribución (paquetes, repositorio, ISO) y qué
prueba corre dónde: [docs/desarrollo.md](docs/desarrollo.md). Para tocar `debian/`:
[guía de empaquetado](docs/debian/packaging-guide.md).

## Versión con soporte

Mientras Tlania sea alfa solo existe el canal de pruebas `tlania-13-testing`: los cambios se
hacen sobre `main` y llegan en la siguiente versión de ese canal. No hay ramas de mantenimiento de
versiones anteriores.

## Idioma

| Qué | Idioma |
|---|---|
| Código, comentarios, mensajes de commit, nombres de pruebas | Inglés |
| README, manual y documentación para usuarios | Español |

## Licencia de las contribuciones

Cada repositorio conserva su licencia (ver su `LICENSE` y su `NOTICE`). Al contribuir acepta que
su aporte se distribuya bajo la licencia del archivo que modifica; el código nuevo de Tlania es
GPL-3.0-or-later. No cambie ni borre las cabeceras de copyright ni de licencia existentes.
