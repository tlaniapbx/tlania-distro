<!--
SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->
# Entrega al verificador: auditorías finales antes de hacer públicos los repositorios

Este archivo es la guía de trabajo del verificador independiente de la auditoría previa a la
publicación (riesgo principal: un valor que se pasa por alto no se puede recuperar una vez que los
repositorios son públicos). Quien coordina lanza al verificador con el prompt de la sección 1 y nada
más. El verificador es de solo lectura: nunca escribe en un repositorio, nunca empuja cambios, nunca
cambia una visibilidad, nunca borra una ejecución y nunca toca el laboratorio. Trabaja sobre clones
nuevos hechos para la verificación e informa conteos y disposiciones, no los valores
auditados.

Origen de los comandos: `docs/release/audit-0.1.0-alpha.3.md`, sección «Método (repetible)». En este
archivo no aparece ninguna dirección, nombre de host, token ni nombre de persona; las listas de
términos y de excepciones viven fuera de todo repositorio (`$AUDIT_DIR`).

## 0. Qué se verifica y qué se espera que falle hoy

| Verificación | Familia de comandos | Resultado esperado hoy |
|---|---|---|
| Las puntas y el historial de los 23 repositorios no contienen ningún valor de la lista de términos | `tools/audit-personal-data.sh --rev`, `--history`, `--objects` | Falla hasta que se apliquen las decisiones abiertas de abajo |
| Los metadatos de commits y etiquetas llevan solo la identidad del proyecto y a los autores originales | `git log --all --format=...`, etiquetas anotadas | Espera la decisión O1 (la identidad que queda pública) |
| Contenido binario y capturado revisado | `git log --all --diff-filter=A --name-only`, escaneo de blobs de imagen | Hay que volver a listarlo después de los últimos commits |
| Directorios de capturas revisados archivo por archivo | `docs/baseline/**`, `docs/proxmox-lab.md` y los demás del informe de auditoría | Las disposiciones siguen siendo propuestas |
| Lado externo a git (ejecuciones, artefactos, publicaciones, claves, secretos, hooks) | contadores `gh api` de solo lectura | 695 ejecuciones, 62 artefactos, 1 publicación, 8 claves de despliegue y 168 secretos el 2026-11-29 |
| Tres puertas de licencias | `tools/legal/coherence.py`, `tools/legal/licenses_table_test.sh`, `rename/gate/no_issabel_test.sh` | En verde en las ramas que llevan las correcciones; en verde en `main` después de integrarlas |
| La lista de referencias aprobada es igual al remoto | `git ls-remote` contra la lista de `docs/release/u7-go-public.md` | Espera la decisión por cada referencia |

Decisiones abiertas que deben aplicarse antes de que un resultado limpio sea posible (todas
corresponden al usuario; ver `docs/release/u7-go-public.md`): O1 (identidad), O4 (lista de
excepciones, propuesta no aplicada), el nombre del directorio del laboratorio en tlania-distro (12
líneas), la disposición de cada referencia que lleva valores del laboratorio y qué contenido de
`odd/` se publica. Una ejecución del verificador antes de que se apliquen sirve solo para confirmar
los conteos; debe decirlo y no informar un resultado aprobado.

## 1. Prompt de lanzamiento (complete los tres valores `<...>`)

```
You are the independent verifier of the pre-publication personal-data audit for Tlania 0.1.0 alpha.
Read docs/release/verify-t20.5-handoff.md in <tlania-distro clone> and follow it exactly.
Working directory for fresh clones: <scratch dir outside every repository>.
Audit files (terms, allow list): <$AUDIT_DIR>; read them only through the audit script, never print them.
Return: one verdict per check of section 0 (PASS, FAIL or BLOCKED-BY-DECISION), the observed counts,
and the exact command lines you ran. Do not print, quote or summarise any value that matches a term.
```

El prompt se conserva en inglés, tal como se entrega al verificador.

## 2. Reglas para el verificador

- Clones nuevos de los 23 repositorios desde el remoto bajo prueba, hechos para esta ejecución. No se
  reutilizan los clones de quien coordina.
- El acceso a GitHub son llamadas `gh api` de solo lectura, con una credencial de solo lectura
  entregada por el entorno durante la ejecución. Nunca se imprime la credencial, nunca se pone en un
  argumento y nunca se guarda.
- El script de auditoría imprime conteos por repositorio y una clase de hallazgo; cada hallazgo se
  revisa por su disposición (permitido con un motivo, sustituido por un marcador de posición o
  mantenido en privado) y nunca se copia al informe.
- Nada del informe puede contener una dirección del laboratorio, un nombre de host, una ruta dentro
  de un directorio personal, un token, un número de teléfono ni el nombre de una persona. Se usan los
  marcadores `<lab-host>`, `<reference-vm>`, `<production-pbx>`, `<gateway>`, `<lab-vm-N>`, `<did>`,
  `<phone>`, `<home>`.
- Si un comando no puede ejecutarse (falta una herramienta, no hay acceso), se informa BLOCKED con el
  motivo; no se infiere un resultado.

## 3. Comandos de sondeo

Se ejecutan desde la raíz del espacio de trabajo, con `$AUDIT_DIR/audit-terms.txt` y
`$AUDIT_DIR/audit-allow.txt`.

1. Referencias: `git for-each-ref refs/heads refs/tags refs/remotes/origin` en cada clon nuevo.
   Se deduplican las puntas por árbol.
2. Puntas: `tools/audit-personal-data.sh --rev <repo>/.git <tree> --terms ... --allow ... --label <repo>`
   para cada árbol distinto.
3. Historial: `tools/audit-personal-data.sh --history <repo>/.git --terms ... --allow ... --label <repo>`
   (cada línea agregada en `git log --all -p`).
4. Objetos: `tools/audit-personal-data.sh --objects <repo>/.git --terms ... --label <repo>`
   (cada objeto almacenado). Además se escriben `git log --all --format='COMMIT %h%n%B'` y
   `git for-each-ref refs/tags --format='%(contents)'` en un directorio temporal y se escanean con `--tree`.
5. Sin la lista de excepciones: se repiten 2 y 3 para tlania-distro, tlaniaPBX, tlania-packetbl y
   tlania-security, para contar cada dirección de rango privado en los directorios bajo revisión.
6. Origen: cada hallazgo del historial se atribuye al autor del commit que lo agregó; un valor es
   «propio» cuando ningún commit original lo agregó.
7. Metadatos: `git log --all --format='%an <%ae>%n%cn <%ce>' | sort -u` y el autor de cada etiqueta
   anotada, comparados con los términos. Solo se informan conteos.
8. Binarios: `git log --all --diff-filter=A --name-only` filtrado por
   `png|jpg|jpeg|pcap|sql|tar|gz|tgz|db|sqlite|log|wav`, y cada blob de imagen de
   `git rev-list --all --objects` revisado en busca de bloques de metadatos (`tEXt|iTXt|zTXt|eXIf|XMP`),
   rutas de directorios personales y coincidencias con los términos.
9. Lado de GitHub (solo lectura): por repositorio `repos/{r}` (visibilidad, wiki, pages, página
   principal, bifurcaciones), `actions/runs`, `actions/artifacts`, `issues?state=all`,
   `pulls?state=all`, `releases`, `keys`, `actions/secrets` (solo nombres), `hooks`, `environments`.
   Se escanean las descripciones y el cuerpo de la publicación.
10. Puertas de licencias: `python3 -I tools/legal/coherence.py <workspace>`,
    `bash tools/legal/licenses_table_test.sh` con
    `LICENSES_WORKSPACE=<workspace> LICENSES_REF=origin/main LICENSES_REQUIRE=1`, y
    `bash rename/gate/no_issabel_test.sh`.
11. Referencias aprobadas: `git ls-remote <remote>` de cada repositorio comparado con la lista aprobada
    de `docs/release/u7-go-public.md`.

## 4. Veredicto y corrección

- Un veredicto por cada verificación de la sección 0, con los comandos y conteos que lo respaldan.
- Los bloqueos reciben un único lote de correcciones por parte de quien coordina, que corrige todos los
  bloqueos informados, y después una única revisión limitada a esos bloqueos. Un hallazgo nuevo
  posterior se informa como seguimiento, no como un nuevo barrido completo. Los bloqueos que sigan
  abiertos se convierten en una decisión para el usuario.
- Las formas de sondeo que encontraron algo se agregan como pruebas de regresión en el repositorio
  responsable (primero en rojo), y el informe se adjunta al registro de decisiones del proyecto.
