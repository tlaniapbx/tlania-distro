# Política de distribución de código fuente de la ISO de Tlania

Estado: descripción de lo que existe hoy más las piezas que faltan. No es asesoría legal y no certifica el cumplimiento. Los campos desconocidos son `NOASSERTION`. Documentos complementarios: `docs/legal/ISO-LICENSE-COMPLIANCE.md`, `reports/license-audit/iso-packages.csv`.

## 1. Principio

Enlazar al sitio web de upstream no satisface por sí solo la GPL/LGPL. Quien distribuye un binario debe (a) entregar con él el código fuente correspondiente, o (b) hacer una oferta escrita válida (GPLv2 s3(b), GPLv3 s6(b)), o (c) en la distribución por red, ofrecer acceso equivalente al código fuente desde el mismo lugar (GPLv3 s6(d), último párrafo de GPLv2 s3). Se requiere el código fuente de la versión exacta que se distribuye, no el de una posterior.

## 2. Lo que existe

| Mecanismo | Cubre | Evidencia | Valoración |
|---|---|---|---|
| Paquetes fuente en la suite APT (`.dsc` + tarballs) | Binarios de Tlania | `docs/release/repository.md` (sección «Disponibilidad de fuentes»); `repo/collect.sh` rechaza un `.deb` sin `.dsc` | Código fuente real, en el mismo lugar que los binarios; `deb-src` está deshabilitado por defecto (`repository.md:251`) |
| Repositorios git en la etiqueta `TLANIA_TAG` | Componentes de Tlania | `iso/sources-list.sh` (comentario de cabecera), `repo/components.list` | Complementario |
| `SOURCES.md` en la ISO | Cada fila de `packages.tsv` | `iso/sources-list.sh` | Solo enlaces; las filas de Debian apuntan a sources.debian.org y snapshot.debian.org en la versión exacta |
| `packages.tsv`, SBOM SPDX | Identificación de versiones | `iso/sbom.sh` | Identifica el paquete fuente y la versión; las licencias son NOASSERTION |
| Oferta escrita, 3 años | Binarios de Debian en la ISO | `LEGAL.md` (sección «Oferta de código fuente») (texto en español, remite a GPLv2 3(b)) | Presente en el repositorio, no en la ISO ni en `SOURCES.md` |
| Fuentes de Asterisk fijadas | `tlania-asterisk` | `tlania-asterisk/sources/tlania-asterisk.sha256`, `sources/get-orig.sh` | Tarballs orig sin cambios y con SHA-256 verificado; un parche quilt |
| Oferta de red AGPL | cinco módulos de tlaniaPBX | `LEGAL.md` (sección «Módulos AGPL y aviso de la sección 13») | Enlace en el pie en tiempo de ejecución, fuera de la ISO |

## 3. Obligaciones por familia de licencia

| Familia | Requerido para la ISO | Cumplido actualmente | Falta |
|---|---|---|---|
| GPL-2.0-only / -or-later | Código fuente correspondiente u oferta válida; copia de la licencia; avisos | Texto de la oferta; archivos de licencia y avisos en los paquetes | La oferta no se entrega en la ISO; no hay medio con el código fuente (brechas 1 a 3 de la sección 5) |
| GPL-3.0-or-later | Lo mismo, más las condiciones de s6 para el método elegido; sin restricciones adicionales | Lo mismo | El método (6b frente a 6d) no está documentado |
| LGPL-2.1 / 3.0 | Código fuente (como arriba), reenlazado permitido, texto de la licencia | Cubierto solo por la oferta | No se enumera por paquete |
| AGPL-3.0 | Los usuarios de red reciben el código fuente (s13) | Enlace en el pie de la interfaz de administración | Aplica solo a los módulos modificados |
| Excepción de Asterisk | Conservar el texto de la excepción; declaración sobre AMI/AGI/ARI | `tlania-asterisk/debian/copyright` | Revisar el fundamento del enlazado con OpenSSL |
| CC-BY-SA-3.0 | Atribución, URI de la licencia, compartir igual | `debian/copyright` | Los archivos de créditos de los sonidos no se auditaron |
| Permisivas | Conservar los avisos | `THIRD_PARTY.md`, `debian/copyright` | Los avisos del cierre de Debian dependen de los archivos de copyright de Debian (brecha 7) |
| Firmware no libre | Términos del fabricante | Ninguno registrado | Inventario y avisos (brecha 5) |

## 4. Política (propuesta, por aprobar por el titular y el asesor legal)

1. Cada publicación de la ISO publica, junto con la ISO y durante al menos tres años después de la última distribución de esa versión: `packages.tsv`, `netinst-packages.tsv`, `SOURCES.md`, el SBOM SPDX y el registro de construcción que indica la marca de tiempo del snapshot.
2. El texto de la oferta escrita se copia en la raíz de la ISO (por ejemplo, `SOURCE-OFFER.txt`) y en `SOURCES.md`, en inglés con el texto en español al lado. Actualmente solo `LEGAL.md` lo tiene.
3. Para cada publicación se conserva un paquete de código fuente o un espejo de las versiones exactas de Debian de `packages.tsv` (dsc, orig, tarballs de debian, del snapshot fijado), de modo que la oferta no dependa de la disponibilidad de snapshot.debian.org. Esto no existe hoy. Una ISO de código fuente o un archivo `deb-src` del cierre de Debian es el equivalente habitual.
4. `netinst-packages.tsv` incorpora una columna de paquete fuente para que `SOURCES.md` cubra el contenido de netinst y `/firmware`.
5. `deb-src` para `tlania-13-testing` y `tlania-13` queda documentado como el canal principal de código fuente de Tlania; se considera habilitarlo por defecto.
6. Los paquetes de firmware no libre se listan en una sección dedicada de `SOURCES.md`/`LEGAL.md` con las rutas de sus textos de licencia.
7. Una verificación de cierre comprueba que `/usr/share/doc/<pkg>/copyright` exista para cada paquete instalado y que ningún `path-exclude` de dpkg lo elimine.
8. Los archivos modificados de Tlania conservan los avisos originales; los tarballs orig de Asterisk permanecen idénticos byte a byte con el SHA-256 fijado.

## 5. Brechas (resumen; detalles y ruta:línea en la sección 7 de ISO-LICENSE-COMPLIANCE.md)

1. No hay código fuente en la ISO y se depende de sitios de terceros.
2. La oferta no está en la ISO.
3. No hay paquete de código fuente ni `deb-src` para el cierre de Debian.
4. Los paquetes de netinst no tienen mapeo a su código fuente.
5. El firmware no libre no está inventariado.
6. Los datos de licencia son NOASSERTION en el SBOM.
7. La conservación de los archivos de copyright no se ha probado.
8. No hay un `packages.tsv` de una publicación real en el árbol.

## 6. Puntos que requieren revisión legal

- Suficiencia de un enfoque de enlace más oferta cuando el archivo que aloja el código fuente es de un tercero.
- Duración y redacción de la oferta escrita; la distribución comercial excluye GPLv2 3(c).
- Términos de redistribución de `intel-microcode`, `amd64-microcode` y el árbol `/firmware` de netinst.
- Excepción de enlazado de Asterisk con OpenSSL de Debian; paquete del módulo DAHDI.
- Términos comerciales y de redistribución de ElevenLabs para el conjunto de voces es-MX.
- Redacción de la marca: "Tlania is an independent distribution based on Debian, not endorsed by Debian" frente a la redacción actual de `NOTICE:8-9`.
