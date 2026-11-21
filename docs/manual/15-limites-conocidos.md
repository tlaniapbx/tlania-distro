# Límites conocidos de Tlania 1.0

Qué no incluye Tlania 1.0, qué no se pudo probar por falta de equipo y qué comportamientos se
conservan a propósito. Nada de esta lista impide el uso normal de la central.

## Sin DAHDI en 1.0

Tlania 1.0 **no incluye DAHDI** (ni `chan_dahdi`, ni los controladores del kernel, ni libpri). Las
tarjetas telefónicas analógicas y digitales (FXO/FXS, E1/T1/PRI) no funcionan en esta versión.

- Alternativa: pasarelas SIP, como la Grandstream GXW410x de [Troncales](12-troncales.md).
- Plan: DAHDI llega en Tlania 1.1, con módulos del kernel firmados para Secure Boot.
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

## Componentes fuera de Tlania 1.0

| Componente | Motivo |
|---|---|
| `callcenter` | Archivado por Issabel; sin port a EL10 |
| `ai_assistant` | No modernizado |
| `addons`, `ledcontrol` | Retirados |
| Servicios en la nube de Issabel (registro, repositorio de módulos en línea, noticias de Issabel) | Eliminados: Tlania no contacta servidores de Issabel ([notas de la versión](../release/notes-1.0.md)) |

## Comportamientos conocidos

| Tema | Detalle |
|---|---|
| Panel de operador | Funciona, pero su interfaz usa jQuery 1.8.3 y Ember 1.5.1; el rediseño está planificado después de 1.0 |
| GeoIP | El filtrado por país necesita una clave de MaxMind (GeoLite2); sin ella el temporizador de actualización queda programado sin datos |
| Configurador de teléfonos (endpointconfig2) | Solo configura teléfonos con IP detectada por el escaneo de red; sin ninguno, muestra un error claro |
| Grabaciones del sistema | Borrar una grabación desde la GUI no borra el archivo (comportamiento original) |
| Módulos de la PBX sin `embedcategory` (bulkdids, hotelwakeup, manager...) | No se muestran dentro de la interfaz de Tlania (diseño de la integración) |
| Agenda de los teléfonos (phonesrv) | Verifica la contraseña con PBKDF2 en cada consulta (~0,2 s de CPU): frena la fuerza bruta; no hay caché |
| Base de endpointconfig2 | Queda al desinstalar el módulo |
| Módulos de la PBX | Se instalan y actualizan con `dnf`, no desde la página de módulos en línea |

## Fuentes

| Dato | Fuente |
|---|---|
| Sin DAHDI en 1.0; plan 1.1 con firma MOK | decisión D13; `odd/tasks/tlania-distro/phase-12-post-release.md` T12.1 |
| Prueba de DAHDI sin tarjeta | `tlaniaPBX/docs/modernization/install-el10/12-pruebas-modulos.md:386-406` |
| Sin probar por falta de equipo | `tlaniaPBX/docs/modernization/MODERNIZATION_STATUS.md:62-67`; `ARCHITECTURE.md:75` |
| Fuera de alcance | decisión D14; `phase-12-post-release.md` T12.6 |
| Servicios de Issabel eliminados | decisión D12; `phase-03-external-endpoints.md:103` |
| Panel de operador | `phase-12-post-release.md` T12.2; `install-el10/12-pruebas-modulos.md:322-323` |
| GeoIP, endpointconfig2, grabaciones, `embedcategory`, phonesrv | `install-el10/12-pruebas-modulos.md:110-122` |
| Base de endpointconfig2 | `install-el10/12-pruebas-modulos.md:321` |
| Módulos con dnf | `phase-03-external-endpoints.md` T3.2 |

## Marcadores pendientes

Ninguno.
