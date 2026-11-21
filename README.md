# Tlania

Tlania es una distribución de central telefónica (PBX) basada en Issabel, construida para
AlmaLinux OS 10 con Asterisk 24 LTS y PHP 8.4/8.5.

Este repositorio reúne lo que no pertenece a un componente concreto:

| Carpeta | Contenido |
|---|---|
| `docs/research/` | Investigación de la modernización (auditoría del código, decisión de plataforma, hoja de ruta, evaluación de distribución e instalador) |
| `docs/baseline/` | Estado de referencia del servidor de laboratorio (paquetes, servicios, SELinux, cambios manuales, licencias) |
| `docker/` | Entorno de pruebas en contenedores (capas base, Asterisk, framework, tlaniaPBX y módulos) |
| `tools/phpcs/` | Configuración de PHPCompatibility para revisar compatibilidad con PHP 8 |
| `odd/tasks/` | Plan de trabajo de la distribución Tlania 0.1.0 alpha (prueba de concepto), por fases, con su bitácora |

## Espacio de trabajo

Los componentes viven en repositorios hermanos, clonados en la misma carpeta:

```
Tlania/
  tlania-distro/        este repositorio
  tlania-framework/     tlania-firstboot/   tlania-config_helpers/   tlaniaPBX/
  tlania-pbx/           tlania-system/      tlania-security/         tlania-email_admin/
  tlania-reports/       tlania-agenda/      tlania-endpointconfig2/  tlania-my_extension/
  tlania-extras/        tlania-storage/     tlania-geoip/            tlania-packetbl/
  tlania-portknock/     tlania-prosody-auth/ tlania-control-panel/
  tlania-release/       tlania-asterisk/    tlania-repo/
```

El entorno Docker se construye desde `tlania-distro/docker` con `make build` y se prueba con
`make up` y `make smoke` (use `DOCKER="sudo docker"` si su usuario no está en el grupo docker).
Las pruebas finales de cada versión se hacen en un servidor real y con una instalación limpia
desde la ISO, no en Docker.

## Créditos y licencia

Tlania es software libre. El código propio de este repositorio se distribuye bajo la GNU
General Public License versión 3 o posterior (`LICENSE`). Tlania deriva de Issabel (Issabel
Foundation), que a su vez deriva de Elastix (PaloSanto Solutions); la modernización y la
distribución Tlania son obra de Evert Daniel Romero Garrido. Consulte `NOTICE`.
