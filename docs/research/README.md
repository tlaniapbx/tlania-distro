# Modernización de Issabel 5 — Investigación y ruta

> Documento histórico: la investigación se hizo sobre Issabel 5 antes del cambio de nombre a Tlania (Fase 6). Los nombres `issabel-*`, `issabelPBX` y las referencias `ruta:línea` son los del código de entonces (tag `pre-rename` de cada repo); hoy los paquetes son `tlania-*` y `tlaniaPBX`.

Fecha de la investigación: 2026-11-14. Alcance: los 27 repositorios de Issabel clonados en este espacio de trabajo, más fuentes públicas (Asterisk, PHP, Red Hat, Debian, FreePBX, GitHub de Issabel).

## Objetivo

Sacar a Issabel 5 de su base actual (Rocky Linux 8.8, PHP antiguo, Asterisk 16/18/20) y llevarlo a:

- una versión de Linux con soporte,
- un PHP 8.x con soporte,
- Asterisk 22 LTS, con una ruta hacia Asterisk 24 LTS.

## Resumen ejecutivo

1. **Lo difícil es Asterisk, no PHP.** Asterisk 21 eliminó `chan_sip`, `app_macro` y `Monitor()`. issabelPBX genera su plan de marcación con 260 llamadas a `ext_macro` y 331 referencias a contextos `macro-`, y su instalador rechaza Asterisk ≥ 21 (`issabelPBX/framework/install_amp:1368`). Nada funciona en 22/24 hasta reescribir ese generador para usar `Gosub`.
2. **El dialer del callcenter es el módulo más riesgoso.** Sigue usando `chan_agent` (eliminado en Asterisk 12), solo interpreta canales `SIP/` e `IAX2/`, y las clases del daemon usan constructores estilo PHP4 que PHP 8 nunca invoca. El proyecto original archivó el repositorio.
3. **PHP 8 es sobre todo trabajo en tiempo de ejecución.** `php -l` con PHP 8.3 encuentra un solo error de sintaxis en ~323k líneas. El trabajo real: 59 archivos con constructores PHP4, ~20 llamadas a funciones eliminadas, PEAR DB, Smarty 3 → 4/5, PHPMailer 5 → 6, `php-imap` (PECL desde 8.4).
4. **El cambio de sistema operativo es trabajo de empaquetado.** El firewall es iptables + `/etc/sysconfig`, los servicios son SysV, los helpers invocan `yum`/`rpm`/`chkconfig`, el correo depende de Mailman 2 (Python 2) y cyrus-imapd, y ningún repositorio de aquí construye el RPM de Asterisk.
5. **Destino recomendado:** AlmaLinux 10 (x86_64; el hardware de los clientes es moderno) + PHP 8.3 (código probado hasta 8.4) + Asterisk 22 LTS, y luego Asterisk 24 LTS cuando 24.x madure. Debian 13 es la alternativa si el equipo acepta abandonar el empaquetado RPM.
6. **Orden recomendado:** portar PHP y el generador de plan de marcación **primero sobre el Rocky 8 actual** (EL8 tiene un stream de PHP 8.2 y Asterisk 20 todavía incluye los módulos viejos y los nuevos). El sistema operativo se cambia al final. Así cada cambio se prueba sobre una base que se sabe que funciona.

## Documentos

| Archivo | Contenido |
|---|---|
| [01-codebase-audit.md](01-codebase-audit.md) | De qué depende el código hoy: PHP, Asterisk, sistema operativo, compilación. Conteos con evidencia `ruta:línea`. |
| [02-external-research.md](02-external-research.md) | Ciclos de vida y cambios incompatibles de Asterisk, PHP y el sistema operativo, con URLs de las fuentes. |
| [03-target-decision.md](03-target-decision.md) | Opciones de destino para sistema operativo / PHP / Asterisk, con ventajas, desventajas y recomendación. |
| [04-roadmap.md](04-roadmap.md) | Plan de migración por fases, criterios de salida y riesgos. |
| [05-distro-evaluation.md](05-distro-evaluation.md) | Comparativa de distribuciones Linux: versiones, paquetes, Asterisk 24, ventajas/desventajas y matriz de puntaje. |
| [06-installer-evaluation.md](06-installer-evaluation.md) | Cómo construir un instalador tipo Issabel 5 (ISO offline + script + firstboot) en cada distribución, con puntaje combinado y diseño recomendado. |

Entorno de pruebas: [`../../docker/`](../../docker/README.md) — AlmaLinux 10 + Asterisk 24 en Docker (imágenes `tlania/*`).

## Cómo se obtuvieron los números

- Conteos de código: `grep` sobre los repositorios (excluyendo `.git` y los árboles heredados `build/2.5`), con muestras revisadas a mano. Se descartaron los falsos positivos conocidos (texto de plan de marcación `${VAR}`, `.each(` de jQuery).
- Sintaxis PHP: `php -l` con PHP 8.3.36 sobre todos los archivos `.php`.
- Datos externos: fuentes primarias cuando fue posible; lo que no pudo verificarse está marcado en `02-external-research.md`.
