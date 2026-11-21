# Límites conocidos de Tlania 0.1.0 alpha

Tlania 0.1.0 alpha es una **prueba de concepto, no apta para producción**. Esta página dice qué
problemas conocidos tiene esta alfa, qué no incluye, qué no se pudo probar por falta de equipo y
qué comportamientos se conservan a propósito.

## Problemas conocidos de esta alfa

| Tema | Detalle |
|---|---|
| Administrador de la PBX en instalaciones nuevas | En una instalación nueva desde la ISO, el administrador de la PBX (`/admin/config.php`) pide su propio inicio de sesión en lugar de usar la sesión de la interfaz de Tlania, y las páginas que dependen de esa sesión no funcionan. Se está corrigiendo |
| Repositorio en línea | Los sistemas instalados apuntan al repositorio de Tlania, que se activa con la publicación (`<<T11.7>>`); antes de esa fecha `dnf` no puede descargar sus metadatos y el netinstall solo funciona contra un repositorio de prueba |
| Aviso en el primer arranque | La consola muestra un `PHP Warning: unlink(...roundcubedb_webmail.sh)`; el primer arranque continúa normalmente |
| Encabezado del instalador | Dice "Tlania 10.3" (versión de AlmaLinux de la instalación), no la versión de Tlania |

## Sin DAHDI en esta versión

Tlania 0.1.0 alpha **no incluye DAHDI** (ni `chan_dahdi`, ni los controladores del kernel, ni
libpri). Las tarjetas telefónicas analógicas y digitales (FXO/FXS, E1/T1/PRI) no funcionan en esta versión.

- Alternativa: pasarelas SIP, como la Grandstream GXW410x de [Troncales](12-troncales.md).
- Plan: DAHDI llega en una versión posterior, con módulos del kernel firmados para Secure Boot.
- Sin tarjeta ya se comprobó que DAHDI 3.4.0 (con parches para el kernel 6.12 de EL10) compila,
  carga y crea spans dinámicos; los controladores de tarjetas no se probaron.

## Sin probar por falta de equipo

| Área | Estado |
|---|---|
| Migración desde Issabel 5 en Rocky Linux 8 | Sin probar: falta un respaldo real de EL8 ([Actualización](07-actualizacion-desde-issabel.md)) |
| Proveedor SIP de Internet | Sin probar; sí se probaron llamadas reales por una pasarela FXO y WebRTC con un navegador real |
| Correo hacia Internet | Sin probar (falta un relay de salida); el correo dentro de la red sí |
| Teléfonos Digium serie D | Sin probar (no hay teléfono en el laboratorio) |
| Tarjetas DAHDI | Ver arriba |

## Componentes fuera de Tlania 0.1.0 alpha

| Componente | Motivo |
|---|---|
| `callcenter` | Archivado por Issabel; sin port a EL10 |
| `ai_assistant` | No modernizado |
| `addons`, `ledcontrol` | Retirados |
| Servicios en la nube de Issabel (registro, repositorio de módulos en línea, noticias de Issabel) | Eliminados: Tlania no contacta servidores de Issabel ([notas de la versión](../release/notes-0.1.0-alpha.md)) |

## Comportamientos conocidos

| Tema | Detalle |
|---|---|
| Panel de operador | Funciona, pero su interfaz usa jQuery 1.8.3 y Ember 1.5.1; el rediseño está planificado para una versión posterior |
| GeoIP | El filtrado por país necesita una clave de MaxMind (GeoLite2); sin ella el temporizador de actualización queda programado sin datos. El mapa es plano (jsVectorMap), ya no un globo |
| Temas de la interfaz | Reconstruidos sin el tema Neon: el aspecto puede variar respecto de versiones anteriores |
| Configurador de teléfonos (endpointconfig2) | Solo configura teléfonos con IP detectada por el escaneo de red; sin ninguno, muestra un error claro |
| Grabaciones del sistema | Borrar una grabación desde la GUI no borra el archivo (comportamiento original) |
| Módulos de la PBX sin `embedcategory` (bulkdids, hotelwakeup, manager...) | No se muestran dentro de la interfaz de Tlania (diseño de la integración) |
| Agenda de los teléfonos (phonesrv) | Verifica la contraseña con PBKDF2 en cada consulta (~0,2 s de CPU): frena la fuerza bruta; no hay caché |
| Base de endpointconfig2 | Queda al desinstalar el módulo |
| Módulos de la PBX | Se instalan y actualizan con `dnf`, no desde la página de módulos en línea |

## Fuentes

| Dato | Fuente |
|---|---|
| Sin DAHDI en esta versión; plan posterior con firma MOK | decisión D13; `odd/tasks/tlania-distro/phase-12-post-release.md` T12.1 |
| Prueba de DAHDI sin tarjeta | `tlaniaPBX/docs/modernization/install-el10/12-pruebas-modulos.md:386-406` |
| Sin probar por falta de equipo | `tlaniaPBX/docs/modernization/MODERNIZATION_STATUS.md:62-67`; `ARCHITECTURE.md:75` |
| Fuera de alcance | decisión D14; `phase-12-post-release.md` T12.6 |
| Servicios de Issabel eliminados | decisión D12; `phase-03-external-endpoints.md:103` |
| Panel de operador | `phase-12-post-release.md` T12.2; `install-el10/12-pruebas-modulos.md:322-323` |
| GeoIP, endpointconfig2, grabaciones, `embedcategory`, phonesrv | `install-el10/12-pruebas-modulos.md:110-122` |
| Base de endpointconfig2 | `install-el10/12-pruebas-modulos.md:321` |
| Problemas conocidos de la alfa (administrador de la PBX, repositorio, aviso PHP, encabezado) | `docs/installer/results.md:81-100,123-124` |
| Mapa jsVectorMap, temas sin Neon | `docs/baseline/licenses.md:39`; `odd/tasks/tlania-distro/phase-06-rename-execution.md` T6.6, T6.11 |
| Módulos con dnf | `phase-03-external-endpoints.md` T3.2 |

## Marcadores pendientes

| Marcador | Lo completa |
|---|---|
| `<<T11.7>>` (repositorio en línea activo) | T11.7 |
