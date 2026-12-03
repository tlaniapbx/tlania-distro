# Salida DNS de un invitado de la rc2 instalado, durante la batería

- Candidata de versión: etiqueta `tlania-0.1.0-alpha.3-rc2`; ISO `tlania-0.1.0-alpha.3-rc2-lab-only-amd64.iso`,
  sha256 `eb8e6dd6ddb6f4a04d31bfa8ca02549eeb9577ee15c6e66be922085174682e67` (primera ejecución desde cero;
  Proxmox verificó la suma al subirla; `t19.1b/iso-installed.txt`)
- Invitado: VM 204 (UEFI, tipo de CPU `host`), instalada de forma desatendida desde esa ISO (`lab-logs/install-204.log`,
  `t19.3/install-204/summary.txt`: verificaciones `RESUMEN: PASS=44 FAIL=0`, resultado VERDE), capturada desde el
  snapshot `installed` el 2026-11-28T08:14:05Z
- Herramienta: `lab/pve-egress.sh` con la lista de permitidos `lab/egress-allow-t19.3.txt`;
  fuentes de las pruebas `tests-ref tlania-0.1.0-alpha.3-rc2` (tlania-distro `a43b0f7`, tlaniaPBX `b8e185d`,
  tlania-security `9170da3`)
- PSTN=0. Raíz de la evidencia: `~/tlania-lab/d13/runs/rc2/` (en la máquina constructora, no en este
  repositorio); los archivos de abajo son relativos a ella. Aquí no se escriben direcciones ni el nombre de
  host del propio invitado.

## Suites ejecutadas durante la captura

De `t19.3/egress.txt` (suites `pages funca funcb battery`, etapas de la batería
`setup 00 01 02 03 04 05 06 11 10 09`):

| Suite | Línea de resumen | Veredicto |
|---|---|---|
| Páginas | `RESUMEN: PASS=84 FAIL=0` | PASS |
| Funcional A | `RESUMEN: PASS=363 FAIL=0 SKIP=0` | PASS |
| Funcional B | `RESUMEN: PASS=459 FAIL=0` | PASS |
| Batería (`vm.sh`) | `== T6 RESULT: PASS=187 FAIL=0 SKIP=1`, etapa 10 `RESUMEN PASS=4 FAIL=0 SKIP=0`, todos los códigos de salida de las etapas en 0 | PASS (`battery GREEN`) |

## Consulta de control

La captura envía una consulta por un nombre que no puede existir antes de que empiecen las suites y otra
después de que terminan; ambas deben verse, lo que prueba que la captura estuvo escuchando durante toda la
batería:

- `start.tlania-egress-control.invalid`: vista (`control start ... seen`)
- `end.tlania-egress-control.invalid`: vista (`control end ... seen`)

## Conteos

| Conteo | Valor | Fuente |
|---|---|---|
| Consultas capturadas (con las de control) | 31 | `queries 31` (`t19.3/egress.txt`); 31 líneas de consulta en `t19.3/egress-204/dns-capture.txt` |
| Consultas por `issabel.*` (cualquier nombre que contenga `issabel`) | 0 | `grep -ci issabel t19.3/egress-204/dns-capture.txt` → 0 |
| Nombres fuera de la lista de permitidos | 0 | `outside 0`, `result PASS` (`t19.3/egress.txt`) |
| Búsquedas inversas privadas | 0 | `local-reverse 0` (`t19.3/egress.txt`) |

## Nombres consultados

Cada nombre distinto de `t19.3/egress-204/dns-names.txt`, con la clasificación de
`t19.3/egress-204/dns-check.txt` y los tipos de consulta contados desde `dns-capture.txt`:

| Nombre | Consultas | Clasificación | Entrada de la lista de permitidos |
|---|---|---|---|
| `start.tlania-egress-control.invalid` | 1 A | control | — (la clasifica la herramienta) |
| `end.tlania-egress-control.invalid` | 1 A | control | — (la clasifica la herramienta) |
| `<own host name>` | 7 AAAA | host propio | — (la clasifica la herramienta) |
| `<own host name>.localdomain` | 4 AAAA | host propio | — (la clasifica la herramienta) |
| `_http._tcp.deb.debian.org` | 3 SRV | permitido | `deb.debian.org` (espejo de Debian; sin el prefijo SRV) |
| `_http._tcp.security.debian.org` | 2 SRV | permitido | `security.debian.org` (seguridad de Debian; sin el prefijo SRV) |
| `debian.map.fastlydns.net` | 5 A, 5 AAAA | permitido | `debian.map.fastlydns.net` (destino de la CDN de `deb.debian.org`) |
| `_https._tcp.tlaniapbx.github.io` | 1 SRV | permitido | `tlaniapbx.github.io` (repositorio de Tlania; sin el prefijo SRV) |
| `tlaniapbx.github.io` | 1 A, 1 AAAA | permitido | `tlaniapbx.github.io` (repositorio de Tlania) |

Total: 31 consultas (2 de control, 11 del host propio, 18 a los espejos de Debian y al repositorio de
Tlania). La entrada `*.debian.pool.ntp.org` de la lista de permitidos no se consultó en esta ejecución.

## Veredicto

PASS: durante toda la batería el invitado instalado consultó solo los espejos de Debian, el archivo de
seguridad de Debian y el repositorio de Tlania (las fuentes de apt del sistema instalado), además de su
propio nombre de host; 0 consultas por `issabel.*` o por cualquier otro tercero; las consultas de control
prueban que la captura estaba en marcha. Este archivo sustituye a `egress-lab-rc1.md`, que el plan nombraba
para la rc1: la fila de la rc1 quedó en rojo y la rc2 la sustituye.
