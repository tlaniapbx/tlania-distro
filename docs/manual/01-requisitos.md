# Requisitos y hardware

> **Pendiente de verificación: T19.6, T17.5, T19.2, T19.4** — faltan la tabla de CPU (x86-64-v1 o más reciente) de T19.6, las cifras de memoria y disco de las instalaciones de la matriz de T17.5, la tabla de puertos comparada con el conjunto de reglas cargado (`nft list ruleset`, T19.2) y la frase sobre DAHDI de T19.4. El texto de abajo describe todavía la línea anterior (AlmaLinux 10) y no vale para Debian 13.

Tlania 0.1.0 alpha se instala en equipos x86_64 con CPU x86-64-v3 (con AVX2), arranque UEFI
(con o sin Secure Boot) o BIOS y al menos un disco de 20 GB. La ISO instala sin conexión a
Internet. Es una prueba de concepto, no apta para producción.

## Mínimos y referencia

| Elemento | Mínimo probado (instalación de prueba) | Servidor de referencia (laboratorio) |
|---|---|---|
| CPU | 2 vCPU x86-64-v3 (AVX2) | 2 vCPU |
| Memoria | 4 GB | 7,5 GB |
| Disco | 20 GB | 70 GB |
| Firmware | BIOS (SeaBIOS), UEFI (q35 + OVMF) y UEFI con Secure Boot | — |
| Red | ninguna durante la instalación | una interfaz con salida a Internet para `dnf` |

La columna "mínimo probado" es la máquina virtual con la que se probó la instalación desde la ISO;
la de referencia es el servidor donde se validaron todas las pruebas funcionales. Para producción,
dimensione la memoria y el disco según el número de llamadas simultáneas y de grabaciones.

## CPU

La ISO de Tlania se construye sobre la ISO x86_64 de AlmaLinux 10.3, que exige CPUs x86-64-v3
(AVX2). AlmaLinux publica además una variante x86_64_v2 para equipos sin AVX2; Tlania 0.1.0 alpha
no ofrece esa variante.

## Red y puertos

Después de la instalación, la central necesita (los abre el firewall de Tlania por defecto, ver
[Firewall](09-firewall-fail2ban-portknock.md)):

| Servicio | Puertos |
|---|---|
| Web (administración) | TCP 80, 443 |
| SIP | UDP 5004-5082, TCP 5060, TLS 5061 |
| RTP (audio) | UDP 10000-20000 |
| WebRTC | TCP 8088-8089 |
| IAX2 | UDP 4569 |
| XMPP | TCP 5222, 5281 |
| Correo | TCP 25, 110, 143, 993, 995 (y 587 para envío autenticado) |

Si la red anuncia una ruta IPv6 sin salida a Internet, las descargas pueden fallar; la solución es
preferir IPv4 sin desactivar IPv6 (añadir `precedence ::ffff:0:0/96  100` a `/etc/gai.conf`).

## Hardware de telefonía

Tlania 0.1.0 alpha no incluye DAHDI: las tarjetas analógicas o digitales (FXO/FXS, E1/T1) no se soportan
en esta versión. Use pasarelas SIP (por ejemplo una Grandstream GXW410x, ver
[Troncales](12-troncales.md)). Ver [Límites conocidos](15-limites-conocidos.md).

## Fuentes

| Dato | Fuente |
|---|---|
| VM de instalación: 2 vCPU, 4 GB, 20 GB, UEFI | `tlania-distro/docs/installer/prototypes.md:30`; `iso/test-install.sh:150,174` |
| BIOS, UEFI y Secure Boot probados con la ISO final | `docs/installer/results.md:32-36,145-147` |
| Servidor de referencia | `tlaniaPBX/docs/modernization/install-el10/00-servidor.md:37-40` |
| x86-64-v3 / variante v2 de AlmaLinux | `tlania-distro/docs/research/05-distro-evaluation.md:26`, `docs/research/03-target-decision.md:29`, `docs/research/06-installer-evaluation.md:31` |
| ISO base AlmaLinux 10.3 x86_64 | `tlania-distro/docs/installer/prototypes.md:16` |
| Puertos | `tlaniaPBX/docs/modernization/install-el10/10-firewall.md:107-111`; 587: `install-el10/12-pruebas-modulos.md:310` |
| IPv6 sin salida | `tlaniaPBX/docs/modernization/install-el10/01-repositorios.md:85-132` |
| Sin DAHDI | decisión D13 del plan |

## Marcadores pendientes

Ninguno.
