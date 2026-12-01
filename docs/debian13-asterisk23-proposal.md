> **Propuesta superada** por la decisión D22 (Debian 13 + Asterisk 24 LTS), registrada en `odd/tasks/tlania-debian13.md`; este documento se conserva como historial.

# Propuesta: cambiar la base de Tlania a Debian 13 + Asterisk 23 (PENDIENTE DE DECISIÓN DEL USUARIO)

Estado: **DECIDIDO el 2026-11-21 (log del plan L23, decisión D22): Debian 13 + Asterisk 24 LTS** (24, no 23: Asterisk 23 es una versión estándar, solo con correcciones de seguridad desde el 2026-10-15, fin de vida el 2027-10-15). El plan está en `odd/tasks/tlania-distro.md` (plan v3, fases 13-19); la investigación, en `docs/debian/`. Corrección a la pregunta abierta 4 de abajo: las CPU E5-26xx v3/v4 usan el socket LGA2011-3 y no sirven como reemplazo directo en una placa de E5-2643 v1 (de memoria, no se volvió a verificar). El texto de abajo es la propuesta original, conservada como registro.

Estado original: propuesta registrada el 2026-11-21, NO decidida. Registrada en el log del plan (L22)
y como punto de parada U6 en `odd/tasks/tlania-distro/START-HERE.md`. El usuario la planteó al
revisar los hallazgos del laboratorio Proxmox ("usar otra distro como base", "el cambio de distro base
para debian 13 y asteris 23"). Nada de las decisiones ya establecidas del plan (D9/D17/D20-D21,
fases 0-11) cambia hasta que el usuario elija.

## Motivación (real y verificada)

- El anfitrión del laboratorio Proxmox (<lab-host>) tiene una **CPU x86-64-v2** (Xeon E5-2643 v1).
  **AlmaLinux 10 requiere x86-64-v3**: ningún invitado Tlania/Alma 10 puede arrancar ahí (medido:
  glibc aborta al iniciar). **Debian 13 funciona bien en hardware v2**: el propio anfitrión PVE es
  Debian 13, y la plantilla LXC `debian-13` ya está descargada en el laboratorio. Una base Debian 13
  haría utilizable el laboratorio Proxmox para Tlania sin tocar el hardware.

## Qué significa el cambio

| Área | Actual (Alma 10 + Asterisk 24 LTS) | Debian 13 + Asterisk 23 |
|---|---|---|
| Empaquetado | RPM, 19 repositorios con `*.spec`, CI en verde (`el10.yml`, `almalinux:10`) | DEB: reescribir el empaquetado de 19 repositorios (`debhelper`), CI nueva (`debian:13`) |
| Construcción de la ISO | `mkksiso` + kickstart (fase 9 hecha para EL10) | Instalador de Debian (preseed) + `live-build`/`simple-cdd`: el trabajo de la fase 9 se rehace |
| Asterisk | 24 LTS, fin de vida 2031 (D-plan), compilado desde el RPM fuente | 23 — ⚠️ **verificar**: versión estándar (no LTS), probablemente ya en su fin de vida o cerca en este periodo; hay que comprobar la versión y las cabeceras del paquete `asterisk` de Debian 13, o compilar desde el código fuente |
| Pila PHP | AppStream 8.4 / Remi 8.5 (D9) | Paquetes PHP de Debian (verificar la disponibilidad de 8.4/8.5; probablemente el repositorio sury) |
| Init/seguridad | systemd + SELinux (políticas enforcing en el framework) | systemd + **AppArmor**: el trabajo de políticas SELinux se descarta o se sustituye |
| Camino de actualización desde Issabel 5 | Migración RPM → RPM (paquete de transición del archivo EL10 T7.2 ya construido) | **Roto**: las instalaciones existentes de Issabel son RPM/CentOS-7; un Tlania basado en deb no puede actualizarlas en sitio: solo instalación nueva + migración de datos |
| Rutas de archivos/producto | `/etc/tlania.conf`, `/usr/share/tlania`, servicios `tlania-*` | En su mayoría sin cambios (las rutas son neutras respecto a la distribución); ubicaciones de las unidades similares |

## Qué sobrevive y qué se descarta

- **Sobrevive**: el renombre de la Fase 6 (código, nombres, lectores), el trabajo de modernización de PHP, la pila
  de pruebas en docker (imágenes rebasadas a `debian:13`), el código fuente del framework/tlaniaPBX, las baterías de pruebas
  (lógica), la lógica de docs/baseline, las convenciones de higiene de gitleaks/CI.
- **Se descarta o se rehace**: los 19 spec RPM, los flujos de trabajo de CI de EL10, el trabajo de ISO/kickstart de la fase 9
  (T9.x), la versión issabel-bridge (T7.2) como artefacto de actualización, el trabajo de políticas SELinux
  (T2.x), los detalles de la línea base de la VM `.105` ligados a Alma/RPM.

## Preguntas abiertas que hay que responder ANTES de decidir

1. **Ventana de soporte de Asterisk 23**: comprobar en asterisk.org; si 23 es una versión estándar ya
   fuera de soporte o en su fin de vida, este punto por sí solo favorece quedarse en 24 LTS (o elegir 23 a sabiendas).
2. Disponibilidad en Debian 13: versión del paquete `asterisk`, PHP 8.4/8.5, MariaDB 11.8 (D-spec).
3. Estratégica: ¿necesita Tlania actualizar en sitio las instalaciones existentes de Issabel 5 (RPM), o es
   aceptable una instalación nueva + migración de datos? Esto decide cuánto de T7.2/T7.x sobrevive.
4. Alternativa de hardware (más barata que cambiar de base): una CPU de reemplazo directo **E5-26xx v3/v4** (mismo
   socket LGA2011) haría plenamente utilizable el laboratorio actual con Alma 10; comparar costos.
5. Opción provisional (sin cambiar de base): validar ahora el camino Digium/DAHDI/Asterisk en un invitado
   **Ubuntu 24.04** compatible con v2 en el laboratorio Proxmox (ISO ya en `<lab-host>`), mientras las
   pruebas de instalación de Tlania se ejecutan en el QEMU de la máquina de desarrollo (`-cpu host`, compatible con v3, verificado).

## Relación con el laboratorio (ya conectado)

El laboratorio **no necesita cambios** con ninguno de los dos resultados: la automatización por API/SSH, la VM 200, el almacenamiento
de ISO/plantillas y el passthrough de la Digium (mapeo `tlania-tdm410`) son independientes de la distribución. Si se elige Debian
13, la plantilla LXC `debian-13-standard` existente y la receta de subida de ISO hacen que el
laboratorio sea utilizable de inmediato; si se queda Alma 10, el anfitrión necesita una CPU v3 para los invitados Tlania.
