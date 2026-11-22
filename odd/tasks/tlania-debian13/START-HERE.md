# EMPIECE AQUÍ — retomar el trabajo de Tlania (Debian 13) en una sesión nueva

## 1. Qué leer, en este orden
1. `tlania-distro/odd/tasks/tlania-debian13.md` — el índice: specs S1-S17, aceptación A1-A9, trabajo heredado, decisiones D22-D48, tablero de avance, "Needs the user", registro de riesgos, Log. Leer hasta `## Log` y después las últimas entradas del log y el "Resume point".
2. El archivo de la primera fase cuyo Status no sea `done` en el tablero: `tlania-distro/odd/tasks/tlania-debian13/phase-NN-*.md`.
3. `/home/desarrollo/github/Tlania/CLAUDE.md` (reglas del espacio de trabajo), `tlania-distro/docs/proxmox-lab.md` y `/home/desarrollo/github/proxmox/CLAUDE.md` (reglas del laboratorio, antes de cualquier llamada al laboratorio).
4. Hechos: `tlania-distro/docs/debian/research-2026-11-21.md`, `docs/debian/el-assumptions-inventory.md`, `docs/debian/spikes/*.md`.
Regla para retomar: la primera casilla `- [ ]` sin marcar de la primera tarea sin terminar es donde se continúa. Antes de fiarse de una casilla, conciliarla con la realidad (estado de git de los repositorios, lo que existe en el laboratorio). `tlania-distro/odd/tasks/tlania-distro.md` y su carpeta `tlania-distro/` son historial (línea AlmaLinux 10).

## 2. Rutas
| Qué | Ruta |
|---|---|
| Espacio de trabajo (22 repositorios) | `/home/desarrollo/github/Tlania/` |
| Índice del plan / archivos de fase | `tlania-distro/odd/tasks/tlania-debian13.md` / `tlania-distro/odd/tasks/tlania-debian13/` |
| Regeneración del tablero | `python3 -I tlania-distro/tools/plan-board.py` (ejecutar desde `tlania-distro/odd/tasks/`) |
| Copia de respaldo del plan (actualizar después de cada fase) | `/home/desarrollo/tlania-lab/plan-backup/` |
| Espacio de trabajo del laboratorio (documentos, recetas, reglas duras) | `/home/desarrollo/github/proxmox/` |
| Estado del laboratorio para este trabajo (direcciones de los invitados, claves; nunca en un repositorio) | `/home/desarrollo/tlania-lab/d13/lab-guests.env`, `/home/desarrollo/tlania-lab/keys/lab/` |
| Instrucciones compartidas para subagentes | `/home/desarrollo/tlania-lab/d13/` |
| Pilas de Docker (necesitan `sudo docker`) | `tlania-distro/docker/` (`deb-build/`, `base-deb13/`; las imágenes EL son la línea congelada) |
| Antiguo espacio de trabajo de Issabel (archivo congelado) | `/home/desarrollo/github/PBX/` |

## 3. Ramas y etiquetas
- Rama de trabajo: `debian13` en los 19 repositorios de componentes, tlania-asterisk y tlania-release; tlania-distro en `main`.
- `main` de los repositorios de código contiene el código renombrado (avanzada con fast-forward el 2026-11-21, D48) y recibe `debian13` en cada punto de control (`deb13-ported`, `deb13-packaged`, rc).
- Etiquetas de archivo, no líneas de trabajo: `el10-final`, `el10-bridge-final`, `main-before-rename`, `pre-rename`, `pre-rename-packaged`.

## 4. Acceso
- GitHub: cuenta `tlaniapbx`, token en la variable de entorno `GITHUB_API_KEY` (no `GH_TOKEN`); push mediante el asistente de credenciales de un solo uso (comando en `Tlania/CLAUDE.md`); `fetch` necesita el mismo asistente (repositorios privados).
- Laboratorio: `source ~/tlania-lab/pve.env` → `pve_auth_header` (token de la API) y `pve_ssh "<cmd>"`. Solo los VMID de prueba 200–249; nunca las VM 100–199 ni los CT 9000–9001; solo un agente a la vez crea o destruye invitados del laboratorio, con VMID asignados por el orquestador.
- Nunca: la PBX de producción ni la pasarela (direcciones en las reglas del laboratorio); la antigua VM de referencia está retirada y nada apunta a ella; una llamada a la RTPC solo con el número y la autorización del usuario.
- Los secretos nunca en argv, en un repositorio ni en un registro.

## 5. Cómo ejecutarlo (ODD + subagentes, D39)
- El orquestador coordina y es dueño de los push de git, del tablero y de la asignación del laboratorio. Subagentes en paralelo para unidades independientes: workers de spikes, redactores por grupo de repositorios, workers de construcción/instalación, planificadores; cada prompt lleva la referencia a la spec, "leer el índice hasta `## Log`", `## Allowed edit surfaces`, los invariantes, la política de pruebas primero y el ejecutor de pruebas, los comandos de `## Verification` y el bloque de cierre de Key Learnings.
- Los archivos compartidos tienen un solo responsable (esqueleto de CI, guía de empaquetado, capa de plataforma); una comprobación de costura después de cada lote paralelo.
- Después de cada tarea: marcar las casillas con una línea de evidencia, regenerar el tablero, agregar una línea al Log; después de cada commit de unidad de trabajo, ejecutar `gentle-ai review assess` (escalados y verificadores listados en el índice).
- Commits: Conventional Commits, autor Evert, sin líneas de atribución a IA. Inglés para el código y la documentación para desarrolladores, español para los README y el manual.

## 6. Dónde debe detenerse la ejecución
| Punto | Motivo |
|---|---|
| T20.5 | qué referencias de git pasan a ser públicas (el historial contiene direcciones del laboratorio): el usuario decide por referencia |
| T20.6 (U7) | hacer públicos los repositorios necesita la autorización explícita del usuario |
| T19.4 | cualquier prueba con la RTPC necesita el número y la autorización del usuario (por defecto: ninguna) |
| Comunicación a IssabelFoundation del bypass de pbxapi | de cara al exterior, a la espera de la autorización del usuario |
Todo lo demás continúa sin preguntar (decidir, registrar y aplicar).
