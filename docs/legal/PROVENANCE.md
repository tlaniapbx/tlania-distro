# Procedencia

No es asesoría legal. Registra de dónde proviene cada repositorio de Tlania para poder rastrear la cadena de licencias.

## 1. Qué se registra por repositorio

Proyecto y URL de upstream, rama de upstream, commit del punto de bifurcación, fecha de importación, licencia original (según lo declaran los archivos de upstream) y la evidencia (ruta:línea o comando). Los valores desconocidos se escriben `NOASSERTION`; nunca se adivinan.

Reglas de evidencia:
- El punto de bifurcación se obtiene con `git merge-base` contra la rama de upstream descargada. No se descargan localmente referencias `upstream/*`, por lo que por ahora los puntos de bifurcación no se pueden calcular sin conexión.
- El historial se reescribió una vez antes de esta auditoría (filter-repo, decisión del proyecto), por lo que las fechas del primer commit son solo indicativas.
- Fecha de importación: la fecha del primer commit del repositorio, salvo que exista un mejor registro.

## 2. Repositorios derivados de Issabel (19)

El upstream es `https://github.com/IssabelFoundation/<upstream repo>`. Rama de upstream predeterminada: `master`, salvo donde lo indiquen las notas del mantenedor. El "primer commit" proviene del historial local.

| Repo de Tlania | Repo de upstream | Rama de upstream | Commit del punto de bifurcación | Primer commit (local) | Licencia original (decide el texto de la cabecera) |
|---|---|---|---|---|---|
| tlania-framework | framework | NOASSERTION | NOASSERTION | 2017-05-18 | por archivo; GPL-2.0-only / GPL-2.0-or-later / LGPL-3.0+, MIT y OFL-1.1 incluidas (*vendored*) |
| tlania-pbx | pbx | NOASSERTION | NOASSERTION | 2017-05-19 | por archivo |
| tlania-control-panel | panel-issabel5 | NOASSERTION | NOASSERTION | 2024-04-15 | por archivo |
| tlaniaPBX | issabelPBX | NOASSERTION | NOASSERTION | 2017-10-20 | por archivo; linaje de FreePBX 2.x, 5 módulos AGPL-3.0 |
| tlania-system | system | NOASSERTION | NOASSERTION | 2017-05-19 | por archivo |
| tlania-security | security | NOASSERTION | NOASSERTION | 2017-05-19 | por archivo |
| tlania-reports | reports | NOASSERTION | NOASSERTION | 2017-05-19 | por archivo |
| tlania-email_admin | email_admin | NOASSERTION | NOASSERTION | 2017-05-19 | por archivo |
| tlania-endpointconfig2 | endpointconfig2 | NOASSERTION | NOASSERTION | 2017-05-31 | por archivo |
| tlania-agenda | agenda | NOASSERTION | NOASSERTION | 2017-05-31 | por archivo |
| tlania-my_extension | my_extension | NOASSERTION | NOASSERTION | 2017-05-31 | por archivo |
| tlania-extras | extras | NOASSERTION | NOASSERTION | 2017-05-31 | por archivo |
| tlania-firstboot | firstboot | NOASSERTION | NOASSERTION | 2017-05-26 | por archivo; contradicción entre README y NOTICE (incidente) |
| tlania-storage | storage | NOASSERTION | NOASSERTION | 2018-12-01 | por archivo |
| tlania-portknock | portknock | NOASSERTION | NOASSERTION | 2017-06-02 | por archivo; contradicción (incidente) |
| tlania-prosody-auth | prosody-auth | NOASSERTION | NOASSERTION | 2018-07-06 | por archivo; contradicción (incidente) |
| tlania-geoip | geoip | NOASSERTION | NOASSERTION | 2021-04-02 | por archivo; partes GPL-2.0-or-later e ISC |
| tlania-packetbl | packetbl | NOASSERTION | NOASSERTION | 2020-05-11 | fuentes "version 2 ... any later version"; LICENSE v3 frente a COPYING v2 (incidente) |
| tlania-config_helpers | config_helpers | NOASSERTION | NOASSERTION | 2023-10-09 | por archivo; contradicción (incidente) |

Los valores de rama de upstream son NOASSERTION hasta que se descarguen las referencias; las notas del espacio de trabajo indican que las ramas predeterminadas de upstream son `master` (y `main` para config_helpers y panel-issabel5), por verificar con `git ls-remote` tras la autorización.

## 3. Repositorios de origen Tlania (4)

Sin upstream. Todos los commits son del autor de Tlania.

| Repo | Origen | Creado | Notas |
|---|---|---|---|
| tlania-asterisk | Empaquetado Debian de Asterisk (proyecto Asterisk de upstream, GPL-2.0-only con excepción de enlazado/protocolos) | 2026-11-21 | El código fuente de upstream no está incluido en el historial; registre la versión de Asterisk y la URL de la fuente en debian/copyright |
| tlania-distro | Construcción, documentación y herramientas originales de Tlania | 2026-11-21 | Mixto: contiene recursos de prueba de terceros incluidos (*vendored*); véase el inventario de terceros |
| tlania-release | Herramientas de publicación originales de Tlania | 2026-11-21 | debian/copyright GPL-3.0-or-later |
| tlania-sounds-es-mx | Locuciones de sonido empaquetadas por Tlania | 2026-11-22 | Licencias mixtas (CC-BY-SA-3.0 y GPL-2.0-only según debian/copyright); el material multimedia nunca es GPL de forma automática; falta registrar la fuente de las grabaciones |

## 4. Mantenimiento

- Cuando se descarguen las referencias de upstream (requiere autorización explícita), complete la rama y el punto de bifurcación con `git merge-base` y reemplace NOASSERTION.
- Toda importación posterior de código de upstream registra una nueva fila: proyecto, rama, commit, fecha, licencia y archivos afectados.
- Las contradicciones halladas al registrar la procedencia pasan al registro de incidentes; este archivo solo indica lo que se sabe.
